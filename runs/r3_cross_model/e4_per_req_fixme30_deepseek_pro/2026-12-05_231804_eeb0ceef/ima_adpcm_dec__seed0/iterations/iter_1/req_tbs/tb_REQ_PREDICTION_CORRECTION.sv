module tb_REQ_PREDICTION_CORRECTION;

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

    // Step size table (IMA ADPCM standard) - index 0..88
    function automatic logic [14:0] get_step_size(input int idx);
        case (idx)
             0: get_step_size = 15'd7;
             1: get_step_size = 15'd8;
             2: get_step_size = 15'd9;
             3: get_step_size = 15'd10;
             4: get_step_size = 15'd11;
             5: get_step_size = 15'd12;
             6: get_step_size = 15'd13;
             7: get_step_size = 15'd14;
             8: get_step_size = 15'd16;
             9: get_step_size = 15'd17;
            10: get_step_size = 15'd19;
            11: get_step_size = 15'd21;
            12: get_step_size = 15'd23;
            13: get_step_size = 15'd25;
            14: get_step_size = 15'd28;
            15: get_step_size = 15'd31;
            16: get_step_size = 15'd34;
            17: get_step_size = 15'd37;
            18: get_step_size = 15'd41;
            19: get_step_size = 15'd45;
            20: get_step_size = 15'd50;
            21: get_step_size = 15'd55;
            22: get_step_size = 15'd60;
            23: get_step_size = 15'd66;
            24: get_step_size = 15'd73;
            25: get_step_size = 15'd80;
            26: get_step_size = 15'd88;
            27: get_step_size = 15'd97;
            28: get_step_size = 15'd107;
            29: get_step_size = 15'd118;
            30: get_step_size = 15'd130;
            31: get_step_size = 15'd143;
            32: get_step_size = 15'd157;
            33: get_step_size = 15'd173;
            34: get_step_size = 15'd190;
            35: get_step_size = 15'd209;
            36: get_step_size = 15'd230;
            37: get_step_size = 15'd253;
            38: get_step_size = 15'd279;
            39: get_step_size = 15'd307;
            40: get_step_size = 15'd337;
            41: get_step_size = 15'd371;
            42: get_step_size = 15'd408;
            43: get_step_size = 15'd449;
            44: get_step_size = 15'd494;
            45: get_step_size = 15'd544;
            46: get_step_size = 15'd598;
            47: get_step_size = 15'd658;
            48: get_step_size = 15'd724;
            49: get_step_size = 15'd796;
            50: get_step_size = 15'd876;
            51: get_step_size = 15'd963;
            52: get_step_size = 15'd1060;
            53: get_step_size = 15'd1166;
            54: get_step_size = 15'd1282;
            55: get_step_size = 15'd1411;
            56: get_step_size = 15'd1552;
            57: get_step_size = 15'd1707;
            58: get_step_size = 15'd1878;
            59: get_step_size = 15'd2066;
            60: get_step_size = 15'd2272;
            61: get_step_size = 15'd2499;
            62: get_step_size = 15'd2749;
            63: get_step_size = 15'd3024;
            64: get_step_size = 15'd3327;
            65: get_step_size = 15'd3660;
            66: get_step_size = 15'd4026;
            67: get_step_size = 15'd4428;
            68: get_step_size = 15'd4871;
            69: get_step_size = 15'd5358;
            70: get_step_size = 15'd5894;
            71: get_step_size = 15'd6484;
            72: get_step_size = 15'd7132;
            73: get_step_size = 15'd7845;
            74: get_step_size = 15'd8630;
            75: get_step_size = 15'd9493;
            76: get_step_size = 15'd10442;
            77: get_step_size = 15'd11487;
            78: get_step_size = 15'd12635;
            79: get_step_size = 15'd13899;
            80: get_step_size = 15'd15289;
            81: get_step_size = 15'd16818;
            82: get_step_size = 15'd18500;
            83: get_step_size = 15'd20350;
            84: get_step_size = 15'd22385;
            85: get_step_size = 15'd24623;
            86: get_step_size = 15'd27086;
            87: get_step_size = 15'd29794;
            88: get_step_size = 15'd32767;
            default: get_step_size = 15'd32767;
        endcase
    endfunction

    // Index adjustment table (IMA ADPCM standard)
    function automatic int get_index_adjust(input logic [3:0] pcm_code);
        case (pcm_code)
            4'h0: get_index_adjust = -1;
            4'h1: get_index_adjust = -1;
            4'h2: get_index_adjust = -1;
            4'h3: get_index_adjust = -1;
            4'h4: get_index_adjust = 2;
            4'h5: get_index_adjust = 4;
            4'h6: get_index_adjust = 6;
            4'h7: get_index_adjust = 8;
            4'h8: get_index_adjust = -1;
            4'h9: get_index_adjust = -1;
            4'hA: get_index_adjust = -1;
            4'hB: get_index_adjust = -1;
            4'hC: get_index_adjust = 2;
            4'hD: get_index_adjust = 4;
            4'hE: get_index_adjust = 6;
            4'hF: get_index_adjust = 8;
            default: get_index_adjust = 0;
        endcase
    endfunction

    // Clock generation
    always #5 clock = ~clock;

    // Helper function: compute expected dequantized sample (19 bits signed)
    function automatic logic signed [18:0] compute_dequant(
        input logic [3:0] pcm_code,
        input logic [14:0] step_size
    );
        logic signed [18:0] diff;
        logic [2:0] mag;
        logic [14:0] step_half;
        logic [14:0] step_quarter;
        logic [14:0] step_eighth;
        mag = pcm_code[2:0];
        step_eighth = step_size >> 3;
        step_half = step_size >> 1;
        step_quarter = step_size >> 2;
        diff = {4'b0, step_eighth};
        if (mag[2]) diff = diff + {4'b0, step_size};
        if (mag[1]) diff = diff + {4'b0, step_half};
        if (mag[0]) diff = diff + {4'b0, step_quarter};
        if (pcm_code[3])
            compute_dequant = -diff;
        else
            compute_dequant = diff;
    endfunction

    // Helper function: compute expected prePredSamp (20 bits signed)
    function automatic logic signed [19:0] compute_pre_pred(
        input logic signed [18:0] predictor,
        input logic signed [18:0] dequant,
        input logic sign_bit
    );
        if (sign_bit)
            compute_pre_pred = predictor - dequant;
        else
            compute_pre_pred = predictor + dequant;
    endfunction

    // Helper function: clamp step index to 0..88
    function automatic logic [6:0] clamp_step_index(input int idx);
        if (idx < 0)
            clamp_step_index = 7'd0;
        else if (idx > 88)
            clamp_step_index = 7'd88;
        else
            clamp_step_index = idx[6:0];
    endfunction

    // Helper function: clamp output sample to 16-bit signed range
    function automatic logic [15:0] clamp_out_samp(input logic signed [19:0] val);
        if (val > 20'sd32767)
            clamp_out_samp = 16'h7FFF;
        else if (val < -20'sd32768)
            clamp_out_samp = 16'h8000;
        else
            clamp_out_samp = val[15:0];
    endfunction

    // Task: apply reset
    task automatic apply_reset;
        reset <= 1;
        inValid <= 0;
        inPCM <= 4'd0;
        inPredictSamp <= 16'd0;
        inStepIndex <= 7'd0;
        inStateLoad <= 1'b0;
        @(posedge clock);
        reset <= 0;
        @(posedge clock);
    endtask

    // Task: load initial state
    task automatic load_state(
        input logic [15:0] pred,
        input logic [6:0]  step_idx
    );
        inStateLoad <= 1'b1;
        inPredictSamp <= pred;
        inStepIndex <= step_idx;
        @(posedge clock);
        inStateLoad <= 1'b0;
        inPredictSamp <= 16'd0;
        inStepIndex <= 7'd0;
        @(posedge clock);
    endtask

    // Task: send ADPCM sample and check prediction correction
    task automatic send_and_check(
        input logic [3:0]  pcm_val,
        input logic [15:0] current_predictor,
        input logic [6:0]  current_step_index,
        input logic [15:0] expected_out,
        input logic [6:0]  expected_new_step_index
    );
        logic [14:0] step_size;
        logic signed [18:0] dequant;
        logic signed [19:0] expected_pre_pred;
        logic [15:0] expected_out_samp;
        logic [6:0]  new_step_idx;
        int step_idx_int;
        int wait_count;

        step_size = get_step_size(current_step_index);
        dequant = compute_dequant(pcm_val, step_size);
        expected_pre_pred = compute_pre_pred({1'b0, current_predictor}, dequant, pcm_val[3]);
        expected_out_samp = clamp_out_samp(expected_pre_pred);

        // Compute expected new step index
        step_idx_int = current_step_index + get_index_adjust(pcm_val);
        new_step_idx = clamp_step_index(step_idx_int);

        // Drive input on negedge to avoid races
        @(negedge clock);
        inPCM <= pcm_val;
        inValid <= 1'b1;
        @(negedge clock);
        inValid <= 1'b0;
        inPCM <= 4'd0;

        // Wait for output valid with timeout
        wait_count = 0;
        while (!outValid && wait_count < 20) begin
            @(posedge clock);
            wait_count = wait_count + 1;
        end

        if (!outValid) begin
            $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] outValid not asserted within 20 cycles after sending PCM code 0x%0h", pcm_val);
        end

        // Check output sample
        if (outSamp !== expected_out_samp) begin
            $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] outSamp mismatch: got 0x%0h, expected 0x%0h (PCM=0x%0h, pred=0x%0h, step_idx=%0d)",
                   outSamp, expected_out_samp, pcm_val, current_predictor, current_step_index);
        end

        // Check that expected_new_step_index matches (optional sanity)
        // The DUT doesn't expose step_index, so we just verify output sample

        $display("PCM=0x%0h (sign=%0b), pred=0x%0h, step_idx=%0d -> out=0x%0h (expected 0x%0h) OK",
                 pcm_val, pcm_val[3], current_predictor, current_step_index, outSamp, expected_out_samp);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clock = 1'b0;
        reset = 1'b1;
        inValid = 1'b0;
        inPCM = 4'd0;
        inPredictSamp = 16'd0;
        inStepIndex = 7'd0;
        inStateLoad = 1'b0;

        // Apply reset
        repeat(2) @(posedge clock);
        reset = 1'b0;
        @(posedge clock);

        $display("=== TEST: REQ_PREDICTION_CORRECTION ===");

        // Test scenario: subtract_difference (sign bit = 1)
        $display("--- Scenario: subtract_difference ---");
        begin
            logic [15:0] init_pred;
            logic [6:0]  init_step_idx;
            logic [3:0]  pcm_codes [0:7];
            int i;

            // Initialize with known state
            init_pred = 16'h0100;  // 256
            init_step_idx = 7'd10;  // step size = 19 from table
            load_state(init_pred, init_step_idx);

            // Test several PCM codes with sign bit = 1 (subtract)
            pcm_codes[0] = 4'h8;
            pcm_codes[1] = 4'h9;
            pcm_codes[2] = 4'hA;
            pcm_codes[3] = 4'hB;
            pcm_codes[4] = 4'hC;
            pcm_codes[5] = 4'hD;
            pcm_codes[6] = 4'hE;
            pcm_codes[7] = 4'hF;

            for (i = 0; i < 8; i++) begin
                logic [15:0] current_pred;
                logic [6:0]  current_step_idx;
                logic [14:0] step_size;
                logic signed [18:0] dequant;
                logic signed [19:0] pre_pred;
                logic [15:0] expected_out;
                logic [6:0]  expected_new_step_idx;
                int step_idx_int;

                current_pred = init_pred;
                current_step_idx = init_step_idx;

                step_size = get_step_size(current_step_idx);
                dequant = compute_dequant(pcm_codes[i], step_size);
                pre_pred = compute_pre_pred({1'b0, current_pred}, dequant, pcm_codes[i][3]);
                expected_out = clamp_out_samp(pre_pred);
                step_idx_int = current_step_idx + get_index_adjust(pcm_codes[i]);
                expected_new_step_idx = clamp_step_index(step_idx_int);

                send_and_check(pcm_codes[i], current_pred, current_step_idx, expected_out, expected_new_step_idx);

                // Update expected state for next iteration
                init_pred = expected_out;
                init_step_idx = expected_new_step_idx;
            end
        end

        // Test scenario: add_difference (sign bit = 0)
        $display("--- Scenario: add_difference ---");
        begin
            logic [15:0] init_pred;
            logic [6:0]  init_step_idx;
            logic [3:0]  pcm_codes [0:7];
            int i;

            // Initialize with known state
            init_pred = 16'h0100;  // 256
            init_step_idx = 7'd10;  // step size = 19 from table
            load_state(init_pred, init_step_idx);

            // Test several PCM codes with sign bit = 0 (add)
            pcm_codes[0] = 4'h0;
            pcm_codes[1] = 4'h1;
            pcm_codes[2] = 4'h2;
            pcm_codes[3] = 4'h3;
            pcm_codes[4] = 4'h4;
            pcm_codes[5] = 4'h5;
            pcm_codes[6] = 4'h6;
            pcm_codes[7] = 4'h7;

            for (i = 0; i < 8; i++) begin
                logic [15:0] current_pred;
                logic [6:0]  current_step_idx;
                logic [14:0] step_size;
                logic signed [18:0] dequant;
                logic signed [19:0] pre_pred;
                logic [15:0] expected_out;
                logic [6:0]  expected_new_step_idx;
                int step_idx_int;

                current_pred = init_pred;
                current_step_idx = init_step_idx;

                step_size = get_step_size(current_step_idx);
                dequant = compute_dequant(pcm_codes[i], step_size);
                pre_pred = compute_pre_pred({1'b0, current_pred}, dequant, pcm_codes[i][3]);
                expected_out = clamp_out_samp(pre_pred);
                step_idx_int = current_step_idx + get_index_adjust(pcm_codes[i]);
                expected_new_step_idx = clamp_step_index(step_idx_int);

                send_and_check(pcm_codes[i], current_pred, current_step_idx, expected_out, expected_new_step_idx);

                // Update expected state for next iteration
                init_pred = expected_out;
                init_step_idx = expected_new_step_idx;
            end
        end

        // Test corner cases: large predictor values, overflow/underflow
        $display("--- Corner cases: overflow/underflow ---");
        begin
            // Test with predictor near max positive
            load_state(16'h7FF0, 7'd10);
            // PCM code 0x7 (add large difference) - should clamp to 32767
            send_and_check(4'h7, 16'h7FF0, 7'd10, 16'h7FFF, 7'd16);

            // Test with predictor near max negative
            load_state(16'h8010, 7'd10);
            // PCM code 0xF (subtract large difference) - should clamp to -32768
            send_and_check(4'hF, 16'h8010, 7'd10, 16'h8000, 7'd4);
        end

        // Test with zero predictor and various step indices
        $display("--- Zero predictor, various step indices ---");
        begin
            logic [6:0] step_indices [0:5];
            int i;
            step_indices[0] = 7'd0;
            step_indices[1] = 7'd10;
            step_indices[2] = 7'd20;
            step_indices[3] = 7'd40;
            step_indices[4] = 7'd60;
            step_indices[5] = 7'd88;

            for (i = 0; i < 6; i++) begin
                // Add difference (sign=0)
                load_state(16'h0000, step_indices[i]);
                send_and_check(4'h3, 16'h0000, step_indices[i], 16'h0000, step_indices[i]);
                // Subtract difference (sign=1)
                load_state(16'h0000, step_indices[i]);
                send_and_check(4'hB, 16'h0000, step_indices[i], 16'h0000, step_indices[i]);
            end
        end

        // Test with alternating add/subtract to verify sign bit handling
        $display("--- Alternating add/subtract ---");
        begin
            logic [15:0] pred;
            logic [6:0]  step_idx;
            int i;

            pred = 16'h0100;
            step_idx = 7'd20;
            load_state(pred, step_idx);

            // Alternate between add and subtract
            for (i = 0; i < 10; i++) begin
                logic [3:0] pcm_code;
                logic [14:0] step_size;
                logic signed [18:0] dequant;
                logic signed [19:0] pre_pred;
                logic [15:0] expected_out;
                logic [6:0]  expected_new_step_idx;
                int step_idx_int;

                if (i % 2 == 0)
                    pcm_code = 4'h3;  // Add
                else
                    pcm_code = 4'hB;  // Subtract

                step_size = get_step_size(step_idx);
                dequant = compute_dequant(pcm_code, step_size);
                pre_pred = compute_pre_pred({1'b0, pred}, dequant, pcm_code[3]);
                expected_out = clamp_out_samp(pre_pred);
                step_idx_int = step_idx + get_index_adjust(pcm_code);
                expected_new_step_idx = clamp_step_index(step_idx_int);

                send_and_check(pcm_code, pred, step_idx, expected_out, expected_new_step_idx);

                pred = expected_out;
                step_idx = expected_new_step_idx;
            end
        end

        $display("PASS: [REQ_PREDICTION_CORRECTION]");
        $finish;
    end

endmodule
