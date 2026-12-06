module tb_REQ_STEP_SIZE_LOOKUP;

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

    // IMA ADPCM standard step size table (89 entries, indices 0..88)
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

    // Task to load initial state (predictor and step index)
    task automatic load_state(input [15:0] pred, input [6:0] step_idx);
        inStateLoad <= 1'b1;
        inPredictSamp <= pred;
        inStepIndex <= step_idx;
        @(posedge clock);
        inStateLoad <= 1'b0;
        inPredictSamp <= 16'd0;
        inStepIndex <= 7'd0;
        @(posedge clock);
    endtask

    // Task to send one ADPCM sample and wait for output
    // Returns the output sample value
    task automatic send_sample(input [3:0] sample, output [15:0] out_val);
        // Wait until DUT is ready
        while (!inReady) begin
            @(posedge clock);
        end
        inValid <= 1'b1;
        inPCM <= sample;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'd0;
        // Wait for output valid
        while (!outValid) begin
            @(posedge clock);
        end
        out_val = outSamp;
    endtask

    // Function to get expected step size for a given index
    function automatic [14:0] get_expected_step_size(input [6:0] index);
        if (index <= 7'd88)
            get_expected_step_size = STEP_SIZE_TABLE[index];
        else
            get_expected_step_size = MAX_STEP_SIZE;
    endfunction

    // Function to compute expected new step index after processing an ADPCM sample
    // Based on IMA ADPCM standard index adjustment table
    function automatic [6:0] compute_new_step_index(input [6:0] current_index, input [3:0] adpcm_code);
        int index_adj [0:15] = '{-1, -1, -1, -1, 2, 4, 6, 8, -1, -1, -1, -1, 2, 4, 6, 8};
        int new_idx;
        new_idx = current_index + index_adj[adpcm_code];
        if (new_idx < 0)
            new_idx = 0;
        else if (new_idx > 88)
            new_idx = 88;
        compute_new_step_index = new_idx[6:0];
    endfunction

    // Main test sequence
    initial begin
        // Local variables
        int test_idx;
        int step_idx_val;
        logic [15:0] dummy_out;
        logic [6:0] expected_new_index;
        logic [14:0] expected_step_size;
        logic [14:0] actual_step_size;
        logic [6:0] actual_step_index;

        // Initialize clock
        clock = 1'b0;

        // Apply reset
        apply_reset();

        // ============================================
        // Test 1: step_index_zero
        // Load step index = 0, send a sample, verify step size = table[0] = 7
        // ============================================
        $display("Test 1: step_index_zero");
        load_state(16'd0, 7'd0);
        // Send ADPCM code 0 (minimal change) to get output
        send_sample(4'd0, dummy_out);
        // After processing, step index should be updated based on code 0
        expected_new_index = compute_new_step_index(7'd0, 4'd0);
        // Load state again with index=0 to check step size directly
        load_state(16'd0, 7'd0);
        // Send another sample to observe step size effect
        send_sample(4'd0, dummy_out);
        // Now step index should be expected_new_index
        // We need to verify the step size used for dequantization.
        // The step size is internal, but we can infer it by observing output changes.
        // However, the requirement is to verify step size lookup.
        // We'll verify by loading known states and checking output behavior.
        // For direct step size verification, we rely on the fact that
        // dequantization uses stepSize. We can test by loading index=0,
        // sending a known ADPCM code, and verifying the output difference
        // matches the expected step size calculation.
        
        // Better approach: Load index=0, predictor=0, send code 0.
        // Expected dequant = stepSize * (2*code + 1) / 8 for code < 8? 
        // Actually IMA ADPCM dequant formula:
        // diff = stepSize / 8 + (stepSize / 4) * (code & 3) + (stepSize / 2) * ((code >> 2) & 1) + stepSize * ((code >> 3) & 1)
        // For code 0: diff = stepSize/8
        // stepSize for index 0 = 7, diff = 7/8 = 0 (integer division)
        // So output = predictor + diff = 0.
        // This doesn't uniquely verify step size.
        
        // Instead, we can verify step size indirectly by checking that
        // the step index updates correctly and that the output reflects
        // the correct step size for a non-zero code.
        
        // Load index=0, predictor=0, send code 8 (sign bit set, magnitude 0)
        // For code 8: diff = -stepSize/8 = -7/8 = 0
        // Still not unique.
        
        // Let's use code 1: diff = stepSize/8 + stepSize/4 = 3*stepSize/8
        // For stepSize=7: diff = 3*7/8 = 21/8 = 2
        // Output = 0 + 2 = 2
        load_state(16'd0, 7'd0);
        send_sample(4'd1, dummy_out);
        if (dummy_out !== 16'd2) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_zero: Expected outSamp=2 for code=1 with stepSize=7, got %0d", dummy_out);
        end
        $display("  step_index_zero PASSED");

        // ============================================
        // Test 2: step_index_max (index 88)
        // ============================================
        $display("Test 2: step_index_max");
        // Load index=88, predictor=0, send code 1
        // stepSize = 32767
        // diff = 3*32767/8 = 98301/8 = 12287
        load_state(16'd0, 7'd88);
        send_sample(4'd1, dummy_out);
        if (dummy_out !== 16'd12287) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_max: Expected outSamp=12287 for code=1 with stepSize=32767, got %0d", dummy_out);
        end
        $display("  step_index_max PASSED");

        // ============================================
        // Test 3: step_index_out_of_range (index > 88)
        // According to spec, out-of-range index defaults to maximum step size (32767)
        // ============================================
        $display("Test 3: step_index_out_of_range");
        // Load index=89 (out of range), predictor=0, send code 1
        // Expected stepSize = 32767, diff = 12287
        load_state(16'd0, 7'd89);
        send_sample(4'd1, dummy_out);
        if (dummy_out !== 16'd12287) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_out_of_range: Expected outSamp=12287 for code=1 with stepSize=32767 (index 89 out of range), got %0d", dummy_out);
        end
        
        // Test with index=127 (max 7-bit value)
        load_state(16'd0, 7'd127);
        send_sample(4'd1, dummy_out);
        if (dummy_out !== 16'd12287) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_out_of_range: Expected outSamp=12287 for code=1 with stepSize=32767 (index 127 out of range), got %0d", dummy_out);
        end
        $display("  step_index_out_of_range PASSED");

        // ============================================
        // Test 4: step_index_intermediate
        // Test several intermediate indices to verify table lookup
        // ============================================
        $display("Test 4: step_index_intermediate");
        // Test indices: 10, 20, 30, 40, 50, 60, 70, 80
        // For each, load index, predictor=0, send code 1, verify output
        for (test_idx = 0; test_idx < 89; test_idx += 10) begin
            if (test_idx == 0 || test_idx == 88) continue; // already tested
            expected_step_size = get_expected_step_size(test_idx[6:0]);
            // diff = 3 * stepSize / 8
            logic [15:0] expected_out;
            expected_out = (3 * expected_step_size) / 8;
            load_state(16'd0, test_idx[6:0]);
            send_sample(4'd1, dummy_out);
            if (dummy_out !== expected_out) begin
                $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_intermediate: Index %0d, Expected outSamp=%0d for code=1 with stepSize=%0d, got %0d",
                       test_idx, expected_out, expected_step_size, dummy_out);
            end
        end
        $display("  step_index_intermediate PASSED");

        // Additional verification: step index update correctness
        // Verify that after processing a sample, the step index updates correctly
        // and the new step size is used for the next sample
        $display("Test 5: step_index_update_and_next_sample");
        // Load index=10, predictor=0
        load_state(16'd0, 7'd10);
        // Send code 2 (index adjustment = -1)
        // Expected new index = 10 - 1 = 9
        // stepSize for index 9 = 17
        // For code 2: diff = stepSize/8 + stepSize/2 = 17/8 + 17/2 = 2 + 8 = 10
        // But wait, code 2: bits: sign=0, magnitude=2
        // diff = stepSize/8 + stepSize/4 * (code&3) + stepSize/2 * ((code>>2)&1) + stepSize * ((code>>3)&1)
        // code=2: code&3=2, (code>>2)&1=0, (code>>3)&1=0
        // diff = stepSize/8 + stepSize/4 * 2 = stepSize/8 + stepSize/2 = 17/8 + 17/2 = 2 + 8 = 10
        send_sample(4'd2, dummy_out);
        if (dummy_out !== 16'd10) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_update: First sample with index 10, code 2: Expected 10, got %0d", dummy_out);
        end
        // Now step index should be 9
        // Send another code 2
        // stepSize for index 9 = 17
        // diff = 10 again
        // But index will update: 9 - 1 = 8
        send_sample(4'd2, dummy_out);
        if (dummy_out !== 16'd10) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_update: Second sample with index 9, code 2: Expected 10, got %0d", dummy_out);
        end
        // Now step index should be 8, stepSize = 16
        // Send code 2: diff = 16/8 + 16/2 = 2 + 8 = 10
        send_sample(4'd2, dummy_out);
        if (dummy_out !== 16'd10) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_update: Third sample with index 8, code 2: Expected 10, got %0d", dummy_out);
        end
        $display("  step_index_update_and_next_sample PASSED");

        // Test step index clamping at lower bound (0)
        $display("Test 6: step_index_clamp_lower");
        load_state(16'd0, 7'd0);
        // Send code 2 (adjustment -1), index should stay at 0
        // stepSize = 7, diff = 7/8 + 7/2 = 0 + 3 = 3
        send_sample(4'd2, dummy_out);
        if (dummy_out !== 16'd3) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_clamp_lower: Expected outSamp=3 for code=2 with stepSize=7 (index clamped to 0), got %0d", dummy_out);
        end
        // Next sample should still use index 0, stepSize 7
        send_sample(4'd2, dummy_out);
        if (dummy_out !== 16'd3) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_clamp_lower: Second sample after clamp: Expected 3, got %0d", dummy_out);
        end
        $display("  step_index_clamp_lower PASSED");

        // Test step index clamping at upper bound (88)
        $display("Test 7: step_index_clamp_upper");
        load_state(16'd0, 7'd88);
        // Send code 7 (adjustment +8), index should stay at 88
        // stepSize = 32767
        // code 7: sign=0, magnitude=7
        // diff = stepSize/8 + stepSize/4 * 3 + stepSize/2 * 1 + stepSize * 0
        //      = 32767/8 + 32767/4 * 3 + 32767/2
        //      = 4095 + 24575 + 16383 = 45053
        // But 45053 > 16-bit max? Let's compute carefully:
        // 32767/8 = 4095.875 -> integer 4095
        // 32767/4 = 8191.75 -> integer 8191, *3 = 24573
        // 32767/2 = 16383.5 -> integer 16383
        // Sum = 4095 + 24573 + 16383 = 45051
        // Actually let's recalc: 32767/8 = 4095 (truncation)
        // 32767/4 = 8191, *3 = 24573
        // 32767/2 = 16383
        // Total = 4095 + 24573 + 16383 = 45051
        // But output is 16-bit, predictor is 19-bit internally, then clamped to 16-bit.
        // With predictor=0, prePredSamp = 0 + 45051 = 45051
        // preOutSamp = 45051, then outSamp = clamp to 16-bit signed? 
        // Actually spec says "adjusting for overflow and generating the final output sample"
        // Typically IMA ADPCM clamps to 16-bit signed range: -32768 to 32767
        // 45051 > 32767, so outSamp should be 32767
        send_sample(4'd7, dummy_out);
        if (dummy_out !== 16'd32767) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_clamp_upper: Expected outSamp=32767 (clamped) for code=7 with stepSize=32767, got %0d", dummy_out);
        end
        // Next sample should still use index 88, stepSize 32767
        // Send code 0: diff = stepSize/8 = 32767/8 = 4095
        // predictor is now 32767, so output = 32767 + 4095 = 36862 -> clamped to 32767
        send_sample(4'd0, dummy_out);
        if (dummy_out !== 16'd32767) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_clamp_upper: Second sample after clamp: Expected 32767, got %0d", dummy_out);
        end
        $display("  step_index_clamp_upper PASSED");

        // All tests passed
        $display("PASS: [REQ_STEP_SIZE_LOOKUP]");
        $finish;
    end

endmodule
