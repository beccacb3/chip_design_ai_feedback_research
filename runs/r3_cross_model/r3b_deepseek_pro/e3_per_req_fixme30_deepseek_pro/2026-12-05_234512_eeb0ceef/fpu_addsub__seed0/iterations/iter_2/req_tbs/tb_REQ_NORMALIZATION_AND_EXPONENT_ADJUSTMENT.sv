// Testbench for REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT
// Verifies normalization and exponent adjustment in fpu_addsub

`timescale 1ns / 1ps

module tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT;

    // DUT signals
    reg         clk;
    reg         rst;
    reg         enable;
    reg         fpu_op;
    reg  [1:0]  rmode;
    reg  [63:0] opa;
    reg  [63:0] opb;
    wire [63:0] out;
    wire        ready;

    // DUT instantiation
    fpu_addsub dut (
        .clk    (clk),
        .rst    (rst),
        .enable (enable),
        .fpu_op (fpu_op),
        .rmode  (rmode),
        .opa    (opa),
        .opb    (opb),
        .out    (out),
        .ready  (ready)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Helper function: convert real to IEEE 754 double
    function [63:0] real_to_double(input real val);
        real_to_double = $realtobits(val);
    endfunction

    // Helper function: convert IEEE 754 double to real
    function real double_to_real(input [63:0] bits);
        double_to_real = $bitstoreal(bits);
    endfunction

    // Helper function: extract sign bit
    function sign_bit(input [63:0] val);
        sign_bit = val[63];
    endfunction

    // Helper function: extract exponent
    function [10:0] exponent(input [63:0] val);
        exponent = val[62:52];
    endfunction

    // Helper function: extract mantissa
    function [51:0] mantissa(input [63:0] val);
        mantissa = val[51:0];
    endfunction

    // Helper function: check if value is NaN
    function is_nan(input [63:0] val);
        is_nan = (exponent(val) == 11'h7FF) && (mantissa(val) != 52'h0);
    endfunction

    // Helper function: check if value is infinity
    function is_inf(input [63:0] val);
        is_inf = (exponent(val) == 11'h7FF) && (mantissa(val) == 52'h0);
    endfunction

    // Helper function: check if value is zero
    function is_zero(input [63:0] val);
        is_zero = (exponent(val) == 11'h0) && (mantissa(val) == 52'h0);
    endfunction

    // Task: wait for ready signal
    task automatic wait_ready;
        integer timeout;
        begin
            timeout = 0;
            while (!ready && timeout < 200) begin
                @(posedge clk);
                timeout = timeout + 1;
            end
            if (timeout >= 200) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Timeout waiting for ready signal");
            end
        end
    endtask

    // Task: apply reset
    task automatic apply_reset;
        begin
            rst <= 1'b1;
            enable <= 1'b0;
            fpu_op <= 1'b0;
            rmode <= 2'b00;
            opa <= 64'h0;
            opb <= 64'h0;
            @(posedge clk);
            @(posedge clk);
            rst <= 1'b0;
            @(posedge clk);
        end
    endtask

    // Task: submit operation and wait for result
    // Drives enable high for 2 cycles, holds operands stable for 3 cycles
    // to ensure the DUT pipeline latches them correctly.
    task automatic submit_op(
        input        op,
        input [1:0]  round_mode,
        input [63:0] a,
        input [63:0] b
    );
        begin
            @(posedge clk);
            enable <= 1'b1;
            fpu_op <= op;
            rmode <= round_mode;
            opa <= a;
            opb <= b;
            @(posedge clk);
            // Keep enable high for a second cycle, hold operands
            @(posedge clk);
            enable <= 1'b0;
            // Hold operands for one more cycle after enable deasserts
            @(posedge clk);
            fpu_op <= 1'b0;
            rmode <= 2'b00;
            opa <= 64'h0;
            opb <= 64'h0;
            wait_ready();
        end
    endtask

    // Task: check result against expected value
    task automatic check_result(
        input [63:0] expected,
        input [63:0] actual,
        input string  scenario
    );
        begin
            if (expected !== actual) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Expected 0x%016h, got 0x%016h",
                       scenario, expected, actual);
            end
        end
    endtask

    // Task: check result is NaN (any NaN)
    task automatic check_nan(
        input [63:0] actual,
        input string  scenario
    );
        begin
            if (!is_nan(actual)) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Expected NaN, got 0x%016h",
                       scenario, actual);
            end
        end
    endtask

    // Task: check result is infinity with correct sign
    task automatic check_inf(
        input        expected_sign,
        input [63:0] actual,
        input string  scenario
    );
        begin
            if (!is_inf(actual)) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Expected infinity, got 0x%016h",
                       scenario, actual);
            end
            if (sign_bit(actual) !== expected_sign) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Expected infinity sign %b, got %b",
                       scenario, expected_sign, sign_bit(actual));
            end
        end
    endtask

    // Task: check result is zero with correct sign
    task automatic check_zero(
        input        expected_sign,
        input [63:0] actual,
        input string  scenario
    );
        begin
            if (!is_zero(actual)) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Expected zero, got 0x%016h",
                       scenario, actual);
            end
            if (sign_bit(actual) !== expected_sign) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Expected zero sign %b, got %b",
                       scenario, expected_sign, sign_bit(actual));
            end
        end
    endtask

    // =========================================================================
    // Test scenarios
    // =========================================================================

    // Test: addition_result - basic addition with normalization
    task automatic test_addition_result;
        real a_val, b_val, expected_val;
        reg [63:0] a_bits, b_bits, expected_bits, result;
        begin
            $display("Test: addition_result");

            // Case 1: 1.0 + 2.0 = 3.0
            a_val = 1.0;
            b_val = 2.0;
            expected_val = 3.0;
            a_bits = real_to_double(a_val);
            b_bits = real_to_double(b_val);
            expected_bits = real_to_double(expected_val);
            submit_op(1'b0, 2'b00, a_bits, b_bits);
            result = out;
            check_result(expected_bits, result, "addition_result: 1.0 + 2.0");

            // Case 2: 0.5 + 0.25 = 0.75
            a_val = 0.5;
            b_val = 0.25;
            expected_val = 0.75;
            a_bits = real_to_double(a_val);
            b_bits = real_to_double(b_val);
            expected_bits = real_to_double(expected_val);
            submit_op(1'b0, 2'b00, a_bits, b_bits);
            result = out;
            check_result(expected_bits, result, "addition_result: 0.5 + 0.25");

            // Case 3: Large numbers - 1e100 + 1e100 = 2e100
            a_val = 1.0e100;
            b_val = 1.0e100;
            expected_val = 2.0e100;
            a_bits = real_to_double(a_val);
            b_bits = real_to_double(b_val);
            expected_bits = real_to_double(expected_val);
            submit_op(1'b0, 2'b00, a_bits, b_bits);
            result = out;
            check_result(expected_bits, result, "addition_result: 1e100 + 1e100");

            // Case 4: Small numbers - 1e-200 + 1e-200 = 2e-200
            a_val = 1.0e-200;
            b_val = 1.0e-200;
            expected_val = 2.0e-200;
            a_bits = real_to_double(a_val);
            b_bits = real_to_double(b_val);
            expected_bits = real_to_double(expected_val);
            submit_op(1'b0, 2'b00, a_bits, b_bits);
            result = out;
            check_result(expected_bits, result, "addition_result: 1e-200 + 1e-200");

            // Case 5: Negative + positive
            a_val = -5.0;
            b_val = 3.0;
            expected_val = -2.0;
            a_bits = real_to_double(a_val);
            b_bits = real_to_double(b_val);
            expected_bits = real_to_double(expected_val);
            submit_op(1'b0, 2'b00, a_bits, b_bits);
            result = out;
            check_result(expected_bits, result, "addition_result: -5.0 + 3.0");

            // Case 6: Addition resulting in zero
            a_val = 5.0;
            b_val = -5.0;
            expected_val = 0.0;
            a_bits = real_to_double(a_val);
            b_bits = real_to_double(b_val);
            expected_bits = real_to_double(expected_val);
            submit_op(1'b0, 2'b00, a_bits, b_bits);
            result = out;
            check_result(expected_bits, result, "addition_result: 5.0 + (-5.0)");
        end
    endtask

    // Test: subtraction_result - basic subtraction with normalization
    task automatic test_subtraction_result;
        real a_val, b_val, expected_val;
        reg [63:0] a_bits, b_bits, expected_bits, result;
        begin
            $display("Test: subtraction_result");

            // Case 1: 5.0 - 3.0 = 2.0
            a_val = 5.0;
            b_val = 3.0;
            expected_val = 2.0;
            a_bits = real_to_double(a_val);
            b_bits = real_to_double(b_val);
            expected_bits = real_to_double(expected_val);
            submit_op(1'b1, 2'b00, a_bits, b_bits);
            result = out;
            check_result(expected_bits, result, "subtraction_result: 5.0 - 3.0");

            // Case 2: 3.0 - 5.0 = -2.0
            a_val = 3.0;
            b_val = 5.0;
            expected_val = -2.0;
            a_bits = real_to_double(a_val);
            b_bits = real_to_double(b_val);
            expected_bits = real_to_double(expected_val);
            submit_op(1'b1, 2'b00, a_bits, b_bits);
            result = out;
            check_result(expected_bits, result, "subtraction_result: 3.0 - 5.0");

            // Case 3: 1.0 - 0.5 = 0.5
            a_val = 1.0;
            b_val = 0.5;
            expected_val = 0.5;
            a_bits = real_to_double(a_val);
            b_bits = real_to_double(b_val);
            expected_bits = real_to_double(expected_val);
            submit_op(1'b1, 2'b00, a_bits, b_bits);
            result = out;
            check_result(expected_bits, result, "subtraction_result: 1.0 - 0.5");

            // Case 4: Subtraction resulting in zero
            a_val = 7.0;
            b_val = 7.0;
            expected_val = 0.0;
            a_bits = real_to_double(a_val);
            b_bits = real_to_double(b_val);
            expected_bits = real_to_double(expected_val);
            submit_op(1'b1, 2'b00, a_bits, b_bits);
            result = out;
            check_result(expected_bits, result, "subtraction_result: 7.0 - 7.0");

            // Case 5: Large exponent difference
            a_val = 1.0e100;
            b_val = 1.0;
            expected_val = 1.0e100 - 1.0;
            a_bits = real_to_double(a_val);
            b_bits = real_to_double(b_val);
            expected_bits = real_to_double(expected_val);
            submit_op(1'b1, 2'b00, a_bits, b_bits);
            result = out;
            check_result(expected_bits, result, "subtraction_result: 1e100 - 1.0");
        end
    endtask

    // Test: sum_round_overflow - addition causes mantissa overflow requiring exponent adjustment
    task automatic test_sum_round_overflow;
        reg [63:0] a_bits, b_bits, result;
        real a_val, b_val, expected_val;
        reg [63:0] expected_bits;
        begin
            $display("Test: sum_round_overflow");

            // Case 1: 1.5 + 1.5 = 3.0 (1.5 = 0x3FF8000000000000)
            // Mantissa: 1.5 = 1.1 binary, sum = 11.0 binary = 3.0
            // This causes carry out of mantissa, requiring exponent increment
            a_val = 1.5;
            b_val = 1.5;
            expected_val = 3.0;
            a_bits = real_to_double(a_val);
            b_bits = real_to_double(b_val);
            expected_bits = real_to_double(expected_val);
            submit_op(1'b0, 2'b00, a_bits, b_bits);
            result = out;
            check_result(expected_bits, result, "sum_round_overflow: 1.5 + 1.5");

            // Case 2: 1.0 + 1.0 = 2.0 (1.0 = 0x3FF0000000000000)
            // Mantissa: 1.0 = 1.0 binary, sum = 10.0 binary = 2.0
            a_val = 1.0;
            b_val = 1.0;
            expected_val = 2.0;
            a_bits = real_to_double(a_val);
            b_bits = real_to_double(b_val);
            expected_bits = real_to_double(expected_val);
            submit_op(1'b0, 2'b00, a_bits, b_bits);
            result = out;
            check_result(expected_bits, result, "sum_round_overflow: 1.0 + 1.0");

            // Case 3: Near max value addition causing overflow to infinity
            // Max double: 0x7FEFFFFFFFFFFFFF (~1.7976931348623157e308)
            a_bits = 64'h7FEFFFFFFFFFFFFF;
            b_bits = 64'h7FEFFFFFFFFFFFFF;
            submit_op(1'b0, 2'b00, a_bits, b_bits);
            result = out;
            // Should be infinity (overflow)
            check_inf(1'b0, result, "sum_round_overflow: max + max -> inf");

            // Case 4: Values that cause exponent increment after rounding
            // 0x3FEFFFFFFFFFFFFF + 0x3FE0000000000000
            // These are close to 1.0, sum should be just under 2.0
            a_bits = 64'h3FEFFFFFFFFFFFFF; // ~0.9999999999999999
            b_bits = 64'h3FE0000000000000; // 0.5
            expected_val = 1.4999999999999999;
            expected_bits = real_to_double(expected_val);
            submit_op(1'b0, 2'b00, a_bits, b_bits);
            result = out;
            check_result(expected_bits, result, "sum_round_overflow: near 1.0 + 0.5");
        end
    endtask

    // Test: no_sum_round_overflow - addition without mantissa overflow
    task automatic test_no_sum_round_overflow;
        reg [63:0] a_bits, b_bits, result;
        real a_val, b_val, expected_val;
        reg [63:0] expected_bits;
        begin
            $display("Test: no_sum_round_overflow");

            // Case 1: 1.0 + 0.5 = 1.5 (no carry out)
            a_val = 1.0;
            b_val = 0.5;
            expected_val = 1.5;
            a_bits = real_to_double(a_val);
            b_bits = real_to_double(b_val);
            expected_bits = real_to_double(expected_val);
            submit_op(1'b0, 2'b00, a_bits, b_bits);
            result = out;
            check_result(expected_bits, result, "no_sum_round_overflow: 1.0 + 0.5");

            // Case 2: 0.75 + 0.125 = 0.875
            a_val = 0.75;
            b_val = 0.125;
            expected_val = 0.875;
            a_bits = real_to_double(a_val);
            b_bits = real_to_double(b_val);
            expected_bits = real_to_double(expected_val);
            submit_op(1'b0, 2'b00, a_bits, b_bits);
            result = out;
            check_result(expected_bits, result, "no_sum_round_overflow: 0.75 + 0.125");

            // Case 3: Very different exponents - no overflow possible
            a_val = 1.0e50;
            b_val = 1.0e-50;
            expected_val = 1.0e50 + 1.0e-50;
            a_bits = real_to_double(a_val);
            b_bits = real_to_double(b_val);
            expected_bits = real_to_double(expected_val);
            submit_op(1'b0, 2'b00, a_bits, b_bits);
            result = out;
            check_result(expected_bits, result, "no_sum_round_overflow: 1e50 + 1e-50");

            // Case 4: Negative numbers
            a_val = -2.0;
            b_val = -0.5;
            expected_val = -2.5;
            a_bits = real_to_double(a_val);
            b_bits = real_to_double(b_val);
            expected_bits = real_to_double(expected_val);
            submit_op(1'b0, 2'b00, a_bits, b_bits);
            result = out;
            check_result(expected_bits, result, "no_sum_round_overflow: -2.0 + (-0.5)");
        end
    endtask

    // Test: diff_round_overflow - subtraction causes mantissa underflow requiring normalization shift
    task automatic test_diff_round_overflow;
        reg [63:0] a_bits, b_bits, result;
        real a_val, b_val, expected_val;
        reg [63:0] expected_bits;
        begin
            $display("Test: diff_round_overflow");

            // Case 1: 1.0 - 0.5 = 0.5 (no underflow, but tests subtraction)
            a_val = 1.0;
            b_val = 0.5;
            expected_val = 0.5;
            a_bits = real_to_double(a_val);
            b_bits = real_to_double(b_val);
            expected_bits = real_to_double(expected_val);
            submit_op(1'b1, 2'b00, a_bits, b_bits);
            result = out;
            check_result(expected_bits, result, "diff_round_overflow: 1.0 - 0.5");

            // Case 2: 1.0000000000000002 - 1.0 = very small number
            // 1.0 + epsilon: 0x3FF0000000000001
            // 1.0: 0x3FF0000000000000
            // Difference requires massive left shift for normalization
            a_bits = 64'h3FF0000000000001;
            b_bits = 64'h3FF0000000000000;
            expected_val = $bitstoreal(a_bits) - $bitstoreal(b_bits);
            expected_bits = real_to_double(expected_val);
            submit_op(1'b1, 2'b00, a_bits, b_bits);
            result = out;
            check_result(expected_bits, result, "diff_round_overflow: (1.0+eps) - 1.0");

            // Case 3: 1.0 - 0.9999999999999999 = very small number
            a_bits = 64'h3FF0000000000000; // 1.0
            b_bits = 64'h3FEFFFFFFFFFFFFF; // ~0.9999999999999999
            expected_val = 1.0 - $bitstoreal(b_bits);
            expected_bits = real_to_double(expected_val);
            submit_op(1'b1, 2'b00, a_bits, b_bits);
            result = out;
            check_result(expected_bits, result, "diff_round_overflow: 1.0 - 0.999...");

            // Case 4: Subtraction causing underflow to zero
            // Very small numbers
            a_bits = 64'h0010000000000000; // Smallest normalized positive
            b_bits = 64'h0010000000000000; // Same value
            submit_op(1'b1, 2'b00, a_bits, b_bits);
            result = out;
            check_zero(1'b0, result, "diff_round_overflow: min_normal - min_normal = 0");
        end
    endtask

    // Test: no_diff_round_overflow - subtraction without requiring extensive normalization
    task automatic test_no_diff_round_overflow;
        reg [63:0] a_bits, b_bits, result;
        real a_val, b_val, expected_val;
        reg [63:0] expected_bits;
        begin
            $display("Test: no_diff_round_overflow");

            // Case 1: 3.0 - 1.0 = 2.0 (no underflow)
            a_val = 3.0;
            b_val = 1.0;
            expected_val = 2.0;
            a_bits = real_to_double(a_val);
            b_bits = real_to_double(b_val);
            expected_bits = real_to_double(expected_val);
            submit_op(1'b1, 2'b00, a_bits, b_bits);
            result = out;
            check_result(expected_bits, result, "no_diff_round_overflow: 3.0 - 1.0");

            // Case 2: 10.0 - 3.0 = 7.0
            a_val = 10.0;
            b_val = 3.0;
            expected_val = 7.0;
            a_bits = real_to_double(a_val);
            b_bits = real_to_double(b_val);
            expected_bits = real_to_double(expected_val);
            submit_op(1'b1, 2'b00, a_bits, b_bits);
            result = out;
            check_result(expected_bits, result, "no_diff_round_overflow: 10.0 - 3.0");

            // Case 3: 2.5 - 1.25 = 1.25
            a_val = 2.5;
            b_val = 1.25;
            expected_val = 1.25;
            a_bits = real_to_double(a_val);
            b_bits = real_to_double(b_val);
            expected_bits = real_to_double(expected_val);
            submit_op(1'b1, 2'b00, a_bits, b_bits);
            result = out;
            check_result(expected_bits, result, "no_diff_round_overflow: 2.5 - 1.25");

            // Case 4: Negative result
            a_val = 1.0;
            b_val = 5.0;
            expected_val = -4.0;
            a_bits = real_to_double(a_val);
            b_bits = real_to_double(b_val);
            expected_bits = real_to_double(expected_val);
            submit_op(1'b1, 2'b00, a_bits, b_bits);
            result = out;
            check_result(expected_bits, result, "no_diff_round_overflow: 1.0 - 5.0");
        end
    endtask

    // Test: Rounding mode effects on normalization
    task automatic test_rounding_modes;
        reg [63:0] a_bits, b_bits, result;
        real a_val, b_val;
        begin
            $display("Test: rounding_modes");

            // Test round to nearest even (default, rmode=00)
            a_val = 1.0;
            b_val = 1.0e-16;
            a_bits = real_to_double(a_val);
            b_bits = real_to_double(b_val);
            submit_op(1'b0, 2'b00, a_bits, b_bits);
            result = out;
            // Should be correctly rounded
            if (is_nan(result)) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] rounding_modes: round nearest produced NaN");
            end

            // Test round toward zero (rmode=01)
            a_val = 1.0;
            b_val = 0.9999999999999999;
            a_bits = real_to_double(a_val);
            b_bits = real_to_double(b_val);
            submit_op(1'b1, 2'b01, a_bits, b_bits);
            result = out;
            if (is_nan(result)) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] rounding_modes: round toward zero produced NaN");
            end

            // Test round toward +inf (rmode=10)
            a_val = 1.0;
            b_val = 0.5;
            a_bits = real_to_double(a_val);
            b_bits = real_to_double(b_val);
            submit_op(1'b0, 2'b10, a_bits, b_bits);
            result = out;
            if (is_nan(result)) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] rounding_modes: round toward +inf produced NaN");
            end

            // Test round toward -inf (rmode=11)
            a_val = 1.0;
            b_val = 0.5;
            a_bits = real_to_double(a_val);
            b_bits = real_to_double(b_val);
            submit_op(1'b0, 2'b11, a_bits, b_bits);
            result = out;
            if (is_nan(result)) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] rounding_modes: round toward -inf produced NaN");
            end
        end
    endtask

    // Test: Edge cases with denormalized numbers
    task automatic test_denormalized;
        reg [63:0] a_bits, b_bits, result;
        real expected_val;
        reg [63:0] expected_bits;
        begin
            $display("Test: denormalized_numbers");

            // Denormalized + denormalized
            a_bits = 64'h0000000000000001; // Smallest denormalized
            b_bits = 64'h0000000000000001;
            expected_val = $bitstoreal(a_bits) + $bitstoreal(b_bits);
            expected_bits = real_to_double(expected_val);
            submit_op(1'b0, 2'b00, a_bits, b_bits);
            result = out;
            check_result(expected_bits, result, "denormalized: min_denorm + min_denorm");

            // Normalized + denormalized
            a_bits = real_to_double(1.0);
            b_bits = 64'h0000000000000001;
            expected_val = 1.0 + $bitstoreal(b_bits);
            expected_bits = real_to_double(expected_val);
            submit_op(1'b0, 2'b00, a_bits, b_bits);
            result = out;
            check_result(expected_bits, result, "denormalized: 1.0 + min_denorm");
        end
    endtask

    // Test: Special values with normalization
    task automatic test_special_values;
        reg [63:0] a_bits, b_bits, result;
        begin
            $display("Test: special_values");

            // Infinity + normal = infinity
            a_bits = 64'h7FF0000000000000; // +inf
            b_bits = real_to_double(1.0);
            submit_op(1'b0, 2'b00, a_bits, b_bits);
            result = out;
            check_inf(1'b0, result, "special: inf + 1.0");

            // NaN + normal = NaN
            a_bits = 64'h7FF8000000000000; // NaN
            b_bits = real_to_double(1.0);
            submit_op(1'b0, 2'b00, a_bits, b_bits);
            result = out;
            check_nan(result, "special: NaN + 1.0");

            // Zero + zero = zero
            a_bits = 64'h0000000000000000; // +0
            b_bits = 64'h0000000000000000; // +0
            submit_op(1'b0, 2'b00, a_bits, b_bits);
            result = out;
            check_zero(1'b0, result, "special: 0 + 0");
        end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize
        clk = 0;
        rst = 0;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;

        // Apply reset
        apply_reset();

        // Run all tests
        test_addition_result();
        test_subtraction_result();
        test_sum_round_overflow();
        test_no_sum_round_overflow();
        test_diff_round_overflow();
        test_no_diff_round_overflow();
        test_rounding_modes();
        test_denormalized();
        test_special_values();

        // All tests passed
        $display("PASS: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
        $finish;
    end

endmodule
