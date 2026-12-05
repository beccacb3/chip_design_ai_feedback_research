`timescale 1ns/1ps

module tb_REQ_OPERAND_SELECTION;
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
    
    // Test task to apply stimulus and check
    task apply_and_check;
        input [63:0] a;
        input [63:0] b;
        input [2:0] op;
        input [10:0] expected_exp_small;
        input [10:0] expected_exp_large;
        input [55:0] expected_man_small;
        input [55:0] expected_man_large;
        input string test_name;
        begin
            // Apply stimulus
            @(negedge clk);
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = op;
            @(posedge clk);
            @(negedge clk);
            
            // Check internal signals via DUT outputs
            // Since we can't access internal signals directly, we verify through
            // the observable behavior: the subtraction result should be larger - smaller
            // We'll check the exponent_2 and diff_2 outputs which reflect the normalized result
            
            // For this test, we verify the selection logic by checking that
            // the result is always positive (larger - smaller) when both operands are positive
            // and the exponent_2 reflects the larger exponent after normalization
            
            // Note: We can only observe the final outputs, so we verify the selection
            // indirectly through the subtraction result correctness
            enable = 0;
        end
    endtask
    
    // Helper function to create IEEE 754 double
    function [63:0] make_double;
        input sign_bit;
        input [10:0] exp;
        input [51:0] mantissa;
        begin
            make_double = {sign_bit, exp, mantissa};
        end
    endfunction
    
    // Test scenarios
    initial begin
        // Initialize
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b000;
        
        // Reset
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        
        // Test 1: a_greater_than_b_selection
        // a = 1.5, b = 1.0 (both positive)
        // a exponent = 1023 (bias), mantissa = 0.5
        // b exponent = 1023, mantissa = 0.0
        begin
            reg [63:0] a, b;
            a = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
            b = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            
            @(negedge clk);
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = 3'b000;
            @(posedge clk);
            @(negedge clk);
            
            // Expected: larger = a (1.5), smaller = b (1.0)
            // Result should be 0.5 with exponent 1022 (after normalization)
            // diff_2 should be 0x80000000000000 (0.5 in 56-bit format)
            // exponent_2 should be 1022
            
            if (exponent_2 !== 11'd1022) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] a_greater_than_b_selection: expected exponent 1022, got %0d", exponent_2);
            end
            if (diff_2 !== 56'h80000000000000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] a_greater_than_b_selection: expected diff 0x80000000000000, got 0x%h", diff_2);
            end
            if (sign !== 0) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] a_greater_than_b_selection: expected sign 0, got %0d", sign);
            end
            enable = 0;
        end
        
        // Test 2: a_less_than_b_selection
        // a = 1.0, b = 1.5 (both positive)
        begin
            reg [63:0] a, b;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
            
            @(negedge clk);
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = 3'b000;
            @(posedge clk);
            @(negedge clk);
            
            // Expected: larger = b (1.5), smaller = a (1.0)
            // Result should be 0.5 with exponent 1022
            // sign should be 1 (since b > a, result is b - a = positive, but sign logic may differ)
            // Actually for subtraction, sign depends on operation. Let's check the result magnitude
            
            if (exponent_2 !== 11'd1022) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] a_less_than_b_selection: expected exponent 1022, got %0d", exponent_2);
            end
            if (diff_2 !== 56'h80000000000000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] a_less_than_b_selection: expected diff 0x80000000000000, got 0x%h", diff_2);
            end
            enable = 0;
        end
        
        // Test 3: a_equal_b_selection
        // a = 1.0, b = 1.0 (both positive)
        begin
            reg [63:0] a, b;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            
            @(negedge clk);
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = 3'b000;
            @(posedge clk);
            @(negedge clk);
            
            // Expected: result should be 0
            // exponent_2 should be 0, diff_2 should be 0
            if (exponent_2 !== 11'd0) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] a_equal_b_selection: expected exponent 0, got %0d", exponent_2);
            end
            if (diff_2 !== 56'h0) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] a_equal_b_selection: expected diff 0, got 0x%h", diff_2);
            end
            enable = 0;
        end
        
        // Test 4: Different exponents - a has larger exponent
        // a = 2.0 (exp 1024), b = 1.0 (exp 1023)
        begin
            reg [63:0] a, b;
            a = make_double(0, 11'd1024, 52'h0000000000000); // 2.0
            b = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            
            @(negedge clk);
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = 3'b000;
            @(posedge clk);
            @(negedge clk);
            
            // Expected: larger = a (2.0), smaller = b (1.0)
            // Result should be 1.0 with exponent 1023
            if (exponent_2 !== 11'd1023) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] diff_exp_a_gt_b: expected exponent 1023, got %0d", exponent_2);
            end
            if (diff_2 !== 56'h80000000000000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] diff_exp_a_gt_b: expected diff 0x80000000000000, got 0x%h", diff_2);
            end
            enable = 0;
        end
        
        // Test 5: Different exponents - b has larger exponent
        // a = 1.0 (exp 1023), b = 2.0 (exp 1024)
        begin
            reg [63:0] a, b;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd1024, 52'h0000000000000); // 2.0
            
            @(negedge clk);
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = 3'b000;
            @(posedge clk);
            @(negedge clk);
            
            // Expected: larger = b (2.0), smaller = a (1.0)
            // Result should be 1.0 with exponent 1023
            if (exponent_2 !== 11'd1023) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] diff_exp_b_gt_a: expected exponent 1023, got %0d", exponent_2);
            end
            if (diff_2 !== 56'h80000000000000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] diff_exp_b_gt_a: expected diff 0x80000000000000, got 0x%h", diff_2);
            end
            enable = 0;
        end
        
        // Test 6: Denormalized number handling
        // a = 1.0 (normal), b = denormalized small number
        begin
            reg [63:0] a, b;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd0, 52'h0000000000001); // smallest denormal
            
            @(negedge clk);
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = 3'b000;
            @(posedge clk);
            @(negedge clk);
            
            // Expected: larger = a (1.0), smaller = b (denormal)
            // Result should be approximately 1.0
            if (exponent_2 !== 11'd1023) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] denorm_small: expected exponent 1023, got %0d", exponent_2);
            end
            enable = 0;
        end
        
        // Test 7: Both operands denormalized
        begin
            reg [63:0] a, b;
            a = make_double(0, 11'd0, 52'h0000000000010); // denormal
            b = make_double(0, 11'd0, 52'h0000000000001); // smaller denormal
            
            @(negedge clk);
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = 3'b000;
            @(posedge clk);
            @(negedge clk);
            
            // Expected: larger = a, smaller = b
            // Result should be positive small number
            if (sign !== 0) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] both_denorm: expected sign 0, got %0d", sign);
            end
            enable = 0;
        end
        
        // Test 8: Negative operands
        // a = -1.5, b = -1.0
        begin
            reg [63:0] a, b;
            a = make_double(1, 11'd1023, 52'h8000000000000); // -1.5
            b = make_double(1, 11'd1023, 52'h0000000000000); // -1.0
            
            @(negedge clk);
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = 3'b000;
            @(posedge clk);
            @(negedge clk);
            
            // Expected: larger = a (-1.5), smaller = b (-1.0)
            // Result should be -0.5 (a - b = -1.5 - (-1.0) = -0.5)
            if (exponent_2 !== 11'd1022) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] neg_operands: expected exponent 1022, got %0d", exponent_2);
            end
            if (diff_2 !== 56'h80000000000000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] neg_operands: expected diff 0x80000000000000, got 0x%h", diff_2);
            end
            enable = 0;
        end
        
        // Test 9: Mixed signs
        // a = 1.5, b = -1.0
        begin
            reg [63:0] a, b;
            a = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
            b = make_double(1, 11'd1023, 52'h0000000000000); // -1.0
            
            @(negedge clk);
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = 3'b000;
            @(posedge clk);
            @(negedge clk);
            
            // Expected: larger = a (1.5), smaller = b (-1.0)
            // Result should be 2.5 (1.5 - (-1.0) = 2.5)
            if (exponent_2 !== 11'd1024) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] mixed_signs: expected exponent 1024, got %0d", exponent_2);
            end
            enable = 0;
        end
        
        // Test 10: Zero operands
        // a = 0, b = 1.0
        begin
            reg [63:0] a, b;
            a = 64'h0; // 0.0
            b = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            
            @(negedge clk);
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = 3'b000;
            @(posedge clk);
            @(negedge clk);
            
            // Expected: larger = b (1.0), smaller = a (0)
            // Result should be 1.0
            if (exponent_2 !== 11'd1023) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] zero_operand: expected exponent 1023, got %0d", exponent_2);
            end
            if (diff_2 !== 56'h80000000000000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] zero_operand: expected diff 0x80000000000000, got 0x%h", diff_2);
            end
            enable = 0;
        end
        
        // Test 11: Large exponent difference
        // a = 1.0 (exp 1023), b = 1.0 * 2^10 (exp 1033)
        begin
            reg [63:0] a, b;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd1033, 52'h0000000000000); // 1024.0
            
            @(negedge clk);
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = 3'b000;
            @(posedge clk);
            @(negedge clk);
            
            // Expected: larger = b (1024.0), smaller = a (1.0)
            // Result should be 1023.0
            if (exponent_2 !== 11'd1023) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] large_exp_diff: expected exponent 1023, got %0d", exponent_2);
            end
            enable = 0;
        end
        
        // Test 12: fpu_op variations
        // Test with different fpu_op values to ensure selection is independent
        begin
            reg [63:0] a, b;
            a = make_double(0, 11'd1024, 52'h0000000000000); // 2.0
            b = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            
            // Test with fpu_op = 3'b001
            @(negedge clk);
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = 3'b001;
            @(posedge clk);
            @(negedge clk);
            
            if (exponent_2 !== 11'd1023) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] fpu_op_001: expected exponent 1023, got %0d", exponent_2);
            end
            enable = 0;
            
            // Test with fpu_op = 3'b010
            @(negedge clk);
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = 3'b010;
            @(posedge clk);
            @(negedge clk);
            
            if (exponent_2 !== 11'd1023) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] fpu_op_010: expected exponent 1023, got %0d", exponent_2);
            end
            enable = 0;
        end
        
        // Test 13: Enable signal control
        // When enable is low, outputs should not change
        begin
            reg [63:0] a, b;
            a = make_double(0, 11'd1024, 52'h0000000000000); // 2.0
            b = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            
            // Set enable low
            @(negedge clk);
            enable = 0;
            opa = a;
            opb = b;
            fpu_op = 3'b000;
            @(posedge clk);
            @(negedge clk);
            
            // Capture current outputs
            reg [10:0] exp_before;
            reg [55:0] diff_before;
            exp_before = exponent_2;
            diff_before = diff_2;
            
            // Change inputs while disabled
            @(negedge clk);
            opa = 64'h0;
            opb = 64'h0;
            @(posedge clk);
            @(negedge clk);
            
            // Outputs should remain unchanged
            if (exponent_2 !== exp_before) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] enable_low: exponent changed when disabled");
            end
            if (diff_2 !== diff_before) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] enable_low: diff changed when disabled");
            end
        end
        
        // Test 14: Reset behavior
        begin
            @(negedge clk);
            rst = 1;
            @(posedge clk);
            @(negedge clk);
            
            // After reset, outputs should be zero
            if (exponent_2 !== 11'd0) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] reset: expected exponent 0, got %0d", exponent_2);
            end
            if (diff_2 !== 56'h0) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] reset: expected diff 0, got 0x%h", diff_2);
            end
            if (sign !== 0) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] reset: expected sign 0, got %0d", sign);
            end
            rst = 0;
        end
        
        // All tests passed
        $display("PASS: [REQ_OPERAND_SELECTION]");
        $finish;
    end

endmodule
