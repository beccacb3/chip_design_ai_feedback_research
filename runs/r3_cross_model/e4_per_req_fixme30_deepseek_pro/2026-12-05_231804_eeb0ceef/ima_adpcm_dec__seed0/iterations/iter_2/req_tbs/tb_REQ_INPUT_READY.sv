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

    // Task to send a PCM sample and capture inReady in the same cycle
    task automatic send_pcm_and_check_ready(input [3:0] pcm_val, input logic expected_ready);
        inPCM <= pcm_val;
        inValid <= 1'b1;
        @(negedge clock);  // Drive away from posedge to avoid races
        // Sample inReady at the negedge before the DUT samples the input
        if (inReady !== expected_ready) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] When sending PCM, inReady should be %b. Got: %b", expected_ready, inReady);
        end
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'h0;
    endtask

    // Task to wait for outValid assertion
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

        // After state load, predictor is loaded but not yet valid.
        // inReady should be asserted because no valid predictor is held.
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After state load, inReady should be 1 (ready_when_no_predictor). Got: %b", inReady);
        end

        // ------------------------------------------------------------
        // Scenario 2: not_ready_when_predictor_valid
        // When sending a sample while inReady is 1, the DUT accepts it
        // and should deassert inReady because it now holds a valid predictor.
        // Check inReady in the same cycle the sample is sent.
        // ------------------------------------------------------------
        send_pcm_and_check_ready(4'h0, 1'b1);

        // After sending, the DUT is processing. inReady should be 0 now.
        @(negedge clock);
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After sending first sample, inReady should be 0 (not_ready_when_predictor_valid). Got: %b", inReady);
        end
        @(posedge clock);

        // Wait for outValid to confirm processing completed
        wait_out_valid();

        // After outValid, the DUT may or may not be ready again.
        // The spec only requires inReady=0 when holding a valid predictor.
        // We do not check inReady here because the DUT might have already
        // become ready again after outputting the sample.

        // Send second PCM sample. At this point, the DUT may be ready or not.
        // We check inReady just before sending.
        @(negedge clock);
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] Before sending second sample, inReady should be 1 (ready_when_no_predictor). Got: %b", inReady);
        end
        @(posedge clock);

        send_pcm_and_check_ready(4'h1, 1'b1);

        // After sending, inReady should be 0
        @(negedge clock);
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After sending second sample, inReady should be 0 (not_ready_when_predictor_valid). Got: %b", inReady);
        end
        @(posedge clock);

        wait_out_valid();

        // Verify that loading state again clears the valid predictor and asserts inReady.
        load_state(16'h0000, 7'h00);

        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After second state load, inReady should be 1 (ready_when_no_predictor). Got: %b", inReady);
        end

        // Send a sample to make predictor valid again
        send_pcm_and_check_ready(4'h2, 1'b1);

        @(negedge clock);
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After sending third sample, inReady should be 0 (not_ready_when_predictor_valid). Got: %b", inReady);
        end
        @(posedge clock);

        wait_out_valid();

        // Additional check: inReady should be 1 immediately after reset
        apply_reset();
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INPUT_READY] After second reset, inReady should be 1 (ready_when_no_predictor). Got: %b", inReady);
        end

        // All checks passed
        $display("PASS: [REQ_INPUT_READY]");
        $finish;
    end

endmodule
