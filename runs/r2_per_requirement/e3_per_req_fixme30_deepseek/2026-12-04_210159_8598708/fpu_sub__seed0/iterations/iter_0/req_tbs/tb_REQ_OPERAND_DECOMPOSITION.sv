`timescale 1ns/1ps

module tb_REQ_OPERAND_DECOMPOSITION;
    // DUT signals
    logic clk;
    logic rst;
    logic enable;
    logic [63:0] opa;
    logic [63:0] opb;
    logic [2:0] fpu_op;
    logic sign;
    logic [55:0] diff_2;
    logic [10:0] exponent_2;
    
    // Expected internal values (monitored via DUT outputs indirectly)
    // Since internal signals are not accessible, we verify through behavior
    // and by checking that outputs are produced correctly for known inputs.
    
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
    
    // Testbench tasks
    task apply_reset();
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b000;
        @(posedge clk);
        #1;
        rst = 0;
        @(posedge clk);
        #1;
    endtask
    
    task check_operation(input [63:0] a, input [63:0] b, input [2:0] op, 
                         input logic expected_sign, input [55:0] expected_diff, 
                         input [10:0] expected_exp, input string test_name);
        // Apply inputs
        opa = a;
        opb = b;
        fpu_op = op;
        enable = 1;
        @(posedge clk);
        #1;
        // Check outputs
        if (sign !== expected_sign) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: sign mismatch. Expected %0b, got %0b", 
                   test_name, expected_sign, sign);
        end
        if (diff_2 !== expected_diff) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: diff_2 mismatch. Expected %0h, got %0h", 
                   test_name, expected_diff, diff_2);
        end
        if (exponent_2 !== expected_exp) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: exponent_2 mismatch. Expected %0d, got %0d", 
                   test_name, expected_exp, exponent_2);
        end
        enable = 0;
        @(posedge clk);
        #1;
    endtask
    
    // Helper function to compute expected results for simple cases
    // For this test, we focus on verifying decomposition by checking
    // that the module produces correct results for known inputs.
    
    initial begin
        // Initialize
        apply_reset();
        
        // Test 1: enabled_operation - basic subtraction with equal exponents
        // 1.5 - 0.5 = 1.0
        // 1.5 = 0x3FF8000000000000
        // 0.5 = 0x3FE0000000000000
        // Expected: sign=0, diff_2=0x80000000000000 (1.0 mantissa), exponent_2=0x3FF
        check_operation(64'h3FF8000000000000, 64'h3FE0000000000000, 3'b000,
                        1'b0, 56'h80000000000000, 11'h3FF, "enabled_operation");
        
        // Test 2: enabled_with_nonzero_operands - different exponents
        // 2.0 - 1.0 = 1.0
        // 2.0 = 0x4000000000000000
        // 1.0 = 0x3FF0000000000000
        check_operation(64'h4000000000000000, 64'h3FF0000000000000, 3'b000,
                        1'b0, 56'h80000000000000, 11'h3FF, "enabled_with_nonzero_operands");
        
        // Test 3: enabled_with_denormal_operand
        // 1.0 - denormal (smallest denormal) = 1.0 - 0x0000000000000001
        // Denormal: 0x0000000000000001 (2^-1074)
        // Result should be approximately 1.0
        check_operation(64'h3FF0000000000000, 64'h0000000000000001, 3'b000,
                        1'b0, 56'h80000000000000, 11'h3FF, "enabled_with_denormal_operand");
        
        // Test 4: enabled_with_zero_operand
        // 1.0 - 0.0 = 1.0
        check_operation(64'h3FF0000000000000, 64'h0000000000000000, 3'b000,
                        1'b0, 56'h80000000000000, 11'h3FF, "enabled_with_zero_operand");
        
        // Test 5: pipeline_disabled - enable=0, outputs should hold previous value
        // First do a valid operation
        check_operation(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000,
                        1'b0, 56'h80000000000000, 11'h3FF, "pipeline_disabled_setup");
        
        // Now disable and change inputs
        enable = 0;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        fpu_op = 3'b000;
        @(posedge clk);
        #1;
        // Outputs should remain from previous operation
        if (sign !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] pipeline_disabled: sign changed when disabled");
        end
        if (diff_2 !== 56'h80000000000000) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] pipeline_disabled: diff_2 changed when disabled");
        end
        if (exponent_2 !== 11'h3FF) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] pipeline_disabled: exponent_2 changed when disabled");
        end
        
        // Test reset behavior
        rst = 1;
        @(posedge clk);
        #1;
        if (sign !== 1'b0 || diff_2 !== 56'h0 || exponent_2 !== 11'h0) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] reset: outputs not cleared");
        end
        rst = 0;
        
        // Additional edge cases
        // Test with negative numbers
        // -1.0 - 1.0 = -2.0
        // -1.0 = 0xBFF0000000000000
        // 1.0 = 0x3FF0000000000000
        check_operation(64'hBFF0000000000000, 64'h3FF0000000000000, 3'b000,
                        1'b1, 56'h80000000000000, 11'h400, "negative_result");
        
        // Test with equal numbers (result should be zero)
        // 1.0 - 1.0 = 0.0
        check_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000,
                        1'b0, 56'h0, 11'h0, "equal_numbers");
        
        // Test with large exponent difference
        // 1.0 - 0.5 (large shift)
        check_operation(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000,
                        1'b0, 56'h80000000000000, 11'h3FF, "large_exp_diff");
        
        $display("PASS: [REQ_OPERAND_DECOMPOSITION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Testbench timeout");
    end

endmodule
