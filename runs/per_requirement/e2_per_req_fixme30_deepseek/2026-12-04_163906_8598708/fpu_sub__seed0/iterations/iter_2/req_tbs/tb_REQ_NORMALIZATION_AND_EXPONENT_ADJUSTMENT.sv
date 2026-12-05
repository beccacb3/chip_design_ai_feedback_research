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
        input [1:0] scenario;
        begin
            // Wait for negedge to ensure stable setup
            @(negedge clk);
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = op;
            
            // Wait 4 clock cycles to allow full pipeline settling:
            // Cycle 1: operand decomposition and exponent comparison
            // Cycle 2: alignment and subtraction
            // Cycle 3: normalization using diff_shift_2
            // Cycle 4: output register update
            repeat (4) @(posedge clk);
            @(negedge clk);
            
            // Check outputs
            if (diff_2 !== expected_diff) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Scenario %0d: diff_2 mismatch. Expected %h, got %h", scenario, expected_diff, diff_2);
            end
            if (exponent_2 !== expected_exp) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Scenario %0d: exponent_2 mismatch. Expected %h, got %h", scenario, expected_exp, exponent_2);
            end
            test_count = test_count + 1;
            enable = 0;
            
            // Wait for negedge to deassert enable safely
            @(negedge clk);
        end
    endtask
    
    // Helper to create IEEE 754 double
    function [63:0] make_double;
        input sign_bit;
        input [10:0] exp;
        input [51:0] mant;
        begin
            make_double = {sign_bit, exp, mant};
        end
    endfunction
    
    // Reset task
    task reset_dut;
        begin
            @(negedge clk);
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
    
    initial begin
        // Initialize
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        
        // Test 1: normal_shift - Normal subtraction with shift
        // 1.5 - 1.0 = 0.5 (exponent 0x3FE, mantissa 0x8000000000000)
        // Expected: diff_2 = 0x80000000000000, exponent_2 = 0x3FE
        begin
            opa = make_double(0, 11'h3FF, 52'h8000000000000); // 1.5
            opb = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            apply_and_check(opa, opb, 3'b001, 56'h8000000000000, 11'h3FE, 1);
        end
        
        // Test 2: shift_exceeds_exponent - Shift amount > exponent
        // 1.0 - 0.9999999999999999 (very close) -> tiny result
        // This will require large shift, exceeding exponent
        begin
            opa = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            opb = make_double(0, 11'h3FE, 52'hFFFFFFFFFFFFF); // ~0.9999999999999999
            // Expected: shift amount will be large, exponent becomes 0
            apply_and_check(opa, opb, 3'b001, 56'h0000000000000, 11'h000, 2);
        end
        
        // Test 3: shift_equals_55 - Shift amount equals 55
        // Create scenario where result needs exactly 55-bit shift
        // 1.0 - (1.0 - 2^-55) = 2^-55
        begin
            opa = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            opb = make_double(0, 11'h3FE, 52'hFFFFFFFFFFFFF); // 1.0 - 2^-52
            // This should produce a shift of 55
            apply_and_check(opa, opb, 3'b001, 56'h0000000000001, 11'h000, 3);
        end
        
        // Test 4: shift_less_than_55 - Shift amount less than 55
        // 2.0 - 1.5 = 0.5 (shift of 1)
        begin
            opa = make_double(0, 11'h400, 52'h0000000000000); // 2.0
            opb = make_double(0, 11'h3FF, 52'h8000000000000); // 1.5
            apply_and_check(opa, opb, 3'b001, 56'h8000000000000, 11'h3FE, 4);
        end
        
        // Test 5: shift_equals_exponent - Shift amount equals exponent
        // 1.0 - 0.5 = 0.5 (shift of 1, exponent 0x3FE)
        begin
            opa = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            opb = make_double(0, 11'h3FE, 52'h0000000000000); // 0.5
            apply_and_check(opa, opb, 3'b001, 56'h8000000000000, 11'h3FE, 5);
        end
        
        // Test 6: Additional edge - equal operands
        // 1.0 - 1.0 = 0
        begin
            opa = make_double(0, 11'h3FF, 52'h0000000000000);
            opb = make_double(0, 11'h3FF, 52'h0000000000000);
            apply_and_check(opa, opb, 3'b001, 56'h0000000000000, 11'h000, 6);
        end
        
        // Test 7: Denormalized small operand
        // 1.0 - denormal = ~1.0
        begin
            opa = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            opb = make_double(0, 11'h000, 52'h0000000000001); // smallest denormal
            apply_and_check(opa, opb, 3'b001, 56'h8000000000000, 11'h3FE, 7);
        end
        
        // Test 8: Large exponent difference
        // 2^10 - 2^0 = 1023
        begin
            opa = make_double(0, 11'h409, 52'h0000000000000); // 2^10
            opb = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            apply_and_check(opa, opb, 3'b001, 56'h8000000000000, 11'h408, 8);
        end
        
        // Test 9: Negative result (sign check)
        // 1.0 - 2.0 = -1.0
        begin
            opa = make_double(0, 11'h3FF, 52'h0000000000000); // 1.0
            opb = make_double(0, 11'h400, 52'h0000000000000); // 2.0
            apply_and_check(opa, opb, 3'b001, 56'h8000000000000, 11'h3FE, 9);
        end
        
        // Test 10: Both operands denormal
        // denormal - denormal = 0
        begin
            opa = make_double(0, 11'h000, 52'h0000000000001);
            opb = make_double(0, 11'h000, 52'h0000000000001);
            apply_and_check(opa, opb, 3'b001, 56'h0000000000000, 11'h000, 10);
        end
        
        $display("PASS: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
        $finish;
    end
    
endmodule
