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
    
    // Helper function to create IEEE 754 double
    function [63:0] make_double;
        input sign_in;
        input [10:0] exp_in;
        input [51:0] mant_in;
        begin
            make_double = {sign_in, exp_in, mant_in};
        end
    endfunction
    
    // Reference model for mantissa alignment
    // Returns expected diff_2 and exponent_2
    task reference_model;
        input [63:0] a;
        input [63:0] b;
        output [55:0] exp_diff;
        output [10:0] exp_exp;
        output exp_sign;
        begin
            reg [10:0] exp_a, exp_b;
            reg [51:0] man_a, man_b;
            reg sign_a, sign_b;
            reg [54:0] minuend, subtrahend;
            reg [54:0] aligned_subtrahend;
            reg [54:0] diff_raw;
            reg [10:0] exp_diff_raw;
            reg [55:0] diff_norm;
            reg [10:0] exp_norm;
            reg [5:0] shift_count;
            reg small_nonzero;
            reg [10:0] exp_small, exp_large;
            reg [51:0] man_small, man_large;
            reg small_denorm, large_denorm;
            reg a_gt_b;
            
            // Decompose operands
            sign_a = a[63];
            sign_b = b[63];
            exp_a = a[62:52];
            exp_b = b[62:52];
            man_a = a[51:0];
            man_b = b[51:0];
            
            // Determine which operand is larger (for subtraction a - b)
            // Compare exponents first, then mantissas
            if (exp_a > exp_b) a_gt_b = 1;
            else if (exp_a < exp_b) a_gt_b = 0;
            else if (man_a >= man_b) a_gt_b = 1;
            else a_gt_b = 0;
            
            // Set up minuend and subtrahend based on comparison
            if (a_gt_b) begin
                exp_large = exp_a;
                exp_small = exp_b;
                man_large = man_a;
                man_small = man_b;
                // minuend is a, subtrahend is b
                minuend = {1'b1, man_a, 2'b00}; // implicit 1 for normalized
                if (exp_b == 0) subtrahend = {1'b0, man_b, 2'b00}; // denormal
                else subtrahend = {1'b1, man_b, 2'b00}; // normalized
                exp_sign = sign_a;
            end else begin
                exp_large = exp_b;
                exp_small = exp_a;
                man_large = man_b;
                man_small = man_a;
                // minuend is b, subtrahend is a
                minuend = {1'b1, man_b, 2'b00};
                if (exp_a == 0) subtrahend = {1'b0, man_a, 2'b00};
                else subtrahend = {1'b1, man_a, 2'b00};
                exp_sign = sign_b;
            end
            
            // Determine denormal flags
            small_denorm = (exp_small == 0);
            large_denorm = (exp_large == 0);
            small_nonzero = (man_small != 0);
            
            // Calculate exponent difference
            if (small_denorm && !large_denorm) begin
                exp_diff_raw = exp_large - 1; // denormal has effective exponent 1
            end else begin
                exp_diff_raw = exp_large - exp_small;
            end
            
            // Align subtrahend by shifting right
            if (exp_diff_raw >= 55) begin
                aligned_subtrahend = 0;
            end else begin
                aligned_subtrahend = subtrahend >> exp_diff_raw;
            end
            
            // Special case: if shifted subtrahend is zero but small operand is nonzero
            if (aligned_subtrahend == 0 && small_nonzero) begin
                aligned_subtrahend = 1;
            end
            
            // Perform subtraction
            diff_raw = minuend - aligned_subtrahend;
            
            // Normalize: shift left until MSB is 1
            shift_count = 0;
            diff_norm = {1'b0, diff_raw};
            while (diff_norm[55] == 0 && shift_count < 55) begin
                diff_norm = diff_norm << 1;
                shift_count = shift_count + 1;
            end
            
            // Calculate final exponent
            if (exp_large == 0 && exp_small == 0) begin
                exp_norm = 0; // both denormal
            end else if (exp_large == 0) begin
                exp_norm = 1 - shift_count; // denormal result
            end else begin
                exp_norm = exp_large - shift_count;
            end
            
            // Assign outputs
            exp_diff = diff_norm;
            exp_exp = exp_norm;
        end
    endtask
    
    // Test helper task
    task apply_and_check;
        input [63:0] a;
        input [63:0] b;
        input [2:0] op;
        input string test_name;
        begin
            reg [55:0] expected_diff;
            reg [10:0] expected_exp;
            reg expected_sign;
            
            // Compute expected values using reference model
            reference_model(a, b, expected_diff, expected_exp, expected_sign);
            
            // Apply stimulus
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
            
            // Check outputs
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
        // a = 1.5, b = 0.5 => result = 1.0
        apply_and_check(
            make_double(0, 11'h3FF, 52'h8000000000000), // 1.5
            make_double(0, 11'h3FE, 52'h8000000000000), // 0.5
            3'b000, "both_normalized"
        );
        
        // Test 2: large_denormal - larger operand is denormalized
        // a = denormal (small), b = 1.0 (large normalized)
        apply_and_check(
            make_double(0, 11'h000, 52'h0000000000001), // denormal
            make_double(0, 11'h3FF, 52'h0000000000000), // 1.0
            3'b000, "large_denormal"
        );
        
        // Test 3: small_denormal - smaller operand is denormalized
        // a = 1.0, b = denormal
        apply_and_check(
            make_double(0, 11'h3FF, 52'h0000000000000), // 1.0
            make_double(0, 11'h000, 52'h0000000000001), // denormal
            3'b000, "small_denormal"
        );
        
        // Test 4: shift_makes_subtrahend_zero - large exponent difference
        // a = 2^10, b = 2^-10
        apply_and_check(
            make_double(0, 11'h409, 52'h0000000000000), // 2^10
            make_double(0, 11'h3F6, 52'h0000000000000), // 2^-10
            3'b000, "shift_makes_subtrahend_zero"
        );
        
        // Test 5: shift_does_not_zero_subtrahend - small exponent difference
        // a = 1.5, b = 1.25
        apply_and_check(
            make_double(0, 11'h3FF, 52'h8000000000000), // 1.5
            make_double(0, 11'h3FF, 52'h4000000000000), // 1.25
            3'b000, "shift_does_not_zero_subtrahend"
        );
        
        // Test 6: negative result
        // a = -1.5, b = 0.5 => result = -2.0
        apply_and_check(
            make_double(1, 11'h3FF, 52'h8000000000000), // -1.5
            make_double(0, 11'h3FE, 52'h8000000000000), // 0.5
            3'b000, "negative_result"
        );
        
        // Test 7: equal operands (result should be zero)
        apply_and_check(
            make_double(0, 11'h3FF, 52'h8000000000000), // 1.5
            make_double(0, 11'h3FF, 52'h8000000000000), // 1.5
            3'b000, "equal_operands"
        );
        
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
