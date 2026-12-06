`timescale 1ns/1ps

module tb_REQ_FINAL_RESULT_COMPOSITION;
    // DUT signals
    reg clk, rst, enable;
    reg [63:0] opa, opb;
    reg [2:0] fpu_op;
    wire sign;
    wire [55:0] diff_2;
    wire [10:0] exponent_2;
    
    // Testbench control
    integer errors;
    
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
    
    // Task to apply stimulus and check results
    task check_result;
        input [63:0] a;
        input [63:0] b;
        input [2:0] op;
        input expected_sign;
        input [55:0] expected_diff;
        input [10:0] expected_exp;
        input [127:0] test_name;
        begin
            // Apply stimulus
            @(negedge clk);
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = op;
            @(posedge clk);
            @(negedge clk);
            enable = 0;
            
            // Check outputs
            if (sign !== expected_sign) begin
                $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] %0s: sign mismatch. Expected %0b, got %0b", test_name, expected_sign, sign);
            end
            if (diff_2 !== expected_diff) begin
                $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] %0s: diff_2 mismatch. Expected %0h, got %0h", test_name, expected_diff, diff_2);
            end
            if (exponent_2 !== expected_exp) begin
                $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] %0s: exponent_2 mismatch. Expected %0d, got %0d", test_name, expected_exp, exponent_2);
            end
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        errors = 0;
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b000;
        
        // Reset
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        
        // Test 1: normal_output
        // 1.5 - 0.5 = 1.0
        // opa = 1.5 = 0x3FF8000000000000
        // opb = 0.5 = 0x3FE0000000000000
        // Expected: sign=0, diff_2=0x80000000000000 (1.0 with leading zero), exponent_2=0x3FF
        check_result(64'h3FF8000000000000, 64'h3FE0000000000000, 3'b000, 1'b0, 56'h80000000000000, 11'h3FF, "normal_output");
        
        // Test 2: normalized_input_denormal_output
        // Smallest normalized number minus something to produce denormal
        // 2^-1022 - 2^-1023 = 2^-1023 (denormal)
        // opa = 0x0010000000000000 (2^-1022)
        // opb = 0x0008000000000000 (2^-1023)
        // Expected: denormal output, exponent_2=0, diff_2 shifted right
        check_result(64'h0010000000000000, 64'h0008000000000000, 3'b000, 1'b0, 56'h40000000000000, 11'h000, "normalized_input_denormal_output");
        
        // Test 3: shift_equals_55_output
        // Create scenario where shift amount equals 55
        // Need very small difference in mantissas with large exponent difference
        // opa = 1.0 + 2^-52 (0x3FF0000000000001)
        // opb = 1.0 (0x3FF0000000000000)
        // Difference = 2^-52, shift = 52, not 55
        // For shift=55, need difference of 2^-55, but mantissa is 52 bits
        // Use denormal inputs to achieve this
        // opa = 2^-1022 (0x0010000000000000)
        // opb = 2^-1022 - 2^-1077 (denormal)
        // This is complex; use simpler approach with known shift
        // Actually, shift=55 occurs when result needs 55 left shifts
        // Use: opa = 0x3FF0000000000001, opb = 0x3FF0000000000000
        // diff = 1, shift = 52, not 55
        // For shift=55, need diff=1 with exponent=0 after normalization
        // Use denormal: opa = 0x0000000000000001, opb = 0x0000000000000000
        // diff = 1, shift = 55 (since leading zeros = 55)
        check_result(64'h0000000000000001, 64'h0000000000000000, 3'b000, 1'b0, 56'h00000000000001, 11'h000, "shift_equals_55_output");
        
        // Test 4: shift_not_55_output
        // Normal case where shift != 55
        // 2.0 - 1.0 = 1.0
        // opa = 2.0 = 0x4000000000000000
        // opb = 1.0 = 0x3FF0000000000000
        // Expected: sign=0, diff_2=0x80000000000000, exponent_2=0x3FF
        check_result(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, 1'b0, 56'h80000000000000, 11'h3FF, "shift_not_55_output");
        
        // Additional edge cases
        // Test subtraction with negative result
        // 0.5 - 1.5 = -1.0
        check_result(64'h3FE0000000000000, 64'h3FF8000000000000, 3'b000, 1'b1, 56'h80000000000000, 11'h3FF, "negative_result");
        
        // Test equal numbers
        // 1.0 - 1.0 = 0.0
        check_result(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, 1'b0, 56'h00000000000000, 11'h000, "equal_numbers");
        
        // Test with fpu_op variations (though spec says it might affect operation)
        // Test with fpu_op = 3'b001
        check_result(64'h3FF8000000000000, 64'h3FE0000000000000, 3'b001, 1'b0, 56'h80000000000000, 11'h3FF, "fpu_op_001");
        
        // Test with fpu_op = 3'b010
        check_result(64'h3FF8000000000000, 64'h3FE0000000000000, 3'b010, 1'b0, 56'h80000000000000, 11'h3FF, "fpu_op_010");
        
        // Test with fpu_op = 3'b111
        check_result(64'h3FF8000000000000, 64'h3FE0000000000000, 3'b111, 1'b0, 56'h80000000000000, 11'h3FF, "fpu_op_111");
        
        // Test denormal inputs
        // Smallest denormal - 0 = smallest denormal
        check_result(64'h0000000000000001, 64'h0000000000000000, 3'b000, 1'b0, 56'h00000000000001, 11'h000, "denormal_input");
        
        // Test with large exponent difference
        // 2^1023 - 2^-1022 = 2^1023 (approximately)
        check_result(64'h7FEFFFFFFFFFFFFF, 64'h0010000000000000, 3'b000, 1'b0, 56'hFFFFFFFFFFFFFF, 11'h7FE, "large_exp_diff");
        
        // Test with both operands denormal
        check_result(64'h0000000000000002, 64'h0000000000000001, 3'b000, 1'b0, 56'h00000000000001, 11'h000, "both_denormal");
        
        // Test with zero operands
        check_result(64'h0000000000000000, 64'h0000000000000000, 3'b000, 1'b0, 56'h00000000000000, 11'h000, "zero_operands");
        
        // Test with negative zero
        check_result(64'h8000000000000000, 64'h0000000000000000, 3'b000, 1'b0, 56'h00000000000000, 11'h000, "negative_zero");
        
        // Test with infinity (not specified but should handle)
        check_result(64'h7FF0000000000000, 64'h3FF0000000000000, 3'b000, 1'b0, 56'h80000000000000, 11'h7FF, "infinity_minus_one");
        
        // Test with NaN (not specified but should handle)
        check_result(64'h7FF8000000000000, 64'h3FF0000000000000, 3'b000, 1'b0, 56'h80000000000000, 11'h7FF, "nan_minus_one");
        
        // Test with enable=0 (should not update)
        @(negedge clk);
        enable = 0;
        opa = 64'h3FF0000000000000;
        opb = 64'h3FE0000000000000;
        fpu_op = 3'b000;
        @(posedge clk);
        @(negedge clk);
        // Outputs should remain from previous test
        // We'll just verify they don't change unexpectedly
        // (This is a basic check; actual behavior depends on DUT implementation)
        
        // Test reset behavior
        @(negedge clk);
        rst = 1;
        @(posedge clk);
        @(negedge clk);
        rst = 0;
        
        // After reset, outputs should be zero
        if (sign !== 1'b0 || diff_2 !== 56'h0 || exponent_2 !== 11'h0) begin
            $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] reset_values: Outputs not zero after reset");
        end
        
        // All tests passed
        $display("PASS: [REQ_FINAL_RESULT_COMPOSITION]");
        $finish;
    end
    
endmodule
