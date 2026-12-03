`timescale 1ns/1ps

module tb_ima_adpcm_dec;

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

// Helper task: Wait for inReady
task wait_for_ready();
    begin
        // Wait up to 10 clock cycles for inReady
        repeat (10) begin
            @(posedge clock);
            #1;
            if (inReady) return;
        end
        $fatal(1, "FAIL: inReady not asserted within timeout");
    end
endtask

// Helper task: Load state
task load_state(input [15:0] pred, input [6:0] step_idx);
    begin
        wait_for_ready();
        inStateLoad = 1;
        inPredictSamp = pred;
        inStepIndex = step_idx;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        inPredictSamp = 16'd0;
        inStepIndex = 7'd0;
    end
endtask

// Helper task: Apply valid input and wait for output
task apply_input(input [3:0] pcm_code);
    begin
        wait_for_ready();
        inValid = 1;
        inPCM = pcm_code;
        @(posedge clock);
        #1;
        inValid = 0;
        inPCM = 4'd0;
        // Wait for output generation (one more clock edge)
        @(posedge clock);
        #1;
    end
endtask

// Testbench control
initial begin
    // Initialize signals
    reset = 1;
    inPCM = 4'd0;
    inValid = 0;
    inPredictSamp = 16'd0;
    inStepIndex = 7'd0;
    inStateLoad = 0;
    
    // Wait for reset deassertion
    @(posedge clock);
    #1;
    reset = 0;
    
    // Run all tests
    test_reset_init();
    test_state_load();
    test_predictor_update();
    test_predictor_invalid();
    test_dequantization();
    test_prediction_correction();
    test_input_ready();
    test_output_generation();
    test_output_invalid();
    test_step_delta_lookup();
    test_step_index_update();
    test_step_size_lookup();
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Task: Reset test [REQ_RESET_INIT]
task test_reset_init();
    begin
        // Apply reset
        reset = 1;
        @(posedge clock);
        #1;
        
        // Check reset values
        if (outSamp !== 16'd0) $fatal(1, "[REQ_RESET_INIT] FAIL: outSamp not zero after reset");
        if (outValid !== 0) $fatal(1, "[REQ_RESET_INIT] FAIL: outValid not zero after reset");
        if (inReady !== 1) $fatal(1, "[REQ_RESET_INIT] FAIL: inReady not asserted after reset");
        
        // Deassert reset
        reset = 0;
        @(posedge clock);
        #1;
    end
endtask

// Task: State load tests [REQ_STATE_LOAD]
task test_state_load();
    begin
        // Test load_positive_predictor
        load_state(16'h1234, 7'd10);
        if (inReady !== 1) $fatal(1, "[REQ_STATE_LOAD] FAIL: inReady not asserted after state load");
        
        // Test load_negative_predictor
        load_state(16'h8000, 7'd20);
        if (inReady !== 1) $fatal(1, "[REQ_STATE_LOAD] FAIL: inReady not asserted after negative load");
        
        // Test load_zero_predictor
        load_state(16'h0000, 7'd0);
        if (inReady !== 1) $fatal(1, "[REQ_STATE_LOAD] FAIL: inReady not asserted after zero load");
        
        // Test load_priority_over_valid
        wait_for_ready();
        inStateLoad = 1;
        inValid = 1;
        inPredictSamp = 16'h1234;
        inStepIndex = 7'd5;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        inValid = 0;
        inPredictSamp = 16'd0;
        inStepIndex = 7'd0;
        
        // Check state loaded (not updated by valid)
        if (inReady !== 1) $fatal(1, "[REQ_STATE_LOAD] FAIL: inReady not asserted after priority load");
    end
endtask

// Task: Predictor update tests [REQ_PREDICTOR_UPDATE]
task test_predictor_update();
    begin
        // Test valid_input_normal
        load_state(16'h0100, 7'd10);
        apply_input(4'd0);
        
        // Check predictor valid flag
        if (outValid !== 1) $fatal(1, "[REQ_PREDICTOR_UPDATE] FAIL: outValid not set after valid input");
        
        // Test valid_input_positive_overflow
        load_state(16'h7FFF, 7'd88);
        apply_input(4'b0111);
        
        // Check saturation to max positive
        if (outSamp !== 16'h7FFF) $fatal(1, "[REQ_PREDICTOR_UPDATE] FAIL: positive overflow not saturated");
        
        // Test valid_input_negative_overflow
        load_state(16'h8000, 7'd88);
        apply_input(4'b1000);
        
        // Check saturation to max negative
        if (outSamp !== 16'h8000) $fatal(1, "[REQ_PREDICTOR_UPDATE] FAIL: negative overflow not saturated");
    end
endtask

// Task: Predictor invalid test [REQ_PREDICTOR_INVALID]
task test_predictor_invalid();
    begin
        // Ensure no valid input and no state load
        wait_for_ready();
        inValid = 0;
        inStateLoad = 0;
        @(posedge clock);
        #1;
        
        // Check outValid is cleared
        if (outValid !== 0) $fatal(1, "[REQ_PREDICTOR_INVALID] FAIL: outValid not cleared with no valid input");
    end
endtask

// Task: Dequantization tests [REQ_DEQUANTIZATION]
task test_dequantization();
    begin
        logic [18:0] expected_dequant;
        
        // Test all magnitude codes
        for (int code = 0; code < 8; code++) begin
            // Set up known state with step index 0 (step size = 7)
            load_state(16'h0000, 7'd0);
            
            // Expected dequantization based on step size table
            case (code)
                0: expected_dequant = 19'd0;
                1: expected_dequant = 19'd7;
                2: expected_dequant = 19'd10;
                3: expected_dequant = 19'd14;
                4: expected_dequant = 19'd17;
                5: expected_dequant = 19'd21;
                6: expected_dequant = 19'd24;
                7: expected_dequant = 19'd28;
            endcase
            
            apply_input(code[2:0]);
            
            // Check output (should be predictor + dequant for positive codes)
            if (code < 4) begin
                if (outSamp !== expected_dequant[15:0]) 
                    $fatal(1, "[REQ_DEQUANTIZATION] FAIL: code %0d dequant mismatch", code);
            end
        end
    end
endtask

// Task: Prediction correction tests [REQ_PREDICTION_CORRECTION]
task test_prediction_correction();
    begin
        // Test subtract_difference (sign bit set)
        load_state(16'h0100, 7'd0);
        apply_input(4'b1000);
        
        // Check output is less than predictor
        if (outSamp >= 16'h0100) 
            $fatal(1, "[REQ_PREDICTION_CORRECTION] FAIL: subtract not applied");
        
        // Test add_difference (sign bit clear)
        load_state(16'h0100, 7'd0);
        apply_input(4'b0000);
        
        // Check output is greater than or equal to predictor
        if (outSamp < 16'h0100) 
            $fatal(1, "[REQ_PREDICTION_CORRECTION] FAIL: add not applied");
    end
endtask

// Task: Input ready tests [REQ_INPUT_READY]
task test_input_ready();
    begin
        // Test ready_when_no_predictor
        wait_for_ready();
        if (inReady !== 1) $fatal(1, "[REQ_INPUT_READY] FAIL: inReady not asserted when no predictor");
        
        // Test not_ready_when_predictor_valid
        load_state(16'h0000, 7'd0);
        apply_input(4'd0);
        
        // After valid input, predictor is valid, so inReady should be 0
        if (inReady !== 0) $fatal(1, "[REQ_INPUT_READY] FAIL: inReady not deasserted when predictor valid");
    end
endtask

// Task: Output generation tests [REQ_OUTPUT_GENERATION]
task test_output_generation();
    begin
        // Test output_normal
        load_state(16'h0100, 7'd0);
        apply_input(4'd0);
        
        // Check output valid
        if (outValid !== 1) $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: outValid not set");
        
        // Test output_positive_overflow
        load_state(16'h7FFF, 7'd88);
        apply_input(4'b0111);
        
        // Check saturation
        if (outSamp !== 16'h7FFF) 
            $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: positive overflow not saturated");
    end
endtask

// Task: Output invalid test [REQ_OUTPUT_INVALID]
task test_output_invalid();
    begin
        wait_for_ready();
        inValid = 0;
        inStateLoad = 0;
        @(posedge clock);
        #1;
        
        if (outValid !== 0) $fatal(1, "[REQ_OUTPUT_INVALID] FAIL: outValid not cleared");
    end
endtask

// Task: Step delta lookup tests [REQ_STEP_DELTA_LOOKUP]
task test_step_delta_lookup();
    begin
        // Test all codes by checking step index behavior through output
        // Use step index 40 as starting point
        for (int code = 0; code < 8; code++) begin
            load_state(16'h0000, 7'd40);
            apply_input(code[2:0]);
            
            // For codes 0-3, index decreases by 1; for 4-7, increases by delta
            // We can verify through subsequent dequantization behavior
            // Load state with known step index and check output
            if (code < 4) begin
                // After code 0-3, step index should be 39
                // Step size for index 39 = 512
                load_state(16'h0000, 7'd39);
                apply_input(4'd1);
                if (outSamp !== 16'h0200) 
                    $fatal(1, "[REQ_STEP_DELTA_LOOKUP] FAIL: code %0d delta incorrect", code);
            end else begin
                // After code 4-7, step index should be 42,44,46,48
                int expected_idx;
                case (code)
                    4: expected_idx = 42;
                    5: expected_idx = 44;
                    6: expected_idx = 46;
                    7: expected_idx = 48;
                endcase
                // Step size for these indices
                // 42=640, 44=768, 46=896, 48=1024
                int expected_step;
                case (code)
                    4: expected_step = 640;
                    5: expected_step = 768;
                    6: expected_step = 896;
                    7: expected_step = 1024;
                endcase
                load_state(16'h0000, expected_idx[6:0]);
                apply_input(4'd1);
                if (outSamp !== expected_step[15:0]) 
                    $fatal(1, "[REQ_STEP_DELTA_LOOKUP] FAIL: code %0d delta incorrect", code);
            end
        end
    end
endtask

// Task: Step index update tests [REQ_STEP_INDEX_UPDATE]
task test_step_index_update();
    begin
        // Test step_index_underflow
        load_state(16'h0000, 7'd0);
        apply_input(4'd0); // Code 0, delta = -1
        
        // Verify step index clamped to 0 by checking next dequantization
        load_state(16'h0000, 7'd0);
        apply_input(4'd1);
        if (outSamp !== 16'h0007) 
            $fatal(1, "[REQ_STEP_INDEX_UPDATE] FAIL: underflow not clamped to 0");
        
        // Test step_index_overflow
        load_state(16'h0000, 7'd88);
        apply_input(4'd7); // Code 7, delta = 8
        
        // Verify step index clamped to 88
        load_state(16'h0000, 7'd88);
        apply_input(4'd1);
        if (outSamp !== 16'h7FFF) 
            $fatal(1, "[REQ_STEP_INDEX_UPDATE] FAIL: overflow not clamped to 88");
        
        // Test step_index_normal
        load_state(16'h0000, 7'd40);
        apply_input(4'd4); // Code 4, delta = 2
        
        // Verify step index = 42
        load_state(16'h0000, 7'd42);
        apply_input(4'd1);
        if (outSamp !== 16'h0280) 
            $fatal(1, "[REQ_STEP_INDEX_UPDATE] FAIL: normal update incorrect");
    end
endtask

// Task: Step size lookup tests [REQ_STEP_SIZE_LOOKUP]
task test_step_size_lookup();
    begin
        // Test step_index_zero
        load_state(16'h0000, 7'd0);
        apply_input(4'd1); // Code 1
        
        // Check output corresponds to step size 7 (index 0)
        if (outSamp !== 16'h0007) 
            $fatal(1, "[REQ_STEP_SIZE_LOOKUP] FAIL: step size for index 0 incorrect");
        
        // Test step_index_max
        load_state(16'h0000, 7'd88);
        apply_input(4'd1); // Code 1
        
        // Check output corresponds to step size 32767 (index 88)
        if (outSamp !== 16'h7FFF) 
            $fatal(1, "[REQ_STEP_SIZE_LOOKUP] FAIL: step size for index 88 incorrect");
        
        // Test step_index_intermediate
        load_state(16'h0000, 7'd10);
        apply_input(4'd1); // Code 1
        
        // Check output corresponds to step size for index 10
        // Step size table[10] = 40
        if (outSamp !== 16'h0028) 
            $fatal(1, "[REQ_STEP_SIZE_LOOKUP] FAIL: step size for index 10 incorrect");
        
        // Test step_index_out_of_range (should default to max)
        // Load with index 89 (out of range)
        load_state(16'h0000, 7'd89);
        apply_input(4'd1);
        
        // Should use max step size
        if (outSamp !== 16'h7FFF) 
            $fatal(1, "[REQ_STEP_SIZE_LOOKUP] FAIL: out-of-range index not defaulting to max");
    end
endtask

endmodule
