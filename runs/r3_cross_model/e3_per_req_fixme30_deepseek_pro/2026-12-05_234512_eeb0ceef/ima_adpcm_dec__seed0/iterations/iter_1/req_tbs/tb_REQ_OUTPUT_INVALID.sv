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
        .clock(clock),
        .reset(reset),
        .inPCM(inPCM),
        .inValid(inValid),
        .inReady(inReady),
        .inPredictSamp(inPredictSamp),
        .inStepIndex(inStepIndex),
        .inStateLoad(inStateLoad),
        .outSamp(outSamp),
        .outValid(outValid)
    );

    // Clock generation: 10ns period
    always #5 clock = ~clock;

    // Task to apply reset
    task automatic apply_reset();
        reset <= 1'b1;
        inValid <= 1'b0;
        inPCM <= 4'h0;
        inPredictSamp <= 16'h0000;
        inStepIndex <= 7'h00;
        inStateLoad <= 1'b0;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);
    endtask

    // Task to load initial state
    task automatic load_state(input [15:0] pred, input [6:0] step);
        inStateLoad <= 1'b1;
        inPredictSamp <= pred;
        inStepIndex <= step;
        @(posedge clock);
        inStateLoad <= 1'b0;
        inPredictSamp <= 16'h0000;
        inStepIndex <= 7'h00;
        @(posedge clock);
    endtask

    // Task to send a single ADPCM sample and wait for output
    task automatic send_sample(input [3:0] sample);
        // Wait for inReady
        while (!inReady) begin
            @(posedge clock);
        end
        inValid <= 1'b1;
        inPCM <= sample;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'h0;
        // Wait for outValid
        while (!outValid) begin
            @(posedge clock);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize clock
        clock = 1'b0;

        // Apply reset
        apply_reset();

        // ------------------------------------------------------------
        // Test: no_predictor_no_output
        // Description: When the predictor valid flag is not set (and reset is not asserted),
        //              the output valid flag is cleared, indicating that no new output sample
        //              is available.
        // ------------------------------------------------------------

        // After reset, outValid should be 0 (predictor not valid)
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After reset, outValid should be 0, got %b", outValid);
        end

        // Load initial state to make predictor valid
        load_state(16'h0000, 7'h00);

        // After state load, predictor should be valid, but no output yet (outValid still 0)
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After state load, outValid should still be 0, got %b", outValid);
        end

        // Send one sample to generate an output and make predictor valid
        send_sample(4'h0);

        // After sending a sample, outValid should be 1 (predictor valid and output generated)
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After first sample, outValid should be 1, got %b", outValid);
        end

        // Now outValid should go back to 0 on the next cycle (no new output)
        @(posedge clock);
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After output consumed, outValid should be 0, got %b", outValid);
        end

        // Send another sample to confirm outValid toggles correctly
        send_sample(4'h1);

        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After second sample, outValid should be 1, got %b", outValid);
        end

        @(posedge clock);
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After second output consumed, outValid should be 0, got %b", outValid);
        end

        // Test: without sending new sample, outValid stays 0
        repeat (5) begin
            @(posedge clock);
            if (outValid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] Without new input, outValid should remain 0, got %b at time %t", outValid, $time);
            end
        end

        // Test: reset while predictor is valid
        send_sample(4'h2);
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After third sample, outValid should be 1, got %b", outValid);
        end

        // Apply reset
        reset <= 1'b1;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);

        // After reset, outValid should be 0
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After reset during valid predictor, outValid should be 0, got %b", outValid);
        end

        // All checks passed
        $display("PASS: [REQ_OUTPUT_INVALID]");
        $finish;
    end

endmodule
