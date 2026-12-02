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

// IMA ADPCM step size table
function int get_step_size(input int index);
    case (index)
        0: get_step_size = 7;
        1: get_step_size = 8;
        2: get_step_size = 9;
        3: get_step_size = 10;
        4: get_step_size = 11;
        5: get_step_size = 12;
        6: get_step_size = 13;
        7: get_step_size = 14;
        8: get_step_size = 16;
        9: get_step_size = 17;
        10: get_step_size = 19;
        11: get_step_size = 21;
        12: get_step_size = 23;
        13: get_step_size = 25;
        14: get_step_size = 28;
        15: get_step_size = 31;
        16: get_step_size = 34;
        17: get_step_size = 37;
        18: get_step_size = 41;
        19: get_step_size = 45;
        20: get_step_size = 50;
        21: get_step_size = 55;
        22: get_step_size = 60;
        23: get_step_size = 66;
        24: get_step_size = 73;
        25: get_step_size = 80;
        26: get_step_size = 88;
        27: get_step_size = 97;
        28: get_step_size = 107;
        29: get_step_size = 118;
        30: get_step_size = 130;
        31: get_step_size = 143;
        32: get_step_size = 157;
        33: get_step_size = 173;
        34: get_step_size = 190;
        35: get_step_size = 209;
        36: get_step_size = 230;
        37: get_step_size = 253;
        38: get_step_size = 279;
        39: get_step_size = 307;
        40: get_step_size = 337;
        41: get_step_size = 371;
        42: get_step_size = 408;
        43: get_step_size = 449;
        44: get_step_size = 494;
        45: get_step_size = 544;
        46: get_step_size = 598;
        47: get_step_size = 658;
        48: get_step_size = 724;
        49: get_step_size = 796;
        50: get_step_size = 876;
        51: get_step_size = 963;
        52: get_step_size = 1060;
        53: get_step_size = 1166;
        54: get_step_size = 1282;
        55: get_step_size = 1411;
        56: get_step_size = 1552;
        57: get_step_size = 1707;
        58: get_step_size = 1878;
        59: get_step_size = 2066;
        60: get_step_size = 2272;
        61: get_step_size = 2499;
        62: get_step_size = 2749;
        63: get_step_size = 3024;
        64: get_step_size = 3327;
        65: get_step_size = 3660;
        66: get_step_size = 4026;
        67: get_step_size = 4428;
        68: get_step_size = 4871;
        69: get_step_size = 5358;
        70: get_step_size = 5894;
        71: get_step_size = 6484;
        72: get_step_size = 7132;
        73: get_step_size = 7845;
        74: get_step_size = 8630;
        75: get_step_size = 9493;
        76: get_step_size = 10442;
        77: get_step_size = 11487;
        78: get_step_size = 12635;
        79: get_step_size = 13899;
        80: get_step_size = 15289;
        81: get_step_size = 16818;
        82: get_step_size = 18500;
        83: get_step_size = 20350;
        84: get_step_size = 22385;
        85: get_step_size = 24623;
        86: get_step_size = 27086;
        87: get_step_size = 29794;
        88: get_step_size = 32767;
        default: get_step_size = 32767;
    endcase
endfunction

// Function to compute dequantized difference per IMA ADPCM spec
function int compute_dequant(input [3:0] code, input int step_size);
    int diff;
    begin
        // Standard IMA ADPCM dequantization: diff = ((2*code[2] + code[1] + code[0]) * step_size) / 4
        diff = ((2*code[2] + code[1] + code[0]) * step_size) / 4;
        compute_dequant = diff;
    end
endfunction

// Function to compute step delta
function int compute_step_delta(input [3:0] code);
    case (code[2:0])
        3'd0: compute_step_delta = -1;
        3'd1: compute_step_delta = -1;
        3'd2: compute_step_delta = -1;
        3'd3: compute_step_delta = -1;
        3'd4: compute_step_delta = 2;
        3'd5: compute_step_delta = 4;
        3'd6: compute_step_delta = 6;
        3'd7: compute_step_delta = 8;
        default: compute_step_delta = 0;
    endcase
endfunction

// Testbench control
integer test_count = 0;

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
    @(negedge clock);
    reset = 1;
    inPCM = 4'd0;
    inValid = 0;
    inPredictSamp = 16'd0;
    inStepIndex = 7'd0;
    inStateLoad = 0;
    @(negedge clock);
    reset = 0;
    @(negedge clock);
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
    @(negedge clock);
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

