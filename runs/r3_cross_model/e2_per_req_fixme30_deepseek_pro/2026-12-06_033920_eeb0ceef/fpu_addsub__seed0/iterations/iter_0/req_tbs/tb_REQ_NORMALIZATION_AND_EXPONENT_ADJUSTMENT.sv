// Testbench for REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT
// Verifies normalization and exponent adjustment scenarios for fpu_addsub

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

    // Helper function: convert double to real (approximate for comparison)
    function real double_to_real;
        input [63:0] bits;
        reg [10:0] exp;
        reg [51:0] mant;
        reg        sign;
        real       val;
        integer    i;
        begin
            sign = bits[63];
            exp  = bits[62:52];
            mant = bits[51:0];
            if (exp == 11'd2047) begin
                if (mant == 52'd0)
                    double_to_real = sign ? -1.0/0.0 : 1.0/0.0; // infinity
                else
                    double_to_real = 0.0/0.0; // NaN
            end else if (exp == 11'd0) begin
                // denormalized or zero
                val = 0.0;
                for (i = 0; i < 52; i = i + 1) begin
                    if (mant[51-i]) val = val + 2.0**(-i-1);
                end
                val = val * 2.0**(-1022);
                double_to_real = sign ? -val : val;
            end else begin
                val = 1.0;
                for (i = 0; i < 52; i = i + 1) begin
                    if (mant[51-i]) val = val + 2.0**(-i-1);
                end
                val = val * 2.0**(real'(exp) - 1023.0);
                double_to_real = sign ? -val : val;
            end
        end
    endfunction

    // Helper function: build double from sign, exponent, mantissa
    function [63:0] make_double;
        input        sign;
        input [10:0] exp;
        input [51:0] mant;
        begin
            make_double = {sign, exp, mant};
        end
    endfunction

    // Helper function: check if value is NaN
    function automatic is_nan;
        input [63:0] val;
        begin
            is_nan = (val[62:52] == 11'h7ff) && (val[51:0] != 52'd0);
        end
    endfunction

    // Helper function: check if value is infinity
    function automatic is_inf;
        input [63:0] val;
        begin
            is_inf = (val[62:52] == 11'h7ff) && (val[51:0] == 52'd0);
        end
    endfunction

    // Task: wait for ready signal
    task automatic wait_ready;
        integer timeout;
        begin
            timeout = 0;
            while (!ready && timeout < 100) begin
                @(posedge clk);
                timeout = timeout + 1;
            end
            if (timeout >= 100) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Timeout waiting for ready");
            end
        end
    endtask

    // Task: apply reset
    task automatic apply_reset;
        begin
            rst    = 1;
            enable = 0;
            fpu_op = 0;
            rmode  = 2'b00;
            opa    = 64'd0;
            opb    = 64'd0;
            @(posedge clk);
            @(posedge clk);
            rst    = 0;
            @(posedge clk);
        end
    endtask

    // Task: submit operation and wait for result
    task automatic do_op;
        input        op;
        input [1:0]  rm;
        input [63:0] a;
        input [63:0] b;
        begin
            @(posedge clk);
            enable = 1;
            fpu_op = op;
            rmode  = rm;
            opa    = a;
            opb    = b;
            @(posedge clk);
            enable = 0;
            wait_ready();
        end
    endtask

    // Task: check result against expected double
    task automatic check_result;
        input [63:0] expected;
        input [63:0] actual;
        input [255:0] msg;
        begin
            if (is_nan(expected)) begin
                if (!is_nan(actual)) begin
                    $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Expected NaN, got %h", msg, actual);
                end
            end else if (is_inf(expected)) begin
                if (!is_inf(actual) || (expected[63] != actual[63])) begin
                    $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Expected %h, got %h", msg, expected, actual);
                end
            end else begin
                if (expected !== actual) begin
                    $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Expected %h, got %h", msg, expected, actual);
                end
            end
        end
    endtask

    // ============================================================
    // Test scenarios
    // ============================================================

    // Scenario: sum_round_overflow
    // Addition of two numbers where rounding causes mantissa overflow,
    // requiring exponent adjustment (increment) and mantissa shift right.
    task test_sum_round_overflow;
        reg [63:0] a, b, expected;
        real       ra, rb, re;
        begin
            $display("Test: sum_round_overflow");
            // Use numbers that when added produce a result with all mantissa bits set
            // and rounding causes overflow into exponent.
            // a = 1.0 * 2^0 = 0x3FF0000000000000
            // b = 1.9999999999999998 * 2^0 = 0x3FFFFFFFFFFFFFFF (almost 2.0)
            // Sum = 2.9999999999999998, normalized to 1.4999999999999999 * 2^1
            // With round-to-nearest, this should round to 1.5 * 2^1 = 3.0
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h3FFFFFFFFFFFFFFF; // 1.9999999999999998
            // Expected: 3.0 = 0x4008000000000000
            expected = 64'h4008000000000000;
            do_op(1'b0, 2'b00, a, b);
            check_result(expected, out, "sum_round_overflow");
        end
    endtask

    // Scenario: no_sum_round_overflow
    // Addition where rounding does not cause mantissa overflow.
    task test_no_sum_round_overflow;
        reg [63:0] a, b, expected;
        begin
            $display("Test: no_sum_round_overflow");
            // a = 1.0 = 0x3FF0000000000000
            // b = 1.0 = 0x3FF0000000000000
            // Sum = 2.0 = 0x4000000000000000
            a = 64'h3FF0000000000000;
            b = 64'h3FF0000000000000;
            expected = 64'h4000000000000000;
            do_op(1'b0, 2'b00, a, b);
            check_result(expected, out, "no_sum_round_overflow");
        end
    endtask

    // Scenario: diff_round_overflow
    // Subtraction where rounding causes mantissa overflow,
    // requiring exponent adjustment.
    task test_diff_round_overflow;
        reg [63:0] a, b, expected;
        begin
            $display("Test: diff_round_overflow");
            // a = 2.0 = 0x4000000000000000
            // b = 1.0 * 2^-52 = smallest normalized number difference
            // Actually use: a = 1.0, b = -0.9999999999999999
            // Subtraction: 1.0 - (-0.9999999999999999) = 1.9999999999999999
            // With rounding, this could overflow mantissa.
            // Let's use: a = 1.0, b = -0.9999999999999998
            // Result = 1.9999999999999998, normalized to 1.9999999999999998 * 2^0
            // Round to nearest: 2.0 = 0x4000000000000000
            a = 64'h3FF0000000000000; // 1.0
            b = 64'hBFEFFFFFFFFFFFFF; // -0.9999999999999999
            expected = 64'h4000000000000000; // 2.0
            do_op(1'b1, 2'b00, a, b); // subtraction: a - b = 1.0 - (-0.999...) = 1.999...
            check_result(expected, out, "diff_round_overflow");
        end
    endtask

    // Scenario: no_diff_round_overflow
    // Subtraction where rounding does not cause mantissa overflow.
    task test_no_diff_round_overflow;
        reg [63:0] a, b, expected;
        begin
            $display("Test: no_diff_round_overflow");
            // a = 2.0 = 0x4000000000000000
            // b = 1.0 = 0x3FF0000000000000
            // Result = 1.0 = 0x3FF0000000000000
            a = 64'h4000000000000000;
            b = 64'h3FF0000000000000;
            expected = 64'h3FF0000000000000;
            do_op(1'b1, 2'b00, a, b);
            check_result(expected, out, "no_diff_round_overflow");
        end
    endtask

    // Scenario: addition_result
    // Verify addition result normalization for various cases.
    task test_addition_result;
        reg [63:0] a, b, expected;
        begin
            $display("Test: addition_result");

            // Case 1: Same exponent, no carry
            // 1.5 + 2.5 = 4.0
            a = 64'h3FF8000000000000; // 1.5
            b = 64'h4004000000000000; // 2.5
            expected = 64'h4010000000000000; // 4.0
            do_op(1'b0, 2'b00, a, b);
            check_result(expected, out, "addition_result case1");

            // Case 2: Different exponents, need alignment
            // 1.0 + 0.5 = 1.5
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h3FE0000000000000; // 0.5
            expected = 64'h3FF8000000000000; // 1.5
            do_op(1'b0, 2'b00, a, b);
            check_result(expected, out, "addition_result case2");

            // Case 3: Large exponent difference
            // 1.0 * 2^10 + 1.0 = 1025.0
            a = 64'h4090000000000000; // 1024.0
            b = 64'h3FF0000000000000; // 1.0
            expected = 64'h4090040000000000; // 1025.0
            do_op(1'b0, 2'b00, a, b);
            check_result(expected, out, "addition_result case3");

            // Case 4: Addition resulting in carry to exponent
            // 1.5 * 2^0 + 1.5 * 2^0 = 3.0 * 2^0 = 1.5 * 2^1
            a = 64'h3FF8000000000000; // 1.5
            b = 64'h3FF8000000000000; // 1.5
            expected = 64'h4008000000000000; // 3.0
            do_op(1'b0, 2'b00, a, b);
            check_result(expected, out, "addition_result case4");
        end
    endtask

    // Scenario: subtraction_result
    // Verify subtraction result normalization for various cases.
    task test_subtraction_result;
        reg [63:0] a, b, expected;
        begin
            $display("Test: subtraction_result");

            // Case 1: Same exponent, no borrow
            // 2.5 - 1.5 = 1.0
            a = 64'h4004000000000000; // 2.5
            b = 64'h3FF8000000000000; // 1.5
            expected = 64'h3FF0000000000000; // 1.0
            do_op(1'b1, 2'b00, a, b);
            check_result(expected, out, "subtraction_result case1");

            // Case 2: Subtraction requiring normalization shift
            // 1.0 - 0.75 = 0.25 = 1.0 * 2^-2
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h3FE8000000000000; // 0.75
            expected = 64'h3FD0000000000000; // 0.25
            do_op(1'b1, 2'b00, a, b);
            check_result(expected, out, "subtraction_result case2");

            // Case 3: Subtraction of nearly equal numbers (cancellation)
            // 1.0000000000000002 - 1.0 = 2^-52
            a = 64'h3FF0000000000001; // 1.0 + epsilon
            b = 64'h3FF0000000000000; // 1.0
            expected = 64'h3CB0000000000000; // 2^-52 (approx)
            do_op(1'b1, 2'b00, a, b);
            check_result(expected, out, "subtraction_result case3");

            // Case 4: Subtraction resulting in negative result
            // 1.0 - 2.0 = -1.0
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h4000000000000000; // 2.0
            expected = 64'hBFF0000000000000; // -1.0
            do_op(1'b1, 2'b00, a, b);
            check_result(expected, out, "subtraction_result case4");
        end
    endtask

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        clk = 0;
        apply_reset();

        // Run all test scenarios
        test_sum_round_overflow();
        test_no_sum_round_overflow();
        test_diff_round_overflow();
        test_no_diff_round_overflow();
        test_addition_result();
        test_subtraction_result();

        $display("PASS: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
        $finish;
    end

endmodule
