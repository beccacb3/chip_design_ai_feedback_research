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

    // Task to apply reset and hold for one cycle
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

    // Task to load initial state (predictor and step index)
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

    // Main test sequence
    initial begin
        // Initialize all signals
        clock = 1'b0;
        reset = 1'b1;
        inPCM = 4'h0;
        inValid = 1'b0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        inStateLoad = 1'b0;

        // Apply reset and release
        apply_reset();

        // ------------------------------------------------------------
        // Requirement: [REQ_OUTPUT_INVALID]
        // When the predictor valid flag is not set (and reset is not
        // asserted), the output valid flag is cleared, indicating that
        // no new output sample is available.
        //
        // Scenarios to cover: no_predictor_no_output
        // ------------------------------------------------------------

        // Scenario 1: Immediately after reset deassertion, predictor
        // should not be valid, so outValid must be 0.
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After reset, outValid expected 0 but got %b", outValid);
        end

        // Scenario 2: After reset with no state load or input data,
        // outValid must remain 0 for multiple cycles.
        repeat(5) @(posedge clock);
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After reset with no state load, outValid expected 0 but got %b", outValid);
        end

        // Scenario 3: During state load assertion (combinational, before
        // the clock edge that latches it), the predictor has not yet been
        // updated internally, so predValid should still be 0 and outValid
        // should be 0.
        inPredictSamp = 16'h1234;
        inStepIndex   = 7'h10;
        inStateLoad   = 1'b1;
        #1; // Allow combinational logic to settle
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] During state load assertion (before clock), outValid expected 0 but got %b", outValid);
        end

        // Complete the state load on the next clock edge
        @(posedge clock);
        inStateLoad   <= 1'b0;
        inPredictSamp <= 16'h0000;
        inStepIndex   <= 7'h00;

        // Scenario 4: After state load is clocked, the predictor becomes
        // valid internally. However, the requirement only concerns the
        // case when predValid is NOT set. We now apply reset to clear
        // predValid and verify outValid returns to 0.
        apply_reset();
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After reset following state load, outValid expected 0 but got %b", outValid);
        end

        // Scenario 5: Simultaneous reset and state load.
        // Reset should dominate and keep predValid cleared, making
        // outValid 0 regardless of state load assertion.
        inPredictSamp = 16'h9ABC;
        inStepIndex   = 7'h30;
        inStateLoad   = 1'b1;
        reset         = 1'b1;
        #1;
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

        // Scenario 6: Load state to make predictor valid, then apply
        // reset in the next cycle to verify predValid clears and
        // outValid goes to 0.
        load_state(16'h5678, 7'h20);
        // Predictor is now valid internally, but we do not check
        // outValid=1 here (that is outside this requirement).
        // Apply reset to clear predValid.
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

        // Scenario 8: Load state, then assert reset without a clock
        // edge in between (glitch-like reset assertion). Reset should
        // immediately clear predValid and outValid.
        load_state(16'h3333, 7'h15);
        // Predictor is valid. Assert reset asynchronously in simulation.
        reset <= 1'b1;
        #1;
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After immediate reset assertion post-state-load, outValid expected 0 but got %b", outValid);
        end
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);

        // Scenario 9: After reset, outValid must be 0 even if inValid
        // is asserted with data (no state loaded, predictor invalid).
        inPCM   <= 4'hA;
        inValid <= 1'b1;
        #1;
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] With inValid asserted but no predictor, outValid expected 0 but got %b", outValid);
        end
        @(posedge clock);
        inPCM   <= 4'h0;
        inValid <= 1'b0;

        // All scenarios passed
        $display("PASS: [REQ_OUTPUT_INVALID]");
        $finish;
    end

endmodule
