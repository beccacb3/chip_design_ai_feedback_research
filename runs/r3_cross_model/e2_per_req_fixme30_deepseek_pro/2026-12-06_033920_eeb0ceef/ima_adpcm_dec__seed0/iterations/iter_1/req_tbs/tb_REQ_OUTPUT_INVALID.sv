module tb_REQ_OUTPUT_INVALID;

    // DUT signals
    logic        clock;
    logic        reset;
    logic [3:0]  inPCM;
    logic        inValid;
    logic        inReady;
    logic [15:0] inPredictSamp;
    logic [6:0]  inStepIndex;
    logic        inStateLoad;
    logic [15:0] outSamp;
    logic        outValid;

    // DUT instantiation
    ima_adpcm_dec dut (
        .clock          (clock),
        .reset          (reset),
        .inPCM          (inPCM),
        .inValid        (inValid),
        .inReady        (inReady),
        .inPredictSamp  (inPredictSamp),
        .inStepIndex    (inStepIndex),
        .inStateLoad    (inStateLoad),
        .outSamp        (outSamp),
        .outValid       (outValid)
    );

    // Clock generation: 10ns period
    always #5 clock = ~clock;

    // Task to apply reset
    task automatic apply_reset();
        reset <= 1'b1;
        inPCM <= 4'h0;
        inValid <= 1'b0;
        inPredictSamp <= 16'h0000;
        inStepIndex <= 7'h00;
        inStateLoad <= 1'b0;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);
    endtask

    // Task to load initial state
    task automatic load_state(input [15:0] pred, input [6:0] step);
        inPredictSamp <= pred;
        inStepIndex   <= step;
        inStateLoad   <= 1'b1;
        @(posedge clock);
        inStateLoad   <= 1'b0;
        @(posedge clock);
    endtask

    // Task to send a single ADPCM sample and wait for output pulse to complete
    task automatic send_sample(input [3:0] sample);
        // Wait until DUT is ready
        while (!inReady) begin
            @(posedge clock);
        end
        inPCM   <= sample;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM   <= 4'h0;
        // Wait for output valid to assert
        while (!outValid) begin
            @(posedge clock);
        end
        // Wait one more cycle for outValid to deassert
        @(posedge clock);
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clock         = 1'b0;
        reset         = 1'b0;
        inPCM         = 4'h0;
        inValid       = 1'b0;
        inPredictSamp = 16'h0000;
        inStepIndex   = 7'h00;
        inStateLoad   = 1'b0;

        // Apply reset
        apply_reset();

        // ------------------------------------------------------------
        // Test: [REQ_OUTPUT_INVALID] no_predictor_no_output
        // Description: When the predictor valid flag is not set (and reset
        // is not asserted), the output valid flag is cleared, indicating
        // that no new output sample is available.
        // ------------------------------------------------------------

        // Scenario 1: After reset, predictor valid is not set, outValid must be 0
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After reset, outValid expected 0, got %b", outValid);
        end

        // Wait several cycles after reset and verify outValid stays 0
        repeat (10) begin
            @(posedge clock);
            if (outValid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After reset idle, outValid expected 0, got %b", outValid);
            end
        end

        // Scenario 2: Load state to set predictor valid, then verify outValid
        // remains 0 before any sample is processed (predictor valid but no output)
        load_state(16'h2000, 7'h20);

        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After state load, before sample, outValid expected 0, got %b", outValid);
        end

        // Wait a few cycles with predictor valid but no input, outValid must stay 0
        repeat (5) begin
            @(posedge clock);
            if (outValid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After state load idle, outValid expected 0, got %b", outValid);
            end
        end

        // Scenario 3: Process a sample and verify outValid pulses then returns to 0
        send_sample(4'h5);

        // After send_sample returns, outValid should be deasserted
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After sample processed, outValid expected 0, got %b", outValid);
        end

        // Wait several cycles and verify outValid stays 0 (no new output without new input)
        repeat (10) begin
            @(posedge clock);
            if (outValid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After sample idle, outValid expected 0, got %b", outValid);
            end
        end

        // Scenario 4: Apply reset again to clear predictor valid, verify outValid is 0
        apply_reset();

        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After second reset, outValid expected 0, got %b", outValid);
        end

        // Wait several cycles after second reset
        repeat (10) begin
            @(posedge clock);
            if (outValid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After second reset idle, outValid expected 0, got %b", outValid);
            end
        end

        // Scenario 5: Load state, process multiple samples, verify outValid
        // deasserts between samples
        load_state(16'h1000, 7'h10);

        for (int i = 0; i < 5; i++) begin
            send_sample(4'(i));
            if (outValid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After sample %0d, outValid expected 0, got %b", i, outValid);
            end
            // Verify outValid stays low between samples
            repeat (3) begin
                @(posedge clock);
                if (outValid !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] Between samples, outValid expected 0, got %b", outValid);
                end
            end
        end

        $display("PASS: [REQ_OUTPUT_INVALID]");
        $finish;
    end

endmodule
