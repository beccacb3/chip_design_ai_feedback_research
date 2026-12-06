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
    localparam int STEP_SIZE_TABLE [0:88] = '{
        0: 7,
        1: 8,
        2: 9,
        3: 10,
        4: 11,
        5: 12,
        6: 13,
        7: 14,
        8: 16,
        9: 17,
        10: 19,
        11: 21,
        12: 23,
        13: 25,
        14: 28,
        15: 31,
        16: 34,
        17: 37,
        18: 41,
        19: 45,
        20: 50,
        21: 55,
        22: 60,
        23: 66,
        24: 73,
        25: 80,
        26: 88,
        27: 97,
        28: 107,
        29: 118,
        30: 130,
        31: 143,
        32: 157,
        33: 173,
        34: 190,
        35: 209,
        36: 230,
        37: 253,
        38: 279,
        39: 307,
        40: 337,
        41: 371,
        42: 408,
        43: 449,
        44: 494,
        45: 544,
        46: 598,
        47: 658,
        48: 724,
        49: 796,
        50: 876,
        51: 963,
        52: 1060,
        53: 1166,
        54: 1282,
        55: 1411,
        56: 1552,
        57: 1707,
        58: 1878,
        59: 2066,
        60: 2272,
        61: 2499,
        62: 2749,
        63: 3024,
        64: 3327,
        65: 3660,
        66: 4026,
        67: 4428,
        68: 4871,
        69: 5358,
        70: 5894,
        71: 6484,
        72: 7132,
        73: 7845,
        74: 8630,
        75: 9493,
        76: 10442,
        77: 11487,
        78: 12635,
        79: 13899,
        80: 15289,
        81: 16818,
        82: 18500,
        83: 20350,
        84: 22385,
        85: 24623,
        86: 27086,
        87: 29794,
        88: 32767
    };

    // Maximum step size (index 88)
    localparam int MAX_STEP_SIZE = 32767;

    // IMA ADPCM index adjustment table
    localparam int INDEX_ADJUST [0:15] = '{
        0: -1,
        1: -1,
        2: -1,
        3: -1,
        4: 2,
        5: 4,
        6: 6,
        7: 8,
        8: -1,
        9: -1,
        10: -1,
        11: -1,
        12: 2,
        13: 4,
        14: 6,
        15: 8
    };

    // Clock generation: 10ns period
    always #5 clock = ~clock;

    // Task to apply reset
    task automatic apply_reset;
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
        if (idx <= 88)
            get_expected_step_size = STEP_SIZE_TABLE[idx];
        else
            get_expected_step_size = MAX_STEP_SIZE;
    endfunction

    // Function to compute expected output for a given ADPCM code, step size, and predictor
    // Implements the IMA ADPCM dequantization formula:
    //   diff = (code & 7) * step + (step >> 1)   for magnitude 1..7
    //   diff = step >> 3                          for magnitude 0
    //   if sign bit set, diff = -diff
    //   result = predictor + diff, clamped to 16-bit signed range
    function automatic int compute_expected_output(
        input [3:0] code,
        input int step,
        input int predictor
    );
        int magnitude;
        int diff;
        int result;
        int sign;

        magnitude = code[2:0];
        sign = code[3];

        if (magnitude == 0) begin
            diff = step >> 3;
        end else begin
            diff = (magnitude * step) + (step >> 1);
        end

        if (sign)
            diff = -diff;

        result = predictor + diff;

        // Clamp to 16-bit signed range
        if (result > 32767)
            result = 32767;
        else if (result < -32768)
            result = -32768;

        return result;
    endfunction

    // Function to compute expected next step index
    function automatic int compute_next_index(input [6:0] current_idx, input [3:0] code);
        int adj;
        int next_idx;
        adj = INDEX_ADJUST[code];
        next_idx = current_idx + adj;
        if (next_idx < 0)
            next_idx = 0;
        else if (next_idx > 88)
            next_idx = 88;
        return next_idx;
    endfunction

    // Task to verify step size lookup by checking output behavior
    // We load a known state, send a code, and verify the output matches
    // the expected IMA ADPCM decoding formula using the correct step size.
    task automatic verify_step_size_behavior(
        input [6:0] index,
        input [3:0] code,
        input [15:0] predictor
    );
        int expected_ss;
        int expected_out;
        int expected_next_idx;
        logic [15:0] actual_out;
        int actual_next_idx_behavior;

        expected_ss = get_expected_step_size(index);
        expected_out = compute_expected_output(code, expected_ss, predictor);
        expected_next_idx = compute_next_index(index, code);

        // Load state with given predictor and step index
        load_state(predictor, index);

        // Send the ADPCM code
        send_sample(code, actual_out);

        // Check output matches expected
        if (actual_out !== expected_out[15:0]) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] Output mismatch for index=%0d, code=%0d, predictor=%0d. Expected step_size=%0d, expected output=%0d, got %0d",
                   index, code, predictor, expected_ss, expected_out, actual_out);
        end

        // Now verify that the step index updated correctly by sending another code
        // and checking the output behavior reflects the new step size.
        // We send code 0 (which produces diff = step>>3) and verify output.
        // First, we need to know the predictor after the first sample.
        // The predictor becomes the output of the first sample.
        // So we send code 0 and check output matches expected using the updated step size.
        begin
            int new_expected_ss;
            int new_expected_out;
            logic [15:0] new_actual_out;

            new_expected_ss = get_expected_step_size(expected_next_idx[6:0]);
            // Predictor is now the previous output
            new_expected_out = compute_expected_output(4'b0000, new_expected_ss, expected_out);

            send_sample(4'b0000, new_actual_out);

            if (new_actual_out !== new_expected_out[15:0]) begin
                $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] Step index update verification failed for initial index=%0d, code=%0d. Expected next index=%0d, next step_size=%0d, expected second output=%0d, got %0d",
                       index, code, expected_next_idx, new_expected_ss, new_expected_out, new_actual_out);
            end
        end
    endtask

    // Main test sequence
    initial begin
        int i;
        int test_idx;
        logic [15:0] out_val;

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

        // Test 1: step_index_zero (index 0)
        $display("Test: step_index_zero (index 0)");
        verify_step_size_behavior(7'd0, 4'b0001, 16'd0);
        verify_step_size_behavior(7'd0, 4'b0010, 16'd100);
        verify_step_size_behavior(7'd0, 4'b1001, 16'd0);

        // Test 2: step_index_max (index 88)
        $display("Test: step_index_max (index 88)");
        verify_step_size_behavior(7'd88, 4'b0001, 16'd0);
        verify_step_size_behavior(7'd88, 4'b0111, 16'd0);
        verify_step_size_behavior(7'd88, 4'b1111, 16'd0);

        // Test 3: step_index_out_of_range (indices 89 to 127)
        $display("Test: step_index_out_of_range (indices 89..127)");
        for (i = 89; i <= 127; i = i + 1) begin
            test_idx = i;
            verify_step_size_behavior(test_idx[6:0], 4'b0001, 16'd0);
        end

        // Test 4: step_index_intermediate (selected indices)
        $display("Test: step_index_intermediate (selected indices)");
        verify_step_size_behavior(7'd1, 4'b0010, 16'd0);
        verify_step_size_behavior(7'd10, 4'b0011, 16'd0);
        verify_step_size_behavior(7'd20, 4'b0100, 16'd0);
        verify_step_size_behavior(7'd30, 4'b0101, 16'd0);
        verify_step_size_behavior(7'd40, 4'b0110, 16'd0);
        verify_step_size_behavior(7'd50, 4'b0111, 16'd0);
        verify_step_size_behavior(7'd60, 4'b1000, 16'd0);
        verify_step_size_behavior(7'd70, 4'b1001, 16'd0);
        verify_step_size_behavior(7'd80, 4'b1010, 16'd0);
        verify_step_size_behavior(7'd87, 4'b1011, 16'd0);

        // Test 5: Verify step index clamping at boundaries
        $display("Test: step index clamping at boundaries");
        // Start at index 0, send code that would decrease index (should clamp to 0)
        verify_step_size_behavior(7'd0, 4'b0000, 16'd0);
        // Start at index 88, send code that would increase index (should clamp to 88)
        verify_step_size_behavior(7'd88, 4'b0111, 16'd0);

        // Test 6: Verify all ADPCM codes produce correct output for a known step size
        $display("Test: all ADPCM codes with index 10");
        begin
            int code_val;
            for (code_val = 0; code_val < 16; code_val = code_val + 1) begin
                verify_step_size_behavior(7'd10, code_val[3:0], 16'd0);
            end
        end

        // Test 7: Verify step size update sequence with multiple samples
        $display("Test: step size update sequence");
        begin
            int expected_idx_model;
            int expected_ss_model;
            int expected_out_model;
            int predictor_model;
            logic [15:0] actual_out;
            int code_val;
            int test_seq [0:9];
            int seq_len;
            int j;

            // Define a test sequence of ADPCM codes
            test_seq[0] = 1;
            test_seq[1] = 3;
            test_seq[2] = 7;
            test_seq[3] = 0;
            test_seq[4] = 8;
            test_seq[5] = 12;
            test_seq[6] = 2;
            test_seq[7] = 15;
            test_seq[8] = 4;
            test_seq[9] = 9;
            seq_len = 10;

            // Initialize model state
            expected_idx_model = 10;
            predictor_model = 0;

            // Load DUT with initial state
            load_state(predictor_model[15:0], expected_idx_model[6:0]);

            for (j = 0; j < seq_len; j = j + 1) begin
                code_val = test_seq[j];
                expected_ss_model = get_expected_step_size(expected_idx_model[6:0]);
                expected_out_model = compute_expected_output(code_val[3:0], expected_ss_model, predictor_model);
                expected_idx_model = compute_next_index(expected_idx_model[6:0], code_val[3:0]);

                send_sample(code_val[3:0], actual_out);

                if (actual_out !== expected_out_model[15:0]) begin
                    $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] Sequence mismatch at step %0d. Code=%0d, expected output=%0d, got %0d",
                           j, code_val, expected_out_model, actual_out);
                end

                // Update predictor model for next iteration
                predictor_model = expected_out_model;
            end
        end

        $display("PASS: [REQ_STEP_SIZE_LOOKUP]");
        $finish;
    end

endmodule
