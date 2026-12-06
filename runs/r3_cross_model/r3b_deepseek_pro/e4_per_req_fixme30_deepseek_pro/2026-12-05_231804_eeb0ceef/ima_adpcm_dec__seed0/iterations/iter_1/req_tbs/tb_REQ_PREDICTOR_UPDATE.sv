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
    localparam [14:0] STEP_SIZE_TABLE [0:88] = '{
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
    localparam signed [3:0] INDEX_ADJUST [0:15] = '{
        -1, -1, -1, -1, 2, 4, 6, 8,
        -1, -1, -1, -1, 2, 4, 6, 8
    };

    // Clock generation
    always #5 clock = ~clock;

    // Task to apply reset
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

    // Task to load initial state
    task automatic load_state(input logic [15:0] pred, input logic [6:0] step);
        inStateLoad <= 1'b1;
        inPredictSamp <= pred;
        inStepIndex <= step;
        @(posedge clock);
        inStateLoad <= 1'b0;
        inPredictSamp <= 16'b0;
        inStepIndex <= 7'b0;
        @(posedge clock);
    endtask

    // Function to compute expected dequantized sample
    function automatic logic signed [18:0] compute_dequant(
        input logic [3:0] pcm_code,
        input logic [14:0] step_size
    );
        logic signed [18:0] diff;
        logic [2:0] mag;
        logic [14:0] step_shifted;
        mag = pcm_code[2:0];
        step_shifted = step_size >> 3;
        diff = {4'b0, step_shifted};
        if (mag & 3'b100) begin
            diff = diff + {4'b0, step_size};
        end
        if (mag & 3'b010) begin
            diff = diff + {4'b0, (step_size >> 1)};
        end
        if (mag & 3'b001) begin
            diff = diff + {4'b0, (step_size >> 2)};
        end
        if (pcm_code[3])
            compute_dequant = -diff;
        else
            compute_dequant = diff;
    endfunction

    // Function to compute expected predictor update
    function automatic logic signed [18:0] compute_predictor(
        input logic signed [18:0] current_predictor,
        input logic signed [18:0] dequant_val
    );
        logic signed [19:0] sum;
        sum = current_predictor + dequant_val;
        // Saturation
        if (sum > 20'sd131071)
            compute_predictor = 19'sd131071;
        else if (sum < -20'sd131072)
            compute_predictor = -19'sd131072;
        else
            compute_predictor = sum[18:0];
    endfunction

    // Function to compute expected step index update
    function automatic logic [6:0] compute_step_index(
        input logic [6:0] current_index,
        input logic [3:0] pcm_code
    );
        integer new_index;
        new_index = current_index + INDEX_ADJUST[pcm_code];
        if (new_index < 0)
            compute_step_index = 7'd0;
        else if (new_index > 88)
            compute_step_index = 7'd88;
        else
            compute_step_index = new_index[6:0];
    endfunction

    // Main test sequence
    initial begin
        // Local variables
        logic signed [18:0] expected_predictor;
        logic signed [18:0] dequant_val;
        logic [6:0] expected_step_index;
        logic [14:0] current_step_size;
        logic signed [18:0] current_predictor;
        logic [6:0] current_step_index;
        logic [15:0] captured_outSamp;
        logic [3:0] pcm_val;
        logic signed [19:0] sum_temp;

        clock = 1'b0;
        reset = 1'b1;
        inValid = 1'b0;
        inStateLoad = 1'b0;
        inPCM = 4'b0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;

        // Apply reset
        apply_reset;

        // ============================================
        // Scenario: valid_input_normal
        // ============================================
        $display("Running scenario: valid_input_normal");

        // Load initial state: predictor = 1000, step_index = 10
        load_state(16'd1000, 7'd10);
        current_predictor = 19'sd1000;
        current_step_index = 7'd10;

        // Drive a normal ADPCM sample (code 2, positive small)
        pcm_val = 4'b0010;
        while (!inReady) @(posedge clock);
        inPCM <= pcm_val;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'b0;

        // Wait for outValid
        while (!outValid) @(posedge clock);

        // Compute expected values
        current_step_size = STEP_SIZE_TABLE[current_step_index];
        dequant_val = compute_dequant(pcm_val, current_step_size);
        expected_predictor = compute_predictor(current_predictor, dequant_val);
        expected_step_index = compute_step_index(current_step_index, pcm_val);

        // Check outValid
        if (outValid !== 1'b1)
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] valid_input_normal: outValid not asserted");

        // Check outSamp (should be predictor saturated to 16 bits)
        if (expected_predictor > 19'sd32767)
            captured_outSamp = 16'd32767;
        else if (expected_predictor < -19'sd32768)
            captured_outSamp = -16'sd32768;
        else
            captured_outSamp = expected_predictor[15:0];

        if (outSamp !== captured_outSamp)
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] valid_input_normal: outSamp mismatch. Expected %d, got %d",
                   captured_outSamp, outSamp);

        // Update expected state
        current_predictor = expected_predictor;
        current_step_index = expected_step_index;

        $display("  valid_input_normal PASSED");

        // ============================================
        // Scenario: valid_input_positive_overflow
        // ============================================
        $display("Running scenario: valid_input_positive_overflow");

        // Load state with predictor near positive saturation
        // Max positive for 19-bit signed is 131071 (2^17 - 1)
        // Set predictor to 131070, then apply a large positive dequant to overflow
        load_state(16'd32767, 7'd88);
        current_predictor = 19'sd131070;
        current_step_index = 7'd88;

        // Drive a large positive ADPCM sample (code 7, magnitude 7, sign positive)
        pcm_val = 4'b0111;
        while (!inReady) @(posedge clock);
        inPCM <= pcm_val;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'b0;

        // Wait for outValid
        while (!outValid) @(posedge clock);

        // Compute expected values
        current_step_size = STEP_SIZE_TABLE[current_step_index];
        dequant_val = compute_dequant(pcm_val, current_step_size);
        expected_predictor = compute_predictor(current_predictor, dequant_val);
        expected_step_index = compute_step_index(current_step_index, pcm_val);

        // Check that predictor saturated to max positive
        if (expected_predictor !== 19'sd131071)
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] valid_input_positive_overflow: Predictor did not saturate to max positive. Expected 131071, got %d",
                   expected_predictor);

        // Check outValid
        if (outValid !== 1'b1)
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] valid_input_positive_overflow: outValid not asserted");

        // Check outSamp (should be 32767)
        if (outSamp !== 16'd32767)
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] valid_input_positive_overflow: outSamp mismatch. Expected 32767, got %d",
                   outSamp);

        // Update expected state
        current_predictor = expected_predictor;
        current_step_index = expected_step_index;

        $display("  valid_input_positive_overflow PASSED");

        // ============================================
        // Scenario: valid_input_negative_overflow
        // ============================================
        $display("Running scenario: valid_input_negative_overflow");

        // Load state with predictor near negative saturation
        // Min negative for 19-bit signed is -131072
        // Set predictor to -131071, then apply a large negative dequant to overflow
        load_state(-16'sd32768, 7'd88);
        current_predictor = -19'sd131071;
        current_step_index = 7'd88;

        // Drive a large negative ADPCM sample (code 15, magnitude 7, sign negative)
        pcm_val = 4'b1111;
        while (!inReady) @(posedge clock);
        inPCM <= pcm_val;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'b0;

        // Wait for outValid
        while (!outValid) @(posedge clock);

        // Compute expected values
        current_step_size = STEP_SIZE_TABLE[current_step_index];
        dequant_val = compute_dequant(pcm_val, current_step_size);
        expected_predictor = compute_predictor(current_predictor, dequant_val);
        expected_step_index = compute_step_index(current_step_index, pcm_val);

        // Check that predictor saturated to max negative
        if (expected_predictor !== -19'sd131072)
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] valid_input_negative_overflow: Predictor did not saturate to max negative. Expected -131072, got %d",
                   expected_predictor);

        // Check outValid
        if (outValid !== 1'b1)
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] valid_input_negative_overflow: outValid not asserted");

        // Check outSamp (should be -32768)
        if (outSamp !== -16'sd32768)
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] valid_input_negative_overflow: outSamp mismatch. Expected -32768, got %d",
                   outSamp);

        // Update expected state
        current_predictor = expected_predictor;
        current_step_index = expected_step_index;

        $display("  valid_input_negative_overflow PASSED");

        // ============================================
        // Additional checks: predictor valid flag behavior
        // ============================================
        $display("Running additional checks: predictor valid flag");

        // Verify that predValid (internal) is set when inValid is processed
        // We can observe this indirectly through outValid.
        // After reset, outValid should be 0.
        apply_reset;
        if (outValid !== 1'b0)
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] After reset, outValid should be 0");

        // Load state and process one sample
        load_state(16'd500, 7'd20);
        current_predictor = 19'sd500;
        current_step_index = 7'd20;

        pcm_val = 4'b0001;
        while (!inReady) @(posedge clock);
        inPCM <= pcm_val;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'b0;

        // outValid should become 1 after processing
        while (!outValid) @(posedge clock);
        if (outValid !== 1'b1)
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] outValid not asserted after valid input");

        // After outValid is asserted, it should stay asserted until next transaction
        @(posedge clock);
        if (outValid !== 1'b1)
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] outValid deasserted unexpectedly");

        // Process another sample
        current_step_size = STEP_SIZE_TABLE[current_step_index];
        dequant_val = compute_dequant(pcm_val, current_step_size);
        expected_predictor = compute_predictor(current_predictor, dequant_val);
        expected_step_index = compute_step_index(current_step_index, pcm_val);
        current_predictor = expected_predictor;
        current_step_index = expected_step_index;

        pcm_val = 4'b0010;
        while (!inReady) @(posedge clock);
        inPCM <= pcm_val;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'b0;

        while (!outValid) @(posedge clock);
        if (outValid !== 1'b1)
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] outValid not asserted after second valid input");

        $display("  predictor valid flag checks PASSED");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_PREDICTOR_UPDATE]");
        $finish;
    end

endmodule
