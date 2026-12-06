module tb_REQ_STEP_DELTA_LOOKUP;

    // DUT interface signals
    reg         clock;
    reg         reset;
    reg  [3:0]  inPCM;
    reg         inValid;
    wire        inReady;
    reg  [15:0] inPredictSamp;
    reg  [6:0]  inStepIndex;
    reg         inStateLoad;
    wire [15:0] outSamp;
    wire        outValid;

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
        inValid <= 1'b0;
        inStateLoad <= 1'b0;
        inPCM <= 4'd0;
        inPredictSamp <= 16'd0;
        inStepIndex <= 7'd0;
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
        inPredictSamp <= 16'd0;
        inStepIndex <= 7'd0;
        @(posedge clock);
    endtask

    // Task to send one ADPCM sample and wait for output
    task automatic send_sample(input [3:0] sample);
        // Wait for inReady
        while (!inReady) begin
            @(posedge clock);
        end
        inPCM <= sample;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'd0;
        // Wait for outValid
        while (!outValid) begin
            @(posedge clock);
        end
    endtask

    // Expected step delta lookup table
    // Codes 0-3: delta = -1 (5'd31 in unsigned representation)
    // Codes 4-7: delta = 2, 4, 6, 8 respectively
    function automatic [4:0] expected_step_delta(input [3:0] code);
        case (code)
            4'd0: expected_step_delta = 5'd31; // -1
            4'd1: expected_step_delta = 5'd31; // -1
            4'd2: expected_step_delta = 5'd31; // -1
            4'd3: expected_step_delta = 5'd31; // -1
            4'd4: expected_step_delta = 5'd2;
            4'd5: expected_step_delta = 5'd4;
            4'd6: expected_step_delta = 5'd6;
            4'd7: expected_step_delta = 5'd8;
            default: expected_step_delta = 5'd0;
        endcase
    endfunction

    // Test procedure
    initial begin
        clock = 1'b0;
        reset = 1'b1;
        inValid = 1'b0;
        inStateLoad = 1'b0;
        inPCM = 4'd0;
        inPredictSamp = 16'd0;
        inStepIndex = 7'd0;

        // Apply reset
        apply_reset();

        // Load initial state with known step index
        // Use step index 0 for simplicity (step size = 7)
        load_state(16'd0, 7'd0);

        // Test all 8 ADPCM codes (0 through 7)
        // For each code, we send the sample and observe the output.
        // The step delta is internal, but we can verify the output
        // sample matches the expected behavior based on the step delta.
        // 
        // The output sample is computed as:
        //   dequantSamp = stepSize * (2*inPCM + 1) / 8  (for inPCM[3]==0)
        //   dequantSamp = stepSize * (2*(inPCM&7) + 1) / 8 (for inPCM[3]==1)
        // Actually, the spec says:
        //   Codes 0-3: negative delta, codes 4-7: positive delta
        //   The step delta is used to update stepIndex.
        //   stepIndex_new = stepIndex + stepDelta
        //   Then stepSize is looked up from table using new stepIndex.
        //
        // To verify step delta, we can check the output sample value
        // after sending a known ADPCM code with a known initial state.
        // The output sample depends on predictorSamp, stepSize, and inPCM.
        // 
        // Let's compute expected output for each code with:
        //   predictorSamp = 0
        //   stepIndex = 0 -> stepSize = 7 (from IMA ADPCM table)
        //
        // For code 0 (inPCM=0, sign=0):
        //   diff = stepSize/8 + stepSize/4 = 7/8 + 7/4 = 0 + 1 = 1? 
        //   Actually: dequant = stepSize/8 + stepSize/4 if bit 0 set, etc.
        //   IMA ADPCM dequantization:
        //     diff = stepSize >> 3
        //     if (inPCM & 1) diff += stepSize >> 2
        //     if (inPCM & 2) diff += stepSize >> 1
        //     if (inPCM & 4) diff += stepSize
        //   For code 0: diff = stepSize >> 3 = 7 >> 3 = 0
        //   Since sign bit (bit 3) is 0, predictorSamp += diff
        //   predictorSamp = 0 + 0 = 0
        //   outSamp = clamp(predictorSamp) = 0
        //
        // For code 1: diff = stepSize>>3 + stepSize>>2 = 0 + 1 = 1
        //   predictorSamp = 0 + 1 = 1, outSamp = 1
        //
        // For code 2: diff = stepSize>>3 + stepSize>>1 = 0 + 3 = 3
        //   predictorSamp = 0 + 3 = 3, outSamp = 3
        //
        // For code 3: diff = stepSize>>3 + stepSize>>2 + stepSize>>1 = 0+1+3=4
        //   predictorSamp = 0 + 4 = 4, outSamp = 4
        //
        // For code 4 (sign=1, magnitude=0): diff = stepSize>>3 = 0
        //   Since sign=1, predictorSamp -= diff = 0 - 0 = 0, outSamp = 0
        //
        // For code 5: diff = 1, predictorSamp = 0 - 1 = -1 -> clamp to -1? 
        //   Actually outSamp is 16-bit signed, so -1 = 16'hFFFF
        //
        // For code 6: diff = 3, predictorSamp = -3 = 16'hFFFD
        //
        // For code 7: diff = 4, predictorSamp = -4 = 16'hFFFC
        //
        // But wait, the step delta affects the NEXT sample's step size.
        // For the current sample, the step size is from the current step index.
        // After output, step index is updated using step delta.
        // So to verify step delta, we need to check the step index update
        // indirectly by observing the output of the NEXT sample.
        //
        // Strategy: Send two samples. First sample sets up the step index
        // based on its code's step delta. Second sample uses the updated
        // step size, and its output reveals the new step size.
        //
        // However, the step delta is purely combinational based on inPCM[2:0].
        // We can verify it by checking the output of the second sample
        // after sending a known first sample.
        //
        // Let's use a two-sample approach:
        // 1. Load state with predictor=0, stepIndex=0
        // 2. Send first sample (code under test) -> this updates stepIndex
        // 3. Send second sample (code 0) -> output depends on new stepSize
        // 4. Compute expected stepIndex after first sample:
        //    stepIndex_new = stepIndex + stepDelta
        //    stepDelta from table: codes 0-3 -> -1, codes 4-7 -> 2,4,6,8
        //    stepIndex is 7-bit, clamped to 0..88
        //    For stepIndex=0, code 0-3: stepIndex_new = 0 + (-1) = -1 -> clamp to 0
        //    code 4: stepIndex_new = 0 + 2 = 2
        //    code 5: stepIndex_new = 0 + 4 = 4
        //    code 6: stepIndex_new = 0 + 6 = 6
        //    code 7: stepIndex_new = 0 + 8 = 8
        // 5. Look up stepSize for new stepIndex from IMA table
        // 6. Compute expected output for second sample (code 0) with that stepSize
        // 7. Compare with actual outSamp

        // IMA ADPCM step size table (partial, indices 0..8)
        // Index: 0->7, 1->8, 2->9, 3->10, 4->11, 5->12, 6->13, 7->14, 8->16
        // We'll use a function to get step size from index.

        // Test each code
        for (int code = 0; code < 8; code++) begin
            automatic logic [3:0]  test_code = code[3:0];
            automatic logic [4:0]  exp_delta;
            automatic logic [6:0]  new_step_index;
            automatic logic [14:0] new_step_size;
            automatic logic [15:0] exp_out;
            automatic logic [18:0] diff;
            automatic logic [18:0] predictor;

            // Load fresh state
            load_state(16'd0, 7'd0);

            // Send first sample (code under test)
            send_sample(test_code);

            // Discard first output (we don't check it directly)
            // outValid is already high, we just need to consume it
            // The send_sample task already waits for outValid

            // Now send second sample (code 0) to probe the new step size
            send_sample(4'd0);

            // Now outSamp holds the result using the updated step size
            // Compute expected values
            exp_delta = expected_step_delta(test_code);

            // Compute new step index after first sample
            // stepIndex starts at 0, stepDelta is signed 5-bit
            // stepDelta = exp_delta, but exp_delta is unsigned 5-bit
            // For codes 0-3, exp_delta = 31 which is -1 in 5-bit signed
            // We need to sign-extend to compute the sum
            if (exp_delta[4] == 1'b1) begin
                // Negative delta (codes 0-3)
                new_step_index = 7'd0 + ($signed({1'b1, exp_delta}) - 7'd32);
            end else begin
                // Positive delta (codes 4-7)
                new_step_index = 7'd0 + {2'd0, exp_delta};
            end

            // Clamp step index to 0..88
            if ($signed(new_step_index) < 0)
                new_step_index = 7'd0;
            else if (new_step_index > 7'd88)
                new_step_index = 7'd88;

            // Get step size from table
            new_step_size = get_step_size(new_step_index);

            // Compute expected output for code 0 with new step size
            // diff = stepSize >> 3
            diff = {4'd0, new_step_size} >> 3;
            // predictor starts at 0 (from first sample's output, which was 0 for code 0-3,
            // but for codes 4-7, first output was negative, so predictor is not 0!
            // Actually, after first sample, predictorSamp is updated.
            // For code 0-3: predictorSamp becomes positive (0,1,3,4)
            // For code 4-7: predictorSamp becomes negative (0,-1,-3,-4)
            // Then second sample (code 0) adds diff to predictorSamp.
            // So we need to track predictorSamp after first sample.
            // Let's compute predictorSamp after first sample.
            // Initial predictorSamp = 0, stepSize = 7
            // For each test_code, compute first output and resulting predictorSamp.
            // Then compute second output with new stepSize.

            // Recompute first sample's effect on predictorSamp
            automatic logic [18:0] first_diff;
            automatic logic [18:0] first_predictor;
            automatic logic [14:0] first_step_size;

            first_step_size = get_step_size(7'd0); // stepIndex=0 -> stepSize=7
            first_diff = compute_diff(test_code, first_step_size);
            if (test_code[3] == 1'b0)
                first_predictor = 19'd0 + first_diff;
            else
                first_predictor = 19'd0 - first_diff;

            // Clamp first_predictor to 16-bit signed range for output
            // But internally it's 19-bit, so no clamping needed for 19-bit
            // outSamp is 16-bit, so it clamps to -32768..32767
            // For our small values, no clamping occurs.

            // Now second sample (code 0) with new_step_size
            automatic logic [18:0] second_diff;
            second_diff = compute_diff(4'd0, new_step_size);
            if (4'd0[3] == 1'b0)
                predictor = first_predictor + second_diff;
            else
                predictor = first_predictor - second_diff;

            // Clamp to 16-bit signed
            if ($signed(predictor) > 32767)
                exp_out = 16'd32767;
            else if ($signed(predictor) < -32768)
                exp_out = 16'h8000; // -32768
            else
                exp_out = predictor[15:0];

            // Check output
            if (outSamp !== exp_out) begin
                $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Code %0d: Expected outSamp=%0d, got %0d. Step delta mismatch.",
                       test_code, $signed(exp_out), $signed(outSamp));
            end

            $display("Code %0d: outSamp=%0d matches expected.", test_code, $signed(outSamp));
        end

        $display("PASS: [REQ_STEP_DELTA_LOOKUP]");
        $finish;
    end

    // Function to get step size from index (IMA ADPCM table)
    function automatic [14:0] get_step_size(input [6:0] index);
        case (index)
            7'd0:  get_step_size = 15'd7;
            7'd1:  get_step_size = 15'd8;
            7'd2:  get_step_size = 15'd9;
            7'd3:  get_step_size = 15'd10;
            7'd4:  get_step_size = 15'd11;
            7'd5:  get_step_size = 15'd12;
            7'd6:  get_step_size = 15'd13;
            7'd7:  get_step_size = 15'd14;
            7'd8:  get_step_size = 15'd16;
            7'd9:  get_step_size = 15'd17;
            7'd10: get_step_size = 15'd19;
            7'd11: get_step_size = 15'd21;
            7'd12: get_step_size = 15'd23;
            7'd13: get_step_size = 15'd25;
            7'd14: get_step_size = 15'd28;
            7'd15: get_step_size = 15'd31;
            7'd16: get_step_size = 15'd34;
            7'd17: get_step_size = 15'd37;
            7'd18: get_step_size = 15'd41;
            7'd19: get_step_size = 15'd45;
            7'd20: get_step_size = 15'd50;
            7'd21: get_step_size = 15'd55;
            7'd22: get_step_size = 15'd60;
            7'd23: get_step_size = 15'd66;
            7'd24: get_step_size = 15'd73;
            7'd25: get_step_size = 15'd80;
            7'd26: get_step_size = 15'd88;
            7'd27: get_step_size = 15'd97;
            7'd28: get_step_size = 15'd107;
            7'd29: get_step_size = 15'd118;
            7'd30: get_step_size = 15'd130;
            7'd31: get_step_size = 15'd143;
            7'd32: get_step_size = 15'd157;
            7'd33: get_step_size = 15'd173;
            7'd34: get_step_size = 15'd190;
            7'd35: get_step_size = 15'd209;
            7'd36: get_step_size = 15'd230;
            7'd37: get_step_size = 15'd253;
            7'd38: get_step_size = 15'd279;
            7'd39: get_step_size = 15'd307;
            7'd40: get_step_size = 15'd337;
            7'd41: get_step_size = 15'd371;
            7'd42: get_step_size = 15'd408;
            7'd43: get_step_size = 15'd449;
            7'd44: get_step_size = 15'd494;
            7'd45: get_step_size = 15'd544;
            7'd46: get_step_size = 15'd598;
            7'd47: get_step_size = 15'd658;
            7'd48: get_step_size = 15'd724;
            7'd49: get_step_size = 15'd796;
            7'd50: get_step_size = 15'd876;
            7'd51: get_step_size = 15'd963;
            7'd52: get_step_size = 15'd1060;
            7'd53: get_step_size = 15'd1166;
            7'd54: get_step_size = 15'd1282;
            7'd55: get_step_size = 15'd1411;
            7'd56: get_step_size = 15'd1552;
            7'd57: get_step_size = 15'd1707;
            7'd58: get_step_size = 15'd1878;
            7'd59: get_step_size = 15'd2066;
            7'd60: get_step_size = 15'd2272;
            7'd61: get_step_size = 15'd2499;
            7'd62: get_step_size = 15'd2749;
            7'd63: get_step_size = 15'd3024;
            7'd64: get_step_size = 15'd3327;
            7'd65: get_step_size = 15'd3660;
            7'd66: get_step_size = 15'd4026;
            7'd67: get_step_size = 15'd4428;
            7'd68: get_step_size = 15'd4871;
            7'd69: get_step_size = 15'd5358;
            7'd70: get_step_size = 15'd5894;
            7'd71: get_step_size = 15'd6484;
            7'd72: get_step_size = 15'd7132;
            7'd73: get_step_size = 15'd7845;
            7'd74: get_step_size = 15'd8630;
            7'd75: get_step_size = 15'd9493;
            7'd76: get_step_size = 15'd10442;
            7'd77: get_step_size = 15'd11487;
            7'd78: get_step_size = 15'd12635;
            7'd79: get_step_size = 15'd13899;
            7'd80: get_step_size = 15'd15289;
            7'd81: get_step_size = 15'd16818;
            7'd82: get_step_size = 15'd18500;
            7'd83: get_step_size = 15'd20350;
            7'd84: get_step_size = 15'd22385;
            7'd85: get_step_size = 15'd24623;
            7'd86: get_step_size = 15'd27086;
            7'd87: get_step_size = 15'd29794;
            7'd88: get_step_size = 15'd32767;
            default: get_step_size = 15'd32767; // clamp to max
        endcase
    endfunction

    // Function to compute dequantized difference
    function automatic [18:0] compute_diff(input [3:0] code, input [14:0] step);
        automatic logic [18:0] diff_val;
        diff_val = {4'd0, step} >> 3; // step/8
        if (code[0]) diff_val += {4'd0, step} >> 2; // step/4
        if (code[1]) diff_val += {4'd0, step} >> 1; // step/2
        if (code[2]) diff_val += {4'd0, step};      // step
        return diff_val;
    endfunction

endmodule