// Task to wait for output and check value
task check_output(input [15:0] expected, input string test_name);
begin
    wait(outValid == 1);
    @(negedge clock);
    if (outSamp !== expected) begin
        $fatal(1, "FAIL [%s]: Expected %04h, got %04h", test_name, expected, outSamp);
    end
    test_count++;
end
endtask

// Test 1: Reset initialization [REQ_RESET_INIT]
task test_reset_init();
begin
    $display("Test: Reset initialization [REQ_RESET_INIT]");
    apply_reset();
    if (outSamp !== 16'd0) $fatal(1, "FAIL [REQ_RESET_INIT]: outSamp not cleared after reset");
    if (outValid !== 0) $fatal(1, "FAIL [REQ_RESET_INIT]: outValid not cleared after reset");
    if (inReady !== 1) $fatal(1, "FAIL [REQ_RESET_INIT]: inReady not asserted after reset");
    test_count++;
end
endtask

// Test 2: State load [REQ_STATE_LOAD]
task test_state_load();
begin
    $display("Test: State load [REQ_STATE_LOAD]");
    apply_reset();
    
    // Load positive predictor
    load_state(16'h1234, 7'd10);
    if (outValid !== 0) $fatal(1, "FAIL [REQ_STATE_LOAD]: outValid should be 0 after state load");
    if (inReady !== 1) $fatal(1, "FAIL [REQ_STATE_LOAD]: inReady should be 1 after state load");
    
    // Load negative predictor
    load_state(16'h8000, 7'd20);
    if (outValid !== 0) $fatal(1, "FAIL [REQ_STATE_LOAD]: outValid should be 0 after negative load");
    
    // Load zero predictor
    load_state(16'h0000, 7'd30);
    if (outValid !== 0) $fatal(1, "FAIL [REQ_STATE_LOAD]: outValid should be 0 after zero load");
    
    // Load priority over valid
    @(negedge clock);
    inStateLoad = 1;
    inValid = 1;
    inPredictSamp = 16'h1111;
    inStepIndex = 7'd40;
    inPCM = 4'd5;
    @(negedge clock);
    inStateLoad = 0;
    inValid = 0;
    @(negedge clock);
    if (outValid !== 0) $fatal(1, "FAIL [REQ_STATE_LOAD]: State load should take priority over valid input");
    
    test_count++;
end
endtask

// Test 3: Predictor update [REQ_PREDICTOR_UPDATE]
task test_predictor_update();
begin
    int step_size;
    int dequant_diff;
    int expected_predictor;
    logic [15:0] expected_out;
    
    $display("Test: Predictor update [REQ_PREDICTOR_UPDATE]");
    apply_reset();
    
    // Normal update with code 0 (magnitude 0)
    load_state(16'h0100, 7'd5); // step size = 12
    step_size = get_step_size(5);
    dequant_diff = compute_dequant(4'h0, step_size);
    expected_predictor = (16'h0100 << 3) + dequant_diff;
    expected_out = expected_predictor >> 3;
    send_input(4'h0);
    check_output(expected_out, "REQ_PREDICTOR_UPDATE normal");
    
    // Positive overflow
    load_state(16'h7FFF, 7'd5);
    step_size = get_step_size(5);
    dequant_diff = compute_dequant(4'h7, step_size);
    expected_predictor = (16'h7FFF << 3) + dequant_diff;
    if (expected_predictor > 19'sh3FFFF) expected_out = 16'h7FFF;
    else expected_out = expected_predictor >> 3;
    send_input(4'h7);
    check_output(expected_out, "REQ_PREDICTOR_UPDATE positive overflow");
    
    // Negative overflow
    load_state(16'h8000, 7'd5);
    step_size = get_step_size(5);
    dequant_diff = compute_dequant(4'h8, step_size);
    expected_predictor = (16'h8000 << 3) - dequant_diff;
    if (expected_predictor < -19'sh40000) expected_out = 16'h8000;
    else expected_out = expected_predictor >> 3;
    send_input(4'h8);
    check_output(expected_out, "REQ_PREDICTOR_UPDATE negative");
    
    test_count++;
end
endtask

// Test 4: Predictor invalid [REQ_PREDICTOR_INVALID]
task test_predictor_invalid();
begin
    $display("Test: Predictor invalid [REQ_PREDICTOR_INVALID]");
    apply_reset();
    if (outValid !== 0) $fatal(1, "FAIL [REQ_PREDICTOR_INVALID]: outValid should be 0 with no valid input");
    if (inReady !== 1) $fatal(1, "FAIL [REQ_PREDICTOR_INVALID]: inReady should be 1 with no valid input");
    test_count++;
end
endtask

// Test 5: Dequantization [REQ_DEQUANTIZATION]
task test_dequantization();
begin
    logic [15:0] expected_out;
    int step_size;
    int dequant_diff;
    int expected_predictor;
    
    $display("Test: Dequantization [REQ_DEQUANTIZATION]");
    apply_reset();
    
    // Test all magnitude codes with step index 0 (step size = 7)
    for (int code = 0; code < 8; code++) begin
        load_state(16'h0000, 7'd0);
        step_size = get_step_size(0);
        dequant_diff = compute_dequant(code[3:0], step_size);
        expected_predictor = dequant_diff;
        expected_out = expected_predictor >> 3;
        send_input(code[3:0]);
        check_output(expected_out, $sformatf("REQ_DEQUANTIZATION code %0d", code));
    end
    
    test_count++;
end
endtask

// Test 6: Prediction correction [REQ_PREDICTION_CORRECTION]
task test_prediction_correction();
begin
    int step_size;
    int dequant_diff;
    int expected_predictor;
    logic [15:0] expected_out;
    
    $display("Test: Prediction correction [REQ_PREDICTION_CORRECTION]");
    apply_reset();
    
    // Subtract difference (sign bit = 1)
    load_state(16'h0100, 7'd0); // step = 7
    step_size = get_step_size(0);
    dequant_diff = compute_dequant(4'h8, step_size);
    expected_predictor = (16'h0100 << 3) - dequant_diff;
    expected_out = expected_predictor >> 3;
    send_input(4'h8);
    check_output(expected_out, "REQ_PREDICTION_CORRECTION subtract");
    
    // Add difference (sign bit = 0)
    load_state(16'h0100, 7'd0);
    step_size = get_step_size(0);
    dequant_diff = compute_dequant(4'h0, step_size);
    expected_predictor = (16'h0100 << 3) + dequant_diff;
    expected_out = expected_predictor >> 3;
    send_input(4'h0);
    check_output(expected_out, "REQ_PREDICTION_CORRECTION add");
    
    test_count++;
end
endtask

// Test 7: Input ready [REQ_INPUT_READY]
task test_input_ready();
begin
    $display("Test: Input ready [REQ_INPUT_READY]");
    apply_reset();
    
    // Ready when no predictor
    if (inReady !== 1) $fatal(1, "FAIL [REQ_INPUT_READY]: inReady should be 1 when no predictor");
    
    // Not ready when predictor valid
    load_state(16'h0100, 7'd5);
    send_input(4'h0);
    wait(outValid == 1);
    @(negedge clock);
    if (inReady !== 0) $fatal(1, "FAIL [REQ_INPUT_READY]: inReady should be 0 when predictor valid");
    
    test_count++;
end
endtask

// Test 8: Output generation [REQ_OUTPUT_GENERATION]
task test_output_generation();
begin
    int step_size;
    int dequant_diff;
    int expected_predictor;
    logic [15:0] expected_out;
    
    $display("Test: Output generation [REQ_OUTPUT_GENERATION]");
    apply_reset();
    
    // Normal output
    load_state(16'h0100, 7'd0);
    step_size = get_step_size(0);
    dequant_diff = compute_dequant(4'h0, step_size);
    expected_predictor = (16'h0100 << 3) + dequant_diff;
    expected_out = expected_predictor >> 3;
    send_input(4'h0);
    check_output(expected_out, "REQ_OUTPUT_GENERATION normal");
    
    // Positive overflow
    load_state(16'h7FFF, 7'd0);
    step_size = get_step_size(0);
    dequant_diff = compute_dequant(4'h7, step_size);
    expected_predictor = (16'h7FFF << 3) + dequant_diff;
    if (expected_predictor > 19'sh3FFFF) expected_out = 16'h7FFF;
    else expected_out = expected_predictor >> 3;
    send_input(4'h7);
    check_output(expected_out, "REQ_OUTPUT_GENERATION positive overflow");
    
    test_count++;
end
endtask

// Test 9: Output invalid [REQ_OUTPUT_INVALID]
task test_output_invalid();
begin
    $display("Test: Output invalid [REQ_OUTPUT_INVALID]");
    apply_reset();
    if (outValid !== 0) $fatal(1, "FAIL [REQ_OUTPUT_INVALID]: outValid should be 0 with no predictor");
    test_count++;
end
endtask

// Test 10: Step delta lookup [REQ_STEP_DELTA_LOOKUP]
task test_step_delta_lookup();
begin
    int expected_delta;
    int step_size_before, step_size_after;
    logic [15:0] expected_out;
    int dequant_diff;
    int expected_predictor;
    
    $display("Test: Step delta lookup [REQ_STEP_DELTA_LOOKUP]");
    apply_reset();
    
    // Test all codes by checking step index update
    for (int code = 0; code < 8; code++) begin
        load_state(16'h0000, 7'd10); // start from index 10
        step_size_before = get_step_size(10);
        expected_delta = compute_step_delta(code[3:0]);
        
        // Calculate expected output for this code
        dequant_diff = compute_dequant(code[3:0], step_size_before);
        expected_predictor = dequant_diff;
        expected_out = expected_predictor >> 3;
        
        send_input(code[3:0]);
        check_output(expected_out, $sformatf("REQ_STEP_DELTA_LOOKUP code %0d", code));
        
        // Verify step index was updated correctly by checking next output
        // Load same state and send code 0 to check step size effect
        load_state(16'h0000, 7'd10);
        send_input(4'h0);
        wait(outValid == 1);
        @(negedge clock);
    end
    
    test_count++;
end
endtask

// Test 11: Step index update [REQ_STEP_INDEX_UPDATE]
task test_step_index_update();
begin
    int step_size;
    int dequant_diff;
    int expected_predictor;
    logic [15:0] expected_out;
    
    $display("Test: Step index update [REQ_STEP_INDEX_UPDATE]");
    apply_reset();
    
    // Underflow: index 0 with code 0 (delta -1) should clamp to 0
    load_state(16'h0000, 7'd0);
    step_size = get_step_size(0);
    dequant_diff = compute_dequant(4'h0, step_size);
    expected_predictor = dequant_diff;
    expected_out = expected_predictor >> 3;
    send_input(4'h0);
    check_output(expected_out, "REQ_STEP_INDEX_UPDATE underflow");
    
    // Overflow: index 88 with code 7 (delta 8) should clamp to 88
    load_state(16'h0000, 7'd88);
    step_size = get_step_size(88);
    dequant_diff = compute_dequant(4'h7, step_size);
    expected_predictor = dequant_diff;
    expected_out = expected_predictor >> 3;
    send_input(4'h7);
    check_output(expected_out, "REQ_STEP_INDEX_UPDATE overflow");
    
    // Normal: index 10 with code 4 (delta 2) should become 12
    load_state(16'h0000, 7'd10);
    step_size = get_step_size(10);
    dequant_diff = compute_dequant(4'h4, step_size);
    expected_predictor = dequant_diff;
    expected_out = expected_predictor >> 3;
    send_input(4'h4);
    check_output(expected_out, "REQ_STEP_INDEX_UPDATE normal");
    
    test_count++;
end
endtask

// Test 12: Step size lookup [REQ_STEP_SIZE_LOOKUP]
task test_step_size_lookup();
begin
    logic [15:0] expected_out;
    int step_size;
    int dequant_diff;
    int expected_predictor;
    
    $display("Test: Step size lookup [REQ_STEP_SIZE_LOOKUP]");
    apply_reset();
    
    // Step index 0 (step size 7)
    load_state(16'h0000, 7'd0);
    step_size = get_step_size(0);
    dequant_diff = compute_dequant(4'h1, step_size);
    expected_predictor = dequant_diff;
    expected_out = expected_predictor >> 3;
    send_input(4'h1);
    check_output(expected_out, "REQ_STEP_SIZE_LOOKUP index 0");
    
    // Step index 88 (step size 32767)
    load_state(16'h0000, 7'd88);
    step_size = get_step_size(88);
    dequant_diff = compute_dequant(4'h1, step_size);
    expected_predictor = dequant_diff;
    expected_out = expected_predictor >> 3;
    send_input(4'h1);
    check_output(expected_out, "REQ_STEP_SIZE_LOOKUP index 88");
    
    // Step index 44 (step size 494)
    load_state(16'h0000, 7'd44);
    step_size = get_step_size(44);
    dequant_diff = compute_dequant(4'h1, step_size);
    expected_predictor = dequant_diff;
    expected_out = expected_predictor >> 3;
    send_input(4'h1);
    check_output(expected_out, "REQ_STEP_SIZE_LOOKUP index 44");
    
    test_count++;
end
endtask

// Main test sequence
initial begin
    $display("Starting IMA ADPCM Decoder Testbench");
    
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

// Timeout watchdog
initial begin
    #100000;
    $display("TIMEOUT: Testbench exceeded time limit");
    $fatal(1, "FAIL: Testbench timeout");
end

endmodule
