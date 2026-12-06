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
    
    // IMA ADPCM step size table (standard values)
    localparam int STEP_TABLE[0:88] = '{
        7, 8, 9, 10, 11, 12, 13, 14, 16, 17,
        19, 21, 23, 25, 28, 31, 34, 37, 41, 45,
        50, 55, 60, 66, 73, 80, 88, 97, 107, 118,
        130, 143, 157, 173, 190, 209, 230, 253, 279, 307,
        337, 371, 408, 449, 494, 544, 598, 658, 724, 796,
        876, 963, 1060, 1166, 1282, 1411, 1552, 1707, 1878, 2066,
        2272, 2499, 2749, 3024, 3327, 3660, 4026, 4428, 4871, 5358,
        5894, 6484, 7132, 7845, 8630, 9493, 10442, 11487, 12635, 13899,
        15289, 16818, 18500, 20350, 22385, 24623, 27086, 29794, 32767
    };
    
    // IMA ADPCM index adjustment table
    localparam int INDEX_TABLE[0:15] = '{
        -1, -1, -1, -1, 2, 4, 6, 8,
        -1, -1, -1, -1, 2, 4, 6, 8
    };
    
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
    task reset_dut();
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
        int new_index;
        int temp;
        
        // Get step size
        step_size = STEP_TABLE[step_index];
        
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
        
        return new_pred[15:0];
    endfunction
    
    // Task to check output
    task check_output(input [15:0] expected_samp, input string test_name);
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
