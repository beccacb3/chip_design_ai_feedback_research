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
            default: step_size_table = 15'd32767;
        endcase
    endfunction

    // Index adjustment table (from IMA ADPCM specification)
    function automatic int index_adjust(input logic [3:0] code);
        unique case (code)
            4'd0:  index_adjust = -1;
            4'd1:  index_adjust = -1;
            4'd2:  index_adjust = -1;
            4'd3:  index_adjust = -1;
            4'd4:  index_adjust = 2;
            4'd5:  index_adjust = 4;
            4'd6:  index_adjust = 6;
            4'd7:  index_adjust = 8;
            4'd8:  index_adjust = -1;
            4'd9:  index_adjust = -1;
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
    // Returns 19-bit signed value (as 32-bit integer for ease of use)
    function automatic integer dequantize(input logic [3:0] code, input logic [14:0] step);
        integer diff;
        integer step_ext;
        step_ext = {4'd0, step};
        diff = step_ext >> 3;
        if (code[2]) diff = diff + step_ext;
        if (code[1]) diff = diff + (step_ext >> 1);
        if (code[0]) diff = diff + (step_ext >> 2);
        if (code[3]) diff = -diff;
        return diff;
    endfunction

    // Saturate to 16-bit signed
    function automatic logic [15:0] saturate16(input integer val);
        if (val > 16'sd32767) begin
            return 16'h7FFF;
        end else if (val < -16'sd32768) begin
            return 16'h8000;
        end else begin
            return val[15:0];
        end
    endfunction

    // Sign-extend a 19-bit value (bits 18:0) to 32-bit integer
    function automatic integer sign_extend_19(input integer val);
        if (val[18])
            sign_extend_19 = val | ~((1 << 19) - 1);
        else
            sign_extend_19 = val & ((1 << 19) - 1);
    endfunction

    // Model state: 19-bit predictor (matches DUT's predictorSamp)
    integer model_pred_19;
    integer model_step_index;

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
        // Model: sign-extend 16-bit predictor to 19 bits
        model_pred_19   = sign_extend_19({ {3{pred[15]}}, pred });
        model_step_index = step_idx;
    endtask

    // Task: feed one ADPCM code and check output
    task automatic feed_code(input logic [3:0] code);
        integer step;
        integer diff;
        integer pre_pred_20;
        integer pre_out_17;
        integer expected_out;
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

        // Compute expected output using 19-bit predictor model
        step = step_size_table(model_step_index);
        diff = dequantize(code, step[14:0]);

        // prePredSamp = predictorSamp + dequantSamp (both 19-bit, sum 20-bit)
        pre_pred_20 = model_pred_19 + diff;

        // preOutSamp = prePredSamp[18:2] (arithmetic shift right by 2)
        pre_out_17 = pre_pred_20 >>> 2;

        // Saturate to 16-bit
        expected_out = saturate16(pre_out_17);

        // Update predictorSamp: lower 19 bits of prePredSamp, sign-extended
        model_pred_19 = sign_extend_19(pre_pred_20 & 19'h7FFFF);

        // Update step index
        new_step_idx_temp = model_step_index + index_adjust(code);
        if (new_step_idx_temp > 88)
            new_step_idx = 88;
        else if (new_step_idx_temp < 0)
            new_step_idx = 0;
        else
            new_step_idx = new_step_idx_temp;
        model_step_index = new_step_idx;

        // Wait for output valid
        @(negedge clock);
        while (!outValid) begin
            @(negedge clock);
        end

        // Check output
        if (outSamp !== expected_out[15:0]) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Output mismatch. Got %h, expected %h (code=%h, pred_19=%h, step_idx=%d)",
                   outSamp, expected_out[15:0], code, model_pred_19, model_step_index);
        end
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
        model_pred_19   = 0;
        model_step_index = 0;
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
        load_state(16'd100, 7'd10);

        feed_code(4'd2);
        feed_code(4'd5);
        feed_code(4'd8);
        feed_code(4'd15);
        feed_code(4'd0);
        feed_code(4'd7);

        $display("  output_normal PASSED");

        // ------------------------------------------------------------
        // Test 2: output_positive_overflow - verify saturation to 0x7FFF
        // ------------------------------------------------------------
        $display("Test 2: output_positive_overflow");
        begin
            integer i;
            integer overflow_detected;
            integer step;
            integer diff;
            integer pre_pred_20;
            integer pre_out_17;
            integer exp_out;
            integer new_step_idx_temp;
            integer new_step_idx;
            logic [15:0] expected_outs [$];

            // Load state with maximum positive 16-bit value and max step index
            @(negedge clock);
            inStateLoad   = 1;
            inPredictSamp = 16'h7FFF;
            inStepIndex   = 7'd88;
            inValid       = 0;
            inPCM         = 4'd0;
            @(negedge clock);
            inStateLoad   = 0;

            // Initialize 19-bit model
            model_pred_19   = sign_extend_19({ {3{1'b0}}, 16'h7FFF });
            model_step_index = 88;
            overflow_detected = 0;

            // Feed code 7 multiple times to build up predictor and cause overflow
            for (i = 0; i < 10; i++) begin
                @(negedge clock);
                while (!inReady) begin
                    @(negedge clock);
                end

                inValid = 1;
                inPCM   = 4'd7;
                @(negedge clock);
                inValid = 0;

                step = step_size_table(model_step_index);
                diff = dequantize(4'd7, step[14:0]);

                pre_pred_20 = model_pred_19 + diff;
                pre_out_17 = pre_pred_20 >>> 2;

                if (pre_out_17 > 16'sd32767) begin
                    exp_out = 16'h7FFF;
                    overflow_detected = 1;
                end else if (pre_out_17 < -16'sd32768) begin
                    exp_out = 16'h8000;
                    overflow_detected = 1;
                end else begin
                    exp_out = pre_out_17[15:0];
                end

                model_pred_19 = sign_extend_19(pre_pred_20 & 19'h7FFFF);

                new_step_idx_temp = model_step_index + index_adjust(4'd7);
                if (new_step_idx_temp > 88)
                    new_step_idx = 88;
                else if (new_step_idx_temp < 0)
                    new_step_idx = 0;
                else
                    new_step_idx = new_step_idx_temp;
                model_step_index = new_step_idx;

                expected_outs.push_back(exp_out[15:0]);
            end

            // Read back outputs and check
            for (i = 0; i < 10; i++) begin
                @(negedge clock);
                while (!outValid) begin
                    @(negedge clock);
                end
                if (outSamp !== expected_outs[i]) begin
                    $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Output mismatch in positive overflow test. Got %h, expected %h (step %d)",
                           outSamp, expected_outs[i], i);
                end
            end

            if (!overflow_detected) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Positive overflow was not detected in 10 steps");
            end

            $display("  output_positive_overflow PASSED");
        end

        // ------------------------------------------------------------
        // Test 3: output_negative_overflow - verify saturation to 0x8000
        // ------------------------------------------------------------
        $display("Test 3: output_negative_overflow");
        begin
            integer i;
            integer overflow_detected;
            integer step;
            integer diff;
            integer pre_pred_20;
            integer pre_out_17;
            integer exp_out;
            integer new_step_idx_temp;
            integer new_step_idx;
            logic [15:0] expected_outs [$];

            // Load state with most negative 16-bit value and max step index
            @(negedge clock);
            inStateLoad   = 1;
            inPredictSamp = 16'h8000;
            inStepIndex   = 7'd88;
            inValid       = 0;
            inPCM         = 4'd0;
            @(negedge clock);
            inStateLoad   = 0;

            // Initialize 19-bit model: sign-extend -32768
            model_pred_19   = sign_extend_19({ {3{1'b1}}, 16'h8000 });
            model_step_index = 88;
            overflow_detected = 0;

            // Feed code 8 (negative diff) multiple times to drive predictor negative
            for (i = 0; i < 40; i++) begin
                @(negedge clock);
                while (!inReady) begin
                    @(negedge clock);
                end

                inValid = 1;
                inPCM   = 4'd8;
                @(negedge clock);
                inValid = 0;

                step = step_size_table(model_step_index);
                diff = dequantize(4'd8, step[14:0]);

                pre_pred_20 = model_pred_19 + diff;
                pre_out_17 = pre_pred_20 >>> 2;

                if (pre_out_17 > 16'sd32767) begin
                    exp_out = 16'h7FFF;
                    overflow_detected = 1;
                end else if (pre_out_17 < -16'sd32768) begin
                    exp_out = 16'h8000;
                    overflow_detected = 1;
                end else begin
                    exp_out = pre_out_17[15:0];
                end

                model_pred_19 = sign_extend_19(pre_pred_20 & 19'h7FFFF);

                new_step_idx_temp = model_step_index + index_adjust(4'd8);
                if (new_step_idx_temp > 88)
                    new_step_idx = 88;
                else if (new_step_idx_temp < 0)
                    new_step_idx = 0;
                else
                    new_step_idx = new_step_idx_temp;
                model_step_index = new_step_idx;

                expected_outs.push_back(exp_out[15:0]);
            end

            // Read back outputs and check
            for (i = 0; i < 40; i++) begin
                @(negedge clock);
                while (!outValid) begin
                    @(negedge clock);
                end
                if (outSamp !== expected_outs[i]) begin
                    $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Output mismatch in negative overflow test. Got %h, expected %h (step %d)",
                           outSamp, expected_outs[i], i);
                end
            end

            if (!overflow_detected) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Negative overflow was not detected in 40 steps");
            end

            $display("  output_negative_overflow PASSED");
        end

        // ------------------------------------------------------------
        // Test 4: output_normal after reset
        // ------------------------------------------------------------
        $display("Test 4: output_normal after reset");
        do_reset();
        load_state(16'd50, 7'd20);
        feed_code(4'd3);
        feed_code(4'd10);
        $display("  output_normal after reset PASSED");

        // ------------------------------------------------------------
        // Test 5: state load and immediate code
        // ------------------------------------------------------------
        $display("Test 5: state load and immediate code");
        do_reset();
        load_state(16'h100, 7'd5);
        feed_code(4'd1);
        feed_code(4'd6);
        $display("  state load and immediate code PASSED");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_OUTPUT_GENERATION]");
        $finish;
    end

endmodule
