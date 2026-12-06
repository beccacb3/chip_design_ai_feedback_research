`timescale 1ns/1ps

module tb_REQ_SUBTRACTION;
    // DUT signals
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
    
    // Task to apply stimulus and wait for result
    task apply_and_wait;
        input [63:0] a;
        input [63:0] b;
        input [2:0] op;
        input [55:0] expected_diff;
        input [10:0] expected_exp;
        input expected_sign;
        input string test_name;
        integer i;
        begin
            // Apply stimulus at negative edge to avoid races
            @(negedge clk);
            opa = a;
            opb = b;
            fpu_op = op;
            enable = 1;
            
            // Wait for result to settle (5 clock cycles for pipeline)
            for (i = 0; i < 5; i = i + 1) begin
                @(posedge clk);
            end
            @(negedge clk);
            
            // Check results
            if (diff_2 !== expected_diff) begin
                $fatal(1, "FAIL: [REQ_SUBTRACTION] %s: diff_2 mismatch. Expected %h, got %h", 
                       test_name, expected_diff, diff_2);
            end
            if (exponent_2 !== expected_exp) begin
                $fatal(1, "FAIL: [REQ_SUBTRACTION] %s: exponent_2 mismatch. Expected %h, got %h", 
                       test_name, expected_exp, exponent_2);
            end
            if (sign !== expected_sign) begin
                $fatal(1, "FAIL: [REQ_SUBTRACTION] %s: sign mismatch. Expected %b, got %b", 
                       test_name, expected_sign, sign);
            end
            
            test_count = test_count + 1;
            $display("INFO: [REQ_SUBTRACTION] %s passed", test_name);
        end
    endtask
    
    // Task to reset DUT
    task reset_dut;
        begin
            @(negedge clk);
            rst = 1;
            enable = 0;
            opa = 64'h0;
            opb = 64'h0;
            fpu_op = 3'b0;
            @(posedge clk);
            @(negedge clk);
            rst = 0;
        end
    endtask
    
    // Helper function to create IEEE 754 double
    function [63:0] make_double;
        input sign_bit;
        input [10:0] exp;
        input [51:0] mant;
        begin
            make_double = {sign_bit, exp, mant};
        end
    endfunction
    
    // Test scenarios
    initial begin
        // Initialize signals
        rst = 0;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: subtraction_performed - Basic subtraction
        // 1.5 - 0.5 = 1.0
        // 1.5 = 0x3FF8000000000000
        // 0.5 = 0x3FE0000000000000
        // Expected: 1.0 = 0x3FF0000000000000
        // diff_2 should be 0x00000000000000 (fraction bits only, no implicit 1)
        // exponent_2 should be 0x3FF
        // sign = 0
        apply_and_wait(
            64'h3FF8000000000000,  // 1.5
            64'h3FE0000000000000,  // 0.5
            3'b001,                // subtract operation
            56'h00000000000000,    // fraction bits for 1.0 (no implicit 1)
            11'h3FF,               // exponent for 1.0
            1'b0,                  // positive result
            "subtraction_performed_basic"
        );
        
        // Test 2: subtraction_performed - Larger difference
        // 3.0 - 1.0 = 2.0
        // 3.0 = 0x4008000000000000
        // 1.0 = 0x3FF0000000000000
        // Expected: 2.0 = 0x4000000000000000
        apply_and_wait(
            64'h4008000000000000,  // 3.0
            64'h3FF0000000000000,  // 1.0
            3'b001,
            56'h00000000000000,    // fraction bits for 2.0 (no implicit 1)
            11'h400,               // exponent for 2.0
            1'b0,
            "subtraction_performed_large_diff"
        );
        
        // Test 3: subtraction_with_equal_operands
        // 2.5 - 2.5 = 0.0
        // 2.5 = 0x4004000000000000
        apply_and_wait(
            64'h4004000000000000,  // 2.5
            64'h4004000000000000,  // 2.5
            3'b001,
            56'h0,                 // zero result
            11'h0,                 // exponent for zero
            1'b0,                  // sign for zero
            "subtraction_with_equal_operands"
        );
        
        // Test 4: subtraction_with_positive_result
        // 5.0 - 2.0 = 3.0 (positive)
        // 5.0 = 0x4014000000000000
        // 2.0 = 0x4000000000000000
        // Expected: 3.0 = 0x4008000000000000
        apply_and_wait(
            64'h4014000000000000,  // 5.0
            64'h4000000000000000,  // 2.0
            3'b001,
            56'h80000000000000,    // fraction bits for 3.0 (0.5 fraction)
            11'h400,               // exponent for 3.0
            1'b0,                  // positive result
            "subtraction_with_positive_result"
        );
        
        // Test 5: subtraction_with_positive_result - Small positive
        // 1.1 - 1.0 = 0.1 (positive)
        // 1.1 ≈ 0x3FF199999999999A
        // 1.0 = 0x3FF0000000000000
        apply_and_wait(
            64'h3FF199999999999A,  // 1.1
            64'h3FF0000000000000,  // 1.0
            3'b001,
            56'h999999999999A0,    // fraction bits for 0.1
            11'h3FB,               // exponent for 0.1
            1'b0,                  // positive result
            "subtraction_with_positive_result_small"
        );
        
        // Test 6: subtraction_performed - Different exponents
        // 100.0 - 1.0 = 99.0
        // 100.0 = 0x4059000000000000
        // 1.0 = 0x3FF0000000000000
        apply_and_wait(
            64'h4059000000000000,  // 100.0
            64'h3FF0000000000000,  // 1.0
            3'b001,
            56'h8C000000000000,    // fraction bits for 99.0
            11'h405,               // exponent for 99.0
            1'b0,
            "subtraction_performed_diff_exponents"
        );
        
        // Test 7: subtraction_with_equal_operands - Zero result with different signs
        // -3.0 - (-3.0) = 0.0
        // -3.0 = 0xC008000000000000
        apply_and_wait(
            64'hC008000000000000,  // -3.0
            64'hC008000000000000,  // -3.0
            3'b001,
            56'h0,                 // zero result
            11'h0,                 // exponent for zero
            1'b0,                  // sign for zero
            "subtraction_with_equal_operands_neg"
        );
        
        // Test 8: subtraction_with_positive_result - Large positive
        // 1.0e10 - 1.0 = 9999999999.0
        // 1.0e10 = 0x4202A05F20000000
        // 1.0 = 0x3FF0000000000000
        apply_and_wait(
            64'h4202A05F20000000,  // 1.0e10
            64'h3FF0000000000000,  // 1.0
            3'b001,
            56'h80000000000000,    // fraction bits for 9999999999.0
            11'h421,               // exponent for 9999999999.0
            1'b0,
            "subtraction_performed_large_positive"
        );
        
        // Test 9: subtraction_performed - Fractional result
        // 1.0 - 0.1 = 0.9
        // 1.0 = 0x3FF0000000000000
        // 0.1 = 0x3FB999999999999A
        apply_and_wait(
            64'h3FF0000000000000,  // 1.0
            64'h3FB999999999999A,  // 0.1
            3'b001,
            56'hCCCCCCCCCCCCD0,    // fraction bits for 0.9
            11'h3FE,               // exponent for 0.9
            1'b0,
            "subtraction_performed_fractional"
        );
        
        // Test 10: subtraction_with_positive_result - Very small positive
        // 1.0 - 0.9999999999999999 = 1.11e-16
        // 1.0 = 0x3FF0000000000000
        // 0.9999999999999999 = 0x3FEFFFFFFFFFFFFF
        apply_and_wait(
            64'h3FF0000000000000,  // 1.0
            64'h3FEFFFFFFFFFFFFF,  // 0.9999999999999999
            3'b001,
            56'h80000000000000,    // fraction bits for 1.11e-16
            11'h3C9,               // exponent for 1.11e-16
            1'b0,
            "subtraction_with_positive_result_tiny"
        );
        
        // Disable module and verify no operation
        @(negedge clk);
        enable = 0;
        @(posedge clk);
        @(negedge clk);
        
        // All tests passed
        $display("PASS: [REQ_SUBTRACTION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_SUBTRACTION] Testbench timeout");
    end

endmodule
