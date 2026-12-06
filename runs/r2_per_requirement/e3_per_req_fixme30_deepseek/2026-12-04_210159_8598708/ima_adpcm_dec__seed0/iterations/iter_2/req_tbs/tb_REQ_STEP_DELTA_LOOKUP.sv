module tb_REQ_STEP_DELTA_LOOKUP;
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
    
    // Testbench control signals
    logic [6:0] test_stepIndex;
    logic [18:0] test_predictorSamp;  // 19-bit predictor as per spec
    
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
    
    // Clock generation
    initial begin
        clock = 0;
        forever #5 clock = ~clock;
    end
    
    // Task to initialize DUT state
    task initialize_dut(input [15:0] pred_samp, input [6:0] step_idx);
        begin
            @(negedge clock);
            reset = 1;
            inValid = 0;
            inStateLoad = 0;
            inPCM = 4'd0;
            inPredictSamp = 16'd0;
            inStepIndex = 7'd0;
            @(negedge clock);
            reset = 0;
            @(negedge clock);
            // Load initial state
            inStateLoad = 1;
            inPredictSamp = pred_samp;
            inStepIndex = step_idx;
            @(negedge clock);
            inStateLoad = 0;
            @(negedge clock);
            // Set test predictor to 19-bit value (sign-extended from 16-bit)
            test_predictorSamp = {{3{pred_samp[15]}}, pred_samp};
            test_stepIndex = step_idx;
        end
    endtask
    
    // Task to send one ADPCM code and check output
    task send_code_and_check(input [3:0] code);
        logic [6:0] expected_step_index;
        logic [15:0] expected_out;
        logic [18:0] expected_predictor;
        logic [14:0] step_size;
        logic [18:0] dequant_samp;
        logic [19:0] pre_pred;
        logic [16:0] pre_out;
        logic [7:0] pre_step_index;
        logic [3:0] sign_bit;
        logic [2:0] code_mag;
        logic [4:0] step_delta;
        logic [14:0] step_table [0:88];
        
        // Initialize step table (standard IMA ADPCM)
        step_table[0] = 7;    step_table[1] = 8;    step_table[2] = 9;
        step_table[3] = 10;   step_table[4] = 11;   step_table[5] = 12;
        step_table[6] = 13;   step_table[7] = 14;   step_table[8] = 16;
        step_table[9] = 17;   step_table[10] = 19;  step_table[11] = 21;
        step_table[12] = 23;  step_table[13] = 25;  step_table[14] = 28;
        step_table[15] = 31;  step_table[16] = 34;  step_table[17] = 37;
        step_table[18] = 41;  step_table[19] = 45;  step_table[20] = 50;
        step_table[21] = 55;  step_table[22] = 60;  step_table[23] = 66;
        step_table[24] = 73;  step_table[25] = 80;  step_table[26] = 88;
        step_table[27] = 97;  step_table[28] = 107; step_table[29] = 118;
        step_table[30] = 130; step_table[31] = 143; step_table[32] = 157;
        step_table[33] = 173; step_table[34] = 190; step_table[35] = 209;
        step_table[36] = 230; step_table[37] = 253; step_table[38] = 279;
        step_table[39] = 307; step_table[40] = 337; step_table[41] = 371;
        step_table[42] = 408; step_table[43] = 449; step_table[44] = 494;
        step_table[45] = 544; step_table[46] = 598; step_table[47] = 658;
        step_table[48] = 724; step_table[49] = 796; step_table[50] = 876;
        step_table[51] = 963; step_table[52] = 1060; step_table[53] = 1166;
        step_table[54] = 1282; step_table[55] = 1411; step_table[56] = 1552;
        step_table[57] = 1707; step_table[58] = 1878; step_table[59] = 2066;
        step_table[60] = 2272; step_table[61] = 2499; step_table[62] = 2749;
        step_table[63] = 3024; step_table[64] = 3327; step_table[65] = 3660;
        step_table[66] = 4026; step_table[67] = 4428; step_table[68] = 4871;
        step_table[69] = 5358; step_table[70] = 5894; step_table[71] = 6484;
        step_table[72] = 7132; step_table[73] = 7845; step_table[74] = 8630;
        step_table[75] = 9493; step_table[76] = 10442; step_table[77] = 11487;
        step_table[78] = 12635; step_table[79] = 13899; step_table[80] = 15289;
        step_table[81] = 16818; step_table[82] = 18500; step_table[83] = 20350;
        step_table[84] = 22385; step_table[85] = 24623; step_table[86] = 27086;
        step_table[87] = 29794; step_table[88] = 32767;
        
        begin
            @(negedge clock);
            inPCM = code;
            inValid = 1;
            @(negedge clock);
            inValid = 0;
            
            // Calculate expected values using 19-bit predictor
            step_size = step_table[test_stepIndex];
            sign_bit = code[3];
            code_mag = code[2:0];
            
            // Dequantization
            dequant_samp = 19'd0;
            if (code_mag[2]) dequant_samp = dequant_samp + (step_size >> 3);
            if (code_mag[1]) dequant_samp = dequant_samp + (step_size >> 2);
            if (code_mag[0]) dequant_samp = dequant_samp + (step_size >> 1);
            dequant_samp = dequant_samp + (step_size >> 3);
            if (sign_bit) dequant_samp = -dequant_samp;
            
            // Prediction correction using 19-bit predictor
            pre_pred = test_predictorSamp + dequant_samp;
            
            // Step delta lookup (requirement under test)
            case (code_mag)
                3'd0: step_delta = 5'd31; // -1
                3'd1: step_delta = 5'd31; // -1
                3'd2: step_delta = 5'd31; // -1
                3'd3: step_delta = 5'd31; // -1
                3'd4: step_delta = 5'd2;
                3'd5: step_delta = 5'd4;
                3'd6: step_delta = 5'd6;
                3'd7: step_delta = 5'd8;
                default: step_delta = 5'd0;
            endcase
            
            // Calculate expected step index
            if (step_delta == 5'd31) begin
                if (test_stepIndex > 0)
                    expected_step_index = test_stepIndex - 1;
                else
                    expected_step_index = 0;
            end else begin
                pre_step_index = test_stepIndex + step_delta;
                if (pre_step_index > 88)
                    expected_step_index = 7'd88;
                else
                    expected_step_index = pre_step_index[6:0];
            end
            
            // Calculate expected output with proper saturation
            if (pre_pred > 19'sd32767)
                expected_out = 16'h7FFF;
            else if (pre_pred < -19'sd32768)
                expected_out = 16'h8000;
            else
                expected_out = pre_pred[15:0];
            
            // Wait for output
            @(posedge clock);
            @(negedge clock);
            
            // Check output
            if (outValid !== 1) begin
                $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] outValid not asserted for code %0d", code);
            end
            if (outSamp !== expected_out) begin
                $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] outSamp mismatch for code %0d: expected %0d, got %0d", 
                       code, expected_out, outSamp);
            end
            
            // Update test state with 19-bit predictor
            test_predictorSamp = pre_pred[18:0];
            test_stepIndex = expected_step_index;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset = 0;
        inValid = 0;
        inStateLoad = 0;
        inPCM = 4'd0;
        inPredictSamp = 16'd0;
        inStepIndex = 7'd0;
        test_predictorSamp = 19'd0;
        test_stepIndex = 7'd0;
        
        // Test all 8 delta codes
        // Use a known step index to verify delta calculation
        // Test delta_code_0 (code 0, expected delta -1)
        initialize_dut(16'd1000, 7'd40);
        send_code_and_check(4'd0);
        
        // Test delta_code_1 (code 1, expected delta -1)
        initialize_dut(16'd1000, 7'd40);
        send_code_and_check(4'd1);
        
        // Test delta_code_2 (code 2, expected delta -1)
        initialize_dut(16'd1000, 7'd40);
        send_code_and_check(4'd2);
        
        // Test delta_code_3 (code 3, expected delta -1)
        initialize_dut(16'd1000, 7'd40);
        send_code_and_check(4'd3);
        
        // Test delta_code_4 (code 4, expected delta +2)
        initialize_dut(16'd1000, 7'd40);
        send_code_and_check(4'd4);
        
        // Test delta_code_5 (code 5, expected delta +4)
        initialize_dut(16'd1000, 7'd40);
        send_code_and_check(4'd5);
        
        // Test delta_code_6 (code 6, expected delta +6)
        initialize_dut(16'd1000, 7'd40);
        send_code_and_check(4'd6);
        
        // Test delta_code_7 (code 7, expected delta +8)
        initialize_dut(16'd1000, 7'd40);
        send_code_and_check(4'd7);
        
        // Additional edge case: step index at boundary
        // Test with step index 0 (minimum)
        initialize_dut(16'd0, 7'd0);
        send_code_and_check(4'd0);  // Should stay at 0
        
        // Test with step index 88 (maximum)
        initialize_dut(16'd0, 7'd88);
        send_code_and_check(4'd7);   // Should saturate at 88
        
        $display("PASS: [REQ_STEP_DELTA_LOOKUP]");
        $finish;
    end
    
endmodule
