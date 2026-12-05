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
    
    // Task to apply reset and check outputs
    task apply_reset_and_check(input logic enable_val);
        // Apply reset
        @(negedge clk);
        rst = 1'b1;
        enable = enable_val;
        opa = 64'h3FF0000000000000;  // 1.0
        opb = 64'h4000000000000000;  // 2.0
        fpu_op = 3'b000;
        
        // Wait for reset to take effect
        @(posedge clk);
        #1;
        
        // Check all outputs are zero
        if (sign !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] sign not cleared during reset (enable=%0b), got %0b", enable_val, sign);
        end
        if (diff_2 !== 56'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] diff_2 not cleared during reset (enable=%0b), got %h", enable_val, diff_2);
        end
        if (exponent_2 !== 11'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] exponent_2 not cleared during reset (enable=%0b), got %h", enable_val, exponent_2);
        end
        
        // Deassert reset
        @(negedge clk);
        rst = 1'b0;
    endtask
    
    // Task to check outputs remain zero after reset deassertion
    task check_outputs_after_reset(input string scenario);
        // Wait a few cycles after reset deassertion
        repeat (3) @(posedge clk);
        #1;
        
        // Check outputs are still zero
        if (sign !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] sign changed after reset deassertion in %s, got %0b", scenario, sign);
        end
        if (diff_2 !== 56'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] diff_2 changed after reset deassertion in %s, got %h", scenario, diff_2);
        end
        if (exponent_2 !== 11'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] exponent_2 changed after reset deassertion in %s, got %h", scenario, exponent_2);
        end
    endtask
    
    // Task to verify reset during active operation
    task check_reset_during_operation();
        // Start an operation
        @(negedge clk);
        enable = 1'b1;
        opa = 64'h4008000000000000;  // 3.0
        opb = 64'h4010000000000000;  // 4.0
        fpu_op = 3'b000;
        
        // Let it process for a few cycles
        repeat (3) @(posedge clk);
        
        // Assert reset mid-operation
        @(negedge clk);
        rst = 1'b1;
        @(posedge clk);
        #1;
        
        // Check outputs are cleared
        if (sign !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] sign not cleared during mid-operation reset, got %0b", sign);
        end
        if (diff_2 !== 56'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] diff_2 not cleared during mid-operation reset, got %h", diff_2);
        end
        if (exponent_2 !== 11'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] exponent_2 not cleared during mid-operation reset, got %h", exponent_2);
        end
        
        // Deassert reset
        @(negedge clk);
        rst = 1'b0;
        
        // Verify outputs remain zero after reset deassertion
        check_outputs_after_reset("mid_operation_reset");
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        rst = 1'b0;
        enable = 1'b0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b000;
        
        // Wait for initial stabilization
        #20;
        
        // Scenario 1: reset_asserted (enable=0)
        $display("Testing reset_asserted scenario (enable=0)");
        apply_reset_and_check(1'b0);
        check_outputs_after_reset("reset_asserted");
        
        // Scenario 2: reset_asserted_with_enable (enable=1)
        $display("Testing reset_asserted_with_enable scenario (enable=1)");
        apply_reset_and_check(1'b1);
        check_outputs_after_reset("reset_asserted_with_enable");
        
        // Additional check: Reset during active operation
        $display("Testing reset during active operation");
        check_reset_during_operation();
        
        // All tests passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_RESET] Testbench timeout");
    end

endmodule
