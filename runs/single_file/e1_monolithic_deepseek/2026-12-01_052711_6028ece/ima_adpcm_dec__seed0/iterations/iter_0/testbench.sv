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

// Testbench control
int error_count = 0;
logic [15:0] expected_outSamp;
logic expected_outValid;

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

// IMA ADPCM step size table (standard table)
localparam int STEP_TABLE[0:88] = '{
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

// IMA ADPCM index table
localparam int INDEX_TABLE[0:15] = '{
    -1, -1, -1, -1, 2, 4, 6, 8,
    -1, -1, -1, -1, 2, 4, 6, 8
};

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

// Task to send one ADPCM sample and check output
task send_sample(input [3:0] code, input [15:0] expected_out, input exp_valid);
    begin
        @(posedge clock);
        #1;
        inPCM = code;
        inValid = 1;
        @(posedge clock);
        #1;
        inValid = 0;
        // Check output
        if (outValid !== exp_valid) begin
            $fatal(1, "FAIL: outValid mismatch. Expected %0d, got %0d", exp_valid, outValid);
        end
        if (exp_valid && (outSamp !== expected_out)) begin
            $fatal(1, "FAIL: outSamp mismatch. Expected %0d, got %0d", expected_out, outSamp);
        end
    end
endtask

// Task to check inReady
task check_ready(input logic expected);
    begin
        if (inReady !== expected) begin
            $fatal(1, "FAIL: inReady mismatch. Expected %0d, got %0d", expected, inReady);
        end
    end
endtask

// Reference model for IMA ADPCM decoding
function void reference_decode(
    input [3:0] code,
    input [15:0] pred_in,
    input [6:0] step_idx_in,
    output [15:0] pred_out,
    output [6:0] step_idx_out,
    output [15:0] pcm_out
);
    int step_size;
    int diff;
    int pred;
    int step_idx;
    int temp;
    
    step_size = STEP_TABLE[step_idx_in];
    pred = pred_in;
    step_idx = step_idx_in;
    
    // Dequantization
    diff = step_size >> 3;
    if (code[0]) diff += step_size >> 2;
    if (code[1]) diff += step_size >> 1;
    if (code[2]) diff += step_size;
    if (code[3]) diff = -diff;
    
    // Predictor update
    pred = pred + diff;
    
    // Clamp predictor to 16-bit range
    if (pred > 32767) pred = 32767;
    if (pred < -32768) pred = -32768;
    
    // Step index update
    step_idx = step_idx + INDEX_TABLE[code];
    if (step_idx < 0) step_idx = 0;
    if (step_idx > 88) step_idx = 88;
    
    // Output
    pcm_out = pred[15:0];
    pred_out = pred[15:0];
    step_idx_out = step_idx[6:0];
endfunction

