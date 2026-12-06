`timescale 1ns/1ps

module tb_REQ_SUBTRACTION;
    // DUT interface signals
    reg clk;
    reg rst;
    reg enable;
    reg [63:0] opa;
    reg [63:0] opb;
    reg [2:0] fpu_op;
    wire sign;
    wire [55:0] diff_2;
    wire [10:0] exponent_2;
    
    // Testbench local variables
    integer test_count;
    integer error_count;
    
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
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    
    // Task to apply reset
    task apply_reset;
        begin
            rst = 1;
            enable = 0;
            opa = 64'h0;
            opb = 64'h0;
            fpu_op = 3'b0;
            @(negedge clk);
            rst = 0;
            @(negedge clk);
        end
    endtask
    
    // Task to perform subtraction operation
    task perform_subtraction;
        input [63:0] a;
        input [63:0] b;
        input [2:0] op;
        input [55:0] expected_diff;
        input [10:0] expected_exp;
        input expected_sign;
        input string test_name;
        begin
            // Apply stimulus
            @(negedge clk);
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = op;
            
            // Wait for operation to complete (2 clock cycles for pipeline)
            @(posedge clk);
            @(posedge clk);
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
            
            // Disable after operation
            @(negedge clk);
            enable = 0;
        end
    endtask
    
    // Helper function to create IEEE 754 double precision number
    function [63:0] make_double;
        input sign_bit;
        input [10:0] exp;
        input [51:0] mantissa;
        begin
            make_double = {sign_bit, exp, mantissa};
        end
    endfunction
    
    // Test 1: Basic subtraction (positive result)
    // 1.5 - 0.5 = 1.0
    // 1.5 = 0x3FF8000000000000 (sign=0, exp=0x3FF, mantissa=0x8000000000000)
    // 0.5 = 0x3FE0000000000000 (sign=0, exp=0x3FE, mantissa=0x0000000000000)
    // Expected: 1.0 = 0x3FF0000000000000
    // After normalization: diff_2 should be 0x80000000000000, exponent_2 = 0x3FF
    task test_basic_subtraction;
        begin
            perform_subtraction(
                64'h3FF8000000000000,  // 1.5
                64'h3FE0000000000000,  // 0.5
                3'b000,                // subtract operation
                56'h80000000000000,    // normalized mantissa for 1.0
                11'h3FF,               // exponent for 1.0
                1'b0,                  // positive result
                "basic_subtraction"
            );
        end
    endtask
    
    // Test 2: Subtraction with equal operands
    // 2.0 - 2.0 = 0.0
    // 2.0 = 0x4000000000000000
    // Expected: 0.0 with exponent 0
    task test_equal_operands;
        begin
            perform_subtraction(
                64'h4000000000000000,  // 2.0
                64'h4000000000000000,  // 2.0
                3'b000,
                56'h00000000000000,    // zero result
                11'h000,               // exponent 0
                1'b0,                  // positive zero
                "equal_operands"
            );
        end
    endtask
    
    // Test 3: Subtraction with different exponents
    // 4.0 - 1.0 = 3.0
    // 4.0 = 0x4010000000000000 (exp=0x401, mantissa=0)
    // 1.0 = 0x3FF0000000000000 (exp=0x3FF, mantissa=0)
    // Expected: 3.0 = 0x4008000000000000
    // After normalization: mantissa = 0x80000000000000, exponent = 0x400
    task test_different_exponents;
        begin
            perform_subtraction(
                64'h4010000000000000,  // 4.0
                64'h3FF0000000000000,  // 1.0
                3'b000,
                56'h80000000000000,    // normalized mantissa for 3.0
                11'h400,               // exponent for 3.0
                1'b0,                  // positive result
                "different_exponents"
            );
        end
    endtask
    
    // Test 4: Subtraction with negative result
    // 0.5 - 1.5 = -1.0
    // Expected: sign=1, mantissa=0x80000000000000, exponent=0x3FF
    task test_negative_result;
        begin
            perform_subtraction(
                64'h3FE0000000000000,  // 0.5
                64'h3FF8000000000000,  // 1.5
                3'b000,
                56'h80000000000000,    // normalized mantissa for 1.0
                11'h3FF,               // exponent for 1.0
                1'b1,                  // negative result
                "negative_result"
            );
        end
    endtask
    
    // Test 5: Subtraction with denormalized operand
    // 1.0 - denormal = 1.0 (approximately)
    // denormal = 0x0000000000000001 (smallest denormal)
    task test_denormal_operand;
        begin
            perform_subtraction(
                64'h3FF0000000000000,  // 1.0
                64'h0000000000000001,  // smallest denormal
                3'b000,
                56'h80000000000000,    // normalized mantissa for 1.0
                11'h3FF,               // exponent for 1.0
                1'b0,                  // positive result
                "denormal_operand"
            );
        end
    endtask
    
    // Test 6: Subtraction with large exponent difference
    // 1.0e10 - 1.0 = 1.0e10 (approximately)
    // 1.0e10 = 0x4202A05F20000000
    task test_large_exponent_diff;
        begin
            perform_subtraction(
                64'h4202A05F20000000,  // 1.0e10
                64'h3FF0000000000000,  // 1.0
                3'b000,
                56'hA05F2000000000,    // mantissa for 1.0e10
                11'h422,               // exponent for 1.0e10
                1'b0,                  // positive result
                "large_exponent_diff"
            );
        end
    endtask
    
    // Test 7: Subtraction with zero operands
    // 0.0 - 0.0 = 0.0
    task test_zero_operands;
        begin
            perform_subtraction(
                64'h0000000000000000,  // 0.0
                64'h0000000000000000,  // 0.0
                3'b000,
                56'h00000000000000,    // zero result
                11'h000,               // exponent 0
                1'b0,                  // positive zero
                "zero_operands"
            );
        end
    endtask
    
    // Test 8: Subtraction with one zero operand
    // 1.0 - 0.0 = 1.0
    task test_one_zero_operand;
        begin
            perform_subtraction(
                64'h3FF0000000000000,  // 1.0
                64'h0000000000000000,  // 0.0
                3'b000,
                56'h80000000000000,    // normalized mantissa for 1.0
                11'h3FF,               // exponent for 1.0
                1'b0,                  // positive result
                "one_zero_operand"
            );
        end
    endtask
    
    // Test 9: Subtraction with same exponent but different mantissas
    // 1.5 - 1.25 = 0.25
    // 1.5 = 0x3FF8000000000000
    // 1.25 = 0x3FF4000000000000
    // Expected: 0.25 = 0x3FD0000000000000
    task test_same_exponent_diff_mantissa;
        begin
            perform_subtraction(
                64'h3FF8000000000000,  // 1.5
                64'h3FF4000000000000,  // 1.25
                3'b000,
                56'h80000000000000,    // normalized mantissa for 0.25
                11'h3FD,               // exponent for 0.25
                1'b0,                  // positive result
                "same_exponent_diff_mantissa"
            );
        end
    endtask
    
    // Test 10: Subtraction with result requiring normalization shift
    // 1.0 - 0.75 = 0.25
    // 1.0 = 0x3FF0000000000000
    // 0.75 = 0x3FE8000000000000
    // Expected: 0.25 = 0x3FD0000000000000
    task test_normalization_shift;
        begin
            perform_subtraction(
                64'h3FF0000000000000,  // 1.0
                64'h3FE8000000000000,  // 0.75
                3'b000,
                56'h80000000000000,    // normalized mantissa for 0.25
                11'h3FD,               // exponent for 0.25
                1'b0,                  // positive result
                "normalization_shift"
            );
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        error_count = 0;
        
        // Initialize signals
        rst = 0;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;
        
        // Apply reset
        apply_reset;
        
        // Run all tests
        test_basic_subtraction;
        test_equal_operands;
        test_different_exponents;
        test_negative_result;
        test_denormal_operand;
        test_large_exponent_diff;
        test_zero_operands;
        test_one_zero_operand;
        test_same_exponent_diff_mantissa;
        test_normalization_shift;
        
        // Report results
        $display("INFO: [REQ_SUBTRACTION] Total tests executed: %0d", test_count);
        $display("PASS: [REQ_SUBTRACTION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_SUBTRACTION] Testbench timeout");
    end

endmodule
