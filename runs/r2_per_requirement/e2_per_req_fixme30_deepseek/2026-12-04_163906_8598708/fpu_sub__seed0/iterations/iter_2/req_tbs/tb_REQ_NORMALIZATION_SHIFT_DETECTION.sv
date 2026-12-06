`timescale 1ns/1ps

module tb_REQ_NORMALIZATION_SHIFT_DETECTION;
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
    integer test_count;
    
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
        input [10:0] expected_exp;
        input expected_sign;
        input string test_name;
        integer i;
        begin
            // Drive inputs away from clock edge
            @(negedge clk);
            opa = a;
            opb = b;
            fpu_op = op;
            enable = 1;
            
            // Wait for pipeline to fully settle (10 clock cycles)
            // The DUT has sequential stages: diff_shift, diff_shift_2, diff_1, diff_2
            for (i = 0; i < 10; i++) begin
                @(posedge clk);
            end
            @(negedge clk);
            
            // Check outputs
            if (diff_2 !== expected_diff) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: diff_2 mismatch. Expected %h, got %h", 
                       test_name, expected_diff, diff_2);
            end
            if (exponent_2 !== expected_exp) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: exponent_2 mismatch. Expected %h, got %h", 
                       test_name, expected_exp, exponent_2);
            end
            if (sign !== expected_sign) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: sign mismatch. Expected %b, got %b", 
                       test_name, expected_sign, sign);
            end
            
            test_count = test_count + 1;
            enable = 0;
        end
    endtask
    
    // Test 1: diff_msb_set - MSB of diff is set (shift amount = 0)
    task test_diff_msb_set;
        begin
            // 1.5 - 1.0 = 0.5 (mantissa has MSB set)
            // opa = 1.5 (0x3FF8000000000000)
            // opb = 1.0 (0x3FF0000000000000)
            // Expected: diff_2 = 0x80000000000000 (0.5 normalized), exp = 0x3FE
            apply_stimulus(64'h3FF8000000000000, 64'h3FF0000000000000, 3'b000,
                          56'h80000000000000, 11'h3FE, 1'b0, "diff_msb_set");
        end
    endtask
    
    // Test 2: diff_second_bit_set - Second bit of diff is set (shift amount = 1)
    task test_diff_second_bit_set;
        begin
            // 1.25 - 1.0 = 0.25 (second bit set)
            // opa = 1.25 (0x3FF4000000000000)
            // opb = 1.0 (0x3FF0000000000000)
            // Expected: diff_2 = 0x80000000000000 (0.25 normalized), exp = 0x3FD
            apply_stimulus(64'h3FF4000000000000, 64'h3FF0000000000000, 3'b000,
                          56'h80000000000000, 11'h3FD, 1'b0, "diff_second_bit_set");
        end
    endtask
    
    // Test 3: diff_zero - Subtraction result is zero
    task test_diff_zero;
        begin
            // 1.0 - 1.0 = 0.0
            // opa = 1.0 (0x3FF0000000000000)
            // opb = 1.0 (0x3FF0000000000000)
            // Expected: diff_2 = 0, exp = 0
            apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000,
                          56'h00000000000000, 11'h000, 1'b0, "diff_zero");
        end
    endtask
    
    // Test 4: diff_shift_2 - Shift amount of 2
    task test_diff_shift_2;
        begin
            // 1.125 - 1.0 = 0.125 (third bit set, shift = 2)
            // opa = 1.125 (0x3FF2000000000000)
            // opb = 1.0 (0x3FF0000000000000)
            // Expected: diff_2 = 0x80000000000000 (0.125 normalized), exp = 0x3FC
            apply_stimulus(64'h3FF2000000000000, 64'h3FF0000000000000, 3'b000,
                          56'h80000000000000, 11'h3FC, 1'b0, "diff_shift_2");
        end
    endtask
    
    // Test 5: large_normalization_shift - Large shift amount
    task test_large_normalization_shift;
        begin
            // 1.0000000000000002 - 1.0 = very small number (large shift)
            // opa = 1.0000000000000002 (0x3FF0000000000001)
            // opb = 1.0 (0x3FF0000000000000)
            // Expected: diff_2 = 0x80000000000000 (normalized), exp = 0x3C0 (shift ~62)
            apply_stimulus(64'h3FF0000000000001, 64'h3FF0000000000000, 3'b000,
                          56'h80000000000000, 11'h3C0, 1'b0, "large_normalization_shift");
        end
    endtask
    
    // Test 6: diff_msb_set with negative result
    task test_diff_msb_set_negative;
        begin
            // 1.0 - 1.5 = -0.5 (MSB set, negative)
            // opa = 1.0 (0x3FF0000000000000)
            // opb = 1.5 (0x3FF8000000000000)
            // Expected: diff_2 = 0x80000000000000 (0.5 normalized), exp = 0x3FE, sign = 1
            apply_stimulus(64'h3FF0000000000000, 64'h3FF8000000000000, 3'b000,
                          56'h80000000000000, 11'h3FE, 1'b1, "diff_msb_set_negative");
        end
    endtask
    
    // Test 7: diff_second_bit_set with negative result
    task test_diff_second_bit_set_negative;
        begin
            // 1.0 - 1.25 = -0.25 (second bit set, negative)
            // opa = 1.0 (0x3FF0000000000000)
            // opb = 1.25 (0x3FF4000000000000)
            // Expected: diff_2 = 0x80000000000000 (0.25 normalized), exp = 0x3FD, sign = 1
            apply_stimulus(64'h3FF0000000000000, 64'h3FF4000000000000, 3'b000,
                          56'h80000000000000, 11'h3FD, 1'b1, "diff_second_bit_set_negative");
        end
    endtask
    
    // Test 8: diff_shift_2 with negative result
    task test_diff_shift_2_negative;
        begin
            // 1.0 - 1.125 = -0.125 (third bit set, shift = 2, negative)
            // opa = 1.0 (0x3FF0000000000000)
            // opb = 1.125 (0x3FF2000000000000)
            // Expected: diff_2 = 0x80000000000000 (0.125 normalized), exp = 0x3FC, sign = 1
            apply_stimulus(64'h3FF0000000000000, 64'h3FF2000000000000, 3'b000,
                          56'h80000000000000, 11'h3FC, 1'b1, "diff_shift_2_negative");
        end
    endtask
    
    // Test 9: large_normalization_shift with negative result
    task test_large_normalization_shift_negative;
        begin
            // 1.0 - 1.0000000000000002 = -very small number (large shift, negative)
            // opa = 1.0 (0x3FF0000000000000)
            // opb = 1.0000000000000002 (0x3FF0000000000001)
            // Expected: diff_2 = 0x80000000000000 (normalized), exp = 0x3C0, sign = 1
            apply_stimulus(64'h3FF0000000000000, 64'h3FF0000000000001, 3'b000,
                          56'h80000000000000, 11'h3C0, 1'b1, "large_normalization_shift_negative");
        end
    endtask
    
    // Test 10: diff_zero with negative operands
    task test_diff_zero_negative;
        begin
            // -1.0 - (-1.0) = 0.0
            // opa = -1.0 (0xBFF0000000000000)
            // opb = -1.0 (0xBFF0000000000000)
            // Expected: diff_2 = 0, exp = 0, sign = 0
            apply_stimulus(64'hBFF0000000000000, 64'hBFF0000000000000, 3'b000,
                          56'h00000000000000, 11'h000, 1'b0, "diff_zero_negative");
        end
    endtask
    
    // Test 11: diff_msb_set with denormalized operand
    task test_diff_msb_set_denorm;
        begin
            // 1.0 - denormalized small = ~1.0 (MSB set)
            // opa = 1.0 (0x3FF0000000000000)
            // opb = denormalized (0x0000000000000001)
            // Expected: diff_2 = 0x80000000000000 (1.0 normalized), exp = 0x3FF
            apply_stimulus(64'h3FF0000000000000, 64'h0000000000000001, 3'b000,
                          56'h80000000000000, 11'h3FF, 1'b0, "diff_msb_set_denorm");
        end
    endtask
    
    // Test 12: diff_second_bit_set with denormalized operand
    task test_diff_second_bit_set_denorm;
        begin
            // 1.0 - denormalized slightly larger = ~0.9999 (second bit set)
            // opa = 1.0 (0x3FF0000000000000)
            // opb = denormalized (0x000FFFFFFFFFFFFF)
            // Expected: diff_2 = 0x80000000000000 (normalized), exp = 0x3FE
            apply_stimulus(64'h3FF0000000000000, 64'h000FFFFFFFFFFFFF, 3'b000,
                          56'h80000000000000, 11'h3FE, 1'b0, "diff_second_bit_set_denorm");
        end
    endtask
    
    // Test 13: diff_shift_2 with different exponents
    task test_diff_shift_2_diff_exp;
        begin
            // 2.0 - 1.875 = 0.125 (shift = 2)
            // opa = 2.0 (0x4000000000000000)
            // opb = 1.875 (0x3FFE000000000000)
            // Expected: diff_2 = 0x80000000000000 (0.125 normalized), exp = 0x3FC
            apply_stimulus(64'h4000000000000000, 64'h3FFE000000000000, 3'b000,
                          56'h80000000000000, 11'h3FC, 1'b0, "diff_shift_2_diff_exp");
        end
    endtask
    
    // Test 14: large_normalization_shift with different exponents
    task test_large_normalization_shift_diff_exp;
        begin
            // 2.0 - 1.9999999999999998 = very small (large shift)
            // opa = 2.0 (0x4000000000000000)
            // opb = 1.9999999999999998 (0x3FFFFFFFFFFFFFFF)
            // Expected: diff_2 = 0x80000000000000 (normalized), exp = 0x3C0
            apply_stimulus(64'h4000000000000000, 64'h3FFFFFFFFFFFFFFF, 3'b000,
                          56'h80000000000000, 11'h3C0, 1'b0, "large_normalization_shift_diff_exp");
        end
    endtask
    
    // Test 15: diff_zero with different signs
    task test_diff_zero_diff_signs;
        begin
            // 1.0 - (-1.0) = 2.0 (not zero, but tests sign handling)
            // opa = 1.0 (0x3FF0000000000000)
            // opb = -1.0 (0xBFF0000000000000)
            // Expected: diff_2 = 0x80000000000000 (2.0 normalized), exp = 0x400
            apply_stimulus(64'h3FF0000000000000, 64'hBFF0000000000000, 3'b000,
                          56'h80000000000000, 11'h400, 1'b0, "diff_zero_diff_signs");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        test_count = 0;
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b000;
        
        // Reset sequence with extra cycles for pipeline flush
        @(negedge clk);
        rst = 0;
        // Wait additional cycles to ensure pipeline is fully initialized
        repeat (5) @(negedge clk);
        
        // Run all tests
        test_diff_msb_set();
        test_diff_second_bit_set();
        test_diff_zero();
        test_diff_shift_2();
        test_large_normalization_shift();
        test_diff_msb_set_negative();
        test_diff_second_bit_set_negative();
        test_diff_shift_2_negative();
        test_large_normalization_shift_negative();
        test_diff_zero_negative();
        test_diff_msb_set_denorm();
        test_diff_second_bit_set_denorm();
        test_diff_shift_2_diff_exp();
        test_large_normalization_shift_diff_exp();
        test_diff_zero_diff_signs();
        
        // All tests passed
        $display("PASS: [REQ_NORMALIZATION_SHIFT_DETECTION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #50000;
        $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] Testbench timeout");
    end

endmodule
