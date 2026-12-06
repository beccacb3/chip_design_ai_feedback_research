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

// IMA ADPCM step size table (indices 0-88)
reg [14:0] step_table [0:88];

// Testbench control
int test_count = 0;

// Clock generation
initial begin
    clock = 0;
    forever #5 clock = ~clock;
end

// Initialize step table
initial begin
    step_table[0] = 7;
    step_table[1] = 8;
    step_table[2] = 9;
    step_table[3] = 10;
    step_table[4] = 11;
    step_table[5] = 12;
    step_table[6] = 13;
    step_table[7] = 14;
    step_table[8] = 16;
    step_table[9] = 17;
    step_table[10] = 19;
    step_table[11] = 21;
    step_table[12] = 23;
    step_table[13] = 25;
    step_table[14] = 28;
    step_table[15] = 31;
    step_table[16] = 34;
    step_table[17] = 37;
    step_table[18] = 41;
    step_table[19] = 45;
    step_table[20] = 50;
    step_table[21] = 55;
    step_table[22] = 60;
    step_table[23] = 66;
    step_table[24] = 73;
    step_table[25] = 80;
    step_table[26] = 88;
    step_table[27] = 97;
    step_table[28] = 107;
    step_table[29] = 118;
    step_table[30] = 130;
    step_table[31] = 143;
    step_table[32] = 157;
    step_table[33] = 173;
    step_table[34] = 190;
    step_table[35] = 209;
    step_table[36] = 230;
    step_table[37] = 253;
    step_table[38] = 279;
    step_table[39] = 307;
    step_table[40] = 337;
    step_table[41] = 371;
    step_table[42] = 408;
    step_table[43] = 449;
    step_table[44] = 494;
    step_table[45] = 544;
    step_table[46] = 598;
    step_table[47] = 658;
    step_table[48] = 724;
    step_table[49] = 796;
    step_table[50] = 876;
    step_table[51] = 963;
    step_table[52] = 1060;
    step_table[53] = 1166;
    step_table[54] = 1282;
    step_table[55] = 1411;
    step_table[56] = 1552;
    step_table[57] = 1707;
    step_table[58] = 1878;
    step_table[59] = 2066;
    step_table[60] = 2272;
    step_table[61] = 2499;
    step_table[62] = 2749;
    step_table[63] = 3024;
    step_table[64] = 3327;
    step_table[65] = 3660;
    step_table[66] = 4026;
    step_table[67] = 4428;
    step_table[68] = 4871;
    step_table[69] = 5358;
    step_table[70] = 5894;
    step_table[71] = 6484;
    step_table[72] = 7132;
    step_table[73] = 7845;
    step_table[74] = 8630;
    step_table[75] = 9493;
    step_table[76] = 10442;
    step_table[77] = 11487;
    step_table[78] = 12635;
    step_table[79] = 13899;
    step_table[80] = 15289;
    step_table[81] = 16818;
    step_table[82] = 18500;
    step_table[83] = 20350;
    step_table[84] = 22385;
    step_table[85] = 24623;
    step_table[86] = 27086;
    step_table[87] = 29794;
    step_table[88] = 32767;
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
task apply_reset;
    begin
        @(negedge clock);
        reset = 1;
        inPCM = 4'd0;
        inValid = 0;
        inPredictSamp = 16'd0;
        inStepIndex = 7'd0;
        inStateLoad = 0;
        @(negedge clock);
        reset = 0;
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
        @(negedge clock);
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
        @(negedge clock);
        inValid = 0;
    end
endtask

// Task to check output
task check_output(input [15:0] expected_samp, input expected_valid, input string msg);
    begin
        @(negedge clock);
        if (outValid !== expected_valid) begin
            $fatal(1, "FAIL [%s]: outValid mismatch. Expected %0d, got %0d", msg, expected_valid, outValid);
        end
        if (expected_valid && (outSamp !== expected_samp)) begin
            $fatal(1, "FAIL [%s]: outSamp mismatch. Expected %0d, got %0d", msg, expected_samp, outSamp);
        end
    end
endtask

// Task to check inReady
task check_ready(input expected_ready, input string msg);
    begin
        @(negedge clock);
        if (inReady !== expected_ready) begin
            $fatal(1, "FAIL [%s]: inReady mismatch. Expected %0d, got %0d", msg, expected_ready, inReady);
        end
    end
