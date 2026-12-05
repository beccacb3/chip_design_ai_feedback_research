`timescale 1ns/1ps

module tb_REQ_MANTISSA_ALIGNMENT;
    // DUT interface signals
    reg clk, rst, enable;
    reg [63:0] opa, opb;
    reg [2:0] fpu_op;
    wire sign;
    wire [55:0] diff_2;
    wire [10:0] exponent_2;
    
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
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Test helper task
    task apply_and_check;
        input [63:0] a;
        input [63:0] b;
        input [2:0] op;
        input [55:0] expected_diff;
        input [10:0] expected_exp;
        input expected_sign;
        input string test_name;
        begin
            @(negedge clk);
            opa = a;
            opb = b;
            fpu_op = op;
            enable = 1;
            @(posedge clk);
            @(negedge clk);
            enable = 0;
            @(posedge clk);
            @(negedge clk);
            
            if (diff_2 !== expected_diff) begin
                $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] %s: diff_2 mismatch. Expected %h, got %h", 
                       test_name, expected_diff, diff_2);
            end
            if (exponent_2 !== expected_exp) begin
                $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] %s: exponent_2 mismatch. Expected %h, got %h", 
                       test_name, expected_exp, exponent_2);
            end
            if (sign !== expected_sign) begin
                $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] %s: sign mismatch. Expected %b, got %b", 
                       test_name, expected_sign, sign);
            end
        end
    endtask
    
    // Helper function to create IEEE 754 double
    function [63:0] make_double;
        input sign_in;
        input [10:0] exp_in;
        input [51:0] mant_in;
        begin
            make_double = {sign_in, exp_in, mant_in};
        end
    endfunction
    
    // Test scenarios
    initial begin
        // Initialize
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        
        // Test 1: both_normalized - equal exponents, simple subtraction
        // a = 1.5 (0x3FF8000000000000), b = 0.5 (0x3FE0000000000000)
        // Expected: 1.0, exponent = 0x3FF, mantissa = 0x8000000000000
        begin
            reg [63:0] a, b;
            a = make_double(0, 11'h3FF, 52'h8000000000000); // 1.5
            b = make_double(0, 11'h3FE, 52'h8000000000000); // 0.5
            // After alignment: minuend = {1'b1, mant_a, 2'b00} = 54'h18000000000000
            // subtrahend = {1'b1, mant_b, 2'b00} = 54'h18000000000000
            // exponent_diff = 1, subtrahend shifted right by 1 = 54'h0C000000000000
            // diff = 54'h0C000000000000, normalized: shift left 1, exponent = 0x3FF
            // diff_2 = 56'h80000000000000, exponent_2 = 11'h3FF
            apply_and_check(a, b, 3'b000, 56'h80000000000000, 11'h3FF, 1'b0, "both_normalized");
        end
        
        // Test 2: large_denormal - larger operand is denormalized
        // a = denormal (0x0000000000000001), b = 1.0 (0x3FF0000000000000)
        // a is smaller, b is larger normalized
        begin
            reg [63:0] a, b;
            a = make_double(0, 11'h000, 52'h0000000000001); // denormal
            b = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            // minuend = b = {1'b1, 52'h0, 2'b00} = 54'h40000000000000
            // subtrahend = a = {1'b0, 52'h1, 2'b00} = 54'h00000000000004
            // exponent_diff = 0x3FF - 0 = 0x3FF, but denormal handling: shift = 0x3FF - 1 = 0x3FE
            // subtrahend shifted right by 0x3FE = 0 (since 4 >> 1022 = 0)
            // small_is_nonzero = 1, so special case: subtrahend = 1
            // diff = 0x40000000000000 - 1 = 0x3FFFFFFFFFFFFF
            // normalized: shift left 1, exponent = 0x3FE
            // diff_2 = 56'h7FFFFFFFFFFFFE, exponent_2 = 11'h3FE
            apply_and_check(a, b, 3'b000, 56'h7FFFFFFFFFFFFE, 11'h3FE, 1'b0, "large_denormal");
        end
        
        // Test 3: small_denormal - smaller operand is denormalized
        // a = 1.0 (0x3FF0000000000000), b = denormal (0x0000000000000001)
        begin
            reg [63:0] a, b;
            a = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            b = make_double(0, 11'h000, 52'h0000000000001); // denormal
            // minuend = a = {1'b1, 52'h0, 2'b00} = 54'h40000000000000
            // subtrahend = b = {1'b0, 52'h1, 2'b00} = 54'h00000000000004
            // exponent_diff = 0x3FF - 0 = 0x3FF, but denormal handling: shift = 0x3FF - 1 = 0x3FE
            // subtrahend shifted right by 0x3FE = 0
            // small_is_nonzero = 1, so special case: subtrahend = 1
            // diff = 0x40000000000000 - 1 = 0x3FFFFFFFFFFFFF
            // normalized: shift left 1, exponent = 0x3FE
            // diff_2 = 56'h7FFFFFFFFFFFFE, exponent_2 = 11'h3FE
            apply_and_check(a, b, 3'b000, 56'h7FFFFFFFFFFFFE, 11'h3FE, 1'b0, "small_denormal");
        end
        
        // Test 4: shift_makes_subtrahend_zero - large exponent difference
        // a = 1.0 (0x3FF0000000000000), b = 1.0 (0x3FF0000000000000) with large exponent diff
        // Use a = 2^10, b = 2^-10
        begin
            reg [63:0] a, b;
            a = make_double(0, 11'h409, 52'h0000000000000); // 2^10
            b = make_double(0, 11'h3F6, 52'h0000000000000); // 2^-10
            // exponent_diff = 0x409 - 0x3F6 = 0x13 = 19
            // minuend = {1'b1, 52'h0, 2'b00} = 54'h40000000000000
            // subtrahend = {1'b1, 52'h0, 2'b00} = 54'h40000000000000
            // shifted right by 19 = 54'h00000000000008
            // diff = 0x40000000000000 - 0x8 = 0x3FFFFFFFFFFFF8
            // normalized: shift left 1, exponent = 0x408
            // diff_2 = 56'h7FFFFFFFFFFFF0, exponent_2 = 11'h408
            apply_and_check(a, b, 3'b000, 56'h7FFFFFFFFFFFF0, 11'h408, 1'b0, "shift_makes_subtrahend_zero");
        end
        
        // Test 5: shift_does_not_zero_subtrahend - small exponent difference
        // a = 1.5 (0x3FF8000000000000), b = 1.25 (0x3FF4000000000000)
        begin
            reg [63:0] a, b;
            a = make_double(0, 11'h3FF, 52'h8000000000000); // 1.5
            b = make_double(0, 11'h3FF, 52'h4000000000000); // 1.25
            // exponent_diff = 0
            // minuend = {1'b1, 52'h8000000000000, 2'b00} = 54'h18000000000000
            // subtrahend = {1'b1, 52'h4000000000000, 2'b00} = 54'h14000000000000
            // shifted right by 0 = 54'h14000000000000
            // diff = 0x18000000000000 - 0x14000000000000 = 0x4000000000000
            // normalized: shift left 1, exponent = 0x3FE
            // diff_2 = 56'h80000000000000, exponent_2 = 11'h3FE
            apply_and_check(a, b, 3'b000, 56'h80000000000000, 11'h3FE, 1'b0, "shift_does_not_zero_subtrahend");
        end
        
        // Test sign handling with negative numbers
        // a = -1.5, b = 0.5 => result = -2.0
        begin
            reg [63:0] a, b;
            a = make_double(1, 11'h3FF, 52'h8000000000000); // -1.5
            b = make_double(0, 11'h3FE, 52'h8000000000000); // 0.5
            // After alignment: minuend = {1'b1, mant_a, 2'b00} = 54'h18000000000000
            // subtrahend = {1'b1, mant_b, 2'b00} = 54'h18000000000000
            // exponent_diff = 1, subtrahend shifted right by 1 = 54'h0C000000000000
            // diff = 54'h0C000000000000, normalized: shift left 1, exponent = 0x3FF
            // sign = 1 (negative result)
            // diff_2 = 56'h80000000000000, exponent_2 = 11'h3FF
            apply_and_check(a, b, 3'b000, 56'h80000000000000, 11'h3FF, 1'b1, "negative_result");
        end
        
        // Test reset behavior
        begin
            @(negedge clk);
            rst = 1;
            @(negedge clk);
            rst = 0;
            if (diff_2 !== 56'h0 || exponent_2 !== 11'h0 || sign !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] reset check failed");
            end
        end
        
        $display("PASS: [REQ_MANTISSA_ALIGNMENT]");
        $finish;
    end

endmodule
