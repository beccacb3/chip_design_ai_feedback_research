`timescale 1ns/1ps

module tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT;
    // DUT signals
    logic clk = 0;
    logic rst = 1;
    logic enable = 0;
    logic fpu_op = 0;
    logic [1:0] rmode = 2'b00;
    logic [63:0] opa, opb;
    logic [63:0] out;
    logic ready;
    
    // Testbench control
    int test_count = 0;
    
    // Clock generation
    always #5 clk = ~clk;
    
    // DUT instantiation
    fpu_addsub dut (
        .clk(clk),
        .rst(rst),
        .enable(enable),
        .fpu_op(fpu_op),
        .rmode(rmode),
        .opa(opa),
        .opb(opb),
        .out(out),
        .ready(ready)
    );
    
    // Helper function to create double-precision bit patterns
    function [63:0] make_double(input logic sign, input logic [10:0] exp, input logic [51:0] mant);
        make_double = {sign, exp, mant};
    endfunction
    
    // Task to wait for ready with timeout
    task wait_for_ready(input int timeout_cycles = 200);
        int cycles = 0;
        while (!ready && cycles < timeout_cycles) begin
            @(posedge clk);
            cycles++;
        end
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Timeout waiting for ready");
        end
    endtask
    
    // Task to apply stimulus and check result
    task apply_and_check(
        input logic [63:0] a,
        input logic [63:0] b,
        input logic op,
        input logic [1:0] rm,
        input logic [63:0] expected,
        input string test_name
    );
        begin
            // Wait for previous operation to complete and ready to deassert
            int wait_cycles = 0;
            while (ready && wait_cycles < 10) begin
                @(posedge clk);
                wait_cycles++;
            end
            
            // Apply stimulus at negedge to avoid race with DUT sampling
            @(negedge clk);
            enable = 1;
            opa = a;
            opb = b;
            fpu_op = op;
            rmode = rm;
            
            // Hold enable for 2 clock cycles to ensure DUT captures it
            @(posedge clk);
            @(negedge clk);
            enable = 0;
            
            // Wait for ready
            wait_for_ready();
            
            // Check result
            if (out !== expected) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Expected %h, got %h", 
                       test_name, expected, out);
            end
            
            // Wait for ready to deassert before next test
            @(posedge clk);
            test_count++;
        end
    endtask
    
    // Test scenarios
    initial begin
        // Reset sequence
        rst = 1;
        enable = 0;
        repeat (5) @(posedge clk);
        rst = 0;
        @(posedge clk);
        
        // Test 1: sum_round_overflow - addition with mantissa overflow requiring exponent adjustment
        // 1.5 + 1.5 = 3.0 (mantissa overflow from 1.5+1.5=3.0)
        // 1.5 = 0x3FF8000000000000
        // 3.0 = 0x4008000000000000
        apply_and_check(
            64'h3FF8000000000000,  // 1.5
            64'h3FF8000000000000,  // 1.5
            1'b0,                   // add
            2'b00,                  // round to nearest
            64'h4008000000000000,  // 3.0
            "sum_round_overflow"
        );
        
        // Test 2: no_sum_round_overflow - addition without mantissa overflow
        // 1.0 + 0.5 = 1.5
        // 1.0 = 0x3FF0000000000000
        // 0.5 = 0x3FE0000000000000
        // 1.5 = 0x3FF8000000000000
        apply_and_check(
            64'h3FF0000000000000,  // 1.0
            64'h3FE0000000000000,  // 0.5
            1'b0,                   // add
            2'b00,                  // round to nearest
            64'h3FF8000000000000,  // 1.5
            "no_sum_round_overflow"
        );
        
        // Test 3: diff_round_overflow - subtraction with rounding overflow
        // 1.0 - 0.5 = 0.5
        apply_and_check(
            64'h3FF0000000000000,  // 1.0
            64'h3FE0000000000000,  // 0.5
            1'b1,                   // subtract
            2'b00,                  // round to nearest
            64'h3FE0000000000000,  // 0.5
            "diff_round_overflow"
        );
        
        // Test 4: no_diff_round_overflow - subtraction without rounding overflow
        // 1.5 - 0.5 = 1.0
        apply_and_check(
            64'h3FF8000000000000,  // 1.5
            64'h3FE0000000000000,  // 0.5
            1'b1,                   // subtract
            2'b00,                  // round to nearest
            64'h3FF0000000000000,  // 1.0
            "no_diff_round_overflow"
        );
        
        // Test 5: addition_result - basic addition with normalization
        // 2.0 + 3.0 = 5.0
        // 2.0 = 0x4000000000000000
        // 3.0 = 0x4008000000000000
        // 5.0 = 0x4014000000000000
        apply_and_check(
            64'h4000000000000000,  // 2.0
            64'h4008000000000000,  // 3.0
            1'b0,                   // add
            2'b00,                  // round to nearest
            64'h4014000000000000,  // 5.0
            "addition_result"
        );
        
        // Test 6: subtraction_result - basic subtraction with normalization
        // 5.0 - 3.0 = 2.0
        apply_and_check(
            64'h4014000000000000,  // 5.0
            64'h4008000000000000,  // 3.0
            1'b1,                   // subtract
            2'b00,                  // round to nearest
            64'h4000000000000000,  // 2.0
            "subtraction_result"
        );
        
        // Test 7: Sum overflow with different rounding modes
        // 1.5 + 1.5 = 3.0 with round towards zero
        apply_and_check(
            64'h3FF8000000000000,  // 1.5
            64'h3FF8000000000000,  // 1.5
            1'b0,                   // add
            2'b11,                  // round towards zero
            64'h4008000000000000,  // 3.0
            "sum_overflow_round_zero"
        );
        
        // Test 8: Subtraction with exponent adjustment
        // 2.0 - 1.5 = 0.5
        apply_and_check(
            64'h4000000000000000,  // 2.0
            64'h3FF8000000000000,  // 1.5
            1'b1,                   // subtract
            2'b00,                  // round to nearest
            64'h3FE0000000000000,  // 0.5
            "subtraction_normalization"
        );
        
        // Test 9: Large exponent difference requiring alignment
        // 1.0 + 1.0e-300 (very small number)
        // Result should be 1.0
        apply_and_check(
            64'h3FF0000000000000,  // 1.0
            64'h1F00000000000000,  // very small number
            1'b0,                   // add
            2'b00,                  // round to nearest
            64'h3FF0000000000000,  // 1.0
            "large_exponent_diff"
        );
        
        // Test 10: Negative result normalization
        // 0.5 - 1.0 = -0.5
        apply_and_check(
            64'h3FE0000000000000,  // 0.5
            64'h3FF0000000000000,  // 1.0
            1'b1,                   // subtract
            2'b00,                  // round to nearest
            64'hBFE0000000000000,  // -0.5
            "negative_result"
        );
        
        // Test 11: Sum overflow with round towards positive infinity
        // 1.5 + 1.5 = 3.0
        apply_and_check(
            64'h3FF8000000000000,  // 1.5
            64'h3FF8000000000000,  // 1.5
            1'b0,                   // add
            2'b10,                  // round towards +inf
            64'h4008000000000000,  // 3.0
            "sum_overflow_round_posinf"
        );
        
        // Test 12: Subtraction with round towards negative infinity
        // 1.0 - 0.5 = 0.5
        apply_and_check(
            64'h3FF0000000000000,  // 1.0
            64'h3FE0000000000000,  // 0.5
            1'b1,                   // subtract
            2'b01,                  // round towards -inf
            64'h3FE0000000000000,  // 0.5
            "diff_round_neginf"
        );
        
        // Test 13: Multiple operations in sequence to test pipeline
        // First: 1.0 + 1.0 = 2.0
        apply_and_check(
            64'h3FF0000000000000,  // 1.0
            64'h3FF0000000000000,  // 1.0
            1'b0,                   // add
            2'b00,                  // round to nearest
            64'h4000000000000000,  // 2.0
            "pipeline_test_1"
        );
        
        // Second: 2.0 + 2.0 = 4.0
        apply_and_check(
            64'h4000000000000000,  // 2.0
            64'h4000000000000000,  // 2.0
            1'b0,                   // add
            2'b00,                  // round to nearest
            64'h4010000000000000,  // 4.0
            "pipeline_test_2"
        );
        
        // Third: 4.0 - 1.0 = 3.0
        apply_and_check(
            64'h4010000000000000,  // 4.0
            64'h3FF0000000000000,  // 1.0
            1'b1,                   // subtract
            2'b00,                  // round to nearest
            64'h4008000000000000,  // 3.0
            "pipeline_test_3"
        );
        
        // Test 14: Edge case with mantissa overflow and rounding
        // 1.9999999999999998 + 0.0000000000000002 = 2.0
        apply_and_check(
            64'h3FFFFFFFFFFFFFFF,  // ~2.0
            64'h3C90000000000000,  // very small
            1'b0,                   // add
            2'b00,                  // round to nearest
            64'h4000000000000000,  // 2.0
            "mantissa_overflow_rounding"
        );
        
        // Test 15: Subtraction with exact result
        // 1.0 - 1.0 = 0.0
        apply_and_check(
            64'h3FF0000000000000,  // 1.0
            64'h3FF0000000000000,  // 1.0
            1'b1,                   // subtract
            2'b00,                  // round to nearest
            64'h0000000000000000,  // 0.0
            "exact_subtraction"
        );
        
        // Test 16: Addition with different exponents
        // 1.0e10 + 1.0 = 10000000001.0
        apply_and_check(
            64'h4202A05F20000000,  // 1.0e10
            64'h3FF0000000000000,  // 1.0
            1'b0,                   // add
            2'b00,                  // round to nearest
            64'h4202A05F20000000,  // ~1.0e10
            "different_exponents"
        );
        
        // Test 17: Subtraction with normalization shift
        // 1.5 - 1.0 = 0.5 (requires normalization)
        apply_and_check(
            64'h3FF8000000000000,  // 1.5
            64'h3FF0000000000000,  // 1.0
            1'b1,                   // subtract
            2'b00,                  // round to nearest
            64'h3FE0000000000000,  // 0.5
            "normalization_shift"
        );
        
        // Test 18: Sum overflow with round towards negative infinity
        // 1.5 + 1.5 = 3.0
        apply_and_check(
            64'h3FF8000000000000,  // 1.5
            64'h3FF8000000000000,  // 1.5
            1'b0,                   // add
            2'b01,                  // round towards -inf
            64'h4008000000000000,  // 3.0
            "sum_overflow_round_neginf"
        );
        
        // Test 19: Subtraction with rounding overflow and normalization
        // 1.0 - 0.9999999999999999 = very small number
        apply_and_check(
            64'h3FF0000000000000,  // 1.0
            64'h3FEFFFFFFFFFFFFF,  // 0.9999999999999999
            1'b1,                   // subtract
            2'b00,                  // round to nearest
            64'h3C90000000000000,  // ~1.11e-16
            "diff_round_overflow_normalization"
        );
        
        // Test 20: Multiple operations with different rounding modes
        // Test round to nearest even
        apply_and_check(
            64'h3FF0000000000000,  // 1.0
            64'h3FF0000000000000,  // 1.0
            1'b0,                   // add
            2'b00,                  // round to nearest even
            64'h4000000000000000,  // 2.0
            "round_nearest_even"
        );
        
        // Test round towards zero
        apply_and_check(
            64'h3FF0000000000000,  // 1.0
            64'h3FF0000000000000,  // 1.0
            1'b0,                   // add
            2'b11,                  // round towards zero
            64'h4000000000000000,  // 2.0
            "round_towards_zero"
        );
        
        // Test round towards positive infinity
        apply_and_check(
            64'h3FF0000000000000,  // 1.0
            64'h3FF0000000000000,  // 1.0
            1'b0,                   // add
            2'b10,                  // round towards +inf
            64'h4000000000000000,  // 2.0
            "round_towards_posinf"
        );
        
        // Test round towards negative infinity
        apply_and_check(
            64'h3FF0000000000000,  // 1.0
            64'h3FF0000000000000,  // 1.0
            1'b0,                   // add
            2'b01,                  // round towards -inf
            64'h4000000000000000,  // 2.0
            "round_towards_neginf"
        );
        
        // All tests passed
        $display("PASS: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
        $finish;
    end
    
endmodule
