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

// IMA ADPCM step size table (standard IMA values)
const int step_table[89] = '{
    7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 19, 21, 23, 25, 28, 31, 34,
    37, 41, 45, 50, 55, 60, 66, 73, 80, 88, 97, 107, 118, 130, 143,
    157, 173, 190, 209, 230, 253, 279, 307, 337, 371, 408, 449, 494,
    544, 598, 658, 724, 796, 876, 963, 1060, 1166, 1282, 1411, 1552,
    1707, 1878, 2066, 2272, 2499, 2749, 3024, 3327, 3660, 4026,
    4428, 4871, 5358, 5894, 6484, 7132, 7845, 8630, 9493, 10442,
    11487, 12635, 13899, 15289, 16818, 18500, 20350, 22385, 24623,
    27086, 29794, 32767
};

// IMA index table (standard IMA values)
const int index_table[16] = '{-1, -1, -1, -1, 2, 4, 6, 8, -1, -1, -1, -1, 2, 4, 6, 8};

// Testbench control
int test_count = 0;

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
    end
endtask

// Task to load initial state
task load_state(input [15:0] pred, input [6:0] step_idx);
    begin
        @(posedge clock);
        #1;
        inPredictSamp = pred;
        inStepIndex = step_idx;
        inStateLoad = 1;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;
    end
endtask

