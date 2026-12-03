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

// IMA ADPCM step size table
integer STEP_TABLE[0:88];
integer INDEX_TABLE[0:15];

// Clock generation
initial begin
    clock = 0;
    forever #5 clock = ~clock;
end

// Initialize tables
initial begin
    // Step table initialization
    STEP_TABLE[0] = 7;    STEP_TABLE[1] = 8;    STEP_TABLE[2] = 9;    STEP_TABLE[3] = 10;
    STEP_TABLE[4] = 11;   STEP_TABLE[5] = 12;   STEP_TABLE[6] = 13;   STEP_TABLE[7] = 14;
    STEP_TABLE[8] = 16;   STEP_TABLE[9] = 17;   STEP_TABLE[10] = 19;  STEP_TABLE[11] = 21;
    STEP_TABLE[12] = 23;  STEP_TABLE[13] = 25;  STEP_TABLE[14] = 28;  STEP_TABLE[15] = 31;
    STEP_TABLE[16] = 34;  STEP_TABLE[17] = 37;  STEP_TABLE[18] = 41;  STEP_TABLE[19] = 45;
    STEP_TABLE[20] = 50;  STEP_TABLE[21] = 55;  STEP_TABLE[22] = 60;  STEP_TABLE[23] = 66;
    STEP_TABLE[24] = 73;  STEP_TABLE[25] = 80;  STEP_TABLE[26] = 88;  STEP_TABLE[27] = 97;
    STEP_TABLE[28] = 107; STEP_TABLE[29] = 118; STEP_TABLE[30] = 130; STEP_TABLE[31] = 143;
    STEP_TABLE[32] = 157; STEP_TABLE[33] = 173; STEP_TABLE[34] = 190; STEP_TABLE[35] = 209;
    STEP_TABLE[36] = 230; STEP_TABLE[37] = 253; STEP_TABLE[38] = 279; STEP_TABLE[39] = 307;
    STEP_TABLE[40] = 337; STEP_TABLE[41] = 371; STEP_TABLE[42] = 408; STEP_TABLE[43] = 449;
    STEP_TABLE[44] = 494; STEP_TABLE[45] = 544; STEP_TABLE[46] = 598; STEP_TABLE[47] = 658;
    STEP_TABLE[48] = 724; STEP_TABLE[49] = 796; STEP_TABLE[50] = 876; STEP_TABLE[51] = 963;
    STEP_TABLE[52] = 1060; STEP_TABLE[53] = 1166; STEP_TABLE[54] = 1282; STEP_TABLE[55] = 1411;
    STEP_TABLE[56] = 1552; STEP_TABLE[57] = 1707; STEP_TABLE[58] = 1878; STEP_TABLE[59] = 2066;
    STEP_TABLE[60] = 2272; STEP_TABLE[61] = 2499; STEP_TABLE[62] = 2749; STEP_TABLE[63] = 3024;
    STEP_TABLE[64] = 3327; STEP_TABLE[65] = 3660; STEP_TABLE[66] = 4026; STEP_TABLE[67] = 4428;
    STEP_TABLE[68] = 4871; STEP_TABLE[69] = 5358; STEP_TABLE[70] = 5894; STEP_TABLE[71] = 6484;
    STEP_TABLE[72] = 7132; STEP_TABLE[73] = 7845; STEP_TABLE[74] = 8630; STEP_TABLE[75] = 9493;
    STEP_TABLE[76] = 10442; STEP_TABLE[77] = 11487; STEP_TABLE[78] = 12635; STEP_TABLE[79] = 13899;
    STEP_TABLE[80] = 15289; STEP_TABLE[81] = 16818; STEP_TABLE[82] = 18500; STEP_TABLE[83] = 20350;
    STEP_TABLE[84] = 22385; STEP_TABLE[85] = 24623; STEP_TABLE[86] = 27086; STEP_TABLE[87] = 29794;
    STEP_TABLE[88] = 32767;
    
    // Index table initialization
    INDEX_TABLE[0] = -1;  INDEX_TABLE[1] = -1;  INDEX_TABLE[2] = -1;  INDEX_TABLE[3] = -1;
    INDEX_TABLE[4] = 2;   INDEX_TABLE[5] = 4;   INDEX_TABLE[6] = 6;   INDEX_TABLE[7] = 8;
    INDEX_TABLE[8] = -1;  INDEX_TABLE[9] = -1;  INDEX_TABLE[10] = -1; INDEX_TABLE[11] = -1;
    INDEX_TABLE[12] = 2;  INDEX_TABLE[13] = 4;  INDEX_TABLE[14] = 6;  INDEX_TABLE[15] = 8;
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
task automatic apply_reset;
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
task automatic load_state(input [15:0] pred, input [6:0] step_idx);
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
task automatic send_sample(input [3:0] code, input [15:0] expected_out, input exp_valid);
    begin
        // Drive input
        @(posedge clock);
        #1;
        inPCM = code;
        inValid = 1;
        
        // Wait for input to be captured
        @(posedge clock);
        #1;
        inValid = 0;
        
        // Wait for output to be generated (one more clock cycle)
        @(posedge clock);
        #1;
        
        // Check output after settling
        if (outValid !== exp_valid) begin
            $fatal(1, "FAIL: outValid mismatch. Expected %0d, got %0d", exp_valid, outValid);
        end
        if (exp_valid && (outSamp !== expected_out)) begin
            $fatal(1, "FAIL: outSamp mismatch. Expected %0d, got %0d", expected_out, outSamp);
        end
    end
