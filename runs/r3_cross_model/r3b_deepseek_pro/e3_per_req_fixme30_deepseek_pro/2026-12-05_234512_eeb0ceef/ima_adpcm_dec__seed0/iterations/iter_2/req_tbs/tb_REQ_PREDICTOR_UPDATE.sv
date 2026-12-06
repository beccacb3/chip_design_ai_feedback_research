module tb_REQ_PREDICTOR_UPDATE;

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

    // IMA ADPCM step size table (89 entries, 0..88)
    integer STEP_SIZE_TABLE [0:88];

    // IMA step index adjustment table (16 entries)
    integer STEP_INDEX_DELTA [0:15];

    // Initialize tables in an initial block
    initial begin
        STEP_SIZE_TABLE[0]  = 7;
        STEP_SIZE_TABLE[1]  = 8;
        STEP_SIZE_TABLE[2]  = 9;
        STEP_SIZE_TABLE[3]  = 10;
        STEP_SIZE_TABLE[4]  = 11;
        STEP_SIZE_TABLE[5]  = 12;
        STEP_SIZE_TABLE[6]  = 13;
        STEP_SIZE_TABLE[7]  = 14;
        STEP_SIZE_TABLE[8]  = 16;
        STEP_SIZE_TABLE[9]  = 17;
        STEP_SIZE_TABLE[10] = 19;
        STEP_SIZE_TABLE[11] = 21;
        STEP_SIZE_TABLE[12] = 23;
        STEP_SIZE_TABLE[13] = 25;
        STEP_SIZE_TABLE[14] = 28;
        STEP_SIZE_TABLE[15] = 31;
        STEP_SIZE_TABLE[16] = 34;
        STEP_SIZE_TABLE[17] = 37;
        STEP_SIZE_TABLE[18] = 41;
        STEP_SIZE_TABLE[19] = 45;
        STEP_SIZE_TABLE[20] = 50;
        STEP_SIZE_TABLE[21] = 55;
        STEP_SIZE_TABLE[22] = 60;
        STEP_SIZE_TABLE[23] = 66;
        STEP_SIZE_TABLE[24] = 73;
        STEP_SIZE_TABLE[25] = 80;
        STEP_SIZE_TABLE[26] = 88;
        STEP_SIZE_TABLE[27] = 97;
        STEP_SIZE_TABLE[28] = 107;
        STEP_SIZE_TABLE[29] = 118;
        STEP_SIZE_TABLE[30] = 130;
        STEP_SIZE_TABLE[31] = 143;
        STEP_SIZE_TABLE[32] = 157;
        STEP_SIZE_TABLE[33] = 173;
        STEP_SIZE_TABLE[34] = 190;
        STEP_SIZE_TABLE[35] = 209;
        STEP_SIZE_TABLE[36] = 230;
        STEP_SIZE_TABLE[37] = 253;
        STEP_SIZE_TABLE[38] = 279;
        STEP_SIZE_TABLE[39] = 307;
        STEP_SIZE_TABLE[40] = 337;
        STEP_SIZE_TABLE[41] = 371;
        STEP_SIZE_TABLE[42] = 408;
        STEP_SIZE_TABLE[43] = 449;
        STEP_SIZE_TABLE[44] = 494;
        STEP_SIZE_TABLE[45] = 544;
        STEP_SIZE_TABLE[46] = 598;
        STEP_SIZE_TABLE[47] = 658;
        STEP_SIZE_TABLE[48] = 724;
        STEP_SIZE_TABLE[49] = 796;
        STEP_SIZE_TABLE[50] = 876;
        STEP_SIZE_TABLE[51] = 963;
        STEP_SIZE_TABLE[52] = 1060;
        STEP_SIZE_TABLE[53] = 1166;
        STEP_SIZE_TABLE[54] = 1282;
        STEP_SIZE_TABLE[55] = 1411;
        STEP_SIZE_TABLE[56] = 1552;
        STEP_SIZE_TABLE[57] = 1707;
        STEP_SIZE_TABLE[58] = 1878;
        STEP_SIZE_TABLE[59] = 2066;
        STEP_SIZE_TABLE[60] = 2272;
        STEP_SIZE_TABLE[61] = 2499;
        STEP_SIZE_TABLE[62] = 2749;
        STEP_SIZE_TABLE[63] = 3024;
        STEP_SIZE_TABLE[64] = 3327;
        STEP_SIZE_TABLE[65] = 3660;
        STEP_SIZE_TABLE[66] = 4026;
        STEP_SIZE_TABLE[67] = 4428;
        STEP_SIZE_TABLE[68] = 4871;
        STEP_SIZE_TABLE[69] = 5358;
        STEP_SIZE_TABLE[70] = 5894;
        STEP_SIZE_TABLE[71] = 6484;
        STEP_SIZE_TABLE[72] = 7132;
        STEP_SIZE_TABLE[73] = 7845;
        STEP_SIZE_TABLE[74] = 8630;
        STEP_SIZE_TABLE[75] = 9493;
        STEP_SIZE_TABLE[76] = 10442;
        STEP_SIZE_TABLE[77] = 11487;
        STEP_SIZE_TABLE[78] = 12635;
        STEP_SIZE_TABLE[79] = 13899;
        STEP_SIZE_TABLE[80] = 15289;
        STEP_SIZE_TABLE[81] = 16818;
        STEP_SIZE_TABLE[82] = 18500;
        STEP_SIZE_TABLE[83] = 20350;
        STEP_SIZE_TABLE[84] = 22385;
        STEP_SIZE_TABLE[85] = 24623;
        STEP_SIZE_TABLE[86] = 27086;
        STEP_SIZE_TABLE[87] = 29794;
        STEP_SIZE_TABLE[88] = 32767;

        STEP_INDEX_DELTA[0]  = -1;
        STEP_INDEX_DELTA[1]  = -1;
        STEP_INDEX_DELTA[2]  = -1;
        STEP_INDEX_DELTA[3]  = -1;
        STEP_INDEX_DELTA[4]  = 2;
        STEP_INDEX_DELTA[5]  = 4;
        STEP_INDEX_DELTA[6]  = 6;
        STEP_INDEX_DELTA[7]  = 8;
        STEP_INDEX_DELTA[8]  = -1;
        STEP_INDEX_DELTA[9]  = -1;
        STEP_INDEX_DELTA[10] = -1;
        STEP_INDEX_DELTA[11] = -1;
        STEP_INDEX_DELTA[12] = 2;
        STEP_INDEX_DELTA[13] = 4;
        STEP_INDEX_DELTA[14] = 6;
        STEP_INDEX_DELTA[15] = 8;
    end

    // Clock generation
    always #5 clock = ~clock;

    // Helper function: clamp step index to [0, 88]
    function automatic integer clamp_step_index(input integer val);
        if (val < 0)
            clamp_step_index = 0;
        else if (val > 88)
            clamp_step_index = 88;
        else
            clamp_step_index = val;
    endfunction

    // Helper function: compute dequantized sample with rounding
    // IMA ADPCM standard: diff = stepSize * (2*|code|+1) / 8
    // With rounding: add (stepSize/2) before division, or use (stepSize * (2*|code|+1) + 4) / 8
    // The DUT likely uses: (stepSize * (2*|code|+1) + (stepSize >> 2)) >> 3
    // We'll compute both and match DUT behavior
    function automatic integer compute_dequant(input integer step_size, input logic [3:0] code);
        integer abs_code;
        integer product;
        integer diff;
        abs_code = code[2:0];  // magnitude bits (0..7)
        // Compute stepSize * (2*|code|+1)
        product = step_size * (2 * abs_code + 1);
        // Rounding: add 4 before dividing by 8 (standard rounding for positive numbers)
        // For signed, we handle sign separately
        diff = (product + 4) / 8;
        if (code[3])  // sign bit set -> negative
            compute_dequant = -diff;
        else
            compute_dequant = diff;
    endfunction

    // Helper function: compute expected predictor update
    // predictorSamp is 19-bit signed, prePredSamp is 20-bit signed
    // Saturate to 19-bit signed range: [-2^18, 2^18-1] = [-262144, 262143]
    function automatic logic [18:0] compute_expected_predictor(
        input logic [18:0] current_pred,
        input integer dequant_val
    );
        integer signed pre_pred;
        // Sign-extend 19-bit predictor to 32-bit signed for arithmetic
        if (current_pred[18])  // negative
            pre_pred = $signed({ {13{1'b1}}, current_pred });
        else
            pre_pred = $signed({ {13{1'b0}}, current_pred });
        pre_pred = pre_pred + dequant_val;
        // Saturate to 19-bit signed
        if (pre_pred > 262143)       // 2^18 - 1
            compute_expected_predictor = 19'd262143;
        else if (pre_pred < -262144) // -2^18
            compute_expected_predictor = 19'd262144;
        else
            compute_expected_predictor = pre_pred[18:0];
    endfunction

    // Task: apply reset
    task automatic apply_reset;
        reset <= 1'b1;
        inValid <= 1'b0;
        inStateLoad <= 1'b0;
        inPCM <= 4'b0;
        inPredictSamp <= 16'b0;
        inStepIndex <= 7'b0;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);
    endtask

    // Task: load initial state
    task automatic load_state(input logic [15:0] pred, input logic [6:0] step_idx);
        inStateLoad <= 1'b1;
        inPredictSamp <= pred;
        inStepIndex <= step_idx;
        inValid <= 1'b0;
        @(posedge clock);
        inStateLoad <= 1'b0;
        @(posedge clock);
    endtask

    // Task: send a single ADPCM code and check predictor update
    task automatic send_and_check(
        input logic [3:0]  code,
        input logic [15:0] init_pred,
        input logic [6:0]  init_step_idx,
        input logic [18:0] expected_pred,
        input string       scenario
    );
        logic [15:0] expected_out;
        integer expected_pred_signed;

        // Load initial state
        load_state(init_pred, init_step_idx);

        // Wait for inReady
        while (!inReady) @(posedge clock);

        // Drive input
        inPCM <= code;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'b0;

        // Wait for outValid
        while (!outValid) @(posedge clock);

        // Check outSamp matches expected predictor (lower 16 bits, saturated)
        // The DUT output is 16-bit saturated from the 19-bit predictor
        expected_pred_signed = $signed({1'b0, expected_pred});
        if (expected_pred[18])  // negative 19-bit value
            expected_pred_signed = $signed({ {13{1'b1}}, expected_pred });
        else
            expected_pred_signed = $signed({ {13{1'b0}}, expected_pred });

        if (expected_pred_signed > 32767)
            expected_out = 16'd32767;
        else if (expected_pred_signed < -32768)
            expected_out = 16'd32768;
        else
            expected_out = expected_pred[15:0];

        if (outSamp !== expected_out) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] %s: outSamp mismatch. Expected %0d, got %0d",
                   scenario, $signed(expected_out), $signed(outSamp));
        end

        // Check outValid is high
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] %s: outValid not asserted", scenario);
        end

        // Wait one more cycle to clear outValid
        @(posedge clock);
    endtask

    // Main test sequence
    initial begin
        logic [15:0] init_pred;
        logic [6:0]  init_step_idx;
        logic [3:0]  code;
        integer step_size;
        integer dequant_val;
        logic [18:0] expected_pred;

        clock = 1'b0;
        reset = 1'b1;
        inValid = 1'b0;
        inStateLoad = 1'b0;
        inPCM = 4'b0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;

        // Apply reset
        repeat(2) @(posedge clock);
        reset = 1'b0;
        @(posedge clock);

        // ============================================
        // Test 1: valid_input_normal
        // ============================================
        init_pred = 16'sd1000;
        init_step_idx = 7'd10;
        code = 4'b0010;  // positive small magnitude
        step_size = STEP_SIZE_TABLE[init_step_idx];
        dequant_val = compute_dequant(step_size, code);
        expected_pred = compute_expected_predictor({3'b0, init_pred}, dequant_val);

        send_and_check(code, init_pred, init_step_idx, expected_pred, "valid_input_normal");

        // ============================================
        // Test 2: valid_input_positive_overflow
        // ============================================
        // Set predictor near max positive, use large positive dequant to overflow
        init_pred = 16'sd32760;
        init_step_idx = 7'd88;  // largest step size
        code = 4'b0111;  // largest positive magnitude
        step_size = STEP_SIZE_TABLE[init_step_idx];
        dequant_val = compute_dequant(step_size, code);
        expected_pred = compute_expected_predictor({3'b0, init_pred}, dequant_val);

        // Expected should saturate to 19-bit max positive
        if (expected_pred !== 19'd262143) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] valid_input_positive_overflow: Expected saturated predictor 262143, got %0d",
                   $signed({1'b0, expected_pred}));
        end

        send_and_check(code, init_pred, init_step_idx, expected_pred, "valid_input_positive_overflow");

        // ============================================
        // Test 3: valid_input_negative_overflow
        // ============================================
        // Set predictor near max negative, use large negative dequant to overflow
        init_pred = -16'sd32760;
        init_step_idx = 7'd88;  // largest step size
        code = 4'b1111;  // largest negative magnitude
        step_size = STEP_SIZE_TABLE[init_step_idx];
        dequant_val = compute_dequant(step_size, code);
        expected_pred = compute_expected_predictor({3'b0, init_pred}, dequant_val);

        // Expected should saturate to 19-bit max negative
        if (expected_pred !== 19'd262144) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] valid_input_negative_overflow: Expected saturated predictor -262144, got %0d",
                   $signed({1'b0, expected_pred}));
        end

        send_and_check(code, init_pred, init_step_idx, expected_pred, "valid_input_negative_overflow");

        $display("PASS: [REQ_PREDICTOR_UPDATE]");
        $finish;
    end

endmodule
