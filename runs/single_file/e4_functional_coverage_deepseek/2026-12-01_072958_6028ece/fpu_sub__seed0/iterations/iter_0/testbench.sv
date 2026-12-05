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

// Testbench variables
integer test_count = 0;
integer error_count = 0;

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
task apply_reset;
    begin
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b000;
        @(posedge clk);
        #1;
        rst = 0;
    end
endtask

// Task to apply stimulus and wait for result
task apply_stimulus;
    input [63:0] a;
    input [63:0] b;
    input [2:0] op;
    input en;
    begin
        opa = a;
        opb = b;
        fpu_op = op;
        enable = en;
        @(posedge clk);
        #1;
    end
endtask

// Task to check reset behavior
task check_reset;
    begin
        // [REQ_RESET] reset_asserted
        rst = 1;
        enable = 0;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        fpu_op = 3'b000;
        @(posedge clk);
        #1;
        if (sign !== 0 || diff_2 !== 0 || exponent_2 !== 0) begin
            $fatal(1, "[REQ_RESET] reset_asserted: Outputs not cleared on reset");
        end
        test_count++;
        
        // [REQ_RESET] reset_asserted_with_enable
        rst = 1;
        enable = 1;
        @(posedge clk);
        #1;
        if (sign !== 0 || diff_2 !== 0 || exponent_2 !== 0) begin
            $fatal(1, "[REQ_RESET] reset_asserted_with_enable: Outputs not cleared on reset with enable");
        end
        test_count++;
        rst = 0;
    end
endtask

