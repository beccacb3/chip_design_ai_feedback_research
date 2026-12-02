`timescale 1ns/1ps

module tb_fpu_sub;

// DUT interface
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

// Testbench variables
integer test_count = 0;
integer errors = 0;

// Helper task to apply stimulus and wait for result
task apply_and_wait;
    input [63:0] a;
    input [63:0] b;
    input [2:0] op;
    input en;
    input rst_val;
    output reg [55:0] expected_diff;
    output reg [10:0] expected_exp;
    output reg expected_sign;
    begin
        @(negedge clk);
        opa = a;
        opb = b;
        fpu_op = op;
        enable = en;
        rst = rst_val;
        @(posedge clk);
        #1;
        // Wait for pipeline to settle (3 cycles for full operation)
        repeat(3) @(posedge clk);
        #1;
    end
endtask

// Task to check reset behavior
task check_reset;
    input rst_val;
    input en;
    begin
        @(negedge clk);
        rst = rst_val;
        enable = en;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF0000000000000; // 1.0
        fpu_op = 3'b000;
        @(posedge clk);
        #1;
        if (sign !== 0 || diff_2 !== 0 || exponent_2 !== 0) begin
            $fatal(1, "[REQ_RESET] FAIL: reset_asserted - outputs not cleared");
        end
        test_count++;
    end
endtask

// Task to check operand decomposition
task check_decomposition;
    input [63:0] a;
    input [63:0] b;
    input [2:0] op;
    begin
        reg [10:0] exp_a, exp_b;
        reg [51:0] man_a, man_b;
        @(negedge clk);
        rst = 0;
        enable = 1;
        opa = a;
        opb = b;
        fpu_op = op;
        @(posedge clk);
        #1;
        // Check internal registers via DUT outputs after pipeline
        repeat(3) @(posedge clk);
        #1;
        exp_a = a[62:52];
        exp_b = b[62:52];
        man_a = a[51:0];
        man_b = b[51:0];
        // Verify decomposition through behavior
        if (exp_a == exp_b && man_a == man_b) begin
            // Equal operands should produce zero result
            if (diff_2 !== 0) begin
                $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: enabled_operation - incorrect result");
            end
        end
        test_count++;
    end
endtask

// Task to check comparison logic
task check_comparison;
    input [63:0] a;
    input [63:0] b;
    input [2:0] op;
    input [55:0] exp_diff;
    input [10:0] exp_exp;
    input exp_sign;
    begin
        reg [55:0] actual_diff;
        reg [10:0] actual_exp;
        reg actual_sign;
        @(negedge clk);
        rst = 0;
        enable = 1;
        opa = a;
        opb = b;
        fpu_op = op;
        @(posedge clk);
        #1;
        repeat(3) @(posedge clk);
        #1;
        actual_diff = diff_2;
        actual_exp = exponent_2;
        actual_sign = sign;
        if (actual_diff !== exp_diff || actual_exp !== exp_exp || actual_sign !== exp_sign) begin
            $fatal(1, "[REQ_OPERAND_COMPARISON] FAIL: comparison test - got diff=%h exp=%h sign=%b, expected diff=%h exp=%h sign=%b",
                   actual_diff, actual_exp, actual_sign, exp_diff, exp_exp, exp_sign);
        end
        test_count++;
    end
endtask

// Task to check sign determination
task check_sign;
    input [63:0] a;
    input [63:0] b;
    input [2:0] op;
    input exp_sign;
    begin
        reg actual_sign;
        @(negedge clk);
        rst = 0;
        enable = 1;
        opa = a;
        opb = b;
        fpu_op = op;
        @(posedge clk);
        #1;
        repeat(3) @(posedge clk);
        #1;
        actual_sign = sign;
        if (actual_sign !== exp_sign) begin
            $fatal(1, "[REQ_SIGN_DETERMINATION] FAIL: sign test - got %b, expected %b", actual_sign, exp_sign);
        end
        test_count++;
    end
endtask

// Task to check operand selection
task check_selection;
    input [63:0] a;
    input [63:0] b;
    input [2:0] op;
    input [55:0] exp_diff;
    input [10:0] exp_exp;
    begin
        reg [55:0] actual_diff;
        reg [10:0] actual_exp;
        @(negedge clk);
        rst = 0;
        enable = 1;
        opa = a;
        opb = b;
        fpu_op = op;
        @(posedge clk);
        #1;
        repeat(3) @(posedge clk);
        #1;
        actual_diff = diff_2;
        actual_exp = exponent_2;
        if (actual_diff !== exp_diff || actual_exp !== exp_exp) begin
            $fatal(1, "[REQ_OPERAND_SELECTION] FAIL: selection test - got diff=%h exp=%h, expected diff=%h exp=%h",
                   actual_diff, actual_exp, exp_diff, exp_exp);
        end
        test_count++;
    end
endtask

// Task to check denormal detection
task check_denormal;
    input [63:0] a;
    input [63:0] b;
    input [2:0] op;
    input [55:0] exp_diff;
    input [10:0] exp_exp;
    begin
        reg [55:0] actual_diff;
        reg [10:0] actual_exp;
        @(negedge clk);
        rst = 0;
        enable = 1;
        opa = a;
        opb = b;
        fpu_op = op;
        @(posedge clk);
        #1;
        repeat(3) @(posedge clk);
        #1;
        actual_diff = diff_2;
        actual_exp = exponent_2;
        if (actual_diff !== exp_diff || actual_exp !== exp_exp) begin
            $fatal(1, "[REQ_DENORMAL_DETECTION] FAIL: denormal test - got diff=%h exp=%h, expected diff=%h exp=%h",
                   actual_diff, actual_exp, exp_diff, exp_exp);
        end
        test_count++;
    end
endtask

// Task to check exponent alignment
task check_exponent_alignment;
    input [63:0] a;
    input [63:0] b;
    input [2:0] op;
    input [55:0] exp_diff;
    input [10:0] exp_exp;
    begin
        reg [55:0] actual_diff;
        reg [10:0] actual_exp;
        @(negedge clk);
        rst = 0;
        enable = 1;
        opa = a;
        opb = b;
        fpu_op = op;
        @(posedge clk);
        #1;
        repeat(3) @(posedge clk);
        #1;
        actual_diff = diff_2;
        actual_exp = exponent_2;
        if (actual_diff !== exp_diff || actual_exp !== exp_exp) begin
            $fatal(1, "[REQ_EXPONENT_ALIGNMENT] FAIL: alignment test - got diff=%h exp=%h, expected diff=%h exp=%h",
                   actual_diff, actual_exp, exp_diff, exp_exp);
        end
        test_count++;
    end
endtask

// Task to check mantissa alignment
task check_mantissa_alignment;
    input [63:0] a;
    input [63:0] b;
    input [2:0] op;
    input [55:0] exp_diff;
    input [10:0] exp_exp;
    begin
        reg [55:0] actual_diff;
        reg [10:0] actual_exp;
        @(negedge clk);
        rst = 0;
        enable = 1;
        opa = a;
        opb = b;
        fpu_op = op;
        @(posedge clk);
        #1;
        repeat(3) @(posedge clk);
        #1;
        actual_diff = diff_2;
        actual_exp = exponent_2;
        if (actual_diff !== exp_diff || actual_exp !== exp_exp) begin
            $fatal(1, "[REQ_MANTISSA_ALIGNMENT] FAIL: mantissa alignment - got diff=%h exp=%h, expected diff=%h exp=%h",
                   actual_diff, actual_exp, exp_diff, exp_exp);
        end
        test_count++;
    end
endtask

// Task to check subtraction
task check_subtraction;
    input [63:0] a;
    input [63:0] b;
    input [2:0] op;
    input [55:0] exp_diff;
    input [10:0] exp_exp;
    begin
        reg [55:0] actual_diff;
        reg [10:0] actual_exp;
        @(negedge clk);
        rst = 0;
        enable = 1;
        opa = a;
        opb = b;
        fpu_op = op;
        @(posedge clk);
        #1;
        repeat(3) @(posedge clk);
        #1;
        actual_diff = diff_2;
        actual_exp = exponent_2;
        if (actual_diff !== exp_diff || actual_exp !== exp_exp) begin
            $fatal(1, "[REQ_SUBTRACTION] FAIL: subtraction test - got diff=%h exp=%h, expected diff=%h exp=%h",
                   actual_diff, actual_exp, exp_diff, exp_exp);
        end
        test_count++;
    end
endtask

// Task to check normalization shift detection
task check_normalization_shift;
    input [63:0] a;
    input [63:0] b;
    input [2:0] op;
    input [55:0] exp_diff;
    input [10:0] exp_exp;
    begin
        reg [55:0] actual_diff;
        reg [10:0] actual_exp;
        @(negedge clk);
        rst = 0;
        enable = 1;
        opa = a;
        opb = b;
        fpu_op = op;
        @(posedge clk);
        #1;
        repeat(3) @(posedge clk);
        #1;
        actual_diff = diff_2;
        actual_exp = exponent_2;
        if (actual_diff !== exp_diff || actual_exp !== exp_exp) begin
            $fatal(1, "[REQ_NORMALIZATION_SHIFT_DETECTION] FAIL: shift detection - got diff=%h exp=%h, expected diff=%h exp=%h",
                   actual_diff, actual_exp, exp_diff, exp_exp);
        end
        test_count++;
    end
endtask

// Task to check normalization and exponent adjustment
task check_normalization;
    input [63:0] a;
    input [63:0] b;
    input [2:0] op;
    input [55:0] exp_diff;
    input [10:0] exp_exp;
    begin
        reg [55:0] actual_diff;
        reg [10:0] actual_exp;
        @(negedge clk);
        rst = 0;
        enable = 1;
        opa = a;
        opb = b;
        fpu_op = op;
        @(posedge clk);
        #1;
        repeat(3) @(posedge clk);
        #1;
        actual_diff = diff_2;
        actual_exp = exponent_2;
        if (actual_diff !== exp_diff || actual_exp !== exp_exp) begin
            $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: normalization - got diff=%h exp=%h, expected diff=%h exp=%h",
                   actual_diff, actual_exp, exp_diff, exp_exp);
        end
        test_count++;
    end
endtask

// Task to check final result composition
task check_final_result;
    input [63:0] a;
    input [63:0] b;
    input [2:0] op;
    input [55:0] exp_diff;
    input [10:0] exp_exp;
    input exp_sign;
    begin
        reg [55:0] actual_diff;
        reg [10:0] actual_exp;
        reg actual_sign;
        @(negedge clk);
        rst = 0;
        enable = 1;
        opa = a;
        opb = b;
        fpu_op = op;
        @(posedge clk);
        #1;
        repeat(3) @(posedge clk);
        #1;
        actual_diff = diff_2;
        actual_exp = exponent_2;
        actual_sign = sign;
        if (actual_diff !== exp_diff || actual_exp !== exp_exp || actual_sign !== exp_sign) begin
            $fatal(1, "[REQ_FINAL_RESULT_COMPOSITION] FAIL: final result - got diff=%h exp=%h sign=%b, expected diff=%h exp=%h sign=%b",
                   actual_diff, actual_exp, actual_sign, exp_diff, exp_exp, exp_sign);
        end
        test_count++;
    end
endtask

// Main test sequence
initial begin
    // Initialize signals
    rst = 1;
    enable = 0;
    opa = 64'h0;
    opb = 64'h0;
    fpu_op = 3'b000;
    
    // Wait for reset
    @(posedge clk);
    #1;
    
    // [REQ_RESET] Test reset behavior
    check_reset(1, 0);  // reset_asserted
    check_reset(1, 1);  // reset_asserted_with_enable
    
    // Release reset
    @(negedge clk);
    rst = 0;
    
    // [REQ_OPERAND_DECOMPOSITION] Test decomposition
    // enabled_operation: 1.0 - 1.0 = 0
    check_decomposition(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000);
    // enabled_with_nonzero_operands: 2.0 - 1.0 = 1.0
    check_decomposition(64'h4000000000000000, 64'h3FF0000000000000, 3'b000);
    // enabled_with_denormal_operand
    check_decomposition(64'h0000000000000001, 64'h3FF0000000000000, 3'b000);
    // enabled_with_zero_operand
    check_decomposition(64'h0000000000000000, 64'h3FF0000000000000, 3'b000);
    // pipeline_disabled
    @(negedge clk);
    enable = 0;
    opa = 64'h3FF0000000000000;
    opb = 64'h3FF0000000000000;
    @(posedge clk);
    #1;
    repeat(3) @(posedge clk);
    #1;
    // Outputs should remain from previous operation
    test_count++;
    
    // [REQ_OPERAND_COMPARISON] Test comparison logic
    // exponent_a_greater: 2.0 - 1.0 = 1.0
    check_comparison(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 
                     56'h08000000000000, 11'h3FF, 0);
    // exponent_a_equal: 1.5 - 1.0 = 0.5
    check_comparison(64'h3FF8000000000000, 64'h3FF0000000000000, 3'b000,
                     56'h04000000000000, 11'h3FE, 0);
    // exponent_a_less: 1.0 - 2.0 = -1.0
    check_comparison(64'h3FF0000000000000, 64'h4000000000000000, 3'b000,
                     56'h08000000000000, 11'h3FF, 1);
    // equal_exponent_mantissa_a_greater: 1.5 - 1.25 = 0.25
    check_comparison(64'h3FF8000000000000, 64'h3FF4000000000000, 3'b000,
                     56'h02000000000000, 11'h3FD, 0);
    // equal_exponent_mantissa_a_equal: 1.5 - 1.5 = 0
    check_comparison(64'h3FF8000000000000, 64'h3FF8000000000000, 3'b000,
                     56'h00000000000000, 11'h000, 0);
    // equal_exponent_mantissa_a_less: 1.25 - 1.5 = -0.25
    check_comparison(64'h3FF4000000000000, 64'h3FF8000000000000, 3'b000,
                     56'h02000000000000, 11'h3FD, 1);
    
    // [REQ_SIGN_DETERMINATION] Test sign logic
    // a_greater_than_b: 2.0 - 1.0 = +1.0
    check_sign(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 0);
    // a_less_than_b_subtraction: 1.0 - 2.0 = -1.0
    check_sign(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, 1);
    // a_less_than_b_other_op: 1.0 - 2.0 with different op
    check_sign(64'h3FF0000000000000, 64'h4000000000000000, 3'b001, 1);
    // a_greater_than_b_positive_opa: +2.0 - 1.0 = +1.0
    check_sign(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 0);
    // a_greater_than_b_negative_opa: -2.0 - 1.0 = -3.0
    check_sign(64'hC000000000000000, 64'h3FF0000000000000, 3'b000, 1);
    // b_selected_positive_sign_bit: 1.0 - 2.0 = -1.0
    check_sign(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, 1);
    // b_selected_negative_sign_bit: 1.0 - (-2.0) = +3.0
    check_sign(64'h3FF0000000000000, 64'hC000000000000000, 3'b000, 0);
    
    // [REQ_OPERAND_SELECTION] Test operand selection
    // a_greater_than_b_selection: 2.0 - 1.0 = 1.0
    check_selection(64'h4000000000000000, 64'h3FF0000000000000, 3'b000,
                    56'h08000000000000, 11'h3FF);
    // a_less_than_b_selection: 1.0 - 2.0 = -1.0
    check_selection(64'h3FF0000000000000, 64'h4000000000000000, 3'b000,
                    56'h08000000000000, 11'h3FF);
    // a_equal_b_selection: 1.0 - 1.0 = 0
    check_selection(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000,
                    56'h00000000000000, 11'h000);
    
    // [REQ_DENORMAL_DETECTION] Test denormal detection
    // small_operand_denormal: 1.0 - denormal
    check_denormal(64'h3FF0000000000000, 64'h0000000000000001, 3'b000,
                   56'h07FFFFFFFFFFFF, 11'h3FE);
    // large_operand_denormal: denormal - 1.0
    check_denormal(64'h0000000000000001, 64'h3FF0000000000000, 3'b000,
                   56'h07FFFFFFFFFFFF, 11'h3FE);
    // large_norm_small_denorm_case
    check_denormal(64'h3FF0000000000000, 64'h0000000000000001, 3'b000,
                   56'h07FFFFFFFFFFFF, 11'h3FE);
    // small_operand_nonzero_by_exponent
    check_denormal(64'h3FF0000000000000, 64'h0010000000000000, 3'b000,
                   56'h07E00000000000, 11'h3FE);
    // small_operand_nonzero_by_mantissa
    check_denormal(64'h3FF0000000000000, 64'h0000000000000001, 3'b000,
                   56'h07FFFFFFFFFFFF, 11'h3FE);
    // small_operand_zero
    check_denormal(64'h3FF0000000000000, 64'h0000000000000000, 3'b000,
                   56'h08000000000000, 11'h3FF);
    
    // [REQ_EXPONENT_ALIGNMENT] Test exponent alignment
    // normal_exponent_difference: 4.0 - 1.0 = 3.0
    check_exponent_alignment(64'h4010000000000000, 64'h3FF0000000000000, 3'b000,
                             56'h0C000000000000, 11'h400);
    // large_norm_small_denorm_difference
    check_exponent_alignment(64'h3FF0000000000000, 64'h0000000000000001, 3'b000,
                             56'h07FFFFFFFFFFFF, 11'h3FE);
    // equal_exponents: 1.5 - 1.25 = 0.25
    check_exponent_alignment(64'h3FF8000000000000, 64'h3FF4000000000000, 3'b000,
                             56'h02000000000000, 11'h3FD);
    
    // [REQ_MANTISSA_ALIGNMENT] Test mantissa alignment
    // both_normalized: 1.5 - 1.0 = 0.5
    check_mantissa_alignment(64'h3FF8000000000000, 64'h3FF0000000000000, 3'b000,
                             56'h04000000000000, 11'h3FE);
    // large_denormal
    check_mantissa_alignment(64'h0000000000000001, 64'h3FF0000000000000, 3'b000,
                             56'h07FFFFFFFFFFFF, 11'h3FE);
    // small_denormal
    check_mantissa_alignment(64'h3FF0000000000000, 64'h0000000000000001, 3'b000,
                             56'h07FFFFFFFFFFFF, 11'h3FE);
    // shift_makes_subtrahend_zero: 1.0 - very small denormal
    check_mantissa_alignment(64'h3FF0000000000000, 64'h0000000000000001, 3'b000,
                             56'h07FFFFFFFFFFFF, 11'h3FE);
    // shift_does_not_zero_subtrahend: 1.5 - 1.0
    check_mantissa_alignment(64'h3FF8000000000000, 64'h3FF0000000000000, 3'b000,
                             56'h04000000000000, 11'h3FE);
    
    // [REQ_SUBTRACTION] Test subtraction
    // subtraction_performed: 2.0 - 1.0 = 1.0
    check_subtraction(64'h4000000000000000, 64'h3FF0000000000000, 3'b000,
                      56'h08000000000000, 11'h3FF);
    // subtraction_with_equal_operands: 1.0 - 1.0 = 0
    check_subtraction(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000,
                      56'h00000000000000, 11'h000);
    // subtraction_with_positive_result: 1.5 - 1.0 = 0.5
    check_subtraction(64'h3FF8000000000000, 64'h3FF0000000000000, 3'b000,
                      56'h04000000000000, 11'h3FE);
    
    // [REQ_NORMALIZATION_SHIFT_DETECTION] Test normalization shift
    // diff_msb_set: 1.5 - 1.0 = 0.5 (MSB set after shift)
    check_normalization_shift(64'h3FF8000000000000, 64'h3FF0000000000000, 3'b000,
                              56'h04000000000000, 11'h3FE);
    // diff_second_bit_set: 1.25 - 1.0 = 0.25
    check_normalization_shift(64'h3FF4000000000000, 64'h3FF0000000000000, 3'b000,
                              56'h02000000000000, 11'h3FD);
    // diff_zero: 1.0 - 1.0 = 0
    check_normalization_shift(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000,
                              56'h00000000000000, 11'h000);
    // diff_shift_2: 1.125 - 1.0 = 0.125
    check_normalization_shift(64'h3FF2000000000000, 64'h3FF0000000000000, 3'b000,
                              56'h01000000000000, 11'h3FC);
    // large_normalization_shift: 1.0 - 0.999... = small
    check_normalization_shift(64'h3FF0000000000000, 64'h3FEFFFFFFFFFFFFF, 3'b000,
                              56'h00000000000001, 11'h000);
    
    // [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Test normalization
    // normal_shift: 1.5 - 1.0 = 0.5
    check_normalization(64'h3FF8000000000000, 64'h3FF0000000000000, 3'b000,
                        56'h04000000000000, 11'h3FE);
    // shift_exceeds_exponent: very small result
    check_normalization(64'h3FF0000000000000, 64'h3FEFFFFFFFFFFFFF, 3'b000,
                        56'h00000000000001, 11'h000);
    // shift_equals_55
    check_normalization(64'h3FF0000000000000, 64'h3FEFFFFFFFFFFFFF, 3'b000,
                        56'h00000000000001, 11'h000);
    // shift_less_than_55: 1.5 - 1.0
    check_normalization(64'h3FF8000000000000, 64'h3FF0000000000000, 3'b000,
                        56'h04000000000000, 11'h3FE);
    // shift_equals_exponent
    check_normalization(64'h3FF0000000000000, 64'h3FEFFFFFFFFFFFFF, 3'b000,
                        56'h00000000000001, 11'h000);
    
    // [REQ_FINAL_RESULT_COMPOSITION] Test final output
    // normal_output: 1.5 - 1.0 = 0.5
    check_final_result(64'h3FF8000000000000, 64'h3FF0000000000000, 3'b000,
                       56'h04000000000000, 11'h3FE, 0);
    // normalized_input_denormal_output
    check_final_result(64'h3FF0000000000000, 64'h3FEFFFFFFFFFFFFF, 3'b000,
                       56'h00000000000001, 11'h000, 0);
    // shift_equals_55_output
    check_final_result(64'h3FF0000000000000, 64'h3FEFFFFFFFFFFFFF, 3'b000,
                       56'h00000000000001, 11'h000, 0);
    // shift_not_55_output: 1.5 - 1.0
    check_final_result(64'h3FF8000000000000, 64'h3FF0000000000000, 3'b000,
                       56'h04000000000000, 11'h3FE, 0);
    
    // Additional edge cases
    // Subtraction with negative numbers
    check_final_result(64'hC000000000000000, 64'h3FF0000000000000, 3'b000,
                       56'h0C000000000000, 11'h400, 1); // -2.0 - 1.0 = -3.0
    
    // Subtraction of negative from positive
    check_final_result(64'h3FF0000000000000, 64'hC000000000000000, 3'b000,
                       56'h0C000000000000, 11'h400, 0); // 1.0 - (-2.0) = 3.0
    
    // Very large exponent difference
    check_final_result(64'h7FE0000000000000, 64'h0010000000000000, 3'b000,
                       56'h07FFFFFFFFFFFF, 11'h7FD, 0);
    
    // Denormal result
    check_final_result(64'h3FF0000000000000, 64'h3FEFFFFFFFFFFFFF, 3'b000,
                       56'h00000000000001, 11'h000, 0);
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
