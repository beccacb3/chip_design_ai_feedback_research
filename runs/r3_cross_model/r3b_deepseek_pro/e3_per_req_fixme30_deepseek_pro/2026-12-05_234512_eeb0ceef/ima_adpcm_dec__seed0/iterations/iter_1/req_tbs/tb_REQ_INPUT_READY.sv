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
        // After state load, the decoder has initial parameters but no valid
        // predictor yet (no input data has been processed). Therefore, inReady
        // should remain high, indicating readiness to accept input data.
        load_state(16'h0000, 7'h00);

        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After state load, inReady should be 1 (ready to accept input, no valid predictor yet). Got: %b", inReady);
        end

        // Send a PCM sample to trigger processing
        // After sending valid input, the decoder processes it and holds a valid
        // predictor. inReady should go low because the decoder is busy.
        send_pcm(4'h0);

        // After sending PCM, the module should be processing and holding a valid
        // predictor, so inReady should be low.
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After sending PCM, inReady should be 0 (not ready when predictor valid). Got: %b", inReady);
        end

        // Wait for outValid to confirm processing
        wait_and_check_output(16'h0000);

        // After outValid, the predictor has been output. The decoder should now
        // be ready to accept new input data again, so inReady should go high.
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After output consumed, inReady should be 1 (ready for new input). Got: %b", inReady);
        end

        // Send another PCM sample
        send_pcm(4'h1);

        // After sending, inReady should go low again (predictor valid)
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After sending second PCM, inReady should be 0. Got: %b", inReady);
        end

        // Wait for output
        // Expected: initial predictor=0, stepIndex=0 -> stepSize=7
        // PCM=0: diff=0, output=0, stepIndex stays 0
        // PCM=1: diff = stepSize/8 + stepSize/4 = 0 + 1 = 1
        // predictor = 0 + 1 = 1
        wait_and_check_output(16'h0001);

        // After output, inReady should go high again
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After second output, inReady should be 1. Got: %b", inReady);
        end

        // ------------------------------------------------------------
        // Scenario 2: not_ready_when_predictor_valid
        // Verify that inReady is low when the decoder holds a valid predictor.
        // ------------------------------------------------------------
        // Apply reset to clear everything
        apply_reset();

        // After reset, inReady should be high (no predictor valid)
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After second reset, inReady should be 1. Got: %b", inReady);
        end

        // Load state with different initial values
        load_state(16'h1000, 7'h10);

        // After state load, inReady should still be high (no valid predictor yet)
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After second state load, inReady should be 1. Got: %b", inReady);
        end

        // Send PCM to make predictor valid
        send_pcm(4'h5);

        // Check not_ready_when_predictor_valid
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After sending PCM in second sequence, inReady should be 0 (not ready when predictor valid). Got: %b", inReady);
        end

        // Wait for output
        while (!outValid) begin
            @(posedge clock);
        end
        @(posedge clock);

        // After output, inReady should be high again
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After output in second sequence, inReady should be 1. Got: %b", inReady);
        end

        // ------------------------------------------------------------
        // Additional corner: Verify inReady behavior with back-to-back inputs
        // ------------------------------------------------------------
        // Send another PCM while inReady is high
        send_pcm(4'h2);

        // inReady should go low
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After sending third PCM, inReady should be 0. Got: %b", inReady);
        end

        // Wait for output
        while (!outValid) begin
            @(posedge clock);
        end
        @(posedge clock);

        // inReady should go high again
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After third output, inReady should be 1. Got: %b", inReady);
        end

        // All checks passed
        $display("PASS: [REQ_INPUT_READY]");
        $finish;
    end

endmodule
