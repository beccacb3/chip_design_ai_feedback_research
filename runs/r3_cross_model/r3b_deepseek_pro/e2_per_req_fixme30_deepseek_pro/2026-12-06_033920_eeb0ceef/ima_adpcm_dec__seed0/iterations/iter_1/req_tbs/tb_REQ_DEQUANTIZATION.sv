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

    // Task to apply a single PCM input and check dequantization
    // We check the internal dequantSamp signal indirectly by observing
    // the output sample after one cycle. Since dequantSamp is internal,
    // we verify the effect on outSamp.
    // The DUT computes: prePredSamp = predictorSamp + dequantSamp
    // Then outSamp is clamped prePredSamp.
    // To verify dequantSamp, we need to know predictorSamp.
    // We can set predictorSamp to 0 via state load, then apply a PCM,
    // and outSamp should equal clamped dequantSamp (if no overflow).
    // We'll use predictorSamp = 0 and stepIndex values that produce
    // dequantSamp within [-32768, 32767] to avoid clamping.
    task automatic test_dequant(input [3:0] pcm, input [6:0] step_idx);
        logic [15:0] step_val;
        logic [18:0] exp_dequant;
        logic [15:0] exp_out;
        logic [18:0] clamped;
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

        // Check output sample
        if (outSamp !== exp_out) begin
            $fatal(1, "FAIL: [REQ_DEQUANTIZATION] Dequantization mismatch. pcm=%0d, step_idx=%0d, step=%0d, exp_dequant=%0d, exp_out=%0d, got outSamp=%0d",
                   pcm, step_idx, step_val, $signed(exp_dequant), $signed(exp_out), $signed(outSamp));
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

        // Load initial state with predictor = 0
        load_state(16'd0, 7'd0);

        // Test all magnitude codes (0..7) for several step indices
        // We'll test step indices that produce step sizes covering a range
        // to ensure the dequantization formula holds.
        // Magnitude codes: inPCM[2:0] = 0..7, sign bit = 0 (positive)
        // Also test sign bit = 1 (negative)

        // Test positive codes
        for (int step_idx = 0; step_idx <= 88; step_idx += 11) begin
            for (int mag = 0; mag <= 7; mag++) begin
                logic [3:0] pcm;
                pcm = {1'b0, mag[2:0]}; // positive
                // Reload state to reset predictor to 0
                load_state(16'd0, step_idx[6:0]);
                test_dequant(pcm, step_idx[6:0]);
            end
        end

        // Test negative codes
        for (int step_idx = 0; step_idx <= 88; step_idx += 11) begin
            for (int mag = 0; mag <= 7; mag++) begin
                logic [3:0] pcm;
                pcm = {1'b1, mag[2:0]}; // negative
                load_state(16'd0, step_idx[6:0]);
                test_dequant(pcm, step_idx[6:0]);
            end
        end

        // Additional corner cases: step index 0 (smallest step), step index 88 (largest step)
        // magnitude 0 and 7
        load_state(16'd0, 7'd0);
        test_dequant(4'b0000, 7'd0); // mag 0, positive
        load_state(16'd0, 7'd0);
        test_dequant(4'b0111, 7'd0); // mag 7, positive
        load_state(16'd0, 7'd0);
        test_dequant(4'b1000, 7'd0); // mag 0, negative
        load_state(16'd0, 7'd0);
        test_dequant(4'b1111, 7'd0); // mag 7, negative

        load_state(16'd0, 7'd88);
        test_dequant(4'b0000, 7'd88);
        load_state(16'd0, 7'd88);
        test_dequant(4'b0111, 7'd88);
        load_state(16'd0, 7'd88);
        test_dequant(4'b1000, 7'd88);
        load_state(16'd0, 7'd88);
        test_dequant(4'b1111, 7'd88);

        // Test with non-zero predictor to ensure dequantization is added correctly
        // This indirectly verifies dequantSamp sign handling
        load_state(16'd100, 7'd10);
        test_dequant(4'b0010, 7'd10); // positive dequant
        load_state(16'd100, 7'd10);
        test_dequant(4'b1010, 7'd10); // negative dequant

        $display("PASS: [REQ_DEQUANTIZATION]");
        $finish;
    end

endmodule
