`timescale 1ns/1ps

module tb_REQ_OPERAND_COMPARISON;
    // DUT interface signals
    reg clk;
    reg rst;
    reg enable;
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
        input [10:0] exp_a;
        input [10:0] exp_b;
        input [51:0] man_a;
        input [51:0] man_b;
        input expected_a_gt_b;
        input [10:0] expected_exp_large;
        input [10:0] expected_exp_small;
        input [55:0] expected_mant_large;
        input [55:0] expected_mant_small;
        input expected_sign;
        input [55:0] expected_diff;
        input [10:0] expected_exp_out;
        string test_name;
        
        begin
            // Apply stimulus
            @(negedge clk);
            opa = a;
            opb = b;
            fpu_op = op;
            enable = 1;
            
            // Wait for result
            @(posedge clk);
            @(negedge clk);
            
            // Check comparison flags indirectly through outputs
            // Since internal flags aren't directly observable, we verify through
            // the output behavior which depends on these comparisons
            
            // Check sign based on comparison
            if (expected_a_gt_b) begin
                if (sign !== expected_sign) begin
                    $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] %s - sign mismatch: expected %0b, got %0b", 
                           test_name, expected_sign, sign);
                end
            end
            
            // Check exponent output
            if (exponent_2 !== expected_exp_out) begin
                $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] %s - exponent mismatch: expected %0d, got %0d",
                       test_name, expected_exp_out, exponent_2);
            end
            
            // Check diff output
            if (diff_2 !== expected_diff) begin
                $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] %s - diff mismatch: expected %0h, got %0h",
                       test_name, expected_diff, diff_2);
            end
            
            $display("INFO: [REQ_OPERAND_COMPARISON] %s passed", test_name);
        end
    endtask
    
    // Helper to construct IEEE 754 double
    function [63:0] make_double;
        input sign_bit;
        input [10:0] exponent;
        input [51:0] mantissa;
        begin
            make_double = {sign_bit, exponent, mantissa};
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
        
        // Reset
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        
        // Test 1: exponent_a_greater
        // opa = 1.5 * 2^10, opb = 1.5 * 2^5
        // a > b, result positive
        begin
            reg [63:0] a, b;
            a = make_double(0, 11'd10, 52'h8000000000000); // 1.5 * 2^10
            b = make_double(0, 11'd5, 52'h8000000000000);  // 1.5 * 2^5
            apply_and_check(a, b, 3'b000, 
                           11'd10, 11'd5,
                           52'h8000000000000, 52'h8000000000000,
                           1, 11'd10, 11'd5,
                           56'h18000000000000, 56'h18000000000000,
                           0, 56'h0, 11'd10,
                           "exponent_a_greater");
        end
        
        // Test 2: exponent_a_equal
        // opa = 1.5 * 2^10, opb = 1.5 * 2^10
        // a == b, result zero
        begin
            reg [63:0] a, b;
            a = make_double(0, 11'd10, 52'h8000000000000);
            b = make_double(0, 11'd10, 52'h8000000000000);
            apply_and_check(a, b, 3'b000,
                           11'd10, 11'd10,
                           52'h8000000000000, 52'h8000000000000,
                           1, 11'd10, 11'd10,
                           56'h18000000000000, 56'h18000000000000,
                           0, 56'h0, 11'd0,
                           "exponent_a_equal");
        end
        
        // Test 3: exponent_a_less
        // opa = 1.5 * 2^5, opb = 1.5 * 2^10
        // a < b, result negative
        begin
            reg [63:0] a, b;
            a = make_double(0, 11'd5, 52'h8000000000000);
            b = make_double(0, 11'd10, 52'h8000000000000);
            apply_and_check(a, b, 3'b000,
                           11'd5, 11'd10,
                           52'h8000000000000, 52'h8000000000000,
                           0, 11'd10, 11'd5,
                           56'h18000000000000, 56'h18000000000000,
                           1, 56'h0, 11'd10,
                           "exponent_a_less");
        end
        
        // Test 4: equal_exponent_mantissa_a_greater
        // opa = 1.75 * 2^10, opb = 1.5 * 2^10
        // a > b, result positive
        begin
            reg [63:0] a, b;
            a = make_double(0, 11'd10, 52'hC000000000000); // 1.75
            b = make_double(0, 11'd10, 52'h8000000000000); // 1.5
            apply_and_check(a, b, 3'b000,
                           11'd10, 11'd10,
                           52'hC000000000000, 52'h8000000000000,
                           1, 11'd10, 11'd10,
                           56'h1C000000000000, 56'h18000000000000,
                           0, 56'h04000000000000, 11'd8,
                           "equal_exponent_mantissa_a_greater");
        end
        
        // Test 5: equal_exponent_mantissa_a_equal
        // opa = 1.5 * 2^10, opb = 1.5 * 2^10
        // a == b, result zero
        begin
            reg [63:0] a, b;
            a = make_double(0, 11'd10, 52'h8000000000000);
            b = make_double(0, 11'd10, 52'h8000000000000);
            apply_and_check(a, b, 3'b000,
                           11'd10, 11'd10,
                           52'h8000000000000, 52'h8000000000000,
                           1, 11'd10, 11'd10,
                           56'h18000000000000, 56'h18000000000000,
                           0, 56'h0, 11'd0,
                           "equal_exponent_mantissa_a_equal");
        end
        
        // Test 6: equal_exponent_mantissa_a_less
        // opa = 1.5 * 2^10, opb = 1.75 * 2^10
        // a < b, result negative
        begin
            reg [63:0] a, b;
            a = make_double(0, 11'd10, 52'h8000000000000); // 1.5
            b = make_double(0, 11'd10, 52'hC000000000000); // 1.75
            apply_and_check(a, b, 3'b000,
                           11'd10, 11'd10,
                           52'h8000000000000, 52'hC000000000000,
                           0, 11'd10, 11'd10,
                           56'h18000000000000, 56'h1C000000000000,
                           1, 56'h04000000000000, 11'd8,
                           "equal_exponent_mantissa_a_less");
        end
        
        // Disable module
        @(negedge clk);
        enable = 0;
        
        $display("PASS: [REQ_OPERAND_COMPARISON]");
        $finish;
    end
    
endmodule
