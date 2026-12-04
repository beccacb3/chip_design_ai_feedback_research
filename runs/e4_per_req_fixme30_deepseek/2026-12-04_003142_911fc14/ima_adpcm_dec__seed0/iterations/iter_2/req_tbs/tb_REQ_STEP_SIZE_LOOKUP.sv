module tb_REQ_STEP_SIZE_LOOKUP;
    // DUT interface signals
    logic clock;
    logic reset;
    logic [3:0] inPCM;
    logic inValid;
    logic inReady;
    logic [15:0] inPredictSamp;
    logic [6:0] inStepIndex;
    logic inStateLoad;
    logic [15:0] outSamp;
    logic outValid;
    
    // IMA ADPCM step size table (standard values)
    int step_table[0:88];
    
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
    
    // Initialize step table
    initial begin
        step_table[0] = 7;
        step_table[1] = 8;
        step_table[2] = 9;
        step_table[3] = 10;
        step_table[4] = 11;
        step_table[5] = 12;
        step_table[6] = 13;
        step_table[7] = 14;
        step_table[8] = 16;
        step_table[9] = 17;
        step_table[10] = 19;
        step_table[11] = 21;
        step_table[12] = 23;
        step_table[13] = 25;
        step_table[14] = 28;
        step_table[15] = 31;
        step_table[16] = 34;
        step_table[17] = 37;
        step_table[18] = 41;
        step_table[19] = 45;
        step_table[20] = 50;
        step_table[21] = 55;
        step_table[22] = 60;
        step_table[23] = 66;
        step_table[24] = 73;
        step_table[25] = 80;
        step_table[26] = 88;
        step_table[27] = 97;
        step_table[28] = 107;
        step_table[29] = 118;
        step_table[30] = 130;
        step_table[31] = 143;
        step_table[32] = 157;
        step_table[33] = 173;
        step_table[34] = 190;
        step_table[35] = 209;
        step_table[36] = 230;
        step_table[37] = 253;
        step_table[38] = 279;
        step_table[39] = 307;
        step_table[40] = 337;
        step_table[41] = 371;
        step_table[42] = 408;
        step_table[43] = 449;
        step_table[44] = 494;
        step_table[45] = 544;
        step_table[46] = 598;
        step_table[47] = 658;
        step_table[48] = 724;
        step_table[49] = 796;
        step_table[50] = 876;
        step_table[51] = 963;
        step_table[52] = 1060;
        step_table[53] = 1166;
        step_table[54] = 1282;
        step_table[55] = 1411;
        step_table[56] = 1552;
        step_table[57] = 1707;
        step_table[58] = 1878;
        step_table[59] = 2066;
        step_table[60] = 2272;
        step_table[61] = 2499;
        step_table[62] = 2749;
        step_table[63] = 3024;
        step_table[64] = 3327;
        step_table[65] = 3660;
        step_table[66] = 4026;
        step_table[67] = 4428;
        step_table[68] = 4871;
        step_table[69] = 5358;
        step_table[70] = 5894;
        step_table[71] = 6484;
        step_table[72] = 7132;
        step_table[73] = 7845;
        step_table[74] = 8630;
        step_table[75] = 9493;
        step_table[76] = 10442;
        step_table[77] = 11487;
        step_table[78] = 12635;
        step_table[79] = 13899;
        step_table[80] = 15289;
        step_table[81] = 16818;
        step_table[82] = 18500;
        step_table[83] = 20350;
        step_table[84] = 22385;
        step_table[85] = 24623;
        step_table[86] = 27086;
        step_table[87] = 29794;
        step_table[88] = 32767;
    end
    
    // Clock generation
    initial begin
        clock = 0;
        forever #5 clock = ~clock;
    end
    
    // Task to initialize and reset DUT
    task reset_dut();
        begin
            reset = 1;
            inPCM = 4'b0000;
            inValid = 0;
            inPredictSamp = 16'h0000;
            inStepIndex = 7'h00;
            inStateLoad = 0;
            @(posedge clock);
            #1;
            reset = 0;
        end
    endtask
    
    // Task to load initial state
    task load_state(input [15:0] pred_samp, input [6:0] step_idx);
        begin
            @(posedge clock);
            #1;
            inPredictSamp = pred_samp;
            inStepIndex = step_idx;
            inStateLoad = 1;
            @(posedge clock);
            #1;
            inStateLoad = 0;
        end
    endtask
    
    // Task to send one ADPCM sample and verify step size behavior
    task send_sample_and_check(input [3:0] pcm_code, input [6:0] expected_step_idx, input int expected_step_size);
        int step_adjust[0:7];
        int new_idx;
        int expected_out;
        int actual_out;
        int step_size_used;
        begin
            // Initialize step adjustment table
            step_adjust[0] = -1;
            step_adjust[1] = -1;
            step_adjust[2] = -1;
            step_adjust[3] = -1;
            step_adjust[4] = 2;
            step_adjust[5] = 4;
            step_adjust[6] = 6;
            step_adjust[7] = 8;
            
            // Send sample
            @(posedge clock);
            #1;
            inPCM = pcm_code;
            inValid = 1;
            @(posedge clock);
            #1;
            inValid = 0;
            
            // Wait for output valid
            wait(outValid);
            #1;
            
            // Calculate expected output based on step size
            // For IMA ADPCM, the dequantization formula is:
            // For codes 0-3: predictor + (2*code+1)*step_size/8
            // For codes 4-7: predictor - (2*(code-4)+1)*step_size/8
            case (pcm_code)
                4'b0000: expected_out = 0 + (1 * expected_step_size / 8);
                4'b0001: expected_out = 0 + (3 * expected_step_size / 8);
                4'b0010: expected_out = 0 + (5 * expected_step_size / 8);
                4'b0011: expected_out = 0 + (7 * expected_step_size / 8);
                4'b0100: expected_out = 0 - (1 * expected_step_size / 8);
                4'b0101: expected_out = 0 - (3 * expected_step_size / 8);
                4'b0110: expected_out = 0 - (5 * expected_step_size / 8);
                4'b0111: expected_out = 0 - (7 * expected_step_size / 8);
                default: expected_out = 0;
            endcase
            
            // Clamp to 16-bit signed range
            if (expected_out > 32767) expected_out = 32767;
            if (expected_out < -32768) expected_out = -32768;
            
            actual_out = $signed(outSamp);
            
            // Check output matches expected
            if (actual_out !== expected_out) begin
                $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] Output mismatch: expected %0d, got %0d for step_idx %0d, code %0d", 
                       expected_out, actual_out, expected_step_idx, pcm_code);
            end
            
            // Calculate expected next step index
            new_idx = expected_step_idx + step_adjust[pcm_code];
            if (new_idx < 0) new_idx = 0;
            if (new_idx > 88) new_idx = 88;
            
            // Verify step size was used correctly by checking output magnitude
            // The output should be within the range of possible values
            // given the step size and predictor
            if (actual_out > (expected_step_size * 7 / 8) || 
                actual_out < -(expected_step_size * 7 / 8)) begin
                $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] Output out of expected range for step size %0d: %0d", 
                       expected_step_size, actual_out);
            end
        end
    endtask
    
    // Test scenario: step_index_zero
    task test_step_index_zero();
        begin
            $display("Testing step_index_zero...");
            reset_dut();
            load_state(16'h0000, 7'h00);
            
            // Send samples and verify step size 7 is used
            send_sample_and_check(4'b0000, 7'h00, 7);
            send_sample_and_check(4'b0001, 7'h00, 7);
            send_sample_and_check(4'b0010, 7'h00, 7);
        end
    endtask
    
    // Test scenario: step_index_max
    task test_step_index_max();
        begin
            $display("Testing step_index_max...");
            reset_dut();
            load_state(16'h0000, 7'd88);
            
            // Send samples and verify step size 32767 is used
            send_sample_and_check(4'b0000, 7'd88, 32767);
            send_sample_and_check(4'b0111, 7'd88, 32767);
            send_sample_and_check(4'b0100, 7'd88, 32767);
        end
    endtask
    
    // Test scenario: step_index_out_of_range
    task test_step_index_out_of_range();
        begin
            $display("Testing step_index_out_of_range...");
            reset_dut();
            
            // Test with index 89 (out of range, should default to max)
            load_state(16'h0000, 7'd89);
            send_sample_and_check(4'b0000, 7'd89, 32767);
            
            // Test with index 127 (out of range, should default to max)
            reset_dut();
            load_state(16'h0000, 7'd127);
            send_sample_and_check(4'b0000, 7'd127, 32767);
        end
    endtask
    
    // Test scenario: step_index_intermediate
    task test_step_index_intermediate();
        begin
            $display("Testing step_index_intermediate...");
            reset_dut();
            
            // Test with index 44 (intermediate value)
            load_state(16'h0000, 7'd44);
            send_sample_and_check(4'b0000, 7'd44, 494);
            
            // Test with index 22 (another intermediate value)
            reset_dut();
            load_state(16'h0000, 7'd22);
            send_sample_and_check(4'b0000, 7'd22, 60);
            
            // Test with index 66 (another intermediate value)
            reset_dut();
            load_state(16'h0000, 7'd66);
            send_sample_and_check(4'b0000, 7'd66, 4026);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset = 0;
        inPCM = 4'b0000;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        inStateLoad = 0;
        
        // Wait for reset
        @(posedge clock);
        #1;
        
        // Run all test scenarios
        test_step_index_zero();
        test_step_index_max();
        test_step_index_out_of_range();
        test_step_index_intermediate();
        
        // All tests passed
        $display("PASS: [REQ_STEP_SIZE_LOOKUP]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] Test timeout");
    end
    
endmodule
