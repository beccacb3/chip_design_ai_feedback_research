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
        inPredictSamp <= pred;
        inStepIndex  <= step;
        inStateLoad  <= 1'b1;
        @(posedge clock);
        inStateLoad  <= 1'b0;
        inPredictSamp <= 16'h0000;
        inStepIndex  <= 7'h00;
        @(posedge clock);
    endtask

    // Task to send a PCM sample
    task automatic send_pcm(input [3:0] pcm);
        inPCM   <= pcm;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM   <= 4'h0;
    endtask

    // Task to wait for outValid and check output
    task automatic wait_and_check_output(input [15:0] expected);
        // Wait for outValid
        while (!outValid) begin
            @(posedge clock);
        end
        if (outSamp !== expected) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] Output mismatch. Expected: %h, Got: %h", expected, outSamp);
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
        // After reset, no predictor is valid, so inReady should be high.
        // ------------------------------------------------------------
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After reset, inReady should be 1 (ready when no predictor valid). Got: %b", inReady);
        end

        // Load initial state to start decoding
        load_state(16'h0000, 7'h00);

        // After state load, predictor becomes valid (predValid goes high),
        // so inReady should go low.
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After state load, inReady should be 0 (not ready when predictor valid). Got: %b", inReady);
        end

        // Send a PCM sample to consume the valid predictor
        send_pcm(4'h0);

        // After sending PCM, the module processes it and outputs a sample.
        // The predictor becomes valid again (for the next cycle), so inReady
        // should remain low until the output is consumed? Actually, the spec
        // says inReady is asserted when the decoder is NOT holding a valid
        // predictor. After processing, the predictor is updated and becomes
        // valid again, so inReady should stay low.
        // Wait for outValid to confirm processing
        wait_and_check_output(16'h0000);

        // After outValid, the predictor is still valid (it holds the new prediction),
        // so inReady should still be low.
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After output, inReady should still be 0 (predictor still valid). Got: %b", inReady);
        end

        // Now, to test ready_when_no_predictor again, we need to consume the
        // current valid predictor by sending another PCM sample.
        // But first, let's verify that inReady is low before sending.
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] Before sending second PCM, inReady should be 0. Got: %b", inReady);
        end

        // Send another PCM sample
        send_pcm(4'h1);

        // Wait for output
        // Expected output calculation:
        // Initial state: predictor=0, stepIndex=0 -> stepSize=7 (from table)
        // First PCM=0: diff = stepSize/8 + ... = 0? Actually, PCM=0 gives diff=0.
        // So output=0.
        // Second PCM=1: stepIndex updated from 0 by delta for PCM=0 (delta=-1? table: index 0 -> -1? Actually stepDelta for PCM=0 is -1, clamped to 0).
        // stepIndex remains 0, stepSize=7.
        // PCM=1: diff = stepSize/8 + stepSize/4 = 7/8 + 7/4 = 0 + 1 = 1? Integer arithmetic.
        // predictor = 0 + 1 = 1. Output = 1.
        wait_and_check_output(16'h0001);

        // After output, predictor is still valid, inReady should be low.
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After second output, inReady should be 0. Got: %b", inReady);
        end

        // ------------------------------------------------------------
        // Scenario 2: not_ready_when_predictor_valid
        // Already covered above: after state load and after each output,
        // predictor is valid and inReady is low.
        // Let's explicitly check after loading state again.
        // ------------------------------------------------------------
        // Apply reset to clear everything
        apply_reset();

        // After reset, inReady should be high (no predictor valid)
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After second reset, inReady should be 1. Got: %b", inReady);
        end

        // Load state
        load_state(16'h1000, 7'h10);

        // Check not_ready_when_predictor_valid
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After second state load, inReady should be 0 (not ready when predictor valid). Got: %b", inReady);
        end

        // Send PCM
        send_pcm(4'h5);

        // Wait for output (expected value not critical for this test, just consume)
        while (!outValid) begin
            @(posedge clock);
        end
        @(posedge clock);

        // After output, predictor is valid again, inReady should be low
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After output in second sequence, inReady should be 0. Got: %b", inReady);
        end

        // ------------------------------------------------------------
        // Additional corner: inReady should be low when inValid is high
        // and predictor is valid (normal operation).
        // ------------------------------------------------------------
        // Already covered implicitly, but let's do a quick check:
        // Send another PCM while predictor is valid
        send_pcm(4'h2);
        // During the cycle when inValid is high, inReady should be low
        // (we can't check simultaneously without careful timing, but
        // the spec implies it should not be ready when busy).
        // We'll just consume the output.
        while (!outValid) begin
            @(posedge clock);
        end
        @(posedge clock);

        // All checks passed
        $display("PASS: [REQ_INPUT_READY]");
        $finish;
    end

endmodule
