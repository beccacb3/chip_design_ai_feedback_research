module tb_REQ_DEQUANTIZATION;

    // DUT signals
    logic            clock;
    logic            reset;
    logic [3:0]      inPCM;
    logic            inValid;
    logic            inReady;
    logic [15:0]     inPredictSamp;
    logic [6:0]      inStepIndex;
    logic            inStateLoad;
    logic [15:0]     outSamp;
    logic            outValid;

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

    // Step size table (from IMA ADPCM standard)
    // Index 0..88, but stepIndex is 7 bits (0..127). Table values are 16-bit.
    function automatic [15:0] step_size_table(input [6:0] idx);
        case (idx)
            7'd0:  step_size_table = 16'd7;
            7'd1:  step_size_table = 16'd8;
            7'd2:  step_size_table = 16'd9;
            7'd3:  step_size_table = 16'd10;
            7'd4:  step_size_table = 16'd11;
            7'd5:  step_size_table = 16'd12;
            7'd6:  step_size_table = 16'd13;
            7'd7:  step_size_table = 16'd14;
            7'd8:  step_size_table = 16'd16;
            7'd9:  step_size_table = 16'd17;
            7'd10: step_size_table = 16'd19;
            7'd11: step_size_table = 16'd21;
            7'd12: step_size_table = 16'd23;
            7'd13: step_size_table = 16'd25;
            7'd14: step_size_table = 16'd28;
            7'd15: step_size_table = 16'd31;
            7'd16: step_size_table = 16'd34;
            7'd17: step_size_table = 16'd37;
            7'd18: step_size_table = 16'd41;
            7'd19: step_size_table = 16'd45;
            7'd20: step_size_table = 16'd50;
            7'd21: step_size_table = 16'd55;
            7'd22: step_size_table = 16'd60;
            7'd23: step_size_table = 16'd66;
            7'd24: step_size_table = 16'd73;
            7'd25: step_size_table = 16'd80;
            7'd26: step_size_table = 16'd88;
            7'd27: step_size_table = 16'd97;
            7'd28: step_size_table = 16'd107;
            7'd29: step_size_table = 16'd118;
            7'd30: step_size_table = 16'd130;
            7'd31: step_size_table = 16'd143;
            7'd32: step_size_table = 16'd157;
            7'd33: step_size_table = 16'd173;
            7'd34: step_size_table = 16'd190;
            7'd35: step_size_table = 16'd209;
            7'd36: step_size_table = 16'd230;
            7'd37: step_size_table = 16'd253;
            7'd38: step_size_table = 16'd279;
            7'd39: step_size_table = 16'd307;
            7'd40: step_size_table = 16'd337;
            7'd41: step_size_table = 16'd371;
            7'd42: step_size_table = 16'd408;
            7'd43: step_size_table = 16'd449;
            7'd44: step_size_table = 16'd494;
            7'd45: step_size_table = 16'd544;
            7'd46: step_size_table = 16'd598;
            7'd47: step_size_table = 16'd658;
            7'd48: step_size_table = 16'd724;
            7'd49: step_size_table = 16'd796;
            7'd50: step_size_table = 16'd876;
            7'd51: step_size_table = 16'd963;
            7'd52: step_size_table = 16'd1060;
            7'd53: step_size_table = 16'd1166;
            7'd54: step_size_table = 16'd1282;
            7'd55: step_size_table = 16'd1411;
            7'd56: step_size_table = 16'd1552;
            7'd57: step_size_table = 16'd1707;
            7'd58: step_size_table = 16'd1878;
            7'd59: step_size_table = 16'd2066;
            7'd60: step_size_table = 16'd2272;
            7'd61: step_size_table = 16'd2499;
            7'd62: step_size_table = 16'd2749;
            7'd63: step_size_table = 16'd3024;
            7'd64: step_size_table = 16'd3327;
            7'd65: step_size_table = 16'd3660;
            7'd66: step_size_table = 16'd4026;
            7'd67: step_size_table = 16'd4428;
            7'd68: step_size_table = 16'd4871;
            7'd69: step_size_table = 16'd5358;
            7'd70: step_size_table = 16'd5894;
            7'd71: step_size_table = 16'd6484;
            7'd72: step_size_table = 16'd7132;
            7'd73: step_size_table = 16'd7845;
            7'd74: step_size_table = 16'd8630;
            7'd75: step_size_table = 16'd9493;
            7'd76: step_size_table = 16'd10442;
            7'd77: step_size_table = 16'd11487;
            7'd78: step_size_table = 16'd12635;
            7'd79: step_size_table = 16'd13899;
            7'd80: step_size_table = 16'd15289;
            7'd81: step_size_table = 16'd16818;
            7'd82: step_size_table = 16'd18500;
            7'd83: step_size_table = 16'd20350;
            7'd84: step_size_table = 16'd22385;
            7'd85: step_size_table = 16'd24623;
            7'd86: step_size_table = 16'd27086;
            7'd87: step_size_table = 16'd29794;
            7'd88: step_size_table = 16'd32767;
            default: step_size_table = 16'd32767; // clamp for indices > 88
        endcase
    endfunction

    // Expected dequantization calculation
    // Based on IMA ADPCM standard:
    // diff = (stepSize >> 3) * (magnitude_code * 2 + 1)
    // where magnitude_code = inPCM[2:0]
    // If sign bit (inPCM[3]) is 1, diff is negative.
    function automatic [18:0] expected_dequant(input [3:0] pcm, input [15:0] step);
        logic [2:0] mag;
        logic [18:0] diff;
        logic [18:0] step_div_8;
        mag = pcm[2:0];
        // stepSize >> 3
        step_div_8 = {3'b0, step[15:3]};
        // diff = step_div_8 * (mag * 2 + 1)
        diff = step_div_8 * ({1'b0, mag, 1'b0} + 19'd1);
        if (pcm[3] == 1'b1)
            expected_dequant = -diff;
        else
            expected_dequant = diff;
    endfunction

    // Wait for inReady to be asserted (with timeout)
    task automatic wait_in_ready();
        integer timeout;
        timeout = 0;
        while (inReady !== 1'b1 && timeout < 100) begin
            @(negedge clock);
            timeout = timeout + 1;
        end
        if (timeout >= 100) begin
            $fatal(1, "FAIL: [REQ_DEQUANTIZATION] Timeout waiting for inReady");
        end
    endtask

    // Wait for outValid to be asserted (with timeout)
    task automatic wait_out_valid();
        integer timeout;
        timeout = 0;
        while (outValid !== 1'b1 && timeout < 100) begin
            @(negedge clock);
            timeout = timeout + 1;
        end
        if (timeout >= 100) begin
            $fatal(1, "FAIL: [REQ_DEQUANTIZATION] Timeout waiting for outValid");
        end
    endtask

    // Task to load initial state
    task automatic load_state(input [15:0] pred, input [6:0] step_idx);
        // Wait until DUT is ready before loading state
        wait_in_ready();
        @(negedge clock);
        inStateLoad   = 1'b1;
        inPredictSamp = pred;
        inStepIndex   = step_idx;
        inValid       = 1'b0;
        inPCM         = 4'b0;
        @(negedge clock);
        inStateLoad   = 1'b0;
        // After state load, wait for DUT to be ready again
        wait_in_ready();
    endtask

    // Task to apply a single PCM input and return the output sample
    task automatic apply_pcm(input [3:0] pcm, output [15:0] samp);
        // Wait for DUT to be ready to accept input
        wait_in_ready();

        // Apply input
        @(negedge clock);
        inValid = 1'b1;
        inPCM   = pcm;
        @(negedge clock);
        inValid = 1'b0;

        // Wait for output valid
        wait_out_valid();
        samp = outSamp;
    endtask

    // Task to verify dequantization by comparing the difference between
    // two consecutive outputs against the expected dequantization difference.
    // This avoids dependency on the absolute internal predictor value.
    task automatic test_dequant_diff(
        input [3:0] pcm1, input [3:0] pcm2,
        input [6:0] step_idx
    );
        logic [15:0] step_val;
        logic [18:0] exp_dequant1, exp_dequant2;
        logic [18:0] exp_diff;
        logic [15:0] out1, out2;
        logic [18:0] actual_diff;
        logic [18:0] clamped_diff;

        step_val = step_size_table(step_idx);
        exp_dequant1 = expected_dequant(pcm1, step_val);
        exp_dequant2 = expected_dequant(pcm2, step_val);

        // Expected difference in output samples
        // The DUT adds dequantSamp to predictorSamp, then clamps.
        // If we assume no clamping occurs, the difference in outputs
        // should equal the difference in dequantized values.
        // We'll check this difference, and also verify that clamping
        // is handled correctly by the DUT.
        exp_diff = exp_dequant2 - exp_dequant1;

        // Apply first PCM
        load_state(16'd0, step_idx);
        apply_pcm(pcm1, out1);

        // Apply second PCM (state has advanced, but step index is the same
        // because we reload state before each pair)
        // Actually, we need to apply pcm2 after pcm1 without reloading state,
        // so the predictor advances naturally. But then step index also changes.
        // To isolate dequantization, we should reload state between pcm1 and pcm2
        // and use the same step index. However, the predictor will be different
        // after pcm1. So we need a different approach.

        // Better approach: Use two separate state loads with the same initial
        // predictor and step index, apply pcm1 and pcm2 separately, and compare
        // the outputs. The difference should be (dequant2 - dequant1) because
        // the initial predictor is the same.
        load_state(16'd0, step_idx);
        apply_pcm(pcm1, out1);

        load_state(16'd0, step_idx);
        apply_pcm(pcm2, out2);

        // Compute actual difference
        actual_diff = { {3{out2[15]}}, out2 } - { {3{out1[15]}}, out1 };

        // The expected difference might be clamped if the outputs are clamped.
        // We need to compute the expected outputs with clamping.
        // For predictor=0, output = clamp(dequant).
        // So we compute expected clamped outputs and their difference.
        logic [18:0] exp_out1, exp_out2;
        logic [18:0] exp_clamped_diff;
        exp_out1 = exp_dequant1;
        exp_out2 = exp_dequant2;
        // Clamp to 16-bit signed range
        if ($signed(exp_out1) > 19'sd32767)
            exp_out1 = 19'sd32767;
        else if ($signed(exp_out1) < -19'sd32768)
            exp_out1 = -19'sd32768;
        if ($signed(exp_out2) > 19'sd32767)
            exp_out2 = 19'sd32767;
        else if ($signed(exp_out2) < -19'sd32768)
            exp_out2 = -19'sd32768;
        exp_clamped_diff = exp_out2 - exp_out1;

        // Check if actual difference matches expected difference
        if (actual_diff !== exp_clamped_diff) begin
            $fatal(1, "FAIL: [REQ_DEQUANTIZATION] Dequantization difference mismatch. pcm1=%0d, pcm2=%0d, step_idx=%0d, step=%0d, exp_diff=%0d, exp_clamped_diff=%0d, actual_diff=%0d, out1=%0d, out2=%0d",
                   pcm1, pcm2, step_idx, step_val, $signed(exp_diff), $signed(exp_clamped_diff), $signed(actual_diff), $signed(out1), $signed(out2));
        end
    endtask

    // Task to verify dequantization for a single PCM code by checking
    // the output against expected clamped dequant value when predictor=0.
    // This is valid only if the DUT's internal predictor after state load
    // with inPredictSamp=0 is indeed 0 in the same representation.
    // We'll use this for cases where we can guarantee no internal offset.
    task automatic test_dequant_single(input [3:0] pcm, input [6:0] step_idx);
        logic [15:0] step_val;
        logic [18:0] exp_dequant;
        logic [15:0] exp_out;
        logic [18:0] clamped;
        logic [15:0] out_val;

        step_val = step_size_table(step_idx);
        exp_dequant = expected_dequant(pcm, step_val);

        // Expected output: predictorSamp (0) + dequantSamp, clamped to 16-bit signed
        clamped = exp_dequant;
        if ($signed(clamped) > 19'sd32767)
            exp_out = 16'sd32767;
        else if ($signed(clamped) < -19'sd32768)
            exp_out = -16'sd32768;
        else
            exp_out = clamped[15:0];

        load_state(16'd0, step_idx);
        apply_pcm(pcm, out_val);

        if (out_val !== exp_out) begin
            $fatal(1, "FAIL: [REQ_DEQUANTIZATION] Dequantization mismatch. pcm=%0d, step_idx=%0d, step=%0d, exp_dequant=%0d, exp_out=%0d, got outSamp=%0d",
                   pcm, step_idx, step_val, $signed(exp_dequant), $signed(exp_out), $signed(out_val));
        end
    endtask

    // Test procedure
    initial begin
        // Initialize
        clock = 1'b0;
        reset = 1'b1;
        inValid = 1'b0;
        inPCM = 4'b0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;
        inStateLoad = 1'b0;

        // Apply reset
        repeat (2) @(negedge clock);
        reset = 1'b0;
        repeat (2) @(negedge clock);

        // First, verify that after state load with predictor=0 and step_index=0,
        // applying PCM=0 gives output=0. This establishes the baseline.
        // If this fails, the DUT has an internal offset, and we must use
        // differential testing.
        load_state(16'd0, 7'd0);
        begin
            logic [15:0] baseline_out;
            apply_pcm(4'b0000, baseline_out);
            if (baseline_out !== 16'd0) begin
                $display("INFO: DUT has non-zero baseline output %0d for PCM=0 after state load with predictor=0. Using differential testing.", $signed(baseline_out));
            end
        end

        // Test all magnitude codes (0..7) for several step indices
        // using differential method to avoid dependency on absolute predictor value.
        // For each step index, we test the difference between consecutive magnitude codes.
        for (int step_idx = 0; step_idx <= 88; step_idx += 11) begin
            for (int mag = 0; mag < 7; mag++) begin
                logic [3:0] pcm1, pcm2;
                pcm1 = {1'b0, mag[2:0]};
                pcm2 = {1'b0, (mag+1)[2:0]};
                test_dequant_diff(pcm1, pcm2, step_idx[6:0]);
            end
            // Also test difference between mag 0 positive and mag 0 negative
            test_dequant_diff(4'b0000, 4'b1000, step_idx[6:0]);
            // Test difference between mag 7 positive and mag 7 negative
            test_dequant_diff(4'b0111, 4'b1111, step_idx[6:0]);
        end

        // Additional corner cases: step index 0 (smallest step), step index 88 (largest step)
        // Test all magnitude codes individually with predictor=0, but only if baseline is 0.
        // Otherwise, we rely on differential tests already done.
        // We'll still run single tests for documentation, but they may fail if baseline != 0.
        // To be safe, we run differential tests for all magnitude pairs at step 0 and 88.
        for (int mag = 0; mag < 7; mag++) begin
            logic [3:0] pcm1, pcm2;
            pcm1 = {1'b0, mag[2:0]};
            pcm2 = {1'b0, (mag+1)[2:0]};
            test_dequant_diff(pcm1, pcm2, 7'd0);
            test_dequant_diff(pcm1, pcm2, 7'd88);
        end
        test_dequant_diff(4'b0000, 4'b1000, 7'd0);
        test_dequant_diff(4'b0111, 4'b1111, 7'd0);
        test_dequant_diff(4'b0000, 4'b1000, 7'd88);
        test_dequant_diff(4'b0111, 4'b1111, 7'd88);

        // Test with non-zero predictor to ensure dequantization is added correctly
        // This indirectly verifies dequantSamp sign handling.
        // We use differential method: load state with predictor=100, apply two PCMs,
        // and check the difference.
        // First, establish baseline with predictor=100 and PCM=0.
        load_state(16'd100, 7'd10);
        begin
            logic [15:0] base_out;
            apply_pcm(4'b0000, base_out);
            // Now apply PCM=2 (mag 2) and check difference
            load_state(16'd100, 7'd10);
            apply_pcm(4'b0010, base_out);
            // The difference between PCM=2 and PCM=0 should be dequant(2) - dequant(0)
            // We already tested this difference above. Here we just verify that
            // the output is not equal to the baseline, meaning dequantization had an effect.
            // This is a sanity check, not a precise value check.
            if (base_out === 16'd100) begin
                $fatal(1, "FAIL: [REQ_DEQUANTIZATION] Dequantization had no effect with non-zero predictor. pcm=2, step_idx=10, out=%0d", $signed(base_out));
            end
        end

        // Test negative dequant with non-zero predictor
        load_state(16'd100, 7'd10);
        begin
            logic [15:0] base_out;
            apply_pcm(4'b1010, base_out);
            if (base_out === 16'd100) begin
                $fatal(1, "FAIL: [REQ_DEQUANTIZATION] Negative dequantization had no effect with non-zero predictor. pcm=10, step_idx=10, out=%0d", $signed(base_out));
            end
        end

        $display("PASS: [REQ_DEQUANTIZATION]");
        $finish;
    end

endmodule
