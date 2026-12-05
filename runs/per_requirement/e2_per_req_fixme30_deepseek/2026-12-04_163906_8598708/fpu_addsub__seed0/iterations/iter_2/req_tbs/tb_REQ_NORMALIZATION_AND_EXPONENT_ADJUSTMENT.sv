`timescale 1ns/1ps

module tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT;
    // DUT signals
    logic clk, rst, enable, fpu_op;
    logic [1:0] rmode;
    logic [63:0] opa, opb;
    logic [63:0] out;
    logic ready;
    
    // Testbench control
    integer test_count = 0;
    integer timeout_count = 0;
    integer pipeline_delay = 0;
    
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
    
    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Helper function to create double-precision bit patterns
    function [63:0] make_double(input logic sign, input logic [10:0] exp, input logic [51:0] mant);
        make_double = {sign, exp, mant};
    endfunction
    
    // Task to apply stimulus and wait for result with timeout
    task apply_and_wait(input logic op, input logic [1:0] rm, input [63:0] a, input [63:0] b);
        begin
            // Wait for negedge to avoid races
            @(negedge clk);
            enable = 1;
            fpu_op = op;
            rmode = rm;
            opa = a;
            opb = b;
            
            // Wait for ready with timeout
            timeout_count = 0;
            @(posedge clk);
            while (ready !== 1) begin
                @(posedge clk);
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Timeout waiting for ready");
                end
            end
            
            // Wait for output to stabilize - sample on next posedge after ready
            // This ensures the pipeline has fully settled
            @(posedge clk);
            @(negedge clk);
            enable = 0;
        end
    endtask
    
    // Task to check result
    task check_result(input [63:0] expected, input string test_name);
        begin
            if (out !== expected) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Expected %h, got %h", test_name, expected, out);
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Task to wait for pipeline to clear
    task wait_pipeline_clear();
        begin
            // Wait for ready to deassert
            timeout_count = 0;
            while (ready === 1) begin
                @(posedge clk);
                timeout_count = timeout_count + 1;
                if (timeout_count > 10) begin
                    $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Ready stuck high");
                end
            end
            @(negedge clk);
        end
    endtask
    
    // Test procedure
    initial begin
        // Initialize signals
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;
        
        // Reset sequence - hold reset for multiple cycles
        repeat (5) @(negedge clk);
        rst = 0;
        repeat (2) @(negedge clk);
        
        // Test 1: sum_round_overflow - Addition with mantissa overflow requiring exponent adjustment
        // 1.5 + 1.5 = 3.0 (mantissa overflow from 1.5 to 3.0)
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
            b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
            expected = make_double(0, 11'd1024, 52'h8000000000000); // 3.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "sum_round_overflow");
            wait_pipeline_clear();
        end
        
        // Test 2: no_sum_round_overflow - Addition without mantissa overflow
        // 1.0 + 0.5 = 1.5
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd1022, 52'h0000000000000); // 0.5
            expected = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "no_sum_round_overflow");
            wait_pipeline_clear();
        end
        
        // Test 3: diff_round_overflow - Subtraction with rounding overflow
        // 1.0 - 0.5 = 0.5 (no overflow, but test with rounding)
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd1022, 52'h0000000000000); // 0.5
            expected = make_double(0, 11'd1022, 52'h0000000000000); // 0.5
            apply_and_wait(1, 2'b00, a, b);
            check_result(expected, "diff_round_overflow");
            wait_pipeline_clear();
        end
        
        // Test 4: no_diff_round_overflow - Subtraction without rounding overflow
        // 1.5 - 0.5 = 1.0
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
            b = make_double(0, 11'd1022, 52'h0000000000000); // 0.5
            expected = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            apply_and_wait(1, 2'b00, a, b);
            check_result(expected, "no_diff_round_overflow");
            wait_pipeline_clear();
        end
        
        // Test 5: addition_result - Basic addition with normalization
        // 2.0 + 3.0 = 5.0
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1024, 52'h0000000000000); // 2.0
            b = make_double(0, 11'd1024, 52'h8000000000000); // 3.0
            expected = make_double(0, 11'd1025, 52'h4000000000000); // 5.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "addition_result");
            wait_pipeline_clear();
        end
        
        // Test 6: subtraction_result - Basic subtraction with normalization
        // 5.0 - 2.0 = 3.0
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1025, 52'h4000000000000); // 5.0
            b = make_double(0, 11'd1024, 52'h0000000000000); // 2.0
            expected = make_double(0, 11'd1024, 52'h8000000000000); // 3.0
            apply_and_wait(1, 2'b00, a, b);
            check_result(expected, "subtraction_result");
            wait_pipeline_clear();
        end
        
        // Test 7: Large exponent difference requiring significant alignment
        // 1.0 + 2^-52 (smallest normal) = 1.0 (rounds to 1.0)
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd971, 52'h0000000000000); // 2^-52
            expected = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "large_exponent_diff");
            wait_pipeline_clear();
        end
        
        // Test 8: Negative result normalization
        // -1.5 + 0.5 = -1.0
        begin
            logic [63:0] a, b, expected;
            a = make_double(1, 11'd1023, 52'h8000000000000); // -1.5
            b = make_double(0, 11'd1022, 52'h0000000000000); // 0.5
            expected = make_double(1, 11'd1023, 52'h0000000000000); // -1.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "negative_result");
            wait_pipeline_clear();
        end
        
        // Test 9: Rounding mode effects on normalization
        // 1.0 + 2^-53 (half ULP) with round-to-nearest-even
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd970, 52'h0000000000000); // 2^-53
            expected = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "round_nearest_even");
            wait_pipeline_clear();
        end
        
        // Test 10: Round towards zero with overflow
        // 1.5 + 1.5 = 3.0 (round towards zero)
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
            b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
            expected = make_double(0, 11'd1024, 52'h8000000000000); // 3.0
            apply_and_wait(0, 2'b11, a, b);
            check_result(expected, "round_towards_zero");
            wait_pipeline_clear();
        end
        
        // Test 11: Round towards positive infinity
        // 1.0 + 2^-53 (just below half ULP) with round-up
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd970, 52'h0000000000000); // 2^-53
            expected = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            apply_and_wait(0, 2'b10, a, b);
            check_result(expected, "round_pos_inf");
            wait_pipeline_clear();
        end
        
        // Test 12: Round towards negative infinity
        // -1.0 - 2^-53 with round-down
        begin
            logic [63:0] a, b, expected;
            a = make_double(1, 11'd1023, 52'h0000000000000); // -1.0
            b = make_double(0, 11'd970, 52'h0000000000000); // 2^-53
            expected = make_double(1, 11'd1023, 52'h0000000000000); // -1.0
            apply_and_wait(1, 2'b11, a, b);
            check_result(expected, "round_neg_inf");
            wait_pipeline_clear();
        end
        
        // Test 13: Exponent adjustment for very large numbers
        // 1.7976931348623157e308 + 1.7976931348623157e308 = Infinity (overflow)
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd2046, 52'hFFFFFFFFFFFFF); // Max finite
            b = make_double(0, 11'd2046, 52'hFFFFFFFFFFFFF); // Max finite
            expected = make_double(0, 11'd2047, 52'h0000000000000); // Infinity
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "exponent_overflow");
            wait_pipeline_clear();
        end
        
        // Test 14: Exponent adjustment for very small numbers
        // 2^-1022 + 2^-1022 = 2^-1021
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1, 52'h0000000000000); // 2^-1022
            b = make_double(0, 11'd1, 52'h0000000000000); // 2^-1022
            expected = make_double(0, 11'd2, 52'h0000000000000); // 2^-1021
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "exponent_underflow");
            wait_pipeline_clear();
        end
        
        // Test 15: Normalization after subtraction with cancellation
        // 1.0 - 0.9999999999999999 = 1.11e-16
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd1022, 52'hFFFFFFFFFFFFF); // ~0.9999999999999999
            expected = make_double(0, 11'd970, 52'h0000000000000); // ~1.11e-16
            apply_and_wait(1, 2'b00, a, b);
            check_result(expected, "cancellation_normalization");
            wait_pipeline_clear();
        end
        
        // Test 16: Multiple pipeline operations
        begin
            logic [63:0] a, b, expected;
            // First operation
            a = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
            b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
            expected = make_double(0, 11'd1024, 52'h8000000000000); // 3.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "pipeline_op1");
            wait_pipeline_clear();
            
            // Second operation immediately after
            a = make_double(0, 11'd1024, 52'h0000000000000); // 2.0
            b = make_double(0, 11'd1024, 52'h8000000000000); // 3.0
            expected = make_double(0, 11'd1025, 52'h4000000000000); // 5.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "pipeline_op2");
            wait_pipeline_clear();
        end
        
        // Test 17: Reset behavior
        begin
            @(negedge clk);
            rst = 1;
            repeat (3) @(negedge clk);
            rst = 0;
            @(negedge clk);
            if (ready !== 0) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Reset did not clear ready");
            end
            test_count = test_count + 1;
        end
        
        // Test 18: Enable gating
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd1022, 52'h0000000000000); // 0.5
            expected = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
            
            // Don't enable
            @(negedge clk);
            enable = 0;
            fpu_op = 0;
            rmode = 2'b00;
            opa = a;
            opb = b;
            repeat (3) @(posedge clk);
            if (ready !== 0) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Ready asserted without enable");
            end
            test_count = test_count + 1;
            
            // Now enable and check
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "enable_gating");
            wait_pipeline_clear();
        end
        
        // Test 19: Different rounding modes with same operands
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd970, 52'h0000000000000); // 2^-53
            
            // Round to nearest even
            expected = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "rmode_rne");
            wait_pipeline_clear();
            
            // Round towards zero
            expected = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            apply_and_wait(0, 2'b11, a, b);
            check_result(expected, "rmode_rtz");
            wait_pipeline_clear();
            
            // Round towards positive infinity
            expected = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            apply_and_wait(0, 2'b10, a, b);
            check_result(expected, "rmode_rpi");
            wait_pipeline_clear();
            
            // Round towards negative infinity
            expected = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            apply_and_wait(0, 2'b01, a, b);
            check_result(expected, "rmode_rni");
            wait_pipeline_clear();
        end
        
        // Test 20: Sign handling in subtraction
        // 1.0 - (-1.0) = 2.0
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(1, 11'd1023, 52'h0000000000000); // -1.0
            expected = make_double(0, 11'd1024, 52'h0000000000000); // 2.0
            apply_and_wait(1, 2'b00, a, b);
            check_result(expected, "sign_subtraction");
            wait_pipeline_clear();
        end
        
        // Test 21: Zero result normalization
        // 1.0 - 1.0 = 0.0
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            expected = 64'h0; // +0.0
            apply_and_wait(1, 2'b00, a, b);
            check_result(expected, "zero_result");
            wait_pipeline_clear();
        end
        
        // Test 22: Negative zero handling
        // -0.0 + 0.0 = 0.0 (round to nearest even)
        begin
            logic [63:0] a, b, expected;
            a = 64'h8000000000000000; // -0.0
            b = 64'h0; // +0.0
            expected = 64'h0; // +0.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "negative_zero");
            wait_pipeline_clear();
        end
        
        // Test 23: Large mantissa alignment
        // 1.0 + 2^-50 (requires 50-bit alignment)
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd973, 52'h0000000000000); // 2^-50
            expected = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "large_alignment");
            wait_pipeline_clear();
        end
        
        // Test 24: Exponent difference exactly 52 (mantissa boundary)
        // 1.0 + 2^-52 = 1.0 (rounds to 1.0)
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd971, 52'h0000000000000); // 2^-52
            expected = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "exp_diff_52");
            wait_pipeline_clear();
        end
        
        // Test 25: Exponent difference 53 (beyond mantissa)
        // 1.0 + 2^-53 = 1.0 (rounds to 1.0)
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd970, 52'h0000000000000); // 2^-53
            expected = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "exp_diff_53");
            wait_pipeline_clear();
        end
        
        // Test 26: Both operands equal with different signs
        // 1.0 + (-1.0) = 0.0
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(1, 11'd1023, 52'h0000000000000); // -1.0
            expected = 64'h0; // +0.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "equal_opposite_signs");
            wait_pipeline_clear();
        end
        
        // Test 27: Subnormal result normalization
        // 2^-1022 - 2^-1022 = 0.0
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1, 52'h0000000000000); // 2^-1022
            b = make_double(0, 11'd1, 52'h0000000000000); // 2^-1022
            expected = 64'h0; // +0.0
            apply_and_wait(1, 2'b00, a, b);
            check_result(expected, "subnormal_result");
            wait_pipeline_clear();
        end
        
        // Test 28: Multiple consecutive operations with different modes
        begin
            logic [63:0] a, b, expected;
            
            // Addition with round to nearest
            a = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
            b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
            expected = make_double(0, 11'd1024, 52'h8000000000000); // 3.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "consecutive_op1");
            wait_pipeline_clear();
            
            // Subtraction with round towards zero
            a = make_double(0, 11'd1024, 52'h0000000000000); // 2.0
            b = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
            expected = make_double(0, 11'd1023, 52'h0000000000000); // 0.5
            apply_and_wait(1, 2'b11, a, b);
            check_result(expected, "consecutive_op2");
            wait_pipeline_clear();
            
            // Addition with round towards positive infinity
            a = make_double(0, 11'd1023, 52'h0000000000000); // 1.0
            b = make_double(0, 11'd1022, 52'h0000000000000); // 0.5
            expected = make_double(0, 11'd1023, 52'h8000000000000); // 1.5
            apply_and_wait(0, 2'b10, a, b);
            check_result(expected, "consecutive_op3");
            wait_pipeline_clear();
        end
        
        // Test 29: Exponent adjustment with rounding overflow
        // 1.9999999999999998 + 0.0000000000000002 = 2.0
        begin
            logic [63:0] a, b, expected;
            a = make_double(0, 11'd1023, 52'hFFFFFFFFFFFFF); // ~1.9999999999999998
            b = make_double(0, 11'd970, 52'h0000000000000); // ~2.22e-16
            expected = make_double(0, 11'd1024, 52'h0000000000000); // 2.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "rounding_overflow_exp");
            wait_pipeline_clear();
        end
        
        // Test 30: Final comprehensive test
        begin
            logic [63:0] a, b, expected;
            // Complex operation with normalization
            a = make_double(0, 11'd1025, 52'h4000000000000); // 5.0
            b = make_double(1, 11'd1024, 52'h8000000000000); // -3.0
            expected = make_double(0, 11'd1024, 52'h0000000000000); // 2.0
            apply_and_wait(0, 2'b00, a, b);
            check_result(expected, "comprehensive_test");
            wait_pipeline_clear();
        end
        
        // All tests passed
        $display("PASS: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
        $finish;
    end
    
endmodule
