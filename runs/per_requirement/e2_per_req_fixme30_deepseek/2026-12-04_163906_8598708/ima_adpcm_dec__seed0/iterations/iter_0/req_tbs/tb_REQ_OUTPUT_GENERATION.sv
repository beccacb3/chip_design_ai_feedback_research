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
        test_count = 0;
        
        // Test 1: output_positive_overflow
        // Load state with predictor near max positive value
        reset_dut();
        load_state(16'h7FFF, 7'd0);
        
        // Send a code that will cause positive overflow
        // Using code 4'b0111 (positive, max delta) with step size 16
        // This should cause preOutSamp to exceed 16-bit range
        send_sample(4'b0111);
        
        // Expected: saturated to max positive 16-bit value
        check_output(16'h7FFF, "output_positive_overflow");
        
        // Test 2: output_normal
        // Load state with predictor at zero
        reset_dut();
        load_state(16'h0000, 7'd0);
        
        // Send a code that produces a normal output
        // Using code 4'b0000 (zero delta)
        send_sample(4'b0000);
        
        // Expected: output equals predictor (0)
        check_output(16'h0000, "output_normal");
        
        // Test 3: output_normal with non-zero value
        reset_dut();
        load_state(16'h1000, 7'd0);
        
        // Send code 4'b0001 (small positive delta)
        send_sample(4'b0001);
        
        // Expected: output = predictor + small delta (within range)
        // Step size for index 0 is 16, delta for code 1 is 8
        // Expected: 0x1000 + 8 = 0x1008
        check_output(16'h1008, "output_normal_nonzero");
        
        // Test 4: output_negative_overflow
        reset_dut();
        load_state(16'h8000, 7'd0);
        
        // Send code 4'b1000 (negative, max delta)
        send_sample(4'b1000);
        
        // Expected: saturated to min negative 16-bit value
        check_output(16'h8000, "output_negative_overflow");
        
        // Test 5: output_normal with negative delta
        reset_dut();
        load_state(16'h0000, 7'd0);
        
        // Send code 4'b1001 (negative small delta)
        send_sample(4'b1001);
        
        // Expected: output = predictor - small delta
        // Step size for index 0 is 16, delta for code 9 is -8
        // Expected: 0 - 8 = -8 = 0xFFF8
        check_output(16'hFFF8, "output_normal_negative");
        
        // Test 6: output_normal with larger step index
        reset_dut();
        load_state(16'h2000, 7'd10);
        
        // Send code 4'b0010 (positive delta)
        send_sample(4'b0010);
        
        // Step size for index 10 is 40, delta for code 2 is 20
        // Expected: 0x2000 + 20 = 0x2014
        check_output(16'h2014, "output_normal_large_step");
        
        // Test 7: output_positive_overflow with large step
        reset_dut();
        load_state(16'h7FF0, 7'd20);
        
        // Send code 4'b0111 (max positive delta)
        send_sample(4'b0111);
        
        // Step size for index 20 is 128, delta for code 7 is 448
        // Expected: 0x7FF0 + 448 = 0x81C0 which overflows
        // Should saturate to 0x7FFF
        check_output(16'h7FFF, "output_positive_overflow_large_step");
        
        // Test 8: output_normal with exact boundary
        reset_dut();
        load_state(16'h7FF0, 7'd0);
        
        // Send code 4'b0001 (small positive delta)
        send_sample(4'b0001);
        
        // Step size for index 0 is 16, delta for code 1 is 8
        // Expected: 0x7FF0 + 8 = 0x7FF8 (no overflow)
        check_output(16'h7FF8, "output_normal_boundary");
        
        // Test 9: output_negative_overflow with large step
        reset_dut();
        load_state(16'h8010, 7'd20);
        
        // Send code 4'b1000 (max negative delta)
        send_sample(4'b1000);
        
        // Step size for index 20 is 128, delta for code 8 is -448
        // Expected: 0x8010 - 448 = 0x7E40 which overflows negative
        // Should saturate to 0x8000
        check_output(16'h8000, "output_negative_overflow_large_step");
        
        // Test 10: output_normal with negative boundary
        reset_dut();
        load_state(16'h8008, 7'd0);
        
        // Send code 4'b1001 (small negative delta)
        send_sample(4'b1001);
        
        // Step size for index 0 is 16, delta for code 9 is -8
        // Expected: 0x8008 - 8 = 0x8000 (no overflow)
        check_output(16'h8000, "output_normal_negative_boundary");
        
        // Test 11: output_normal with zero predictor
        reset_dut();
        load_state(16'h0000, 7'd5);
        
        // Send code 4'b0100 (positive delta)
        send_sample(4'b0100);
        
        // Step size for index 5 is 24, delta for code 4 is 60
        // Expected: 0 + 60 = 60 = 0x003C
        check_output(16'h003C, "output_normal_zero_predictor");
        
        // Test 12: output_positive_overflow with max predictor
        reset_dut();
        load_state(16'h7FFF, 7'd30);
        
        // Send code 4'b0111 (max positive delta)
        send_sample(4'b0111);
        
        // Step size for index 30 is 256, delta for code 7 is 896
        // Expected: 0x7FFF + 896 = 0x837F which overflows
        // Should saturate to 0x7FFF
        check_output(16'h7FFF, "output_positive_overflow_max_predictor");
        
        // Test 13: output_negative_overflow with min predictor
        reset_dut();
        load_state(16'h8000, 7'd30);
        
        // Send code 4'b1000 (max negative delta)
        send_sample(4'b1000);
        
        // Step size for index 30 is 256, delta for code 8 is -896
        // Expected: 0x8000 - 896 = 0x7C80 which overflows negative
        // Should saturate to 0x8000
        check_output(16'h8000, "output_negative_overflow_min_predictor");
        
        // Test 14: output_normal with small step index
        reset_dut();
        load_state(16'h0100, 7'd1);
        
        // Send code 4'b0011 (positive delta)
        send_sample(4'b0011);
        
        // Step size for index 1 is 17, delta for code 3 is 34
        // Expected: 0x0100 + 34 = 0x0122
        check_output(16'h0122, "output_normal_small_step");
        
        // Test 15: output_normal with max step index
        reset_dut();
        load_state(16'h1000, 7'd88);
        
        // Send code 4'b0001 (small positive delta)
        send_sample(4'b0001);
        
        // Step size for index 88 is 32767, delta for code 1 is 16384
        // Expected: 0x1000 + 16384 = 0x5000 (no overflow)
        check_output(16'h5000, "output_normal_max_step");
        
        $display("PASS: [REQ_OUTPUT_GENERATION]");
        $finish;
    end
    
endmodule