// Function to calculate expected output sample using IMA ADPCM algorithm
// Uses the standard IMA dequantization: (2*code+1)*step/4 with proper rounding
function [15:0] calc_expected(input [3:0] code, input [15:0] pred, input [6:0] step_idx);
    int step_size;
    int dequant;
    int pre_pred;
    int new_idx;
    logic [18:0] dequant_signed;
    logic [19:0] pre_pred_signed;
    logic [15:0] result;
    begin
        step_size = step_table[step_idx];
        
        // IMA dequantization: (2*code+1)*step/4 for positive, negate for sign bit
        // Use integer arithmetic with proper rounding (round to nearest)
        if (code[3]) begin
            // Negative code: use (2*(code&7)+1)*step/4, negate
            dequant = -((2*(code & 4'h7) + 1) * step_size + 2) / 4;
        end else begin
            // Positive code: use (2*code+1)*step/4
            dequant = ((2*code + 1) * step_size + 2) / 4;
        end
        
        // Predictor update with saturation
        pre_pred = pred + dequant;
        if (pre_pred > 32767) pre_pred = 32767;
        else if (pre_pred < -32768) pre_pred = -32768;
        
        result = pre_pred[15:0];
        calc_expected = result;
    end
endfunction

// Function to calculate expected next step index
function [6:0] calc_next_index(input [3:0] code, input [6:0] step_idx);
    int new_idx;
    begin
        new_idx = step_idx + index_table[code];
        if (new_idx < 0) new_idx = 0;
        else if (new_idx > 88) new_idx = 88;
        calc_next_index = new_idx[6:0];
    end
endfunction

// Task to send one ADPCM sample and check output
task send_sample(input [3:0] code, input [15:0] expected_out);
    begin
        @(posedge clock);
        #1;
        inPCM = code;
        inValid = 1;
        @(posedge clock);
        #1;
        inValid = 0;
        inPCM = 4'b0;
        
        // Wait for output valid
        wait(outValid == 1);
        #1;
        
        // Check output
        if (outSamp !== expected_out) begin
            $display("FAIL: Sample %0d: Expected %0d, Got %0d", test_count, expected_out, outSamp);
            $fatal(1, "FAIL: Output sample mismatch");
        end
        
        test_count++;
    end
endtask

// Task to check inReady behavior
task check_ready(input logic expected);
    begin
        if (inReady !== expected) begin
            $fatal(1, "FAIL: inReady expected %0b, got %0b", expected, inReady);
        end
    end
endtask

// Task to check reset state
task check_reset_state();
    begin
        check_ready(1);
        if (outValid !== 0) begin
            $fatal(1, "FAIL: outValid should be 0 after reset");
        end
    end
endtask

// Task to verify state loading
task check_state_load();
    logic [15:0] pred;
    logic [6:0] step_idx;
    logic [15:0] expected;
    begin
        // Load known state
        pred = 16'h1000;
        step_idx = 7'd10;
        load_state(pred, step_idx);
        
        // Send sample and verify output
        expected = calc_expected(4'b0000, pred, step_idx);
        send_sample(4'b0000, expected);
        
        // Update state and check next sample
        pred = expected;
        step_idx = calc_next_index(4'b0000, step_idx);
        expected = calc_expected(4'b0000, pred, step_idx);
        send_sample(4'b0000, expected);
    end
endtask

// Task to test all ADPCM codes
task test_adpcm_codes();
    logic [15:0] pred;
    logic [6:0] step_idx;
    logic [15:0] expected;
    begin
        // Test with initial state
        pred = 16'h0000;
        step_idx = 7'd0;
        load_state(pred, step_idx);
        
        // Test all 16 codes
        for (int i = 0; i < 16; i++) begin
            expected = calc_expected(i[3:0], pred, step_idx);
            send_sample(i[3:0], expected);
            
            // Update expected state
            pred = expected;
            step_idx = calc_next_index(i[3:0], step_idx);
        end
    end
endtask

// Task to test boundary conditions
task test_boundaries();
    logic [15:0] pred;
    logic [6:0] step_idx;
    logic [15:0] expected;
    begin
        // Test with maximum predictor value
        pred = 16'h7FFF;
        step_idx = 7'd88;
        load_state(pred, step_idx);
        expected = calc_expected(4'b0111, pred, step_idx);
        send_sample(4'b0111, expected);
        
        // Test with minimum predictor value
        pred = 16'h8000;
        step_idx = 7'd88;
        load_state(pred, step_idx);
        expected = calc_expected(4'b1111, pred, step_idx);
        send_sample(4'b1111, expected);
        
        // Test with step index boundaries
        pred = 16'h0000;
        step_idx = 7'd0;
        load_state(pred, step_idx);
        expected = calc_expected(4'b0000, pred, step_idx);
        send_sample(4'b0000, expected);
        
        pred = 16'h0000;
        step_idx = 7'd88;
        load_state(pred, step_idx);
        expected = calc_expected(4'b0111, pred, step_idx);
        send_sample(4'b0111, expected);
    end
endtask

// Task to test inValid gating
task test_invalid_gating();
    logic [15:0] pred;
    logic [6:0] step_idx;
    logic [15:0] expected;
    begin
        // Load state
        pred = 16'h1000;
        step_idx = 7'd5;
        load_state(pred, step_idx);
        
        // Send invalid data - should not affect output
        @(posedge clock);
        #1;
        inPCM = 4'b1111;
        inValid = 0;
        @(posedge clock);
        #1;
        inPCM = 4'b0;
        
        // Check that no output was generated
        if (outValid !== 0) begin
            $fatal(1, "FAIL: outValid should be 0 when inValid is 0");
        end
        
        // Now send valid data
        expected = calc_expected(4'b0000, pred, step_idx);
        send_sample(4'b0000, expected);
    end
endtask

// Task to test back-to-back samples
task test_back_to_back();
    logic [15:0] pred;
    logic [6:0] step_idx;
    logic [15:0] expected;
    begin
        pred = 16'h0000;
        step_idx = 7'd0;
        load_state(pred, step_idx);
        
        // Send multiple samples without waiting
        for (int i = 0; i < 5; i++) begin
            @(posedge clock);
            #1;
            inPCM = 4'b0000;
            inValid = 1;
        end
        @(posedge clock);
        #1;
        inValid = 0;
        inPCM = 4'b0;
        
        // Check outputs
        for (int i = 0; i < 5; i++) begin
            wait(outValid == 1);
            #1;
            expected = calc_expected(4'b0000, pred, step_idx);
            if (outSamp !== expected) begin
                $fatal(1, "FAIL: Back-to-back sample %0d mismatch", i);
            end
            pred = expected;
            step_idx = calc_next_index(4'b0000, step_idx);
        end
    end
endtask

// Main test sequence
initial begin
    // Initialize signals
    inPCM = 4'b0;
    inValid = 0;
    inPredictSamp = 16'b0;
    inStepIndex = 7'b0;
    inStateLoad = 0;
    
    // Apply reset
    apply_reset();
    check_reset_state();
    
    // Test state loading
    $display("Testing state loading...");
    check_state_load();
    
    // Test all ADPCM codes
    $display("Testing ADPCM codes...");
    test_adpcm_codes();
    
    // Test boundary conditions
    $display("Testing boundary conditions...");
    test_boundaries();
    
    // Test inValid gating
    $display("Testing inValid gating...");
    test_invalid_gating();
    
    // Test back-to-back samples
    $display("Testing back-to-back samples...");
    test_back_to_back();
    
    // Test reset during operation
    $display("Testing reset during operation...");
    load_state(16'h1234, 7'd20);
    send_sample(4'b0010, calc_expected(4'b0010, 16'h1234, 7'd20));
    
    // Apply reset mid-operation
    apply_reset();
    check_reset_state();
    
    // Verify state after reset
    load_state(16'h0000, 7'd0);
    send_sample(4'b0000, calc_expected(4'b0000, 16'h0000, 7'd0));
    
    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #100000;
    $fatal(1, "FAIL: Simulation timeout");
end

endmodule
