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

    // Step size table (IMA ADPCM standard) - using function for Icarus compatibility
    function automatic logic [14:0] get_step_size(input logic [6:0] index);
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
            default: get_step_size = 15'd32767;
        endcase
    endfunction

    // Index adjustment table (IMA ADPCM standard) - using function for Icarus compatibility
    function automatic logic signed [7:0] get_index_adjust(input logic [3:0] code);
        case (code)
            4'd0:  get_index_adjust = -1;
            4'd1:  get_index_adjust = -1;
            4'd2:  get_index_adjust = -1;
            4'd3:  get_index_adjust = -1;
            4'd4:  get_index_adjust = 2;
            4'd5:  get_index_adjust = 4;
            4'd6:  get_index_adjust = 6;
            4'd7:  get_index_adjust = 8;
            4'd8:  get_index_adjust = -1;
            4'd9:  get_index_adjust = -1;
            4'd10: get_index_adjust = -1;
            4'd11: get_index_adjust = -1;
            4'd12: get_index_adjust = 2;
            4'd13: get_index_adjust = 4;
            4'd14: get_index_adjust = 6;
            4'd15: get_index_adjust = 8;
            default: get_index_adjust = 0;
        endcase
    endfunction

    // Clock generation
    always #5 clock = ~clock;

    // Task to apply reset
    task automatic apply_reset;
        reset <= 1'b1;
        inValid <= 1'b0;
        inPCM <= 4'b0;
        inPredictSamp <= 16'b0;
        inStepIndex <= 7'b0;
        inStateLoad <= 1'b0;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);
    endtask

    // Task to load initial state
    task automatic load_state(input logic [15:0] pred, input logic [6:0] step_idx);
        inStateLoad <= 1'b1;
        inPredictSamp <= pred;
        inStepIndex <= step_idx;
        @(posedge clock);
        inStateLoad <= 1'b0;
        inPredictSamp <= 16'b0;
        inStepIndex <= 7'b0;
        @(posedge clock);
    endtask

    // Task to send an ADPCM sample and wait for output
    task automatic send_sample(input logic [3:0] sample, input logic expect_valid);
        // Wait for inReady
        while (!inReady) begin
            @(posedge clock);
        end
        inValid <= 1'b1;
        inPCM <= sample;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'b0;
        // If we expect valid output, wait for it
        if (expect_valid) begin
            while (!outValid) begin
                @(posedge clock);
            end
        end
    endtask

    // Function to compute expected dequantized sample (IMA ADPCM standard)
    function automatic logic signed [18:0] compute_dequant(input logic [3:0] code, input logic [14:0] step);
        logic [2:0] mag;
        logic signed [18:0] diff;
        logic [18:0] step_ext;
        mag = code[2:0];
        step_ext = {4'b0, step};
        case (mag)
            3'd0: diff = step_ext >> 3;                    // step/8
            3'd1: diff = step_ext;                          // step
            3'd2: diff = step_ext + (step_ext >> 1);        // step + step/2 = 1.5*step
            3'd3: diff = (step_ext << 1) + step_ext;        // 2*step + step = 3*step
            3'd4: diff = (step_ext << 2) + step_ext;        // 4*step + step = 5*step
            3'd5: diff = (step_ext << 3) + step_ext;        // 8*step + step = 9*step
            3'd6: diff = (step_ext << 4) + step_ext;        // 16*step + step = 17*step
            3'd7: diff = (step_ext << 5) + step_ext;        // 32*step + step = 33*step
            default: diff = 0;
        endcase
        // Apply sign
        if (code[3] == 1'b1)
            return -diff;
        else
            return diff;
    endfunction

    // Function to compute expected predictor update (prePredSamp)
    function automatic logic signed [19:0] compute_pre_pred(
        input logic signed [18:0] predictor,
        input logic signed [18:0] dequant
    );
        return predictor + dequant;
    endfunction

    // Function to clamp step index
    function automatic logic [6:0] clamp_step_index(input logic signed [7:0] idx);
        if (idx < 0)
            return 7'd0;
        else if (idx > 88)
            return 7'd88;
        else
            return idx[6:0];
    endfunction

    // Function to compute expected output sample (clamped to 16-bit signed)
    function automatic logic [15:0] compute_out_samp(input logic signed [19:0] pre_pred);
        if (pre_pred > 20'sd32767)
            return 16'sd32767;
        else if (pre_pred < -20'sd32768)
            return -16'sd32768;
        else
            return pre_pred[15:0];
    endfunction

    // Test variables
    logic [15:0] expected_out;
    logic [6:0]  current_step_index;
    logic [15:0] current_predictor;
    logic [14:0] current_step_size;
    logic signed [18:0] dequant_val;
    logic signed [19:0] pre_pred_val;
    logic signed [7:0]  new_step_index_signed;
    logic [6:0]  new_step_index;
    integer i;

    // Main test sequence
    initial begin
        clock = 1'b0;
        reset = 1'b1;
        inValid = 1'b0;
        inPCM = 4'b0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;
        inStateLoad = 1'b0;

        // Apply reset
        @(posedge clock);
        reset = 1'b0;
        @(posedge clock);

        $display("=== TEST: REQ_PREDICTION_CORRECTION ===");

        // Test scenario 1: subtract_difference (sign bit = 1)
        $display("--- Scenario: subtract_difference ---");
        begin
            // Initialize with known state
            current_predictor = 16'sd1000;
            current_step_index = 7'd10;
            load_state(current_predictor, current_step_index);
            current_step_size = get_step_size(current_step_index);

            // Test several ADPCM codes with sign bit = 1 (negative difference)
            for (i = 0; i < 16; i++) begin
                if (i[3] == 1'b1) begin // Only codes with sign bit = 1
                    // Send sample
                    send_sample(i[3:0], 1'b1);

                    // Compute expected values
                    dequant_val = compute_dequant(i[3:0], current_step_size);
                    pre_pred_val = compute_pre_pred($signed({1'b0, current_predictor}), dequant_val);
                    expected_out = compute_out_samp(pre_pred_val);

                    // Check output
                    if (outSamp !== expected_out) begin
                        $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] subtract_difference: PCM=0x%0h, expected=0x%0h, got=0x%0h",
                               i[3:0], expected_out, outSamp);
                    end

                    // Update expected state
                    current_predictor = expected_out;
                    new_step_index_signed = $signed({1'b0, current_step_index}) + get_index_adjust(i[3:0]);
                    current_step_index = clamp_step_index(new_step_index_signed);
                    current_step_size = get_step_size(current_step_index);
                end
            end
            $display("  subtract_difference: PASSED");
        end

        // Test scenario 2: add_difference (sign bit = 0)
        $display("--- Scenario: add_difference ---");
        begin
            // Re-initialize with known state
            current_predictor = 16'sd500;
            current_step_index = 7'd20;
            load_state(current_predictor, current_step_index);
            current_step_size = get_step_size(current_step_index);

            // Test several ADPCM codes with sign bit = 0 (positive difference)
            for (i = 0; i < 16; i++) begin
                if (i[3] == 1'b0) begin // Only codes with sign bit = 0
                    // Send sample
                    send_sample(i[3:0], 1'b1);

                    // Compute expected values
                    dequant_val = compute_dequant(i[3:0], current_step_size);
                    pre_pred_val = compute_pre_pred($signed({1'b0, current_predictor}), dequant_val);
                    expected_out = compute_out_samp(pre_pred_val);

                    // Check output
                    if (outSamp !== expected_out) begin
                        $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] add_difference: PCM=0x%0h, expected=0x%0h, got=0x%0h",
                               i[3:0], expected_out, outSamp);
                    end

                    // Update expected state
                    current_predictor = expected_out;
                    new_step_index_signed = $signed({1'b0, current_step_index}) + get_index_adjust(i[3:0]);
                    current_step_index = clamp_step_index(new_step_index_signed);
                    current_step_size = get_step_size(current_step_index);
                end
            end
            $display("  add_difference: PASSED");
        end

        // Additional corner case: test with extreme predictor values
        $display("--- Corner case: extreme predictor values ---");
        begin
            // Test with large positive predictor
            current_predictor = 16'sd30000;
            current_step_index = 7'd40;
            load_state(current_predictor, current_step_index);
            current_step_size = get_step_size(current_step_index);

            // Test add_difference with large predictor (should saturate)
            send_sample(4'b0111, 1'b1); // Large positive difference
            dequant_val = compute_dequant(4'b0111, current_step_size);
            pre_pred_val = compute_pre_pred($signed({1'b0, current_predictor}), dequant_val);
            expected_out = compute_out_samp(pre_pred_val);

            if (outSamp !== expected_out) begin
                $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] extreme_positive: expected=0x%0h, got=0x%0h",
                       expected_out, outSamp);
            end

            // Update state
            current_predictor = expected_out;
            new_step_index_signed = $signed({1'b0, current_step_index}) + get_index_adjust(4'b0111);
            current_step_index = clamp_step_index(new_step_index_signed);
            current_step_size = get_step_size(current_step_index);

            // Test with large negative predictor
            current_predictor = -16'sd30000;
            current_step_index = 7'd40;
            load_state(current_predictor, current_step_index);
            current_step_size = get_step_size(current_step_index);

            // Test subtract_difference with large negative predictor (should saturate)
            send_sample(4'b1111, 1'b1); // Large negative difference
            dequant_val = compute_dequant(4'b1111, current_step_size);
            pre_pred_val = compute_pre_pred($signed({1'b0, current_predictor}), dequant_val);
            expected_out = compute_out_samp(pre_pred_val);

            if (outSamp !== expected_out) begin
                $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] extreme_negative: expected=0x%0h, got=0x%0h",
                       expected_out, outSamp);
            end

            $display("  extreme predictor values: PASSED");
        end

        // Corner case: zero difference (PCM code 0x0 or 0x8)
        $display("--- Corner case: zero difference ---");
        begin
            current_predictor = 16'sd1000;
            current_step_index = 7'd30;
            load_state(current_predictor, current_step_index);
            current_step_size = get_step_size(current_step_index);

            // Test with PCM=0x0 (positive zero difference)
            send_sample(4'b0000, 1'b1);
            dequant_val = compute_dequant(4'b0000, current_step_size);
            pre_pred_val = compute_pre_pred($signed({1'b0, current_predictor}), dequant_val);
            expected_out = compute_out_samp(pre_pred_val);

            if (outSamp !== expected_out) begin
                $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] zero_diff_pos: expected=0x%0h, got=0x%0h",
                       expected_out, outSamp);
            end

            // Update state
            current_predictor = expected_out;
            new_step_index_signed = $signed({1'b0, current_step_index}) + get_index_adjust(4'b0000);
            current_step_index = clamp_step_index(new_step_index_signed);
            current_step_size = get_step_size(current_step_index);

            // Test with PCM=0x8 (negative zero difference)
            send_sample(4'b1000, 1'b1);
            dequant_val = compute_dequant(4'b1000, current_step_size);
            pre_pred_val = compute_pre_pred($signed({1'b0, current_predictor}), dequant_val);
            expected_out = compute_out_samp(pre_pred_val);

            if (outSamp !== expected_out) begin
                $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] zero_diff_neg: expected=0x%0h, got=0x%0h",
                       expected_out, outSamp);
            end

            $display("  zero difference: PASSED");
        end

        // Corner case: maximum magnitude difference
        $display("--- Corner case: maximum magnitude difference ---");
        begin
            current_predictor = 16'sd0;
            current_step_index = 7'd88; // Maximum step index
            load_state(current_predictor, current_step_index);
            current_step_size = get_step_size(current_step_index);

            // Test with PCM=0x7 (max positive difference)
            send_sample(4'b0111, 1'b1);
            dequant_val = compute_dequant(4'b0111, current_step_size);
            pre_pred_val = compute_pre_pred($signed({1'b0, current_predictor}), dequant_val);
            expected_out = compute_out_samp(pre_pred_val);

            if (outSamp !== expected_out) begin
                $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] max_mag_pos: expected=0x%0h, got=0x%0h",
                       expected_out, outSamp);
            end

            // Update state
            current_predictor = expected_out;
            new_step_index_signed = $signed({1'b0, current_step_index}) + get_index_adjust(4'b0111);
            current_step_index = clamp_step_index(new_step_index_signed);
            current_step_size = get_step_size(current_step_index);

            // Test with PCM=0xF (max negative difference)
            send_sample(4'b1111, 1'b1);
            dequant_val = compute_dequant(4'b1111, current_step_size);
            pre_pred_val = compute_pre_pred($signed({1'b0, current_predictor}), dequant_val);
            expected_out = compute_out_samp(pre_pred_val);

            if (outSamp !== expected_out) begin
                $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] max_mag_neg: expected=0x%0h, got=0x%0h",
                       expected_out, outSamp);
            end

            $display("  maximum magnitude difference: PASSED");
        end

        $display("PASS: [REQ_PREDICTION_CORRECTION]");
        $finish;
    end

endmodule
