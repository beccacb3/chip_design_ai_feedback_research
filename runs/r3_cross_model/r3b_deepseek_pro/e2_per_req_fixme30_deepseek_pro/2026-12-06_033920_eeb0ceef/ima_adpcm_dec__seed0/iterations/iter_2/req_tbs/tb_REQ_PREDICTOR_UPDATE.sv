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
    reg [15:0] step_size_table [0:88];
    // Index adjustment table
    reg signed [3:0] index_adjust [0:15];

    // Initialize tables in initial block (Icarus-compatible)
    initial begin
        step_size_table[0]  = 16'd7;
        step_size_table[1]  = 16'd8;
        step_size_table[2]  = 16'd9;
        step_size_table[3]  = 16'd10;
        step_size_table[4]  = 16'd11;
        step_size_table[5]  = 16'd12;
        step_size_table[6]  = 16'd13;
        step_size_table[7]  = 16'd14;
        step_size_table[8]  = 16'd16;
        step_size_table[9]  = 16'd17;
        step_size_table[10] = 16'd19;
        step_size_table[11] = 16'd21;
        step_size_table[12] = 16'd23;
        step_size_table[13] = 16'd25;
        step_size_table[14] = 16'd28;
        step_size_table[15] = 16'd31;
        step_size_table[16] = 16'd34;
        step_size_table[17] = 16'd37;
        step_size_table[18] = 16'd41;
        step_size_table[19] = 16'd45;
        step_size_table[20] = 16'd50;
        step_size_table[21] = 16'd55;
        step_size_table[22] = 16'd60;
        step_size_table[23] = 16'd66;
        step_size_table[24] = 16'd73;
        step_size_table[25] = 16'd80;
        step_size_table[26] = 16'd88;
        step_size_table[27] = 16'd97;
        step_size_table[28] = 16'd107;
        step_size_table[29] = 16'd118;
        step_size_table[30] = 16'd130;
        step_size_table[31] = 16'd143;
        step_size_table[32] = 16'd157;
        step_size_table[33] = 16'd173;
        step_size_table[34] = 16'd190;
        step_size_table[35] = 16'd209;
        step_size_table[36] = 16'd230;
        step_size_table[37] = 16'd253;
        step_size_table[38] = 16'd279;
        step_size_table[39] = 16'd307;
        step_size_table[40] = 16'd337;
        step_size_table[41] = 16'd371;
        step_size_table[42] = 16'd408;
        step_size_table[43] = 16'd449;
        step_size_table[44] = 16'd494;
        step_size_table[45] = 16'd544;
        step_size_table[46] = 16'd598;
        step_size_table[47] = 16'd658;
        step_size_table[48] = 16'd724;
        step_size_table[49] = 16'd796;
        step_size_table[50] = 16'd876;
        step_size_table[51] = 16'd963;
        step_size_table[52] = 16'd1060;
        step_size_table[53] = 16'd1166;
        step_size_table[54] = 16'd1282;
        step_size_table[55] = 16'd1411;
        step_size_table[56] = 16'd1552;
        step_size_table[57] = 16'd1707;
        step_size_table[58] = 16'd1878;
        step_size_table[59] = 16'd2066;
        step_size_table[60] = 16'd2272;
        step_size_table[61] = 16'd2499;
        step_size_table[62] = 16'd2749;
        step_size_table[63] = 16'd3024;
        step_size_table[64] = 16'd3327;
        step_size_table[65] = 16'd3660;
        step_size_table[66] = 16'd4026;
        step_size_table[67] = 16'd4428;
        step_size_table[68] = 16'd4871;
        step_size_table[69] = 16'd5358;
        step_size_table[70] = 16'd5894;
        step_size_table[71] = 16'd6484;
        step_size_table[72] = 16'd7132;
        step_size_table[73] = 16'd7845;
        step_size_table[74] = 16'd8630;
        step_size_table[75] = 16'd9493;
        step_size_table[76] = 16'd10442;
        step_size_table[77] = 16'd11487;
        step_size_table[78] = 16'd12635;
        step_size_table[79] = 16'd13899;
        step_size_table[80] = 16'd15289;
        step_size_table[81] = 16'd16818;
        step_size_table[82] = 16'd18500;
        step_size_table[83] = 16'd20350;
        step_size_table[84] = 16'd22385;
        step_size_table[85] = 16'd24623;
        step_size_table[86] = 16'd27086;
        step_size_table[87] = 16'd29794;
        step_size_table[88] = 16'd32767;

        index_adjust[0]  = -1;
        index_adjust[1]  = -1;
        index_adjust[2]  = -1;
        index_adjust[3]  = -1;
        index_adjust[4]  = 2;
        index_adjust[5]  = 4;
        index_adjust[6]  = 6;
        index_adjust[7]  = 8;
        index_adjust[8]  = -1;
        index_adjust[9]  = -1;
        index_adjust[10] = -1;
        index_adjust[11] = -1;
        index_adjust[12] = 2;
        index_adjust[13] = 4;
        index_adjust[14] = 6;
        index_adjust[15] = 8;
    end

    // Clock generation
    always #5 clock = ~clock;

    // Task to apply reset
    task automatic apply_reset;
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
    // Correct IMA ADPCM dequantization: diff = step_size >> 3
    // Then add step_size >> 2 if bit 0 set, step_size >> 1 if bit 1 set, step_size if bit 2 set
    function automatic logic signed [18:0] compute_dequant(
        input logic [3:0] pcm_code,
        input logic [14:0] step_size
    );
        logic signed [18:0] diff;
        logic [14:0] ss;
        ss = step_size;
        // Start with step_size >> 3
        diff = {4'd0, ss} >> 3;
        // Check bit 0 (LSB of magnitude)
        if (pcm_code[0])
            diff = diff + ({4'd0, ss} >> 2);
        // Check bit 1
        if (pcm_code[1])
            diff = diff + ({4'd0, ss} >> 1);
        // Check bit 2
        if (pcm_code[2])
            diff = diff + {4'd0, ss};
        // Sign bit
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
        integer new_idx;
        new_idx = integer'(current_step_index) + integer'(index_adjust[pcm_code]);
        if (new_idx < 0)
            compute_new_step_index = 7'd0;
        else if (new_idx > 88)
            compute_new_step_index = 7'd88;
        else
            compute_new_step_index = new_idx[6:0];
    endfunction

    // Function to compute expected predictor update with saturation
    // predictorSamp is 19 bits signed: range -2^18 to 2^18-1
    function automatic logic signed [18:0] compute_expected_predictor(
        input logic signed [18:0] current_predictor,
        input logic signed [18:0] dequant_val
    );
        logic signed [19:0] sum;
        sum = current_predictor + dequant_val;
        // 19-bit signed saturation: max = 2^18 - 1 = 262143, min = -2^18 = -262144
        if (sum > 20'sd262143)
            compute_expected_predictor = 19'sd262143;
        else if (sum < -20'sd262144)
            compute_expected_predictor = -19'sd262144;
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
        logic signed [15:0] expected_out;
        integer wait_count;

        // Wait for inReady with timeout
        wait_count = 0;
        while (inReady !== 1'b1 && wait_count < 100) begin
            @(posedge clock);
            wait_count = wait_count + 1;
        end
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] %s: Timeout waiting for inReady", scenario);
        end

        // Drive input on negedge to avoid races
        @(negedge clock);
        inPCM <= pcm_code;
        inValid <= 1'b1;
        @(negedge clock);
        inValid <= 1'b0;

        // Wait for outValid with timeout
        wait_count = 0;
        while (outValid !== 1'b1 && wait_count < 100) begin
            @(posedge clock);
            wait_count = wait_count + 1;
        end
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] %s: Timeout waiting for outValid", scenario);
        end

        // Sample output after posedge where outValid is stable
        // outSamp is 16-bit saturated version of internal 19-bit predictor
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

        // outValid should be high
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] %s: outValid not asserted", scenario);
        end

        // Wait one cycle to allow internal state to settle
        @(posedge clock);
    endtask

    // Main test sequence
    initial begin
        // Local variables for test
        logic signed [18:0] current_predictor;
        logic [6:0] current_step_index;
        logic [14:0] current_step_size;
        logic signed [18:0] dequant_val;
        logic signed [18:0] expected_pred;
        logic [6:0] expected_step_idx;
        logic [3:0] pcm_code;

        // Initialize
        clock = 1'b0;
        reset = 1'b1;
        inValid = 1'b0;
        inStateLoad = 1'b0;
        inPCM = 4'd0;
        inPredictSamp = 16'd0;
        inStepIndex = 7'd0;

        // Wait for table initialization
        #1;

        // Apply reset
        apply_reset();

        // ============================================
        // Test 1: valid_input_normal
        // ============================================
        // Load initial state: predictor = 1000, step_index = 10
        current_predictor = 19'sd1000;
        current_step_index = 7'd10;
        load_state(current_predictor[15:0], current_step_index);

        // Drive a normal input: PCM code = 2 (positive small)
        pcm_code = 4'd2;
        current_step_size = step_size_table[current_step_index][14:0];
        dequant_val = compute_dequant(pcm_code, current_step_size);
        expected_pred = compute_expected_predictor(current_predictor, dequant_val);
        expected_step_idx = compute_new_step_index(current_step_index, pcm_code);
        drive_and_check(pcm_code, expected_pred, expected_step_idx, "valid_input_normal");

        // Update tracking
        current_predictor = expected_pred;
        current_step_index = expected_step_idx;

        // Drive another normal input: PCM code = 5 (positive medium)
        pcm_code = 4'd5;
        current_step_size = step_size_table[current_step_index][14:0];
        dequant_val = compute_dequant(pcm_code, current_step_size);
        expected_pred = compute_expected_predictor(current_predictor, dequant_val);
        expected_step_idx = compute_new_step_index(current_step_index, pcm_code);
        drive_and_check(pcm_code, expected_pred, expected_step_idx, "valid_input_normal_2");

        // Update tracking
        current_predictor = expected_pred;
        current_step_index = expected_step_idx;

        // Drive a negative input: PCM code = 8 (negative small)
        pcm_code = 4'd8;
        current_step_size = step_size_table[current_step_index][14:0];
        dequant_val = compute_dequant(pcm_code, current_step_size);
        expected_pred = compute_expected_predictor(current_predictor, dequant_val);
        expected_step_idx = compute_new_step_index(current_step_index, pcm_code);
        drive_and_check(pcm_code, expected_pred, expected_step_idx, "valid_input_normal_3");

        // ============================================
        // Test 2: valid_input_positive_overflow
        // ============================================
        // Load initial state: predictor near max positive, step_index = 88 (max step size)
        current_predictor = 19'sd262000;  // Near max 262143
        current_step_index = 7'd88;
        load_state(current_predictor[15:0], current_step_index);

        // Drive a large positive input: PCM code = 7 (max positive)
        pcm_code = 4'd7;
        current_step_size = step_size_table[current_step_index][14:0];
        dequant_val = compute_dequant(pcm_code, current_step_size);
        expected_pred = compute_expected_predictor(current_predictor, dequant_val);
        expected_step_idx = compute_new_step_index(current_step_index, pcm_code);

        // Expected predictor should saturate at 262143
        if (expected_pred !== 19'sd262143) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] valid_input_positive_overflow: Expected saturation to 262143, got %d",
                   expected_pred);
        end

        drive_and_check(pcm_code, expected_pred, expected_step_idx, "valid_input_positive_overflow");

        // ============================================
        // Test 3: valid_input_negative_overflow
        // ============================================
        // Load initial state: predictor near max negative, step_index = 88 (max step size)
        current_predictor = -19'sd262000;  // Near min -262144
        current_step_index = 7'd88;
        load_state(current_predictor[15:0], current_step_index);

        // Drive a large negative input: PCM code = 15 (max negative magnitude)
        pcm_code = 4'd15;
        current_step_size = step_size_table[current_step_index][14:0];
        dequant_val = compute_dequant(pcm_code, current_step_size);
        expected_pred = compute_expected_predictor(current_predictor, dequant_val);
        expected_step_idx = compute_new_step_index(current_step_index, pcm_code);

        // Expected predictor should saturate at -262144
        if (expected_pred !== -19'sd262144) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] valid_input_negative_overflow: Expected saturation to -262144, got %d",
                   expected_pred);
        end

        drive_and_check(pcm_code, expected_pred, expected_step_idx, "valid_input_negative_overflow");

        // ============================================
        // Test 4: Corner case - predictor exactly at boundary
        // ============================================
        // Test positive boundary: predictor at max, add positive -> should saturate
        current_predictor = 19'sd262143;
        current_step_index = 7'd10;
        load_state(current_predictor[15:0], current_step_index);

        pcm_code = 4'd1;  // Small positive
        current_step_size = step_size_table[current_step_index][14:0];
        dequant_val = compute_dequant(pcm_code, current_step_size);
        expected_pred = compute_expected_predictor(current_predictor, dequant_val);
        expected_step_idx = compute_new_step_index(current_step_index, pcm_code);

        if (expected_pred !== 19'sd262143) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] positive_boundary: Expected saturation to 262143, got %d",
                   expected_pred);
        end

        drive_and_check(pcm_code, expected_pred, expected_step_idx, "positive_boundary");

        // Test negative boundary: predictor at min, add negative -> should saturate
        current_predictor = -19'sd262144;
        current_step_index = 7'd10;
        load_state(current_predictor[15:0], current_step_index);

        pcm_code = 4'd9;  // Small negative
        current_step_size = step_size_table[current_step_index][14:0];
        dequant_val = compute_dequant(pcm_code, current_step_size);
        expected_pred = compute_expected_predictor(current_predictor, dequant_val);
        expected_step_idx = compute_new_step_index(current_step_index, pcm_code);

        if (expected_pred !== -19'sd262144) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] negative_boundary: Expected saturation to -262144, got %d",
                   expected_pred);
        end

        drive_and_check(pcm_code, expected_pred, expected_step_idx, "negative_boundary");

        // ============================================
        // Test 5: Verify predictor valid flag behavior
        // ============================================
        begin
            logic signed [15:0] expected_out;
            integer wait_count;

            // Load state
            current_predictor = 19'sd500;
            current_step_index = 7'd20;
            load_state(current_predictor[15:0], current_step_index);

            // Drive input
            pcm_code = 4'd3;
            current_step_size = step_size_table[current_step_index][14:0];
            dequant_val = compute_dequant(pcm_code, current_step_size);
            expected_pred = compute_expected_predictor(current_predictor, dequant_val);
            expected_step_idx = compute_new_step_index(current_step_index, pcm_code);

            // Wait for inReady
            wait_count = 0;
            while (inReady !== 1'b1 && wait_count < 100) begin
                @(posedge clock);
                wait_count = wait_count + 1;
            end
            if (inReady !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] pred_valid_flag: Timeout waiting for inReady");
            end

            // Drive on negedge
            @(negedge clock);
            inPCM <= pcm_code;
            inValid <= 1'b1;
            @(negedge clock);
            inValid <= 1'b0;

            // Wait for outValid
            wait_count = 0;
            while (outValid !== 1'b1 && wait_count < 100) begin
                @(posedge clock);
                wait_count = wait_count + 1;
            end
            if (outValid !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] pred_valid_flag: outValid not asserted after valid input");
            end

            // Check outSamp
            if (expected_pred > 19'sd32767)
                expected_out = 16'sd32767;
            else if (expected_pred < -19'sd32768)
                expected_out = -16'sd32768;
            else
                expected_out = expected_pred[15:0];

            if (outSamp !== expected_out) begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] pred_valid_flag: outSamp mismatch. Expected %d, got %d",
                       expected_out, outSamp);
            end

            @(posedge clock);
        end

        // All tests passed
        $display("PASS: [REQ_PREDICTOR_UPDATE]");
        $finish;
    end

endmodule
