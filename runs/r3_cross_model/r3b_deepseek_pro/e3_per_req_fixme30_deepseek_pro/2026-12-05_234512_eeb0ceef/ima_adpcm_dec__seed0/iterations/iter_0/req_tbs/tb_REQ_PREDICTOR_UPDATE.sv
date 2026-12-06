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
    localparam int STEP_SIZE_TABLE [0:88] = '{
        7, 8, 9, 10, 11, 12, 13, 14,
        16, 17, 19, 21, 23, 25, 28, 31,
        34, 37, 41, 45, 50, 55, 60, 66,
        73, 80, 88, 97, 107, 118, 130, 143,
        157, 173, 190, 209, 230, 253, 279, 307,
        337, 371, 408, 449, 494, 544, 598, 658,
        724, 796, 876, 963, 1060, 1166, 1282, 1411,
        1552, 1707, 1878, 2066, 2272, 2499, 2749, 3024,
        3327, 3660, 4026, 4428, 4871, 5358, 5894, 6484,
        7132, 7845, 8630, 9493, 10442, 11487, 12635, 13899,
        15289, 16818, 18500, 20350, 22385, 24623, 27086, 29794,
        32767
    };

    // IMA step index adjustment table
    localparam int STEP_INDEX_DELTA [0:15] = '{
        -1, -1, -1, -1, 2, 4, 6, 8,
        -1, -1, -1, -1, 2, 4, 6, 8
    };

    // Clock generation
    always #5 clock = ~clock;

    // Helper function: clamp step index to [0, 88]
    function automatic int clamp_step_index(int val);
        if (val < 0) return 0;
        if (val > 88) return 88;
        return val;
    endfunction

    // Helper function: compute dequantized sample
    // Based on IMA ADPCM standard: diff = (stepSize * (2*|code|+1)) / 8, with sign
    function automatic int compute_dequant(int step_size, logic [3:0] code);
        int abs_code;
        int diff;
        abs_code = code[2:0];  // magnitude bits
        diff = (step_size * (2 * abs_code + 1)) / 8;
        if (code[3])  // sign bit
            return -diff;
        else
            return diff;
    endfunction

    // Helper function: compute expected predictor update
    // predictorSamp is 19-bit signed, prePredSamp is 20-bit signed
    // Saturate to 19-bit signed range: [-2^18, 2^18-1]
    function automatic logic [18:0] compute_expected_predictor(logic [18:0] current_pred, int dequant_val);
        logic signed [19:0] pre_pred;
        pre_pred = $signed(current_pred) + $signed(dequant_val);
        // Saturate to 19-bit signed
        if (pre_pred > 19'sd262143)       // 2^18 - 1
            return 19'sd262143;
        else if (pre_pred < -19'sd262144) // -2^18
            return -19'sd262144;
        else
            return pre_pred[18:0];
    endfunction

    // Task: apply reset
    task automatic apply_reset();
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
    task automatic load_state(logic [15:0] pred, logic [6:0] step_idx);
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
        logic [3:0]  code,
        logic [15:0] init_pred,
        logic [6:0]  init_step_idx,
        logic [18:0] expected_pred,
        string       scenario
    );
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
        logic [15:0] expected_out;
        if ($signed(expected_pred) > 16'sd32767)
            expected_out = 16'sd32767;
        else if ($signed(expected_pred) < -16'sd32768)
            expected_out = -16'sd32768;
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
        begin
            logic [15:0] init_pred;
            logic [6:0]  init_step_idx;
            logic [3:0]  code;
            int step_size;
            int dequant_val;
            logic [18:0] expected_pred;

            init_pred = 16'sd1000;
            init_step_idx = 7'd10;
            code = 4'b0010;  // positive small magnitude
            step_size = STEP_SIZE_TABLE[init_step_idx];
            dequant_val = compute_dequant(step_size, code);
            expected_pred = compute_expected_predictor({3'b0, init_pred}, dequant_val);

            send_and_check(code, init_pred, init_step_idx, expected_pred, "valid_input_normal");
        end

        // ============================================
        // Test 2: valid_input_positive_overflow
        // ============================================
        begin
            logic [15:0] init_pred;
            logic [6:0]  init_step_idx;
            logic [3:0]  code;
            int step_size;
            int dequant_val;
            logic [18:0] expected_pred;

            // Set predictor near max positive, use large positive dequant to overflow
            init_pred = 16'sd32760;
            init_step_idx = 7'd88;  // largest step size
            code = 4'b0111;  // largest positive magnitude
            step_size = STEP_SIZE_TABLE[init_step_idx];
            dequant_val = compute_dequant(step_size, code);
            expected_pred = compute_expected_predictor({3'b0, init_pred}, dequant_val);

            // Expected should saturate to 19-bit max positive
            if (expected_pred !== 19'sd262143) begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] valid_input_positive_overflow: Expected saturated predictor 262143, got %0d",
                       $signed(expected_pred));
            end

            send_and_check(code, init_pred, init_step_idx, expected_pred, "valid_input_positive_overflow");
        end

        // ============================================
        // Test 3: valid_input_negative_overflow
        // ============================================
        begin
            logic [15:0] init_pred;
            logic [6:0]  init_step_idx;
            logic [3:0]  code;
            int step_size;
            int dequant_val;
            logic [18:0] expected_pred;

            // Set predictor near max negative, use large negative dequant to overflow
            init_pred = -16'sd32760;
            init_step_idx = 7'd88;  // largest step size
            code = 4'b1111;  // largest negative magnitude
            step_size = STEP_SIZE_TABLE[init_step_idx];
            dequant_val = compute_dequant(step_size, code);
            expected_pred = compute_expected_predictor({3'b0, init_pred}, dequant_val);

            // Expected should saturate to 19-bit max negative
            if (expected_pred !== 19'sd262144) begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] valid_input_negative_overflow: Expected saturated predictor -262144, got %0d",
                       $signed(expected_pred));
            end

            send_and_check(code, init_pred, init_step_idx, expected_pred, "valid_input_negative_overflow");
        end

        // ============================================
        // Additional corner: predictor update with reset/inStateLoad not asserted
        // Already covered by the above tests which use load_state then normal operation
        // ============================================

        $display("PASS: [REQ_PREDICTOR_UPDATE]");
        $finish;
    end

endmodule
