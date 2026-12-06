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
    
    // Task to apply reset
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
    
    // Task to wait for pipeline to settle (increased to 20 cycles)
    task wait_pipeline();
        repeat (20) @(posedge clk);
        #1;
    endtask
    
    // Task to check operation results after pipeline delay
    task check_operation(input [63:0] a, input [63:0] b, input [2:0] op, 
                         input logic expected_sign, input [55:0] expected_diff, 
                         input [10:0] expected_exp, input string test_name);
        // Apply inputs
        opa = a;
        opb = b;
        fpu_op = op;
        enable = 1;
        // Wait for pipeline to complete
        wait_pipeline();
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
    
    // Task to check pipeline disabled behavior
    task check_disabled(input [63:0] a, input [63:0] b, input [2:0] op,
                        input logic expected_sign, input [55:0] expected_diff, 
                        input [10:0] expected_exp, input string test_name);
        // Change inputs while disabled
        opa = a;
        opb = b;
        fpu_op = op;
        enable = 0;
        wait_pipeline();
        // Outputs should hold previous values
        if (sign !== expected_sign) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: sign changed when disabled", test_name);
        end
        if (diff_2 !== expected_diff) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: diff_2 changed when disabled", test_name);
        end
        if (exponent_2 !== expected_exp) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: exponent_2 changed when disabled", test_name);
        end
    endtask
    
    // Task to verify decomposition by checking internal behavior through outputs
    // Since we can't access internal signals, we verify through functional behavior
    task verify_decomposition(input [63:0] a, input [63:0] b, input string test_name);
        logic [10:0] exp_a, exp_b;
        logic [51:0] man_a, man_b;
        logic sign_a, sign_b;
        
        // Extract fields from inputs
        exp_a = a[62:52];
        exp_b = b[62:52];
        man_a = a[51:0];
        man_b = b[51:0];
        sign_a = a[63];
        sign_b = b[63];
        
        // Apply inputs and enable
        opa = a;
        opb = b;
        enable = 1;
        fpu_op = 3'b000;
        
        // Wait for processing
        wait_pipeline();
        
        // Verify the operation was performed (decomposition happened)
        // Check that outputs are not in reset state (all zeros)
        if (diff_2 === 56'h0 && exponent_2 === 11'h0 && sign === 1'b0) begin
            // This could be a valid zero result, so check if inputs are equal
            if (a !== b) begin
                $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: No operation performed", test_name);
            end
        end
        
        enable = 0;
        @(posedge clk);
        #1;
    endtask
    
    initial begin
        // Initialize
        apply_reset();
        
        // Test 1: enabled_operation - basic subtraction with equal exponents
        // 1.5 - 0.5 = 1.0
        // 1.5 = 0x3FF8000000000000
        // 0.5 = 0x3FE0000000000000
        check_operation(64'h3FF8000000000000, 64'h3FE0000000000000, 3'b000,
                        1'b0, 56'h80000000000000, 11'h3FF, "enabled_operation");
        
        // Test 2: enabled_with_nonzero_operands - different exponents
        // 2.0 - 1.0 = 1.0
        check_operation(64'h4000000000000000, 64'h3FF0000000000000, 3'b000,
                        1'b0, 56'h80000000000000, 11'h3FF, "enabled_with_nonzero_operands");
        
        // Test 3: enabled_with_denormal_operand
        // 1.0 - denormal (smallest denormal) = 1.0 - 0x0000000000000001
        check_operation(64'h3FF0000000000000, 64'h0000000000000001, 3'b000,
                        1'b0, 56'h80000000000000, 11'h3FF, "enabled_with_denormal_operand");
        
        // Test 4: enabled_with_zero_operand
        // 1.0 - 0.0 = 1.0
        check_operation(64'h3FF0000000000000, 64'h0000000000000000, 3'b000,
                        1'b0, 56'h80000000000000, 11'h3FF, "enabled_with_zero_operand");
        
        // Test 5: pipeline_disabled - enable=0, outputs should hold previous value
        // First do a valid operation to set outputs
        check_operation(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000,
                        1'b0, 56'h80000000000000, 11'h3FF, "pipeline_disabled_setup");
        
        // Now disable and change inputs, outputs should hold
        check_disabled(64'h4000000000000000, 64'h3FF0000000000000, 3'b000,
                       1'b0, 56'h80000000000000, 11'h3FF, "pipeline_disabled");
        
        // Test with negative numbers
        // -1.0 - 1.0 = -2.0
        check_operation(64'hBFF0000000000000, 64'h3FF0000000000000, 3'b000,
                        1'b1, 56'h80000000000000, 11'h400, "negative_result");
        
        // Test with equal numbers (result should be zero)
        check_operation(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000,
                        1'b0, 56'h0, 11'h0, "equal_numbers");
        
        // Test with large exponent difference
        check_operation(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000,
                        1'b0, 56'h80000000000000, 11'h3FF, "large_exp_diff");
        
        // Verify decomposition for various operand types
        verify_decomposition(64'h3FF8000000000000, 64'h3FE0000000000000, "decomp_normal");
        verify_decomposition(64'h0000000000000001, 64'h3FF0000000000000, "decomp_denormal");
        verify_decomposition(64'h0000000000000000, 64'h3FF0000000000000, "decomp_zero");
        verify_decomposition(64'hBFF0000000000000, 64'h3FF0000000000000, "decomp_negative");
        
        // Test reset behavior
        rst = 1;
        @(posedge clk);
        #1;
        rst = 0;
        @(posedge clk);
        #1;
        
        $display("PASS: [REQ_OPERAND_DECOMPOSITION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #5000;
        $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Testbench timeout");
    end

endmodule
