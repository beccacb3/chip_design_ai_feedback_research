`timescale 1ns/1ps

module tb_REQ_OUTPUT_GENERATION;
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
    
    // IMA ADPCM step size table (standard table)
    integer STEP_TABLE [0:88];
    integer INDEX_ADJUST [0:7];
    
    // Testbench control
    integer test_count;
    
    // Clock generation
    initial begin
        clock = 0;
        forever #5 clock = ~clock;
    end
    
    // Initialize tables
    initial begin
        STEP_TABLE[0] = 7;    STEP_TABLE[1] = 8;    STEP_TABLE[2] = 9;    STEP_TABLE[3] = 10;
        STEP_TABLE[4] = 11;   STEP_TABLE[5] = 12;   STEP_TABLE[6] = 13;   STEP_TABLE[7] = 14;
        STEP_TABLE[8] = 16;   STEP_TABLE[9] = 17;   STEP_TABLE[10] = 19;  STEP_TABLE[11] = 21;
        STEP_TABLE[12] = 23;  STEP_TABLE[13] = 25;  STEP_TABLE[14] = 28;  STEP_TABLE[15] = 31;
        STEP_TABLE[16] = 34;  STEP_TABLE[17] = 37;  STEP_TABLE[18] = 41;  STEP_TABLE[19] = 45;
        STEP_TABLE[20] = 50;  STEP_TABLE[21] = 55;  STEP_TABLE[22] = 60;  STEP_TABLE[23] = 66;
        STEP_TABLE[24] = 73;  STEP_TABLE[25] = 80;  STEP_TABLE[26] = 88;  STEP_TABLE[27] = 97;
        STEP_TABLE[28] = 107; STEP_TABLE[29] = 118; STEP_TABLE[30] = 130; STEP_TABLE[31] = 143;
        STEP_TABLE[32] = 157; STEP_TABLE[33] = 173; STEP_TABLE[34] = 190; STEP_TABLE[35] = 209;
        STEP_TABLE[36] = 230; STEP_TABLE[37] = 253; STEP_TABLE[38] = 279; STEP_TABLE[39] = 307;
        STEP_TABLE[40] = 337; STEP_TABLE[41] = 371; STEP_TABLE[42] = 408; STEP_TABLE[43] = 449;
        STEP_TABLE[44] = 494; STEP_TABLE[45] = 544; STEP_TABLE[46] = 598; STEP_TABLE[47] = 658;
        STEP_TABLE[48] = 724; STEP_TABLE[49] = 796; STEP_TABLE[50] = 876; STEP_TABLE[51] = 963;
        STEP_TABLE[52] = 1060; STEP_TABLE[53] = 1166; STEP_TABLE[54] = 1282; STEP_TABLE[55] = 1411;
        STEP_TABLE[56] = 1552; STEP_TABLE[57] = 1707; STEP_TABLE[58] = 1878; STEP_TABLE[59] = 2066;
        STEP_TABLE[60] = 2272; STEP_TABLE[61] = 2499; STEP_TABLE[62] = 2749; STEP_TABLE[63] = 3024;
        STEP_TABLE[64] = 3327; STEP_TABLE[65] = 3660; STEP_TABLE[66] = 4026; STEP_TABLE[67] = 4428;
        STEP_TABLE[68] = 4871; STEP_TABLE[69] = 5358; STEP_TABLE[70] = 5894; STEP_TABLE[71] = 6484;
        STEP_TABLE[72] = 7132; STEP_TABLE[73] = 7845; STEP_TABLE[74] = 8630; STEP_TABLE[75] = 9493;
        STEP_TABLE[76] = 10442; STEP_TABLE[77] = 11487; STEP_TABLE[78] = 12635; STEP_TABLE[79] = 13899;
        STEP_TABLE[80] = 15289; STEP_TABLE[81] = 16818; STEP_TABLE[82] = 18500; STEP_TABLE[83] = 20350;
        STEP_TABLE[84] = 22385; STEP_TABLE[85] = 24623; STEP_TABLE[86] = 27086; STEP_TABLE[87] = 29794;
        STEP_TABLE[88] = 32767;
        
        INDEX_ADJUST[0] = -1; INDEX_ADJUST[1] = -1; INDEX_ADJUST[2] = -1; INDEX_ADJUST[3] = -1;
        INDEX_ADJUST[4] = 2;  INDEX_ADJUST[5] = 4;  INDEX_ADJUST[6] = 6;  INDEX_ADJUST[7] = 8;
    end
    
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
    
    // Task to initialize/reset DUT
    task reset_dut;
        begin
            reset = 1;
            inPCM = 4'd0;
            inValid = 0;
            inPredictSamp = 16'd0;
            inStepIndex = 7'd0;
            inStateLoad = 0;
            @(posedge clock);
            #1;
            reset = 0;
            @(posedge clock);
            #1;
        end
    endtask
    
    // Task to load initial state
    task load_state(input [15:0] pred, input [6:0] step_idx);
        begin
            @(posedge clock);
            #1;
            inPredictSamp = pred;
            inStepIndex = step_idx;
            inStateLoad = 1;
            @(posedge clock);
            #1;
            inStateLoad = 0;
            @(posedge clock);
            #1;
        end
    endtask
    
    // Task to send one ADPCM sample
    task send_sample(input [3:0] pcm_data);
        begin
            @(posedge clock);
            #1;
            inPCM = pcm_data;
            inValid = 1;
            @(posedge clock);
            #1;
            inValid = 0;
            @(posedge clock);
            #1;
        end
    endtask
    
    // Function to compute expected output based on IMA ADPCM algorithm
    function automatic [15:0] compute_expected_output(
        input [15:0] predictor,
        input [6:0] step_index,
        input [3:0] code
    );
        integer step_size;
        integer dequant_samp;
        integer pre_pred;
        integer pre_out;
        logic [18:0] predictor_19;
        logic [19:0] pre_pred_20;
        logic [16:0] pre_out_17;
        
        begin
            // Get step size from table
            step_size = STEP_TABLE[step_index];
            
            // Dequantization
            dequant_samp = ((2 * code[2:0] + 1) * step_size) / 4;
            if (code[3]) begin
                dequant_samp = -dequant_samp;
            end
            
            // Predictor update (19-bit)
            predictor_19 = {3'b000, predictor};
            pre_pred_20 = predictor_19 + dequant_samp;
            
            // Saturate predictor to 19 bits
            if (pre_pred_20 > 19'h7FFFF) begin
                predictor_19 = 19'h7FFFF;
            end else if (pre_pred_20 < -19'h80000) begin
                predictor_19 = -19'h80000;
            end else begin
                predictor_19 = pre_pred_20[18:0];
            end
            
            // Output generation (17-bit pre-output)
            pre_out_17 = predictor_19[16:0];
            
            // Saturate to 16 bits
            if (pre_out_17 > 17'h07FFF) begin
                compute_expected_output = 16'h7FFF;
            end else if (pre_out_17 < -17'h08000) begin
                compute_expected_output = 16'h8000;
            end else begin
                compute_expected_output = pre_out_17[15:0];
            end
        end
    endfunction
    
    // Task to check output
    task check_output(input [15:0] expected_samp, input string test_name);
        begin
            // Wait for output valid
            wait(outValid == 1);
            #1;
            if (outSamp !== expected_samp) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] %s: Expected outSamp=%0d, got %0d", 
                       test_name, expected_samp, outSamp);
            end
            // Wait for output valid to deassert
            @(posedge clock);
            #1;
        end
    endtask
    
    // Test 1: output_positive_overflow
    task test_positive_overflow;
        logic [15:0] expected;
        begin
            $display("Running test: output_positive_overflow");
            
            // Reset DUT
            reset_dut;
            
            // Load state with predictor near max positive (0x7FFF)
            load_state(16'h7FFF, 7'd0);
            
            // Send ADPCM code 0x7 (0111) - positive delta with max magnitude
            send_sample(4'h7);
            
            // Compute expected: predictor + delta, should overflow to 0x7FFF
            expected = compute_expected_output(16'h7FFF, 7'd0, 4'h7);
            check_output(expected, "output_positive_overflow");
            
            $display("PASS: output_positive_overflow test completed");
        end
    endtask
    
    // Test 2: output_normal
    task test_normal_output;
        logic [15:0] expected;
        begin
            $display("Running test: output_normal");
            
            // Reset DUT
            reset_dut;
            
            // Load state with predictor at 0x1000 and step index 0
            load_state(16'h1000, 7'd0);
            
            // Send ADPCM code 0x0 - produces small positive delta
            send_sample(4'h0);
            
            // Compute expected using IMA ADPCM algorithm
            expected = compute_expected_output(16'h1000, 7'd0, 4'h0);
            check_output(expected, "output_normal");
            
            $display("PASS: output_normal test completed");
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        // Run all tests
        test_positive_overflow;
        test_count++;
        
        test_normal_output;
        test_count++;
        
        // All tests passed
        $display("PASS: [REQ_OUTPUT_GENERATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Testbench timeout");
    end

endmodule
