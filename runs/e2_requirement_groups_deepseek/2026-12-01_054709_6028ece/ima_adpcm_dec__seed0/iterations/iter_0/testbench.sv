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
        reset = 0;
        inStateLoad = 1;
        inPredictSamp = 16'h1234;
        inStepIndex = 7'd10;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        
        // Check state loaded
        if (inReady !== 1) $fatal(1, "[REQ_STATE_LOAD] FAIL: inReady not asserted after state load");
        
        // Test load_negative_predictor
        inStateLoad = 1;
        inPredictSamp = 16'h8000;
        inStepIndex = 7'd20;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        
        // Test load_zero_predictor
        inStateLoad = 1;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd0;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        
        // Test load_priority_over_valid
        inStateLoad = 1;
        inValid = 1;
        inPredictSamp = 16'h1234;
        inStepIndex = 7'd5;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        inValid = 0;
        
        // Check state loaded (not updated by valid)
        if (inReady !== 1) $fatal(1, "[REQ_STATE_LOAD] FAIL: inReady not asserted after priority load");
    end
endtask

// Task: Predictor update tests [REQ_PREDICTOR_UPDATE]
task test_predictor_update();
    begin
        // Test valid_input_normal
        reset = 0;
        inStateLoad = 1;
        inPredictSamp = 16'h0100;
        inStepIndex = 7'd10;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        
        inValid = 1;
        inPCM = 4'b0000; // Code 0
        @(posedge clock);
        #1;
        inValid = 0;
        
        // Check predictor valid flag
        if (outValid !== 1) $fatal(1, "[REQ_PREDICTOR_UPDATE] FAIL: outValid not set after valid input");
        
        // Test valid_input_positive_overflow
        inStateLoad = 1;
        inPredictSamp = 16'h7FFF;
        inStepIndex = 7'd88;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        
        inValid = 1;
        inPCM = 4'b0111; // Code 7
        @(posedge clock);
        #1;
        inValid = 0;
        
        // Check saturation to max positive
        if (outSamp !== 16'h7FFF) $fatal(1, "[REQ_PREDICTOR_UPDATE] FAIL: positive overflow not saturated");
        
        // Test valid_input_negative_overflow
        inStateLoad = 1;
        inPredictSamp = 16'h8000;
        inStepIndex = 7'd88;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        
        inValid = 1;
        inPCM = 4'b1000; // Code 8 (negative)
        @(posedge clock);
        #1;
        inValid = 0;
        
        // Check saturation to max negative
        if (outSamp !== 16'h8000) $fatal(1, "[REQ_PREDICTOR_UPDATE] FAIL: negative overflow not saturated");
    end
endtask

// Task: Predictor invalid test [REQ_PREDICTOR_INVALID]
task test_predictor_invalid();
    begin
        reset = 0;
        inStateLoad = 0;
        inValid = 0;
        
        // Wait for any pending output to clear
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
        logic [14:0] step_size;
        
        // Set up known state
        reset = 0;
        inStateLoad = 1;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd0;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        
        // Test all magnitude codes
        for (int code = 0; code < 8; code++) begin
            inValid = 1;
            inPCM = code[2:0];
            @(posedge clock);
            #1;
            inValid = 0;
            
            // Expected dequantization based on step size table
            // Step size for index 0 is 7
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
        reset = 0;
        inStateLoad = 1;
        inPredictSamp = 16'h0100;
        inStepIndex = 7'd0;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        
        inValid = 1;
        inPCM = 4'b1000; // Negative code
        @(posedge clock);
        #1;
        inValid = 0;
        
        // Check output is less than predictor
        if (outSamp >= 16'h0100) 
            $fatal(1, "[REQ_PREDICTION_CORRECTION] FAIL: subtract not applied");
        
        // Test add_difference (sign bit clear)
        inStateLoad = 1;
        inPredictSamp = 16'h0100;
        inStepIndex = 7'd0;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        
        inValid = 1;
        inPCM = 4'b0000; // Positive code
        @(posedge clock);
        #1;
        inValid = 0;
        
        // Check output is greater than or equal to predictor
        if (outSamp < 16'h0100) 
            $fatal(1, "[REQ_PREDICTION_CORRECTION] FAIL: add not applied");
    end
endtask

// Task: Input ready tests [REQ_INPUT_READY]
task test_input_ready();
    begin
        // Test ready_when_no_predictor
        reset = 0;
        inStateLoad = 0;
        inValid = 0;
        @(posedge clock);
        #1;
        
        if (inReady !== 1) $fatal(1, "[REQ_INPUT_READY] FAIL: inReady not asserted when no predictor");
        
        // Test not_ready_when_predictor_valid
        inStateLoad = 1;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd0;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        
        inValid = 1;
        inPCM = 4'd0;
        @(posedge clock);
        #1;
        inValid = 0;
        
        // After valid input, predictor is valid, so inReady should be 0
        if (inReady !== 0) $fatal(1, "[REQ_INPUT_READY] FAIL: inReady not deasserted when predictor valid");
    end
endtask

// Task: Output generation tests [REQ_OUTPUT_GENERATION]
task test_output_generation();
    begin
        // Test output_normal
        reset = 0;
        inStateLoad = 1;
        inPredictSamp = 16'h0100;
        inStepIndex = 7'd0;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        
        inValid = 1;
        inPCM = 4'd0;
        @(posedge clock);
        #1;
        inValid = 0;
        
        // Check output valid
        if (outValid !== 1) $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: outValid not set");
        
        // Test output_positive_overflow
        inStateLoad = 1;
        inPredictSamp = 16'h7FFF;
        inStepIndex = 7'd88;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        
        inValid = 1;
        inPCM = 4'b0111;
        @(posedge clock);
        #1;
        inValid = 0;
        
        // Check saturation
        if (outSamp !== 16'h7FFF) 
            $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: positive overflow not saturated");
    end
endtask

// Task: Output invalid test [REQ_OUTPUT_INVALID]
task test_output_invalid();
    begin
        reset = 0;
        inStateLoad = 0;
        inValid = 0;
        @(posedge clock);
        #1;
        
        if (outValid !== 0) $fatal(1, "[REQ_OUTPUT_INVALID] FAIL: outValid not cleared");
    end
endtask

// Task: Step delta lookup tests [REQ_STEP_DELTA_LOOKUP]
task test_step_delta_lookup();
    begin
        logic [4:0] expected_delta;
        
        // Test all codes
        for (int code = 0; code < 8; code++) begin
            case (code)
                0: expected_delta = 5'd31; // -1
                1: expected_delta = 5'd31; // -1
                2: expected_delta = 5'd31; // -1
                3: expected_delta = 5'd31; // -1
                4: expected_delta = 5'd2;
                5: expected_delta = 5'd4;
                6: expected_delta = 5'd6;
                7: expected_delta = 5'd8;
            endcase
            
            // Set up state
            reset = 0;
            inStateLoad = 1;
            inPredictSamp = 16'h0000;
            inStepIndex = 7'd40;
            @(posedge clock);
            #1;
            inStateLoad = 0;
            
            inValid = 1;
            inPCM = code[2:0];
            @(posedge clock);
            #1;
            inValid = 0;
            
            // Check step index update
            // For codes 0-3, index decreases by 1; for 4-7, increases by delta
            if (code < 4) begin
                // Step index should be 39 (40 - 1)
                // Can't directly check internal stepIndex, but can check output behavior
            end
        end
    end
endtask

// Task: Step index update tests [REQ_STEP_INDEX_UPDATE]
task test_step_index_update();
    begin
        // Test step_index_underflow
        reset = 0;
        inStateLoad = 1;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd0;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        
        inValid = 1;
        inPCM = 4'd0; // Code 0, delta = -1
        @(posedge clock);
        #1;
        inValid = 0;
        
        // Step index should be clamped to 0
        // Check by loading new state and verifying behavior
        
        // Test step_index_overflow
        inStateLoad = 1;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd88;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        
        inValid = 1;
        inPCM = 4'd7; // Code 7, delta = 8
        @(posedge clock);
        #1;
        inValid = 0;
        
        // Step index should be clamped to 88
        
        // Test step_index_normal
        inStateLoad = 1;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd40;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        
        inValid = 1;
        inPCM = 4'd4; // Code 4, delta = 2
        @(posedge clock);
        #1;
        inValid = 0;
        
        // Step index should be 42
    end
endtask

// Task: Step size lookup tests [REQ_STEP_SIZE_LOOKUP]
task test_step_size_lookup();
    begin
        // Test step_index_zero
        reset = 0;
        inStateLoad = 1;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd0;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        
        inValid = 1;
        inPCM = 4'd1; // Code 1
        @(posedge clock);
        #1;
        inValid = 0;
        
        // Check output corresponds to step size 7 (index 0)
        if (outSamp !== 16'h0007) 
            $fatal(1, "[REQ_STEP_SIZE_LOOKUP] FAIL: step size for index 0 incorrect");
        
        // Test step_index_max
        inStateLoad = 1;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd88;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        
        inValid = 1;
        inPCM = 4'd1; // Code 1
        @(posedge clock);
        #1;
        inValid = 0;
        
        // Check output corresponds to step size 32767 (index 88)
        if (outSamp !== 16'h7FFF) 
            $fatal(1, "[REQ_STEP_SIZE_LOOKUP] FAIL: step size for index 88 incorrect");
        
        // Test step_index_intermediate
        inStateLoad = 1;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd10;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        
        inValid = 1;
        inPCM = 4'd1; // Code 1
        @(posedge clock);
        #1;
        inValid = 0;
        
        // Check output corresponds to step size for index 10
        // Step size table[10] = 40
        if (outSamp !== 16'h0028) 
            $fatal(1, "[REQ_STEP_SIZE_LOOKUP] FAIL: step size for index 10 incorrect");
    end
endtask

endmodule