endtask

// Function to compute dequantized sample
function [18:0] compute_dequant(input [3:0] code, input [14:0] step);
    reg [18:0] result;
    begin
        case (code[2:0])
            3'd0: result = 0;
            3'd1: result = step;
            3'd2: result = step;
            3'd3: result = step;
            3'd4: result = step + (step >> 1) + (step >> 2);
            3'd5: result = step + (step >> 1) + (step >> 2) + (step >> 3);
            3'd6: result = step + (step >> 1) + (step >> 2) + (step >> 3) + (step >> 4);
            3'd7: result = step + (step >> 1) + (step >> 2) + (step >> 3) + (step >> 4) + (step >> 5);
            default: result = 0;
        endcase
        compute_dequant = result;
    end
endfunction

// Function to compute step delta
function [4:0] compute_step_delta(input [2:0] code);
    begin
        case (code)
            3'd0: compute_step_delta = 5'd31; // -1
            3'd1: compute_step_delta = 5'd31; // -1
            3'd2: compute_step_delta = 5'd31; // -1
            3'd3: compute_step_delta = 5'd31; // -1
            3'd4: compute_step_delta = 5'd2;
            3'd5: compute_step_delta = 5'd4;
            3'd6: compute_step_delta = 5'd6;
            3'd7: compute_step_delta = 5'd8;
            default: compute_step_delta = 5'd0;
        endcase
    end
endfunction