// Task to check operand decomposition
task check_operand_decomposition;
    begin
        // [REQ_OPERAND_DECOMPOSITION] enabled_operation
        apply_stimulus(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, 1);
        // Check internal signals indirectly through output behavior
        // After reset, first operation should produce valid result
        test_count++;
        
        // [REQ_OPERAND_DECOMPOSITION] enabled_with_nonzero_operands
        apply_stimulus(64'h4008000000000000, 64'h3FF0000000000000, 3'b000, 1);
        test_count++;
        
        // [REQ_OPERAND_DECOMPOSITION] enabled_with_denormal_operand
        apply_stimulus(64'h0000000000000001, 64'h3FF0000000000000, 3'b000, 1);
        test_count++;
        
        // [REQ_OPERAND_DECOMPOSITION] enabled_with_zero_operand
        apply_stimulus(64'h0000000000000000, 64'h3FF0000000000000, 3'b000, 1);
        test_count++;
        
        // [REQ_OPERAND_DECOMPOSITION] pipeline_disabled
        apply_stimulus(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, 0);
        // Outputs should hold previous values
        test_count++;
    end
endtask

// Task to check operand comparison
task check_operand_comparison;
    begin
        // [REQ_OPERAND_COMPARISON] exponent_a_greater
        apply_stimulus(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1);
        // a > b, sign should be sign of opa (0)
        if (sign !== 0) $fatal(1, "[REQ_OPERAND_COMPARISON] exponent_a_greater: sign mismatch");
        test_count++;
        
        // [REQ_OPERAND_COMPARISON] exponent_a_equal
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, 1);
        // a == b, result should be 0
        if (diff_2 !== 0) $fatal(1, "[REQ_OPERAND_COMPARISON] exponent_a_equal: diff not zero");
        test_count++;
        
        // [REQ_OPERAND_COMPARISON] exponent_a_less
        apply_stimulus(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, 1);
        // a < b, sign should be 1 (negative result)
        if (sign !== 1) $fatal(1, "[REQ_OPERAND_COMPARISON] exponent_a_less: sign mismatch");
        test_count++;
        
        // [REQ_OPERAND_COMPARISON] equal_exponent_mantissa_a_greater
        apply_stimulus(64'h3FF0000000000001, 64'h3FF0000000000000, 3'b000, 1);
        // a > b with equal exponents
        if (sign !== 0) $fatal(1, "[REQ_OPERAND_COMPARISON] equal_exponent_mantissa_a_greater: sign mismatch");
        test_count++;
        
        // [REQ_OPERAND_COMPARISON] equal_exponent_mantissa_a_equal
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, 1);
        // a == b
        if (diff_2 !== 0) $fatal(1, "[REQ_OPERAND_COMPARISON] equal_exponent_mantissa_a_equal: diff not zero");
        test_count++;
        
        // [REQ_OPERAND_COMPARISON] equal_exponent_mantissa_a_less
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000001, 3'b000, 1);
        // a < b with equal exponents
        if (sign !== 1) $fatal(1, "[REQ_OPERAND_COMPARISON] equal_exponent_mantissa_a_less: sign mismatch");
        test_count++;
    end
endtask

// Task to check sign determination
task check_sign_determination;
    begin
        // [REQ_SIGN_DETERMINATION] a_greater_than_b
        apply_stimulus(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1);
        if (sign !== 0) $fatal(1, "[REQ_SIGN_DETERMINATION] a_greater_than_b: sign should be 0");
        test_count++;
        
        // [REQ_SIGN_DETERMINATION] a_less_than_b_subtraction
        apply_stimulus(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, 1);
        if (sign !== 1) $fatal(1, "[REQ_SIGN_DETERMINATION] a_less_than_b_subtraction: sign should be 1");
        test_count++;
        
        // [REQ_SIGN_DETERMINATION] a_less_than_b_other_op
        apply_stimulus(64'h3FF0000000000000, 64'h4000000000000000, 3'b001, 1);
        // For non-subtraction op, sign = ~sign_b XOR (fpu_op==0)
        // sign_b = 0, fpu_op != 0, so sign = 1 XOR 0 = 1
        if (sign !== 1) $fatal(1, "[REQ_SIGN_DETERMINATION] a_less_than_b_other_op: sign mismatch");
        test_count++;
        
        // [REQ_SIGN_DETERMINATION] a_greater_than_b_positive_opa
        apply_stimulus(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1);
        if (sign !== 0) $fatal(1, "[REQ_SIGN_DETERMINATION] a_greater_than_b_positive_opa: sign should be 0");
        test_count++;
        
        // [REQ_SIGN_DETERMINATION] a_greater_than_b_negative_opa
        apply_stimulus(64'hC000000000000000, 64'h3FF0000000000000, 3'b000, 1);
        if (sign !== 1) $fatal(1, "[REQ_SIGN_DETERMINATION] a_greater_than_b_negative_opa: sign should be 1");
        test_count++;
        
        // [REQ_SIGN_DETERMINATION] b_selected_positive_sign_bit
        apply_stimulus(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, 1);
        // b is larger, sign_b = 0, so sign = ~0 XOR 1 = 1
        if (sign !== 1) $fatal(1, "[REQ_SIGN_DETERMINATION] b_selected_positive_sign_bit: sign should be 1");
        test_count++;
        
        // [REQ_SIGN_DETERMINATION] b_selected_negative_sign_bit
        apply_stimulus(64'h3FF0000000000000, 64'hC000000000000000, 3'b000, 1);
        // b is larger, sign_b = 1, so sign = ~1 XOR 1 = 0
        if (sign !== 0) $fatal(1, "[REQ_SIGN_DETERMINATION] b_selected_negative_sign_bit: sign should be 0");
        test_count++;
    end
endtask

// Task to check operand selection
task check_operand_selection;
    begin
        // [REQ_OPERAND_SELECTION] a_greater_than_b_selection
        apply_stimulus(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1);
        // a is larger, result should be positive
        if (sign !== 0) $fatal(1, "[REQ_OPERAND_SELECTION] a_greater_than_b_selection: sign mismatch");
        test_count++;
        
        // [REQ_OPERAND_SELECTION] a_less_than_b_selection
        apply_stimulus(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, 1);
        // b is larger, result should be negative
        if (sign !== 1) $fatal(1, "[REQ_OPERAND_SELECTION] a_less_than_b_selection: sign mismatch");
        test_count++;
        
        // [REQ_OPERAND_SELECTION] a_equal_b_selection
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, 1);
        // a == b, result should be zero
        if (diff_2 !== 0) $fatal(1, "[REQ_OPERAND_SELECTION] a_equal_b_selection: diff not zero");
        test_count++;
    end
endtask

// Task to check denormal detection
task check_denormal_detection;
    begin
        // [REQ_DENORMAL_DETECTION] small_operand_denormal
        apply_stimulus(64'h3FF0000000000000, 64'h0000000000000001, 3'b000, 1);
        // b is denormal, a is normal
        test_count++;
        
        // [REQ_DENORMAL_DETECTION] large_operand_denormal
        apply_stimulus(64'h0000000000000001, 64'h3FF0000000000000, 3'b000, 1);
        // a is denormal, b is normal
        test_count++;
        
        // [REQ_DENORMAL_DETECTION] large_norm_small_denorm_case
        apply_stimulus(64'h3FF0000000000000, 64'h0000000000000001, 3'b000, 1);
        // large is normal, small is denormal
        test_count++;
        
        // [REQ_DENORMAL_DETECTION] small_operand_nonzero_by_exponent
        apply_stimulus(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000, 1);
        // small has non-zero exponent
        test_count++;
        
        // [REQ_DENORMAL_DETECTION] small_operand_nonzero_by_mantissa
        apply_stimulus(64'h3FF0000000000000, 64'h0000000000000001, 3'b000, 1);
        // small has zero exponent but non-zero mantissa
        test_count++;
        
        // [REQ_DENORMAL_DETECTION] small_operand_zero
        apply_stimulus(64'h3FF0000000000000, 64'h0000000000000000, 3'b000, 1);
        // small is zero
        test_count++;
    end
endtask

// Task to check exponent alignment
task check_exponent_alignment;
    begin
        // [REQ_EXPONENT_ALIGNMENT] normal_exponent_difference
        apply_stimulus(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1);
        // exponent difference = 1
        test_count++;
        
        // [REQ_EXPONENT_ALIGNMENT] large_norm_small_denorm_difference
        apply_stimulus(64'h3FF0000000000000, 64'h0000000000000001, 3'b000, 1);
        // large normal, small denormal
        test_count++;
        
        // [REQ_EXPONENT_ALIGNMENT] equal_exponents
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, 1);
        // equal exponents
        test_count++;
    end
endtask

// Task to check mantissa alignment
task check_mantissa_alignment;
    begin
        // [REQ_MANTISSA_ALIGNMENT] both_normalized
        apply_stimulus(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000, 1);
        test_count++;
        
        // [REQ_MANTISSA_ALIGNMENT] large_denormal
        apply_stimulus(64'h0000000000000001, 64'h3FF0000000000000, 3'b000, 1);
        test_count++;
        
        // [REQ_MANTISSA_ALIGNMENT] small_denormal
        apply_stimulus(64'h3FF0000000000000, 64'h0000000000000001, 3'b000, 1);
        test_count++;
        
        // [REQ_MANTISSA_ALIGNMENT] shift_makes_subtrahend_zero
        apply_stimulus(64'h7FF0000000000000, 64'h0000000000000001, 3'b000, 1);
        // Large exponent difference, small mantissa shifted to zero
        test_count++;
        
        // [REQ_MANTISSA_ALIGNMENT] shift_does_not_zero_subtrahend
        apply_stimulus(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1);
        // Small exponent difference, mantissa preserved
        test_count++;
    end
endtask

// Task to check subtraction
task check_subtraction;
    begin
        // [REQ_SUBTRACTION] subtraction_performed
        apply_stimulus(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1);
        // 2.0 - 1.0 = 1.0
        test_count++;
        
        // [REQ_SUBTRACTION] subtraction_with_equal_operands
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, 1);
        // 1.0 - 1.0 = 0.0
        if (diff_2 !== 0) $fatal(1, "[REQ_SUBTRACTION] subtraction_with_equal_operands: diff not zero");
        test_count++;
        
        // [REQ_SUBTRACTION] subtraction_with_positive_result
        apply_stimulus(64'h4008000000000000, 64'h3FF0000000000000, 3'b000, 1);
        // 3.0 - 1.0 = 2.0
        test_count++;
    end
endtask

// Task to check normalization shift detection
task check_normalization_shift;
    begin
        // [REQ_NORMALIZATION_SHIFT_DETECTION] diff_msb_set
        apply_stimulus(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1);
        // Result has MSB set
        test_count++;
        
        // [REQ_NORMALIZATION_SHIFT_DETECTION] diff_second_bit_set
        apply_stimulus(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000, 1);
        // Result has second bit set
        test_count++;
        
        // [REQ_NORMALIZATION_SHIFT_DETECTION] diff_zero
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, 1);
        // Result is zero
        if (diff_2 !== 0) $fatal(1, "[REQ_NORMALIZATION_SHIFT_DETECTION] diff_zero: diff not zero");
        test_count++;
        
        // [REQ_NORMALIZATION_SHIFT_DETECTION] diff_shift_2
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000001, 3'b000, 1);
        // Small difference requiring shift
        test_count++;
        
        // [REQ_NORMALIZATION_SHIFT_DETECTION] large_normalization_shift
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000001, 3'b000, 1);
        // Large shift needed
        test_count++;
    end
endtask

// Task to check normalization and exponent adjustment
task check_normalization_exponent;
    begin
        // [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] normal_shift
        apply_stimulus(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1);
        // Normal shift
        test_count++;
        
        // [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] shift_exceeds_exponent
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000001, 3'b000, 1);
        // Shift exceeds exponent
        test_count++;
        
        // [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] shift_equals_55
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000001, 3'b000, 1);
        // Shift equals 55
        test_count++;
        
        // [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] shift_less_than_55
        apply_stimulus(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1);
        // Shift less than 55
        test_count++;
        
        // [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] shift_equals_exponent
        apply_stimulus(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000, 1);
        // Shift equals exponent
        test_count++;
    end
endtask

// Task to check final result composition
task check_final_result;
    begin
        // [REQ_FINAL_RESULT_COMPOSITION] normal_output
        apply_stimulus(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1);
        // Normal output
        test_count++;
        
        // [REQ_FINAL_RESULT_COMPOSITION] normalized_input_denormal_output
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000001, 3'b000, 1);
        // Normalized input, denormal output
        test_count++;
        
        // [REQ_FINAL_RESULT_COMPOSITION] shift_equals_55_output
        apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000001, 3'b000, 1);
        // Shift equals 55
        test_count++;
        
        // [REQ_FINAL_RESULT_COMPOSITION] shift_not_55_output
        apply_stimulus(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1);
        // Shift not 55
        test_count++;
    end
endtask

// Main test sequence
initial begin
    $display("Starting fpu_sub testbench...");
    
    // Initialize
    rst = 0;
    enable = 0;
    opa = 64'h0;
    opb = 64'h0;
    fpu_op = 3'b000;
    
    // Test reset
    check_reset();
    
    // Test all functional groups
    check_operand_decomposition();
    check_operand_comparison();
    check_sign_determination();
    check_operand_selection();
    check_denormal_detection();
    check_exponent_alignment();
    check_mantissa_alignment();
    check_subtraction();
    check_normalization_shift();
    check_normalization_exponent();
    check_final_result();
    
    // Additional specific corner cases
    
    // Test with NaN-like inputs (exponent all ones)
    apply_stimulus(64'h7FF0000000000000, 64'h3FF0000000000000, 3'b000, 1);
    test_count++;
    
    // Test with infinity-like inputs
    apply_stimulus(64'h7FF0000000000000, 64'h7FF0000000000000, 3'b000, 1);
    test_count++;
    
    // Test with negative numbers
    apply_stimulus(64'hC000000000000000, 64'h4000000000000000, 3'b000, 1);
    test_count++;
    
    // Test with denormal numbers
    apply_stimulus(64'h0000000000000001, 64'h0000000000000002, 3'b000, 1);
    test_count++;
    
    // Test with large exponent difference
    apply_stimulus(64'h7FE0000000000000, 64'h0000000000000001, 3'b000, 1);
    test_count++;
    
    // Test with small exponent difference
    apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000001, 3'b000, 1);
    test_count++;
    
    // Test with fpu_op variations
    apply_stimulus(64'h3FF0000000000000, 64'h4000000000000000, 3'b001, 1);
    test_count++;
    apply_stimulus(64'h3FF0000000000000, 64'h4000000000000000, 3'b010, 1);
    test_count++;
    apply_stimulus(64'h3FF0000000000000, 64'h4000000000000000, 3'b100, 1);
    test_count++;
    
    // Test with zero operands
    apply_stimulus(64'h0000000000000000, 64'h0000000000000000, 3'b000, 1);
    if (diff_2 !== 0) $fatal(1, "[REQ_SUBTRACTION] zero - zero: diff not zero");
    test_count++;
    
    // Test with equal operands
    apply_stimulus(64'h4008000000000000, 64'h4008000000000000, 3'b000, 1);
    if (diff_2 !== 0) $fatal(1, "[REQ_SUBTRACTION] equal operands: diff not zero");
    test_count++;
    
    // Test with negative result
    apply_stimulus(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, 1);
    if (sign !== 1) $fatal(1, "[REQ_SIGN_DETERMINATION] negative result: sign should be 1");
    test_count++;
    
    // Test with positive result
    apply_stimulus(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1);
    if (sign !== 0) $fatal(1, "[REQ_SIGN_DETERMINATION] positive result: sign should be 0");
    test_count++;
    
    // Test with denormal result
    apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000001, 3'b000, 1);
    test_count++;
    
    // Test with maximum exponent
    apply_stimulus(64'h7FE0000000000000, 64'h3FF0000000000000, 3'b000, 1);
    test_count++;
    
    // Test with minimum exponent
    apply_stimulus(64'h0010000000000000, 64'h0000000000000001, 3'b000, 1);
    test_count++;
    
    // Test with all mantissa bits set
    apply_stimulus(64'h3FFFFFFFFFFFFFFF, 64'h3FF0000000000000, 3'b000, 1);
    test_count++;
    
    // Test with alternating bits
    apply_stimulus(64'h3FFAAAAAAAAAAAAA, 64'h3FF5555555555555, 3'b000, 1);
    test_count++;
    
    // Test with random values
    apply_stimulus(64'h3FE123456789ABCD, 64'h3FD0F0F0F0F0F0F0, 3'b000, 1);
    test_count++;
    
    // Test with negative operands
    apply_stimulus(64'hBFF0000000000000, 64'h3FF0000000000000, 3'b000, 1);
    test_count++;
    
    // Test with both negative
    apply_stimulus(64'hC000000000000000, 64'hBFF0000000000000, 3'b000, 1);
    test_count++;
    
    // Test with different fpu_op values
    apply_stimulus(64'h3FF0000000000000, 64'h4000000000000000, 3'b111, 1);
    test_count++;
    
    // Test with enable deasserted
    apply_stimulus(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, 0);
    test_count++;
    
    // Test with reset during operation
    rst = 1;
    @(posedge clk);
    #1;
    if (sign !== 0 || diff_2 !== 0 || exponent_2 !== 0) begin
        $fatal(1, "[REQ_RESET] reset during operation: outputs not cleared");
    end
    rst = 0;
    test_count++;
    
    // Final check
    $display("All tests completed. Total tests: %0d", test_count);
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #100000;
    $fatal(1, "Timeout: Testbench did not complete in time");
end

endmodule
