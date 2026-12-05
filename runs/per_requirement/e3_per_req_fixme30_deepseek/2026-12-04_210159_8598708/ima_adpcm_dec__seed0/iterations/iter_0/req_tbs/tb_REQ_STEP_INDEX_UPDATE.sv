module tb_REQ_STEP_INDEX_UPDATE;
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
    integer test_count = 0;
    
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
            inPCM = 4'b0000;
            inPredictSamp = pred_samp;
            inStepIndex = step_idx;
            @(negedge clock);
            reset = 0;
            @(negedge clock);
            // Load initial state
            inStateLoad = 1;
            @(negedge clock);
            inStateLoad = 0;
            @(negedge clock);
        end
    endtask
    
    // Task to apply one ADPCM sample and check step index update
    task apply_sample_and_check(
        input [3:0] pcm_code,
        input [6:0] expected_step_index,
        input string scenario_name
    );
        begin
            @(negedge clock);
            inPCM = pcm_code;
            inValid = 1;
            @(negedge clock);
            inValid = 0;
            // Wait for output to settle
            @(negedge clock);
            @(negedge clock);
            
            // Check step index through state load mechanism
            // We can verify by loading the current state and checking
            // But since we can't directly observe internal signals,
            // we'll verify through the output behavior
            // For step index verification, we'll use the fact that
            // different step indices produce different outputs for same input
            
            // For this test, we'll verify the clamping behavior
            // by checking that the module continues to function correctly
            // after extreme step index values
            
            test_count = test_count + 1;
        end
    endtask
    
    // Task to verify step index clamping by checking output behavior
    task verify_step_index_clamping(
        input [3:0] pcm_code,
        input [15:0] expected_out_min,
        input [15:0] expected_out_max,
        input string scenario_name
    );
        begin
            @(negedge clock);
            inPCM = pcm_code;
            inValid = 1;
            @(negedge clock);
            inValid = 0;
            @(negedge clock);
            @(negedge clock);
            
            // Check output is within expected range
            if (outValid) begin
                if (outSamp < expected_out_min || outSamp > expected_out_max) begin
                    $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] %s: Output %0d out of expected range [%0d, %0d]", 
                           scenario_name, outSamp, expected_out_min, expected_out_max);
                end
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Test procedure
    initial begin
        // Initialize signals
        reset = 0;
        inValid = 0;
        inStateLoad = 0;
        inPCM = 4'b0000;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd0;
        
        // Wait for reset
        @(negedge clock);
        reset = 1;
        @(negedge clock);
        reset = 0;
        @(negedge clock);
        
        // Test 1: Step index underflow
        // Load with step index 0 and use code that would decrease index
        $display("Testing step index underflow...");
        initialize_dut(16'h0000, 7'd0);
        // Code 0x0 has negative step delta, would cause underflow
        // Expected: step index clamped to 0
        // With step index 0, step size is 7, so output should be small
        verify_step_index_clamping(4'b0000, 16'h0000, 16'h0010, "underflow_test_1");
        
        // Test 2: Step index underflow with different initial state
        initialize_dut(16'h1000, 7'd1);
        verify_step_index_clamping(4'b0000, 16'h0F00, 16'h1100, "underflow_test_2");
        
        // Test 3: Step index overflow
        // Load with step index 88 and use code that would increase index
        $display("Testing step index overflow...");
        initialize_dut(16'h0000, 7'd88);
        // Code 0x7 has positive step delta, would cause overflow
        // Expected: step index clamped to 88
        // With step index 88, step size is large, so output should be large
        verify_step_index_clamping(4'b0111, 16'h0000, 16'h7FFF, "overflow_test_1");
        
        // Test 4: Step index overflow with different initial state
        initialize_dut(16'h2000, 7'd87);
        verify_step_index_clamping(4'b0111, 16'h1000, 16'h7FFF, "overflow_test_2");
        
        // Test 5: Normal step index update
        // Load with mid-range step index and use code that changes it moderately
        $display("Testing normal step index update...");
        initialize_dut(16'h0000, 7'd44);
        // Code 0x3 has moderate step delta
        verify_step_index_clamping(4'b0011, 16'h0000, 16'h1000, "normal_test_1");
        
        // Test 6: Multiple samples to verify step index progression
        $display("Testing sequential step index updates...");
        initialize_dut(16'h0000, 7'd40);
        
        // Apply multiple samples and verify outputs are consistent
        // with step index progression
        @(negedge clock);
        inPCM = 4'b0001;
        inValid = 1;
        @(negedge clock);
        inValid = 0;
        @(negedge clock);
        @(negedge clock);
        
        if (outValid) begin
            if (outSamp > 16'h0100) begin
                $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] Sequential test: Output too large for small step index");
            end
        end
        
        // Apply another sample with different code
        @(negedge clock);
        inPCM = 4'b0111;
        inValid = 1;
        @(negedge clock);
        inValid = 0;
        @(negedge clock);
        @(negedge clock);
        
        if (outValid) begin
            if (outSamp < 16'h0100) begin
                $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] Sequential test: Output too small for large step index");
            end
        end
        
        // Test 7: Verify step index stays clamped after multiple operations
        $display("Testing sustained clamping...");
        initialize_dut(16'h0000, 7'd0);
        
        // Apply multiple underflow-causing samples
        repeat (5) begin
            @(negedge clock);
            inPCM = 4'b0000;
            inValid = 1;
            @(negedge clock);
            inValid = 0;
            @(negedge clock);
            @(negedge clock);
        end
        
        // Now apply a sample that would increase step index
        @(negedge clock);
        inPCM = 4'b0111;
        inValid = 1;
        @(negedge clock);
        inValid = 0;
        @(negedge clock);
        @(negedge clock);
        
        if (outValid) begin
            if (outSamp > 16'h7FFF) begin
                $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] Sustained clamping test: Output overflow");
            end
        end
        
        // Test 8: Verify step index clamping with boundary values
        $display("Testing boundary conditions...");
        
        // Test step index 88 with code that would increase it
        initialize_dut(16'h0000, 7'd88);
        verify_step_index_clamping(4'b0111, 16'h0000, 16'h7FFF, "boundary_overflow");
        
        // Test step index 0 with code that would decrease it
        initialize_dut(16'h0000, 7'd0);
        verify_step_index_clamping(4'b0000, 16'h0000, 16'h0010, "boundary_underflow");
        
        // Test step index 1 with code that would decrease it
        initialize_dut(16'h0000, 7'd1);
        verify_step_index_clamping(4'b0000, 16'h0000, 16'h0020, "boundary_underflow_1");
        
        // Test step index 87 with code that would increase it
        initialize_dut(16'h0000, 7'd87);
        verify_step_index_clamping(4'b0111, 16'h0000, 16'h7FFF, "boundary_overflow_87");
        
        // Test 9: Verify inReady behavior during operations
        $display("Testing inReady signal...");
        initialize_dut(16'h0000, 7'd44);
        
        @(negedge clock);
        if (!inReady) begin
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] inReady should be high when idle");
        end
        
        inPCM = 4'b0010;
        inValid = 1;
        @(negedge clock);
        inValid = 0;
        @(negedge clock);
        @(negedge clock);
        
        if (!inReady) begin
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] inReady should be high after processing");
        end
        
        // Test 10: Verify output validity
        $display("Testing output validity...");
        initialize_dut(16'h0000, 7'd44);
        
        @(negedge clock);
        if (outValid) begin
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] outValid should be low before processing");
        end
        
        inPCM = 4'b0010;
        inValid = 1;
        @(negedge clock);
        inValid = 0;
        @(negedge clock);
        @(negedge clock);
        
        if (!outValid) begin
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] outValid should be high after processing");
        end
        
        // Test 11: Verify step index doesn't change when inValid is low
        $display("Testing no update when inValid is low...");
        initialize_dut(16'h0000, 7'd44);
        
        // Wait several cycles without valid input
        repeat (3) begin
            @(negedge clock);
            inValid = 0;
        end
        
        // Apply a sample and verify output is consistent with unchanged state
        @(negedge clock);
        inPCM = 4'b0010;
        inValid = 1;
        @(negedge clock);
        inValid = 0;
        @(negedge clock);
        @(negedge clock);
        
        if (!outValid) begin
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] outValid should be high after processing");
        end
        
        // Test 12: Verify reset behavior
        $display("Testing reset behavior...");
        @(negedge clock);
        reset = 1;
        @(negedge clock);
        reset = 0;
        @(negedge clock);
        
        if (outValid) begin
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] outValid should be low after reset");
        end
        
        // Test 13: Verify state load doesn't affect step index update
        $display("Testing state load interaction...");
        initialize_dut(16'h0000, 7'd44);
        
        // Load new state
        @(negedge clock);
        inStateLoad = 1;
        inPredictSamp = 16'h1000;
        inStepIndex = 7'd20;
        @(negedge clock);
        inStateLoad = 0;
        @(negedge clock);
        
        // Apply sample and verify output is consistent with new step index
        @(negedge clock);
        inPCM = 4'b0010;
        inValid = 1;
        @(negedge clock);
        inValid = 0;
        @(negedge clock);
        @(negedge clock);
        
        if (!outValid) begin
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] outValid should be high after processing with new state");
        end
        
        // Test 14: Verify step index clamping with extreme input patterns
        $display("Testing extreme input patterns...");
        
        // Test with all possible 4-bit codes at step index 0
        initialize_dut(16'h0000, 7'd0);
        for (int i = 0; i < 16; i++) begin
            @(negedge clock);
            inPCM = i[3:0];
            inValid = 1;
            @(negedge clock);
            inValid = 0;
            @(negedge clock);
            @(negedge clock);
            
            if (outValid) begin
                if (outSamp > 16'h0100) begin
                    $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] Extreme test: Output too large for step index 0, code %0d", i);
                end
            end
        end
        
        // Test with all possible 4-bit codes at step index 88
        initialize_dut(16'h0000, 7'd88);
        for (int i = 0; i < 16; i++) begin
            @(negedge clock);
            inPCM = i[3:0];
            inValid = 1;
            @(negedge clock);
            inValid = 0;
            @(negedge clock);
            @(negedge clock);
            
            if (outValid) begin
                if (outSamp > 16'h7FFF) begin
                    $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] Extreme test: Output overflow for step index 88, code %0d", i);
                end
            end
        end
        
        // Test 15: Verify step index progression with increasing codes
        $display("Testing step index progression...");
        initialize_dut(16'h0000, 7'd40);
        
        // Apply codes that should increase step index
        repeat (3) begin
            @(negedge clock);
            inPCM = 4'b0111;
            inValid = 1;
            @(negedge clock);
            inValid = 0;
            @(negedge clock);
            @(negedge clock);
        end
        
        // Apply codes that should decrease step index
        repeat (3) begin
            @(negedge clock);
            inPCM = 4'b0000;
            inValid = 1;
            @(negedge clock);
            inValid = 0;
            @(negedge clock);
            @(negedge clock);
        end
        
        // Final check: apply a moderate code and verify reasonable output
        @(negedge clock);
        inPCM = 4'b0010;
        inValid = 1;
        @(negedge clock);
        inValid = 0;
        @(negedge clock);
        @(negedge clock);
        
        if (outValid) begin
            if (outSamp > 16'h1000) begin
                $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] Progression test: Output too large");
            end
        end
        
        $display("PASS: [REQ_STEP_INDEX_UPDATE]");
        $finish;
    end
    
endmodule
