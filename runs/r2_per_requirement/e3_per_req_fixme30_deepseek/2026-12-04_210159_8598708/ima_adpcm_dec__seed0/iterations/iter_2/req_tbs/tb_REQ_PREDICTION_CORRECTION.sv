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
    
    // Testbench control
    int test_count = 0;
    
    // Step table constant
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
    
    // Task to apply reset
    task apply_reset();
        reset = 1;
        inValid = 0;
        inStateLoad = 0;
        inPCM = 4'b0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;
        @(posedge clock);
        #1;
        reset = 0;
        @(posedge clock);
        #1;
    endtask
    
    // Task to load initial state
    task load_state(input [15:0] pred, input [6:0] step_idx);
        inStateLoad = 1;
        inPredictSamp = pred;
        inStepIndex = step_idx;
        inValid = 0;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        @(posedge clock);
        #1;
    endtask
    
    // Task to send one ADPCM sample and check output
    task send_sample(input [3:0] code, input [15:0] expected_out);
        inValid = 1;
        inPCM = code;
        @(posedge clock);
        #1;
        inValid = 0;
        // Wait for output valid
        wait(outValid);
        #1;
        if (outSamp !== expected_out) begin
            $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] Output mismatch: expected %0d, got %0d (code=%0d)", 
                   expected_out, outSamp, code);
        end
        test_count++;
        @(posedge clock);
        #1;
    endtask
    
    // Helper function to compute expected output
    function automatic [15:0] compute_expected(
        input [15:0] predictor,
        input [6:0] step_index,
        input [3:0] code
    );
        int step_size;
        int diff;
        int pred;
        int expected;
        
        step_size = step_table[step_index];
        
        // Compute diff based on code
        diff = 0;
        if (code[2]) diff += step_size;
        if (code[1]) diff += step_size >> 1;
        if (code[0]) diff += step_size >> 2;
        diff += step_size >> 3;
        
        // Apply sign based on bit 3
        pred = predictor;
        if (code[3]) begin
            expected = pred - diff;
        end else begin
            expected = pred + diff;
        end
        
        // Clamp to 16-bit range
        if (expected > 32767) expected = 32767;
        if (expected < -32768) expected = -32768;
        
        return expected[15:0];
    endfunction
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset = 0;
        inValid = 0;
        inStateLoad = 0;
        inPCM = 4'b0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;
        
        // Apply reset
        apply_reset();
        
        // Test 1: Subtract difference (sign bit = 1)
        load_state(16'd1000, 7'd10);
        send_sample(4'b1000, compute_expected(16'd1000, 7'd10, 4'b1000));
        send_sample(4'b1001, compute_expected(16'd1000, 7'd10, 4'b1001));
        send_sample(4'b1010, compute_expected(16'd1000, 7'd10, 4'b1010));
        send_sample(4'b1011, compute_expected(16'd1000, 7'd10, 4'b1011));
        send_sample(4'b1100, compute_expected(16'd1000, 7'd10, 4'b1100));
        send_sample(4'b1101, compute_expected(16'd1000, 7'd10, 4'b1101));
        send_sample(4'b1110, compute_expected(16'd1000, 7'd10, 4'b1110));
        send_sample(4'b1111, compute_expected(16'd1000, 7'd10, 4'b1111));
        
        // Test 2: Add difference (sign bit = 0)
        load_state(16'd2000, 7'd20);
        send_sample(4'b0000, compute_expected(16'd2000, 7'd20, 4'b0000));
        send_sample(4'b0001, compute_expected(16'd2000, 7'd20, 4'b0001));
        send_sample(4'b0010, compute_expected(16'd2000, 7'd20, 4'b0010));
        send_sample(4'b0011, compute_expected(16'd2000, 7'd20, 4'b0011));
        send_sample(4'b0100, compute_expected(16'd2000, 7'd20, 4'b0100));
        send_sample(4'b0101, compute_expected(16'd2000, 7'd20, 4'b0101));
        send_sample(4'b0110, compute_expected(16'd2000, 7'd20, 4'b0110));
        send_sample(4'b0111, compute_expected(16'd2000, 7'd20, 4'b0111));
        
        // Test 3: Edge cases - negative predictor with subtract
        load_state(16'h8000, 7'd0);
        send_sample(4'b1111, compute_expected(16'h8000, 7'd0, 4'b1111));
        
        // Test 4: Edge cases - positive predictor with add (overflow)
        load_state(16'h7FFF, 7'd88);
        send_sample(4'b0111, compute_expected(16'h7FFF, 7'd88, 4'b0111));
        
        // Test 5: Zero predictor
        load_state(16'd0, 7'd50);
        send_sample(4'b1000, compute_expected(16'd0, 7'd50, 4'b1000));
        send_sample(4'b0111, compute_expected(16'd0, 7'd50, 4'b0111));
        
        // Test 6: Small step index
        load_state(16'd500, 7'd1);
        send_sample(4'b1111, compute_expected(16'd500, 7'd1, 4'b1111));
        send_sample(4'b0111, compute_expected(16'd500, 7'd1, 4'b0111));
        
        // Test 7: Large step index
        load_state(16'd500, 7'd88);
        send_sample(4'b1111, compute_expected(16'd500, 7'd88, 4'b1111));
        send_sample(4'b0111, compute_expected(16'd500, 7'd88, 4'b0111));
        
        // Test 8: Negative predictor with add
        load_state(16'h8000, 7'd30);
        send_sample(4'b0111, compute_expected(16'h8000, 7'd30, 4'b0111));
        
        // Test 9: Positive predictor with subtract (underflow)
        load_state(16'h7FFF, 7'd30);
        send_sample(4'b1111, compute_expected(16'h7FFF, 7'd30, 4'b1111));
        
        // Test 10: Random values
        load_state(16'd12345, 7'd45);
        send_sample(4'b1010, compute_expected(16'd12345, 7'd45, 4'b1010));
        send_sample(4'b0101, compute_expected(16'd12345, 7'd45, 4'b0101));
        
        load_state(16'hA5A5, 7'd60);
        send_sample(4'b1100, compute_expected(16'hA5A5, 7'd60, 4'b1100));
        send_sample(4'b0011, compute_expected(16'hA5A5, 7'd60, 4'b0011));
        
        $display("PASS: [REQ_PREDICTION_CORRECTION]");
        $finish;
    end
    
endmodule
