`timescale 1ns/1ps

module tb_fpu_sub;

// DUT interface
reg clk, rst, enable;
reg [63:0] opa, opb;
reg [2:0] fpu_op;
wire sign;
wire [55:0] diff_2;
wire [10:0] exponent_2;

// Testbench signals
integer test_count = 0;
integer wait_cycles = 5; // Number of cycles to wait for DUT to settle

// Clock generation
initial clk = 0;
always #5 clk = ~clk;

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

// Task to apply stimulus and check result
task automatic apply_and_check(
    input [63:0] a,
    input [63:0] b,
    input [2:0] op,
    input logic expected_sign,
    input [55:0] expected_diff,
    input [10:0] expected_exp,
    input string test_name
);
    integer i;
    begin
        // Apply stimulus at negedge
        @(negedge clk);
        opa = a;
        opb = b;
        fpu_op = op;
        enable = 1;
        
        // Wait for DUT to complete operation (multiple clock cycles)
        @(posedge clk);
        for (i = 0; i < wait_cycles; i++) begin
            @(posedge clk);
        end
        
        // Sample outputs at negedge after DUT has settled
        @(negedge clk);
        enable = 0;
        
        // Check outputs
        if (sign !== expected_sign) begin
            $display("FAIL: %s - sign mismatch. Expected %b, got %b", test_name, expected_sign, sign);
            $fatal(1, "FAIL: sign mismatch");
        end
        if (diff_2 !== expected_diff) begin
            $display("FAIL: %s - diff_2 mismatch. Expected %h, got %h", test_name, expected_diff, diff_2);
            $fatal(1, "FAIL: diff_2 mismatch");
        end
        if (exponent_2 !== expected_exp) begin
            $display("FAIL: %s - exponent_2 mismatch. Expected %h, got %h", test_name, expected_exp, exponent_2);
            $fatal(1, "FAIL: exponent_2 mismatch");
        end
        test_count++;
    end
endtask

// Task to test reset behavior
task automatic test_reset;
    begin
        @(negedge clk);
        rst = 1;
        enable = 0;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h3FF0000000000000; // 1.0
        fpu_op = 3'b000;
        @(posedge clk);
        @(negedge clk);
        rst = 0;
        
        // Wait for reset to propagate
        repeat (wait_cycles) @(posedge clk);
        @(negedge clk);
        
        if (sign !== 0 || diff_2 !== 56'b0 || exponent_2 !== 11'b0) begin
            $display("FAIL: Reset test - outputs not cleared");
            $fatal(1, "FAIL: Reset test");
        end
        test_count++;
    end
endtask

// Task to test equal numbers subtraction (result should be zero)
task automatic test_equal_numbers;
    begin
        // 1.0 - 1.0 = 0.0
        apply_and_check(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, 
                       1'b0, 56'h0, 11'h0, "Equal numbers 1.0-1.0");
        
        // 2.0 - 2.0 = 0.0
        apply_and_check(64'h4000000000000000, 64'h4000000000000000, 3'b000,
                       1'b0, 56'h0, 11'h0, "Equal numbers 2.0-2.0");
    end
endtask

// Task to test basic subtraction
task automatic test_basic_subtraction;
    begin
        // 2.0 - 1.0 = 1.0 (mantissa = 0x80000000000000, exponent = 0x3FF)
        apply_and_check(64'h4000000000000000, 64'h3FF0000000000000, 3'b000,
                       1'b0, 56'h80000000000000, 11'h3FF, "Basic 2.0-1.0");
        
        // 1.5 - 0.5 = 1.0 (mantissa = 0x80000000000000, exponent = 0x3FF)
        apply_and_check(64'h3FF8000000000000, 64'h3FE0000000000000, 3'b000,
                       1'b0, 56'h80000000000000, 11'h3FF, "Basic 1.5-0.5");
    end
endtask

// Task to test subtraction with different exponents
task automatic test_different_exponents;
    begin
        // 4.0 - 1.0 = 3.0 (mantissa = 0xC0000000000000, exponent = 0x400)
        apply_and_check(64'h4010000000000000, 64'h3FF0000000000000, 3'b000,
                       1'b0, 56'hC0000000000000, 11'h400, "Different exp 4.0-1.0");
        
        // 8.0 - 2.0 = 6.0 (mantissa = 0xC0000000000000, exponent = 0x401)
        apply_and_check(64'h4020000000000000, 64'h4000000000000000, 3'b000,
                       1'b0, 56'hC0000000000000, 11'h401, "Different exp 8.0-2.0");
    end
endtask

// Task to test negative result (a < b)
task automatic test_negative_result;
    begin
        // 1.0 - 2.0 = -1.0 (mantissa = 0x80000000000000, exponent = 0x3FF)
        apply_and_check(64'h3FF0000000000000, 64'h4000000000000000, 3'b000,
                       1'b1, 56'h80000000000000, 11'h3FF, "Negative result 1.0-2.0");
        
        // 0.5 - 1.5 = -1.0 (mantissa = 0x80000000000000, exponent = 0x3FF)
        apply_and_check(64'h3FE0000000000000, 64'h3FF8000000000000, 3'b000,
                       1'b1, 56'h80000000000000, 11'h3FF, "Negative result 0.5-1.5");
    end
endtask

// Task to test denormal numbers
task automatic test_denormal;
    begin
        // Smallest denormal: 0x0000000000000001
        // 1.0 - smallest_denormal ≈ 1.0 (mantissa = 0x80000000000000, exponent = 0x3FF)
        apply_and_check(64'h3FF0000000000000, 64'h0000000000000001, 3'b000,
                       1'b0, 56'h80000000000000, 11'h3FF, "Denormal small");
        
        // Largest denormal: 0x000FFFFFFFFFFFFF
        // 1.0 - largest_denormal ≈ 1.0 (mantissa = 0x80000000000000, exponent = 0x3FF)
        apply_and_check(64'h3FF0000000000000, 64'h000FFFFFFFFFFFFF, 3'b000,
                       1'b0, 56'h80000000000000, 11'h3FF, "Denormal large");
    end
endtask

// Task to test zero operands
task automatic test_zero_operands;
    begin
        // 0.0 - 0.0 = 0.0
        apply_and_check(64'h0000000000000000, 64'h0000000000000000, 3'b000,
                       1'b0, 56'h0, 11'h0, "Zero - Zero");
        
        // 1.0 - 0.0 = 1.0 (mantissa = 0x80000000000000, exponent = 0x3FF)
        apply_and_check(64'h3FF0000000000000, 64'h0000000000000000, 3'b000,
                       1'b0, 56'h80000000000000, 11'h3FF, "One - Zero");
        
        // 0.0 - 1.0 = -1.0 (mantissa = 0x80000000000000, exponent = 0x3FF)
        apply_and_check(64'h0000000000000000, 64'h3FF0000000000000, 3'b000,
                       1'b1, 56'h80000000000000, 11'h3FF, "Zero - One");
    end
endtask

// Task to test different fpu_op values
task automatic test_fpu_op_variations;
    begin
        // Test with different fpu_op values (should not affect subtraction)
        // 1.0 - 0.5 = 0.5 (mantissa = 0x80000000000000, exponent = 0x3FE)
        apply_and_check(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b001,
                       1'b0, 56'h80000000000000, 11'h3FE, "fpu_op=001");
        
        apply_and_check(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b010,
                       1'b0, 56'h80000000000000, 11'h3FE, "fpu_op=010");
        
        apply_and_check(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b100,
                       1'b0, 56'h80000000000000, 11'h3FE, "fpu_op=100");
        
        apply_and_check(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b111,
                       1'b0, 56'h80000000000000, 11'h3FE, "fpu_op=111");
    end
endtask

// Task to test normalization cases
task automatic test_normalization;
    begin
        // 1.0 - 0.5 = 0.5 (mantissa = 0x80000000000000, exponent = 0x3FE)
        apply_and_check(64'h3FF0000000000000, 64'h3FE0000000000000, 3'b000,
                       1'b0, 56'h80000000000000, 11'h3FE, "Normalization 1.0-0.5");
        
        // 1.5 - 1.0 = 0.5 (mantissa = 0x80000000000000, exponent = 0x3FE)
        apply_and_check(64'h3FF8000000000000, 64'h3FF0000000000000, 3'b000,
                       1'b0, 56'h80000000000000, 11'h3FE, "Normalization 1.5-1.0");
        
        // 1.25 - 1.0 = 0.25 (mantissa = 0x80000000000000, exponent = 0x3FD)
        apply_and_check(64'h3FF4000000000000, 64'h3FF0000000000000, 3'b000,
                       1'b0, 56'h80000000000000, 11'h3FD, "Normalization 1.25-1.0");
    end
endtask

// Task to test large exponent differences
task automatic test_large_exp_diff;
    begin
        // 1.0e10 - 1.0 = ~1.0e10 (mantissa = 0x80000000000000, exponent = 0x421)
        apply_and_check(64'h4202A05F20000000, 64'h3FF0000000000000, 3'b000,
                       1'b0, 56'h80000000000000, 11'h421, "Large exp diff");
        
        // 1.0e-10 - 1.0 = -1.0 (mantissa = 0x80000000000000, exponent = 0x3FF)
        apply_and_check(64'h3DBB7C0E9C000000, 64'h3FF0000000000000, 3'b000,
                       1'b1, 56'h80000000000000, 11'h3FF, "Small - large");
    end
endtask

// Task to test edge cases with mantissa alignment
task automatic test_mantissa_alignment;
    begin
        // 1.0000000000000002 - 1.0 = 2.22e-16 (mantissa = 0x00000000000001, exponent = 0x3C0)
        apply_and_check(64'h3FF0000000000001, 64'h3FF0000000000000, 3'b000,
                       1'b0, 56'h00000000000001, 11'h3C0, "Mantissa alignment");
        
        // 1.5 - 1.25 = 0.25 (mantissa = 0x80000000000000, exponent = 0x3FD)
        apply_and_check(64'h3FF8000000000000, 64'h3FF4000000000000, 3'b000,
                       1'b0, 56'h80000000000000, 11'h3FD, "Mantissa alignment 2");
    end
endtask

// Task to test sign handling
task automatic test_sign_handling;
    begin
        // -1.0 - 1.0 = -2.0 (mantissa = 0x80000000000000, exponent = 0x400)
        apply_and_check(64'hBFF0000000000000, 64'h3FF0000000000000, 3'b000,
                       1'b1, 56'h80000000000000, 11'h400, "Negative - Positive");
        
        // 1.0 - (-1.0) = 2.0 (mantissa = 0x80000000000000, exponent = 0x400)
        apply_and_check(64'h3FF0000000000000, 64'hBFF0000000000000, 3'b000,
                       1'b0, 56'h80000000000000, 11'h400, "Positive - Negative");
        
        // -1.0 - (-1.0) = 0.0
        apply_and_check(64'hBFF0000000000000, 64'hBFF0000000000000, 3'b000,
                       1'b0, 56'h0, 11'h0, "Negative - Negative");
    end
endtask

// Main test sequence
initial begin
    // Initialize signals
    rst = 0;
    enable = 0;
    opa = 64'h0;
    opb = 64'h0;
    fpu_op = 3'b000;
    
    // Apply reset
    test_reset();
    
    // Run all tests
    test_equal_numbers();
    test_basic_subtraction();
    test_different_exponents();
    test_negative_result();
    test_denormal();
    test_zero_operands();
    test_fpu_op_variations();
    test_normalization();
    test_large_exp_diff();
    test_mantissa_alignment();
    test_sign_handling();
    
    // Summary
    $display("ALL TESTS PASSED");
    $display("Total tests executed: %0d", test_count);
    $finish;
end

// Timeout watchdog
initial begin
    #100000;
    $display("FAIL: Testbench timeout");
    $fatal(1, "FAIL: Testbench timeout");
end

endmodule
