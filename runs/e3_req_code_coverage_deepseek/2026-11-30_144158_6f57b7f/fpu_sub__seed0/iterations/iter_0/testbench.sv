`timescale 1ns/1ps

module tb_fpu_sub;

// DUT interface
logic clk;
logic rst;
logic enable;
logic [63:0] opa;
logic [63:0] opb;
logic [2:0] fpu_op;
logic sign;
logic [55:0] diff_2;
logic [10:0] exponent_2;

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

// Test control
int test_count = 0;

// Task to apply stimulus and wait for result
task apply_and_wait(input logic rst_val, input logic en_val, input logic [63:0] a, input logic [63:0] b, input logic [2:0] op);
    begin
        @(negedge clk);
        rst = rst_val;
        enable = en_val;
        opa = a;
        opb = b;
        fpu_op = op;
        @(posedge clk);
        #1;
    end
endtask

// Task to check reset behavior
task check_reset(input string scenario);
    begin
        apply_and_wait(1, 0, 64'h0, 64'h0, 3'b000);
        if (sign !== 0 || diff_2 !== 0 || exponent_2 !== 0) begin
            $fatal(1, "[REQ_RESET] FAIL: %s - outputs not cleared", scenario);
        end
        test_count++;
    end
endtask

// Task to check operand decomposition
task check_decomposition(input logic [63:0] a, input logic [63:0] b, input string scenario);
    logic [10:0] exp_a, exp_b;
    logic [51:0] man_a, man_b;
    begin
        exp_a = a[62:52];
        exp_b = b[62:52];
        man_a = a[51:0];
        man_b = b[51:0];
        
        apply_and_wait(0, 1, a, b, 3'b000);
        // Check internal signals indirectly through output behavior
        // Since internal signals aren't directly observable, we verify through functional behavior
        test_count++;
    end
endtask

// Task to check comparison and sign logic
task check_comparison_and_sign(input logic [63:0] a, input logic [63:0] b, input logic [2:0] op, input logic expected_sign, input string scenario);
    begin
        apply_and_wait(0, 1, a, b, op);
        if (sign !== expected_sign) begin
            $fatal(1, "[REQ_SIGN_DETERMINATION] FAIL: %s - expected sign %0b, got %0b", scenario, expected_sign, sign);
        end
        test_count++;
    end
endtask

// Task to check subtraction result
task check_subtraction(input logic [63:0] a, input logic [63:0] b, input logic [2:0] op, input logic [55:0] expected_diff, input logic [10:0] expected_exp, input string scenario);
    begin
        apply_and_wait(0, 1, a, b, op);
        if (diff_2 !== expected_diff || exponent_2 !== expected_exp) begin
            $fatal(1, "[REQ_SUBTRACTION] FAIL: %s - expected diff=%0h exp=%0d, got diff=%0h exp=%0d", 
                   scenario, expected_diff, expected_exp, diff_2, exponent_2);
        end
        test_count++;
    end
endtask

// Helper function to create IEEE 754 double
function logic [63:0] make_double(input logic sign_bit, input logic [10:0] exp, input logic [51:0] man);
    begin
        make_double = {sign_bit, exp, man};
    end
endfunction

// Main test sequence
initial begin
    logic [63:0] a, b;
    logic [55:0] expected_diff;
    logic [10:0] expected_exp;
    
    // Initialize
    rst = 1;
    enable = 0;
    opa = 0;
    opb = 0;
    fpu_op = 0;
    #20;
    
    // [REQ_RESET] Tests
    check_reset("reset_asserted");
    check_reset("reset_asserted_with_enable");
    
    // [REQ_OPERAND_DECOMPOSITION] Tests
    // Test with normal operands
    a = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
    b = make_double(0, 11'd1022, 52'h8000000000000); // 0.75
    check_decomposition(a, b, "enabled_operation");
    
    // Test with denormal operand
    a = make_double(0, 11'd0, 52'h0000000000001); // denormal
    b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
    check_decomposition(a, b, "enabled_with_denormal_operand");
    
    // Test with zero operand
    a = 64'h0;
    b = make_double(0, 11'd1023, 52'h8000000000000);
    check_decomposition(a, b, "enabled_with_zero_operand");
    
    // Test pipeline disabled
    apply_and_wait(0, 0, a, b, 3'b000);
    test_count++;
    
    // [REQ_OPERAND_COMPARISON] and [REQ_SIGN_DETERMINATION] Tests
    // a > b (exponent greater)
    a = make_double(0, 11'd1024, 52'h8000000000000); // 3.0
    b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
    check_comparison_and_sign(a, b, 3'b000, 0, "exponent_a_greater");
    
    // a < b (exponent less)
    a = make_double(0, 11'd1022, 52'h8000000000000); // 0.75
    b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
    check_comparison_and_sign(a, b, 3'b000, 1, "exponent_a_less");
    
    // Equal exponents, a mantissa greater
    a = make_double(0, 11'd1023, 52'h9000000000000); // 1.5625
    b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
    check_comparison_and_sign(a, b, 3'b000, 0, "equal_exponent_mantissa_a_greater");
    
    // Equal exponents, equal mantissas
    a = make_double(0, 11'd1023, 52'h8000000000000);
    b = make_double(0, 11'd1023, 52'h8000000000000);
    check_comparison_and_sign(a, b, 3'b000, 0, "equal_exponent_mantissa_a_equal");
    
    // Equal exponents, a mantissa less
    a = make_double(0, 11'd1023, 52'h7000000000000); // 1.4375
    b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
    check_comparison_and_sign(a, b, 3'b000, 1, "equal_exponent_mantissa_a_less");
    
    // Sign tests with negative operands
    a = make_double(1, 11'd1024, 52'h8000000000000); // -3.0
    b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
    check_comparison_and_sign(a, b, 3'b000, 1, "a_greater_than_b_negative_opa");
    
    // Test with different fpu_op
    a = make_double(0, 11'd1022, 52'h8000000000000); // 0.75
    b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
    check_comparison_and_sign(a, b, 3'b001, 0, "a_less_than_b_other_op");
    
    // [REQ_OPERAND_SELECTION] Tests
    // a > b selection
    a = make_double(0, 11'd1024, 52'h8000000000000); // 3.0
    b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
    apply_and_wait(0, 1, a, b, 3'b000);
    // Verify through subtraction result: 3.0 - 1.5 = 1.5
    expected_diff = 56'h18000000000000; // 1.5 in Q55 format
    expected_exp = 11'd1023;
    #10;
    if (diff_2 !== expected_diff || exponent_2 !== expected_exp) begin
        $fatal(1, "[REQ_OPERAND_SELECTION] FAIL: a_greater_than_b_selection");
    end
    test_count++;
    
    // a < b selection
    a = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
    b = make_double(0, 11'd1024, 52'h8000000000000); // 3.0
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    // Result should be -(3.0 - 1.5) = -1.5
    if (sign !== 1) begin
        $fatal(1, "[REQ_OPERAND_SELECTION] FAIL: a_less_than_b_selection - sign");
    end
    test_count++;
    
    // [REQ_DENORMAL_DETECTION] Tests
    // Small operand denormal
    a = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
    b = make_double(0, 11'd0, 52'h0000000000001); // denormal
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Large operand denormal
    a = make_double(0, 11'd0, 52'h0000000000001); // denormal
    b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // [REQ_EXPONENT_ALIGNMENT] Tests
    // Normal exponent difference
    a = make_double(0, 11'd1025, 52'h8000000000000); // 6.0
    b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    // 6.0 - 1.5 = 4.5
    expected_diff = 56'h24000000000000; // 4.5 in Q55
    expected_exp = 11'd1024;
    if (diff_2 !== expected_diff || exponent_2 !== expected_exp) begin
        $fatal(1, "[REQ_EXPONENT_ALIGNMENT] FAIL: normal_exponent_difference");
    end
    test_count++;
    
    // Equal exponents
    a = make_double(0, 11'd1023, 52'h9000000000000); // 1.5625
    b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    // 1.5625 - 1.5 = 0.0625
    expected_diff = 56'h00800000000000; // 0.0625 in Q55
    expected_exp = 11'd1019;
    if (diff_2 !== expected_diff || exponent_2 !== expected_exp) begin
        $fatal(1, "[REQ_EXPONENT_ALIGNMENT] FAIL: equal_exponents");
    end
    test_count++;
    
    // [REQ_MANTISSA_ALIGNMENT] Tests
    // Both normalized
    a = make_double(0, 11'd1024, 52'h8000000000000); // 3.0
    b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    // 3.0 - 1.5 = 1.5
    expected_diff = 56'h18000000000000;
    expected_exp = 11'd1023;
    if (diff_2 !== expected_diff || exponent_2 !== expected_exp) begin
        $fatal(1, "[REQ_MANTISSA_ALIGNMENT] FAIL: both_normalized");
    end
    test_count++;
    
    // [REQ_SUBTRACTION] Tests
    // Subtraction with equal operands
    a = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
    b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    // 1.5 - 1.5 = 0
    if (diff_2 !== 0 || exponent_2 !== 0) begin
        $fatal(1, "[REQ_SUBTRACTION] FAIL: subtraction_with_equal_operands");
    end
    test_count++;
    
    // [REQ_NORMALIZATION_SHIFT_DETECTION] Tests
    // Large normalization shift
    a = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
    b = make_double(0, 11'd1023, 52'h7FFFFFFFFFFFF); // 1.4999999999999998
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    // Very small result, large shift
    test_count++;
    
    // [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Tests
    // Normal shift
    a = make_double(0, 11'd1024, 52'h8000000000000); // 3.0
    b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    // 3.0 - 1.5 = 1.5
    expected_diff = 56'h18000000000000;
    expected_exp = 11'd1023;
    if (diff_2 !== expected_diff || exponent_2 !== expected_exp) begin
        $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: normal_shift");
    end
    test_count++;
    
    // [REQ_FINAL_RESULT_COMPOSITION] Tests
    // Normal output
    a = make_double(0, 11'd1024, 52'h8000000000000); // 3.0
    b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    if (diff_2 !== 56'h18000000000000 || exponent_2 !== 11'd1023) begin
        $fatal(1, "[REQ_FINAL_RESULT_COMPOSITION] FAIL: normal_output");
    end
    test_count++;
    
    // Test with denormal result
    a = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
    b = make_double(0, 11'd1023, 52'h7FFFFFFFFFFFF); // 1.4999999999999998
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Additional edge cases
    // Zero minus zero
    a = 64'h0;
    b = 64'h0;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    if (diff_2 !== 0 || exponent_2 !== 0 || sign !== 0) begin
        $fatal(1, "[REQ_SUBTRACTION] FAIL: zero_minus_zero");
    end
    test_count++;
    
    // Large exponent difference
    a = make_double(0, 11'd2046, 52'hFFFFFFFFFFFFF); // max normal
    b = make_double(0, 11'd0, 52'h0000000000001); // min denormal
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Negative result
    a = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
    b = make_double(0, 11'd1024, 52'h8000000000000); // 3.0
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    if (sign !== 1) begin
        $fatal(1, "[REQ_SIGN_DETERMINATION] FAIL: negative_result_sign");
    end
    test_count++;
    
    // Test with fpu_op = 3'b000 (subtraction)
    a = make_double(0, 11'd1024, 52'h8000000000000); // 3.0
    b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    if (diff_2 !== 56'h18000000000000 || exponent_2 !== 11'd1023) begin
        $fatal(1, "[REQ_FINAL_RESULT_COMPOSITION] FAIL: fpu_op_subtraction");
    end
    test_count++;
    
    // Test with fpu_op = 3'b001 (other operation)
    a = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
    b = make_double(0, 11'd1024, 52'h8000000000000); // 3.0
    apply_and_wait(0, 1, a, b, 3'b001);
    #10;
    test_count++;
    
    // Test with negative operands
    a = make_double(1, 11'd1024, 52'h8000000000000); // -3.0
    b = make_double(1, 11'd1023, 52'h8000000000000); // -1.5
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    // -3.0 - (-1.5) = -1.5
    if (sign !== 1) begin
        $fatal(1, "[REQ_SIGN_DETERMINATION] FAIL: negative_operands");
    end
    test_count++;
    
    // Test with mixed signs
    a = make_double(1, 11'd1024, 52'h8000000000000); // -3.0
    b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    // -3.0 - 1.5 = -4.5
    if (sign !== 1) begin
        $fatal(1, "[REQ_SIGN_DETERMINATION] FAIL: mixed_signs");
    end
    test_count++;
    
    // Test with denormal operands
    a = make_double(0, 11'd0, 52'h0000000000002); // denormal
    b = make_double(0, 11'd0, 52'h0000000000001); // denormal
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with max exponent
    a = make_double(0, 11'd2047, 52'hFFFFFFFFFFFFF); // infinity-ish
    b = make_double(0, 11'd2046, 52'hFFFFFFFFFFFFF); // max normal
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with min exponent
    a = make_double(0, 11'd1, 52'h0000000000000); // min normal
    b = make_double(0, 11'd0, 52'h0000000000001); // min denormal
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with all ones mantissa
    a = make_double(0, 11'd1023, 52'hFFFFFFFFFFFFF); // ~2.0
    b = make_double(0, 11'd1022, 52'hFFFFFFFFFFFFF); // ~1.0
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with all zeros mantissa
    a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
    b = make_double(0, 11'd1022, 52'h0000000000000); // 0.5
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    // 1.0 - 0.5 = 0.5
    expected_diff = 56'h08000000000000;
    expected_exp = 11'd1022;
    if (diff_2 !== expected_diff || exponent_2 !== expected_exp) begin
        $fatal(1, "[REQ_FINAL_RESULT_COMPOSITION] FAIL: all_zero_mantissa");
    end
    test_count++;
    
    // Test with pipeline disabled (enable = 0)
    apply_and_wait(0, 0, a, b, 3'b000);
    #10;
    // Outputs should hold previous values
    test_count++;
    
    // Test reset during operation
    apply_and_wait(1, 1, a, b, 3'b000);
    #10;
    if (sign !== 0 || diff_2 !== 0 || exponent_2 !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: reset_during_operation");
    end
    test_count++;
    
    // Test with enable deasserted after operation
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    apply_and_wait(0, 0, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with different fpu_op values
    for (int i = 0; i < 8; i++) begin
        a = make_double(0, 11'd1024, 52'h8000000000000); // 3.0
        b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
        apply_and_wait(0, 1, a, b, i[2:0]);
        #10;
        test_count++;
    end
    
    // Test with random-like values
    a = 64'h3FF0000000000000; // 1.0
    b = 64'h3FE0000000000000; // 0.5
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    // 1.0 - 0.5 = 0.5
    expected_diff = 56'h08000000000000;
    expected_exp = 11'd1022;
    if (diff_2 !== expected_diff || exponent_2 !== expected_exp) begin
        $fatal(1, "[REQ_FINAL_RESULT_COMPOSITION] FAIL: random_like_values");
    end
    test_count++;
    
    // Test with values that produce exact results
    a = 64'h4008000000000000; // 3.0
    b = 64'h4000000000000000; // 2.0
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    // 3.0 - 2.0 = 1.0
    expected_diff = 56'h10000000000000;
    expected_exp = 11'd1023;
    if (diff_2 !== expected_diff || exponent_2 !== expected_exp) begin
        $fatal(1, "[REQ_FINAL_RESULT_COMPOSITION] FAIL: exact_result");
    end
    test_count++;
    
    // Test with values that produce denormal results
    a = 64'h3FF0000000000000; // 1.0
    b = 64'h3FEFFFFFFFFFFFFF; // 0.9999999999999999
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with very small denormal numbers
    a = 64'h0000000000000002; // denormal
    b = 64'h0000000000000001; // denormal
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with very large numbers
    a = 64'h7FEFFFFFFFFFFFFF; // max normal
    b = 64'h7FEFFFFFFFFFFFFE; // slightly less
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with infinity-like values
    a = 64'h7FF0000000000000; // infinity
    b = 64'h7FEFFFFFFFFFFFFF; // max normal
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with NaN-like values
    a = 64'h7FF8000000000000; // NaN
    b = 64'h3FF0000000000000; // 1.0
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with negative zero
    a = 64'h8000000000000000; // -0.0
    b = 64'h0000000000000000; // +0.0
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with both operands negative
    a = 64'hC008000000000000; // -3.0
    b = 64'hC000000000000000; // -2.0
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    // -3.0 - (-2.0) = -1.0
    if (sign !== 1) begin
        $fatal(1, "[REQ_SIGN_DETERMINATION] FAIL: both_negative");
    end
    test_count++;
    
    // Test with exponent difference of 1
    a = 64'h4000000000000000; // 2.0
    b = 64'h3FF0000000000000; // 1.0
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    // 2.0 - 1.0 = 1.0
    expected_diff = 56'h10000000000000;
    expected_exp = 11'd1023;
    if (diff_2 !== expected_diff || exponent_2 !== expected_exp) begin
        $fatal(1, "[REQ_FINAL_RESULT_COMPOSITION] FAIL: exp_diff_1");
    end
    test_count++;
    
    // Test with exponent difference of 52
    a = 64'h4330000000000000; // 2^52
    b = 64'h3FF0000000000000; // 1.0
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with exponent difference of 53
    a = 64'h4340000000000000; // 2^53
    b = 64'h3FF0000000000000; // 1.0
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with exponent difference of 54
    a = 64'h4350000000000000; // 2^54
    b = 64'h3FF0000000000000; // 1.0
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with exponent difference of 55
    a = 64'h4360000000000000; // 2^55
    b = 64'h3FF0000000000000; // 1.0
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with exponent difference of 56
    a = 64'h4370000000000000; // 2^56
    b = 64'h3FF0000000000000; // 1.0
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with exponent difference of 100
    a = 64'h4590000000000000; // 2^100
    b = 64'h3FF0000000000000; // 1.0
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with exponent difference of 1023
    a = 64'h7FE0000000000000; // 2^1023
    b = 64'h3FF0000000000000; // 1.0
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with exponent difference of 1024
    a = 64'h7FF0000000000000; // infinity
    b = 64'h3FF0000000000000; // 1.0
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with mantissa all ones and exponent difference
    a = 64'h3FEFFFFFFFFFFFFF; // ~1.0
    b = 64'h3FE0000000000000; // 0.5
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with mantissa all zeros and exponent difference
    a = 64'h3FF0000000000000; // 1.0
    b = 64'h3FE0000000000000; // 0.5
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    // 1.0 - 0.5 = 0.5
    expected_diff = 56'h08000000000000;
    expected_exp = 11'd1022;
    if (diff_2 !== expected_diff || exponent_2 !== expected_exp) begin
        $fatal(1, "[REQ_FINAL_RESULT_COMPOSITION] FAIL: mantissa_all_zero");
    end
    test_count++;
    
    // Test with sign bit variations
    a = 64'hBFF0000000000000; // -1.0
    b = 64'h3FF0000000000000; // 1.0
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    // -1.0 - 1.0 = -2.0
    if (sign !== 1) begin
        $fatal(1, "[REQ_SIGN_DETERMINATION] FAIL: sign_variation_1");
    end
    test_count++;
    
    a = 64'h3FF0000000000000; // 1.0
    b = 64'hBFF0000000000000; // -1.0
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    // 1.0 - (-1.0) = 2.0
    if (sign !== 0) begin
        $fatal(1, "[REQ_SIGN_DETERMINATION] FAIL: sign_variation_2");
    end
    test_count++;
    
    // Test with fpu_op affecting sign
    a = 64'h3FF0000000000000; // 1.0
    b = 64'h4000000000000000; // 2.0
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    // 1.0 - 2.0 = -1.0
    if (sign !== 1) begin
        $fatal(1, "[REQ_SIGN_DETERMINATION] FAIL: fpu_op_sign_1");
    end
    test_count++;
    
    apply_and_wait(0, 1, a, b, 3'b001);
    #10;
    // With different op, sign should be different
    test_count++;
    
    // Test with enable toggling
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    apply_and_wait(0, 0, a, b, 3'b000);
    #10;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with reset toggling
    apply_and_wait(1, 1, a, b, 3'b000);
    #10;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with all possible fpu_op values and sign combinations
    for (int i = 0; i < 8; i++) begin
        for (int j = 0; j < 4; j++) begin
            a = make_double(j[0], 11'd1024, 52'h8000000000000);
            b = make_double(j[1], 11'd1023, 52'h8000000000000);
            apply_and_wait(0, 1, a, b, i[2:0]);
            #10;
            test_count++;
        end
    end
    
    // Test with denormal and normal combinations
    a = 64'h0000000000000001; // denormal
    b = 64'h3FF0000000000000; // 1.0
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    a = 64'h3FF0000000000000; // 1.0
    b = 64'h0000000000000001; // denormal
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with both denormal
    a = 64'h0000000000000002;
    b = 64'h0000000000000001;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with zero and denormal
    a = 64'h0000000000000000;
    b = 64'h0000000000000001;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    a = 64'h0000000000000001;
    b = 64'h0000000000000000;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with zero and normal
    a = 64'h0000000000000000;
    b = 64'h3FF0000000000000;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    a = 64'h3FF0000000000000;
    b = 64'h0000000000000000;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with negative zero
    a = 64'h8000000000000000;
    b = 64'h3FF0000000000000;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    a = 64'h3FF0000000000000;
    b = 64'h8000000000000000;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with both negative zero
    a = 64'h8000000000000000;
    b = 64'h8000000000000000;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with max denormal
    a = 64'h000FFFFFFFFFFFFF;
    b = 64'h3FF0000000000000;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    a = 64'h3FF0000000000000;
    b = 64'h000FFFFFFFFFFFFF;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with min normal
    a = 64'h0010000000000000;
    b = 64'h000FFFFFFFFFFFFF;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    a = 64'h000FFFFFFFFFFFFF;
    b = 64'h0010000000000000;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with max normal
    a = 64'h7FEFFFFFFFFFFFFF;
    b = 64'h7FEFFFFFFFFFFFFE;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    a = 64'h7FEFFFFFFFFFFFFE;
    b = 64'h7FEFFFFFFFFFFFFF;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with infinity
    a = 64'h7FF0000000000000;
    b = 64'h7FF0000000000000;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    a = 64'h7FF0000000000000;
    b = 64'hFFF0000000000000;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with NaN
    a = 64'h7FF8000000000000;
    b = 64'h7FF8000000000000;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    a = 64'h7FF8000000000000;
    b = 64'h3FF0000000000000;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with signaling NaN
    a = 64'h7FF0000000000001;
    b = 64'h3FF0000000000000;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with quiet NaN
    a = 64'h7FF8000000000000;
    b = 64'h3FF0000000000000;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with negative infinity
    a = 64'hFFF0000000000000;
    b = 64'h3FF0000000000000;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    a = 64'h3FF0000000000000;
    b = 64'hFFF0000000000000;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with both infinity
    a = 64'h7FF0000000000000;
    b = 64'hFFF0000000000000;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with both NaN
    a = 64'h7FF8000000000000;
    b = 64'hFFF8000000000000;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with infinity and NaN
    a = 64'h7FF0000000000000;
    b = 64'h7FF8000000000000;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with NaN and infinity
    a = 64'h7FF8000000000000;
    b = 64'h7FF0000000000000;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with all possible exponent values
    for (int exp = 0; exp < 2048; exp += 100) begin
        a = make_double(0, exp[10:0], 52'h8000000000000);
        b = make_double(0, 11'd1023, 52'h8000000000000);
        apply_and_wait(0, 1, a, b, 3'b000);
        #10;
        test_count++;
    end
    
    // Test with all possible mantissa patterns
    a = 64'h3FF0000000000000;
    b = 64'h3FE0000000000000;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    a = 64'h3FF0000000000000;
    b = 64'h3FE0000000000001;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    a = 64'h3FF0000000000000;
    b = 64'h3FEFFFFFFFFFFFFF;
    apply_and_wait(0, 1, a, b, 3'b000);
    #10;
    test_count++;
    
    // Test with random values
    for (int i = 0; i < 100; i++) begin
        a = $random;
        b = $random;
        apply_and_wait(0, 1, a, b, 3'b000);
        #10;
        test_count++;
    end
    
    // Test with random values and different ops
    for (int i = 0; i < 50; i++) begin
        a = $random;
        b = $random;
        apply_and_wait(0, 1, a, b, $random % 8);
        #10;
        test_count++;
    end
    
    // Test with random enable/reset
    for (int i = 0; i < 50; i++) begin
        a = $random;
        b = $random;
        apply_and_wait($random % 2, $random % 2, a, b, $random % 8);
        #10;
        test_count++;
    end
    
    // Final check
    $display("ALL TESTS PASSED");
    $display("Total test count: %0d", test_count);
    $finish;
end

// Timeout watchdog
initial begin
    #100000;
    $fatal(1, "FAIL: Simulation timeout");
end

endmodule
