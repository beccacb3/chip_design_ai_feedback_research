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
        // After reset, inReady should be high (ready to accept data)
        check_ready(1);
        // outValid should be low
        if (outValid !== 0) begin
            $fatal(1, "FAIL: outValid should be 0 after reset");
        end
    end
endtask

// Task to verify state loading
task check_state_load();
    begin
        // Load known state
        load_state(16'h1000, 7'd10);
        
        // Send a sample and verify output matches expected calculation
        // For code 0 with step index 10, step size = 16 (from IMA table)
        // dequant = (2*0+1)*16/2 = 8
        // predictor = 0x1000 + 8 = 0x1008
        send_sample(4'b0000, 16'h1008);
        
        // Check step index update (index 10 + delta 0 = 10)
        // Next sample with code 0 should use step size 16
        send_sample(4'b0000, 16'h1010);
    end
endtask

// Task to test various ADPCM codes
task test_adpcm_codes();
    logic [15:0] pred;
    logic [6:0] step_idx;
    logic [15:0] expected;
    logic [18:0] dequant;
    logic [19:0] pre_pred;
    logic [15:0] step_size;
    logic [4:0] step_delta;
    logic [7:0] pre_step_idx;
    
    // Test with initial state
    load_state(16'h0000, 7'd0);
    
    // Test all 16 codes with step index 0
    for (int i = 0; i < 16; i++) begin
        pred = 16'h0000;
        step_idx = 7'd0;
        step_size = 16'd16; // IMA step table[0]
        
        // Calculate expected dequant
        dequant = (2*i + 1) * step_size / 2;
        if (i & 4'b1000) dequant = -dequant;
        
        // Calculate expected predictor
        pre_pred = pred + dequant;
        if (pre_pred > 16'h7FFF) pre_pred = 16'h7FFF;
        else if (pre_pred < -16'h8000) pre_pred = -16'h8000;
        expected = pre_pred[15:0];
        
        send_sample(i[3:0], expected);
        
        // Update expected state for next iteration
        // Step delta table for IMA
        case (i)
            4'b0000: step_delta = -1;
            4'b0001: step_delta = -1;
            4'b0010: step_delta = -1;
            4'b0011: step_delta = -1;
            4'b0100: step_delta = 2;
            4'b0101: step_delta = 4;
            4'b0110: step_delta = 6;
            4'b0111: step_delta = 8;
            4'b1000: step_delta = -1;
            4'b1001: step_delta = -1;
            4'b1010: step_delta = -1;
            4'b1011: step_delta = -1;
            4'b1100: step_delta = 2;
            4'b1101: step_delta = 4;
            4'b1110: step_delta = 6;
            4'b1111: step_delta = 8;
        endcase
        
        pre_step_idx = step_idx + step_delta;
        if (pre_step_idx < 0) pre_step_idx = 0;
        if (pre_step_idx > 88) pre_step_idx = 88;
        step_idx = pre_step_idx[6:0];
    end
endtask

// Task to test boundary conditions
task test_boundaries();
    // Test with maximum predictor value
    load_state(16'h7FFF, 7'd88);
    send_sample(4'b0111, 16'h7FFF); // Should saturate at max
    
    // Test with minimum predictor value
    load_state(16'h8000, 7'd88);
    send_sample(4'b1111, 16'h8000); // Should saturate at min
    
    // Test with step index boundaries
    load_state(16'h0000, 7'd0);
    send_sample(4'b0000, 16'h0008); // Step index should stay at 0
    
    load_state(16'h0000, 7'd88);
    send_sample(4'b0111, 16'h00B8); // Step index should stay at 88
endtask

// Task to test inValid gating
task test_invalid_gating();
    // Load state
    load_state(16'h1000, 7'd5);
    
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
    send_sample(4'b0000, 16'h1008);
endtask

// Task to test back-to-back samples
task test_back_to_back();
    load_state(16'h0000, 7'd0);
    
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
    
    // Check that we got 5 outputs
    for (int i = 0; i < 5; i++) begin
        wait(outValid == 1);
        #1;
        // Expected values: 8, 16, 24, 32, 40 (step size 16, code 0)
        if (outSamp !== (16'h0008 + i*16'h0008)) begin
            $fatal(1, "FAIL: Back-to-back sample %0d mismatch", i);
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
    send_sample(4'b0010, 16'h1242); // Expected: 0x1234 + (2*2+1)*16/2 = 0x1234 + 0x0E = 0x1242
    
    // Apply reset mid-operation
    apply_reset();
    check_reset_state();
    
    // Verify state after reset
    load_state(16'h0000, 7'd0);
    send_sample(4'b0000, 16'h0008);
    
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
