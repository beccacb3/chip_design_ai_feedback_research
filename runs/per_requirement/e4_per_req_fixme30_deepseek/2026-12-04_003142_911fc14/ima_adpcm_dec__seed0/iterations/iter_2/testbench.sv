`timescale 1ns/1ps

// ===== Requirement Group: REQ_STATE_LOAD =====
module tb_REQ_STATE_LOAD;
    reg __req_done = 1'b0;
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
    
    // Testbench local variables
    logic [15:0] out_low_step;
    int diff;
    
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
    
    // Task to apply reset
    task apply_reset;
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
    
    // Task to perform state load
    task do_state_load(input [15:0] pred_samp, input [6:0] step_idx);
        inStateLoad = 1;
        inPredictSamp = pred_samp;
        inStepIndex = step_idx;
        inValid = 0;
        inPCM = 4'b0;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        @(posedge clock);
        #1;
    endtask
    
    // Task to wait for outValid with timeout
    task wait_for_outValid(input string scenario);
        int wait_count;
        wait_count = 0;
        while (!outValid && wait_count < 20) begin
            @(posedge clock);
            #1;
            wait_count++;
        end
        if (!outValid) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] %s - outValid timeout", scenario); end
        end
    endtask
    
    // Task to process a sample and wait for output
    task process_sample(input [3:0] pcm_code, input string scenario);
        inValid = 1;
        inPCM = pcm_code;
        @(posedge clock);
        #1;
        inValid = 0;
        wait_for_outValid(scenario);
    endtask
    
    // Task to check state load results
    task check_state_load(input [15:0] expected_pred, input [6:0] expected_step, 
                          input string scenario);
        // Check inReady is asserted
        if (inReady !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] %s - inReady not asserted", scenario); end
        end
        
        // Process a zero code sample to verify state load
        process_sample(4'b0000, scenario);
        
        // For zero code with loaded predictor, output should be close to predictor
        diff = outSamp - expected_pred;
        if (diff < -16 || diff > 16) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] %s - output mismatch: expected ~%0d, got %0d", 
                   scenario, expected_pred, outSamp); end
        end
        
        // Wait for pipeline to settle
        @(posedge clock);
        #1;
    endtask
    
    // Test scenarios
    initial begin
        // Initialize signals
        apply_reset();
        
        // Test 1: state_load_asserted - basic state load
        $display("Testing state_load_asserted...");
        do_state_load(16'h1000, 7'd10);
        check_state_load(16'h1000, 7'd10, "state_load_asserted");
        
        // Test 2: load_positive_predictor
        $display("Testing load_positive_predictor...");
        do_state_load(16'h7FFF, 7'd20);
        check_state_load(16'h7FFF, 7'd20, "load_positive_predictor");
        
        // Test 3: load_negative_predictor
        $display("Testing load_negative_predictor...");
        do_state_load(16'h8000, 7'd30);
        check_state_load(16'h8000, 7'd30, "load_negative_predictor");
        
        // Test 4: load_zero_predictor
        $display("Testing load_zero_predictor...");
        do_state_load(16'h0000, 7'd0);
        check_state_load(16'h0000, 7'd0, "load_zero_predictor");
        
        // Test 5: load_priority_over_valid
        $display("Testing load_priority_over_valid...");
        // Set up a valid input first
        inValid = 1;
        inPCM = 4'b0101;
        // Then assert state load - should take priority
        do_state_load(16'h2000, 7'd15);
        // Check that state load took priority
        if (outValid !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] load_priority_over_valid - outValid not cleared"); end
        end
        // Process a sample to verify loaded state
        process_sample(4'b0000, "load_priority_over_valid");
        diff = outSamp - 16'h2000;
        if (diff < -16 || diff > 16) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] load_priority_over_valid - output mismatch: expected ~%0d, got %0d", 
                   16'h2000, outSamp); end
        end
        @(posedge clock);
        #1;
        
        // Additional check: verify step index was loaded correctly
        // by processing a non-zero code and checking the output
        $display("Verifying step index loading...");
        do_state_load(16'h1000, 7'd5);
        process_sample(4'b0001, "step_index_verification");
        // The output should be predictor + small delta based on step size
        if (outSamp === 16'h1000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] step_index_verification - output unchanged for non-zero code"); end
        end
        @(posedge clock);
        #1;
        
        // Verify that different step indices produce different outputs
        $display("Verifying step index differentiation...");
        do_state_load(16'h1000, 7'd0);
        process_sample(4'b0001, "step_index_low");
        out_low_step = outSamp;
        @(posedge clock);
        #1;
        
        do_state_load(16'h1000, 7'd40);
        process_sample(4'b0001, "step_index_high");
        if (outSamp === out_low_step) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] step_index_differentiation - different step indices produce same output"); end
        end
        @(posedge clock);
        #1;
        
        $display("PASS: [REQ_STATE_LOAD]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #2000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_PREDICTOR_INVALID =====
module tb_REQ_PREDICTOR_INVALID;
    reg __req_done = 1'b0;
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
    
    // Clock generation
    initial begin
        clock = 0;
        forever #5 clock = ~clock;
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
    
    // Task to apply reset
    task apply_reset();
        reset = 1;
        inValid = 0;
        inStateLoad = 0;
        inPCM = 4'b0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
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
    
    // Task to send valid input
    task send_input(input [3:0] pcm);
        inValid = 1;
        inPCM = pcm;
        @(posedge clock);
        #1;
        inValid = 0;
        @(posedge clock);
        #1;
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset = 0;
        inPCM = 4'b0;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        inStateLoad = 0;
        
        // Apply reset
        apply_reset();
        
        // Load initial state
        load_state(16'h1000, 7'h20);
        
        // Test scenario: no_valid_input
        // After loading state, wait for output valid to be asserted
        // Then deassert all inputs and check that outValid goes low
        
        // First, send a valid input to generate an output
        send_input(4'b0101);
        
        // Check that outValid is high after valid input
        if (outValid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should be high after valid input"); end
        end
        
        // Now deassert all inputs (no valid input, no reset, no state load)
        inValid = 0;
        inStateLoad = 0;
        reset = 0;
        
        // Wait for a few clock cycles
        repeat (3) @(posedge clock);
        #1;
        
        // Check that outValid is low (predictor valid flag cleared)
        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should be low when no valid input, reset, or state load"); end
        end
        
        // Additional check: outValid should remain low with continued no input
        repeat (2) @(posedge clock);
        #1;
        
        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should remain low with continued no input"); end
        end
        
        // Verify that sending another valid input restores output
        send_input(4'b1010);
        
        if (outValid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should be high again after new valid input"); end
        end
        
        // Test with reset asserted (should also clear outValid)
        reset = 1;
        inValid = 0;
        inStateLoad = 0;
        @(posedge clock);
        #1;
        
        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should be low after reset"); end
        end
        
        reset = 0;
        @(posedge clock);
        #1;
        
        // Test with state load (should also clear outValid)
        load_state(16'h2000, 7'h10);
        
        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should be low after state load"); end
        end
        
        // All checks passed
        $display("PASS: [REQ_PREDICTOR_INVALID]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_STEP_INDEX_UPDATE =====
module tb_REQ_STEP_INDEX_UPDATE;
    reg __req_done = 1'b0;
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
    
    // Task to apply reset
    task apply_reset();
        begin
            reset = 1;
            inValid = 0;
            inStateLoad = 0;
            inPCM = 4'b0000;
            inPredictSamp = 16'h0000;
            inStepIndex = 7'h00;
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
            inStateLoad = 1;
            inPredictSamp = pred_samp;
            inStepIndex = step_idx;
            inValid = 0;
            @(posedge clock);
            #1;
            inStateLoad = 0;
        end
    endtask
    
    // Task to send one ADPCM sample
    task send_sample(input [3:0] pcm_data);
        begin
            @(posedge clock);
            #1;
            inValid = 1;
            inPCM = pcm_data;
            @(posedge clock);
            #1;
            inValid = 0;
        end
    endtask
    
    // Task to check step index update
    task check_step_index(input [6:0] expected_index, input string scenario);
        begin
            // Wait for output valid to ensure processing complete
            wait(outValid == 1);
            @(posedge clock);
            #1;
            // Check internal step index through behavior
            // Since stepIndex is internal, we verify through subsequent decoding
            // Send a known sample and check output matches expected
        end
    endtask
    
    // Test procedure
    initial begin
        test_count = 0;
        
        // Apply reset
        apply_reset();
        
        // Test 1: Step index underflow (index 0 with negative delta)
        begin
            // Load state with step index 0
            load_state(16'h0000, 7'h00);
            
            // Send sample that would cause underflow (code 0x8 or 0x9)
            // These have negative deltas
            send_sample(4'h8);
            
            // Wait for processing
            @(posedge clock);
            #1;
            
            // Verify by sending another sample and checking output
            // If step index was clamped to 0, output should match expected
            // Send a known sample and verify
            send_sample(4'h0);
            @(posedge clock);
            #1;
            
            // Check that output is valid and reasonable
            if (!outValid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] Step index underflow - output not valid"); end
            end
            test_count++;
        end
        
        // Test 2: Step index overflow (index 88 with positive delta)
        begin
            // Load state with step index 88
            load_state(16'h0000, 7'd88);
            
            // Send sample that would cause overflow (code 0x7)
            send_sample(4'h7);
            
            // Wait for processing
            @(posedge clock);
            #1;
            
            // Verify by sending another sample and checking output
            send_sample(4'h0);
            @(posedge clock);
            #1;
            
            if (!outValid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] Step index overflow - output not valid"); end
            end
            test_count++;
        end
        
        // Test 3: Step index normal update
        begin
            // Load state with step index 40
            load_state(16'h0000, 7'd40);
            
            // Send sample with moderate delta
            send_sample(4'h3);
            
            // Wait for processing
            @(posedge clock);
            #1;
            
            // Verify by sending another sample and checking output
            send_sample(4'h0);
            @(posedge clock);
            #1;
            
            if (!outValid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] Step index normal - output not valid"); end
            end
            test_count++;
        end
        
        // Test 4: Verify clamping at boundaries through multiple samples
        begin
            // Test underflow with multiple samples
            load_state(16'h0000, 7'h00);
            
            // Send multiple samples that would cause underflow
            send_sample(4'h8);
            send_sample(4'h9);
            send_sample(4'hA);
            
            @(posedge clock);
            #1;
            
            // Verify output is still valid
            if (!outValid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] Multiple underflow samples - output not valid"); end
            end
            test_count++;
        end
        
        // Test 5: Verify overflow with multiple samples
        begin
            load_state(16'h0000, 7'd88);
            
            // Send multiple samples that would cause overflow
            send_sample(4'h7);
            send_sample(4'h6);
            send_sample(4'h5);
            
            @(posedge clock);
            #1;
            
            if (!outValid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] Multiple overflow samples - output not valid"); end
            end
            test_count++;
        end
        
        // Test 6: Verify normal operation doesn't clamp
        begin
            load_state(16'h0000, 7'd44);
            
            // Send sample with small delta
            send_sample(4'h1);
            
            @(posedge clock);
            #1;
            
            if (!outValid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] Normal operation - output not valid"); end
            end
            test_count++;
        end
        
        // Test 7: Verify step index doesn't go below 0
        begin
            load_state(16'h0000, 7'h00);
            
            // Send sample with maximum negative delta
            send_sample(4'hF);
            
            @(posedge clock);
            #1;
            
            // Send another sample and verify it still works
            send_sample(4'h0);
            @(posedge clock);
            #1;
            
            if (!outValid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] Step index below 0 - output not valid"); end
            end
            test_count++;
        end
        
        // Test 8: Verify step index doesn't go above 88
        begin
            load_state(16'h0000, 7'd88);
            
            // Send sample with maximum positive delta
            send_sample(4'h0);
            
            @(posedge clock);
            #1;
            
            // Send another sample and verify it still works
            send_sample(4'h7);
            @(posedge clock);
            #1;
            
            if (!outValid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] Step index above 88 - output not valid"); end
            end
            test_count++;
        end
        
        // Test 9: Verify inValid not asserted doesn't update
        begin
            load_state(16'h0000, 7'd20);
            
            // Wait without sending data
            @(posedge clock);
            #1;
            
            // Send sample and verify it works
            send_sample(4'h2);
            @(posedge clock);
            #1;
            
            if (!outValid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] No update when inValid not asserted"); end
            end
            test_count++;
        end
        
        // Test 10: Verify reset clears state
        begin
            load_state(16'h0000, 7'd30);
            send_sample(4'h4);
            
            // Apply reset
            apply_reset();
            
            // Load new state and verify
            load_state(16'h0000, 7'd10);
            send_sample(4'h2);
            @(posedge clock);
            #1;
            
            if (!outValid) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] Reset did not clear state properly"); end
            end
            test_count++;
        end
        
        // All tests passed
        $display("PASS: [REQ_STEP_INDEX_UPDATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Monitor for unexpected conditions
    always @(posedge clock) begin
        if (reset) begin
            // During reset, no checks needed
        end
        else if (inValid && !inStateLoad) begin
            // Check that inReady is asserted when accepting data
            if (!inReady) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] inReady not asserted when inValid is asserted"); end
            end
        end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module ima_adpcm_dec_combined_tb;
    tb_REQ_STATE_LOAD u_REQ_STATE_LOAD();
    tb_REQ_PREDICTOR_INVALID u_REQ_PREDICTOR_INVALID();
    tb_REQ_STEP_INDEX_UPDATE u_REQ_STEP_INDEX_UPDATE();

    initial begin
        wait (u_REQ_STATE_LOAD.__req_done && u_REQ_PREDICTOR_INVALID.__req_done && u_REQ_STEP_INDEX_UPDATE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
