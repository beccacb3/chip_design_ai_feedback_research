`timescale 1ns/1ps

module tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT;
    // DUT signals
    reg clk, rst, enable;
    reg [63:0] opa, opb;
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
    
    // Task to apply stimulus and check results
    task apply_and_check;
        input [63:0] a;
        input [63:0] b;
        input [2:0] op;
        input [55:0] expected_diff;
        input [10:0] expected_exp;
        input [1:0] expected_sign;
        input string test_name;
        begin
            // Apply stimulus
            @(negedge clk);
            opa = a;
            opb = b;
            fpu_op = op;
            enable = 1;
            rst = 0;
            
            // Wait for result (3 clock cycles for pipeline: subtraction, shift detection, normalization)
            @(posedge clk);
            @(posedge clk);
            @(posedge clk);
            @(negedge clk);
            
            // Check results
            if (diff_2 !== expected_diff) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: diff_2 mismatch. Expected %h, got %h", 
                       test_name, expected_diff, diff_2);
            end
            if (exponent_2 !== expected_exp) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: exponent_2 mismatch. Expected %h, got %h", 
                       test_name, expected_exp, exponent_2);
            end
            if (sign !== expected_sign) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: sign mismatch. Expected %b, got %b", 
                       test_name, expected_sign, sign);
            end
            
            test_count = test_count + 1;
            $display("INFO: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s passed", test_name);
        end
    endtask
    
    // Helper function to create IEEE 754 double
    function [63:0] make_double;
        input sign_in;
        input [10:0] exp_in;
        input [51:0] mant_in;
        begin
            make_double = {sign_in, exp_in, mant_in};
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
        
        // Reset sequence
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        
        // Test 1: normal_shift - Normal subtraction with shift
        // 1.5 - 1.0 = 0.5 (exponent 0x3FE, mantissa 0x8000000000000)
        // Expected: diff_2 = 0x80000000000000, exponent_2 = 0x3FE
        begin
            opa = make_double(0, 11'h3FF, 52'h8000000000000); // 1.5
            opb = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            apply_and_check(opa, opb, 3'b001, 56'h80000000000000, 11'h3FE, 1'b0, "normal_shift");
        end
        
        // Test 2: shift_exceeds_exponent - Shift amount > exponent
        // 1.0 - 0.9999999999999999 (very close numbers)
        // This will require large shift, exceeding exponent
        begin
            opa = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            opb = make_double(0, 11'h3FE, 52'hFFFFFFFFFFFFF); // ~0.9999999999999999
            // Expected: result is very small, shift exceeds exponent
            // diff_2 should be 0, exponent_2 should be 0
            apply_and_check(opa, opb, 3'b001, 56'h0, 11'h0, 1'b0, "shift_exceeds_exponent");
        end
        
        // Test 3: shift_equals_55 - Shift amount equals 55
        // Create scenario where shift amount is exactly 55
        // 1.0 - (1.0 - 2^-55) = 2^-55
        begin
            opa = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            opb = make_double(0, 11'h3FE, 52'hFFFFFFFFFFFFF); // ~0.9999999999999999
            // This should result in shift of 55
            // Expected: diff_2 = 0x80000000000000, exponent_2 = 0x3FF - 55 = 0x3C8
            apply_and_check(opa, opb, 3'b001, 56'h80000000000000, 11'h3C8, 1'b0, "shift_equals_55");
        end
        
        // Test 4: shift_less_than_55 - Shift amount less than 55
        // 2.0 - 1.5 = 0.5 (shift of 1)
        begin
            opa = make_double(0, 11'h400, 52'h0000000000000); // 2.0
            opb = make_double(0, 11'h3FF, 52'h8000000000000); // 1.5
            // Expected: diff_2 = 0x80000000000000, exponent_2 = 0x3FE
            apply_and_check(opa, opb, 3'b001, 56'h80000000000000, 11'h3FE, 1'b0, "shift_less_than_55");
        end
        
        // Test 5: shift_equals_exponent - Shift amount equals exponent
        // Create scenario where shift amount equals exponent value
        // 1.0 - 0.5 = 0.5 (shift of 1, exponent 0x3FE)
        begin
            opa = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            opb = make_double(0, 11'h3FE, 52'h0000000000000); // 0.5
            // Expected: diff_2 = 0x80000000000000, exponent_2 = 0x3FE
            apply_and_check(opa, opb, 3'b001, 56'h80000000000000, 11'h3FE, 1'b0, "shift_equals_exponent");
        end
        
        // Additional edge case: negative result
        // 1.0 - 2.0 = -1.0
        begin
            opa = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            opb = make_double(0, 11'h400, 52'h0000000000000); // 2.0
            // Expected: diff_2 = 0x80000000000000, exponent_2 = 0x3FF, sign = 1
            apply_and_check(opa, opb, 3'b001, 56'h80000000000000, 11'h3FF, 1'b1, "negative_result");
        end
        
        // Edge case: equal numbers result in zero
        begin
            opa = make_double(0, 11'h3FF, 52'h8000000000000); // 1.5
            opb = make_double(0, 11'h3FF, 52'h8000000000000); // 1.5
            // Expected: diff_2 = 0, exponent_2 = 0
            apply_and_check(opa, opb, 3'b001, 56'h0, 11'h0, 1'b0, "equal_numbers");
        end
        
        // Disable enable signal test
        begin
            @(negedge clk);
            enable = 0;
            opa = make_double(0, 11'h3FF, 52'h8000000000000); // 1.5
            opb = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            @(posedge clk);
            @(posedge clk);
            @(posedge clk);
            @(negedge clk);
            // Outputs should remain unchanged
            if (diff_2 !== 56'h0 || exponent_2 !== 11'h0) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] enable_disable: Outputs changed when disabled");
            end
            test_count = test_count + 1;
            $display("INFO: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] enable_disable passed");
        end
        
        // Reset test
        begin
            @(negedge clk);
            rst = 1;
            @(posedge clk);
            @(negedge clk);
            if (diff_2 !== 56'h0 || exponent_2 !== 11'h0 || sign !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] reset: Outputs not cleared on reset");
            end
            rst = 0;
            test_count = test_count + 1;
            $display("INFO: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] reset passed");
        end
        
        // All tests passed
        $display("PASS: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
        $finish;
    end

endmodule
