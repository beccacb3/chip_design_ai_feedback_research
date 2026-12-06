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

    // Step size table (IMA ADPCM standard)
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

    // Index adjustment table (IMA ADPCM standard)
    localparam int INDEX_ADJUST [0:15] = '{
        -1, -1, -1, -1, 2, 4, 6, 8,
        -1, -1, -1, -1, 2, 4, 6, 8
    };

    // Clock generation
    always #5 clock = ~clock;

    // Task to apply reset
    task automatic apply_reset();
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

    // Function to compute expected dequantized sample
    function automatic logic signed [18:0] compute_dequant(input logic [3:0] code, input logic [14:0] step);
        logic signed [18:0] diff;
        logic [2:0] mag;
        mag = code[2:0];
        diff = step;
        if (mag == 3'd0) diff = 0;
        else if (mag == 3'd1) diff = step;
        else if (mag == 3'd2) diff = (step << 1) | step; // 3*step
        else if (mag == 3'd3) diff = (step << 2) | step; // 5*step
        else if (mag == 3'd4) diff = (step << 3) | step; // 9*step
        else if (mag == 3'd5) diff = (step << 4) | step; // 17*step
        else if (mag == 3'd6) diff = (step << 5) | step; // 33*step
        else if (mag == 3'd7) diff = (step << 6) | step; // 65*step
        // Apply sign
        if (code[3] == 1'b1)
            return -diff;
        else
            return diff;
    endfunction

    // Function to compute expected predictor update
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
        if (pre_pred > 19'sd32767)
            return 16'sd32767;
        else if (pre_pred < -19'sd32768)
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
    integer i, j;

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
            current_step_size = STEP_SIZE_TABLE[current_step_index];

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
                    new_step_index_signed = $signed({1'b0, current_step_index}) + INDEX_ADJUST[i[3:0]];
                    current_step_index = clamp_step_index(new_step_index_signed);
                    current_step_size = STEP_SIZE_TABLE[current_step_index];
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
            current_step_size = STEP_SIZE_TABLE[current_step_index];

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
                    new_step_index_signed = $signed({1'b0, current_step_index}) + INDEX_ADJUST[i[3:0]];
                    current_step_index = clamp_step_index(new_step_index_signed);
                    current_step_size = STEP_SIZE_TABLE[current_step_index];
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
            current_step_size = STEP_SIZE_TABLE[current_step_index];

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
            new_step_index_signed = $signed({1'b0, current_step_index}) + INDEX_ADJUST[4'b0111];
            current_step_index = clamp_step_index(new_step_index_signed);
            current_step_size = STEP_SIZE_TABLE[current_step_index];

            // Test with large negative predictor
            current_predictor = -16'sd30000;
            current_step_index = 7'd40;
            load_state(current_predictor, current_step_index);
            current_step_size = STEP_SIZE_TABLE[current_step_index];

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
            current_step_size = STEP_SIZE_TABLE[current_step_index];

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
            new_step_index_signed = $signed({1'b0, current_step_index}) + INDEX_ADJUST[4'b0000];
            current_step_index = clamp_step_index(new_step_index_signed);
            current_step_size = STEP_SIZE_TABLE[current_step_index];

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
            current_step_size = STEP_SIZE_TABLE[current_step_index];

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
            new_step_index_signed = $signed({1'b0, current_step_index}) + INDEX_ADJUST[4'b0111];
            current_step_index = clamp_step_index(new_step_index_signed);
            current_step_size = STEP_SIZE_TABLE[current_step_index];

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
