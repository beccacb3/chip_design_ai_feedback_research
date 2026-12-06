module tb_REQ_NORMALIZATION_SHIFT_DETECTION;
    // DUT interface signals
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
    
    // Helper function to create IEEE 754 double
    function [63:0] make_double(input logic sign_bit, input [10:0] exp, input [51:0] mant);
        make_double = {sign_bit, exp, mant};
    endfunction
    
    // Task to apply stimulus and check results with configurable pipeline delay
    task apply_and_check(
        input [63:0] a,
        input [63:0] b,
        input [2:0] op,
        input [55:0] expected_diff,
        input [10:0] expected_exp,
        input expected_sign,
        input int pipeline_delay,
        input string test_name
    );
        int i;
        begin
            @(negedge clk);
            opa = a;
            opb = b;
            fpu_op = op;
            enable = 1;
            @(posedge clk);
            // Wait for pipeline to settle
            for (i = 0; i < pipeline_delay; i++) begin
                @(negedge clk);
            end
            enable = 0;
            @(negedge clk);
            
            if (diff_2 !== expected_diff) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: diff_2 mismatch. Expected %h, got %h", test_name, expected_diff, diff_2);
            end
            if (exponent_2 !== expected_exp) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: exponent_2 mismatch. Expected %h, got %h", test_name, expected_exp, exponent_2);
            end
            if (sign !== expected_sign) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: sign mismatch. Expected %b, got %b", test_name, expected_sign, sign);
            end
        end
    endtask
    
    // Task to check diff_zero cases (result is exactly zero)
    task check_zero_result(
        input [63:0] a,
        input [63:0] b,
        input [2:0] op,
        input string test_name
    );
        begin
            @(negedge clk);
            opa = a;
            opb = b;
            fpu_op = op;
            enable = 1;
            @(posedge clk);
            @(negedge clk);
            @(negedge clk);
            enable = 0;
            @(negedge clk);
            
            if (diff_2 !== 56'h0) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: diff_2 mismatch. Expected 0, got %h", test_name, diff_2);
            end
            if (exponent_2 !== 11'h0) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: exponent_2 mismatch. Expected 0, got %h", test_name, exponent_2);
            end
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: sign mismatch. Expected 0, got %b", test_name, sign);
            end
        end
    endtask
    
    initial begin
        // Initialize signals
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;
        
        // Reset
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        @(negedge clk);
        
        // Test 1: diff_msb_set - MSB of diff is set (shift amount = 0)
        // 1.5 - 1.0 = 0.5 (mantissa MSB set)
        // Expected: diff_2 = 0x40000000000000 (0.5 with MSB at bit 54), exp = 0x3FE
        apply_and_check(
            64'h3FF8000000000000,  // 1.5
            64'h3FF0000000000000,  // 1.0
            3'b000,
            56'h40000000000000,
            11'h3FE,
            1'b0,
            2,
            "diff_msb_set"
        );
        
        // Test 2: diff_second_bit_set - Second bit of diff is set (shift amount = 1)
        // 1.25 - 1.0 = 0.25 (second bit set)
        // Expected: diff_2 = 0x20000000000000 (0.25 with MSB at bit 53), exp = 0x3FD
        apply_and_check(
            64'h3FF4000000000000,  // 1.25
            64'h3FF0000000000000,  // 1.0
            3'b000,
            56'h20000000000000,
            11'h3FD,
            1'b0,
            2,
            "diff_second_bit_set"
        );
        
        // Test 3: diff_zero - Subtraction result is zero
        check_zero_result(
            64'h3FF0000000000000,  // 1.0
            64'h3FF0000000000000,  // 1.0
            3'b000,
            "diff_zero"
        );
        
        // Test 4: diff_shift_2 - Shift amount of 2
        // 1.125 - 1.0 = 0.125 (third bit set, shift = 2)
        // Expected: diff_2 = 0x10000000000000 (0.125 with MSB at bit 52), exp = 0x3FC
        apply_and_check(
            64'h3FF2000000000000,  // 1.125
            64'h3FF0000000000000,  // 1.0
            3'b000,
            56'h10000000000000,
            11'h3FC,
            1'b0,
            2,
            "diff_shift_2"
        );
        
        // Test 5: large_normalization_shift - Large shift amount
        // 1.0000000000000002 - 1.0 = very small number requiring large shift
        // Expected: diff_2 = 0x1 (smallest denormalized), exp = 0x3C0
        apply_and_check(
            64'h3FF0000000000001,  // 1.0000000000000002
            64'h3FF0000000000000,  // 1.0
            3'b000,
            56'h1,
            11'h3C0,
            1'b0,
            2,
            "large_normalization_shift"
        );
        
        // Test 6: diff_msb_set with negative result
        // 1.0 - 1.5 = -0.5
        apply_and_check(
            64'h3FF0000000000000,  // 1.0
            64'h3FF8000000000000,  // 1.5
            3'b000,
            56'h40000000000000,
            11'h3FE,
            1'b1,
            2,
            "diff_msb_set_negative"
        );
        
        // Test 7: diff_second_bit_set with negative result
        // 1.0 - 1.25 = -0.25
        apply_and_check(
            64'h3FF0000000000000,  // 1.0
            64'h3FF4000000000000,  // 1.25
            3'b000,
            56'h20000000000000,
            11'h3FD,
            1'b1,
            2,
            "diff_second_bit_set_negative"
        );
        
        // Test 8: diff_zero with different signs
        // 1.0 - (-1.0) = 2.0 (not zero, but tests sign handling)
        apply_and_check(
            64'h3FF0000000000000,  // 1.0
            64'hBFF0000000000000,  // -1.0
            3'b000,
            56'h40000000000000,
            11'h400,
            1'b0,
            2,
            "diff_zero_different_signs"
        );
        
        // Test 9: diff_shift_2 with negative result
        // 1.0 - 1.125 = -0.125
        apply_and_check(
            64'h3FF0000000000000,  // 1.0
            64'h3FF2000000000000,  // 1.125
            3'b000,
            56'h10000000000000,
            11'h3FC,
            1'b1,
            2,
            "diff_shift_2_negative"
        );
        
        // Test 10: large_normalization_shift with negative result
        // 1.0 - 1.0000000000000002 = -very small
        apply_and_check(
            64'h3FF0000000000000,  // 1.0
            64'h3FF0000000000001,  // 1.0000000000000002
            3'b000,
            56'h1,
            11'h3C0,
            1'b1,
            2,
            "large_normalization_shift_negative"
        );
        
        // Test 11: diff_msb_set with denormalized numbers
        // Smallest denormalized - 0 = smallest denormalized
        apply_and_check(
            64'h0000000000000001,  // smallest denormalized
            64'h0000000000000000,  // 0.0
            3'b000,
            56'h1,
            11'h3C0,
            1'b0,
            2,
            "diff_msb_set_denormalized"
        );
        
        // Test 12: diff_zero with equal denormalized numbers
        check_zero_result(
            64'h0000000000000001,  // smallest denormalized
            64'h0000000000000001,  // smallest denormalized
            3'b000,
            "diff_zero_denormalized"
        );
        
        // Test 13: diff_shift_2 with different exponents
        // 2.0 - 1.875 = 0.125 (shift = 2)
        apply_and_check(
            64'h4000000000000000,  // 2.0
            64'h3FFE000000000000,  // 1.875
            3'b000,
            56'h10000000000000,
            11'h3FC,
            1'b0,
            2,
            "diff_shift_2_diff_exponents"
        );
        
        // Test 14: large_normalization_shift with different exponents
        // 2.0 - 1.9999999999999998 = very small
        apply_and_check(
            64'h4000000000000000,  // 2.0
            64'h3FFFFFFFFFFFFFFF,  // 1.9999999999999998
            3'b000,
            56'h1,
            11'h3C0,
            1'b0,
            2,
            "large_normalization_shift_diff_exponents"
        );
        
        // Test 15: diff_msb_set with fpu_op variations
        // Test different fpu_op values don't affect normalization
        apply_and_check(
            64'h3FF8000000000000,  // 1.5
            64'h3FF0000000000000,  // 1.0
            3'b001,
            56'h40000000000000,
            11'h3FE,
            1'b0,
            2,
            "diff_msb_set_fpu_op_1"
        );
        
        apply_and_check(
            64'h3FF8000000000000,  // 1.5
            64'h3FF0000000000000,  // 1.0
            3'b010,
            56'h40000000000000,
            11'h3FE,
            1'b0,
            2,
            "diff_msb_set_fpu_op_2"
        );
        
        apply_and_check(
            64'h3FF8000000000000,  // 1.5
            64'h3FF0000000000000,  // 1.0
            3'b100,
            56'h40000000000000,
            11'h3FE,
            1'b0,
            2,
            "diff_msb_set_fpu_op_4"
        );
        
        // Test 16: diff_zero with fpu_op variations
        check_zero_result(
            64'h3FF0000000000000,  // 1.0
            64'h3FF0000000000000,  // 1.0
            3'b101,
            "diff_zero_fpu_op_5"
        );
        
        // Test 17: diff_second_bit_set with different exponents
        // 1.5 - 1.25 = 0.25 (shift = 1)
        apply_and_check(
            64'h3FF8000000000000,  // 1.5
            64'h3FF4000000000000,  // 1.25
            3'b000,
            56'h20000000000000,
            11'h3FD,
            1'b0,
            2,
            "diff_second_bit_set_diff_exponents"
        );
        
        // Test 18: large_normalization_shift with denormalized operand
        // 1.0 - denormalized = close to 1.0 (small shift)
        apply_and_check(
            64'h3FF0000000000000,  // 1.0
            64'h0000000000000001,  // smallest denormalized
            3'b000,
            56'h40000000000000,
            11'h3FE,
            1'b0,
            2,
            "large_normalization_shift_denormalized"
        );
        
        // Test 19: diff_msb_set with both operands denormalized
        // 2*smallest_denorm - smallest_denorm = smallest_denorm
        apply_and_check(
            64'h0000000000000002,  // 2*smallest denormalized
            64'h0000000000000001,  // smallest denormalized
            3'b000,
            56'h1,
            11'h3C0,
            1'b0,
            2,
            "diff_msb_set_both_denormalized"
        );
        
        // Test 20: diff_zero with both operands zero
        check_zero_result(
            64'h0000000000000000,  // 0.0
            64'h0000000000000000,  // 0.0
            3'b000,
            "diff_zero_both_zero"
        );
        
        $display("PASS: [REQ_NORMALIZATION_SHIFT_DETECTION]");
        $finish;
    end
    
endmodule
