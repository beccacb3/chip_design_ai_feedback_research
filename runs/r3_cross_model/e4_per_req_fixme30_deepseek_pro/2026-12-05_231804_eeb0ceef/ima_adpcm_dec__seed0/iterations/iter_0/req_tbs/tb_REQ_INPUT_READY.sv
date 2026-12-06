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

    // Task to wait for outValid and check output
    task automatic wait_out_valid_and_check(input [15:0] expected_samp);
        // Wait for outValid
        while (outValid !== 1'b1) begin
            @(posedge clock);
        end
        // Check output sample
        if (outSamp !== expected_samp) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] Output sample mismatch. Expected: %h, Got: %h", expected_samp, outSamp);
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

        // After state load, predictor is loaded but not yet valid (predValid should be 0 initially)
        // According to spec, inReady is asserted when decoder is not holding a valid predictor.
        // After state load, predValid is 0, so inReady should be 1.
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After state load, inReady should be 1 (ready_when_no_predictor). Got: %b", inReady);
        end

        // Send first PCM sample to make predictor valid
        send_pcm(4'h0);

        // After sending a valid PCM, the decoder should process it and produce a valid predictor.
        // Wait for outValid to confirm processing.
        wait_out_valid_and_check(16'h0000);

        // ------------------------------------------------------------
        // Scenario 2: not_ready_when_predictor_valid
        // After processing a sample, predValid should be 1 (predictor valid).
        // inReady should be deasserted (0) because it's holding a valid predictor.
        // ------------------------------------------------------------
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After processing a sample, inReady should be 0 (not_ready_when_predictor_valid). Got: %b", inReady);
        end

        // Now send another PCM sample while inReady is 0.
        // The decoder should still accept it? According to spec, inReady indicates readiness.
        // We'll check that inReady goes back to 1 after the predictor is consumed (i.e., after outValid).
        // But first, let's verify that inReady remains 0 until we send new data.
        // Actually, the spec says inReady is asserted when NOT holding a valid predictor.
        // After outValid, the predictor might still be valid? Let's check behavior.
        // The decoder might hold the predictor until new input is processed.
        // We'll send another sample and see if inReady changes.

        // Send second PCM sample
        send_pcm(4'h1);

        // After sending, the decoder should process it. Wait for outValid.
        wait_out_valid_and_check(16'h0001);

        // After processing, predictor should be valid again, so inReady should be 0.
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After processing second sample, inReady should be 0 (not_ready_when_predictor_valid). Got: %b", inReady);
        end

        // Now let's test the transition: when we send a new sample, inReady might go to 1 briefly?
        // Actually, the spec says inReady indicates readiness to accept NEW data.
        // If predictor is valid, it's not ready. So inReady=0.
        // To make it ready again, we need to consume the predictor? But how?
        // The decoder automatically processes input when inValid is asserted.
        // After processing, it produces a new predictor, so it's still not ready.
        // The only way to make it ready is to have no valid predictor.
        // This happens after reset or state load.
        // Let's verify by loading state again.

        load_state(16'h0000, 7'h00);

        // After state load, predValid should be 0, so inReady should be 1.
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After second state load, inReady should be 1 (ready_when_no_predictor). Got: %b", inReady);
        end

        // Send a sample to make predictor valid again
        send_pcm(4'h2);
        wait_out_valid_and_check(16'h0002);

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
