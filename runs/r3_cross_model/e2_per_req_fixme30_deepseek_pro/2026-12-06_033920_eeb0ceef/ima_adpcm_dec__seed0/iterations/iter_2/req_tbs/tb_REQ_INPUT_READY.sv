module tb_REQ_INPUT_READY;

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
        inStateLoad <= 1'b1;
        inPredictSamp <= pred;
        inStepIndex <= step;
        @(posedge clock);
        inStateLoad <= 1'b0;
        inPredictSamp <= 16'h0000;
        inStepIndex <= 7'h00;
        @(posedge clock);
    endtask

    // Task to send a valid PCM sample
    task automatic send_pcm(input [3:0] pcm);
        inPCM <= pcm;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'h0;
    endtask

    // Task to wait for outValid and capture output
    task automatic wait_output(output logic [15:0] samp);
        while (!outValid) begin
            @(posedge clock);
        end
        samp = outSamp;
        @(posedge clock);
    endtask

    // Initial block for test sequence
    initial begin
        // Local variables
        logic [15:0] captured_samp;

        // Initialize clock
        clock = 1'b0;

        // Apply reset
        apply_reset();

        // ------------------------------------------------------------
        // Test 1: ready_when_no_predictor
        // After reset, no valid predictor should be present.
        // inReady should be asserted.
        // ------------------------------------------------------------
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After reset, inReady expected 1 but got %b", inReady);
        end

        // ------------------------------------------------------------
        // Test 2: not_ready_when_predictor_valid
        // Load state, then send a PCM sample. After accepting input,
        // the module holds a valid predictor and inReady should deassert
        // while processing. Once outValid asserts, the predictor is
        // consumed and inReady should reassert.
        // ------------------------------------------------------------

        // Load initial state to establish predictor parameters
        load_state(16'h1000, 7'h20);

        // After state load, inReady may still be high because the module
        // has not yet accepted input data. The predictor becomes "held"
        // only after inValid is asserted and the module begins processing.
        // Send a PCM sample to trigger processing
        send_pcm(4'h5);

        // After sending, the module should now be holding a valid predictor
        // and processing. inReady should be deasserted.
        @(posedge clock);
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After accepting input, inReady expected 0 but got %b", inReady);
        end

        // Wait for output to be produced
        wait_output(captured_samp);

        // After output is produced, the predictor is consumed.
        // inReady should be asserted again, ready for next input.
        @(posedge clock);
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After output consumed, inReady expected 1 but got %b", inReady);
        end

        // ------------------------------------------------------------
        // Test 3: Verify inReady stays low during entire processing
        // Load state, send PCM, and check inReady remains low until
        // outValid asserts.
        // ------------------------------------------------------------
        load_state(16'h2000, 7'h10);
        send_pcm(4'hA);

        // Check inReady is low immediately after sending
        @(posedge clock);
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] During processing start, inReady expected 0 but got %b", inReady);
        end

        // Wait for outValid, checking inReady remains low each cycle
        while (!outValid) begin
            if (inReady !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] During processing, inReady expected 0 but got %b", inReady);
            end
            @(posedge clock);
        end
        captured_samp = outSamp;
        @(posedge clock);

        // After output, inReady should be high
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After processing complete, inReady expected 1 but got %b", inReady);
        end

        // ------------------------------------------------------------
        // Test 4: Reset during valid predictor
        // Load state, send PCM to make predictor valid, then reset.
        // After reset, predictor should be invalid and inReady high.
        // ------------------------------------------------------------
        load_state(16'h3000, 7'h30);
        send_pcm(4'h3);

        // Verify inReady is low (processing)
        @(posedge clock);
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] Before reset during processing, inReady expected 0 but got %b", inReady);
        end

        // Apply reset
        reset <= 1'b1;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);

        // After reset, predictor should be invalid, inReady high
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After reset during valid predictor, inReady expected 1 but got %b", inReady);
        end

        // ------------------------------------------------------------
        // Test 5: Multiple back-to-back inputs
        // Verify inReady toggles correctly across multiple samples.
        // ------------------------------------------------------------
        load_state(16'h4000, 7'h15);

        // First sample
        send_pcm(4'h8);
        @(posedge clock);
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] First sample: inReady expected 0 after send but got %b", inReady);
        end
        wait_output(captured_samp);
        @(posedge clock);
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] First sample: inReady expected 1 after output but got %b", inReady);
        end

        // Second sample
        send_pcm(4'hC);
        @(posedge clock);
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] Second sample: inReady expected 0 after send but got %b", inReady);
        end
        wait_output(captured_samp);
        @(posedge clock);
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] Second sample: inReady expected 1 after output but got %b", inReady);
        end

        // Third sample
        send_pcm(4'hF);
        @(posedge clock);
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] Third sample: inReady expected 0 after send but got %b", inReady);
        end
        wait_output(captured_samp);
        @(posedge clock);
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] Third sample: inReady expected 1 after output but got %b", inReady);
        end

        // ------------------------------------------------------------
        // All checks passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_INPUT_READY]");
        $finish;
    end

endmodule
