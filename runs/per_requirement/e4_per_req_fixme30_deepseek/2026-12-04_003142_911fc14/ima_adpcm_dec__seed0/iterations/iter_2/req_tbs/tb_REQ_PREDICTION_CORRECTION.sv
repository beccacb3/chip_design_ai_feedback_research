module tb_REQ_PREDICTION_CORRECTION;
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
    
    // IMA ADPCM step size table (standard 89-entry table)
    logic [14:0] STEP_TABLE [0:88];
    logic [3:0] INDEX_TABLE [0:7];
    
    // Testbench control
    integer test_count;
    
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
        
        INDEX_TABLE[0] = -1; INDEX_TABLE[1] = -1; INDEX_TABLE[2] = -1; INDEX_TABLE[3] = -1;
        INDEX_TABLE[4] = 2;  INDEX_TABLE[5] = 4;  INDEX_TABLE[6] = 6;  INDEX_TABLE[7] = 8;
    end
    
    // Clock generation
    initial begin
        clock = 0;
        forever #5 clock = ~clock;
    end
    
    // Task to apply reset
    task apply_reset();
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
    
    // Function to compute expected dequantized sample
    function automatic [18:0] compute_dequant(input [3:0] code, input [14:0] step_size);
        logic [3:0] code_mag;
        logic [18:0] diff;
        begin
            code_mag = code & 4'h7;
            // IMA ADPCM dequantization: diff = ((2*code_mag + 1) * step_size) / 8
            diff = ((2 * code_mag + 1) * step_size) / 8;
            compute_dequant = diff;
        end
    endfunction
    
    // Function to compute expected output sample
    function automatic [15:0] compute_expected(input [3:0] code, input [15:0] predictor, input [6:0] step_idx);
        logic [14:0] step_size;
        logic [18:0] dequant;
        logic [19:0] pre_pred;
        logic [15:0] result;
        begin
            step_size = STEP_TABLE[step_idx];
            dequant = compute_dequant(code, step_size);
            
            if (code[3]) begin
                // Subtract difference
                pre_pred = predictor - dequant;
            end else begin
                // Add difference
                pre_pred = predictor + dequant;
            end
            
            // Clamp to 16-bit signed range
            if (pre_pred > 32767)
                result = 16'h7FFF;
            else if (pre_pred < -32768)
                result = 16'h8000;
            else
                result = pre_pred[15:0];
            
            compute_expected = result;
        end
    endfunction
    
    // Task to send one ADPCM sample and check output
    task send_sample(input [3:0] adpcm_code, input [15:0] expected_out);
        begin
            @(posedge clock);
            #1;
            inPCM = adpcm_code;
            inValid = 1;
            @(posedge clock);
            #1;
            inValid = 0;
            
            // Wait for output valid
            wait(outValid);
            #1;
            
            // Check output
            if (outSamp !== expected_out) begin
                $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] Output mismatch: expected %04h, got %04h", expected_out, outSamp);
            end
        end
    endtask
    
    // Test 1: Subtract difference (sign bit = 1)
    task test_subtract_difference();
        logic [15:0] expected;
        begin
            $display("Testing subtract difference scenario...");
            
            // Reset and load initial state
            apply_reset();
            load_state(16'h1000, 7'h10);
            
            // Send ADPCM code with sign bit set (e.g., 4'b1000)
            expected = compute_expected(4'b1000, 16'h1000, 7'h10);
            send_sample(4'b1000, expected);
            
            // Test another value with sign bit set
            expected = compute_expected(4'b1111, 16'h1000, 7'h10);
            send_sample(4'b1111, expected);
            
            // Test with different step index
            apply_reset();
            load_state(16'h2000, 7'h20);
            expected = compute_expected(4'b1010, 16'h2000, 7'h20);
            send_sample(4'b1010, expected);
        end
    endtask
    
    // Test 2: Add difference (sign bit = 0)
    task test_add_difference();
        logic [15:0] expected;
        begin
            $display("Testing add difference scenario...");
            
            // Reset and load initial state
            apply_reset();
            load_state(16'h0800, 7'h20);
            
            // Send ADPCM code with sign bit clear (e.g., 4'b0000)
            expected = compute_expected(4'b0000, 16'h0800, 7'h20);
            send_sample(4'b0000, expected);
            
            // Test another value with sign bit clear
            expected = compute_expected(4'b0111, 16'h0800, 7'h20);
            send_sample(4'b0111, expected);
            
            // Test with different step index
            apply_reset();
            load_state(16'h1000, 7'h10);
            expected = compute_expected(4'b0101, 16'h1000, 7'h10);
            send_sample(4'b0101, expected);
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        // Run tests
        test_subtract_difference();
        test_add_difference();
        
        // All tests passed
        $display("PASS: [REQ_PREDICTION_CORRECTION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] Test timeout");
    end

endmodule
