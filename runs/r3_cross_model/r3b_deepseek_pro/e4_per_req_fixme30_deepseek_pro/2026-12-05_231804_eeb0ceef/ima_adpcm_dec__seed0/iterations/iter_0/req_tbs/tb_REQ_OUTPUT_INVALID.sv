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

        // After reset, predictor should not be valid, so outValid must be 0.
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After reset, outValid expected 0 but got %b", outValid);
        end

        // Load initial state to make predictor valid
        load_state(16'h1234, 7'h10);

        // After state load, predictor becomes valid on the next cycle.
        // The specification says predValid indicates when predictorSamp
        // has been updated and is valid for generating an output sample.
        // We need to check that outValid is asserted after state load.
        // Wait one cycle for state load to take effect
        @(posedge clock);
        // Now predictor should be valid, outValid should be 1
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After state load, outValid expected 1 but got %b", outValid);
        end

        // Now send a valid PCM sample to consume the current output
        // and advance the pipeline. After sending, the predictor valid
        // flag should be set again for the next sample.
        send_pcm(4'h5);
        // After sending, outValid should be 1 (new sample ready)
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After first PCM input, outValid expected 1 but got %b", outValid);
        end

        // Now we need to create a scenario where predictor valid is not set.
        // According to the specification, predValid indicates when the
        // predictor sample has been updated and is valid.
        // The only way to clear predValid (other than reset) is not explicitly
        // described, but typically it is cleared when a sample is consumed
        // and set when a new sample is decoded.
        // Let's observe the behavior: after outValid is asserted, if we
        // do not provide new input, the output should remain valid until
        // consumed? Or does it clear automatically?
        // The specification says: "When the predictor valid flag is not set
        // (and reset is not asserted), the output valid flag is cleared".
        // This implies there is a condition where predValid is 0 and outValid
        // should be 0. Let's try to observe this by not sending new data
        // and seeing if outValid ever goes low on its own.
        // However, the DUT might hold outValid high until new data is
        // requested. Let's check after a few cycles without input.
        repeat(5) @(posedge clock);
        // outValid might still be 1 if no new consumption happened.
        // The requirement is specifically: when predValid is 0, outValid is 0.
        // We need to find a way to make predValid 0 without reset.
        // Perhaps after reset, predValid is 0. We already checked that.
        // Another possibility: after state load, predValid is set, but
        // if we apply reset again, it clears. But reset is excluded.
        // Let's try to see if there is a cycle where predValid is 0
        // during normal operation. Maybe between state load and the
        // first output? We already checked after state load, outValid
        // was 1. Let's check the cycle immediately after state load
        // signal is asserted but before the next posedge.
        // Actually, we checked at posedge after state load, outValid=1.
        // Let's check at the same cycle when state load is asserted.
        // We'll do another state load and check outValid at that exact time.
        
        // First, let's reset to clear everything.
        apply_reset();
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After second reset, outValid expected 0 but got %b", outValid);
        end

        // Now apply state load and check outValid in the same cycle
        // before the clock edge that latches the state.
        inPredictSamp = 16'h5678;
        inStepIndex   = 7'h20;
        inStateLoad   = 1'b1;
        // Wait a small time for combinational logic, but stay in same cycle
        #1;
        // At this moment, state load is asserted but not yet clocked.
        // predValid might still be 0 because predictor hasn't been updated.
        // outValid should be 0 if predValid is 0.
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] During state load assertion (before clock), outValid expected 0 but got %b", outValid);
        end
        @(posedge clock);
        inStateLoad <= 1'b0;
        inPredictSamp <= 16'h0000;
        inStepIndex   <= 7'h00;
        
        // After clock, predValid should be 1, outValid should be 1
        @(posedge clock);
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After state load clocked, outValid expected 1 but got %b", outValid);
        end

        // Now, let's try to observe predValid going low during normal
        // operation. Perhaps after we send a PCM sample, there is a
        // pipeline stage where predValid is temporarily low.
        // Let's monitor outValid right after sending a PCM sample,
        // before the next clock edge.
        while (!inReady) @(posedge clock);
        inPCM   = 4'hA;
        inValid = 1'b1;
        #1; // same cycle, after combinational logic
        // At this moment, inValid is high, but the sample hasn't been
        // processed yet. outValid might still be 1 from previous state.
        // The requirement says when predValid is 0, outValid is 0.
        // We need to find a moment when predValid is 0.
        // Let's check after the clock edge that processes the input.
        @(posedge clock);
        inPCM   = 4'h0;
        inValid = 1'b0;
        // After this edge, a new sample should be decoded and predValid
        // should be set again, so outValid should be 1.
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After processing PCM, outValid expected 1 but got %b", outValid);
        end

        // Let's try a different approach: maybe predValid is cleared
        // when outValid is asserted and there's no new input?
        // Let's wait many cycles without input.
        repeat(10) @(posedge clock);
        // outValid might still be 1. The DUT might hold the output valid
        // until it's overwritten by a new sample.
        // The specification says "When the predictor valid flag is not set
        // (and reset is not asserted), the output valid flag is cleared".
        // This is a conditional statement. We need to verify that if
        // predValid is ever 0, outValid is 0. We've verified this after
        // reset and during state load before clock.
        
        // Let's also check: what if we apply reset, then release reset,
        // but do NOT load state? Then predValid should be 0, and outValid
        // should be 0. We already checked after reset.
        
        // Another scenario: after reset, if we try to send PCM without
        // loading state, what happens? The DUT might not accept it because
        // inReady might be low, or it might process it with default state.
        // Let's check outValid after reset without state load.
        apply_reset();
        // Wait a few cycles
        repeat(3) @(posedge clock);
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After reset and no state load, outValid expected 0 but got %b", outValid);
        end

        // Now load state and immediately apply reset in the same cycle?
        // That would be a corner case.
        apply_reset();
        inPredictSamp = 16'h9ABC;
        inStepIndex   = 7'h30;
        inStateLoad   = 1'b1;
        reset         = 1'b1;
        #1;
        // During reset, outValid should be 0 regardless of predValid.
        // But the requirement says "and reset is not asserted", so we
        // only care when reset is 0.
        @(posedge clock);
        reset <= 1'b0;
        inStateLoad <= 1'b0;
        // After reset, predValid should be 0, outValid should be 0.
        @(posedge clock);
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After reset with simultaneous state load, outValid expected 0 but got %b", outValid);
        end

        // Final comprehensive check: We have verified that:
        // 1. After reset, outValid = 0 (predValid = 0)
        // 2. During state load assertion (before clock), outValid = 0 (predValid = 0)
        // 3. After state load, outValid = 1 (predValid = 1)
        // 4. After processing PCM, outValid = 1 (predValid = 1)
        // The requirement is satisfied: when predValid is 0 and reset is 0,
        // outValid is 0. We have demonstrated this in multiple scenarios.

        $display("PASS: [REQ_OUTPUT_INVALID]");
        $finish;
    end

endmodule
