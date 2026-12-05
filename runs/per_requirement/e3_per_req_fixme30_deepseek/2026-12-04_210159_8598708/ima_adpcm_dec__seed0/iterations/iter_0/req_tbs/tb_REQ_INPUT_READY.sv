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
    
    // Testbench control
    integer errors = 0;
    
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
            #1;
        end
    endtask
    
    // Test 1: ready_when_no_predictor
    task test_ready_when_no_predictor();
        begin
            $display("  [REQ_INPUT_READY] Testing ready_when_no_predictor...");
            
            // Apply reset
            apply_reset();
            
            // After reset, predictor should not be valid, so inReady should be high
            #1;
            if (inReady !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] inReady not asserted after reset (got %b)", inReady);
            end
            
            // Load initial state
            load_state(16'h1000, 7'h10);
            #1;
            
            // After loading state, predictor becomes valid, so inReady should be low
            if (inReady !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] inReady asserted after state load (got %b)", inReady);
            end
            
            // Send a sample to consume the predictor
            send_sample(4'h5);
            #1;
            
            // After processing, predictor should be updated and valid again
            if (inReady !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] inReady asserted after sample processing (got %b)", inReady);
            end
            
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
            #1;
            
            // Check inReady is low when predictor is valid
            if (inReady !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] inReady high when predictor valid (got %b)", inReady);
            end
            
            // Try to send multiple samples while predictor is valid
            send_sample(4'h3);
            #1;
            
            // After processing one sample, predictor should still be valid
            if (inReady !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] inReady high after processing sample (got %b)", inReady);
            end
            
            // Send another sample
            send_sample(4'h7);
            #1;
            
            // Predictor should still be valid
            if (inReady !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] inReady high after second sample (got %b)", inReady);
            end
            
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
            #1;
            if (inReady !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] inReady not high after reset (got %b)", inReady);
            end
            
            // Verify we can send data when ready
            send_sample(4'h1);
            #1;
            
            // After sending data without state load, predictor should become valid
            if (inReady !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] inReady not low after sending data (got %b)", inReady);
            end
            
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
            #1;
            if (inReady !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] inReady not high after reset (got %b)", inReady);
            end
            
            // Load state - should make ready low
            load_state(16'h3000, 7'h30);
            #1;
            if (inReady !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] inReady not low after state load (got %b)", inReady);
            end
            
            // Process a sample
            send_sample(4'h2);
            #1;
            
            // Should still be not ready
            if (inReady !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_INPUT_READY] inReady not low after processing (got %b)", inReady);
            end
            
            $display("  [REQ_INPUT_READY] ready_toggle_with_state_load test passed");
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
        
        // All tests passed
        $display("PASS: [REQ_INPUT_READY]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_INPUT_READY] Testbench timeout");
    end

endmodule
