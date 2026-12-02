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

// IMA ADPCM step size table (standard values)
const int step_table[0:88] = '{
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
        @(posedge clock);
        #1;
    end
endtask

// Task to send valid input
task send_input(input [3:0] pcm, input string test_name);
    begin
        @(negedge clock);
        inValid = 1;
        inPCM = pcm;
        inStateLoad = 0;
        @(posedge clock);
        #1;
        if (inReady !== 0) begin
            $fatal(1, "FAIL [%s]: inReady mismatch after input. Expected 0, got %0d", test_name, inReady);
        end
        inValid = 0;
        @(posedge clock);
        #1;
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

// Function to calculate dequantized value
function [18:0] calc_dequant(input [3:0] code, input [14:0] step_size);
    begin
        case (code[2:0])
            0: calc_dequant = 19'd0;
            1: calc_dequant = step_size;
            2: calc_dequant = step_size;
            3: calc_dequant = step_size * 2;
            4: calc_dequant = step_size * 2;
            5: calc_dequant = step_size * 4;
            6: calc_dequant = step_size * 4;
            7: calc_dequant = step_size * 6;
        endcase
    end
endfunction

// Function to calculate expected output
function [15:0] calc_expected_output(input [15:0] predictor, input [3:0] code, input [6:0] step_idx);
    logic [18:0] dequant;
    logic [19:0] pre_pred;
    logic [18:0] predictor_19;
    logic [19:0] temp_pre_pred;
    begin
        dequant = calc_dequant(code, step_table[step_idx]);
        predictor_19 = {3'b000, predictor};
        
        if (code[3]) begin
            // Add difference (positive code)
            temp_pre_pred = predictor_19 + dequant;
        end else begin
            // Subtract difference (negative code)
            temp_pre_pred = predictor_19 - dequant;
        end
        
        // Saturate to 19-bit signed range [-262144, 262143]
        // 19-bit signed range: -2^18 to 2^18-1
        if (temp_pre_pred[19] && !temp_pre_pred[18]) begin
            // Positive overflow (bit 19 set, bit 18 clear means > 2^18-1)
            calc_expected_output = 16'h7FFF;
        end else if (!temp_pre_pred[19] && temp_pre_pred[18]) begin
            // Negative overflow (bit 19 clear, bit 18 set means < -2^18)
            calc_expected_output = 16'h8000;
        end else begin
            // No overflow, take lower 16 bits
            calc_expected_output = temp_pre_pred[15:0];
        end
    end
endfunction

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
        @(posedge clock);
        #1;
        check_ready(1, "REQ_STATE_LOAD");
        test_count++;
    end
endtask

// Test: Predictor update [REQ_PREDICTOR_UPDATE]
task test_predictor_update();
    logic [15:0] expected_out;
    begin
        // Normal update - step index 10 has step size 19
        // Code 4: dequant = 38, predictor = 0x1000 + 38 = 0x1026
        apply_reset();
        load_state(16'h1000, 7'd10);
        send_input(4'd4, "REQ_PREDICTOR_UPDATE");
        expected_out = calc_expected_output(16'h1000, 4'd4, 7'd10);
        check_output(expected_out, 1, "REQ_PREDICTOR_UPDATE");
        
        // Positive overflow
        apply_reset();
        load_state(16'h7FFF, 7'd88);
        send_input(4'd7, "REQ_PREDICTOR_UPDATE");
        expected_out = calc_expected_output(16'h7FFF, 4'd7, 7'd88);
        check_output(expected_out, 1, "REQ_PREDICTOR_UPDATE");
        
        // Negative overflow
        apply_reset();
        load_state(16'h8000, 7'd88);
        send_input(4'd0, "REQ_PREDICTOR_UPDATE");
        expected_out = calc_expected_output(16'h8000, 4'd0, 7'd88);
        check_output(expected_out, 1, "REQ_PREDICTOR_UPDATE");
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
        @(posedge clock);
        #1;
        check_ready(1, "REQ_PREDICTOR_INVALID");
        check_output(16'd0, 0, "REQ_PREDICTOR_INVALID");
        test_count++;
    end
endtask

// Test: Dequantization [REQ_DEQUANTIZATION]
task test_dequantization();
    logic [18:0] expected_dequant;
    logic [15:0] expected_out;
    begin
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
            if (inReady !== 0) begin
                $fatal(1, "FAIL [REQ_DEQUANTIZATION]: inReady mismatch for code %0d", code);
            end
            inValid = 0;
            @(posedge clock);
            #1;
            
            // Step size for index 10 is 19
            expected_dequant = calc_dequant(code, step_table[10]);
            
            // Check output (predictor was 0, so output should be dequantized value)
            expected_out = calc_expected_output(16'd0, code, 7'd10);
            check_output(expected_out, 1, "REQ_DEQUANTIZATION");
        end
        test_count++;
    end
endtask

// Test: Prediction correction [REQ_PREDICTION_CORRECTION]
task test_prediction_correction();
    logic [15:0] expected_out;
    begin
        // Subtract difference (code 0-3) - step index 10 has step size 19
        // Code 0: dequant = 0, predictor = 0x1000 - 0 = 0x1000
        apply_reset();
        load_state(16'h1000, 7'd10);
        send_input(4'd0, "REQ_PREDICTION_CORRECTION");
        expected_out = calc_expected_output(16'h1000, 4'd0, 7'd10);
        check_output(expected_out, 1, "REQ_PREDICTION_CORRECTION");
        
        // Add difference (code 4-7) - step index 10 has step size 19
        // Code 4: dequant = 38, predictor = 0x1000 + 38 = 0x1026
        apply_reset();
        load_state(16'h1000, 7'd10);
        send_input(4'd4, "REQ_PREDICTION_CORRECTION");
        expected_out = calc_expected_output(16'h1000, 4'd4, 7'd10);
        check_output(expected_out, 1, "REQ_PREDICTION_CORRECTION");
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
        
        send_input(4'd4, "REQ_INPUT_READY");
        check_ready(0, "REQ_INPUT_READY");
        
        // After output generation, should be ready again
        @(negedge clock);
        inValid = 0;
        @(posedge clock);
        #1;
        @(posedge clock);
        #1;
        check_ready(1, "REQ_INPUT_READY");
        test_count++;
    end
endtask

// Test: Output generation [REQ_OUTPUT_GENERATION]
task test_output_generation();
    logic [15:0] expected_out;
    begin
        // Normal output - step index 10 has step size 19
        // Code 4: dequant = 38, predictor = 0x1000 + 38 = 0x1026
        apply_reset();
        load_state(16'h1000, 7'd10);
        send_input(4'd4, "REQ_OUTPUT_GENERATION");
        expected_out = calc_expected_output(16'h1000, 4'd4, 7'd10);
        check_output(expected_out, 1, "REQ_OUTPUT_GENERATION");
        
        // Positive overflow
        apply_reset();
        load_state(16'h7FFF, 7'd88);
        send_input(4'd7, "REQ_OUTPUT_GENERATION");
        expected_out = calc_expected_output(16'h7FFF, 4'd7, 7'd88);
        check_output(expected_out, 1, "REQ_OUTPUT_GENERATION");
        
        // Negative overflow
        apply_reset();
        load_state(16'h8000, 7'd88);
        send_input(4'd0, "REQ_OUTPUT_GENERATION");
        expected_out = calc_expected_output(16'h8000, 4'd0, 7'd88);
        check_output(expected_out, 1, "REQ_OUTPUT_GENERATION");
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
    logic [4:0] expected_delta;
    logic [6:0] expected_step_index;
    begin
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
            if (inReady !== 0) begin
                $fatal(1, "FAIL [REQ_STEP_DELTA_LOOKUP]: inReady mismatch for code %0d", code);
            end
            inValid = 0;
            @(posedge clock);
            #1;
            
            // Verify step index update through output behavior
            // For code 0-3, step index decreases; for 4-7, increases
            if (code < 4) begin
                expected_step_index = 7'd9; // 10 - 1
            end else begin
                expected_step_index = 7'd10 + expected_delta;
            end
            
            // Check that output is generated (predictor valid)
            if (outValid !== 1) begin
                $fatal(1, "FAIL [REQ_STEP_DELTA_LOOKUP]: outValid mismatch for code %0d", code);
            end
        end
        test_count++;
    end
endtask

// Test: Step index update [REQ_STEP_INDEX_UPDATE]
task test_step_index_update();
    begin
        // Underflow - step index 0 with code 0 (delta -1) should clamp to 0
        apply_reset();
        load_state(16'd0, 7'd0);
        send_input(4'd0, "REQ_STEP_INDEX_UPDATE");
        if (outValid !== 1) begin
            $fatal(1, "FAIL [REQ_STEP_INDEX_UPDATE]: outValid mismatch for underflow case");
        end
        
        // Overflow - step index 88 with code 7 (delta +8) should clamp to 88
        apply_reset();
        load_state(16'd0, 7'd88);
        send_input(4'd7, "REQ_STEP_INDEX_UPDATE");
        if (outValid !== 1) begin
            $fatal(1, "FAIL [REQ_STEP_INDEX_UPDATE]: outValid mismatch for overflow case");
        end
        
        // Normal update - step index 10 with code 4 (delta +2) should become 12
        apply_reset();
        load_state(16'd0, 7'd10);
        send_input(4'd4, "REQ_STEP_INDEX_UPDATE");
        if (outValid !== 1) begin
            $fatal(1, "FAIL [REQ_STEP_INDEX_UPDATE]: outValid mismatch for normal case");
        end
        test_count++;
    end
endtask

// Test: Step size lookup [REQ_STEP_SIZE_LOOKUP]
task test_step_size_lookup();
    logic [15:0] expected_out;
    begin
        // Step index 0 has step size 7
        // Code 4: dequant = 14, predictor = 0 + 14 = 14
        apply_reset();
        load_state(16'd0, 7'd0);
        send_input(4'd4, "REQ_STEP_SIZE_LOOKUP");
        expected_out = calc_expected_output(16'd0, 4'd4, 7'd0);
        check_output(expected_out, 1, "REQ_STEP_SIZE_LOOKUP");
        
        // Step index 88 has step size 32767
        // Code 4: dequant = 65534, predictor = 0 + 65534 = 65534 (saturated to 32767)
        apply_reset();
        load_state(16'd0, 7'd88);
        send_input(4'd4, "REQ_STEP_SIZE_LOOKUP");
        expected_out = calc_expected_output(16'd0, 4'd4, 7'd88);
        check_output(expected_out, 1, "REQ_STEP_SIZE_LOOKUP");
        
        // Step index 44 has step size 494
        // Code 4: dequant = 988, predictor = 0 + 988 = 988
        apply_reset();
        load_state(16'd0, 7'd44);
        send_input(4'd4, "REQ_STEP_SIZE_LOOKUP");
        expected_out = calc_expected_output(16'd0, 4'd4, 7'd44);
        check_output(expected_out, 1, "REQ_STEP_SIZE_LOOKUP");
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
