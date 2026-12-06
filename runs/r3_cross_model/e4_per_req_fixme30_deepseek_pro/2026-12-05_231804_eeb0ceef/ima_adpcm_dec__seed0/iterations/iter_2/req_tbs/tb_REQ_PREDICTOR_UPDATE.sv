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
    reg [14:0] STEP_SIZE_TABLE [0:88];
    // Index adjustment table (from IMA ADPCM standard)
    reg signed [3:0] INDEX_ADJUST [0:15];

    // Initialize tables in initial block (Icarus-compatible)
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

        INDEX_ADJUST[0]  = -1;
        INDEX_ADJUST[1]  = -1;
        INDEX_ADJUST[2]  = -1;
        INDEX_ADJUST[3]  = -1;
        INDEX_ADJUST[4]  = 2;
        INDEX_ADJUST[5]  = 4;
        INDEX_ADJUST[6]  = 6;
        INDEX_ADJUST[7]  = 8;
        INDEX_ADJUST[8]  = -1;
        INDEX_ADJUST[9]  = -1;
        INDEX_ADJUST[10] = -1;
        INDEX_ADJUST[11] = -1;
        INDEX_ADJUST[12] = 2;
        INDEX_ADJUST[13] = 4;
        INDEX_ADJUST[14] = 6;
        INDEX_ADJUST[15] = 8;
    end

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

    // Function to compute expected predictor update with saturation
    function automatic logic signed [18:0] compute_predictor(
        input logic signed [18:0] current_predictor,
        input logic signed [18:0] dequant_val
    );
        logic signed [19:0] sum;
        sum = current_predictor + dequant_val;
        // Saturation to 19-bit signed range: -131072 to 131071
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

    // Function to saturate 19-bit predictor to 16-bit output
    function automatic logic [15:0] saturate_to_16bit(input logic signed [18:0] val);
        if (val > 19'sd32767)
            saturate_to_16bit = 16'd32767;
        else if (val < -19'sd32768)
            saturate_to_16bit = -16'sd32768;
        else
            saturate_to_16bit = val[15:0];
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
        logic [15:0] expected_outSamp;
        logic [3:0] pcm_val;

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
        expected_outSamp = saturate_to_16bit(expected_predictor);

        // Check outValid
        if (outValid !== 1'b1)
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] valid_input_normal: outValid not asserted");

        // Check outSamp
        if (outSamp !== expected_outSamp)
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] valid_input_normal: outSamp mismatch. Expected %d, got %d",
                   expected_outSamp, outSamp);

        // Update expected state
        current_predictor = expected_predictor;
        current_step_index = expected_step_index;

        $display("  valid_input_normal PASSED");

        // ============================================
        // Scenario: valid_input_positive_overflow
        // ============================================
        $display("Running scenario: valid_input_positive_overflow");

        // Load state with predictor near positive saturation
        // Max positive for 19-bit signed is 131071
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
        expected_outSamp = saturate_to_16bit(expected_predictor);

        // Check that predictor saturated to max positive
        if (expected_predictor !== 19'sd131071)
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] valid_input_positive_overflow: Predictor did not saturate to max positive. Expected 131071, got %d",
                   expected_predictor);

        // Check outValid
        if (outValid !== 1'b1)
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] valid_input_positive_overflow: outValid not asserted");

        // Check outSamp (should be 32767)
        if (outSamp !== expected_outSamp)
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] valid_input_positive_overflow: outSamp mismatch. Expected %d, got %d",
                   expected_outSamp, outSamp);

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
        expected_outSamp = saturate_to_16bit(expected_predictor);

        // Check that predictor saturated to max negative
        if (expected_predictor !== -19'sd131072)
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] valid_input_negative_overflow: Predictor did not saturate to max negative. Expected -131072, got %d",
                   expected_predictor);

        // Check outValid
        if (outValid !== 1'b1)
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] valid_input_negative_overflow: outValid not asserted");

        // Check outSamp (should be -32768)
        if (outSamp !== expected_outSamp)
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] valid_input_negative_overflow: outSamp mismatch. Expected %d, got %d",
                   expected_outSamp, outSamp);

        // Update expected state
        current_predictor = expected_predictor;
        current_step_index = expected_step_index;

        $display("  valid_input_negative_overflow PASSED");

        // ============================================
        // Additional checks: predictor valid flag behavior
        // ============================================
        $display("Running additional checks: predictor valid flag");

        // Verify that outValid is 0 after reset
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
