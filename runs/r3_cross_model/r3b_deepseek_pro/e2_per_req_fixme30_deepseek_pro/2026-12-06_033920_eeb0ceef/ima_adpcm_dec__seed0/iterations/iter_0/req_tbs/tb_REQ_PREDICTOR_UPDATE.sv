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

    // Step size table (from IMA ADPCM standard)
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

    // Index adjustment table (from IMA ADPCM standard)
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
        inStateLoad <= 1'b0;
        inPCM <= 4'd0;
        inPredictSamp <= 16'd0;
        inStepIndex <= 7'd0;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);
    endtask

    // Task to load initial state
    task automatic load_state(input logic [15:0] pred, input logic [6:0] step_idx);
        inStateLoad <= 1'b1;
        inPredictSamp <= pred;
        inStepIndex <= step_idx;
        inValid <= 1'b0;
        @(posedge clock);
        inStateLoad <= 1'b0;
        @(posedge clock);
    endtask

    // Function to compute expected dequantized sample
    function automatic logic signed [18:0] compute_dequant(
        input logic [3:0] pcm_code,
        input logic [14:0] step_size
    );
        logic signed [18:0] diff;
        logic [2:0] mag;
        mag = pcm_code[2:0];
        diff = step_size >> 3;
        if (mag & 3'b001) diff += step_size >> 2;
        if (mag & 3'b010) diff += step_size >> 1;
        if (mag & 3'b100) diff += step_size;
        if (pcm_code[3] == 1'b1)
            compute_dequant = -diff;
        else
            compute_dequant = diff;
    endfunction

    // Function to compute expected new step index
    function automatic logic [6:0] compute_new_step_index(
        input logic [6:0] current_step_index,
        input logic [3:0] pcm_code
    );
        int new_idx;
        new_idx = int'(current_step_index) + INDEX_ADJUST[pcm_code];
        if (new_idx < 0)
            compute_new_step_index = 7'd0;
        else if (new_idx > 88)
            compute_new_step_index = 7'd88;
        else
            compute_new_step_index = new_idx[6:0];
    endfunction

    // Function to compute expected predictor update
    function automatic logic signed [18:0] compute_expected_predictor(
        input logic signed [18:0] current_predictor,
        input logic signed [18:0] dequant_val
    );
        logic signed [19:0] sum;
        sum = current_predictor + dequant_val;
        if (sum > 19'sd131071)  // 2^17 - 1 = 131071
            compute_expected_predictor = 19'sd131071;
        else if (sum < -19'sd131072)  // -2^17 = -131072
            compute_expected_predictor = -19'sd131072;
        else
            compute_expected_predictor = sum[18:0];
    endfunction

    // Task to drive a single ADPCM input and check predictor update
    task automatic drive_and_check(
        input logic [3:0] pcm_code,
        input logic signed [18:0] expected_predictor,
        input logic [6:0] expected_step_index,
        input string scenario
    );
        // Wait for inReady
        while (inReady !== 1'b1) begin
            @(posedge clock);
        end

        // Drive input
        inPCM <= pcm_code;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;

        // Wait for outValid
        while (outValid !== 1'b1) begin
            @(posedge clock);
        end

        // Check predictor update (outSamp reflects the updated predictor saturated to 16 bits)
        // The DUT internally updates predictorSamp (19 bits) and outputs saturated 16-bit value
        logic signed [15:0] expected_out;
        if (expected_predictor > 19'sd32767)
            expected_out = 16'sd32767;
        else if (expected_predictor < -19'sd32768)
            expected_out = -16'sd32768;
        else
            expected_out = expected_predictor[15:0];

        if (outSamp !== expected_out) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] %s: outSamp mismatch. Expected %d, got %d",
                   scenario, expected_out, outSamp);
        end

        // Check outValid is high
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] %s: outValid not asserted", scenario);
        end

        // After outValid, wait one cycle to allow internal state to settle
        @(posedge clock);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clock = 1'b0;
        reset = 1'b1;
        inValid = 1'b0;
        inStateLoad = 1'b0;
        inPCM = 4'd0;
        inPredictSamp = 16'd0;
        inStepIndex = 7'd0;

        // Apply reset
        apply_reset();

        // ============================================
        // Test 1: valid_input_normal
        // ============================================
        begin
            logic signed [18:0] current_predictor;
            logic [6:0] current_step_index;
            logic [14:0] current_step_size;
            logic signed [18:0] dequant_val;
            logic signed [18:0] expected_pred;
            logic [6:0] expected_step_idx;
            logic [3:0] pcm_code;

            // Load initial state: predictor = 1000, step_index = 10
            current_predictor = 19'sd1000;
            current_step_index = 7'd10;
            load_state(current_predictor[15:0], current_step_index);

            // Drive a normal input: PCM code = 2 (positive small)
            pcm_code = 4'd2;
            current_step_size = STEP_SIZE_TABLE[current_step_index];
            dequant_val = compute_dequant(pcm_code, current_step_size);
            expected_pred = compute_expected_predictor(current_predictor, dequant_val);
            expected_step_idx = compute_new_step_index(current_step_index, pcm_code);

            drive_and_check(pcm_code, expected_pred, expected_step_idx, "valid_input_normal");

            // Update tracking
            current_predictor = expected_pred;
            current_step_index = expected_step_idx;

            // Drive another normal input: PCM code = 5 (positive medium)
            pcm_code = 4'd5;
            current_step_size = STEP_SIZE_TABLE[current_step_index];
            dequant_val = compute_dequant(pcm_code, current_step_size);
            expected_pred = compute_expected_predictor(current_predictor, dequant_val);
            expected_step_idx = compute_new_step_index(current_step_index, pcm_code);

            drive_and_check(pcm_code, expected_pred, expected_step_idx, "valid_input_normal_2");

            // Update tracking
            current_predictor = expected_pred;
            current_step_index = expected_step_idx;

            // Drive a negative input: PCM code = 8 (negative small)
            pcm_code = 4'd8;
            current_step_size = STEP_SIZE_TABLE[current_step_index];
            dequant_val = compute_dequant(pcm_code, current_step_size);
            expected_pred = compute_expected_predictor(current_predictor, dequant_val);
            expected_step_idx = compute_new_step_index(current_step_index, pcm_code);

            drive_and_check(pcm_code, expected_pred, expected_step_idx, "valid_input_normal_3");
        end

        // ============================================
        // Test 2: valid_input_positive_overflow
        // ============================================
        begin
            logic signed [18:0] current_predictor;
            logic [6:0] current_step_index;
            logic [14:0] current_step_size;
            logic signed [18:0] dequant_val;
            logic signed [18:0] expected_pred;
            logic [6:0] expected_step_idx;
            logic [3:0] pcm_code;

            // Load initial state: predictor near max positive, step_index = 88 (max step size)
            current_predictor = 19'sd131000;  // Near max 131071
            current_step_index = 7'd88;
            load_state(current_predictor[15:0], current_step_index);

            // Drive a large positive input: PCM code = 7 (max positive)
            pcm_code = 4'd7;
            current_step_size = STEP_SIZE_TABLE[current_step_index];
            dequant_val = compute_dequant(pcm_code, current_step_size);
            expected_pred = compute_expected_predictor(current_predictor, dequant_val);
            expected_step_idx = compute_new_step_index(current_step_index, pcm_code);

            // Expected predictor should saturate at 131071
            if (expected_pred !== 19'sd131071) begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] valid_input_positive_overflow: Expected saturation to 131071, got %d",
                       expected_pred);
            end

            drive_and_check(pcm_code, expected_pred, expected_step_idx, "valid_input_positive_overflow");
        end

        // ============================================
        // Test 3: valid_input_negative_overflow
        // ============================================
        begin
            logic signed [18:0] current_predictor;
            logic [6:0] current_step_index;
            logic [14:0] current_step_size;
            logic signed [18:0] dequant_val;
            logic signed [18:0] expected_pred;
            logic [6:0] expected_step_idx;
            logic [3:0] pcm_code;

            // Load initial state: predictor near max negative, step_index = 88 (max step size)
            current_predictor = -19'sd131000;  // Near min -131072
            current_step_index = 7'd88;
            load_state(current_predictor[15:0], current_step_index);

            // Drive a large negative input: PCM code = 15 (max negative magnitude)
            pcm_code = 4'd15;
            current_step_size = STEP_SIZE_TABLE[current_step_index];
            dequant_val = compute_dequant(pcm_code, current_step_size);
            expected_pred = compute_expected_predictor(current_predictor, dequant_val);
            expected_step_idx = compute_new_step_index(current_step_index, pcm_code);

            // Expected predictor should saturate at -131072
            if (expected_pred !== -19'sd131072) begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] valid_input_negative_overflow: Expected saturation to -131072, got %d",
                       expected_pred);
            end

            drive_and_check(pcm_code, expected_pred, expected_step_idx, "valid_input_negative_overflow");
        end

        // ============================================
        // Test 4: Corner case - predictor exactly at boundary
        // ============================================
        begin
            logic signed [18:0] current_predictor;
            logic [6:0] current_step_index;
            logic [14:0] current_step_size;
            logic signed [18:0] dequant_val;
            logic signed [18:0] expected_pred;
            logic [6:0] expected_step_idx;
            logic [3:0] pcm_code;

            // Test positive boundary: predictor at max, add positive -> should saturate
            current_predictor = 19'sd131071;
            current_step_index = 7'd10;
            load_state(current_predictor[15:0], current_step_index);

            pcm_code = 4'd1;  // Small positive
            current_step_size = STEP_SIZE_TABLE[current_step_index];
            dequant_val = compute_dequant(pcm_code, current_step_size);
            expected_pred = compute_expected_predictor(current_predictor, dequant_val);
            expected_step_idx = compute_new_step_index(current_step_index, pcm_code);

            if (expected_pred !== 19'sd131071) begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] positive_boundary: Expected saturation to 131071, got %d",
                       expected_pred);
            end

            drive_and_check(pcm_code, expected_pred, expected_step_idx, "positive_boundary");

            // Test negative boundary: predictor at min, add negative -> should saturate
            current_predictor = -19'sd131072;
            current_step_index = 7'd10;
            load_state(current_predictor[15:0], current_step_index);

            pcm_code = 4'd9;  // Small negative
            current_step_size = STEP_SIZE_TABLE[current_step_index];
            dequant_val = compute_dequant(pcm_code, current_step_size);
            expected_pred = compute_expected_predictor(current_predictor, dequant_val);
            expected_step_idx = compute_new_step_index(current_step_index, pcm_code);

            if (expected_pred !== -19'sd131072) begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] negative_boundary: Expected saturation to -131072, got %d",
                       expected_pred);
            end

            drive_and_check(pcm_code, expected_pred, expected_step_idx, "negative_boundary");
        end

        // ============================================
        // Test 5: Verify predictor valid flag behavior
        // ============================================
        begin
            logic signed [18:0] current_predictor;
            logic [6:0] current_step_index;
            logic [14:0] current_step_size;
            logic signed [18:0] dequant_val;
            logic signed [18:0] expected_pred;
            logic [6:0] expected_step_idx;
            logic [3:0] pcm_code;

            // Load state
            current_predictor = 19'sd500;
            current_step_index = 7'd20;
            load_state(current_predictor[15:0], current_step_index);

            // Drive input
            pcm_code = 4'd3;
            current_step_size = STEP_SIZE_TABLE[current_step_index];
            dequant_val = compute_dequant(pcm_code, current_step_size);
            expected_pred = compute_expected_predictor(current_predictor, dequant_val);
            expected_step_idx = compute_new_step_index(current_step_index, pcm_code);

            // Wait for inReady
            while (inReady !== 1'b1) begin
                @(posedge clock);
            end

            inPCM <= pcm_code;
            inValid <= 1'b1;
            @(posedge clock);
            inValid <= 1'b0;

            // Check that outValid goes high exactly once for this input
            if (outValid !== 1'b1) begin
                // May need to wait
                @(posedge clock);
            end
            if (outValid !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] pred_valid_flag: outValid not asserted after valid input");
            end

            // outValid should stay high for one cycle (or at least be high now)
            // Check outSamp
            logic signed [15:0] expected_out;
            if (expected_pred > 19'sd32767)
                expected_out = 16'sd32767;
            else if (expected_pred < -19'sd32768)
                expected_out = -16'sd32768;
            else
                expected_out = expected_pred[15:0];

            if (outSamp !== expected_out) begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] pred_valid_flag: outSamp mismatch");
            end

            @(posedge clock);
        end

        // All tests passed
        $display("PASS: [REQ_PREDICTOR_UPDATE]");
        $finish;
    end

endmodule