// Main test sequence
initial begin
    logic [15:0] ref_pred;
    logic [6:0] ref_step_idx;
    logic [15:0] ref_out;
    logic [15:0] current_pred;
    logic [6:0] current_step_idx;
    
    // Test 1: Reset behavior
    apply_reset();
    check_ready(1);
    
    // Test 2: State load and decode simple sample
    load_state(16'h0000, 7'd0);
    current_pred = 16'h0000;
    current_step_idx = 7'd0;
    
    // Test various ADPCM codes
    for (int i = 0; i < 16; i++) begin
        reference_decode(i[3:0], current_pred, current_step_idx, ref_pred, ref_step_idx, ref_out);
        send_sample(i[3:0], ref_out, 1);
        current_pred = ref_pred;
        current_step_idx = ref_step_idx;
    end
    
    // Test 3: Load different state and decode
    load_state(16'h1000, 7'd20);
    current_pred = 16'h1000;
    current_step_idx = 7'd20;
    
    for (int i = 0; i < 16; i++) begin
        reference_decode(i[3:0], current_pred, current_step_idx, ref_pred, ref_step_idx, ref_out);
        send_sample(i[3:0], ref_out, 1);
        current_pred = ref_pred;
        current_step_idx = ref_step_idx;
    end
    
    // Test 4: Extreme values
    load_state(16'h7FFF, 7'd88);
    current_pred = 16'h7FFF;
    current_step_idx = 7'd88;
    
    for (int i = 0; i < 16; i++) begin
        reference_decode(i[3:0], current_pred, current_step_idx, ref_pred, ref_step_idx, ref_out);
        send_sample(i[3:0], ref_out, 1);
        current_pred = ref_pred;
        current_step_idx = ref_step_idx;
    end
    
    // Test 5: Negative extreme
    load_state(16'h8000, 7'd0);
    current_pred = 16'h8000;
    current_step_idx = 7'd0;
    
    for (int i = 0; i < 16; i++) begin
        reference_decode(i[3:0], current_pred, current_step_idx, ref_pred, ref_step_idx, ref_out);
        send_sample(i[3:0], ref_out, 1);
        current_pred = ref_pred;
        current_step_idx = ref_step_idx;
    end
    
    // Test 6: inValid low - no output expected
    @(posedge clock);
    #1;
    inValid = 0;
    @(posedge clock);
    #1;
    if (outValid !== 0) begin
        $fatal(1, "FAIL: outValid should be 0 when inValid is low");
    end
    
    // Test 7: Random sequence
    load_state(16'h1234, 7'd30);
    current_pred = 16'h1234;
    current_step_idx = 7'd30;
    
    for (int i = 0; i < 50; i++) begin
        logic [3:0] rand_code;
        rand_code = $urandom & 4'hF;
        reference_decode(rand_code, current_pred, current_step_idx, ref_pred, ref_step_idx, ref_out);
        send_sample(rand_code, ref_out, 1);
        current_pred = ref_pred;
        current_step_idx = ref_step_idx;
    end
    
    // Test 8: Step index boundary conditions
    load_state(16'h0000, 7'd0);
    current_pred = 16'h0000;
    current_step_idx = 7'd0;
    
    // Test codes that decrease step index
    for (int i = 0; i < 5; i++) begin
        reference_decode(4'b0000, current_pred, current_step_idx, ref_pred, ref_step_idx, ref_out);
        send_sample(4'b0000, ref_out, 1);
        current_pred = ref_pred;
        current_step_idx = ref_step_idx;
    end
    
    // Test codes that increase step index
    for (int i = 0; i < 5; i++) begin
        reference_decode(4'b0111, current_pred, current_step_idx, ref_pred, ref_step_idx, ref_out);
        send_sample(4'b0111, ref_out, 1);
        current_pred = ref_pred;
        current_step_idx = ref_step_idx;
    end
    
    // Test 9: inReady behavior during processing
    @(posedge clock);
    #1;
    check_ready(1);
    
    // Test 10: Multiple samples without state load
    load_state(16'h0100, 7'd10);
    current_pred = 16'h0100;
    current_step_idx = 7'd10;
    
    for (int i = 0; i < 20; i++) begin
        logic [3:0] test_code;
        test_code = i % 16;
        reference_decode(test_code, current_pred, current_step_idx, ref_pred, ref_step_idx, ref_out);
        send_sample(test_code, ref_out, 1);
        current_pred = ref_pred;
        current_step_idx = ref_step_idx;
    end
    
    // Test 11: Reset during operation
    apply_reset();
    check_ready(1);
    
    // Test 12: State load with maximum values
    load_state(16'hFFFF, 7'd88);
    current_pred = 16'hFFFF;
    current_step_idx = 7'd88;
    
    reference_decode(4'b1111, current_pred, current_step_idx, ref_pred, ref_step_idx, ref_out);
    send_sample(4'b1111, ref_out, 1);
    
    // Test 13: State load with minimum values
    load_state(16'h0000, 7'd0);
    current_pred = 16'h0000;
    current_step_idx = 7'd0;
    
    reference_decode(4'b1000, current_pred, current_step_idx, ref_pred, ref_step_idx, ref_out);
    send_sample(4'b1000, ref_out, 1);
    
    // Test 14: Verify inReady is high after reset
    check_ready(1);
    
    // Test 15: Continuous operation with state load in between
    load_state(16'h2000, 7'd40);
    current_pred = 16'h2000;
    current_step_idx = 7'd40;
    
    for (int i = 0; i < 10; i++) begin
        reference_decode(i[3:0], current_pred, current_step_idx, ref_pred, ref_step_idx, ref_out);
        send_sample(i[3:0], ref_out, 1);
        current_pred = ref_pred;
        current_step_idx = ref_step_idx;
    end
    
    // Reload state mid-stream
    load_state(16'h3000, 7'd50);
    current_pred = 16'h3000;
    current_step_idx = 7'd50;
    
    for (int i = 0; i < 10; i++) begin
        reference_decode(i[3:0], current_pred, current_step_idx, ref_pred, ref_step_idx, ref_out);
        send_sample(i[3:0], ref_out, 1);
        current_pred = ref_pred;
        current_step_idx = ref_step_idx;
    end
    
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
