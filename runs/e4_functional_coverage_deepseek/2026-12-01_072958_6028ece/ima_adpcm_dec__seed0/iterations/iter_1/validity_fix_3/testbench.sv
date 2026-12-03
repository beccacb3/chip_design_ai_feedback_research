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
    inPCM = 4'b0;
    inValid = 0;
    inPredictSamp = 16'b0;
    inStepIndex = 7'b0;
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
    inPCM = 4'b0;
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
    @(posedge clock);  // DUT samples input
    @(negedge clock);
    inValid = 0;
end
endtask

// Task to wait for output valid with proper pipeline timing
task wait_for_output();
begin
    int timeout_count = 0;
    // Wait for predictor update (first posedge)
    @(posedge clock);
    // Wait for output generation (second posedge)
    @(posedge clock);
    // Wait for outValid to be asserted
    while (outValid !== 1 && timeout_count < 10) begin
        @(posedge clock);
        timeout_count++;
    end
    @(negedge clock); // Sample after output settles
end
endtask

// Task to check reset behavior
task check_reset();
begin
    apply_reset();
    @(negedge clock);
    if (outSamp !== 16'b0) begin
        $fatal(1, "[REQ_RESET_INIT] FAIL: outSamp not cleared on reset");
    end
    if (outValid !== 0) begin
        $fatal(1, "[REQ_RESET_INIT] FAIL: outValid not cleared on reset");
    end
    if (inReady !== 1) begin
        $fatal(1, "[REQ_RESET_INIT] FAIL: inReady not asserted after reset");
    end
    test_count++;
end
endtask

// Task to check state load
task check_state_load();
begin
    // Test positive predictor
    apply_reset();
    load_state(16'h1234, 7'd10);
    @(negedge clock);
    if (outValid !== 0) begin
        $fatal(1, "[REQ_STATE_LOAD] FAIL: outValid not cleared after state load");
    end
    if (inReady !== 1) begin
        $fatal(1, "[REQ_STATE_LOAD] FAIL: inReady not asserted after state load");
    end
    test_count++;
    
    // Test negative predictor
    apply_reset();
    load_state(16'h8000, 7'd20);
    @(negedge clock);
    if (outValid !== 0) begin
        $fatal(1, "[REQ_STATE_LOAD] FAIL: outValid not cleared after negative state load");
    end
    test_count++;
    
    // Test zero predictor
    apply_reset();
    load_state(16'h0000, 7'd0);
    @(negedge clock);
    if (outValid !== 0) begin
        $fatal(1, "[REQ_STATE_LOAD] FAIL: outValid not cleared after zero state load");
    end
    test_count++;
    
    // Test load priority over valid
    apply_reset();
    @(negedge clock);
    inStateLoad = 1;
    inPredictSamp = 16'h1000;
    inStepIndex = 7'd5;
    inValid = 1;
    inPCM = 4'b0111;
    @(negedge clock);
    inStateLoad = 0;
    inValid = 0;
    @(negedge clock);
    if (outValid !== 0) begin
        $fatal(1, "[REQ_STATE_LOAD] FAIL: state load priority over valid not working");
    end
    test_count++;
end
endtask

// Task to check predictor update
task check_predictor_update();
begin
    // Test normal update
    apply_reset();
    load_state(16'h1000, 7'd10);
    send_input(4'b0000);
    wait_for_output();
    if (outValid !== 1) begin
        $fatal(1, "[REQ_PREDICTOR_UPDATE] FAIL: outValid not set after valid input");
    end
    test_count++;
    
    // Test positive overflow
    apply_reset();
    load_state(16'h7FFF, 7'd88);
    send_input(4'b0111);
    wait_for_output();
    if (outSamp !== 16'h7FFF) begin
        $fatal(1, "[REQ_PREDICTOR_UPDATE] FAIL: positive overflow not saturated");
    end
    test_count++;
    
    // Test negative overflow
    apply_reset();
    load_state(16'h8000, 7'd88);
    send_input(4'b1111);
    wait_for_output();
    if (outSamp !== 16'h8000) begin
        $fatal(1, "[REQ_PREDICTOR_UPDATE] FAIL: negative overflow not saturated");
    end
    test_count++;
end
endtask

// Task to check predictor invalid
task check_predictor_invalid();
begin
    apply_reset();
    @(negedge clock);
    if (outValid !== 0) begin
        $fatal(1, "[REQ_PREDICTOR_INVALID] FAIL: outValid not cleared with no input");
    end
    test_count++;
end
endtask

// Task to check dequantization
task check_dequantization();
begin
    int i;
    
    apply_reset();
    load_state(16'h0000, 7'd10);
    
    // Test all magnitude codes
    for (i = 0; i < 8; i++) begin
        send_input({1'b0, i[2:0]});
        wait_for_output();
        if (outValid !== 1) begin
            $fatal(1, "[REQ_DEQUANTIZATION] FAIL: no output for code %0d", i);
        end
        test_count++;
    end
end
endtask

// Task to check prediction correction
task check_prediction_correction();
begin
    // Test subtract (sign bit = 1)
    apply_reset();
    load_state(16'h1000, 7'd10);
    send_input(4'b1000);
    wait_for_output();
    if (outValid !== 1) begin
        $fatal(1, "[REQ_PREDICTION_CORRECTION] FAIL: no output for subtract");
    end
    test_count++;
    
    // Test add (sign bit = 0)
    apply_reset();
    load_state(16'h1000, 7'd10);
    send_input(4'b0000);
    wait_for_output();
    if (outValid !== 1) begin
        $fatal(1, "[REQ_PREDICTION_CORRECTION] FAIL: no output for add");
    end
    test_count++;
end
endtask

// Task to check input ready
task check_input_ready();
begin
    apply_reset();
    @(negedge clock);
    if (inReady !== 1) begin
        $fatal(1, "[REQ_INPUT_READY] FAIL: inReady not asserted when no predictor");
    end
    test_count++;
    
    // After valid input, inReady should be deasserted
    send_input(4'b0000);
    @(negedge clock);
    if (inReady !== 0) begin
        $fatal(1, "[REQ_INPUT_READY] FAIL: inReady not deasserted when predictor valid");
    end
    test_count++;
end
endtask

// Task to check output generation
task check_output_generation();
begin
    // Test normal output
    apply_reset();
    load_state(16'h1000, 7'd10);
    send_input(4'b0000);
    wait_for_output();
    if (outValid !== 1) begin
        $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: outValid not set for normal output");
    end
    test_count++;
    
    // Test positive overflow
    apply_reset();
    load_state(16'h7FFF, 7'd88);
    send_input(4'b0111);
    wait_for_output();
    if (outSamp !== 16'h7FFF) begin
        $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: positive overflow not saturated");
    end
    test_count++;
end
endtask

// Task to check output invalid
task check_output_invalid();
begin
    apply_reset();
    @(negedge clock);
    if (outValid !== 0) begin
        $fatal(1, "[REQ_OUTPUT_INVALID] FAIL: outValid not cleared with no predictor");
    end
    test_count++;
end
endtask

// Task to check step delta lookup
task check_step_delta();
begin
    int i;
    
    apply_reset();
    load_state(16'h0000, 7'd10);
    
    for (i = 0; i < 8; i++) begin
        send_input({1'b0, i[2:0]});
        wait_for_output();
        if (outValid !== 1) begin
            $fatal(1, "[REQ_STEP_DELTA_LOOKUP] FAIL: no output for code %0d", i);
        end
        test_count++;
    end
end
endtask

// Task to check step index update
task check_step_index_update();
begin
    // Test underflow
    apply_reset();
    load_state(16'h0000, 7'd0);
    send_input(4'b0000);
    wait_for_output();
    if (outValid !== 1) begin
        $fatal(1, "[REQ_STEP_INDEX_UPDATE] FAIL: no output for underflow test");
    end
    test_count++;
    
    // Test overflow
    apply_reset();
    load_state(16'h0000, 7'd88);
    send_input(4'b0111);
    wait_for_output();
    if (outValid !== 1) begin
        $fatal(1, "[REQ_STEP_INDEX_UPDATE] FAIL: no output for overflow test");
    end
    test_count++;
    
    // Test normal
    apply_reset();
    load_state(16'h0000, 7'd10);
    send_input(4'b0100);
    wait_for_output();
    if (outValid !== 1) begin
        $fatal(1, "[REQ_STEP_INDEX_UPDATE] FAIL: no output for normal test");
    end
    test_count++;
end
endtask

// Task to check step size lookup
task check_step_size_lookup();
begin
    // Test index 0
    apply_reset();
    load_state(16'h0000, 7'd0);
    send_input(4'b0000);
    wait_for_output();
    if (outValid !== 1) begin
        $fatal(1, "[REQ_STEP_SIZE_LOOKUP] FAIL: no output for index 0");
    end
    test_count++;
    
    // Test max index
    apply_reset();
    load_state(16'h0000, 7'd88);
    send_input(4'b0000);
    wait_for_output();
    if (outValid !== 1) begin
        $fatal(1, "[REQ_STEP_SIZE_LOOKUP] FAIL: no output for max index");
    end
    test_count++;
    
    // Test intermediate index
    apply_reset();
    load_state(16'h0000, 7'd44);
    send_input(4'b0000);
    wait_for_output();
    if (outValid !== 1) begin
        $fatal(1, "[REQ_STEP_SIZE_LOOKUP] FAIL: no output for intermediate index");
    end
    test_count++;
end
endtask

// Main test sequence
initial begin
    // Initialize signals
    reset = 0;
    inPCM = 4'b0;
    inValid = 0;
    inPredictSamp = 16'b0;
    inStepIndex = 7'b0;
    inStateLoad = 0;
    
    // Wait for reset
    @(negedge clock);
    
    // Run all tests
    check_reset();
    check_state_load();
    check_predictor_update();
    check_predictor_invalid();
    check_dequantization();
    check_prediction_correction();
    check_input_ready();
    check_output_generation();
    check_output_invalid();
    check_step_delta();
    check_step_index_update();
    check_step_size_lookup();
    
    // Report results
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
