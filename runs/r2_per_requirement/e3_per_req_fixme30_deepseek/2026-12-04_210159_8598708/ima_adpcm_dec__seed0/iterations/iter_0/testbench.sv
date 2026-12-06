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
    
    // Test task to apply state load and check internal state
    task apply_state_load;
        input [15:0] predictor;
        input [6:0] step_idx;
        input [3:0] pcm_data;
        input valid_data;
        input string test_name;
        begin
            // Drive inputs away from clock edge
            @(negedge clock);
            inPredictSamp = predictor;
            inStepIndex = step_idx;
            inPCM = pcm_data;
            inValid = valid_data;
            inStateLoad = 1;
            @(posedge clock);
            @(negedge clock);
            inStateLoad = 0;
        end
    endtask
    
    // Task to check internal state after state load
    task check_state;
        input [15:0] expected_predictor;
        input [6:0] expected_step_index;
        input string test_name;
        begin
            // Check predictor sample (shifted left by 3)
            if (dut.predictorSamp !== {expected_predictor, 3'b000}) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] %s: predictorSamp mismatch. Expected %0d, got %0d", 
                       test_name, {expected_predictor, 3'b000}, dut.predictorSamp); end
            end
            
            // Check predictor valid flag is cleared
            if (dut.predValid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] %s: predValid should be 0 after state load, got %0d", 
                       test_name, dut.predValid); end
            end
            
            // Check step index
            if (dut.stepIndex !== expected_step_index) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] %s: stepIndex mismatch. Expected %0d, got %0d", 
                       test_name, expected_step_index, dut.stepIndex); end
            end
        end
    endtask
    
    // Test 1: state_load_asserted - basic state load functionality
    task test_state_load_asserted;
        begin
            // Reset first
            @(negedge clock);
            reset = 1;
            inStateLoad = 0;
            inValid = 0;
            inPCM = 4'b0000;
            inPredictSamp = 16'h0000;
            inStepIndex = 7'h00;
            @(posedge clock);
            @(negedge clock);
            reset = 0;
            
            // Apply state load with known values
            apply_state_load(16'h1234, 7'h2A, 4'b0000, 0, "state_load_asserted");
            check_state(16'h1234, 7'h2A, "state_load_asserted");
        end
    endtask
    
    // Test 2: load_positive_predictor - positive predictor value
    task test_load_positive_predictor;
        begin
            // Reset
            @(negedge clock);
            reset = 1;
            inStateLoad = 0;
            inValid = 0;
            inPCM = 4'b0000;
            inPredictSamp = 16'h0000;
            inStepIndex = 7'h00;
            @(posedge clock);
            @(negedge clock);
            reset = 0;
            
            // Load positive predictor (max positive)
            apply_state_load(16'h7FFF, 7'h3F, 4'b0000, 0, "load_positive_predictor");
            check_state(16'h7FFF, 7'h3F, "load_positive_predictor");
        end
    endtask
    
    // Test 3: load_negative_predictor - negative predictor value
    task test_load_negative_predictor;
        begin
            // Reset
            @(negedge clock);
            reset = 1;
            inStateLoad = 0;
            inValid = 0;
            inPCM = 4'b0000;
            inPredictSamp = 16'h0000;
            inStepIndex = 7'h00;
            @(posedge clock);
            @(negedge clock);
            reset = 0;
            
            // Load negative predictor (max negative)
            apply_state_load(16'h8000, 7'h00, 4'b0000, 0, "load_negative_predictor");
            check_state(16'h8000, 7'h00, "load_negative_predictor");
        end
    endtask
    
    // Test 4: load_zero_predictor - zero predictor value
    task test_load_zero_predictor;
        begin
            // Reset
            @(negedge clock);
            reset = 1;
            inStateLoad = 0;
            inValid = 0;
            inPCM = 4'b0000;
            inPredictSamp = 16'h0000;
            inStepIndex = 7'h00;
            @(posedge clock);
            @(negedge clock);
            reset = 0;
            
            // Load zero predictor
            apply_state_load(16'h0000, 7'h1F, 4'b0000, 0, "load_zero_predictor");
            check_state(16'h0000, 7'h1F, "load_zero_predictor");
        end
    endtask
    
    // Test 5: load_priority_over_valid - state load takes priority over valid data
    task test_load_priority_over_valid;
        begin
            // Reset
            @(negedge clock);
            reset = 1;
            inStateLoad = 0;
            inValid = 0;
            inPCM = 4'b0000;
            inPredictSamp = 16'h0000;
            inStepIndex = 7'h00;
            @(posedge clock);
            @(negedge clock);
            reset = 0;
            
            // Apply state load with valid data simultaneously
            // State load should take priority
            apply_state_load(16'hABCD, 7'h15, 4'b0111, 1, "load_priority_over_valid");
            check_state(16'hABCD, 7'h15, "load_priority_over_valid");
            
            // Verify that no output was generated (predValid should still be 0)
            if (dut.predValid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] load_priority_over_valid: predValid should be 0, got %0d", dut.predValid); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset = 0;
        inPCM = 4'b0000;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        inStateLoad = 0;
        
        // Wait for initial reset
        @(negedge clock);
        reset = 1;
        @(posedge clock);
        @(negedge clock);
        reset = 0;
        
        // Run all tests
        test_state_load_asserted();
        test_load_positive_predictor();
        test_load_negative_predictor();
        test_load_zero_predictor();
        test_load_priority_over_valid();
        
        // All tests passed
        $display("PASS: [REQ_STATE_LOAD]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_OUTPUT_INVALID =====
module tb_REQ_OUTPUT_INVALID;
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
    
    // Test task to check outValid is low when predValid is not set
    task check_no_predictor_no_output;
        input [15:0] test_predict;
        input [6:0] test_step;
        begin
            // Initialize DUT with state load
            @(negedge clock);
            reset = 0;
            inStateLoad = 1;
            inPredictSamp = test_predict;
            inStepIndex = test_step;
            inPCM = 4'b0000;
            inValid = 0;
            @(negedge clock);
            inStateLoad = 0;
            
            // Wait for state load to take effect
            @(negedge clock);
            
            // Now check that outValid is low when no new input is processed
            // and predValid should be cleared after state load
            @(negedge clock);
            if (outValid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 0 when predValid is not set"); end
            end
            
            // Also verify after reset
            @(negedge clock);
            reset = 1;
            @(negedge clock);
            reset = 0;
            @(negedge clock);
            if (outValid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 0 after reset"); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset = 1;
        inPCM = 4'b0000;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        inStateLoad = 0;
        
        // Apply reset
        @(negedge clock);
        @(negedge clock);
        reset = 0;
        
        // Test case 1: Check outValid is low after reset
        @(negedge clock);
        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 0 after reset"); end
        end
        
        // Test case 2: Check outValid is low after state load without input
        check_no_predictor_no_output(16'h1234, 7'h20);
        
        // Test case 3: Check outValid remains low after multiple clock cycles
        // without valid input
        repeat (5) begin
            @(negedge clock);
            if (outValid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should remain 0 without valid input"); end
            end
        end
        
        // Test case 4: Verify outValid goes low after processing one sample
        // and then no more input
        @(negedge clock);
        inStateLoad = 1;
        inPredictSamp = 16'h1000;
        inStepIndex = 7'h10;
        @(negedge clock);
        inStateLoad = 0;
        
        // Process one valid input
        @(negedge clock);
        inValid = 1;
        inPCM = 4'b0101;
        @(negedge clock);
        inValid = 0;
        
        // Check that outValid was high for the processed sample
        @(negedge clock);
        if (outValid !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 1 after processing valid input"); end
        end
        
        // Now check that outValid goes low on next cycle without input
        @(negedge clock);
        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 0 after no new input"); end
        end
        
        // Test case 5: Verify outValid stays low with inValid low
        repeat (3) begin
            @(negedge clock);
            if (outValid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should stay 0 with inValid low"); end
            end
        end
        
        // Test case 6: Check after state load with different values
        check_no_predictor_no_output(16'hFFFF, 7'h7F);
        check_no_predictor_no_output(16'h0000, 7'h00);
        check_no_predictor_no_output(16'h8000, 7'h3F);
        
        $display("PASS: [REQ_OUTPUT_INVALID]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] Test timeout"); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module ima_adpcm_dec_combined_tb;
    tb_REQ_STATE_LOAD u_REQ_STATE_LOAD();
    tb_REQ_OUTPUT_INVALID u_REQ_OUTPUT_INVALID();

    initial begin
        wait (u_REQ_STATE_LOAD.__req_done && u_REQ_OUTPUT_INVALID.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
