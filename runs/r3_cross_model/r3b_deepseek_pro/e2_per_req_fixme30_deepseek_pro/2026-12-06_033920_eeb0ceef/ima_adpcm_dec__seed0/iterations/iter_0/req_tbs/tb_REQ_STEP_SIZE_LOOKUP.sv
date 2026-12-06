module tb_REQ_STEP_SIZE_LOOKUP;

    // DUT signals
    logic            clock;
    logic            reset;
    logic [3:0]      inPCM;
    logic            inValid;
    logic            inReady;
    logic [15:0]     inPredictSamp;
    logic [6:0]      inStepIndex;
    logic            inStateLoad;
    logic [15:0]     outSamp;
    logic            outValid;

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

    // IMA ADPCM standard step size table (index 0..88)
    // Values are 16-bit unsigned, but stepSize is 15 bits internally.
    // The table values fit within 15 bits (max 32767).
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

    // Maximum step size (index 88)
    localparam int MAX_STEP_SIZE = 32767;

    // Clock generation: 10ns period
    always #5 clock = ~clock;

    // Task to apply reset
    task automatic apply_reset();
        reset <= 1'b1;
        inValid <= 1'b0;
        inPCM <= 4'd0;
        inPredictSamp <= 16'd0;
        inStepIndex <= 7'd0;
        inStateLoad <= 1'b0;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);
    endtask

    // Task to load initial state via inStateLoad
    task automatic load_state(input [15:0] pred, input [6:0] step_idx);
        inStateLoad <= 1'b1;
        inPredictSamp <= pred;
        inStepIndex <= step_idx;
        inValid <= 1'b0;
        inPCM <= 4'd0;
        @(posedge clock);
        inStateLoad <= 1'b0;
        @(posedge clock);
    endtask

    // Task to send one ADPCM sample and wait for output
    // Returns the output sample value
    task automatic send_sample(input [3:0] pcm, output [15:0] samp);
        // Wait for inReady
        while (!inReady) begin
            @(posedge clock);
        end
        inValid <= 1'b1;
        inPCM <= pcm;
        @(posedge clock);
        inValid <= 1'b0;
        // Wait for outValid
        while (!outValid) begin
            @(posedge clock);
        end
        samp = outSamp;
        @(posedge clock); // consume the valid cycle
    endtask

    // Function to get expected step size from index
    function automatic int get_expected_step_size(input [6:0] idx);
        if (idx <= 7'd88)
            return STEP_SIZE_TABLE[idx];
        else
            return MAX_STEP_SIZE;
    endfunction

    // Task to verify step size indirectly through output behavior
    // We can infer step size by sending known ADPCM codes and checking output differences.
    // For a given step size S and ADPCM code C, the dequantized difference is:
    //   diff = (C & 4'h7) * S + (S >> 1)   if (C & 4'h7) != 0
    //   diff = 0                            if (C & 4'h7) == 0
    //   if C[3] == 1, diff = -diff
    // The output sample = predictor + diff (clamped to 16-bit signed range)
    // We can set predictor to 0, send a code, and observe output to back-calculate step size.

    // Task to check step size for a given index
    task automatic check_step_size(input [6:0] index);
        automatic int expected_ss;
        automatic int observed_ss;
        automatic logic [15:0] out_val;
        automatic logic [3:0] test_code = 4'b0001; // code 1: diff = 1*S + S/2 = 1.5*S
        automatic int diff_expected;

        expected_ss = get_expected_step_size(index);

        // Load state with predictor=0 and the target step index
        load_state(16'd0, index);

        // Send test_code and capture output
        send_sample(test_code, out_val);

        // For code 1 (binary 0001), magnitude = 1, sign positive
        // diff = 1 * S + S/2 = S + S/2 = (3*S)/2
        // Since predictor was 0, output should be diff (clamped)
        // We can compute observed step size from output
        // out_val = (3 * S) / 2  => S = (2 * out_val) / 3
        // Use integer arithmetic carefully
        if (out_val < 0) begin
            // Should not happen for positive code with predictor 0
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] Unexpected negative output for positive code");
        end

        // observed_ss = (2 * out_val) / 3
        // But due to integer division, we need to check tolerance
        // Actually, the exact formula: diff = (code_mag * S + S/2) for code_mag != 0
        // code_mag = 1, so diff = S + S/2 = S + floor(S/2)
        // So out_val = S + S/2 (integer division)
        // We can compute S from out_val: S = out_val - out_val/3? Not exact.
        // Better: compute expected output from expected_ss and compare.
        diff_expected = expected_ss + (expected_ss >> 1); // S + S/2
        // Clamp to 16-bit signed range
        if (diff_expected > 32767)
            diff_expected = 32767;
        else if (diff_expected < -32768)
            diff_expected = -32768;

        if (out_val != diff_expected) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] Step size mismatch for index %0d. Expected step size %0d, expected output %0d, got %0d",
                   index, expected_ss, diff_expected, out_val);
        end

        // Also test with code 2 (binary 0010): magnitude 2, diff = 2*S + S/2 = 2.5*S
        test_code = 4'b0010;
        load_state(16'd0, index);
        send_sample(test_code, out_val);
        diff_expected = 2 * expected_ss + (expected_ss >> 1);
        if (diff_expected > 32767)
            diff_expected = 32767;
        else if (diff_expected < -32768)
            diff_expected = -32768;
        if (out_val != diff_expected) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] Step size mismatch for index %0d with code 2. Expected step size %0d, expected output %0d, got %0d",
                   index, expected_ss, diff_expected, out_val);
        end

        // Test with negative code (code 9 = 1001): magnitude 1, sign negative
        // diff = -(S + S/2)
        test_code = 4'b1001;
        load_state(16'd0, index);
        send_sample(test_code, out_val);
        diff_expected = -(expected_ss + (expected_ss >> 1));
        if (diff_expected < -32768)
            diff_expected = -32768;
        else if (diff_expected > 32767)
            diff_expected = 32767;
        if (out_val != diff_expected) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] Step size mismatch for index %0d with negative code. Expected step size %0d, expected output %0d, got %0d",
                   index, expected_ss, diff_expected, out_val);
        end
    endtask

    // Main test sequence
    initial begin
        clock = 1'b0;
        reset = 1'b1;
        inValid = 1'b0;
        inPCM = 4'd0;
        inPredictSamp = 16'd0;
        inStepIndex = 7'd0;
        inStateLoad = 1'b0;

        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);

        // Wait for DUT to be ready after reset
        while (!inReady) begin
            @(posedge clock);
        end

        $display("Starting REQ_STEP_SIZE_LOOKUP tests...");

        // Test 1: step_index_zero
        $display("Test: step_index_zero (index 0)");
        check_step_size(7'd0);

        // Test 2: step_index_max (index 88)
        $display("Test: step_index_max (index 88)");
        check_step_size(7'd88);

        // Test 3: step_index_out_of_range (index 89 to 127)
        $display("Test: step_index_out_of_range (indices 89..127)");
        for (int i = 89; i <= 127; i++) begin
            check_step_size(7'(i));
        end

        // Test 4: step_index_intermediate (sample of indices between 1 and 87)
        $display("Test: step_index_intermediate (selected indices)");
        // Test a few representative indices
        check_step_size(7'd1);
        check_step_size(7'd10);
        check_step_size(7'd20);
        check_step_size(7'd30);
        check_step_size(7'd40);
        check_step_size(7'd50);
        check_step_size(7'd60);
        check_step_size(7'd70);
        check_step_size(7'd80);
        check_step_size(7'd87);

        // Additional check: verify that step size updates correctly after multiple samples
        // The step index should update based on ADPCM code, and step size should follow.
        $display("Test: step size update sequence");
        begin
            automatic int expected_idx;
            automatic int expected_ss;
            automatic logic [15:0] out_val;
            automatic int diff_expected;

            // Start with index 0
            expected_idx = 0;
            load_state(16'd0, expected_idx);

            // Send a sequence of codes and verify step size indirectly
            // Code 0: magnitude 0, diff = 0, step index change = -1 (clamped to 0)
            // Expected output = predictor (0) + 0 = 0
            send_sample(4'b0000, out_val);
            if (out_val != 16'd0) begin
                $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] Code 0 should produce 0 output, got %0d", out_val);
            end
            // Step index should become 0 (clamped)
            expected_idx = 0;
            expected_ss = get_expected_step_size(expected_idx);

            // Next code 1: magnitude 1, diff = S + S/2, step index change = +2
            // Output = diff
            diff_expected = expected_ss + (expected_ss >> 1);
            if (diff_expected > 32767) diff_expected = 32767;
            send_sample(4'b0001, out_val);
            if (out_val != diff_expected) begin
                $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] Sequence step size mismatch. Expected output %0d, got %0d", diff_expected, out_val);
            end
            expected_idx = 2; // 0 + 2
            expected_ss = get_expected_step_size(expected_idx);

            // Next code 2: magnitude 2, diff = 2*S + S/2, step index change = +4
            diff_expected = 2 * expected_ss + (expected_ss >> 1);
            if (diff_expected > 32767) diff_expected = 32767;
            // Load state again to reset predictor to 0 for clean measurement
            load_state(16'd0, expected_idx);
            send_sample(4'b0010, out_val);
            if (out_val != diff_expected) begin
                $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] Sequence step size mismatch after update. Expected output %0d, got %0d", diff_expected, out_val);
            end
        end

        $display("PASS: [REQ_STEP_SIZE_LOOKUP]");
        $finish;
    end

endmodule
