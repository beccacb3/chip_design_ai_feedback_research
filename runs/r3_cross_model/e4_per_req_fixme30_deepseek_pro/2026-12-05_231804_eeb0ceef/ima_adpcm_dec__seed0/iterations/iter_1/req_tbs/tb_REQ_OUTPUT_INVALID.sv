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
        inPredictSamp <= 16'h0000;
        inStepIndex   <= 7'h00;
        @(posedge clock);
    endtask

    // Task to send a valid PCM sample
    task automatic send_pcm(input [3:0] pcm);
        // Wait until DUT is ready
        while (!inReady) begin
            @(posedge clock);
        end
        inPCM   <= pcm;
        inValid <= 1'b1;
        @(posedge clock);
        inPCM   <= 4'h0;
        inValid <= 1'b0;
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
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
        // Test: [REQ_OUTPUT_INVALID] no_predictor_no_output
        // Description: When the predictor valid flag is not set (and reset
        // is not asserted), the output valid flag is cleared, indicating
        // that no new output sample is available.
        // ------------------------------------------------------------

        // Scenario 1: After reset, predictor should not be valid,
        // so outValid must be 0.
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After reset, outValid expected 0 but got %b", outValid);
        end

        // Wait several cycles after reset to ensure outValid stays 0
        // when no state load or input data is provided.
        repeat(5) @(posedge clock);
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After reset with no state load, outValid expected 0 but got %b", outValid);
        end

        // Scenario 2: During state load assertion (before clock edge),
        // the predictor has not yet been updated, so predValid should
        // still be 0 and outValid should be 0.
        inPredictSamp = 16'h1234;
        inStepIndex   = 7'h10;
        inStateLoad   = 1'b1;
        #1; // Allow combinational logic to settle
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] During state load assertion (before clock), outValid expected 0 but got %b", outValid);
        end

        // Complete the state load
        @(posedge clock);
        inStateLoad   <= 1'b0;
        inPredictSamp <= 16'h0000;
        inStepIndex   <= 7'h00;

        // Scenario 3: After state load is clocked, the predictor becomes
        // valid. However, outValid may not assert until an actual ADPCM
        // sample is decoded. The specification states predValid indicates
        // when predictorSamp has been updated and is valid for generating
        // an output sample. The actual outValid assertion may require
        // decoding an input sample. We verify that after providing input,
        // outValid behaves correctly.
        @(posedge clock);

        // Send a valid PCM sample to trigger actual decoding
        send_pcm(4'h5);

        // After decoding a sample, outValid should be 1
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After decoding first PCM sample, outValid expected 1 but got %b", outValid);
        end

        // Scenario 4: Apply reset again to clear predictor valid flag,
        // then verify outValid is 0.
        apply_reset();
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After second reset, outValid expected 0 but got %b", outValid);
        end

        // Scenario 5: Simultaneous reset and state load.
        // Reset should dominate and clear predValid, making outValid 0.
        inPredictSamp = 16'h9ABC;
        inStepIndex   = 7'h30;
        inStateLoad   = 1'b1;
        reset         = 1'b1;
        #1;
        // During reset, outValid should be 0 regardless of state load
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] During simultaneous reset and state load, outValid expected 0 but got %b", outValid);
        end
        @(posedge clock);
        reset         <= 1'b0;
        inStateLoad   <= 1'b0;
        inPredictSamp <= 16'h0000;
        inStepIndex   <= 7'h00;

        // After reset deassertion, predValid should still be 0
        // (reset cleared it), so outValid should be 0.
        @(posedge clock);
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After simultaneous reset and state load, outValid expected 0 but got %b", outValid);
        end

        // Scenario 6: Load state, then apply reset in the next cycle
        // to verify predValid clears and outValid goes to 0.
        load_state(16'h5678, 7'h20);
        // After state load, predictor is valid but no output yet
        // until we decode a sample. Apply reset to clear it.
        apply_reset();
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After reset following state load, outValid expected 0 but got %b", outValid);
        end

        // Scenario 7: Verify outValid remains 0 after reset with
        // no subsequent state load or input for many cycles.
        repeat(10) @(posedge clock);
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After extended idle post-reset, outValid expected 0 but got %b", outValid);
        end

        // All scenarios passed
        $display("PASS: [REQ_OUTPUT_INVALID]");
        $finish;
    end

endmodule
