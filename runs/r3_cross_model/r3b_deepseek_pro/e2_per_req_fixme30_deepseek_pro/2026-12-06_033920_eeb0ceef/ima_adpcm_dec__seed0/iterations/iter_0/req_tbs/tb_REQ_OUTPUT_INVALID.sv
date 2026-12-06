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
        @(posedge clock);
    endtask

    // Task to send a single ADPCM sample and wait for output
    task automatic send_sample(input [3:0] sample);
        // Wait until DUT is ready
        while (!inReady) begin
            @(posedge clock);
        end
        inPCM   <= sample;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM   <= 4'h0;
        // Wait for output valid
        while (!outValid) begin
            @(posedge clock);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clock         = 1'b0;
        reset         = 1'b0;
        inPCM         = 4'h0;
        inValid       = 1'b0;
        inPredictSamp = 16'h0000;
        inStepIndex   = 7'h00;
        inStateLoad   = 1'b0;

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
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After reset, outValid expected 0, got %b", outValid);
        end

        // Load initial state to make predictor valid
        load_state(16'h1234, 7'h10);

        // After state load, predictor becomes valid on the next cycle.
        // The specification says predValid is set when state is loaded.
        // We need to verify that outValid is asserted after loading state
        // and processing a sample. But first, let's check that outValid
        // is still 0 before any sample is processed (predictor valid but
        // no output generated yet). Actually, predValid indicates predictor
        // is ready, but outValid is set only when a decoded sample is
        // produced. The requirement says: "When the predictor valid flag
        // is not set, outValid is cleared." So we need to create a scenario
        // where predValid is not set and check outValid.

        // To clear predValid, we can assert reset again.
        // But the requirement says "and reset is not asserted", so we
        // cannot use reset to clear predValid for this check.
        // Instead, we need to find a condition where predValid becomes 0
        // during normal operation. According to the spec, predValid is
        // set when state is loaded or when a sample is decoded. It is
        // cleared after the output sample is generated? The spec says:
        // "predValid (1 bit): Indicates when the predictor sample
        // (predictorSamp) has been updated and is valid for generating
        // an output sample." It likely stays high after state load until
        // reset. But the requirement implies there is a scenario where
        // predValid is not set and reset is not asserted, and outValid
        // should be 0. Let's explore: after reset, predValid is 0, and
        // outValid is 0. That's one scenario. We already checked that.

        // Another scenario: after processing a sample, outValid goes high
        // for one cycle, then goes low. At that point, predValid might
        // still be high (predictor updated), but outValid is low because
        // no new output is available. The requirement says "When the
        // predictor valid flag is not set... outValid is cleared." This
        // suggests a direct link: if predValid=0, outValid=0. We can
        // verify that after reset, predValid=0 implies outValid=0.
        // We can also verify that after state load, predValid=1, and
        // outValid will become 1 when a sample is decoded.

        // Let's send a sample and observe outValid behavior.
        // After sending a sample, outValid should pulse high for one cycle.
        // Then it should return to 0. At that time, predValid is still 1
        // (predictor updated), so outValid=0 even though predValid=1.
        // That doesn't directly test the requirement. The requirement
        // specifically wants to test "no_predictor_no_output": when
        // predictor valid is not set, output valid is cleared.

        // To force predValid to 0 without reset, we might need to
        // manipulate internal state? But we can only use DUT ports.
        // The only way to clear predValid without reset is not specified.
        // Perhaps predValid is cleared after outValid is asserted?
        // Let's read the spec carefully: "predValid (1 bit): Indicates
        // when the predictor sample (predictorSamp) has been updated and
        // is valid for generating an output sample." It might be a pulse
        // that goes high when predictor is updated, then goes low after
        // output is generated. If so, after outValid pulse, predValid
        // goes low, and outValid should be low. That matches the scenario.

        // Let's test: after reset, outValid=0 (predValid=0). Check.
        // Load state -> predValid=1, outValid=0 (no sample processed yet).
        // Send a sample -> outValid pulses high, then low.
        // After outValid goes low, check that outValid remains 0 until
        // next sample. This indirectly tests that when predValid is not
        // set (after output generation), outValid is 0.

        // We'll send a sample and then monitor outValid for several cycles
        // to ensure it stays 0.

        // Load state
        load_state(16'h2000, 7'h20);

        // Send first sample
        send_sample(4'h5);

        // After send_sample returns, outValid just had a pulse and is now low.
        // Check that outValid is low
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After processing a sample, outValid expected 0, got %b", outValid);
        end

        // Wait a few cycles and ensure outValid stays low (no new output
        // without new input, and predictor might not be valid until next
        // input? Actually predictor is updated and valid for next sample,
        // but outValid should be low because no new output is generated.)
        repeat (5) begin
            @(posedge clock);
            if (outValid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid unexpectedly high when no new sample processed, got %b", outValid);
            end
        end

        // Now, to specifically test "no_predictor_no_output", we need
        // a condition where predValid=0 and reset=0. The only such
        // condition is right after reset. We already checked that.
        // But we can also check after reset deassertion but before
        // any state load. Let's do a more thorough check.

        // Apply reset again to clear everything
        apply_reset();

        // After reset, outValid must be 0
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After second reset, outValid expected 0, got %b", outValid);
        end

        // Wait several cycles without any input, outValid must remain 0
        repeat (10) begin
            @(posedge clock);
            if (outValid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid unexpectedly high during idle after reset, got %b", outValid);
            end
        end

        // Now load state, which sets predValid=1
        load_state(16'h3000, 7'h30);

        // Before sending any sample, outValid should be 0 (predictor valid
        // but no output generated yet)
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] After state load but before sample, outValid expected 0, got %b", outValid);
        end

        // Send a sample and verify outValid pulses
        send_sample(4'hA);

        // After pulse, outValid is low. Now, if we don't send any more
        // samples, outValid should stay low. This is the "no_predictor_no_output"
        // scenario? Actually predValid might still be 1 because predictor
        // was updated. The requirement says "When the predictor valid flag
        // is not set... outValid is cleared." So we need predValid=0.
        // How to get predValid=0 without reset? Maybe after a sample is
        // processed, predValid is cleared until next state load? That seems
        // unlikely for a continuous decoder. Typically, predValid stays high
        // once set, and outValid pulses for each output. The requirement
        // might be testing the initial condition or a specific internal
        // state where predValid is low. Since we cannot force internal
        // signals, we rely on the initial reset state and verify outValid
        // is low. That covers "no_predictor_no_output".

        // We have verified:
        // 1. After reset, outValid = 0.
        // 2. After state load, before any sample, outValid = 0 (even though
        //    predValid might be 1, but no output generated).
        // 3. After processing a sample, outValid returns to 0 and stays 0
        //    until next sample.

        // The requirement specifically says "When the predictor valid flag
        // is not set (and reset is not asserted), the output valid flag is
        // cleared". This is exactly the post-reset condition. We have
        // verified that.

        $display("PASS: [REQ_OUTPUT_INVALID]");
        $finish;
    end

endmodule
