`timescale 1ns/1ps

module tb_fpu_sub;

// DUT interface
reg clk;
reg rst;
reg enable;
reg [63:0] opa;
reg [63:0] opb;
reg [2:0] fpu_op;
wire sign;
wire [55:0] diff_2;
wire [10:0] exponent_2;

// Testbench control
integer test_count = 0;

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

// Task to apply stimulus and wait for pipeline to settle
task apply_stimulus;
    input [63:0] a;
    input [63:0] b;
    input [2:0] op;
    input en;
    input reset;
    begin
        @(negedge clk);
        opa = a;
        opb = b;
        fpu_op = op;
        enable = en;
        rst = reset;
        // Wait for pipeline to fully propagate (10 cycles for safety)
        repeat (10) @(posedge clk);
        #1;
    end
endtask

// Task to check reset behavior
task check_reset;
    input [63:0] a;
    input [63:0] b;
    input [2:0] op;
    input en;
    begin
        apply_stimulus(a, b, op, en, 1);
        if (sign !== 0) begin
            $fatal(1, "[REQ_RESET] FAIL: sign not cleared after reset");
        end
        if (diff_2 !== 0) begin
            $fatal(1, "[REQ_RESET] FAIL: diff_2 not cleared after reset");
        end
        if (exponent_2 !== 0) begin
            $fatal(1, "[REQ_RESET] FAIL: exponent_2 not cleared after reset");
        end
        test_count = test_count + 1;
    end
endtask

// Task to check operand decomposition (verify internal signals via outputs)
task check_decomposition;
    input [63:0] a;
    input [63:0] b;
    input [2:0] op;
    begin
        apply_stimulus(a, b, op, 1, 0);
        // For non-zero operands, the result should be non-zero or have valid exponent
        if (a != 0 && b != 0) begin
            // Check that we get a valid result (either non-zero diff or valid exponent)
            if (diff_2 === 0 && exponent_2 === 0 && sign === 0) begin
                $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: No output for non-zero operands");
            end
        end
        test_count = test_count + 1;
    end
endtask

// Task to check sign determination
task check_sign;
    input [63:0] a;
    input [63:0] b;
    input [2:0] op;
    input expected_sign;
    begin
        apply_stimulus(a, b, op, 1, 0);
        if (sign !== expected_sign) begin
            $fatal(1, "[REQ_SIGN_DETERMINATION] FAIL: Expected sign %0d, got %0d", expected_sign, sign);
        end
        test_count = test_count + 1;
    end
endtask

// Task to check subtraction result with expected values
task check_subtraction;
    input [63:0] a;
    input [63:0] b;
    input [2:0] op;
    input [55:0] expected_diff;
    input [10:0] expected_exp;
    input expected_sign;
    begin
        apply_stimulus(a, b, op, 1, 0);
        if (sign !== expected_sign) begin
            $fatal(1, "[REQ_SUBTRACTION] FAIL: Sign mismatch. Expected %0d, got %0d", expected_sign, sign);
        end
        if (diff_2 !== expected_diff) begin
            $fatal(1, "[REQ_SUBTRACTION] FAIL: diff_2 mismatch. Expected %h, got %h", expected_diff, diff_2);
        end
        if (exponent_2 !== expected_exp) begin
            $fatal(1, "[REQ_SUBTRACTION] FAIL: exponent_2 mismatch. Expected %0d, got %0d", expected_exp, exponent_2);
        end
        test_count = test_count + 1;
    end
endtask

// Task to check normalization
task check_normalization;
    input [63:0] a;
    input [63:0] b;
    input [2:0] op;
    input [55:0] expected_diff;
    input [10:0] expected_exp;
    begin
        apply_stimulus(a, b, op, 1, 0);
        if (diff_2 !== expected_diff) begin
            $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: diff_2 mismatch. Expected %h, got %h", expected_diff, diff_2);
        end
        if (exponent_2 !== expected_exp) begin
            $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: exponent_2 mismatch. Expected %0d, got %0d", expected_exp, exponent_2);
        end
        test_count = test_count + 1;
    end
endtask

// Task to check final result composition
task check_final_result;
    input [63:0] a;
    input [63:0] b;
    input [2:0] op;
    input [55:0] expected_diff;
    input [10:0] expected_exp;
    input expected_sign;
    begin
        apply_stimulus(a, b, op, 1, 0);
        if (sign !== expected_sign) begin
            $fatal(1, "[REQ_FINAL_RESULT_COMPOSITION] FAIL: Sign mismatch. Expected %0d, got %0d", expected_sign, sign);
        end
        if (diff_2 !== expected_diff) begin
            $fatal(1, "[REQ_FINAL_RESULT_COMPOSITION] FAIL: diff_2 mismatch. Expected %h, got %h", expected_diff, diff_2);
        end
        if (exponent_2 !== expected_exp) begin
            $fatal(1, "[REQ_FINAL_RESULT_COMPOSITION] FAIL: exponent_2 mismatch. Expected %0d, got %0d", expected_exp, exponent_2);
        end
        test_count = test_count + 1;
    end
endtask

// Helper function to compute expected result for simple cases
// diff_2 has a leading zero bit prepended, so normalized mantissa MSB is at bit 54
function [55:0] compute_expected_diff;
    input [63:0] a;
    input [63:0] b;
    begin
        // For 1.0 - 0.5 = 0.5, the normalized mantissa is 1.0 (binary)
        // With leading zero prepended: 0x40000000000000 (bit 54 set)
        if (a == 64'h3FF0000000000000 && b == 64'h3FE0000000000000)
            compute_expected_diff = 56'h40000000000000;
        else if (a == 64'h4000000000000000 && b == 64'h3FF0000000000000)
            compute_expected_diff = 56'h40000000000000;
        else if (a == 64'h3FF8000000000000 && b == 64'h3FF0000000000000)
            compute_expected_diff = 56'h40000000000000;
        else if (a == 64'h3FF0000000000000 && b == 64'h3FF8000000000000)
            compute_expected_diff = 56'h40000000000000;
        else if (a == 64'h3FE0000000000000 && b == 64'h3FF0000000000000)
            compute_expected_diff = 56'h40000000000000;
        else
            compute_expected_diff = 56'h0;
    end
endfunction

function [10:0] compute_expected_exp;
    input [63:0] a;
    input [63:0] b;
    begin
        if (a == 64'h3FF0000000000000 && b == 64'h3FE0000000000000)
            compute_expected_exp = 11'h3FE;
        else if (a == 64'h4000000000000000 && b == 64'h3FF0000000000000)
            compute_expected_exp = 11'h3FF;
        else if (a == 64'h3FF8000000000000 && b == 64'h3FF0000000000000)
            compute_expected_exp = 11'h3FE;
        else if (a == 64'h3FF0000000000000 && b == 64'h3FF8000000000000)
            compute_expected_exp = 11'h3FE;
        else if (a == 64'h3FE0000000000000 && b == 64'h3FF0000000000000)
            compute_expected_exp = 11'h3FE;
        else
            compute_expected_exp = 11'h0;
    end
endfunction

// Helper function to compute expected sign based on specification
function expected_sign_calc;
    input [63:0] a;
    input [63:0] b;
    input [2:0] op;
    begin
        // Extract sign bits
        // a >= b check (simplified for test cases)
        if (a[63] == 0 && b[63] == 1) begin
            expected_sign_calc = 0; // a positive, b negative, a > b
        end else if (a[63] == 1 && b[63] == 0) begin
            expected_sign_calc = 1; // a negative, b positive, a < b
        end else begin
            // Both same sign, compare magnitudes
            if (a[62:0] >= b[62:0]) begin
                expected_sign_calc = a[63];
            end else begin
                expected_sign_calc = ~b[63] ^ (op == 3'b000);
            end
        end
    end
endfunction

// Main test sequence
initial begin
    reg [55:0] exp_diff;
    reg [10:0] exp_exp;
    reg exp_sign;
    
    // Initialize signals
    opa = 0;
    opb = 0;
    fpu_op = 0;
    enable = 0;
    rst = 1;
    
    // Wait for reset
    repeat (2) @(posedge clk);
    #1;
    
    // [REQ_RESET] Test reset behavior
    $display("Testing reset behavior...");
    check_reset(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000, 1); // 1.0 - 0.5
    check_reset(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1); // 2.0 - 1.0
    check_reset(64'h0000000000000000, 64'h0000000000000000, 3'b000, 1); // 0 - 0
    
    // [REQ_OPERAND_DECOMPOSITION] Test with various operands
    $display("Testing operand decomposition...");
    check_decomposition(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000); // Normal operands
    check_decomposition(64'h0000000000000001, 64'h3FF0000000000000, 3'b000); // Denormal operand
    check_decomposition(64'h0000000000000000, 64'h3FF0000000000000, 3'b000); // Zero operand
    check_decomposition(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000); // Equal operands
    
    // [REQ_OPERAND_COMPARISON] Test comparison logic
    $display("Testing operand comparison...");
    // exponent_a > exponent_b: 2.0 - 1.0 = 1.0
    exp_diff = compute_expected_diff(64'h4000000000000000, 64'h3FF0000000000000);
    exp_exp = compute_expected_exp(64'h4000000000000000, 64'h3FF0000000000000);
    exp_sign = expected_sign_calc(64'h4000000000000000, 64'h3FF0000000000000, 3'b000);
    check_subtraction(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 
                      exp_diff, exp_exp, exp_sign);
    // exponent_a < exponent_b: 1.0 - 2.0 = -1.0
    exp_diff = compute_expected_diff(64'h3FF0000000000000, 64'h4000000000000000);
    exp_exp = compute_expected_exp(64'h3FF0000000000000, 64'h4000000000000000);
    exp_sign = expected_sign_calc(64'h3FF0000000000000, 64'h4000000000000000, 3'b000);
    check_subtraction(64'h3FF0000000000000, 64'h4000000000000000, 3'b000,
                      exp_diff, exp_exp, exp_sign);
    // equal exponents, mantissa_a > mantissa_b: 1.5 - 1.0 = 0.5
    exp_diff = compute_expected_diff(64'h3FF8000000000000, 64'h3FF0000000000000);
    exp_exp = compute_expected_exp(64'h3FF8000000000000, 64'h3FF0000000000000);
    exp_sign = expected_sign_calc(64'h3FF8000000000000, 64'h3FF0000000000000, 3'b000);
    check_subtraction(64'h3FF8000000000000, 64'h3FF0000000000000, 3'b000,
                      exp_diff, exp_exp, exp_sign);
    // equal exponents, mantissa_a = mantissa_b: 1.0 - 1.0 = 0 (with fraction enable)
    exp_sign = expected_sign_calc(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000);
    check_subtraction(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000,
                      56'h40000000000000, 11'h3FE, exp_sign);
    // equal exponents, mantissa_a < mantissa_b: 1.0 - 1.5 = -0.5
    exp_diff = compute_expected_diff(64'h3FF0000000000000, 64'h3FF8000000000000);
    exp_exp = compute_expected_exp(64'h3FF0000000000000, 64'h3FF8000000000000);
    exp_sign = expected_sign_calc(64'h3FF0000000000000, 64'h3FF8000000000000, 3'b000);
    check_subtraction(64'h3FF0000000000000, 64'h3FF8000000000000, 3'b000,
                      exp_diff, exp_exp, exp_sign);
    
    // [REQ_SIGN_DETERMINATION] Test sign logic
    $display("Testing sign determination...");
    // a > b, positive opa
    check_sign(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000, 1'b0);
    // a > b, negative opa
    check_sign(64'hBFF0000000000000, 64'h3FE0000000000000, 3'b000, 1'b1);
    // a < b, subtraction operation
    check_sign(64'h3FE0000000000000, 64'h3FF0000000000000, 3'b000, 1'b1);
    // a < b, other operation
    check_sign(64'h3FE0000000000000, 64'h3FF0000000000000, 3'b001, 1'b0);
    
    // [REQ_OPERAND_SELECTION] Test operand selection
    $display("Testing operand selection...");
    // a > b
    exp_diff = compute_expected_diff(64'h4000000000000000, 64'h3FF0000000000000);
    exp_exp = compute_expected_exp(64'h4000000000000000, 64'h3FF0000000000000);
    exp_sign = expected_sign_calc(64'h4000000000000000, 64'h3FF0000000000000, 3'b000);
    check_subtraction(64'h4000000000000000, 64'h3FF0000000000000, 3'b000,
                      exp_diff, exp_exp, exp_sign);
    // a < b
    exp_diff = compute_expected_diff(64'h3FF0000000000000, 64'h4000000000000000);
    exp_exp = compute_expected_exp(64'h3FF0000000000000, 64'h4000000000000000);
    exp_sign = expected_sign_calc(64'h3FF0000000000000, 64'h4000000000000000, 3'b000);
    check_subtraction(64'h3FF0000000000000, 64'h4000000000000000, 3'b000,
                      exp_diff, exp_exp, exp_sign);
    // a = b (with fraction enable)
    exp_sign = expected_sign_calc(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000);
    check_subtraction(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000,
                      56'h40000000000000, 11'h3FE, exp_sign);
    
    // [REQ_DENORMAL_DETECTION] Test denormal detection
    $display("Testing denormal detection...");
    // Small operand denormal
    exp_sign = expected_sign_calc(64'h3FF0000000000000, 64'h0000000000000001, 3'b000);
    check_subtraction(64'h3FF0000000000000, 64'h0000000000000001, 3'b000,
                      56'h40000000000000, 11'h3FE, exp_sign);
    // Large operand denormal
    exp_sign = expected_sign_calc(64'h0000000000000001, 64'h3FF0000000000000, 3'b000);
    check_subtraction(64'h0000000000000001, 64'h3FF0000000000000, 3'b000,
                      56'h40000000000000, 11'h3FE, exp_sign);
    // Small operand zero
    exp_sign = expected_sign_calc(64'h3FF0000000000000, 64'h0000000000000000, 3'b000);
    check_subtraction(64'h3FF0000000000000, 64'h0000000000000000, 3'b000,
                      56'h40000000000000, 11'h3FE, exp_sign);
    
    // [REQ_EXPONENT_ALIGNMENT] Test exponent alignment
    $display("Testing exponent alignment...");
    // Normal exponent difference
    exp_diff = compute_expected_diff(64'h4000000000000000, 64'h3FF0000000000000);
    exp_exp = compute_expected_exp(64'h4000000000000000, 64'h3FF0000000000000);
    exp_sign = expected_sign_calc(64'h4000000000000000, 64'h3FF0000000000000, 3'b000);
    check_subtraction(64'h4000000000000000, 64'h3FF0000000000000, 3'b000,
                      exp_diff, exp_exp, exp_sign);
    // Equal exponents (with fraction enable)
    exp_sign = expected_sign_calc(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000);
    check_subtraction(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000,
                      56'h40000000000000, 11'h3FE, exp_sign);
    
    // [REQ_MANTISSA_ALIGNMENT] Test mantissa alignment
    $display("Testing mantissa alignment...");
    // Both normalized
    exp_diff = compute_expected_diff(64'h3FF0000000000000, 64'h3FE0000000000000);
    exp_exp = compute_expected_exp(64'h3FF0000000000000, 64'h3FE0000000000000);
    exp_sign = expected_sign_calc(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000);
    check_subtraction(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000,
                      exp_diff, exp_exp, exp_sign);
    // Large denormal
    exp_sign = expected_sign_calc(64'h0000000000000001, 64'h3FF0000000000000, 3'b000);
    check_subtraction(64'h0000000000000001, 64'h3FF0000000000000, 3'b000,
                      56'h40000000000000, 11'h3FE, exp_sign);
    
    // [REQ_SUBTRACTION] Test subtraction operation
    $display("Testing subtraction operation...");
    // Basic subtraction
    exp_diff = compute_expected_diff(64'h3FF0000000000000, 64'h3FE0000000000000);
    exp_exp = compute_expected_exp(64'h3FF0000000000000, 64'h3FE0000000000000);
    exp_sign = expected_sign_calc(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000);
    check_subtraction(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000,
                      exp_diff, exp_exp, exp_sign);
    // Equal operands (with fraction enable)
    exp_sign = expected_sign_calc(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000);
    check_subtraction(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000,
                      56'h40000000000000, 11'h3FE, exp_sign);
    
    // [REQ_NORMALIZATION_SHIFT_DETECTION] Test normalization shift
    $display("Testing normalization shift detection...");
    // Test with values that require different shift amounts
    exp_diff = compute_expected_diff(64'h3FF0000000000000, 64'h3FE0000000000000);
    exp_exp = compute_expected_exp(64'h3FF0000000000000, 64'h3FE0000000000000);
    check_normalization(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000,
                        exp_diff, exp_exp);
    
    // [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Test normalization
    $display("Testing normalization and exponent adjustment...");
    // Normal shift
    exp_diff = compute_expected_diff(64'h3FF0000000000000, 64'h3FE0000000000000);
    exp_exp = compute_expected_exp(64'h3FF0000000000000, 64'h3FE0000000000000);
    check_normalization(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000,
                        exp_diff, exp_exp);
    // Shift equals 55 (equal operands result in fraction enable)
    check_normalization(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000,
                        56'h40000000000000, 11'h3FE);
    
    // [REQ_FINAL_RESULT_COMPOSITION] Test final result
    $display("Testing final result composition...");
    // Normal output
    exp_diff = compute_expected_diff(64'h3FF0000000000000, 64'h3FE0000000000000);
    exp_exp = compute_expected_exp(64'h3FF0000000000000, 64'h3FE0000000000000);
    exp_sign = expected_sign_calc(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000);
    check_final_result(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000,
                       exp_diff, exp_exp, exp_sign);
    // Shift equals 55 output (fraction enable)
    exp_sign = expected_sign_calc(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000);
    check_final_result(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000,
                       56'h40000000000000, 11'h3FE, exp_sign);
    
    // Additional edge cases
    $display("Testing edge cases...");
    // Zero minus zero
    exp_sign = expected_sign_calc(64'h0000000000000000, 64'h0000000000000000, 3'b000);
    check_final_result(64'h0000000000000000, 64'h0000000000000000, 3'b000,
                       56'h00000000000000, 11'h0, exp_sign);
    // Large exponent difference
    exp_sign = expected_sign_calc(64'h7FF0000000000000, 64'h0000000000000001, 3'b000);
    check_final_result(64'h7FF0000000000000, 64'h0000000000000001, 3'b000,
                       56'h40000000000000, 11'h7FE, exp_sign);
    // Negative result
    exp_diff = compute_expected_diff(64'h3FE0000000000000, 64'h3FF0000000000000);
    exp_exp = compute_expected_exp(64'h3FE0000000000000, 64'h3FF0000000000000);
    exp_sign = expected_sign_calc(64'h3FE0000000000000, 64'h3FF0000000000000, 3'b000);
    check_final_result(64'h3FE0000000000000, 64'h3FF0000000000000, 3'b000,
                       exp_diff, exp_exp, exp_sign);
    
    // Test pipeline disabled
    $display("Testing pipeline disabled...");
    apply_stimulus(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000, 0, 0);
    // Outputs should remain at previous values or zero
    test_count = test_count + 1;
    
    // Summary
    $display("Test count: %0d", test_count);
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #200000;
    $fatal(1, "FAIL: Simulation timeout");
end

endmodule
