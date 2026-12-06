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

    // Clock generation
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

    // Task to send a PCM sample
    task automatic send_pcm(input [3:0] pcm_val);
        inPCM <= pcm_val;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'h0;
    endtask

    // Task to wait for outValid assertion (no value check per REQ_INPUT_READY scope)
    task automatic wait_out_valid();
        integer timeout;
        timeout = 0;
        while (outValid !== 1'b1) begin
            @(posedge clock);
            timeout = timeout + 1;
            if (timeout > 1000) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] Timeout waiting for outValid assertion");
            end
        end
        @(posedge clock);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clock = 1'b0;
        reset = 1'b1;
        inPCM = 4'h0;
        inValid = 1'b0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        inStateLoad = 1'b0;

        // Apply reset
        apply_reset();

        // ------------------------------------------------------------
        // Scenario 1: ready_when_no_predictor
        // After reset, no valid predictor should be held.
        // inReady should be asserted.
        // ------------------------------------------------------------
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After reset, inReady should be 1 (ready_when_no_predictor). Got: %b", inReady);
        end

        // Load initial state to start decoding
        load_state(16'h0000, 7'h00);

        // After state load, predictor is loaded but not yet valid (predValid should be 0 initially).
        // According to spec, inReady is asserted when decoder is not holding a valid predictor.
        // After state load, predValid is 0, so inReady should be 1.
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After state load, inReady should be 1 (ready_when_no_predictor). Got: %b", inReady);
        end

        // Send first PCM sample to make predictor valid
        send_pcm(4'h0);

        // After sending a valid PCM, the decoder should process it and produce a valid predictor.
        // Wait for outValid to confirm processing.
        wait_out_valid();

        // ------------------------------------------------------------
        // Scenario 2: not_ready_when_predictor_valid
        // After processing a sample, predValid should be 1 (predictor valid).
        // inReady should be deasserted (0) because it's holding a valid predictor.
        // ------------------------------------------------------------
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After processing a sample, inReady should be 0 (not_ready_when_predictor_valid). Got: %b", inReady);
        end

        // Send second PCM sample while inReady is 0.
        // The decoder should still accept and process it.
        send_pcm(4'h1);

        // Wait for outValid to confirm processing.
        wait_out_valid();

        // After processing, predictor should be valid again, so inReady should be 0.
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After processing second sample, inReady should be 0 (not_ready_when_predictor_valid). Got: %b", inReady);
        end

        // Verify that loading state again clears the valid predictor and asserts inReady.
        load_state(16'h0000, 7'h00);

        // After state load, predValid should be 0, so inReady should be 1.
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After second state load, inReady should be 1 (ready_when_no_predictor). Got: %b", inReady);
        end

        // Send a sample to make predictor valid again
        send_pcm(4'h2);
        wait_out_valid();

        // Now inReady should be 0 again
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After processing third sample, inReady should be 0 (not_ready_when_predictor_valid). Got: %b", inReady);
        end

        // Additional check: inReady should be 1 immediately after reset even before any state load
        apply_reset();
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After second reset, inReady should be 1 (ready_when_no_predictor). Got: %b", inReady);
        end

        // All checks passed
        $display("PASS: [REQ_INPUT_READY]");
        $finish;
    end

endmodule
