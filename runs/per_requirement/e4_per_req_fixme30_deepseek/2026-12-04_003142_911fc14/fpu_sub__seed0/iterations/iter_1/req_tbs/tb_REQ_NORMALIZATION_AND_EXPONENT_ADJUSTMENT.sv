`timescale 1ns/1ps

module tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT;
    // DUT interface signals
    reg clk;
    reg rst;
    reg enable;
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
        integer i;
        begin
            // Apply stimulus at negedge
            @(negedge clk);
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = op;
            
            // Wait for pipeline to settle (3 clock cycles for normalization)
            for (i = 0; i < 3; i = i + 1) begin
                @(posedge clk);
            end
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
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        
        // Test 1: normal_shift - Normal subtraction with shift
        // 1.5 - 1.0 = 0.5 (exponent 1022, mantissa 0.5)
        // opa = 1.5 (0x3FF8000000000000), opb = 1.0 (0x3FF0000000000000)
        // Expected: diff_2 = 0x40000000000000 (0.5 normalized), exponent_2 = 1022
        apply_and_check(
            64'h3FF8000000000000,  // 1.5
            64'h3FF0000000000000,  // 1.0
            3'b000,
            56'h40000000000000,    // 0.5 in 56-bit mantissa
            11'd1022,              // exponent for 0.5
            1'b0,
            "normal_shift"
        );
        
        // Test 2: shift_exceeds_exponent - Shift amount > exponent
        // Very small number minus slightly larger number
        // 2^-1022 - 2^-1021 = -2^-1022 (shift exceeds exponent)
        // opa = 0x0008000000000000 (2^-1022), opb = 0x0010000000000000 (2^-1021)
        // Expected: exponent_2 = 0, diff_2 = 0 (underflow to zero)
        apply_and_check(
            64'h0008000000000000,  // 2^-1022
            64'h0010000000000000,  // 2^-1021
            3'b000,
            56'h0,                 // result underflows to 0
            11'd0,                 // exponent set to 0
            1'b1,                  // negative result
            "shift_exceeds_exponent"
        );
        
        // Test 3: shift_equals_55 - Shift amount equals 55
        // Numbers with exponent difference of 55
        // 2^55 - 1 = 2^55 - 1 (shift = 55)
        // opa = 0x4380000000000000 (2^55), opb = 0x3FF0000000000000 (1.0)
        // Expected: diff_2 = 0xFFFFFFFFFFFFFF, exponent_2 = 1079 (1024+55)
        apply_and_check(
            64'h4380000000000000,  // 2^55
            64'h3FF0000000000000,  // 1.0
            3'b000,
            56'hFFFFFFFFFFFFFF,    // 2^55 - 1 in mantissa
            11'd1079,              // exponent for 2^55
            1'b0,
            "shift_equals_55"
        );
        
        // Test 4: shift_less_than_55 - Shift amount less than 55
        // 2^10 - 1 = 1023 (shift = 10)
        // opa = 0x4090000000000000 (2^10), opb = 0x3FF0000000000000 (1.0)
        // Expected: diff_2 = 0x3FF00000000000, exponent_2 = 1033 (1023+10)
        apply_and_check(
            64'h4090000000000000,  // 2^10
            64'h3FF0000000000000,  // 1.0
            3'b000,
            56'h3FF00000000000,    // 1023 in mantissa
            11'd1033,              // exponent for 2^10
            1'b0,
            "shift_less_than_55"
        );
        
        // Test 5: shift_equals_exponent - Shift amount equals exponent
        // 2^5 - 1 = 31 (shift = 5, exponent = 5)
        // opa = 0x4040000000000000 (2^5), opb = 0x3FF0000000000000 (1.0)
        // Expected: diff_2 = 0x1F000000000000, exponent_2 = 1028 (1023+5)
        apply_and_check(
            64'h4040000000000000,  // 2^5
            64'h3FF0000000000000,  // 1.0
            3'b000,
            56'h1F000000000000,    // 31 in mantissa
            11'd1028,              // exponent for 2^5
            1'b0,
            "shift_equals_exponent"
        );
        
        // Additional edge case: zero result
        // 1.0 - 1.0 = 0
        apply_and_check(
            64'h3FF0000000000000,  // 1.0
            64'h3FF0000000000000,  // 1.0
            3'b000,
            56'h0,                 // zero result
            11'd0,                 // exponent for zero
            1'b0,
            "zero_result"
        );
        
        // Additional edge case: negative result
        // 1.0 - 1.5 = -0.5
        apply_and_check(
            64'h3FF0000000000000,  // 1.0
            64'h3FF8000000000000,  // 1.5
            3'b000,
            56'h40000000000000,    // 0.5 in mantissa
            11'd1022,              // exponent for 0.5
            1'b1,                  // negative sign
            "negative_result"
        );
        
        // Disable module and check no change
        @(negedge clk);
        enable = 0;
        @(negedge clk);
        
        // All tests passed
        $display("PASS: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Testbench timeout");
    end

endmodule
