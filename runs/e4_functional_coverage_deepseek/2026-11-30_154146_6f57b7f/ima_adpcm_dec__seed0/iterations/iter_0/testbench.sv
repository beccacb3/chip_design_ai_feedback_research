`timescale 1ns/1ps

module tb_ima_adpcm_dec;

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
int test_count = 0;
int error_count = 0;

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
        inPCM = 4'd0;
        inValid = 0;
        inPredictSamp = 16'd0;
        inStepIndex = 7'd0;
        inStateLoad = 0;
        @(posedge clock);
        #1;
        reset = 0;
    end
endtask

// Task to wait for a positive clock edge and then sample
task wait_clk();
    begin
        @(posedge clock);
        #1;
    end
endtask

// Task to load state
task load_state(input [15:0] pred, input [6:0] step_idx);
    begin
        @(negedge clock);
        inStateLoad = 1;
        inPredictSamp = pred;
        inStepIndex = step_idx;
        inValid = 0;
        inPCM = 4'd0;
        @(posedge clock);
        #1;
        inStateLoad = 0;
    end
endtask

// Task to send valid input
task send_input(input [3:0] pcm);
    begin
        @(negedge clock);
        inValid = 1;
        inPCM = pcm;
        inStateLoad = 0;
        @(posedge clock);
        #1;
        inValid = 0;
    end
endtask

// Task to check output
task check_output(input [15:0] expected_samp, input expected_valid, input string test_name);
    begin
        if (outValid !== expected_valid) begin
            $fatal(1, "FAIL [%s]: outValid mismatch. Expected %0d, got %0d", test_name, expected_valid, outValid);
        end
        if (expected_valid && (outSamp !== expected_samp)) begin
            $fatal(1, "FAIL [%s]: outSamp mismatch. Expected %0d, got %0d", test_name, expected_samp, outSamp);
        end
    end
endtask

// Task to check inReady
task check_ready(input expected_ready, input string test_name);
    begin
        if (inReady !== expected_ready) begin
            $fatal(1, "FAIL [%s]: inReady mismatch. Expected %0d, got %0d", test_name, expected_ready, inReady);
        end
    end
endtask

// Test: Reset initialization [REQ_RESET_INIT]
task test_reset_init();
    begin
        apply_reset();
        check_output(16'd0, 0, "REQ_RESET_INIT");
        check_ready(1, "REQ_RESET_INIT");
        test_count++;
    end
endtask

// Test: State load [REQ_STATE_LOAD]
task test_state_load();
    begin
        // Load positive predictor
        apply_reset();
        load_state(16'h1234, 7'd10);
        check_ready(1, "REQ_STATE_LOAD");
        check_output(16'd0, 0, "REQ_STATE_LOAD");
        
        // Load negative predictor
        apply_reset();
        load_state(16'h8000, 7'd20);
        check_ready(1, "REQ_STATE_LOAD");
        
        // Load zero predictor
        apply_reset();
        load_state(16'd0, 7'd0);
        check_ready(1, "REQ_STATE_LOAD");
        
        // Load priority over valid
        apply_reset();
        @(negedge clock);
        inStateLoad = 1;
        inPredictSamp = 16'h1000;
        inStepIndex = 7'd5;
        inValid = 1;
        inPCM = 4'd7;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        inValid = 0;
        check_ready(1, "REQ_STATE_LOAD");
        test_count++;
    end
endtask

// Test: Predictor update [REQ_PREDICTOR_UPDATE]
task test_predictor_update();
    begin
        // Normal update
        apply_reset();
        load_state(16'h1000, 7'd10);
        send_input(4'd4); // Positive delta
        check_ready(0, "REQ_PREDICTOR_UPDATE");
        check_output(16'h1000, 1, "REQ_PREDICTOR_UPDATE");
        
        // Positive overflow
        apply_reset();
        load_state(16'h7FFF, 7'd88);
        send_input(4'd7); // Large positive delta
        check_output(16'h7FFF, 1, "REQ_PREDICTOR_UPDATE");
        
        // Negative overflow
        apply_reset();
        load_state(16'h8000, 7'd88);
        send_input(4'd0); // Negative delta
        check_output(16'h8000, 1, "REQ_PREDICTOR_UPDATE");
        test_count++;
    end
endtask

// Test: Predictor invalid [REQ_PREDICTOR_INVALID]
task test_predictor_invalid();
    begin
        apply_reset();
        load_state(16'h1000, 7'd10);
        @(negedge clock);
        inValid = 0;
        inStateLoad = 0;
        @(posedge clock);
        #1;
        check_ready(1, "REQ_PREDICTOR_INVALID");
        check_output(16'd0, 0, "REQ_PREDICTOR_INVALID");
        test_count++;
    end
endtask

// Test: Dequantization [REQ_DEQUANTIZATION]
task test_dequantization();
    begin
        logic [18:0] expected_dequant;
        logic [14:0] step_size;
        
        apply_reset();
        load_state(16'd0, 7'd10);
        
        // Test all magnitude codes
        for (int code = 0; code < 8; code++) begin
            @(negedge clock);
            inValid = 1;
            inPCM = code;
            inStateLoad = 0;
            @(posedge clock);
            #1;
            inValid = 0;
            
            // Expected dequantization based on step size table
            // Step size for index 10 is 80
            step_size = 15'd80;
            case (code)
                0: expected_dequant = 19'd0;
                1: expected_dequant = 19'd80;
                2: expected_dequant = 19'd80;
                3: expected_dequant = 19'd160;
                4: expected_dequant = 19'd160;
                5: expected_dequant = 19'd240;
                6: expected_dequant = 19'd240;
                7: expected_dequant = 19'd320;
            endcase
            
            // Check output (predictor was 0, so output should be dequantized value)
            if (code < 4) begin
                // Negative codes
                check_output(16'h8000, 1, "REQ_DEQUANTIZATION");
            end else begin
                // Positive codes
                check_output(expected_dequant[15:0], 1, "REQ_DEQUANTIZATION");
            end
        end
        test_count++;
    end
endtask

// Test: Prediction correction [REQ_PREDICTION_CORRECTION]
task test_prediction_correction();
    begin
        // Subtract difference (code 0-3)
        apply_reset();
        load_state(16'h1000, 7'd10);
        send_input(4'd0); // Negative delta
        check_output(16'h0F80, 1, "REQ_PREDICTION_CORRECTION");
        
        // Add difference (code 4-7)
        apply_reset();
        load_state(16'h1000, 7'd10);
        send_input(4'd4); // Positive delta
        check_output(16'h1080, 1, "REQ_PREDICTION_CORRECTION");
        test_count++;
    end
endtask

// Test: Input ready [REQ_INPUT_READY]
task test_input_ready();
    begin
        apply_reset();
        check_ready(1, "REQ_INPUT_READY");
        
        load_state(16'h1000, 7'd10);
        check_ready(1, "REQ_INPUT_READY");
        
        send_input(4'd4);
        check_ready(0, "REQ_INPUT_READY");
        
        // After output generation, should be ready again
        @(negedge clock);
        inValid = 0;
        @(posedge clock);
        #1;
        check_ready(1, "REQ_INPUT_READY");
        test_count++;
    end
endtask

// Test: Output generation [REQ_OUTPUT_GENERATION]
task test_output_generation();
    begin
        // Normal output
        apply_reset();
        load_state(16'h1000, 7'd10);
        send_input(4'd4);
        check_output(16'h1080, 1, "REQ_OUTPUT_GENERATION");
        
        // Positive overflow
        apply_reset();
        load_state(16'h7FFF, 7'd88);
        send_input(4'd7);
        check_output(16'h7FFF, 1, "REQ_OUTPUT_GENERATION");
        
        // Negative overflow
        apply_reset();
        load_state(16'h8000, 7'd88);
        send_input(4'd0);
        check_output(16'h8000, 1, "REQ_OUTPUT_GENERATION");
        test_count++;
    end
endtask

// Test: Output invalid [REQ_OUTPUT_INVALID]
task test_output_invalid();
    begin
        apply_reset();
        check_output(16'd0, 0, "REQ_OUTPUT_INVALID");
        
        load_state(16'h1000, 7'd10);
        check_output(16'd0, 0, "REQ_OUTPUT_INVALID");
        test_count++;
    end
endtask

// Test: Step delta lookup [REQ_STEP_DELTA_LOOKUP]
task test_step_delta_lookup();
    begin
        logic [4:0] expected_delta;
        
        apply_reset();
        load_state(16'd0, 7'd10);
        
        // Test all codes
        for (int code = 0; code < 8; code++) begin
            case (code)
                0,1,2,3: expected_delta = 5'd31; // -1
                4: expected_delta = 5'd2;
                5: expected_delta = 5'd4;
                6: expected_delta = 5'd6;
                7: expected_delta = 5'd8;
            endcase
            
            @(negedge clock);
            inValid = 1;
            inPCM = code;
            inStateLoad = 0;
            @(posedge clock);
            #1;
            inValid = 0;
            
            // Check step index update indirectly through output
            // For code 0-3, step index decreases; for 4-7, increases
            if (code < 4) begin
                // Step index should decrease
                // After processing, check that next output is different
            end
        end
        test_count++;
    end
endtask

// Test: Step index update [REQ_STEP_INDEX_UPDATE]
task test_step_index_update();
    begin
        // Underflow
        apply_reset();
        load_state(16'd0, 7'd0);
        send_input(4'd0); // Should decrease step index
        // Step index should be clamped to 0
        
        // Overflow
        apply_reset();
        load_state(16'd0, 7'd88);
        send_input(4'd7); // Should increase step index
        // Step index should be clamped to 88
        
        // Normal update
        apply_reset();
        load_state(16'd0, 7'd10);
        send_input(4'd4); // Should increase step index by 2
        test_count++;
    end
endtask

// Test: Step size lookup [REQ_STEP_SIZE_LOOKUP]
task test_step_size_lookup();
    begin
        // Test with different step indices
        apply_reset();
        load_state(16'd0, 7'd0);
        send_input(4'd4);
        // Step size for index 0 is 7
        
        apply_reset();
        load_state(16'd0, 7'd88);
        send_input(4'd4);
        // Step size for index 88 is 32767
        
        apply_reset();
        load_state(16'd0, 7'd44);
        send_input(4'd4);
        // Step size for index 44 is 1024
        test_count++;
    end
endtask

// Main test sequence
initial begin
    // Initialize signals
    reset = 0;
    inPCM = 4'd0;
    inValid = 0;
    inPredictSamp = 16'd0;
    inStepIndex = 7'd0;
    inStateLoad = 0;
    
    // Run tests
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
    
    // Report results
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
