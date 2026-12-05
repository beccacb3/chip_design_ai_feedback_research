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
    
    // Helper function to create IEEE 754 double
    function [63:0] make_double;
        input sign_bit;
        input [10:0] exp;
        input [51:0] mantissa;
        begin
            make_double = {sign_bit, exp, mantissa};
        end
    endfunction
    
    // Task to apply stimulus and wait for result (multiple cycles for pipeline)
    task apply_stimulus;
        input [63:0] a;
        input [63:0] b;
        input [2:0] op;
        integer i;
        begin
            @(negedge clk);
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = op;
            // Wait for 5 clock cycles to allow pipeline to complete
            for (i = 0; i < 5; i++) begin
                @(posedge clk);
                @(negedge clk);
            end
            enable = 0;
        end
    endtask
    
    // Task to check result
    task check_result;
        input [10:0] expected_exp;
        input [55:0] expected_diff;
        input expected_sign;
        input string test_name;
        begin
            if (exponent_2 !== expected_exp) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] %s: expected exponent %0d, got %0d", 
                       test_name, expected_exp, exponent_2);
            end
            if (diff_2 !== expected_diff) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] %s: expected diff 0x%h, got 0x%h", 
                       test_name, expected_diff, diff_2);
            end
            if (sign !== expected_sign) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] %s: expected sign %0d, got %0d", 
                       test_name, expected_sign, sign);
            end
        end
    endtask
    
    // Test scenarios
    initial begin
        // Local variables for test blocks
        reg [63:0] a, b;
        reg [10:0] exp_before;
        reg [55:0] diff_before;
        reg sign_before;
        integer i;
        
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
        a = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
        b = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
        apply_stimulus(a, b, 3'b000);
        check_result(11'd1022, 56'h80000000000000, 1'b0, "a_greater_than_b_selection");
        
        // Test 2: a_less_than_b_selection
        // a = 1.0, b = 1.5 (both positive)
        a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
        b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
        apply_stimulus(a, b, 3'b000);
        check_result(11'd1022, 56'h80000000000000, 1'b1, "a_less_than_b_selection");
        
        // Test 3: a_equal_b_selection
        // a = 1.0, b = 1.0 (both positive)
        a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
        b = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
        apply_stimulus(a, b, 3'b000);
        check_result(11'd0, 56'h0, 1'b0, "a_equal_b_selection");
        
        // Test 4: Different exponents - a has larger exponent
        // a = 2.0 (exp 1024), b = 1.0 (exp 1023)
        a = make_double(0, 11'd1024, 52'h0000000000000); // 2.0
        b = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
        apply_stimulus(a, b, 3'b000);
        check_result(11'd1023, 56'h80000000000000, 1'b0, "diff_exp_a_gt_b");
        
        // Test 5: Different exponents - b has larger exponent
        // a = 1.0 (exp 1023), b = 2.0 (exp 1024)
        a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
        b = make_double(0, 11'd1024, 52'h0000000000000); // 2.0
        apply_stimulus(a, b, 3'b000);
        check_result(11'd1023, 56'h80000000000000, 1'b1, "diff_exp_b_gt_a");
        
        // Test 6: Denormalized number handling
        // a = 1.0 (normal), b = denormalized small number
        a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
        b = make_double(0, 11'd0, 52'h0000000000001); // smallest denormal
        apply_stimulus(a, b, 3'b000);
        check_result(11'd1023, 56'h80000000000000, 1'b0, "denorm_small");
        
        // Test 7: Both operands denormalized
        a = make_double(0, 11'd0, 52'h0000000000010); // denormal
        b = make_double(0, 11'd0, 52'h0000000000001); // smaller denormal
        apply_stimulus(a, b, 3'b000);
        check_result(11'd0, 56'h0, 1'b0, "both_denorm");
        
        // Test 8: Negative operands
        // a = -1.5, b = -1.0
        a = make_double(1, 11'd1023, 52'h8000000000000); // -1.5
        b = make_double(1, 11'd1023, 52'h0000000000000); // -1.0
        apply_stimulus(a, b, 3'b000);
        check_result(11'd1022, 56'h80000000000000, 1'b1, "neg_operands");
        
        // Test 9: Mixed signs
        // a = 1.5, b = -1.0
        a = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
        b = make_double(1, 11'd1023, 52'h0000000000000); // -1.0
        apply_stimulus(a, b, 3'b000);
        check_result(11'd1024, 56'hA0000000000000, 1'b0, "mixed_signs");
        
        // Test 10: Zero operands
        // a = 0, b = 1.0
        a = 64'h0; // 0.0
        b = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
        apply_stimulus(a, b, 3'b000);
        check_result(11'd1023, 56'h80000000000000, 1'b1, "zero_operand");
        
        // Test 11: Large exponent difference
        // a = 1.0 (exp 1023), b = 1.0 * 2^10 (exp 1033)
        a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
        b = make_double(0, 11'd1033, 52'h0000000000000); // 1024.0
        apply_stimulus(a, b, 3'b000);
        check_result(11'd1023, 56'hFFC00000000000, 1'b1, "large_exp_diff");
        
        // Test 12: fpu_op variations
        // Test with different fpu_op values to ensure selection is independent
        a = make_double(0, 11'd1024, 52'h0000000000000); // 2.0
        b = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
        
        // Test with fpu_op = 3'b001
        apply_stimulus(a, b, 3'b001);
        check_result(11'd1023, 56'h80000000000000, 1'b0, "fpu_op_001");
        
        // Test with fpu_op = 3'b010
        apply_stimulus(a, b, 3'b010);
        check_result(11'd1023, 56'h80000000000000, 1'b0, "fpu_op_010");
        
        // Test 13: Enable signal control
        // When enable is low, outputs should not change
        a = make_double(0, 11'd1024, 52'h0000000000000); // 2.0
        b = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
        
        // Set enable low
        @(negedge clk);
        enable = 0;
        opa = a;
        opb = b;
        fpu_op = 3'b000;
        // Wait for 5 cycles to ensure any pending operation completes
        for (i = 0; i < 5; i++) begin
            @(posedge clk);
            @(negedge clk);
        end
        
        // Capture current outputs
        exp_before = exponent_2;
        diff_before = diff_2;
        sign_before = sign;
        
        // Change inputs while disabled
        @(negedge clk);
        opa = 64'h0;
        opb = 64'h0;
        // Wait for 5 cycles
        for (i = 0; i < 5; i++) begin
            @(posedge clk);
            @(negedge clk);
        end
        
        // Outputs should remain unchanged
        if (exponent_2 !== exp_before) begin
            $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] enable_low: exponent changed when disabled");
        end
        if (diff_2 !== diff_before) begin
            $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] enable_low: diff changed when disabled");
        end
        if (sign !== sign_before) begin
            $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] enable_low: sign changed when disabled");
        end
        
        // Test 14: Reset behavior
        @(negedge clk);
        rst = 1;
        // Wait for 5 cycles
        for (i = 0; i < 5; i++) begin
            @(posedge clk);
            @(negedge clk);
        end
        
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
        
        // All tests passed
        $display("PASS: [REQ_OPERAND_SELECTION]");
        $finish;
    end

endmodule
