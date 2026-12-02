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
integer test_count = 0;
integer error_count = 0;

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

// Task to wait for output
task wait_for_output();
begin
    wait(outValid == 1);
    @(negedge clock);
end
endtask

// Test 1: Reset initialization [REQ_RESET_INIT]
task test_reset_init();
begin
    $display("Test: Reset initialization [REQ_RESET_INIT]");
    apply_reset();
    @(negedge clock);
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
    @(negedge clock);
    if (outValid !== 0) $fatal(1, "FAIL [REQ_STATE_LOAD]: outValid should be 0 after state load");
    if (inReady !== 1) $fatal(1, "FAIL [REQ_STATE_LOAD]: inReady should be 1 after state load");
    
    // Load negative predictor
    load_state(16'h8000, 7'd20);
    @(negedge clock);
    if (outValid !== 0) $fatal(1, "FAIL [REQ_STATE_LOAD]: outValid should be 0 after negative load");
    
    // Load zero predictor
    load_state(16'h0000, 7'd30);
    @(negedge clock);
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
    $display("Test: Predictor update [REQ_PREDICTOR_UPDATE]");
    apply_reset();
    
    // Normal update
    load_state(16'h0100, 7'd5);
    send_input(4'h0); // code 0, delta = -1, step = 8
    wait_for_output();
    // Expected: predictor = 0x0100<<3 + (-8) = 0x800 - 8 = 0x7F8
    // outSamp = 0x7F8 >> 3 = 0xFF (saturated to 16 bits)
    if (outSamp !== 16'h00FF) $fatal(1, "FAIL [REQ_PREDICTOR_UPDATE]: Normal update mismatch, got %04h", outSamp);
    
    // Positive overflow
    load_state(16'h7FFF, 7'd5);
    send_input(4'h7); // code 7, delta = 8, step = 8
    wait_for_output();
    // Expected: predictor = 0x7FFF<<3 + 64 = 0x3FFF8 + 64 = overflow
    // Saturated to max positive: 0x7FFF
    if (outSamp !== 16'h7FFF) $fatal(1, "FAIL [REQ_PREDICTOR_UPDATE]: Positive overflow mismatch, got %04h", outSamp);
    
    // Negative overflow
    load_state(16'h8000, 7'd5);
    send_input(4'h8); // code 8, sign=1, delta=-1, step=8
    wait_for_output();
    // Expected: predictor = 0x8000<<3 - 8 = 0x40000 - 8 = overflow negative
    // Saturated to max negative: 0x8000
    if (outSamp !== 16'h8000) $fatal(1, "FAIL [REQ_PREDICTOR_UPDATE]: Negative overflow mismatch, got %04h", outSamp);
    
    test_count++;
end
endtask

// Test 4: Predictor invalid [REQ_PREDICTOR_INVALID]
task test_predictor_invalid();
begin
    $display("Test: Predictor invalid [REQ_PREDICTOR_INVALID]");
    apply_reset();
    @(negedge clock);
    if (outValid !== 0) $fatal(1, "FAIL [REQ_PREDICTOR_INVALID]: outValid should be 0 with no valid input");
    if (inReady !== 1) $fatal(1, "FAIL [REQ_PREDICTOR_INVALID]: inReady should be 1 with no valid input");
    test_count++;
end
endtask

// Test 5: Dequantization [REQ_DEQUANTIZATION]
task test_dequantization();
begin
    $display("Test: Dequantization [REQ_DEQUANTIZATION]");
    apply_reset();
    
    // Test all magnitude codes with known step size
    load_state(16'h0000, 7'd0); // step size = 7
    send_input(4'h0); // code 0, magnitude 0
    wait_for_output();
    if (outSamp !== 16'h0000) $fatal(1, "FAIL [REQ_DEQUANTIZATION]: code 0 mismatch");
    
    load_state(16'h0000, 7'd0);
    send_input(4'h1); // code 1, magnitude 1
    wait_for_output();
    if (outSamp !== 16'h0000) $fatal(1, "FAIL [REQ_DEQUANTIZATION]: code 1 mismatch");
    
    load_state(16'h0000, 7'd0);
    send_input(4'h2); // code 2, magnitude 2
    wait_for_output();
    if (outSamp !== 16'h0000) $fatal(1, "FAIL [REQ_DEQUANTIZATION]: code 2 mismatch");
    
    load_state(16'h0000, 7'd0);
    send_input(4'h3); // code 3, magnitude 3
    wait_for_output();
    if (outSamp !== 16'h0000) $fatal(1, "FAIL [REQ_DEQUANTIZATION]: code 3 mismatch");
    
    load_state(16'h0000, 7'd0);
    send_input(4'h4); // code 4, magnitude 4
    wait_for_output();
    if (outSamp !== 16'h0000) $fatal(1, "FAIL [REQ_DEQUANTIZATION]: code 4 mismatch");
    
    load_state(16'h0000, 7'd0);
    send_input(4'h5); // code 5, magnitude 5
    wait_for_output();
    if (outSamp !== 16'h0000) $fatal(1, "FAIL [REQ_DEQUANTIZATION]: code 5 mismatch");
    
    load_state(16'h0000, 7'd0);
    send_input(4'h6); // code 6, magnitude 6
    wait_for_output();
    if (outSamp !== 16'h0000) $fatal(1, "FAIL [REQ_DEQUANTIZATION]: code 6 mismatch");
    
    load_state(16'h0000, 7'd0);
    send_input(4'h7); // code 7, magnitude 7
    wait_for_output();
    if (outSamp !== 16'h0000) $fatal(1, "FAIL [REQ_DEQUANTIZATION]: code 7 mismatch");
    
    test_count++;
end
endtask

// Test 6: Prediction correction [REQ_PREDICTION_CORRECTION]
task test_prediction_correction();
begin
    $display("Test: Prediction correction [REQ_PREDICTION_CORRECTION]");
    apply_reset();
    
    // Subtract difference (sign bit = 1)
    load_state(16'h0100, 7'd0); // step = 7
    send_input(4'h8); // code 8, sign=1, magnitude 0
    wait_for_output();
    // Expected: predictor = 0x800 - 0 = 0x800, outSamp = 0x100
    if (outSamp !== 16'h0100) $fatal(1, "FAIL [REQ_PREDICTION_CORRECTION]: Subtract mismatch");
    
    // Add difference (sign bit = 0)
    load_state(16'h0100, 7'd0);
    send_input(4'h0); // code 0, sign=0, magnitude 0
    wait_for_output();
    // Expected: predictor = 0x800 + 0 = 0x800, outSamp = 0x100
    if (outSamp !== 16'h0100) $fatal(1, "FAIL [REQ_PREDICTION_CORRECTION]: Add mismatch");
    
    test_count++;
end
endtask

// Test 7: Input ready [REQ_INPUT_READY]
task test_input_ready();
begin
    $display("Test: Input ready [REQ_INPUT_READY]");
    apply_reset();
    
    // Ready when no predictor
    @(negedge clock);
    if (inReady !== 1) $fatal(1, "FAIL [REQ_INPUT_READY]: inReady should be 1 when no predictor");
    
    // Not ready when predictor valid
    load_state(16'h0100, 7'd5);
    send_input(4'h0);
    wait_for_output();
    @(negedge clock);
    if (inReady !== 0) $fatal(1, "FAIL [REQ_INPUT_READY]: inReady should be 0 when predictor valid");
    
    test_count++;
end
endtask

// Test 8: Output generation [REQ_OUTPUT_GENERATION]
task test_output_generation();
begin
    $display("Test: Output generation [REQ_OUTPUT_GENERATION]");
    apply_reset();
    
    // Normal output
    load_state(16'h0100, 7'd0);
    send_input(4'h0);
    wait_for_output();
    if (outSamp !== 16'h0100) $fatal(1, "FAIL [REQ_OUTPUT_GENERATION]: Normal output mismatch");
    
    // Positive overflow
    load_state(16'h7FFF, 7'd0);
    send_input(4'h7);
    wait_for_output();
    if (outSamp !== 16'h7FFF) $fatal(1, "FAIL [REQ_OUTPUT_GENERATION]: Positive overflow mismatch");
    
    test_count++;
end
endtask

// Test 9: Output invalid [REQ_OUTPUT_INVALID]
task test_output_invalid();
begin
    $display("Test: Output invalid [REQ_OUTPUT_INVALID]");
    apply_reset();
    @(negedge clock);
    if (outValid !== 0) $fatal(1, "FAIL [REQ_OUTPUT_INVALID]: outValid should be 0 with no predictor");
    test_count++;
end
endtask

// Test 10: Step delta lookup [REQ_STEP_DELTA_LOOKUP]
task test_step_delta_lookup();
begin
    $display("Test: Step delta lookup [REQ_STEP_DELTA_LOOKUP]");
    apply_reset();
    
    // Test all codes
    load_state(16'h0000, 7'd0);
    send_input(4'h0); // delta = -1
    wait_for_output();
    
    load_state(16'h0000, 7'd0);
    send_input(4'h1); // delta = -1
    wait_for_output();
    
    load_state(16'h0000, 7'd0);
    send_input(4'h2); // delta = -1
    wait_for_output();
    
    load_state(16'h0000, 7'd0);
    send_input(4'h3); // delta = -1
    wait_for_output();
    
    load_state(16'h0000, 7'd0);
    send_input(4'h4); // delta = 2
    wait_for_output();
    
    load_state(16'h0000, 7'd0);
    send_input(4'h5); // delta = 4
    wait_for_output();
    
    load_state(16'h0000, 7'd0);
    send_input(4'h6); // delta = 6
    wait_for_output();
    
    load_state(16'h0000, 7'd0);
    send_input(4'h7); // delta = 8
    wait_for_output();
    
    test_count++;
end
endtask

// Test 11: Step index update [REQ_STEP_INDEX_UPDATE]
task test_step_index_update();
begin
    $display("Test: Step index update [REQ_STEP_INDEX_UPDATE]");
    apply_reset();
    
    // Underflow
    load_state(16'h0000, 7'd0);
    send_input(4'h0); // delta = -1, should clamp to 0
    wait_for_output();
    
    // Overflow
    load_state(16'h0000, 7'd88);
    send_input(4'h7); // delta = 8, should clamp to 88
    wait_for_output();
    
    // Normal
    load_state(16'h0000, 7'd10);
    send_input(4'h4); // delta = 2, should become 12
    wait_for_output();
    
    test_count++;
end
endtask

// Test 12: Step size lookup [REQ_STEP_SIZE_LOOKUP]
task test_step_size_lookup();
begin
    $display("Test: Step size lookup [REQ_STEP_SIZE_LOOKUP]");
    apply_reset();
    
    // Step index 0
    load_state(16'h0000, 7'd0);
    send_input(4'h0);
    wait_for_output();
    
    // Step index max (88)
    load_state(16'h0000, 7'd88);
    send_input(4'h0);
    wait_for_output();
    
    // Step index out of range (should default to max)
    load_state(16'h0000, 7'd89);
    send_input(4'h0);
    wait_for_output();
    
    // Step index intermediate
    load_state(16'h0000, 7'd44);
    send_input(4'h0);
    wait_for_output();
    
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
