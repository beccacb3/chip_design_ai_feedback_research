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
        input expected_sign;
        input [55:0] expected_diff;
        input [10:0] expected_exp;
        input [127:0] test_name;
        integer i;
        begin
            // Apply stimulus away from clock edge
            @(negedge clk);
            opa = a;
            opb = b;
            fpu_op = op;
            enable = 1;
            
            // Wait for pipeline to complete (multiple cycles)
            // The DUT requires several cycles for alignment, subtraction, and normalization
            // Increased to 20 cycles to ensure pipeline completion
            for (i = 0; i < 20; i = i + 1) begin
                @(posedge clk);
            end
            @(negedge clk);
            
            // Check outputs
            if (sign !== expected_sign) begin
                $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] %0s: sign mismatch. Expected %b, got %b", 
                       test_name, expected_sign, sign);
            end
            if (diff_2 !== expected_diff) begin
                $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] %0s: diff_2 mismatch. Expected %h, got %h", 
                       test_name, expected_diff, diff_2);
            end
            if (exponent_2 !== expected_exp) begin
                $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] %0s: exponent_2 mismatch. Expected %0d, got %0d", 
                       test_name, expected_exp, exponent_2);
            end
            
            test_count = test_count + 1;
            enable = 0;
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;
        
        // Reset
        @(negedge clk);
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        
        // Test 1: normal_output
        // 1.5 - 0.5 = 1.0
        // opa = 1.5 = 0x3FF8000000000000
        // opb = 0.5 = 0x3FE0000000000000
        // Expected: sign=0, diff_2=0x80000000000000 (1.0 with leading 0), exponent_2=0x3FF
        begin
            reg [55:0] expected_diff;
            reg [10:0] expected_exp;
            expected_diff = 56'h80000000000000; // 1.0 normalized
            expected_exp = 11'h3FF;
            apply_and_check(64'h3FF8000000000000, 64'h3FE0000000000000, 3'b0, 
                           1'b0, expected_diff, expected_exp, "normal_output");
        end
        
        // Test 2: normalized_input_denormal_output
        // Smallest normalized number minus something to produce denormal
        // opa = 2^-1022 (smallest normal) = 0x0010000000000000
        // opb = 2^-1023 (largest denormal) = 0x000FFFFFFFFFFFFF
        // Result should be denormal
        begin
            reg [55:0] expected_diff;
            reg [10:0] expected_exp;
            // 2^-1022 - 2^-1023 = 2^-1023 (denormal)
            expected_diff = 56'h80000000000000; // 2^-1023 as denormal
            expected_exp = 11'h0; // Denormal output
            apply_and_check(64'h0010000000000000, 64'h000FFFFFFFFFFFFF, 3'b0,
                           1'b0, expected_diff, expected_exp, "normalized_input_denormal_output");
        end
        
        // Test 3: shift_equals_55_output
        // Create scenario where shift amount equals 55
        // opa = 1.0, opb = 1.0 - 2^-55 (very close numbers)
        // opa = 0x3FF0000000000000
        // opb = 0x3FEFFFFFFFFFFFFF (approximately)
        begin
            reg [55:0] expected_diff;
            reg [10:0] expected_exp;
            // Result is 2^-55, shift amount = 55, exponent_2 should be 0
            expected_diff = 56'h80000000000000; // 2^-55 normalized
            expected_exp = 11'h0; // Shift equals 55, exponent set to 0
            apply_and_check(64'h3FF0000000000000, 64'h3FEFFFFFFFFFFFFF, 3'b0,
                           1'b0, expected_diff, expected_exp, "shift_equals_55_output");
        end
        
        // Test 4: shift_not_55_output
        // Normal subtraction with shift less than 55
        // opa = 3.0, opb = 1.0 => result = 2.0
        // opa = 0x4008000000000000
        // opb = 0x3FF0000000000000
        begin
            reg [55:0] expected_diff;
            reg [10:0] expected_exp;
            expected_diff = 56'h80000000000000; // 2.0 normalized
            expected_exp = 11'h400; // exponent for 2.0
            apply_and_check(64'h4008000000000000, 64'h3FF0000000000000, 3'b0,
                           1'b0, expected_diff, expected_exp, "shift_not_55_output");
        end
        
        // Additional edge case: negative result
        // opa = 0.5, opb = 1.5 => result = -1.0
        begin
            reg [55:0] expected_diff;
            reg [10:0] expected_exp;
            expected_diff = 56'h80000000000000; // 1.0 magnitude
            expected_exp = 11'h3FF;
            apply_and_check(64'h3FE0000000000000, 64'h3FF8000000000000, 3'b0,
                           1'b1, expected_diff, expected_exp, "negative_result");
        end
        
        // Test with fpu_op affecting sign (if applicable)
        // Assuming fpu_op=1 might indicate subtraction with sign change
        begin
            reg [55:0] expected_diff;
            reg [10:0] expected_exp;
            expected_diff = 56'h80000000000000;
            expected_exp = 11'h3FF;
            apply_and_check(64'h3FF8000000000000, 64'h3FE0000000000000, 3'b1,
                           1'b0, expected_diff, expected_exp, "fpu_op_variant");
        end
        
        $display("PASS: [REQ_FINAL_RESULT_COMPOSITION]");
        $finish;
    end
    
endmodule
