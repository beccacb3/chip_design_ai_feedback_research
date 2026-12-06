`timescale 1ns/1ps

module tb_REQ_SUBTRACTION;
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
    
    // Task to apply stimulus and wait for result
    task apply_stimulus;
        input [63:0] a;
        input [63:0] b;
        input [2:0] op;
        input [55:0] expected_diff;
        input expected_sign;
        input [10:0] expected_exp;
        input [1:0] scenario_id;
        integer wait_cycles;
        begin
            // Apply stimulus away from clock edge
            @(negedge clk);
            opa = a;
            opb = b;
            fpu_op = op;
            enable = 1;
            
            // Wait for result to settle (allow enough cycles for pipeline)
            for (wait_cycles = 0; wait_cycles < 20; wait_cycles = wait_cycles + 1) begin
                @(posedge clk);
            end
            @(negedge clk);
            
            // Check results
            if (diff_2 !== expected_diff) begin
                $fatal(1, "FAIL: [REQ_SUBTRACTION] Scenario %0d: diff_2 mismatch. Expected %h, got %h", 
                       scenario_id, expected_diff, diff_2);
            end
            if (sign !== expected_sign) begin
                $fatal(1, "FAIL: [REQ_SUBTRACTION] Scenario %0d: sign mismatch. Expected %b, got %b", 
                       scenario_id, expected_sign, sign);
            end
            if (exponent_2 !== expected_exp) begin
                $fatal(1, "FAIL: [REQ_SUBTRACTION] Scenario %0d: exponent_2 mismatch. Expected %h, got %h", 
                       scenario_id, expected_exp, exponent_2);
            end
            
            test_count = test_count + 1;
            $display("INFO: [REQ_SUBTRACTION] Scenario %0d passed", scenario_id);
            
            // Disable after test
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
    
    // Helper function to compute expected diff_2 from IEEE 754 result
    // diff_2 is the 52-bit mantissa (without implicit leading 1) left-aligned in 56 bits
    function [55:0] compute_diff;
        input [63:0] result;
        reg [51:0] mantissa;
        begin
            mantissa = result[51:0];
            compute_diff = {mantissa, 4'b0000};
        end
    endfunction
    
    // Test sequence
    initial begin
        // Initialize signals
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;
        
        // Reset sequence
        @(negedge clk);
        rst = 0;
        @(posedge clk);
        @(negedge clk);
        
        // Test 1: subtraction_performed - Basic subtraction
        // 1.5 - 0.5 = 1.0 (0x3FF0000000000000)
        // diff_2 = mantissa of 1.0 = 0x00000000000000
        // exponent_2 = 0x3FF
        apply_stimulus(64'h3FF8000000000000, 64'h3FE0000000000000, 3'b000,
                      56'h00000000000000, 1'b0, 11'h3FF, 2'd1);
        
        // Test 2: subtraction_performed - Larger subtraction
        // 3.0 - 1.0 = 2.0 (0x4000000000000000)
        // diff_2 = mantissa of 2.0 = 0x00000000000000
        // exponent_2 = 0x400
        apply_stimulus(64'h4008000000000000, 64'h3FF0000000000000, 3'b000,
                      56'h00000000000000, 1'b0, 11'h400, 2'd2);
        
        // Test 3: subtraction_with_equal_operands
        // 2.5 - 2.5 = 0.0
        apply_stimulus(64'h4004000000000000, 64'h4004000000000000, 3'b000,
                      56'h00000000000000, 1'b0, 11'h000, 2'd3);
        
        // Test 4: subtraction_with_equal_operands - Different signs
        // 1.0 - (-1.0) = 2.0 (since opb is negative, subtraction becomes addition)
        // 1.0 = 0x3FF0000000000000, -1.0 = 0xBFF0000000000000
        // Result: 2.0 = 0x4000000000000000
        apply_stimulus(64'h3FF0000000000000, 64'hBFF0000000000000, 3'b000,
                      56'h00000000000000, 1'b0, 11'h400, 2'd4);
        
        // Test 5: subtraction_with_positive_result
        // 5.0 - 2.0 = 3.0 (0x4008000000000000)
        // diff_2 = mantissa of 3.0 = 0x8000000000000 (52-bit) -> left-aligned: 0x80000000000000
        apply_stimulus(64'h4014000000000000, 64'h4000000000000000, 3'b000,
                      56'h80000000000000, 1'b0, 11'h400, 2'd5);
        
        // Test 6: subtraction_with_positive_result - Small positive result
        // 1.0 - 0.9999999999999999 = 5.55e-17 (0x3C90000000000000)
        // diff_2 = mantissa = 0x0000000000000
        // exponent_2 = 0x3C9
        apply_stimulus(64'h3FF0000000000000, 64'h3FEFFFFFFFFFFFFF, 3'b000,
                      56'h00000000000000, 1'b0, 11'h3C9, 2'd6);
        
        // Test 7: subtraction_performed - With different exponents
        // 100.0 - 1.0 = 99.0 (0x4058C00000000000)
        // diff_2 = mantissa of 99.0 = 0x8C00000000000 (52-bit) -> left-aligned: 0x8C000000000000
        // exponent_2 = 0x405
        apply_stimulus(64'h4059000000000000, 64'h3FF0000000000000, 3'b000,
                      56'h8C000000000000, 1'b0, 11'h405, 2'd7);
        
        // Test 8: subtraction_with_positive_result - Result requires normalization
        // 1.5 - 1.0 = 0.5 (0x3FE0000000000000)
        // diff_2 = mantissa of 0.5 = 0x0000000000000
        // exponent_2 = 0x3FE
        apply_stimulus(64'h3FF8000000000000, 64'h3FF0000000000000, 3'b000,
                      56'h00000000000000, 1'b0, 11'h3FE, 2'd8);
        
        // Test 9: subtraction_performed - Large mantissa difference
        // 1.9999999999999998 - 1.0 = 0.9999999999999998 (0x3FEFFFFFFFFFFFFF)
        // diff_2 = mantissa = 0xFFFFFFFFFFFFF (52-bit) -> left-aligned: 0xFFFFFFFFFFFFF0
        apply_stimulus(64'h3FFFFFFFFFFFFFFF, 64'h3FF0000000000000, 3'b000,
                      56'hFFFFFFFFFFFFF0, 1'b0, 11'h3FE, 2'd9);
        
        // Test 10: subtraction_with_equal_operands - Zero result
        // 0.0 - 0.0 = 0.0
        apply_stimulus(64'h0000000000000000, 64'h0000000000000000, 3'b000,
                      56'h00000000000000, 1'b0, 11'h000, 2'd10);
        
        // Test 11: subtraction_performed - Denormalized operand
        // 1.0 - denormal (2.47e-308) = approximately 1.0 (0x3FF0000000000000)
        // diff_2 = mantissa of 1.0 = 0x0000000000000
        // exponent_2 = 0x3FF
        apply_stimulus(64'h3FF0000000000000, 64'h0000000000000001, 3'b000,
                      56'h00000000000000, 1'b0, 11'h3FF, 2'd11);
        
        // Test 12: subtraction_with_positive_result - Very close numbers
        // 1.0000000000000002 - 1.0 = 2.22e-16 (0x3C90000000000000)
        // diff_2 = mantissa = 0x0000000000000
        // exponent_2 = 0x3C9
        apply_stimulus(64'h3FF0000000000001, 64'h3FF0000000000000, 3'b000,
                      56'h00000000000000, 1'b0, 11'h3C9, 2'd12);
        
        // Test 13: subtraction_performed - Negative result
        // 1.0 - 2.0 = -1.0 (0xBFF0000000000000)
        // diff_2 = mantissa of 1.0 = 0x0000000000000
        // exponent_2 = 0x3FF
        apply_stimulus(64'h3FF0000000000000, 64'h4000000000000000, 3'b000,
                      56'h00000000000000, 1'b1, 11'h3FF, 2'd13);
        
        // Test 14: subtraction_with_positive_result - Multiple normalization shifts
        // 1.0 - 0.5 = 0.5 (0x3FE0000000000000)
        // diff_2 = mantissa of 0.5 = 0x0000000000000
        // exponent_2 = 0x3FE
        apply_stimulus(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000,
                      56'h00000000000000, 1'b0, 11'h3FE, 2'd14);
        
        // Test 15: subtraction_performed - Large exponent difference
        // 1.0e10 - 1.0 = approximately 1.0e10 (0x4202A05F20000000)
        // diff_2 = mantissa = 0x2A05F20000000 (52-bit) -> left-aligned: 0x2A05F200000000
        // exponent_2 = 0x421
        apply_stimulus(64'h4202A05F20000000, 64'h3FF0000000000000, 3'b000,
                      56'h2A05F200000000, 1'b0, 11'h421, 2'd15);
        
        // All tests passed
        $display("PASS: [REQ_SUBTRACTION]");
        $finish;
    end
    
endmodule