// Test reset behavior [REQ_RESET_INIT]
task test_reset;
    begin
        apply_reset();
        check_output(16'd0, 0, "REQ_RESET_INIT");
        check_ready(1, "REQ_RESET_INIT");
        $display("PASS: reset_asserted");
    end
endtask

// Test state load [REQ_STATE_LOAD]
task test_state_load;
    begin
        // Test positive predictor
        apply_reset();
        load_state(16'h1234, 7'd10);
        check_output(16'd0, 0, "REQ_STATE_LOAD");
        check_ready(1, "REQ_STATE_LOAD");
        $display("PASS: load_positive_predictor");
        
        // Test negative predictor
        apply_reset();
        load_state(16'h8000, 7'd20);
        check_output(16'd0, 0, "REQ_STATE_LOAD");
        check_ready(1, "REQ_STATE_LOAD");
        $display("PASS: load_negative_predictor");
        
        // Test zero predictor
        apply_reset();
        load_state(16'h0000, 7'd0);
        check_output(16'd0, 0, "REQ_STATE_LOAD");
        check_ready(1, "REQ_STATE_LOAD");
        $display("PASS: load_zero_predictor");
        
        // Test load priority over valid
        apply_reset();
        @(negedge clock);
        inStateLoad = 1;
        inPredictSamp = 16'h1000;
        inStepIndex = 7'd5;
        inValid = 1;
        inPCM = 4'd7;
        @(negedge clock);
        inStateLoad = 0;
        inValid = 0;
        check_output(16'd0, 0, "REQ_STATE_LOAD");
        check_ready(1, "REQ_STATE_LOAD");
        $display("PASS: load_priority_over_valid");
    end
endtask

// Test predictor update [REQ_PREDICTOR_UPDATE]
task test_predictor_update;
    reg [18:0] predictor;
    reg [18:0] dequant;
    reg [19:0] pre_pred;
    reg [15:0] expected_out;
    reg [14:0] step_size;
    reg [6:0] step_idx;
    
    begin
        // Test normal update
        apply_reset();
        load_state(16'h0100, 7'd10);
        step_idx = 7'd10;
        step_size = step_table[step_idx];
        dequant = compute_dequant(4'd4, step_size);
        predictor = 19'd2048 + dequant; // 0x0100 << 3 = 2048
        pre_pred = predictor;
        if (pre_pred[19]) begin
            expected_out = 16'h8000;
        end else if (pre_pred > 19'h7FFFF) begin
            expected_out = 16'h7FFF;
        end else begin
            expected_out = pre_pred[18:3];
        end
        send_input(4'd4);
        check_output(expected_out, 1, "REQ_PREDICTOR_UPDATE");
        $display("PASS: valid_input_normal");
        
        // Test positive overflow
        apply_reset();
        load_state(16'h7FFF, 7'd88);
        step_idx = 7'd88;
        step_size = step_table[step_idx];
        dequant = compute_dequant(4'd7, step_size);
        predictor = 19'h3FFF8 + dequant; // 0x7FFF << 3 = 0x3FFF8
        pre_pred = predictor;
        if (pre_pred[19]) begin
            expected_out = 16'h8000;
        end else if (pre_pred > 19'h7FFFF) begin
            expected_out = 16'h7FFF;
        end else begin
            expected_out = pre_pred[18:3];
        end
        send_input(4'd7);
        check_output(expected_out, 1, "REQ_PREDICTOR_UPDATE");
        $display("PASS: valid_input_positive_overflow");
        
        // Test negative overflow
        apply_reset();
        load_state(16'h8000, 7'd88);
        step_idx = 7'd88;
        step_size = step_table[step_idx];
        dequant = compute_dequant(4'd0, step_size);
        predictor = 19'h40000 - dequant;
        pre_pred = predictor;
        if (pre_pred[19]) begin
            expected_out = 16'h8000;
        end else if (pre_pred > 19'h7FFFF) begin
            expected_out = 16'h7FFF;
        end else begin
            expected_out = pre_pred[18:3];
        end
        send_input(4'd0);
        check_output(expected_out, 1, "REQ_PREDICTOR_UPDATE");
        $display("PASS: valid_input_negative_overflow");
    end
endtask

// Test predictor invalid [REQ_PREDICTOR_INVALID]
task test_predictor_invalid;
    begin
        apply_reset();
        load_state(16'h1000, 7'd10);
        // No valid input
        @(negedge clock);
        inValid = 0;
        inStateLoad = 0;
        @(negedge clock);
        check_output(16'd0, 0, "REQ_PREDICTOR_INVALID");
        check_ready(1, "REQ_PREDICTOR_INVALID");
        $display("PASS: no_valid_input");
    end
endtask

// Test dequantization [REQ_DEQUANTIZATION]
task test_dequantization;
    reg [18:0] expected_dequant;
    reg [18:0] predictor;
    reg [15:0] expected_out;
    reg [14:0] step_size;
    
    begin
        // Test all magnitude codes with known step size
        for (int code = 0; code < 8; code++) begin
            apply_reset();
            load_state(16'h0000, 7'd0); // step_size[0] = 7
            step_size = step_table[0];
            expected_dequant = compute_dequant(code[2:0], step_size);
            predictor = 19'd0;
            if (code[3]) begin
                predictor = predictor + expected_dequant;
            end else begin
                predictor = predictor - expected_dequant;
            end
            if (predictor[18]) begin
                expected_out = 16'h8000;
            end else if (predictor > 19'h7FFFF) begin
                expected_out = 16'h7FFF;
            end else begin
                expected_out = predictor[18:3];
            end
            send_input(code[3:0]);
            check_output(expected_out, 1, "REQ_DEQUANTIZATION");
        end
        
        $display("PASS: dequantization codes 0-7");
    end
endtask

// Test prediction correction [REQ_PREDICTION_CORRECTION]
task test_prediction_correction;
    reg [18:0] predictor;
    reg [18:0] dequant;
    reg [19:0] pre_pred;
    reg [15:0] expected_out;
    reg [14:0] step_size;
    
    begin
        // Test subtract (sign bit = 0)
        apply_reset();
        load_state(16'h0100, 7'd0); // predictor = 0x800
        step_size = step_table[0];
        dequant = compute_dequant(4'd0, step_size);
        predictor = 19'd2048;
        pre_pred = predictor - dequant;
        if (pre_pred[19]) begin
            expected_out = 16'h8000;
        end else if (pre_pred > 19'h7FFFF) begin
            expected_out = 16'h7FFF;
        end else begin
            expected_out = pre_pred[18:3];
        end
        send_input(4'd0);
        check_output(expected_out, 1, "REQ_PREDICTION_CORRECTION");
        $display("PASS: subtract_difference");
        
        // Test add (sign bit = 1)
        apply_reset();
        load_state(16'h0100, 7'd0); // predictor = 0x800
        step_size = step_table[0];
        dequant = compute_dequant(4'd4, step_size);
        predictor = 19'd2048;
        pre_pred = predictor + dequant;
        if (pre_pred[19]) begin
            expected_out = 16'h8000;
        end else if (pre_pred > 19'h7FFFF) begin
            expected_out = 16'h7FFF;
        end else begin
            expected_out = pre_pred[18:3];
        end
        send_input(4'd4);
        check_output(expected_out, 1, "REQ_PREDICTION_CORRECTION");
        $display("PASS: add_difference");
    end
endtask

// Test input ready [REQ_INPUT_READY]
task test_input_ready;
    begin
        apply_reset();
        check_ready(1, "REQ_INPUT_READY");
        $display("PASS: ready_when_no_predictor");
        
        // After valid input, should not be ready until output generated
        load_state(16'h0100, 7'd10);
        send_input(4'd4);
        check_ready(0, "REQ_INPUT_READY");
        $display("PASS: not_ready_when_predictor_valid");
    end
endtask

// Test output generation [REQ_OUTPUT_GENERATION]
task test_output_generation;
    reg [18:0] predictor;
    reg [18:0] dequant;
    reg [19:0] pre_pred;
    reg [15:0] expected_out;
    reg [14:0] step_size;
    
    begin
        // Test normal output
        apply_reset();
        load_state(16'h0100, 7'd10);
        step_size = step_table[10];
        dequant = compute_dequant(4'd4, step_size);
        predictor = 19'd2048 + dequant;
        pre_pred = predictor;
        if (pre_pred[19]) begin
            expected_out = 16'h8000;
        end else if (pre_pred > 19'h7FFFF) begin
            expected_out = 16'h7FFF;
        end else begin
            expected_out = pre_pred[18:3];
        end
        send_input(4'd4);
        check_output(expected_out, 1, "REQ_OUTPUT_GENERATION");
        $display("PASS: output_normal");
        
        // Test positive overflow
        apply_reset();
        load_state(16'h7FFF, 7'd88);
        step_size = step_table[88];
        dequant = compute_dequant(4'd7, step_size);
        predictor = 19'h3FFF8 + dequant;
        pre_pred = predictor;
        if (pre_pred[19]) begin
            expected_out = 16'h8000;
        end else if (pre_pred > 19'h7FFFF) begin
            expected_out = 16'h7FFF;
        end else begin
            expected_out = pre_pred[18:3];
        end
        send_input(4'd7);
        check_output(expected_out, 1, "REQ_OUTPUT_GENERATION");
        $display("PASS: output_positive_overflow");
    end
endtask

// Test output invalid [REQ_OUTPUT_INVALID]
task test_output_invalid;
    begin
        apply_reset();
        check_output(16'd0, 0, "REQ_OUTPUT_INVALID");
        $display("PASS: no_predictor_no_output");
    end
endtask

// Test step delta lookup [REQ_STEP_DELTA_LOOKUP]
task test_step_delta_lookup;
    reg [4:0] expected_delta;
    reg [7:0] pre_step_idx;
    reg [6:0] expected_step_idx;
    
    begin
        // Test all codes
        for (int code = 0; code < 8; code++) begin
            apply_reset();
            load_state(16'h0000, 7'd10);
            expected_delta = compute_step_delta(code[2:0]);
            pre_step_idx = 7'd10 + expected_delta;
            if (pre_step_idx[7] || pre_step_idx > 88) begin
                expected_step_idx = (pre_step_idx[7]) ? 7'd0 : 7'd88;
            end else begin
                expected_step_idx = pre_step_idx[6:0];
            end
            send_input(code[3:0]);
            // Verify by checking next step size behavior
            @(negedge clock);
            if (dut.stepIndex !== expected_step_idx) begin
                $fatal(1, "FAIL [REQ_STEP_DELTA_LOOKUP]: step index mismatch for code %0d. Expected %0d, got %0d", code, expected_step_idx, dut.stepIndex);
            end
        end
        
        $display("PASS: step delta lookup codes 0-7");
    end
endtask

// Test step index update [REQ_STEP_INDEX_UPDATE]
task test_step_index_update;
    reg [4:0] expected_delta;
    reg [7:0] pre_step_idx;
    reg [6:0] expected_step_idx;
    
    begin
        // Test underflow
        apply_reset();
        load_state(16'h0000, 7'd0);
        expected_delta = compute_step_delta(3'd0);
        pre_step_idx = 7'd0 + expected_delta;
        if (pre_step_idx[7] || pre_step_idx > 88) begin
            expected_step_idx = (pre_step_idx[7]) ? 7'd0 : 7'd88;
        end else begin
            expected_step_idx = pre_step_idx[6:0];
        end
        send_input(4'd0);
        @(negedge clock);
        if (dut.stepIndex !== expected_step_idx) begin
            $fatal(1, "FAIL [REQ_STEP_INDEX_UPDATE]: underflow mismatch. Expected %0d, got %0d", expected_step_idx, dut.stepIndex);
        end
        $display("PASS: step_index_underflow");
        
        // Test overflow
        apply_reset();
        load_state(16'h0000, 7'd88);
        expected_delta = compute_step_delta(3'd7);
        pre_step_idx = 7'd88 + expected_delta;
        if (pre_step_idx[7] || pre_step_idx > 88) begin
            expected_step_idx = (pre_step_idx[7]) ? 7'd0 : 7'd88;
        end else begin
            expected_step_idx = pre_step_idx[6:0];
        end
        send_input(4'd7);
        @(negedge clock);
        if (dut.stepIndex !== expected_step_idx) begin
            $fatal(1, "FAIL [REQ_STEP_INDEX_UPDATE]: overflow mismatch. Expected %0d, got %0d", expected_step_idx, dut.stepIndex);
        end
        $display("PASS: step_index_overflow");
        
        // Test normal
        apply_reset();
        load_state(16'h0000, 7'd10);
        expected_delta = compute_step_delta(3'd4);
        pre_step_idx = 7'd10 + expected_delta;
        if (pre_step_idx[7] || pre_step_idx > 88) begin
            expected_step_idx = (pre_step_idx[7]) ? 7'd0 : 7'd88;
        end else begin
            expected_step_idx = pre_step_idx[6:0];
        end
        send_input(4'd4);
        @(negedge clock);
        if (dut.stepIndex !== expected_step_idx) begin
            $fatal(1, "FAIL [REQ_STEP_INDEX_UPDATE]: normal mismatch. Expected %0d, got %0d", expected_step_idx, dut.stepIndex);
        end
        $display("PASS: step_index_normal");
    end
endtask

// Test step size lookup [REQ_STEP_SIZE_LOOKUP]
task test_step_size_lookup;
    reg [14:0] expected_step_size;
    
    begin
        // Test index 0
        apply_reset();
        load_state(16'h0000, 7'd0);
        expected_step_size = step_table[0];
        send_input(4'd4);
        @(negedge clock);
        if (dut.stepSize !== expected_step_size) begin
            $fatal(1, "FAIL [REQ_STEP_SIZE_LOOKUP]: index 0 mismatch. Expected %0d, got %0d", expected_step_size, dut.stepSize);
        end
        $display("PASS: step_index_zero");
        
        // Test max index
        apply_reset();
        load_state(16'h0000, 7'd88);
        expected_step_size = step_table[88];
        send_input(4'd4);
        @(negedge clock);
        if (dut.stepSize !== expected_step_size) begin
            $fatal(1, "FAIL [REQ_STEP_SIZE_LOOKUP]: max index mismatch. Expected %0d, got %0d", expected_step_size, dut.stepSize);
        end
        $display("PASS: step_index_max");
        
        // Test intermediate
        apply_reset();
        load_state(16'h0000, 7'd10);
        expected_step_size = step_table[10];
        send_input(4'd4);
        @(negedge clock);
        if (dut.stepSize !== expected_step_size) begin
            $fatal(1, "FAIL [REQ_STEP_SIZE_LOOKUP]: intermediate mismatch. Expected %0d, got %0d", expected_step_size, dut.stepSize);
        end
        $display("PASS: step_index_intermediate");
        
        // Test out of range (should default to max)
        apply_reset();
        load_state(16'h0000, 7'd89);
        expected_step_size = 32767;
        send_input(4'd4);
        @(negedge clock);
        if (dut.stepSize !== expected_step_size) begin
            $fatal(1, "FAIL [REQ_STEP_SIZE_LOOKUP]: out of range mismatch. Expected %0d, got %0d", expected_step_size, dut.stepSize);
        end
        $display("PASS: step_index_out_of_range");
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
    
    // Wait for reset
    #20;
    
    // Run all tests
    test_reset();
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
    
    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
