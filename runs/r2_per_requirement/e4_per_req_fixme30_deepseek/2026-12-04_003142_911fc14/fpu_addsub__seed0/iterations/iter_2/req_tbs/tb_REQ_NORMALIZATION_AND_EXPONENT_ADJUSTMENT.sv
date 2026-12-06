`timescale 1ns/1ps

module tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT;
    // DUT signals
    reg clk;
    reg rst;
    reg enable;
    reg fpu_op;
    reg [1:0] rmode;
    reg [63:0] opa, opb;
    wire [63:0] out;
    wire ready;
    
    // Testbench control
    integer test_count = 0;
    integer timeout_count;
    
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
    
    // Helper function to create double-precision floating point
    function [63:0] make_double;
        input sign;
        input [10:0] exponent;
        input [51:0] mantissa;
        begin
            make_double = {sign, exponent, mantissa};
        end
    endfunction
    
    // Helper function to extract sign
    function get_sign;
        input [63:0] value;
        begin
            get_sign = value[63];
        end
    endfunction
    
    // Helper function to extract exponent
    function [10:0] get_exponent;
        input [63:0] value;
        begin
            get_exponent = value[62:52];
        end
    endfunction
    
    // Helper function to extract mantissa
    function [51:0] get_mantissa;
        input [63:0] value;
        begin
            get_mantissa = value[51:0];
        end
    endfunction
    
    // Task to apply stimulus and wait for result
    task apply_and_wait;
        input [63:0] a;
        input [63:0] b;
        input op;
        input [1:0] rm;
        output [63:0] result;
        begin
            // Drive stimulus on negedge to avoid races
            @(negedge clk);
            opa = a;
            opb = b;
            fpu_op = op;
            rmode = rm;
            enable = 1;
            
            // Wait for ready with timeout
            timeout_count = 0;
            while (ready !== 1) begin
                @(posedge clk);
                timeout_count = timeout_count + 1;
                if (timeout_count > 100) begin
                    $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] timeout waiting for ready");
                end
            end
            
            // Wait one more clock cycle for output to settle
            @(posedge clk);
            @(negedge clk);
            result = out;
            enable = 0;
        end
    endtask
    
    // Task to check result
    task check_result;
        input [63:0] expected;
        input [63:0] actual;
        input [255:0] test_name;
        begin
            if (expected !== actual) begin
                $display("Expected: %h", expected);
                $display("Actual:   %h", actual);
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %0s mismatch", test_name);
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Task to reset DUT
    task reset_dut;
        begin
            @(negedge clk);
            rst = 1;
            enable = 0;
            @(negedge clk);
            rst = 0;
            @(negedge clk);
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;
        
        // Reset sequence
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        
        // Test 1: sum_round_overflow - addition with mantissa overflow requiring exponent adjustment
        begin
            // 1.5 + 1.5 = 3.0 (mantissa overflow from 1.5+1.5=3.0)
            // 1.5 = 0x3FF8000000000000
            // 3.0 = 0x4008000000000000
            reg [63:0] result;
            apply_and_wait(64'h3FF8000000000000, 64'h3FF8000000000000, 0, 2'b00, result);
            check_result(64'h4008000000000000, result, "sum_round_overflow_addition");
        end
        
        // Test 2: no_sum_round_overflow - addition without mantissa overflow
        begin
            // 1.0 + 0.5 = 1.5
            // 1.0 = 0x3FF0000000000000
            // 0.5 = 0x3FE0000000000000
            // 1.5 = 0x3FF8000000000000
            reg [63:0] result;
            apply_and_wait(64'h3FF0000000000000, 64'h3FE0000000000000, 0, 2'b00, result);
            check_result(64'h3FF8000000000000, result, "no_sum_round_overflow_addition");
        end
        
        // Test 3: diff_round_overflow - subtraction with rounding overflow
        begin
            // 1.0 - 0.5 = 0.5 (no overflow)
            // 1.0 = 0x3FF0000000000000
            // 0.5 = 0x3FE0000000000000
            // 0.5 = 0x3FE0000000000000
            reg [63:0] result;
            apply_and_wait(64'h3FF0000000000000, 64'h3FE0000000000000, 1, 2'b00, result);
            check_result(64'h3FE0000000000000, result, "diff_round_overflow_subtraction");
        end
        
        // Test 4: no_diff_round_overflow - subtraction without rounding overflow
        begin
            // 2.0 - 1.0 = 1.0
            // 2.0 = 0x4000000000000000
            // 1.0 = 0x3FF0000000000000
            // 1.0 = 0x3FF0000000000000
            reg [63:0] result;
            apply_and_wait(64'h4000000000000000, 64'h3FF0000000000000, 1, 2'b00, result);
            check_result(64'h3FF0000000000000, result, "no_diff_round_overflow_subtraction");
        end
        
        // Test 5: addition_result - general addition with normalization
        begin
            // 0.1 + 0.2 = 0.3 (approximate)
            // Using exact values: 0.1 = 0x3FB999999999999A, 0.2 = 0x3FC999999999999A
            // Expected result approximately 0.3 = 0x3FD3333333333333
            reg [63:0] result;
            apply_and_wait(64'h3FB999999999999A, 64'h3FC999999999999A, 0, 2'b00, result);
            // Check exponent is correct (should be 0x3FD)
            if (get_exponent(result) !== 11'h3FD) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] addition_result exponent mismatch");
            end
            test_count = test_count + 1;
        end
        
        // Test 6: subtraction_result - general subtraction with normalization
        begin
            // 0.3 - 0.1 = 0.2 (approximate)
            // 0.3 = 0x3FD3333333333333, 0.1 = 0x3FB999999999999A
            // Expected result approximately 0.2 = 0x3FC999999999999A
            reg [63:0] result;
            apply_and_wait(64'h3FD3333333333333, 64'h3FB999999999999A, 1, 2'b00, result);
            // Check exponent is correct (should be 0x3FC)
            if (get_exponent(result) !== 11'h3FC) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] subtraction_result exponent mismatch");
            end
            test_count = test_count + 1;
        end
        
        // Test 7: sum_round_overflow with different rounding modes
        begin
            // Test with round towards zero
            reg [63:0] result;
            apply_and_wait(64'h3FF8000000000000, 64'h3FF8000000000000, 0, 2'b11, result);
            check_result(64'h4008000000000000, result, "sum_round_overflow_round_zero");
        end
        
        // Test 8: diff_round_overflow with different rounding modes
        begin
            // Test with round towards positive infinity
            reg [63:0] result;
            apply_and_wait(64'h3FF0000000000000, 64'h3FE0000000000000, 1, 2'b10, result);
            check_result(64'h3FE0000000000000, result, "diff_round_overflow_round_posinf");
        end
        
        // Test 9: Large exponent difference requiring significant alignment
        begin
            // 1.0 + 1e-300 (very small number)
            // 1.0 = 0x3FF0000000000000
            // 1e-300 ≈ 0x1B00000000000000 (approximate)
            reg [63:0] result;
            apply_and_wait(64'h3FF0000000000000, 64'h1B00000000000000, 0, 2'b00, result);
            // Result should be approximately 1.0
            check_result(64'h3FF0000000000000, result, "large_exponent_diff_addition");
        end
        
        // Test 10: Subtraction with equal exponents and mantissa normalization
        begin
            // 1.5 - 1.25 = 0.25
            // 1.5 = 0x3FF8000000000000
            // 1.25 = 0x3FF4000000000000
            // 0.25 = 0x3FD0000000000000
            reg [63:0] result;
            apply_and_wait(64'h3FF8000000000000, 64'h3FF4000000000000, 1, 2'b00, result);
            check_result(64'h3FD0000000000000, result, "equal_exponent_subtraction");
        end
        
        // Test 11: Addition with mantissa overflow and rounding
        begin
            // 1.9999999999999998 + 0.0000000000000002 = 2.0
            // Using approximate values
            reg [63:0] result;
            apply_and_wait(64'h3FFFFFFFFFFFFFFF, 64'h3CA0000000000000, 0, 2'b00, result);
            // Should be approximately 2.0 = 0x4000000000000000
            if (get_exponent(result) !== 11'h400) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] mantissa_overflow_rounding exponent mismatch");
            end
            test_count = test_count + 1;
        end
        
        // Test 12: Subtraction with normalization requiring left shift
        begin
            // 1.0 - 0.9999999999999999 = 1e-16 (approximately)
            // 1.0 = 0x3FF0000000000000
            // 0.9999999999999999 = 0x3FEFFFFFFFFFFFFF
            reg [63:0] result;
            apply_and_wait(64'h3FF0000000000000, 64'h3FEFFFFFFFFFFFFF, 1, 2'b00, result);
            // Result should have much smaller exponent
            if (get_exponent(result) >= 11'h3FF) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] left_shift_normalization exponent mismatch");
            end
            test_count = test_count + 1;
        end
        
        // Test 13: Sum overflow with maximum exponent
        begin
            // 1.7976931348623157e308 + 1.7976931348623157e308 = Infinity
            // Max double = 0x7FEFFFFFFFFFFFFF
            reg [63:0] result;
            apply_and_wait(64'h7FEFFFFFFFFFFFFF, 64'h7FEFFFFFFFFFFFFF, 0, 2'b00, result);
            // Should be infinity = 0x7FF0000000000000
            check_result(64'h7FF0000000000000, result, "sum_overflow_max_exponent");
        end
        
        // Test 14: Diff with rounding overflow and normalization
        begin
            // 1.0 - 0.5 = 0.5 with round to nearest
            // 1.0 = 0x3FF0000000000000
            // 0.5 = 0x3FE0000000000000
            // 0.5 = 0x3FE0000000000000
            reg [63:0] result;
            apply_and_wait(64'h3FF0000000000000, 64'h3FE0000000000000, 1, 2'b00, result);
            check_result(64'h3FE0000000000000, result, "diff_round_overflow_normalization");
        end
        
        // Test 15: Addition with different signs (effective subtraction)
        begin
            // 1.5 + (-0.5) = 1.0
            // 1.5 = 0x3FF8000000000000
            // -0.5 = 0xBFE0000000000000
            // 1.0 = 0x3FF0000000000000
            reg [63:0] result;
            apply_and_wait(64'h3FF8000000000000, 64'hBFE0000000000000, 0, 2'b00, result);
            check_result(64'h3FF0000000000000, result, "addition_different_signs");
        end
        
        // Test 16: Subtraction with different signs (effective addition)
        begin
            // 1.5 - (-0.5) = 2.0
            // 1.5 = 0x3FF8000000000000
            // -0.5 = 0xBFE0000000000000
            // 2.0 = 0x4000000000000000
            reg [63:0] result;
            apply_and_wait(64'h3FF8000000000000, 64'hBFE0000000000000, 1, 2'b00, result);
            check_result(64'h4000000000000000, result, "subtraction_different_signs");
        end
        
        // Test 17: Normalization with exponent adjustment for very small result
        begin
            // 1.0 - 1.0 = 0.0
            // 1.0 = 0x3FF0000000000000
            reg [63:0] result;
            apply_and_wait(64'h3FF0000000000000, 64'h3FF0000000000000, 1, 2'b00, result);
            check_result(64'h0, result, "subtraction_equal_values");
        end
        
        // Test 18: Sum overflow with rounding mode round towards zero
        begin
            // 1.5 + 1.5 = 3.0 with round towards zero
            reg [63:0] result;
            apply_and_wait(64'h3FF8000000000000, 64'h3FF8000000000000, 0, 2'b11, result);
            check_result(64'h4008000000000000, result, "sum_overflow_round_towards_zero");
        end
        
        // Test 19: Diff with rounding overflow and round towards negative infinity
        begin
            // 1.0 - 0.5 = 0.5 with round towards negative infinity
            reg [63:0] result;
            apply_and_wait(64'h3FF0000000000000, 64'h3FE0000000000000, 1, 2'b01, result);
            check_result(64'h3FE0000000000000, result, "diff_round_overflow_round_neginf");
        end
        
        // Test 20: Complex normalization with multiple shifts
        begin
            // 0.1 + 0.1 = 0.2
            // 0.1 = 0x3FB999999999999A
            // 0.2 = 0x3FC999999999999A
            reg [63:0] result;
            apply_and_wait(64'h3FB999999999999A, 64'h3FB999999999999A, 0, 2'b00, result);
            check_result(64'h3FC999999999999A, result, "complex_normalization_addition");
        end
        
        // All tests passed
        $display("PASS: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
        $display("Total tests executed: %0d", test_count);
        $finish;
    end
    
endmodule
