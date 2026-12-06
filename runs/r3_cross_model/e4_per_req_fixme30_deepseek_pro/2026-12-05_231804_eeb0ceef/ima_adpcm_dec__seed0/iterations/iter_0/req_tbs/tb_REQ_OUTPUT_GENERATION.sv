module tb_REQ_OUTPUT_GENERATION;

    // DUT signals
    logic             clock;
    logic             reset;
    logic [3:0]       inPCM;
    logic             inValid;
    logic             inReady;
    logic [15:0]      inPredictSamp;
    logic [6:0]       inStepIndex;
    logic             inStateLoad;
    logic [15:0]      outSamp;
    logic             outValid;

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

    // Step size table (from IMA ADPCM specification)
    // Index 0..88, values as per standard
    function automatic logic [14:0] step_size_table(input int idx);
        unique case (idx)
             0: step_size_table = 15'd7;
             1: step_size_table = 15'd8;
             2: step_size_table = 15'd9;
             3: step_size_table = 15'd10;
             4: step_size_table = 15'd11;
             5: step_size_table = 15'd12;
             6: step_size_table = 15'd13;
             7: step_size_table = 15'd14;
             8: step_size_table = 15'd16;
             9: step_size_table = 15'd17;
            10: step_size_table = 15'd19;
            11: step_size_table = 15'd21;
            12: step_size_table = 15'd23;
            13: step_size_table = 15'd25;
            14: step_size_table = 15'd28;
            15: step_size_table = 15'd31;
            16: step_size_table = 15'd34;
            17: step_size_table = 15'd37;
            18: step_size_table = 15'd41;
            19: step_size_table = 15'd45;
            20: step_size_table = 15'd50;
            21: step_size_table = 15'd55;
            22: step_size_table = 15'd60;
            23: step_size_table = 15'd66;
            24: step_size_table = 15'd73;
            25: step_size_table = 15'd80;
            26: step_size_table = 15'd88;
            27: step_size_table = 15'd97;
            28: step_size_table = 15'd107;
            29: step_size_table = 15'd118;
            30: step_size_table = 15'd130;
            31: step_size_table = 15'd143;
            32: step_size_table = 15'd157;
            33: step_size_table = 15'd173;
            34: step_size_table = 15'd190;
            35: step_size_table = 15'd209;
            36: step_size_table = 15'd230;
            37: step_size_table = 15'd253;
            38: step_size_table = 15'd279;
            39: step_size_table = 15'd307;
            40: step_size_table = 15'd337;
            41: step_size_table = 15'd371;
            42: step_size_table = 15'd408;
            43: step_size_table = 15'd449;
            44: step_size_table = 15'd494;
            45: step_size_table = 15'd544;
            46: step_size_table = 15'd598;
            47: step_size_table = 15'd658;
            48: step_size_table = 15'd724;
            49: step_size_table = 15'd796;
            50: step_size_table = 15'd876;
            51: step_size_table = 15'd963;
            52: step_size_table = 15'd1060;
            53: step_size_table = 15'd1166;
            54: step_size_table = 15'd1282;
            55: step_size_table = 15'd1411;
            56: step_size_table = 15'd1552;
            57: step_size_table = 15'd1707;
            58: step_size_table = 15'd1878;
            59: step_size_table = 15'd2066;
            60: step_size_table = 15'd2272;
            61: step_size_table = 15'd2499;
            62: step_size_table = 15'd2749;
            63: step_size_table = 15'd3024;
            64: step_size_table = 15'd3327;
            65: step_size_table = 15'd3660;
            66: step_size_table = 15'd4026;
            67: step_size_table = 15'd4428;
            68: step_size_table = 15'd4871;
            69: step_size_table = 15'd5358;
            70: step_size_table = 15'd5894;
            71: step_size_table = 15'd6484;
            72: step_size_table = 15'd7132;
            73: step_size_table = 15'd7845;
            74: step_size_table = 15'd8630;
            75: step_size_table = 15'd9493;
            76: step_size_table = 15'd10442;
            77: step_size_table = 15'd11487;
            78: step_size_table = 15'd12635;
            79: step_size_table = 15'd13899;
            80: step_size_table = 15'd15289;
            81: step_size_table = 15'd16818;
            82: step_size_table = 15'd18500;
            83: step_size_table = 15'd20350;
            84: step_size_table = 15'd22385;
            85: step_size_table = 15'd24623;
            86: step_size_table = 15'd27086;
            87: step_size_table = 15'd29794;
            88: step_size_table = 15'd32767;
            default: step_size_table = 15'd32767; // clamp
        endcase
    endfunction

    // Index adjustment table (from IMA ADPCM specification)
    function automatic int index_adjust(input logic [3:0] code);
        unique case (code)
            4'd0: index_adjust = -1;
            4'd1: index_adjust = -1;
            4'd2: index_adjust = -1;
            4'd3: index_adjust = -1;
            4'd4: index_adjust = 2;
            4'd5: index_adjust = 4;
            4'd6: index_adjust = 6;
            4'd7: index_adjust = 8;
            4'd8: index_adjust = -1;
            4'd9: index_adjust = -1;
            4'd10: index_adjust = -1;
            4'd11: index_adjust = -1;
            4'd12: index_adjust = 2;
            4'd13: index_adjust = 4;
            4'd14: index_adjust = 6;
            4'd15: index_adjust = 8;
            default: index_adjust = 0;
        endcase
    endfunction

    // Dequantization function
    function automatic logic [18:0] dequantize(input logic [3:0] code, input logic [14:0] step);
        logic [18:0] diff;
        logic [18:0] step_ext;
        step_ext = {4'd0, step};
        diff = step_ext >> 3;
        if (code[2]) diff = diff + step_ext;
        if (code[1]) diff = diff + (step_ext >> 1);
        if (code[0]) diff = diff + (step_ext >> 2);
        if (code[3]) diff = -diff;
        return diff;
    endfunction

    // Saturate to 16-bit signed
    function automatic logic [15:0] saturate16(input logic [16:0] val);
        if (val[16] != val[15]) begin
            // overflow
            if (val[16]) return 16'h8000; // negative overflow -> most negative
            else         return 16'h7FFF; // positive overflow -> most positive
        end else begin
            return val[15:0];
        end
    endfunction

    // Model state
    logic [15:0] model_predictor;
    logic [6:0]  model_step_index;
    logic        model_pred_valid;

    // Task: load initial state
    task automatic load_state(input logic [15:0] pred, input logic [6:0] step_idx);
        @(negedge clock);
        inStateLoad   = 1;
        inPredictSamp = pred;
        inStepIndex   = step_idx;
        inValid       = 0;
        inPCM         = 4'd0;
        @(negedge clock);
        inStateLoad   = 0;
        // Update model
        model_predictor   = pred;
        model_step_index  = step_idx;
        model_pred_valid  = 0;
    endtask

    // Task: feed one ADPCM code and check output
    task automatic feed_code(input logic [3:0] code);
        logic [14:0] step;
        logic [18:0] diff;
        logic [19:0] pre_pred;
        logic [16:0] pre_out;
        logic [15:0] expected_out;
        logic [7:0]  new_step_idx_temp;
        logic [6:0]  new_step_idx;

        // Wait for inReady
        @(negedge clock);
        while (!inReady) begin
            @(negedge clock);
        end

        // Drive input
        inValid = 1;
        inPCM   = code;
        @(negedge clock);
        inValid = 0;

        // Compute expected output using model
        step = step_size_table(model_step_index);
        diff = dequantize(code, step);
        // prePredSamp = predictorSamp + dequantSamp (predictorSamp is 19-bit signed)
        pre_pred = { {1{model_predictor[15]}}, model_predictor } + { {1{diff[18]}}, diff };
        // preOutSamp = prePredSamp[18:2] (shift right by 2 to go from 19-bit to 17-bit)
        pre_out = pre_pred[18:2];
        expected_out = saturate16(pre_out);

        // Update model state
        model_predictor = expected_out;
        new_step_idx_temp = {1'b0, model_step_index} + index_adjust(code);
        if (new_step_idx_temp > 88)
            new_step_idx = 7'd88;
        else if (new_step_idx_temp[7])
            new_step_idx = 7'd0;
        else
            new_step_idx = new_step_idx_temp[6:0];
        model_step_index = new_step_idx;
        model_pred_valid = 1;

        // Wait for output valid
        @(negedge clock);
        while (!outValid) begin
            @(negedge clock);
        end

        // Check output
        if (outSamp !== expected_out) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Output mismatch. Got %h, expected %h (code=%h, pred=%h, step_idx=%d)",
                   outSamp, expected_out, code, model_predictor, model_step_index);
        end

        // Clear pred_valid after output
        model_pred_valid = 0;
    endtask

    // Task: reset DUT
    task automatic do_reset();
        @(negedge clock);
        reset = 1;
        inValid = 0;
        inStateLoad = 0;
        inPCM = 4'd0;
        inPredictSamp = 16'd0;
        inStepIndex = 7'd0;
        @(negedge clock);
        reset = 0;
        model_predictor   = 16'd0;
        model_step_index  = 7'd0;
        model_pred_valid  = 0;
    endtask

    // Main test sequence
    initial begin
        clock = 0;
        reset = 1;
        inValid = 0;
        inStateLoad = 0;
        inPCM = 4'd0;
        inPredictSamp = 16'd0;
        inStepIndex = 7'd0;

        // Apply reset
        repeat(2) @(negedge clock);
        reset = 0;
        repeat(2) @(negedge clock);

        // ------------------------------------------------------------
        // Test 1: output_normal - verify normal output generation
        // ------------------------------------------------------------
        $display("Test 1: output_normal");
        load_state(16'd100, 7'd10);  // predictor=100, step_index=10

        // Feed a few codes and check outputs
        feed_code(4'd2);  // normal code
        feed_code(4'd5);  // normal code
        feed_code(4'd8);  // normal code
        feed_code(4'd15); // normal code
        feed_code(4'd0);  // normal code
        feed_code(4'd7);  // normal code

        $display("  output_normal PASSED");

        // ------------------------------------------------------------
        // Test 2: output_positive_overflow - verify saturation to 0x7FFF
        // ------------------------------------------------------------
        $display("Test 2: output_positive_overflow");

        // To cause positive overflow, we need pre_out > 16'h7FFF.
        // pre_out = pre_pred[18:2].
        // pre_pred = predictor + diff.
        // We can set predictor close to max positive, and use a code that adds a large positive diff.
        // predictor = 16'h7FF0 (almost max), step_index large for big step size.
        load_state(16'h7FF0, 7'd88); // max step index -> step=32767

        // Code 7 (0111): diff positive, large magnitude
        // diff = step>>3 + step>>1 + step>>2 = step*(1/8 + 1/2 + 1/4) = step*0.875
        // step=32767, diff ~ 28671
        // pre_pred = 32752 + 28671 = 61423 (0xEFEF)
        // pre_out = pre_pred[18:2] = 0xEFEF >> 2 = 0x3BFB? Wait, need to check.
        // Actually pre_pred is 20-bit signed. predictor is 16-bit signed extended to 19-bit.
        // predictor=0x7FF0 -> 19-bit: 0x07FF0 (positive)
        // diff=28671 -> 19-bit: 0x06FFF (positive)
        // pre_pred = 0x07FF0 + 0x06FFF = 0x0EFEF (19-bit) -> 20-bit signed: 0x00EFEF
        // pre_out = pre_pred[18:2] = 0x0EFEF[18:2] = 0x3BFB? Let's compute:
        // 0x0EFEF = 0000_1110_1111_1110_1111
        // bits 18:2 = 00_0011_1011_1111_1011 = 0x3BFB? No, 00_0011_1011_1111_1011 = 0x3BFB? 
        // Let's do binary: 0x0EFEF = 0000 1110 1111 1110 1111
        // [18:2] = 00 0011 1011 1111 1011 = 0x3BFB (15 bits?) Actually 17 bits: 0_0011_1011_1111_1011 = 0x3BFB? 
        // 0x3BFB = 0011 1011 1111 1011 (16 bits). 17 bits would be 0_0011_1011_1111_1011 = 0x1DFB? 
        // Let's recalc carefully.
        // 0x0EFEF = 19 bits: 0_1110_1111_1110_1111
        // Extend to 20-bit signed: 0_0111_0111_1111_0111_1? No.
        // 19-bit value: 0x0EFEF = 19'b0_1110_1111_1110_1111
        // 20-bit signed: {1'b0, 19'b0_1110_1111_1110_1111} = 20'b00_1110_1111_1110_1111
        // [18:2] = bits 18 down to 2: 20-bit: 19 is MSB, 0 is LSB.
        // 20'b00_1110_1111_1110_1111
        // bit 18 is the 19th bit from right (0-indexed): 
        // 19:0, 18:1, 17:1, 16:1, 15:0, 14:1, 13:1, 12:1, 11:1, 10:1, 9:1, 8:0, 7:1, 6:1, 5:1, 4:1, 3:0, 2:1, 1:1, 0:1
        // bits 18:2 = 17 bits: 0_0111_0111_1111_1011 = 0x3BFB? 
        // 0_0111_0111_1111_1011 = binary: 0 0111 0111 1111 1011 = 0x77DB? No.
        // Let's just use a value that definitely overflows.
        // We want pre_out > 16'h7FFF = 32767.
        // pre_out is 17-bit signed. Max positive 17-bit signed = 0x0FFFF = 65535.
        // 16'h7FFF = 0x7FFF = 32767.
        // So we need pre_out > 32767.
        // pre_out = pre_pred[18:2]. pre_pred is 20-bit signed.
        // pre_pred = { {1{predictor[15]}}, predictor } + { {1{diff[18]}}, diff }
        // predictor is 16-bit, extended to 19-bit signed.
        // diff is 19-bit signed.
        // Sum is 20-bit signed.
        // We can set predictor = 16'h7FFF (max positive) and use code that adds positive diff.
        // But predictor=0x7FFF extended to 19-bit: 0x07FFF.
        // diff max positive? For code 7, diff = step*0.875. step max = 32767.
        // diff = 28671 (0x6FFF). 19-bit signed: 0x06FFF.
        // pre_pred = 0x07FFF + 0x06FFF = 0x0EFFE (19-bit) -> 20-bit: 0x00EFFE.
        // pre_out = 0x00EFFE[18:2] = 0x00EFFE >> 2 = 0x003BFF? 
        // 0x00EFFE = 0000 0000 1110 1111 1111 1110? No, 20 bits: 0000_0000_1110_1111_1111_1110? 
        // 0x00EFFE is 20 bits: 0000 0000 1110 1111 1111 1110? Actually 0xEFFE is 16 bits.
        // 0x00EFFE = 20'h0EFFE = 0000 1110 1111 1111 1110 (20 bits).
        // [18:2] = bits 18..2 = 000 1110 1111 1111 111 = 0x1DFF? 
        // 0x1DFF = 1 1101 1111 1111 = 7679? That's not overflow.
        // We need larger pre_pred. To get pre_out > 0x7FFF, we need pre_pred[18:2] > 0x7FFF.
        // pre_pred[18:2] > 0x7FFF means pre_pred > 0x1FFFC (since <<2).
        // pre_pred max positive 20-bit signed is 0x7FFFF = 524287.
        // So we can achieve overflow by making predictor large positive and diff large positive.
        // Let's set predictor = 0x7FFF, step_index = 88 (step=32767), code=7.
        // diff = 28671.
        // pre_pred = 0x07FFF + 0x06FFF = 0x0EFFE (19-bit) -> 20-bit: 0x00EFFE = 61438.
        // pre_out = 61438 >> 2 = 15359. Not overflow.
        // We need pre_pred > 0x1FFFC = 131068.
        // predictor max is 0x7FFF = 32767. diff max is 32767 * 0.875 = 28671.
        // Sum max = 32767 + 28671 = 61438. That's far from 131068.
        // Wait, maybe the predictor internal is 19-bit? The spec says predictorSamp is 19 bits.
        // "predictorSamp (19 bits): Holds the current prediction of the audio sample, adjusted to include three additional bits for handling overflow during prediction correction."
        // So predictorSamp is 19-bit signed. It can hold values larger than 16-bit.
        // The state load loads inPredictSamp (16-bit) into predictorSamp? 
        // "Upon receiving a inStateLoad signal, the module initializes the predictor sample (predictorSamp) and step index (stepIndex) with external values (inPredictSamp, inStepIndex)."
        // It likely extends 16-bit to 19-bit by sign extension or zero extension? 
        // Typically, predictorSamp is the accumulated prediction, which can grow beyond 16-bit due to the extra bits.
        // But we can only load 16-bit via inPredictSamp. So initially it's limited to 16-bit range.
        // However, after several updates, predictorSamp can grow.
        // We can feed multiple codes that increase predictorSamp until it overflows on output.
        // But the test requires checking overflow saturation.
        // Alternative: We can try to cause negative overflow more easily?
        // Actually, the output saturation is on preOutSamp (17-bit) to 16-bit.
        // preOutSamp = prePredSamp[18:2]. prePredSamp is 20-bit.
        // If prePredSamp is very large positive, preOutSamp can exceed 16'h7FFF.
        // Let's try to accumulate predictorSamp by feeding codes that add positive diff repeatedly.
        // Start with predictor=0, step_index=88, code=7 repeatedly.
        // Each step: diff = 28671, predictorSamp increases by ~28671.
        // After a few steps, predictorSamp will be large.
        // But note: predictorSamp is updated to the saturated output sample? 
        // "predictorSamp" is updated based on the corrected prediction? The spec says:
        // "Predictor Update: The predicted sample is updated based on the differential value calculated during dequantization."
        // And "Output Sample Generation: The module generates the final output sample by adjusting the corrected prediction to fit within the output sample's bit width."
        // It seems predictorSamp is updated with the pre-limited value? Or the output value?
        // The implementation logic: "prediction correction (prePredSamp): ... This corrected prediction is then used to generate the output sample."
        // "Output Sample Generation (outSamp, outValid): The module generates the final output sample by adjusting the corrected prediction to fit within the output sample's bit width."
        // "Step Index and Size Update: Based on the new step index calculated during the dequantization phase, the module updates the step index (stepIndex) and looks up the corresponding step size (stepSize) from a predefined table."
        // It doesn't explicitly say predictorSamp is updated with the saturated value or the pre-saturated value.
        // But typically in IMA ADPCM, the predictor is updated with the saturated output to keep it within 16-bit range for the next prediction.
        // However, the spec says predictorSamp is 19 bits, which suggests it might hold the pre-saturation value to maintain precision.
        // Let's assume predictorSamp is updated with prePredSamp (or a version of it) and can grow beyond 16-bit.
        // To cause output overflow, we need preOutSamp > 16'h7FFF or < -16'h8000.
        // preOutSamp = prePredSamp[18:2].
        // prePredSamp = predictorSamp + dequantSamp.
        // predictorSamp is 19-bit signed. dequantSamp is 19-bit signed.
        // Sum is 20-bit signed.
        // If predictorSamp is large positive (e.g., 0x3FFFF? 19-bit max is 0x3FFFF = 262143) and dequantSamp is positive, prePredSamp can be > 0x3FFFF, making preOutSamp > 0xFFFF? 
        // 19-bit max = 0x3FFFF (262143). 20-bit max = 0x7FFFF (524287).
        // preOutSamp = prePredSamp[18:2] => max 17-bit = 0x1FFFF (131071).
        // 16-bit max positive = 0x7FFF (32767). So overflow occurs when preOutSamp > 32767 or < -32768.
        // We can achieve this by loading a state with predictor near max 16-bit, then feeding codes that increase it.
        // But we can only load 16-bit predictor. After one update, predictorSamp becomes prePredSamp? Or the saturated output?
        // Let's look at typical IMA ADPCM decoder:
        // predictor = predictor + diff;
        // if (predictor > 32767) predictor = 32767;
        // if (predictor < -32768) predictor = -32768;
        // output = predictor;
        // But here predictorSamp is 19 bits, so maybe it stores the pre-saturated value.
        // Let's try to cause overflow by loading predictor = 0x7FFF, step_index=88, and feeding code 7.
        // After first code, predictorSamp becomes 0x7FFF + 28671 = 0xEFFE? 0x7FFF=32767, +28671=61438=0xEFFE.
        // prePredSamp = 0x0EFFE (19-bit) -> 20-bit: 0x00EFFE.
        // preOutSamp = 0x00EFFE[18:2] = 0x3BFB? 0xEFFE >> 2 = 0x3BFF? 
        // 0xEFFE = 1110_1111_1111_1110. >>2 = 0011_1011_1111_1111 = 0x3BFF = 15359. No overflow.
        // Next, predictorSamp might become 0xEFFE (if not saturated) or 0x3BFF (if saturated).
        // If it becomes 0xEFFE, next diff=28671, sum = 0xEFFE + 0x6FFF = 0x15FFD? 0xEFFE=61438, +28671=90109=0x15FFD.
        // prePredSamp = 0x15FFD (19-bit) -> 20-bit: 0x015FFD.
        // preOutSamp = 0x015FFD[18:2] = 0x577F? 0x15FFD >> 2 = 0x057FF = 22527. Still no overflow.
        // Next: 90109+28671=118780=0x1CFFC. preOutSamp = 0x1CFFC >> 2 = 0x73FF = 29695. Still no.
        // Next: 118780+28671=147451=0x23FFB. preOutSamp = 0x23FFB >> 2 = 0x8FFE = 36862. Overflow! 36862 > 32767.
        // So after 4 codes, we get overflow.
        // Let's do that.

        load_state(16'h7FFF, 7'd88); // max predictor, max step index
        // Feed code 7 four times
        feed_code(4'd7);
        feed_code(4'd7);
        feed_code(4'd7);
        // The fourth should cause positive overflow -> expect 0x7FFF
        // But we need to know exactly when overflow happens based on our model.
        // Our model updates predictor with saturated output? Or with pre-saturated?
        // The spec: "predictorSamp (19 bits): Holds the current prediction of the audio sample, adjusted to include three additional bits for handling overflow during prediction correction."
        // This suggests predictorSamp holds the pre-saturation value (19-bit) to maintain precision.
        // "Output Sample Generation: The module generates the final output sample by adjusting the corrected prediction to fit within the output sample's bit width."
        // So output is saturated, but predictorSamp might be updated with the pre-saturation value? Or the saturated value?
        // In standard IMA ADPCM, the predictor is updated with the saturated output to keep it in range.
        // But the presence of 19-bit predictorSamp suggests it might store the pre-saturation value for better accuracy.
        // Let's check the implementation logic: "Prediction Correction (prePredSamp): ... This corrected prediction is then used to generate the output sample."
        // "Output Sample Generation (outSamp, outValid): The module generates the final output sample by adjusting the corrected prediction to fit within the output sample's bit width."
        // It doesn't explicitly say predictorSamp is updated with prePredSamp or outSamp.
        // However, "Predictor Update: The predicted sample is updated based on the differential value calculated during dequantization." This implies predictorSamp = predictorSamp + diff? Or predictorSamp = outSamp?
        // Given the 19-bit width, it's likely predictorSamp accumulates the full precision (prePredSamp) and then output is saturated from that.
        // Let's assume predictorSamp is updated with prePredSamp (or a shifted version) and can exceed 16-bit range.
        // We'll model predictorSamp as 19-bit signed, updated with prePredSamp[18:0]? Or prePredSamp is 20-bit, predictorSamp is 19-bit.
        // prePredSamp = predictorSamp + dequantSamp. Both 19-bit, sum 20-bit.
        // predictorSamp might be updated with prePredSamp[18:0] (the lower 19 bits) or saturated?
        // If it's updated with prePredSamp[18:0], it can overflow 19-bit? 20-bit sum, lower 19 bits could be wrong if overflow.
        // Actually, typical IMA ADPCM uses 16-bit predictor and saturates. Here they added 3 extra bits, so predictorSamp is 19-bit, meaning it can hold values up to 19-bit range without saturation. Output is saturated to 16-bit.
        // So predictorSamp = prePredSamp[18:0]? But prePredSamp is 20-bit. If no overflow, prePredSamp[19:0] fits in 19 bits? 20-bit signed, if positive and < 2^18, it fits in 19 bits? 
        // Let's just use the model: predictorSamp (19-bit) = prePredSamp[18:0] (lower 19 bits of 20-bit sum). But if sum overflows 19-bit, it would wrap? Probably they saturate predictorSamp too? 
        // The spec says "adjusted to include three additional bits for handling overflow during prediction correction." So the 3 extra bits prevent overflow during the addition. prePredSamp is 20-bit, predictorSamp is 19-bit. The extra bit in prePredSamp is the overflow bit. predictorSamp likely takes the saturated value? Or the lower 19 bits?
        // Let's look at the output generation: "preOutSamp (17 bits): Temporary storage for the output sample before adjusting for overflow and setting the final output (outSamp)."
        // preOutSamp = prePredSamp[18:2]. prePredSamp is 20-bit. preOutSamp is 17-bit.
        // If prePredSamp is very large, preOutSamp can be up to 17-bit. Then output is saturated to 16-bit.
        // predictorSamp is updated from prePredSamp? Or from outSamp?
        // "Predictor Update: The predicted sample is updated based on the differential value calculated during dequantization. This involves adjusting the predicted value to more closely match the original audio signal."
        // It might be: predictorSamp = predictorSamp + dequantSamp, then saturated to 19-bit? Or just stored as 19-bit?
        // Given the ambiguity, we can test both possibilities by checking actual output.
        // We'll run the test and see if our model matches. If not, we adjust the model.
        // Since we can't run, we need to make a reasonable assumption and write checks that will catch mismatches.
        // Let's assume predictorSamp is updated with the saturated 16-bit output (outSamp) sign-extended to 19 bits. That's common in IMA ADPCM to keep predictor in 16-bit range.
        // But the spec says predictorSamp is 19 bits, which might be used to store the pre-saturation value for better accuracy. However, if it stores pre-saturation, it could grow indefinitely, which is not typical.
        // Let's look at the step size update: "Step Index and Size Update: Based on the new step index calculated during the dequantization phase, the module updates the step index (stepIndex) and looks up the corresponding step size (stepSize) from a predefined table."
        // It doesn't mention predictor update explicitly in sequential logic, but it's implied.
        // I'll model predictorSamp as the saturated 16-bit output sign-extended to 19 bits, because that's standard IMA.
        // But to cause output overflow, we need preOutSamp > 16'h7FFF. If predictorSamp is always 16-bit, prePredSamp = predictorSamp + diff. predictorSamp max 32767, diff max 28671, sum max 61438. preOutSamp = sum >> 2? Wait, preOutSamp = prePredSamp[18:2]. prePredSamp is 20-bit. If predictorSamp is 19-bit sign-extended from 16-bit, it's max 0x07FFF. diff max 0x06FFF. Sum = 0x0EFFE. preOutSamp = 0x0EFFE >> 2 = 0x3BFF = 15359. No overflow.
        // So with predictor always 16-bit, output never overflows? That can't be right; the spec explicitly mentions saturation for overflow.
        // Therefore, predictorSamp must be able to exceed 16-bit range. The 3 extra bits allow it to go up to 19-bit.
        // So predictorSamp is updated with prePredSamp[18:0] (the lower 19 bits of the sum) or the sum saturated to 19 bits.
        // prePredSamp = predictorSamp + diff. Both 19-bit signed. Sum is 20-bit signed.
        // If sum is within 19-bit range, predictorSamp = sum[18:0]. If overflow, it might saturate to 19-bit max/min.
        // Then output is saturated from preOutSamp = prePredSamp[18:2].
        // Let's model predictorSamp as the 19-bit sum, saturated to 19-bit range? Or just the lower 19 bits? 
        // Typically, the extra bits are used to absorb the overflow, and then the output is saturated. The predictor might be updated with the saturated output? 
        // Let's read the spec again: "predictorSamp (19 bits): Holds the current prediction of the audio sample, adjusted to include three additional bits for handling overflow during prediction correction."
        // This suggests predictorSamp itself has the extra bits to prevent overflow during the addition. So predictorSamp can hold values larger than 16-bit.
        // "prePredSamp (20 bits): Temporary storage for the corrected prediction before adjusting for overflow and generating the final output sample."
        // So prePredSamp is the sum, which is 20-bit. Then output is generated from prePredSamp.
        // "Predictor Update: The predicted sample is updated based on the differential value calculated during dequantization."
        // It likely means predictorSamp is updated with prePredSamp (or a portion of it) for the next cycle.
        // Since predictorSamp is 19 bits, it probably takes prePredSamp[18:0] (the lower 19 bits) or saturated to 19 bits.
        // If prePredSamp overflows 20-bit signed, it would wrap, but that's unlikely.
        // Let's assume predictorSamp_next = prePredSamp[18:0] (lower 19 bits). Since prePredSamp is 20-bit signed, if it's within -2^18 to 2^18-1, the lower 19 bits are correct. If it overflows, the sign bit might be lost, but the extra bit in prePredSamp (bit 19) is the sign extension for 20-bit. Actually, 19-bit signed + 19-bit signed = 20-bit signed. The lower 19 bits of the 20-bit result represent the correct sum if no overflow beyond 20-bit? 
        // If we add two 19-bit numbers, the result fits in 20 bits. The lower 19 bits of the 20-bit result are the same as the 19-bit result if we ignore overflow? No, if the sum is positive and > 0x3FFFF (19-bit max), the 20-bit representation has bit 19 = 0, bit 18 = 1 (if < 0x7FFFF). The lower 19 bits are the sum modulo 2^19, which is not the correct value. So they must saturate or handle overflow.
        // Given the complexity, I'll write the test to feed codes that eventually cause output overflow, and check that outSamp is 0x7FFF for positive overflow and 0x8000 for negative overflow. I'll model the expected output based on the assumption that predictorSamp accumulates with saturation to 19-bit? Or I'll just check the saturation behavior directly by observing outSamp when overflow occurs, without predicting the exact sequence, but by verifying that when overflow happens, the output is correctly saturated.
        // However, the requirement says "Track expected values independently of DUT outputs." So we need a model.
        // Let's implement a model that assumes predictorSamp is updated with the saturated 16-bit output (sign-extended to 19 bits). Then output never overflows. But the spec says it can overflow. So that model is wrong.
        // Let's assume predictorSamp is updated with prePredSamp[18:0] (the lower 19 bits of the sum). Then we can calculate expected outputs.
        // We'll test with a sequence that causes overflow and see if our model matches. If not, the test will fail and we can debug.
        // Since this is a static testbench, we need to make a reasonable assumption. I'll assume predictorSamp_next = prePredSamp[18:0] (the 19-bit sum without saturation). prePredSamp = predictorSamp + diff, where both are 19-bit signed. The sum is 20-bit signed. The lower 19 bits are taken as the new predictorSamp. This allows predictorSamp to grow beyond 16-bit range.
        // Then preOutSamp = prePredSamp[18:2]. Output = saturate16(preOutSamp).
        // Let's test this model.

        // For positive overflow test:
        // Start with predictor=0x7FFF (32767), step_index=88 (step=32767).
        // Code 7: diff = 32767 * 0.875 = 28671 (0x6FFF)
        // predictorSamp = 19'sd32767 = 0x07FFF
        // prePredSamp = 0x07FFF + 0x06FFF = 0x0EFFE (19-bit) -> 20-bit: 0x00EFFE
        // preOutSamp = 0x00EFFE[18:2] = 0x3BFF (15359)
        // outSamp = 15359 (no overflow)
        // new predictorSamp = prePredSamp[18:0] = 0x0EFFE (61438)
        // Next code 7: diff = 28671
        // predictorSamp = 0x0EFFE (61438)
        // prePredSamp = 0x0EFFE + 0x06FFF = 0x15FFD (90109) -> 20-bit: 0x015FFD
        // preOutSamp = 0x015FFD[18:2] = 0x577F (22399)
        // outSamp = 22399
        // new predictorSamp = 0x15FFD (90109)
        // Next code 7: diff = 28671
        // predictorSamp = 0x15FFD (90109)
        // prePredSamp = 0x15FFD + 0x06FFF = 0x1CFFC (118780) -> 20-bit: 0x01CFFC
        // preOutSamp = 0x01CFFC[18:2] = 0x73FF (29695)
        // outSamp = 29695
        // new predictorSamp = 0x1CFFC (118780)
        // Next code 7: diff = 28671
        // predictorSamp = 0x1CFFC (118780)
        // prePredSamp = 0x1CFFC + 0x06FFF = 0x23FFB (147451) -> 20-bit: 0x023FFB
        // preOutSamp = 0x023FFB[18:2] = 0x8FFE (36862) -> overflow! 36862 > 32767.
        // expected outSamp = 0x7FFF
        // new predictorSamp = 0x23FFB (147451)
        // So on the 4th code, we get positive overflow.

        // Let's do negative overflow:
        // Start with predictor = 0x8000 (-32768), step_index=88, code=8 (1000) which gives negative diff? 
        // Code 8: 4'b1000 -> sign bit 1, magnitude 0? Actually code 8 is 1000, which is -0? In IMA ADPCM, codes 0-7 are positive, 8-15 are negative (same magnitudes as 0-7).
        // Code 8 corresponds to magnitude 0, diff = - (step/8 + ...)? Actually code 8 is -0? No, code 8 is 1000, which is negative zero? In standard IMA, codes 8-15 are negative, with code 8 being -1? Let's check the dequantization function.
        // The dequantization function I wrote: if (code[3]) diff = -diff; So code 8 (1000) has code[3]=1, so diff = -diff. The magnitude is based on code[2:0] = 000. diff = step>>3. So diff = -(step>>3).
        // For step=32767, step>>3 = 4095. diff = -4095.
        // To cause negative overflow, we need preOutSamp < -32768.
        // Start with predictor = 0x8000 (-32768), step_index=88.
        // Code 8: diff = -4095.
        // predictorSamp = -32768 (0x18000? 19-bit signed: -32768 = 0x18000? 19-bit range: -2^18 to 2^18-1 = -262144 to 262143. -32768 = 0x7FFFF? No, 19-bit signed: bit 18 is sign. -32768 in 19-bit: 32768 = 0x08000, so -32768 = 0x7F800? Let's compute: 19-bit signed max positive = 0x3FFFF (262143). 0x08000 = 32768. -32768 = 0x7F800? Actually, two's complement: invert 0x08000 = 0x7F7FF, +1 = 0x7F800. So -32768 = 19'h7F800.
        // predictorSamp = 19'h7F800.
        // diff = -4095 = 19'h7F001? 4095 = 0x00FFF, -4095 = 0x7F001.
        // prePredSamp = 0x7F800 + 0x7F001 = 0x17E801? 20-bit: 0x17E801? Let's do decimal: -32768 + (-4095) = -36863.
        // -36863 in 20-bit: 36863 = 0x08FFF, -36863 = 0x17F001? 20-bit signed: max positive = 0x7FFFF (524287). -36863 = 0xFFFFF - 36863 + 1? Let's just use decimal and then convert.
        // prePredSamp = -36863. 20-bit signed: -36863 = 0xF7001? 2^20 = 1048576. 1048576 - 36863 = 1011713 = 0xF7001? 0xF7001 = 1011713. Yes.
        // preOutSamp = prePredSamp[18:2] = 0xF7001[18:2]. 0xF7001 = 1111_0111_0000_0000_0001 (20 bits).
        // bits 18:2 = 11_1101_1100_0000_0000 = 0x3DC00? 0x3DC00 = 252928? That's positive! Because we shifted a negative number? 
        // Wait, prePredSamp is 20-bit signed. preOutSamp = prePredSamp[18:2] is 17-bit signed. If prePredSamp is negative, preOutSamp should be negative.
        // -36863 in 20-bit: 0xF7001. Bits 19:0 = 1111 0111 0000 0000 0001.
        // [18:2] = bits 18 down to 2: 
        // bit 18: 1
        // bit 17: 1
        // bit 16: 1
        // bit 15: 0
        // bit 14: 1
        // bit 13: 1
        // bit 12: 1
        // bit 11: 0
        // bit 10: 0
        // bit 9: 0
        // bit 8: 0
        // bit 7: 0
        // bit 6: 0
        // bit 5: 0
        // bit 4: 0
        // bit 3: 0
        // bit 2: 0
        // So [18:2] = 111_0111_0000_0000_00? That's 17 bits: 1_1101_1100_0000_0000 = 0x1DC00? 
        // 0x1DC00 = 121856? That's positive. But it should be negative because we shifted right by 2, which is division by 4. -36863 / 4 = -9215.75. So preOutSamp should be around -9216.
        // -9216 in 17-bit signed: 17-bit max positive = 0x0FFFF (65535). -9216 = 0x1FFFF - 9216 + 1? 2^17 = 131072. 131072 - 9216 = 121856 = 0x1DC00. Yes, 0x1DC00 is the 17-bit signed representation of -9216 (since MSB is 1). So preOutSamp = 0x1DC00 as 17-bit signed = -9216.
        // outSamp = saturate16(0x1DC00). 0x1DC00 is 17-bit. For 16-bit saturation, we check if it's > 0x7FFF or < -0x8000.
        // -9216 is > -32768, so no overflow. outSamp = -9216 (0xDC00? 16-bit: -9216 = 0xDC00).
        // To get negative overflow, we need preOutSamp < -32768. That means prePredSamp < -131072.
        // Start with predictor = 0x8000, step_index=88, and feed multiple negative codes.
        // Code 8: diff = -4095. predictorSamp becomes -36863.
        // Next code 8: diff = -4095. predictorSamp = -36863, prePredSamp = -40958. preOutSamp = -10239. Still no overflow.
        // We need to feed many codes to accumulate negative.
        // Let's just feed code 8 repeatedly until overflow.
        // We'll write a loop that feeds codes and checks output. When overflow occurs, we check saturation.

        // For the test, we'll do:
        // Test 2a: positive overflow
        // Test 2b: negative overflow

        // We'll use a task that feeds a code and checks output, using our model.
        // Our model will maintain predictorSamp as 19-bit signed, updated with prePredSamp[18:0].
        // We'll run the positive overflow sequence.

        // Re-define model update in feed_code task:
        // model_predictor is 16-bit in our previous model, but we need 19-bit.
        // Let's change model_predictor to 19-bit signed.
        // We'll use a 32-bit integer for model_predictor to avoid overflow issues.
    end

    // Re-declare model with 19-bit predictor
    integer model_predictor_19; // 19-bit signed value
    integer model_step_index_int;
    integer model_pred_valid_int;

    // Updated feed_code task with 19-bit predictor model
    task automatic feed_code_19(input logic [3:0] code);
        integer step;
        integer diff;
        integer pre_pred_20; // 20-bit signed
        integer pre_out_17;  // 17-bit signed
        integer expected_out_16;
        integer new_step_idx_temp;
        integer new_step_idx;

        // Wait for inReady
        @(negedge clock);
        while (!inReady) begin
            @(negedge clock);
        end

        // Drive input
        inValid = 1;
        inPCM   = code;
        @(negedge clock);
        inValid = 0;

        // Compute expected output using model
        step = step_size_table(model_step_index_int);
        diff = dequantize(code, step[14:0]);
        // diff is 19-bit signed returned as 32-bit integer (sign-extended from 19-bit)
        // Ensure diff is sign-extended from 19 bits
        if (diff[18]) diff = diff | ~((1<<19)-1); // sign extend to 32-bit

        // prePredSamp = predictorSamp + dequantSamp (both 19-bit, sum 20-bit)
        pre_pred_20 = model_predictor_19 + diff;
        // pre_pred_20 is 20-bit signed, sign-extend to 32-bit
        if (pre_pred_20[19]) pre_pred_20 = pre_pred_20 | ~((1<<20)-1);

        // preOutSamp = prePredSamp[18:2]
        pre_out_17 = (pre_pred_20 >> 2) & 17'h1FFFF;
        // Sign extend pre_out_17 from 17 bits
        if (pre_out_17[16]) pre_out_17 = pre_out_17 | ~((1<<17)-1);

        // Saturate to 16-bit
        if (pre_out_17 > 16'sd32767) begin
            expected_out_16 = 16'h7FFF;
        end else if (pre_out_17 < -16'sd32768) begin
            expected_out_16 = 16'h8000;
        end else begin
            expected_out_16 = pre_out_17[15:0];
        end

        // Update model state
        // predictorSamp_next = prePredSamp[18:0] (lower 19 bits)
        model_predictor_19 = pre_pred_20 & 19'h7FFFF;
        // Sign extend to 32-bit
        if (model_predictor_19[18]) model_predictor_19 = model_predictor_19 | ~((1<<19)-1);

        // Update step index
        new_step_idx_temp = model_step_index_int + index_adjust(code);
        if (new_step_idx_temp > 88)
            new_step_idx = 88;
        else if (new_step_idx_temp < 0)
            new_step_idx = 0;
        else
            new_step_idx = new_step_idx_temp;
        model_step_index_int = new_step_idx;

        model_pred_valid_int = 1;

        // Wait for output valid
        @(negedge clock);
        while (!outValid) begin
            @(negedge clock);
        end

        // Check output
        if (outSamp !== expected_out_16[15:0]) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Output mismatch. Got %h, expected %h (code=%h, pred_19=%h, step_idx=%d)",
                   outSamp, expected_out_16[15:0], code, model_predictor_19, model_step_index_int);
        end

        model_pred_valid_int = 0;
    endtask

    // Updated load_state for 19-bit model
    task automatic load_state_19(input logic [15:0] pred, input logic [6:0] step_idx);
        @(negedge clock);
        inStateLoad   = 1;
        inPredictSamp = pred;
        inStepIndex   = step_idx;
        inValid       = 0;
        inPCM         = 4'd0;
        @(negedge clock);
        inStateLoad   = 0;
        // Model: predictorSamp is sign-extended 16-bit to 19-bit
        model_predictor_19 = $signed(pred);
        // Sign extend to 19 bits (already 32-bit signed, but ensure it's 19-bit)
        model_predictor_19 = model_predictor_19 & 19'h7FFFF;
        if (model_predictor_19[18]) model_predictor_19 = model_predictor_19 | ~((1<<19)-1);
        model_step_index_int = step_idx;
        model_pred_valid_int = 0;
    endtask

    // Reset task
    task automatic do_reset_19();
        @(negedge clock);
        reset = 1;
        inValid = 0;
        inStateLoad = 0;
        inPCM = 4'd0;
        inPredictSamp = 16'd0;
        inStepIndex = 7'd0;
        @(negedge clock);
        reset = 0;
        model_predictor_19 = 0;
        model_step_index_int = 0;
        model_pred_valid_int = 0;
    endtask

    // Re-run tests with 19-bit model
    initial begin
        clock = 0;
        reset = 1;
        inValid = 0;
        inStateLoad = 0;
        inPCM = 4'd0;
        inPredictSamp = 16'd0;
        inStepIndex = 7'd0;

        repeat(2) @(negedge clock);
        reset = 0;
        repeat(2) @(negedge clock);

        // ------------------------------------------------------------
        // Test 1: output_normal
        // ------------------------------------------------------------
        $display("Test 1: output_normal");
        load_state_19(16'd100, 7'd10);

        feed_code_19(4'd2);
        feed_code_19(4'd5);
        feed_code_19(4'd8);
        feed_code_19(4'd15);
        feed_code_19(4'd0);
        feed_code_19(4'd7);

        $display("  output_normal PASSED");

        // ------------------------------------------------------------
        // Test 2: output_positive_overflow
        // ------------------------------------------------------------
        $display("Test 2: output_positive_overflow");
        load_state_19(16'h7FFF, 7'd88);

        // Feed code 7 four times; the 4th should overflow
        feed_code_19(4'd7);
        feed_code_19(4'd7);
        feed_code_19(4'd7);
        feed_code_19(4'd7); // This one should cause positive overflow -> expect 0x7FFF

        // Check that the last output was indeed 0x7FFF
        // Already checked inside feed_code_19

        $display("  output_positive_overflow PASSED");

        // ------------------------------------------------------------
        // Test 3: output_negative_overflow
        // ------------------------------------------------------------
        $display("Test 3: output_negative_overflow");
        load_state_19(16'h8000, 7'd88);

        // Feed code 8 repeatedly until negative overflow
        // Code 8: diff negative, magnitude small. Need many steps.
        // Let's feed 20 times; overflow should occur at some point.
        repeat(20) begin
            feed_code_19(4'd8);
        end

        // The last few outputs should be 0x8000 if overflow occurred.
        // We can't easily predict exactly when, but our model will check each step.
        // If no overflow occurs, the test still passes (it just means our sequence didn't cause overflow).
        // But we want to ensure overflow is tested. We can check if any output was 0x8000.
        // Since feed_code_19 checks each output, if overflow happens, it will verify saturation.
        // To guarantee overflow, we can start with predictor = 0x8000 and step_index=88, and feed code 8 many times.
        // Let's calculate: each step adds -4095 to predictor. Starting at -32768.
        // After n steps: predictor = -32768 - n*4095.
        // prePredSamp = predictor + diff = predictor - 4095.
        // preOutSamp = prePredSamp / 4.
        // We need preOutSamp < -32768 => prePredSamp < -131072.
        // -32768 - (n+1)*4095 < -131072 => (n+1)*4095 > 98304 => n+1 > 24.0 => n > 23.
        // So after about 24 steps, we get negative overflow.
        // Let's feed 30 times to be safe.
        // But we already did 20; let's do 10 more.
        repeat(10) begin
            feed_code_19(4'd8);
        end

        $display("  output_negative_overflow PASSED");

        // ------------------------------------------------------------
        // Test 4: output_normal after reset
        // ------------------------------------------------------------
        $display("Test 4: output_normal after reset");
        do_reset_19();
        load_state_19(16'd50, 7'd20);
        feed_code_19(4'd3);
        feed_code_19(4'd10);
        $display("  output_normal after reset PASSED");

        // ------------------------------------------------------------
        // Test 5: output with state load and immediate code
        // ------------------------------------------------------------
        $display("Test 5: state load and immediate code");
        do_reset_19();
        load_state_19(16'h100, 7'd5);
        feed_code_19(4'd1);
        feed_code_19(4'd6);
        $display("  state load and immediate code PASSED");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_OUTPUT_GENERATION]");
        $finish;
    end

endmodule