endtask

// Task to check inReady
task automatic check_ready(input logic expected);
    begin
        if (inReady !== expected) begin
            $fatal(1, "FAIL: inReady mismatch. Expected %0d, got %0d", expected, inReady);
        end
    end
endtask

// Reference model for IMA ADPCM decoding with 19-bit predictor
task automatic reference_decode(
    input [3:0] code,
    input [18:0] pred_in,
    input [6:0] step_idx_in,
    output [18:0] pred_out,
    output [6:0] step_idx_out,
    output [15:0] pcm_out
);
    integer step_size;
    integer diff;
    integer pred;
    integer step_idx;
    integer temp;
    
    step_size = STEP_TABLE[step_idx_in];
    pred = pred_in;
    step_idx = step_idx_in;
    
    // Dequantization
    diff = step_size >> 3;
    if (code[0]) diff += step_size >> 2;
    if (code[1]) diff += step_size >> 1;
    if (code[2]) diff += step_size;
    if (code[3]) diff = -diff;
    
    // Predictor update with 19-bit signed range
    pred = pred + diff;
    
    // Clamp predictor to 19-bit signed range (-262144 to 262143)
    if (pred > 262143) pred = 262143;
    if (pred < -262144) pred = -262144;
    
    // Step index update
    step_idx = step_idx + INDEX_TABLE[code];
    if (step_idx < 0) step_idx = 0;
    if (step_idx > 88) step_idx = 88;
    
    // Output: truncate to 16-bit signed
    pcm_out = pred[15:0];
    pred_out = pred[18:0];
    step_idx_out = step_idx[6:0];
endtask

// Main test sequence
initial begin
    logic [18:0] ref_pred;
    logic [6:0] ref_step_idx;
    logic [15:0] ref_out;
    logic [18:0] current_pred;
    logic [6:0] current_step_idx;
    logic [3:0] rand_code;
    logic [3:0] test_code;
    
    // Test 1: Reset behavior
    apply_reset();
    check_ready(1);
    
    // Test 2: State load and decode simple sample
    load_state(16'h0000, 7'd0);
    current_pred = 19'sd0;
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
    current_pred = 19'sd4096;
    current_step_idx = 7'd20;
    
    for (int i = 0; i < 16; i++) begin
        reference_decode(i[3:0], current_pred, current_step_idx, ref_pred, ref_step_idx, ref_out);
        send_sample(i[3:0], ref_out, 1);
        current_pred = ref_pred;
        current_step_idx = ref_step_idx;
    end
    
    // Test 4: Extreme values
    load_state(16'h7FFF, 7'd88);
    current_pred = 19'sd32767;
    current_step_idx = 7'd88;
    
    for (int i = 0; i < 16; i++) begin
        reference_decode(i[3:0], current_pred, current_step_idx, ref_pred, ref_step_idx, ref_out);
        send_sample(i[3:0], ref_out, 1);
        current_pred = ref_pred;
        current_step_idx = ref_step_idx;
    end
    
    // Test 5: Negative extreme
    load_state(16'h8000, 7'd0);
    current_pred = -19'sd32768;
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
    @(posedge clock);
    #1;
    if (outValid !== 0) begin
        $fatal(1, "FAIL: outValid should be 0 when inValid is low");
    end
    
    // Test 7: Random sequence
    load_state(16'h1234, 7'd30);
    current_pred = 19'sd4660;
    current_step_idx = 7'd30;
    
    for (int i = 0; i < 50; i++) begin
        rand_code = $urandom & 4'hF;
        reference_decode(rand_code, current_pred, current_step_idx, ref_pred, ref_step_idx, ref_out);
        send_sample(rand_code, ref_out, 1);
        current_pred = ref_pred;
        current_step_idx = ref_step_idx;
    end
    
    // Test 8: Step index boundary conditions
    load_state(16'h0000, 7'd0);
    current_pred = 19'sd0;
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
    current_pred = 19'sd256;
    current_step_idx = 7'd10;
    
    for (int i = 0; i < 20; i++) begin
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
    current_pred = 19'sd65535;
    current_step_idx = 7'd88;
    
    reference_decode(4'b1111, current_pred, current_step_idx, ref_pred, ref_step_idx, ref_out);
    send_sample(4'b1111, ref_out, 1);
    
    // Test 13: State load with minimum values
    load_state(16'h0000, 7'd0);
    current_pred = 19'sd0;
    current_step_idx = 7'd0;
    
    reference_decode(4'b1000, current_pred, current_step_idx, ref_pred, ref_step_idx, ref_out);
    send_sample(4'b1000, ref_out, 1);
    
    // Test 14: Verify inReady is high after reset
    check_ready(1);
    
    // Test 15: Continuous operation with state load in between
    load_state(16'h2000, 7'd40);
    current_pred = 19'sd8192;
    current_step_idx = 7'd40;
    
    for (int i = 0; i < 10; i++) begin
        reference_decode(i[3:0], current_pred, current_step_idx, ref_pred, ref_step_idx, ref_out);
        send_sample(i[3:0], ref_out, 1);
        current_pred = ref_pred;
        current_step_idx = ref_step_idx;
    end
    
    // Reload state mid-stream
    load_state(16'h3000, 7'd50);
    current_pred = 19'sd12288;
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
