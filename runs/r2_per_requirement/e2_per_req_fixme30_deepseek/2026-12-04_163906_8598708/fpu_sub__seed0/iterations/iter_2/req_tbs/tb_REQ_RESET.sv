`timescale 1ns/1ps

module tb_REQ_RESET;
    // DUT interface signals
    logic clk;
    logic rst;
    logic enable;
    logic [63:0] opa;
    logic [63:0] opb;
    logic [2:0] fpu_op;
    logic sign;
    logic [55:0] diff_2;
    logic [10:0] exponent_2;
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
    // DUT instantiation
    fpu_sub dut (
        .clk(clk),
        .rst(rst),
        .enable(enable),
        .opa(opa),
        .opb(opb),
        .fpu_op(fpu_op),
        .sign(sign),
        .diff_2(diff_2),
        .exponent_2(exponent_2)
    );
    
    // Task to check outputs are zero during reset
    task check_outputs_zero(input string scenario);
        if (sign !== 0) 
            $fatal(1, "FAIL: [REQ_RESET] sign not cleared during reset in %s", scenario);
        if (diff_2 !== 56'h0) 
            $fatal(1, "FAIL: [REQ_RESET] diff_2 not cleared during reset in %s", scenario);
        if (exponent_2 !== 11'h0) 
            $fatal(1, "FAIL: [REQ_RESET] exponent_2 not cleared during reset in %s", scenario);
    endtask
    
    // Task to apply reset and verify outputs are zero
    task apply_reset_and_check(input logic with_enable, input string scenario);
        // Apply reset
        rst = 1;
        enable = with_enable;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        fpu_op = 3'b000;
        
        // Wait for reset to take effect
        @(posedge clk);
        #1; // Sample after clock edge
        
        // Check all outputs are zero during reset
        check_outputs_zero(scenario);
        
        // Deassert reset
        rst = 0;
        @(posedge clk);
        #1;
    endtask
    
    // Task to check outputs remain zero after reset deassertion with enable=0
    task check_outputs_stay_zero_disabled(input string scenario);
        if (sign !== 0) 
            $fatal(1, "FAIL: [REQ_RESET] sign changed after reset deassertion with enable=0 in %s", scenario);
        if (diff_2 !== 56'h0) 
            $fatal(1, "FAIL: [REQ_RESET] diff_2 changed after reset deassertion with enable=0 in %s", scenario);
        if (exponent_2 !== 11'h0) 
            $fatal(1, "FAIL: [REQ_RESET] exponent_2 changed after reset deassertion with enable=0 in %s", scenario);
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        rst = 0;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b000;
        
        // Wait for initial stabilization
        #10;
        
        // Scenario 1: reset_asserted (enable=0)
        apply_reset_and_check(0, "reset_asserted");
        
        // After reset deassertion with enable=0, outputs should stay zero
        check_outputs_stay_zero_disabled("reset_asserted");
        
        // Scenario 2: reset_asserted_with_enable (enable=1)
        apply_reset_and_check(1, "reset_asserted_with_enable");
        
        // After reset deassertion with enable=1, outputs may change as module processes
        // We don't check for zero here since module is enabled and will compute
        
        // Additional check: reset with different operand values
        rst = 1;
        enable = 1;
        opa = 64'hBFF0000000000000; // -1.0
        opb = 64'h7FF0000000000000; // Infinity
        fpu_op = 3'b101;
        
        @(posedge clk);
        #1;
        
        // Check outputs are zero during reset with different operands
        check_outputs_zero("different_operands");
        
        rst = 0;
        @(posedge clk);
        #1;
        
        // After reset deassertion with enable=1, module will process inputs
        // We don't check for zero here since module is enabled
        
        // All checks passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_RESET] Testbench timeout");
    end

endmodule
