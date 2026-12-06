module tb_REQ_OUTPUT_GENERATION;
    // DUT signals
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
    integer test_count;
    
    // Function to get step size from table
    function automatic [14:0] get_step_size(input [6:0] index);
        case (index)
            0: get_step_size = 7;
            1: get_step_size = 8;
            2: get_step_size = 9;
            3: get_step_size = 10;
            4: get_step_size = 11;
            5: get_step_size = 12;
            6: get_step_size = 13;
            7: get_step_size = 14;
            8: get_step_size = 16;
            9: get_step_size = 17;
            10: get_step_size = 19;
            11: get_step_size = 21;
            12: get_step_size = 23;
            13: get_step_size = 25;
            14: get_step_size = 28;
            15: get_step_size = 31;
            16: get_step_size = 34;
            17: get_step_size = 37;
            18: get_step_size = 41;
            19: get_step_size = 45;
            20: get_step_size = 50;
            21: get_step_size = 55;
            22: get_step_size = 60;
            23: get_step_size = 66;
            24: get_step_size = 73;
            25: get_step_size = 80;
            26: get_step_size = 88;
            27: get_step_size = 97;
            28: get_step_size = 107;
            29: get_step_size = 118;
            30: get_step_size = 130;
            31: get_step_size = 143;
            32: get_step_size = 157;
            33: get_step_size = 173;
            34: get_step_size = 190;
            35: get_step_size = 209;
            36: get_step_size = 230;
            37: get_step_size = 253;
            38: get_step_size = 279;
            39: get_step_size = 307;
            40: get_step_size = 337;
            41: get_step_size = 371;
            42: get_step_size = 408;
            43: get_step_size = 449;
            44: get_step_size = 494;
            45: get_step_size = 544;
            46: get_step_size = 598;
            47: get_step_size = 658;
            48: get_step_size = 724;
            49: get_step_size = 796;
            50: get_step_size = 876;
            51: get_step_size = 963;
            52: get_step_size = 1060;
            53: get_step_size = 1166;
            54: get_step_size = 1282;
            55: get_step_size = 1411;
            56: get_step_size = 1552;
            57: get_step_size = 1707;
            58: get_step_size = 1878;
            59: get_step_size = 2066;
            60: get_step_size = 2272;
            61: get_step_size = 2499;
            62: get_step_size = 2749;
            63: get_step_size = 3024;
            64: get_step_size = 3327;
            65: get_step_size = 3660;
            66: get_step_size = 4026;
            67: get_step_size = 4428;
            68: get_step_size = 4871;
            69: get_step_size = 5358;
            70: get_step_size = 5894;
            71: get_step_size = 6484;
            72: get_step_size = 7132;
            73: get_step_size = 7845;
            74: get_step_size = 8630;
            75: get_step_size = 9493;
            76: get_step_size = 10442;
            77: get_step_size = 11487;
            78: get_step_size = 12635;
            79: get_step_size = 13899;
            80: get_step_size = 15289;
            81: get_step_size = 16818;
            82: get_step_size = 18500;
            83: get_step_size = 20350;
            84: get_step_size = 22385;
            85: get_step_size = 24623;
            86: get_step_size = 27086;
            87: get_step_size = 29794;
            88: get_step_size = 32767;
            default: get_step_size = 32767;
        endcase
    endfunction
    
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
    
    // Task to reset DUT
    task reset_dut;
        reset = 1;
        inPCM = 4'b0;
        inValid = 0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;
        inStateLoad = 0;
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
        @(posedge clock);
        #1;
        inStateLoad = 0;
        @(posedge clock);
        #1;
    endtask
    
    // Task to send one ADPCM sample
    task send_sample(input [3:0] pcm_code);
        inPCM = pcm_code;
        inValid = 1;
        @(posedge clock);
        #1;
        inValid = 0;
        @(posedge clock);
        #1;
    endtask
    
    // Function to compute expected output using IMA ADPCM algorithm
    function automatic [15:0] compute_expected(
        input [15:0] predictor,
        input [6:0] step_index,
        input [3:0] code
    );
        int step_size;
        int diff;
        int pred;
        int new_pred;
        int temp;
        
        // Get step size
        step_size = get_step_size(step_index);
        
        // Compute dequantized difference
        diff = 0;
        temp = step_size;
        if (code[2]) diff = diff + temp;
        temp = temp >> 1;
        if (code[1]) diff = diff + temp;
        temp = temp >> 1;
        if (code[0]) diff = diff + temp;
        temp = temp >> 1;
        diff = diff + temp;
        
        // Apply sign
        if (code[3]) diff = -diff;
        
        // Compute new predictor
        pred = predictor;
        new_pred = pred + diff;
        
        // Saturate to 16-bit range
        if (new_pred > 32767) new_pred = 32767;
        else if (new_pred < -32768) new_pred = -32768;
        
        compute_expected = new_pred[15:0];
    endfunction
    
    // Task to check output
    task check_output(input [15:0] expected_samp, input string test_name);
        // Wait for output valid
        @(posedge clock);
        #1;
        
        if (outValid !== 1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] %s: outValid not asserted", test_name);
        end
        if (outSamp !== expected_samp) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] %s: outSamp = %0d, expected %0d", 
                   test_name, outSamp, expected_samp);
        end
        test_count = test_count + 1;
    endtask
    
    // Main test sequence
    initial begin
        logic [15:0] expected;
        
        test_count = 0;
        
        // Test 1: output_positive_overflow
        reset_dut();
        load_state(16'h7FFF, 7'd0);
        send_sample(4'b0111);
        expected = compute_expected(16'h7FFF, 7'd0, 4'b0111);
        check_output(expected, "output_positive_overflow");
        
        // Test 2: output_normal (code 0 with zero predictor)
        reset_dut();
        load_state(16'h0000, 7'd0);
        send_sample(4'b0000);
        expected = compute_expected(16'h0000, 7'd0, 4'b0000);
        check_output(expected, "output_normal");
        
        // Test 3: output_normal with non-zero value
        reset_dut();
        load_state(16'h1000, 7'd0);
        send_sample(4'b0001);
        expected = compute_expected(16'h1000, 7'd0, 4'b0001);
        check_output(expected, "output_normal_nonzero");
        
        // Test 4: output_negative_overflow
        reset_dut();
        load_state(16'h8000, 7'd0);
        send_sample(4'b1000);
        expected = compute_expected(16'h8000, 7'd0, 4'b1000);
        check_output(expected, "output_negative_overflow");
        
        // Test 5: output_normal with negative delta
        reset_dut();
        load_state(16'h0000, 7'd0);
        send_sample(4'b1001);
        expected = compute_expected(16'h0000, 7'd0, 4'b1001);
        check_output(expected, "output_normal_negative");
        
        // Test 6: output_normal with larger step index
        reset_dut();
        load_state(16'h2000, 7'd10);
        send_sample(4'b0010);
        expected = compute_expected(16'h2000, 7'd10, 4'b0010);
        check_output(expected, "output_normal_large_step");
        
        // Test 7: output_positive_overflow with large step
        reset_dut();
        load_state(16'h7FF0, 7'd20);
        send_sample(4'b0111);
        expected = compute_expected(16'h7FF0, 7'd20, 4'b0111);
        check_output(expected, "output_positive_overflow_large_step");
        
        // Test 8: output_normal with exact boundary
        reset_dut();
        load_state(16'h7FF0, 7'd0);
        send_sample(4'b0001);
        expected = compute_expected(16'h7FF0, 7'd0, 4'b0001);
        check_output(expected, "output_normal_boundary");
        
        // Test 9: output_negative_overflow with large step
        reset_dut();
        load_state(16'h8010, 7'd20);
        send_sample(4'b1000);
        expected = compute_expected(16'h8010, 7'd20, 4'b1000);
        check_output(expected, "output_negative_overflow_large_step");
        
        // Test 10: output_normal with negative boundary
        reset_dut();
        load_state(16'h8008, 7'd0);
        send_sample(4'b1001);
        expected = compute_expected(16'h8008, 7'd0, 4'b1001);
        check_output(expected, "output_normal_negative_boundary");
        
        // Test 11: output_normal with zero predictor
        reset_dut();
        load_state(16'h0000, 7'd5);
        send_sample(4'b0100);
        expected = compute_expected(16'h0000, 7'd5, 4'b0100);
        check_output(expected, "output_normal_zero_predictor");
        
        // Test 12: output_positive_overflow with max predictor
        reset_dut();
        load_state(16'h7FFF, 7'd30);
        send_sample(4'b0111);
        expected = compute_expected(16'h7FFF, 7'd30, 4'b0111);
        check_output(expected, "output_positive_overflow_max_predictor");
        
        // Test 13: output_negative_overflow with min predictor
        reset_dut();
        load_state(16'h8000, 7'd30);
        send_sample(4'b1000);
        expected = compute_expected(16'h8000, 7'd30, 4'b1000);
        check_output(expected, "output_negative_overflow_min_predictor");
        
        // Test 14: output_normal with small step index
        reset_dut();
        load_state(16'h0100, 7'd1);
        send_sample(4'b0011);
        expected = compute_expected(16'h0100, 7'd1, 4'b0011);
        check_output(expected, "output_normal_small_step");
        
        // Test 15: output_normal with max step index
        reset_dut();
        load_state(16'h1000, 7'd88);
        send_sample(4'b0001);
        expected = compute_expected(16'h1000, 7'd88, 4'b0001);
        check_output(expected, "output_normal_max_step");
        
        $display("PASS: [REQ_OUTPUT_GENERATION]");
        $finish;
    end
    
endmodule
