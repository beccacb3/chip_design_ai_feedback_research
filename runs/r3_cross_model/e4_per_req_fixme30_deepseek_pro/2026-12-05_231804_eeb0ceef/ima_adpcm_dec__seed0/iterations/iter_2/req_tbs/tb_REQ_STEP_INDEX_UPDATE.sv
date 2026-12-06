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
    int STEP_SIZE_TABLE[0:88];
    // Index adjustment table from IMA ADPCM specification
    int INDEX_ADJUST[0:15];

    // Initialize tables in initial block (Icarus-compatible)
    initial begin
        STEP_SIZE_TABLE[0]  = 7;     STEP_SIZE_TABLE[1]  = 8;
        STEP_SIZE_TABLE[2]  = 9;     STEP_SIZE_TABLE[3]  = 10;
        STEP_SIZE_TABLE[4]  = 11;    STEP_SIZE_TABLE[5]  = 12;
        STEP_SIZE_TABLE[6]  = 13;    STEP_SIZE_TABLE[7]  = 14;
        STEP_SIZE_TABLE[8]  = 16;    STEP_SIZE_TABLE[9]  = 17;
        STEP_SIZE_TABLE[10] = 19;    STEP_SIZE_TABLE[11] = 21;
        STEP_SIZE_TABLE[12] = 23;    STEP_SIZE_TABLE[13] = 25;
        STEP_SIZE_TABLE[14] = 28;    STEP_SIZE_TABLE[15] = 31;
        STEP_SIZE_TABLE[16] = 34;    STEP_SIZE_TABLE[17] = 37;
        STEP_SIZE_TABLE[18] = 41;    STEP_SIZE_TABLE[19] = 45;
        STEP_SIZE_TABLE[20] = 50;    STEP_SIZE_TABLE[21] = 55;
        STEP_SIZE_TABLE[22] = 60;    STEP_SIZE_TABLE[23] = 66;
        STEP_SIZE_TABLE[24] = 73;    STEP_SIZE_TABLE[25] = 80;
        STEP_SIZE_TABLE[26] = 88;    STEP_SIZE_TABLE[27] = 97;
        STEP_SIZE_TABLE[28] = 107;   STEP_SIZE_TABLE[29] = 118;
        STEP_SIZE_TABLE[30] = 130;   STEP_SIZE_TABLE[31] = 143;
        STEP_SIZE_TABLE[32] = 157;   STEP_SIZE_TABLE[33] = 173;
        STEP_SIZE_TABLE[34] = 190;   STEP_SIZE_TABLE[35] = 209;
        STEP_SIZE_TABLE[36] = 230;   STEP_SIZE_TABLE[37] = 253;
        STEP_SIZE_TABLE[38] = 279;   STEP_SIZE_TABLE[39] = 307;
        STEP_SIZE_TABLE[40] = 337;   STEP_SIZE_TABLE[41] = 371;
        STEP_SIZE_TABLE[42] = 408;   STEP_SIZE_TABLE[43] = 449;
        STEP_SIZE_TABLE[44] = 494;   STEP_SIZE_TABLE[45] = 544;
        STEP_SIZE_TABLE[46] = 598;   STEP_SIZE_TABLE[47] = 658;
        STEP_SIZE_TABLE[48] = 724;   STEP_SIZE_TABLE[49] = 796;
        STEP_SIZE_TABLE[50] = 876;   STEP_SIZE_TABLE[51] = 963;
        STEP_SIZE_TABLE[52] = 1060;  STEP_SIZE_TABLE[53] = 1166;
        STEP_SIZE_TABLE[54] = 1282;  STEP_SIZE_TABLE[55] = 1411;
        STEP_SIZE_TABLE[56] = 1552;  STEP_SIZE_TABLE[57] = 1707;
        STEP_SIZE_TABLE[58] = 1878;  STEP_SIZE_TABLE[59] = 2066;
        STEP_SIZE_TABLE[60] = 2272;  STEP_SIZE_TABLE[61] = 2499;
        STEP_SIZE_TABLE[62] = 2749;  STEP_SIZE_TABLE[63] = 3024;
        STEP_SIZE_TABLE[64] = 3327;  STEP_SIZE_TABLE[65] = 3660;
        STEP_SIZE_TABLE[66] = 4026;  STEP_SIZE_TABLE[67] = 4428;
        STEP_SIZE_TABLE[68] = 4871;  STEP_SIZE_TABLE[69] = 5358;
        STEP_SIZE_TABLE[70] = 5894;  STEP_SIZE_TABLE[71] = 6484;
        STEP_SIZE_TABLE[72] = 7132;  STEP_SIZE_TABLE[73] = 7845;
        STEP_SIZE_TABLE[74] = 8630;  STEP_SIZE_TABLE[75] = 9493;
        STEP_SIZE_TABLE[76] = 10442; STEP_SIZE_TABLE[77] = 11487;
        STEP_SIZE_TABLE[78] = 12635; STEP_SIZE_TABLE[79] = 13899;
        STEP_SIZE_TABLE[80] = 15289; STEP_SIZE_TABLE[81] = 16818;
        STEP_SIZE_TABLE[82] = 18500; STEP_SIZE_TABLE[83] = 20350;
        STEP_SIZE_TABLE[84] = 22385; STEP_SIZE_TABLE[85] = 24623;
        STEP_SIZE_TABLE[86] = 27086; STEP_SIZE_TABLE[87] = 29794;
        STEP_SIZE_TABLE[88] = 32767;

        INDEX_ADJUST[0]  = -1; INDEX_ADJUST[1]  = -1;
        INDEX_ADJUST[2]  = -1; INDEX_ADJUST[3]  = -1;
        INDEX_ADJUST[4]  =  2; INDEX_ADJUST[5]  =  4;
        INDEX_ADJUST[6]  =  6; INDEX_ADJUST[7]  =  8;
        INDEX_ADJUST[8]  = -1; INDEX_ADJUST[9]  = -1;
        INDEX_ADJUST[10] = -1; INDEX_ADJUST[11] = -1;
        INDEX_ADJUST[12] =  2; INDEX_ADJUST[13] =  4;
        INDEX_ADJUST[14] =  6; INDEX_ADJUST[15] =  8;
    end

    // Clock generation
    always #5 clock = ~clock;

    // Task to apply reset
    task automatic apply_reset;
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
    // The step index updates in the same cycle that outValid is asserted
    // (or the cycle after inValid is sampled). We sample it when outValid is high.
    task automatic verify_step_index_update(
        input [6:0] expected_step_index,
        input [3:0] pcm_code,
        input [6:0] initial_step_index
    );
        logic [6:0] actual_step_index;
        
        // outValid is already high when we enter this task (from send_pcm)
        // Sample the internal stepIndex now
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
            verify_step_index_update(expected_idx[6:0], pcm_code, initial_idx[6:0]);
            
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
            verify_step_index_update(expected_idx[6:0], pcm_code, initial_idx[6:0]);
            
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
            test_cases[4][0] = 87;  test_cases[4][1] = 4'b0111; // adj=+8 -> 88 (overflow boundary, 87+8=95 clamped to 88)
            test_cases[5][0] = 44;  test_cases[5][1] = 4'b0101; // adj=+4 -> 48
            
            for (i = 0; i < 6; i++) begin
                initial_idx = test_cases[i][0];
                pcm_code = test_cases[i][1][3:0];
                expected_idx = compute_expected_step_index(initial_idx[6:0], pcm_code);
                
                $display("Test 3.%0d: Normal step index update. Initial=%0d, PCM=0x%0h, Expected=%0d",
                         i, initial_idx, pcm_code, expected_idx);
                
                load_state(16'd0, initial_idx[6:0]);
                send_pcm(pcm_code);
                verify_step_index_update(expected_idx[6:0], pcm_code, initial_idx[6:0]);
                
                $display("  PASSED");
            end
        end
        
        // Test 4: Verify that step index is NOT updated when inStateLoad is asserted
        begin
            int initial_idx;
            logic [3:0] pcm_code;
            
            initial_idx = 40;
            pcm_code = 4'b0100; // adj=+2 -> 42 normally
            
            $display("Test 4: No step index update during inStateLoad. Initial=%0d", initial_idx);
            
            // Load state and immediately load again with same values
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
                verify_step_index_update(expected_idx[6:0], pcm_val[3:0], initial_idx[6:0]);
            end
            $display("  PASSED");
            
            $display("Test 7: Boundary testing at step index 88 with all PCM codes");
            initial_idx = 88;
            for (pcm_val = 0; pcm_val < 16; pcm_val++) begin
                expected_idx = compute_expected_step_index(initial_idx[6:0], pcm_val[3:0]);
                load_state(16'd0, initial_idx[6:0]);
                send_pcm(pcm_val[3:0]);
                verify_step_index_update(expected_idx[6:0], pcm_val[3:0], initial_idx[6:0]);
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
            verify_step_index_update(expected_idx[6:0], pcm_code, initial_idx[6:0]);
            $display("  PASSED");
            
            $display("Test 9: Clamping at exact boundary - overflow from index 88 with max positive adjustment");
            initial_idx = 88;
            pcm_code = 4'b0111; // adj=+8
            expected_idx = 88; // clamped
            load_state(16'd0, initial_idx[6:0]);
            send_pcm(pcm_code);
            verify_step_index_update(expected_idx[6:0], pcm_code, initial_idx[6:0]);
            $display("  PASSED");
            
            $display("Test 10: Clamping near boundary - index 1 with negative adjustment");
            initial_idx = 1;
            pcm_code = 4'b0000; // adj=-1
            expected_idx = 0; // clamped to 0
            load_state(16'd0, initial_idx[6:0]);
            send_pcm(pcm_code);
            verify_step_index_update(expected_idx[6:0], pcm_code, initial_idx[6:0]);
            $display("  PASSED");
            
            $display("Test 11: Clamping near boundary - index 87 with positive adjustment");
            initial_idx = 87;
            pcm_code = 4'b0111; // adj=+8
            expected_idx = 88; // 87+8=95 clamped to 88
            load_state(16'd0, initial_idx[6:0]);
            send_pcm(pcm_code);
            verify_step_index_update(expected_idx[6:0], pcm_code, initial_idx[6:0]);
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
