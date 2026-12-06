`timescale 1ns/1ps

module tb_REQ_INPUT_READY;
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
        begin
            reset = 1;
            inPCM = 4'b0;
            inValid = 0;
            inPredictSamp = 16'h0000;
            inStepIndex = 7'h00;
            inStateLoad = 0;
            @(posedge clock);
            #1;
            reset = 0;
            @(posedge clock);
            #1;
            // Wait additional cycles for reset to fully propagate
            repeat(2) @(posedge clock);
            #1;
        end
    endtask
    
    // Task to load initial state
    task load_state(input [15:0] pred, input [6:0] step_idx);
        begin
            @(negedge clock);
            inPredictSamp = pred;
            inStepIndex = step_idx;
            inStateLoad = 1;
            @(negedge clock);
            inStateLoad = 0;
            // Wait for DUT to process state load and update predValid
            repeat(3) @(posedge clock);
            #1;
        end
    endtask
    
    // Task to send one ADPCM sample
    task send_sample(input [3:0] pcm_data);
        begin
            @(negedge clock);
            inPCM = pcm_data;
            inValid = 1;
            @(negedge clock);
            inValid = 0;
            // Wait for DUT to process sample and update state
            repeat(3) @(posedge clock);
            #1;
        end
    endtask
    
    // Task to check inReady with proper settling
    task check_inReady(input logic expected, input string context);
        begin
            // Sample after settling time
            #1;
            if (inReady !== expected) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] %s: inReady = %b, expected %b", 
                       context, inReady, expected);
            end
        end
    endtask
    
    // Test 1: ready_when_no_predictor
    task test_ready_when_no_predictor();
        begin
            $display("  [REQ_INPUT_READY] Testing ready_when_no_predictor...");
            
            // Apply reset
            apply_reset();
            
            // After reset, predictor should not be valid, so inReady should be high
            check_inReady(1'b1, "after reset");
            
            // Load initial state
            load_state(16'h1000, 7'h10);
            
            // After loading state, predictor becomes valid, so inReady should be low
            check_inReady(1'b0, "after state load");
            
            // Send a sample to consume the predictor
            send_sample(4'h5);
            
            // After processing, predictor should be updated and valid again
            check_inReady(1'b0, "after sample processing");
            
            $display("  [REQ_INPUT_READY] ready_when_no_predictor test passed");
        end
    endtask
    
    // Test 2: not_ready_when_predictor_valid
    task test_not_ready_when_predictor_valid();
        begin
            $display("  [REQ_INPUT_READY] Testing not_ready_when_predictor_valid...");
            
            // Apply reset
            apply_reset();
            
            // Load initial state to make predictor valid
            load_state(16'h2000, 7'h20);
            
            // Check inReady is low when predictor is valid
            check_inReady(1'b0, "predictor valid after load");
            
            // Try to send multiple samples while predictor is valid
            send_sample(4'h3);
            
            // After processing one sample, predictor should still be valid
            check_inReady(1'b0, "after first sample");
            
            // Send another sample
            send_sample(4'h7);
            
            // Predictor should still be valid
            check_inReady(1'b0, "after second sample");
            
            $display("  [REQ_INPUT_READY] not_ready_when_predictor_valid test passed");
        end
    endtask
    
    // Test 3: ready after reset and before state load
    task test_ready_after_reset();
        begin
            $display("  [REQ_INPUT_READY] Testing ready after reset...");
            
            // Apply reset
            apply_reset();
            
            // Check inReady is high after reset
            check_inReady(1'b1, "after reset");
            
            // Verify we can send data when ready
            send_sample(4'h1);
            
            // After sending data without state load, predictor should become valid
            check_inReady(1'b0, "after sending data without state load");
            
            $display("  [REQ_INPUT_READY] ready_after_reset test passed");
        end
    endtask
    
    // Test 4: ready toggling with state load
    task test_ready_toggle_with_state_load();
        begin
            $display("  [REQ_INPUT_READY] Testing ready toggle with state load...");
            
            // Apply reset
            apply_reset();
            
            // Check ready is high
            check_inReady(1'b1, "after reset");
            
            // Load state - should make ready low
            load_state(16'h3000, 7'h30);
            check_inReady(1'b0, "after state load");
            
            // Process a sample
            send_sample(4'h2);
            
            // Should still be not ready
            check_inReady(1'b0, "after processing");
            
            $display("  [REQ_INPUT_READY] ready_toggle_with_state_load test passed");
        end
    endtask
    
    // Test 5: ready returns high after reset clears predictor
    task test_ready_after_reset_clears_predictor();
        begin
            $display("  [REQ_INPUT_READY] Testing ready after reset clears predictor...");
            
            // Apply reset
            apply_reset();
            
            // Load state to make predictor valid
            load_state(16'h4000, 7'h40);
            check_inReady(1'b0, "after state load");
            
            // Apply reset again to clear predictor
            apply_reset();
            
            // After reset, predictor should be cleared, inReady should be high
            check_inReady(1'b1, "after second reset");
            
            $display("  [REQ_INPUT_READY] ready_after_reset_clears_predictor test passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_INPUT_READY tests...");
        
        // Initialize signals
        reset = 0;
        inPCM = 4'b0;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        inStateLoad = 0;
        
        // Run tests
        test_ready_when_no_predictor();
        test_not_ready_when_predictor_valid();
        test_ready_after_reset();
        test_ready_toggle_with_state_load();
        test_ready_after_reset_clears_predictor();
        
        // All tests passed
        $display("PASS: [REQ_INPUT_READY]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #20000;
        $fatal(1, "FAIL: [REQ_INPUT_READY] Testbench timeout");
    end

endmodule
