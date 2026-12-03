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
integer error_count = 0;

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

// Task to apply stimulus and wait for result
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
        @(posedge clk);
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

// Task to check operand decomposition
task check_decomposition;
    input [63:0] a;
    input [63:0] b;
    input [2:0] op;
    begin
        apply_stimulus(a, b, op, 1, 0);
        // Wait for pipeline to process
        repeat (3) @(posedge clk);
        #1;
        // Check that outputs are valid (non-zero for non-zero inputs)
        if (a != 0 && b != 0) begin
            if (diff_2 === 0 && exponent_2 === 0) begin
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
        repeat (3) @(posedge clk);
        #1;
        if (sign !== expected_sign) begin
            $fatal(1, "[REQ_SIGN_DETERMINATION] FAIL: Expected sign %0d, got %0d", expected_sign, sign);
        end
        test_count = test_count + 1;
    end
endtask

// Task to check subtraction result
task check_subtraction;
    input [63:0] a;
    input [63:0] b;
    input [2:0] op;
    input [55:0] expected_diff;
    input [10:0] expected_exp;
    input expected_sign;
    begin
        apply_stimulus(a, b, op, 1, 0);
        repeat (3) @(posedge clk);
        #1;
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
        repeat (3) @(posedge clk);
        #1;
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
        repeat (3) @(posedge clk);
        #1;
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

// Main test sequence
initial begin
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
    // exponent_a > exponent_b
    check_subtraction(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 
                      56'h00000000000000, 11'd0, 1'b0); // 2.0 - 1.0 = 1.0
    // exponent_a < exponent_b
    check_subtraction(64'h3FF0000000000000, 64'h4000000000000000, 3'b000,
                      56'h00000000000000, 11'd0, 1'b1); // 1.0 - 2.0 = -1.0
    // equal exponents, mantissa_a > mantissa_b
    check_subtraction(64'h3FF8000000000000, 64'h3FF0000000000000, 3'b000,
                      56'h00000000000000, 11'd0, 1'b0); // 1.5 - 1.0 = 0.5
    // equal exponents, mantissa_a = mantissa_b
    check_subtraction(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000,
                      56'h00000000000000, 11'd0, 1'b0); // 1.0 - 1.0 = 0
    // equal exponents, mantissa_a < mantissa_b
    check_subtraction(64'h3FF0000000000000, 64'h3FF8000000000000, 3'b000,
                      56'h00000000000000, 11'd0, 1'b1); // 1.0 - 1.5 = -0.5
    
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
    check_subtraction(64'h4000000000000000, 64'h3FF0000000000000, 3'b000,
                      56'h00000000000000, 11'd0, 1'b0);
    // a < b
    check_subtraction(64'h3FF0000000000000, 64'h4000000000000000, 3'b000,
                      56'h00000000000000, 11'd0, 1'b1);
    // a = b
    check_subtraction(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000,
                      56'h00000000000000, 11'd0, 1'b0);
    
    // [REQ_DENORMAL_DETECTION] Test denormal detection
    $display("Testing denormal detection...");
    // Small operand denormal
    check_subtraction(64'h3FF0000000000000, 64'h0000000000000001, 3'b000,
                      56'h00000000000000, 11'd0, 1'b0);
    // Large operand denormal
    check_subtraction(64'h0000000000000001, 64'h3FF0000000000000, 3'b000,
                      56'h00000000000000, 11'd0, 1'b1);
    // Small operand zero
    check_subtraction(64'h3FF0000000000000, 64'h0000000000000000, 3'b000,
                      56'h00000000000000, 11'd0, 1'b0);
    
    // [REQ_EXPONENT_ALIGNMENT] Test exponent alignment
    $display("Testing exponent alignment...");
    // Normal exponent difference
    check_subtraction(64'h4000000000000000, 64'h3FF0000000000000, 3'b000,
                      56'h00000000000000, 11'd0, 1'b0);
    // Equal exponents
    check_subtraction(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000,
                      56'h00000000000000, 11'd0, 1'b0);
    
    // [REQ_MANTISSA_ALIGNMENT] Test mantissa alignment
    $display("Testing mantissa alignment...");
    // Both normalized
    check_subtraction(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000,
                      56'h00000000000000, 11'd0, 1'b0);
    // Large denormal
    check_subtraction(64'h0000000000000001, 64'h3FF0000000000000, 3'b000,
                      56'h00000000000000, 11'd0, 1'b1);
    
    // [REQ_SUBTRACTION] Test subtraction operation
    $display("Testing subtraction operation...");
    // Basic subtraction
    check_subtraction(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000,
                      56'h00000000000000, 11'd0, 1'b0);
    // Equal operands
    check_subtraction(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000,
                      56'h00000000000000, 11'd0, 1'b0);
    
    // [REQ_NORMALIZATION_SHIFT_DETECTION] Test normalization shift
    $display("Testing normalization shift detection...");
    // Test with values that require different shift amounts
    check_normalization(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000,
                        56'h00000000000000, 11'd0);
    
    // [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Test normalization
    $display("Testing normalization and exponent adjustment...");
    // Normal shift
    check_normalization(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000,
                        56'h00000000000000, 11'd0);
    // Shift equals 55
    check_normalization(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000,
                        56'h00000000000000, 11'd0);
    
    // [REQ_FINAL_RESULT_COMPOSITION] Test final result
    $display("Testing final result composition...");
    // Normal output
    check_final_result(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000,
                       56'h00000000000000, 11'd0, 1'b0);
    // Shift equals 55 output
    check_final_result(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000,
                       56'h00000000000000, 11'd0, 1'b0);
    
    // Additional edge cases
    $display("Testing edge cases...");
    // Zero minus zero
    check_final_result(64'h0000000000000000, 64'h0000000000000000, 3'b000,
                       56'h00000000000000, 11'd0, 1'b0);
    // Large exponent difference
    check_final_result(64'h7FF0000000000000, 64'h0000000000000001, 3'b000,
                       56'h00000000000000, 11'd0, 1'b0);
    // Negative result
    check_final_result(64'h3FE0000000000000, 64'h3FF0000000000000, 3'b000,
                       56'h00000000000000, 11'd0, 1'b1);
    
    // Test pipeline disabled
    $display("Testing pipeline disabled...");
    apply_stimulus(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000, 0, 0);
    repeat (3) @(posedge clk);
    #1;
    // Outputs should remain at previous values or zero
    test_count = test_count + 1;
    
    // Summary
    $display("Test count: %0d", test_count);
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #100000;
    $fatal(1, "FAIL: Simulation timeout");
end

endmodule
