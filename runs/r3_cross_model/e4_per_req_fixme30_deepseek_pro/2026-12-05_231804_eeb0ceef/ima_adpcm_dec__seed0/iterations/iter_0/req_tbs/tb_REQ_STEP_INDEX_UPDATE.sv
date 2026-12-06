module tb_REQ_STEP_INDEX_UPDATE;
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

    // Step size table from IMA ADPCM specification
    localparam int STEP_SIZE_TABLE[0:88] = '{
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

    // Index adjustment table from IMA ADPCM specification
    localparam int INDEX_ADJUST[0:15] = '{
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
        inStateLoad <= 1'b0;
        inPredictSamp <= 16'b0;
        inStepIndex <= 7'b0;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);
    endtask

    // Task to load initial state
    task automatic load_state(input [15:0] pred, input [6:0] step_idx);
        inStateLoad <= 1'b1;
        inPredictSamp <= pred;
        inStepIndex <= step_idx;
        inValid <= 1'b0;
        inPCM <= 4'b0;
        @(posedge clock);
        inStateLoad <= 1'b0;
        @(posedge clock);
    endtask

    // Task to send a PCM sample and wait for processing
    task automatic send_pcm(input [3:0] pcm_val);
        // Wait for inReady
        while (!inReady) begin
            @(posedge clock);
        end
        inPCM <= pcm_val;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'b0;
        // Wait for outValid to ensure processing is complete
        while (!outValid) begin
            @(posedge clock);
        end
    endtask

    // Function to compute expected step index after update
    function automatic int compute_expected_step_index(
        input [6:0] current_step_index,
        input [3:0] pcm_code
    );
        int adjustment;
        int pre_step_index;
        int clamped_index;
        
        adjustment = INDEX_ADJUST[pcm_code];
        pre_step_index = int'(current_step_index) + adjustment;
        
        // Clamp to 0..88
        if (pre_step_index < 0)
            clamped_index = 0;
        else if (pre_step_index > 88)
            clamped_index = 88;
        else
            clamped_index = pre_step_index;
        
        return clamped_index;
    endfunction

    // Task to verify step index update
    task automatic verify_step_index_update(
        input [6:0] initial_step_index,
        input [3:0] pcm_code,
        input [6:0] expected_step_index
    );
        logic [6:0] actual_step_index;
        
        // The step index is internal. We can verify it indirectly by
        // observing the behavior through subsequent decoding.
        // However, for this test, we need to check the internal state.
        // Since we cannot access internal signals directly in a black-box test,
        // we will verify the step index update by checking the output sample
        // against a reference model that uses the expected step index.
        
        // For a more direct verification, we can use hierarchical access
        // if supported, but to be safe, we'll verify through functional behavior.
        // Actually, let's use hierarchical access to check the internal stepIndex.
        // Icarus Verilog supports hierarchical references.
        
        // Wait a cycle for the internal state to update after outValid
        @(posedge clock);
        actual_step_index = dut.stepIndex;
        
        if (actual_step_index !== expected_step_index) begin
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] Step index mismatch. Initial=%0d, PCM=0x%0h, Expected=%0d, Actual=%0d",
                   initial_step_index, pcm_code, expected_step_index, actual_step_index);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clock = 1'b0;
        reset = 1'b1;
        inValid = 1'b0;
        inPCM = 4'b0;
        inStateLoad = 1'b0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;
        
        // Apply reset
        repeat(3) @(posedge clock);
        reset = 1'b0;
        @(posedge clock);
        
        $display("=== Starting REQ_STEP_INDEX_UPDATE tests ===");
        
        // Test 1: Step index underflow
        // When step index is 0 and we apply a negative adjustment (-1),
        // the step index should be clamped to 0.
        begin
            int initial_idx;
            logic [3:0] pcm_code;
            int expected_idx;
            
            initial_idx = 0;
            pcm_code = 4'b0000; // Index adjustment = -1
            expected_idx = compute_expected_step_index(initial_idx[6:0], pcm_code);
            
            $display("Test 1: Step index underflow. Initial=%0d, PCM=0x%0h, Expected=%0d",
                     initial_idx, pcm_code, expected_idx);
            
            load_state(16'd0, initial_idx[6:0]);
            send_pcm(pcm_code);
            verify_step_index_update(initial_idx[6:0], pcm_code, expected_idx[6:0]);
            
            $display("  PASSED");
        end
        
        // Test 2: Step index overflow
        // When step index is 88 and we apply a positive adjustment (+8),
        // the step index should be clamped to 88.
        begin
            int initial_idx;
            logic [3:0] pcm_code;
            int expected_idx;
            
            initial_idx = 88;
            pcm_code = 4'b0111; // Index adjustment = +8
            expected_idx = compute_expected_step_index(initial_idx[6:0], pcm_code);
            
            $display("Test 2: Step index overflow. Initial=%0d, PCM=0x%0h, Expected=%0d",
                     initial_idx, pcm_code, expected_idx);
            
            load_state(16'd0, initial_idx[6:0]);
            send_pcm(pcm_code);
            verify_step_index_update(initial_idx[6:0], pcm_code, expected_idx[6:0]);
            
            $display("  PASSED");
        end
        
        // Test 3: Step index normal operation
        // Test various normal cases where no clamping occurs.
        begin
            int test_cases[0:5][0:1]; // {initial_idx, pcm_code}
            int i;
            int initial_idx;
            logic [3:0] pcm_code;
            int expected_idx;
            
            // Define test cases: {initial_step_index, pcm_code}
            test_cases[0][0] = 10;  test_cases[0][1] = 4'b0100; // adj=+2 -> 12
            test_cases[1][0] = 50;  test_cases[1][1] = 4'b0000; // adj=-1 -> 49
            test_cases[2][0] = 30;  test_cases[2][1] = 4'b0110; // adj=+6 -> 36
            test_cases[3][0] = 1;   test_cases[3][1] = 4'b0001; // adj=-1 -> 0 (underflow boundary)
            test_cases[4][0] = 87;  test_cases[4][1] = 4'b0111; // adj=+8 -> 88 (overflow boundary, but 87+8=95 clamped to 88)
            test_cases[5][0] = 44;  test_cases[5][1] = 4'b0101; // adj=+4 -> 48
            
            for (i = 0; i < 6; i++) begin
                initial_idx = test_cases[i][0];
                pcm_code = test_cases[i][1][3:0];
                expected_idx = compute_expected_step_index(initial_idx[6:0], pcm_code);
                
                $display("Test 3.%0d: Normal step index update. Initial=%0d, PCM=0x%0h, Expected=%0d",
                         i, initial_idx, pcm_code, expected_idx);
                
                load_state(16'd0, initial_idx[6:0]);
                send_pcm(pcm_code);
                verify_step_index_update(initial_idx[6:0], pcm_code, expected_idx[6:0]);
                
                $display("  PASSED");
            end
        end
        
        // Test 4: Verify that step index is NOT updated when inStateLoad is asserted
        begin
            int initial_idx;
            logic [3:0] pcm_code;
            int expected_idx;
            
            initial_idx = 40;
            pcm_code = 4'b0100; // adj=+2 -> 42 normally
            
            $display("Test 4: No step index update during inStateLoad. Initial=%0d", initial_idx);
            
            // Load state and immediately load again with same values
            // This should not trigger a step index update
            load_state(16'd0, initial_idx[6:0]);
            
            // Now assert inStateLoad with inValid also asserted
            // inStateLoad should take precedence
            inStateLoad <= 1'b1;
            inPredictSamp <= 16'd100;
            inStepIndex <= 7'd50;
            inPCM <= pcm_code;
            inValid <= 1'b1;
            @(posedge clock);
            inStateLoad <= 1'b0;
            inValid <= 1'b0;
            @(posedge clock);
            
            // After state load, step index should be 50, not 42
            if (dut.stepIndex !== 7'd50) begin
                $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] Step index should not update during inStateLoad. Expected=50, Actual=%0d",
                       dut.stepIndex);
            end
            
            $display("  PASSED");
        end
        
        // Test 5: Verify that step index is NOT updated when reset is asserted
        begin
            int initial_idx;
            logic [3:0] pcm_code;
            
            initial_idx = 30;
            pcm_code = 4'b0100; // adj=+2 -> 32 normally
            
            $display("Test 5: No step index update during reset. Initial=%0d", initial_idx);
            
            load_state(16'd0, initial_idx[6:0]);
            
            // Assert reset and try to send data
            reset <= 1'b1;
            inPCM <= pcm_code;
            inValid <= 1'b1;
            @(posedge clock);
            reset <= 1'b0;
            inValid <= 1'b0;
            @(posedge clock);
            
            // After reset, step index should be reset to 0, not updated
            if (dut.stepIndex !== 7'd0) begin
                $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] Step index should be 0 after reset. Actual=%0d",
                       dut.stepIndex);
            end
            
            $display("  PASSED");
        end
        
        // Test 6: Comprehensive boundary testing
        // Test all PCM codes at boundaries (step index 0 and 88)
        begin
            int pcm_val;
            int initial_idx;
            int expected_idx;
            
            $display("Test 6: Boundary testing at step index 0 with all PCM codes");
            initial_idx = 0;
            for (pcm_val = 0; pcm_val < 16; pcm_val++) begin
                expected_idx = compute_expected_step_index(initial_idx[6:0], pcm_val[3:0]);
                load_state(16'd0, initial_idx[6:0]);
                send_pcm(pcm_val[3:0]);
                verify_step_index_update(initial_idx[6:0], pcm_val[3:0], expected_idx[6:0]);
            end
            $display("  PASSED");
            
            $display("Test 7: Boundary testing at step index 88 with all PCM codes");
            initial_idx = 88;
            for (pcm_val = 0; pcm_val < 16; pcm_val++) begin
                expected_idx = compute_expected_step_index(initial_idx[6:0], pcm_val[3:0]);
                load_state(16'd0, initial_idx[6:0]);
                send_pcm(pcm_val[3:0]);
                verify_step_index_update(initial_idx[6:0], pcm_val[3:0], expected_idx[6:0]);
            end
            $display("  PASSED");
        end
        
        // Test 8: Verify clamping at exact boundaries
        begin
            int initial_idx;
            logic [3:0] pcm_code;
            int expected_idx;
            
            $display("Test 8: Clamping at exact boundary - underflow from index 0 with max negative adjustment");
            initial_idx = 0;
            pcm_code = 4'b0000; // adj=-1
            expected_idx = 0; // clamped
            load_state(16'd0, initial_idx[6:0]);
            send_pcm(pcm_code);
            verify_step_index_update(initial_idx[6:0], pcm_code, expected_idx[6:0]);
            $display("  PASSED");
            
            $display("Test 9: Clamping at exact boundary - overflow from index 88 with max positive adjustment");
            initial_idx = 88;
            pcm_code = 4'b0111; // adj=+8
            expected_idx = 88; // clamped
            load_state(16'd0, initial_idx[6:0]);
            send_pcm(pcm_code);
            verify_step_index_update(initial_idx[6:0], pcm_code, expected_idx[6:0]);
            $display("  PASSED");
            
            $display("Test 10: Clamping near boundary - index 1 with negative adjustment");
            initial_idx = 1;
            pcm_code = 4'b0000; // adj=-1
            expected_idx = 0; // clamped to 0
            load_state(16'd0, initial_idx[6:0]);
            send_pcm(pcm_code);
            verify_step_index_update(initial_idx[6:0], pcm_code, expected_idx[6:0]);
            $display("  PASSED");
            
            $display("Test 11: Clamping near boundary - index 87 with positive adjustment");
            initial_idx = 87;
            pcm_code = 4'b0111; // adj=+8
            expected_idx = 88; // 87+8=95 clamped to 88
            load_state(16'd0, initial_idx[6:0]);
            send_pcm(pcm_code);
            verify_step_index_update(initial_idx[6:0], pcm_code, expected_idx[6:0]);
            $display("  PASSED");
        end
        
        $display("=== ALL TESTS PASSED ===");
        $display("PASS: [REQ_STEP_INDEX_UPDATE]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] Simulation timeout - tests did not complete");
    end

endmodule
