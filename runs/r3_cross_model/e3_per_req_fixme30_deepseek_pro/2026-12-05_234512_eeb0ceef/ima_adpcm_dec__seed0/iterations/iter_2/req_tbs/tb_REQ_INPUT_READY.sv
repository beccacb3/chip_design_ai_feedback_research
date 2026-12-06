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

    // Task to send a PCM sample (non-blocking, returns immediately after posedge)
    task automatic send_pcm(input [3:0] pcm);
        inPCM   <= pcm;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM   <= 4'h0;
    endtask

    // Task to wait for outValid and check output
    task automatic wait_and_check_output(input [15:0] expected);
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

        // Send a PCM sample to trigger processing.
        // The DUT may accept the input and begin processing. The specification
        // states inReady is asserted when NOT holding a valid predictor.
        // We verify that inReady is high before sending (ready to accept).
        // After sending, we do NOT assume inReady goes low at a fixed cycle;
        // instead we verify the "not ready" condition by checking that inReady
        // is low at some point while the predictor is being computed (i.e.,
        // before outValid is asserted). We sample inReady on every cycle
        // between inValid and outValid to catch the "not ready" state.
        send_pcm(4'h0);

        // Monitor inReady from the cycle after inValid until outValid.
        // It should be low for at least one cycle while the predictor is valid
        // and not yet output.
        begin
            logic saw_not_ready;
            saw_not_ready = 1'b0;
            // Sample on the first posedge after send_pcm returns
            @(posedge clock);
            while (!outValid) begin
                if (inReady === 1'b0) begin
                    saw_not_ready = 1'b1;
                end
                @(posedge clock);
            end
            if (!saw_not_ready) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] inReady never went low between inValid and outValid (predictor should be valid).");
            end
        end

        // Now outValid is high. Check output value.
        if (outSamp !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] Output mismatch after first PCM. Expected: 0000, Got: %h", outSamp);
        end
        @(posedge clock); // consume outValid cycle

        // After outValid, the predictor has been output. The decoder should now
        // be ready to accept new input data again, so inReady should go high.
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After output consumed, inReady should be 1 (ready for new input). Got: %b", inReady);
        end

        // Send another PCM sample
        send_pcm(4'h1);

        // Monitor inReady again between inValid and outValid
        begin
            logic saw_not_ready;
            saw_not_ready = 1'b0;
            @(posedge clock);
            while (!outValid) begin
                if (inReady === 1'b0) begin
                    saw_not_ready = 1'b1;
                end
                @(posedge clock);
            end
            if (!saw_not_ready) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] inReady never went low between second inValid and outValid.");
            end
        end

        // Check output: initial predictor=0, stepIndex=0 -> stepSize=7
        // PCM=0: diff=0, output=0, stepIndex stays 0
        // PCM=1: diff = stepSize/8 + stepSize/4 = 0 + 1 = 1
        // predictor = 0 + 1 = 1
        if (outSamp !== 16'h0001) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] Output mismatch after second PCM. Expected: 0001, Got: %h", outSamp);
        end
        @(posedge clock);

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

        // Monitor inReady between inValid and outValid
        begin
            logic saw_not_ready;
            saw_not_ready = 1'b0;
            @(posedge clock);
            while (!outValid) begin
                if (inReady === 1'b0) begin
                    saw_not_ready = 1'b1;
                end
                @(posedge clock);
            end
            if (!saw_not_ready) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] inReady never went low in second sequence (not ready when predictor valid).");
            end
        end

        // Wait for output and consume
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

        // Monitor inReady between inValid and outValid
        begin
            logic saw_not_ready;
            saw_not_ready = 1'b0;
            @(posedge clock);
            while (!outValid) begin
                if (inReady === 1'b0) begin
                    saw_not_ready = 1'b1;
                end
                @(posedge clock);
            end
            if (!saw_not_ready) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] inReady never went low after third PCM.");
            end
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
