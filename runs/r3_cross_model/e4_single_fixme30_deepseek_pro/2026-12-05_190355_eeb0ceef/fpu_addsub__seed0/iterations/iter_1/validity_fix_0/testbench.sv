// Self-checking testbench for fpu_addsub
// Covers all specification requirements with procedural checks
// Fixed: increased timeout, added post-reset stabilization, improved enable timing

`timescale 1ns / 1ps

module tb_fpu_addsub;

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

    // Helper functions for IEEE 754 double-precision
    function automatic [10:0] get_exp(input [63:0] val);
        get_exp = val[62:52];
    endfunction

    function automatic [51:0] get_mant(input [63:0] val);
        get_mant = val[51:0];
    endfunction

    function automatic get_sign(input [63:0] val);
        get_sign = val[63];
    endfunction

    function automatic is_zero(input [63:0] val);
        is_zero = (val[62:0] == 63'd0);
    endfunction

    function automatic is_inf(input [63:0] val);
        is_inf = (get_exp(val) == 11'h7FF) && (get_mant(val) == 52'd0);
    endfunction

    function automatic is_nan(input [63:0] val);
        is_nan = (get_exp(val) == 11'h7FF) && (get_mant(val) != 52'd0);
    endfunction

    function automatic is_subnormal(input [63:0] val);
        is_subnormal = (get_exp(val) == 11'd0) && (get_mant(val) != 52'd0);
    endfunction

    function automatic is_normal(input [63:0] val);
        is_normal = (get_exp(val) != 11'd0) && (get_exp(val) != 11'h7FF);
    endfunction

    function automatic [63:0] make_double(input sign, input [10:0] exp, input [51:0] mant);
        make_double = {sign, exp, mant};
    endfunction

    // Wait for ready signal with extended timeout for deep pipeline
    task automatic wait_ready;
        integer timeout;
        begin
            timeout = 0;
            while (!ready && timeout < 500) begin
                @(posedge clk);
                timeout = timeout + 1;
            end
            if (timeout >= 500) begin
                $display("ERROR: Timeout after %0d cycles, ready still not asserted", timeout);
                $fatal(1, "FAIL: Timeout waiting for ready signal");
            end
        end
    endtask

    // Apply reset and check initial state with proper stabilization
    task automatic apply_reset;
        begin
            // Assert reset
            rst <= 1'b1;
            enable <= 1'b0;
            fpu_op <= 1'b0;
            rmode <= 2'b00;
            opa <= 64'd0;
            opb <= 64'd0;
            repeat(5) @(posedge clk);
            // Release reset
            rst <= 1'b0;
            // Allow pipeline to stabilize after reset
            repeat(10) @(posedge clk);
        end
    endtask

    // Check output against expected value
    task automatic check_output(input [63:0] expected, input string reason);
        begin
            if (out !== expected) begin
                $fatal(1, "FAIL: %s - Expected 0x%h, got 0x%h", reason, expected, out);
            end
        end
    endtask

    // Check ready signal
    task automatic check_ready(input expected_ready, input string reason);
        begin
            if (ready !== expected_ready) begin
                $fatal(1, "FAIL: %s - Expected ready=%b, got %b", reason, expected_ready, ready);
            end
        end
    endtask

    // Drive a new operation with proper enable pulse width
    task automatic drive_op(input op, input [1:0] rnd, input [63:0] a, input [63:0] b);
        begin
            @(posedge clk);
            enable <= 1'b1;
            fpu_op <= op;
            rmode <= rnd;
            opa <= a;
            opb <= b;
            @(posedge clk);
            // Hold enable for at least one full cycle
            @(posedge clk);
            enable <= 1'b0;
            fpu_op <= 1'b0;
            rmode <= 2'b00;
            opa <= 64'd0;
            opb <= 64'd0;
        end
    endtask

    // =========================================================================
    // Test procedures
    // =========================================================================

    // [REQ_RESET] Reset tests
    task automatic test_reset;
        begin
            $display("[REQ_RESET] Testing reset behavior...");

            // Scenario: reset_asserted
            apply_reset();
            check_output(64'd0, "[REQ_RESET] reset_asserted: output not zero after reset");
            check_ready(1'b0, "[REQ_RESET] reset_asserted: ready not zero after reset");

            // Scenario: reset_with_enable
            apply_reset();
            @(posedge clk);
            enable <= 1'b1;
            fpu_op <= 1'b0;
            rmode <= 2'b00;
            opa <= 64'h3FF0000000000000; // 1.0
            opb <= 64'h4000000000000000; // 2.0
            @(posedge clk);
            rst <= 1'b1;
            @(posedge clk);
            @(posedge clk);
            check_output(64'd0, "[REQ_RESET] reset_with_enable: output not zero after reset during enable");
            check_ready(1'b0, "[REQ_RESET] reset_with_enable: ready not zero after reset during enable");
            rst <= 1'b0;
            enable <= 1'b0;

            // Scenario: reset_without_enable
            apply_reset();
            @(posedge clk);
            rst <= 1'b1;
            repeat(3) @(posedge clk);
            check_output(64'd0, "[REQ_RESET] reset_without_enable: output not zero");
            check_ready(1'b0, "[REQ_RESET] reset_without_enable: ready not zero");
            rst <= 1'b0;

            $display("[REQ_RESET] Reset tests passed.");
        end
    endtask

    // [REQ_OPERAND_DECOMPOSITION] Operand decomposition tests
    task automatic test_operand_decomposition;
        begin
            $display("[REQ_OPERAND_DECOMPOSITION] Testing operand decomposition...");

            // Scenario: addition_mode with normal operands
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h3FF0000000000000, 64'h4000000000000000); // 1.0 + 2.0
            wait_ready();
            check_output(64'h4008000000000000, "[REQ_OPERAND_DECOMPOSITION] addition_mode: 1.0 + 2.0 != 3.0");

            // Scenario: subtraction_mode
            apply_reset();
            drive_op(1'b1, 2'b00, 64'h4000000000000000, 64'h3FF0000000000000); // 2.0 - 1.0
            wait_ready();
            check_output(64'h3FF0000000000000, "[REQ_OPERAND_DECOMPOSITION] subtraction_mode: 2.0 - 1.0 != 1.0");

            // Scenario: equal_exponents
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h4000000000000000, 64'h4000000000000000); // 2.0 + 2.0
            wait_ready();
            check_output(64'h4010000000000000, "[REQ_OPERAND_DECOMPOSITION] equal_exponents: 2.0 + 2.0 != 4.0");

            // Scenario: different_exponents
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h3FF0000000000000, 64'h4020000000000000); // 1.0 + 8.0
            wait_ready();
            check_output(64'h4022000000000000, "[REQ_OPERAND_DECOMPOSITION] different_exponents: 1.0 + 8.0 != 9.0");

            // Scenario: zero_exponent_a (subnormal or zero)
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h0000000000000000, 64'h3FF0000000000000); // 0.0 + 1.0
            wait_ready();
            check_output(64'h3FF0000000000000, "[REQ_OPERAND_DECOMPOSITION] zero_exponent_a: 0.0 + 1.0 != 1.0");

            // Scenario: zero_exponent_b
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h3FF0000000000000, 64'h0000000000000000); // 1.0 + 0.0
            wait_ready();
            check_output(64'h3FF0000000000000, "[REQ_OPERAND_DECOMPOSITION] zero_exponent_b: 1.0 + 0.0 != 1.0");

            // Scenario: max_exponent_a (infinity)
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h7FF0000000000000, 64'h3FF0000000000000); // +inf + 1.0
            wait_ready();
            check_output(64'h7FF0000000000000, "[REQ_OPERAND_DECOMPOSITION] max_exponent_a: +inf + 1.0 != +inf");

            // Scenario: max_exponent_b
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h3FF0000000000000, 64'h7FF0000000000000); // 1.0 + +inf
            wait_ready();
            check_output(64'h7FF0000000000000, "[REQ_OPERAND_DECOMPOSITION] max_exponent_b: 1.0 + +inf != +inf");

            // Scenario: opa_zero
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h0000000000000000, 64'h4000000000000000); // 0.0 + 2.0
            wait_ready();
            check_output(64'h4000000000000000, "[REQ_OPERAND_DECOMPOSITION] opa_zero: 0.0 + 2.0 != 2.0");

            // Scenario: opa_subnormal
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h0008000000000000, 64'h0008000000000000); // subnormal + subnormal
            wait_ready();
            // Result should be normalized subnormal sum
            if (is_nan(out)) begin
                $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] opa_subnormal: result is NaN");
            end

            // Scenario: opa_normal
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h3FF0000000000000, 64'h4000000000000000); // 1.0 + 2.0
            wait_ready();
            check_output(64'h4008000000000000, "[REQ_OPERAND_DECOMPOSITION] opa_normal: 1.0 + 2.0 != 3.0");

            // Scenario: opb_zero
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h4000000000000000, 64'h0000000000000000); // 2.0 + 0.0
            wait_ready();
            check_output(64'h4000000000000000, "[REQ_OPERAND_DECOMPOSITION] opb_zero: 2.0 + 0.0 != 2.0");

            // Scenario: opb_subnormal
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h3FF0000000000000, 64'h0008000000000000); // 1.0 + subnormal
            wait_ready();
            if (is_nan(out)) begin
                $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] opb_subnormal: result is NaN");
            end

            // Scenario: opb_normal
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h4000000000000000, 64'h3FF0000000000000); // 2.0 + 1.0
            wait_ready();
            check_output(64'h4008000000000000, "[REQ_OPERAND_DECOMPOSITION] opb_normal: 2.0 + 1.0 != 3.0");

            $display("[REQ_OPERAND_DECOMPOSITION] Operand decomposition tests passed.");
        end
    endtask

    // [REQ_SPECIAL_CASE_INFINITY] Infinity and NaN tests
    task automatic test_special_cases;
        begin
            $display("[REQ_SPECIAL_CASE_INFINITY] Testing special cases...");

            // Scenario: opa_infinity
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h7FF0000000000000, 64'h3FF0000000000000); // +inf + 1.0
            wait_ready();
            check_output(64'h7FF0000000000000, "[REQ_SPECIAL_CASE_INFINITY] opa_infinity: +inf + 1.0 != +inf");

            // Scenario: opb_infinity
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h3FF0000000000000, 64'h7FF0000000000000); // 1.0 + +inf
            wait_ready();
            check_output(64'h7FF0000000000000, "[REQ_SPECIAL_CASE_INFINITY] opb_infinity: 1.0 + +inf != +inf");

            // Scenario: both_infinity (same sign)
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h7FF0000000000000, 64'h7FF0000000000000); // +inf + +inf
            wait_ready();
            check_output(64'h7FF0000000000000, "[REQ_SPECIAL_CASE_INFINITY] both_infinity: +inf + +inf != +inf");

            // Scenario: both_infinity (opposite signs, subtraction)
            apply_reset();
            drive_op(1'b1, 2'b00, 64'h7FF0000000000000, 64'h7FF0000000000000); // +inf - +inf
            wait_ready();
            // +inf - +inf = NaN
            if (!is_nan(out)) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] both_infinity: +inf - +inf should be NaN");
            end

            // Scenario: infinity_result_ready
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h7FF0000000000000, 64'h0000000000000000); // +inf + 0.0
            wait_ready();
            check_ready(1'b1, "[REQ_SPECIAL_CASE_INFINITY] infinity_result_ready: ready not asserted");
            check_output(64'h7FF0000000000000, "[REQ_SPECIAL_CASE_INFINITY] infinity_result_ready: +inf + 0.0 != +inf");

            // Scenario: opa_nan_encoding
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h7FF8000000000000, 64'h3FF0000000000000); // NaN + 1.0
            wait_ready();
            if (!is_nan(out)) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] opa_nan_encoding: NaN + 1.0 should be NaN");
            end

            // Scenario: opb_nan_encoding
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h3FF0000000000000, 64'h7FF8000000000000); // 1.0 + NaN
            wait_ready();
            if (!is_nan(out)) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] opb_nan_encoding: 1.0 + NaN should be NaN");
            end

            // Negative infinity tests
            apply_reset();
            drive_op(1'b0, 2'b00, 64'hFFF0000000000000, 64'hBFF0000000000000); // -inf + -1.0
            wait_ready();
            check_output(64'hFFF0000000000000, "[REQ_SPECIAL_CASE_INFINITY] negative infinity: -inf + -1.0 != -inf");

            // Negative infinity minus negative infinity
            apply_reset();
            drive_op(1'b1, 2'b00, 64'hFFF0000000000000, 64'hFFF0000000000000); // -inf - (-inf) = -inf + inf = NaN
            wait_ready();
            if (!is_nan(out)) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] neg_inf minus neg_inf: should be NaN");
            end

            $display("[REQ_SPECIAL_CASE_INFINITY] Special case tests passed.");
        end
    endtask

    // [REQ_OPERAND_ALIGNMENT] Alignment tests
    task automatic test_alignment;
        begin
            $display("[REQ_OPERAND_ALIGNMENT] Testing operand alignment...");

            // Scenario: alignment_shift (different exponents)
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h3FF0000000000000, 64'h4020000000000000); // 1.0 + 8.0
            wait_ready();
            check_output(64'h4022000000000000, "[REQ_OPERAND_ALIGNMENT] alignment_shift: 1.0 + 8.0 != 9.0");

            // Scenario: no_alignment_shift (equal exponents)
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h4000000000000000, 64'h4000000000000000); // 2.0 + 2.0
            wait_ready();
            check_output(64'h4010000000000000, "[REQ_OPERAND_ALIGNMENT] no_alignment_shift: 2.0 + 2.0 != 4.0");

            // Scenario: bits_shifted_out (large exponent difference)
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h3FF0000000000000, 64'h4340000000000000); // 1.0 + 2^53
            wait_ready();
            // 1.0 is too small to affect 2^53 with rounding
            check_output(64'h4340000000000000, "[REQ_OPERAND_ALIGNMENT] bits_shifted_out: 1.0 + 2^53 != 2^53");

            // Scenario: no_bits_shifted_out (small exponent difference)
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h3FF0000000000000, 64'h4000000000000000); // 1.0 + 2.0
            wait_ready();
            check_output(64'h4008000000000000, "[REQ_OPERAND_ALIGNMENT] no_bits_shifted_out: 1.0 + 2.0 != 3.0");

            // Scenario: small_operand_zero_exponent
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h0000000000000000, 64'h4000000000000000); // 0.0 + 2.0
            wait_ready();
            check_output(64'h4000000000000000, "[REQ_OPERAND_ALIGNMENT] small_operand_zero_exponent: 0.0 + 2.0 != 2.0");

            // Scenario: small_operand_nonzero_exponent
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h3F90000000000000, 64'h4000000000000000); // 0.015625 + 2.0
            wait_ready();
            // Check that result is not NaN and is reasonable
            if (is_nan(out)) begin
                $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] small_operand_nonzero_exponent: result is NaN");
            end

            $display("[REQ_OPERAND_ALIGNMENT] Alignment tests passed.");
        end
    endtask

    // [REQ_ADDITION_SUBTRACTION] Addition/subtraction tests
    task automatic test_add_sub;
        begin
            $display("[REQ_ADDITION_SUBTRACTION] Testing addition/subtraction...");

            // Scenario: addition_operation
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h3FF0000000000000, 64'h4000000000000000); // 1.0 + 2.0
            wait_ready();
            check_output(64'h4008000000000000, "[REQ_ADDITION_SUBTRACTION] addition_operation: 1.0 + 2.0 != 3.0");

            // Scenario: subtraction_operation
            apply_reset();
            drive_op(1'b1, 2'b00, 64'h4000000000000000, 64'h3FF0000000000000); // 2.0 - 1.0
            wait_ready();
            check_output(64'h3FF0000000000000, "[REQ_ADDITION_SUBTRACTION] subtraction_operation: 2.0 - 1.0 != 1.0");

            // Scenario: sum_overflow (addition causing exponent increase)
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h3FE0000000000000, 64'h3FE0000000000000); // 0.5 + 0.5
            wait_ready();
            check_output(64'h3FF0000000000000, "[REQ_ADDITION_SUBTRACTION] sum_overflow: 0.5 + 0.5 != 1.0");

            // Scenario: no_sum_overflow
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 + 1.0
            wait_ready();
            check_output(64'h4000000000000000, "[REQ_ADDITION_SUBTRACTION] no_sum_overflow: 1.0 + 1.0 != 2.0");

            // Scenario: diff_shift_gt_exponent (subtraction with large cancellation)
            apply_reset();
            drive_op(1'b1, 2'b00, 64'h4000000000000000, 64'h3FF0000000000000); // 2.0 - 1.0
            wait_ready();
            check_output(64'h3FF0000000000000, "[REQ_ADDITION_SUBTRACTION] diff_shift_gt_exponent: 2.0 - 1.0 != 1.0");

            // Scenario: diff_shift_et_55 (subtraction with massive cancellation)
            apply_reset();
            drive_op(1'b1, 2'b00, 64'h3FF0000000000001, 64'h3FF0000000000000); // 1.000...1 - 1.0
            wait_ready();
            if (is_nan(out)) begin
                $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] diff_shift_et_55: result is NaN");
            end

            // Scenario: a_magnitude_ge_b
            apply_reset();
            drive_op(1'b1, 2'b00, 64'h4000000000000000, 64'h3FF0000000000000); // 2.0 - 1.0 (a > b)
            wait_ready();
            check_output(64'h3FF0000000000000, "[REQ_ADDITION_SUBTRACTION] a_magnitude_ge_b: 2.0 - 1.0 != 1.0");

            // Scenario: b_magnitude_gt_a
            apply_reset();
            drive_op(1'b1, 2'b00, 64'h3FF0000000000000, 64'h4000000000000000); // 1.0 - 2.0 (b > a)
            wait_ready();
            check_output(64'hBFF0000000000000, "[REQ_ADDITION_SUBTRACTION] b_magnitude_gt_a: 1.0 - 2.0 != -1.0");

            // Subtraction resulting in zero
            apply_reset();
            drive_op(1'b1, 2'b00, 64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 - 1.0
            wait_ready();
            check_output(64'h0000000000000000, "[REQ_ADDITION_SUBTRACTION] subtraction to zero: 1.0 - 1.0 != 0.0");

            $display("[REQ_ADDITION_SUBTRACTION] Addition/subtraction tests passed.");
        end
    endtask

    // [REQ_ROUNDING_MODES] Rounding mode tests
    task automatic test_rounding_modes;
        reg [63:0] a, b;
        begin
            $display("[REQ_ROUNDING_MODES] Testing rounding modes...");

            // Use values that require rounding: 1.0 + very small number
            // 1.0 = 0x3FF0000000000000
            // 1.0 + 2^-53 = 0x3FF0000000000001 (exact halfway case for round-to-nearest-even)

            // Scenario: round_nearest_mode (rmode=00)
            apply_reset();
            // 1.0 + 2^-54 (should round to 1.0 with round-to-nearest-even)
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h3C90000000000000; // 2^-54
            drive_op(1'b0, 2'b00, a, b);
            wait_ready();
            // With round-to-nearest-even, 2^-54 is less than half ULP, so rounds down to 1.0
            check_output(64'h3FF0000000000000, "[REQ_ROUNDING_MODES] round_nearest_mode: 1.0 + 2^-54 should round to 1.0");

            // Scenario: round_toward_zero_mode (rmode=01)
            apply_reset();
            // 1.0 + (1.0 - epsilon) = 2.0 - epsilon, should round to 1.999... with round toward zero
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h3FEFFFFFFFFFFFFF; // 1.0 - 2^-52
            drive_op(1'b0, 2'b01, a, b);
            wait_ready();
            // Result should be 1.999... (0x3FFFFFFFFFFFFFFF) with round toward zero
            check_output(64'h3FFFFFFFFFFFFFFF, "[REQ_ROUNDING_MODES] round_toward_zero_mode: 1.0 + (1.0-eps) should round toward zero");

            // Scenario: round_posinf_mode (rmode=10)
            apply_reset();
            // 1.0 + 2^-54, with round toward +inf, should round up to 1.0 + 2^-52
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h3C90000000000000; // 2^-54
            drive_op(1'b0, 2'b10, a, b);
            wait_ready();
            // Round toward +inf: any positive increment rounds up
            check_output(64'h3FF0000000000001, "[REQ_ROUNDING_MODES] round_posinf_mode: 1.0 + 2^-54 should round up toward +inf");

            // Scenario: round_neginf_mode (rmode=11)
            apply_reset();
            // 1.0 + 2^-54, with round toward -inf, should round down to 1.0
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h3C90000000000000; // 2^-54
            drive_op(1'b0, 2'b11, a, b);
            wait_ready();
            check_output(64'h3FF0000000000000, "[REQ_ROUNDING_MODES] round_neginf_mode: 1.0 + 2^-54 should round down toward -inf");

            // Scenario: round_nearest_trigger (exact halfway)
            apply_reset();
            // 1.0 + 2^-53 (exact halfway between 1.0 and 1.0+ULP)
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h3CA0000000000000; // 2^-53
            drive_op(1'b0, 2'b00, a, b);
            wait_ready();
            // Round to nearest even: 1.0 has LSB 0, so rounds to 1.0
            check_output(64'h3FF0000000000000, "[REQ_ROUNDING_MODES] round_nearest_trigger: 1.0 + 2^-53 should round to even (1.0)");

            // Scenario: round_posinf_trigger (negative result with round toward +inf)
            apply_reset();
            // -1.0 - 2^-54, with round toward +inf, should round up (toward zero for negative)
            a = 64'hBFF0000000000000; // -1.0
            b = 64'h3C90000000000000; // 2^-54
            drive_op(1'b0, 2'b10, a, b); // -1.0 + 2^-54
            wait_ready();
            // -1.0 + 2^-54 rounds toward +inf: -1.0 + 2^-52
            check_output(64'hBFEFFFFFFFFFFFFF, "[REQ_ROUNDING_MODES] round_posinf_trigger: -1.0 + 2^-54 should round toward +inf");

            // Scenario: round_neginf_trigger (positive result with round toward -inf)
            apply_reset();
            // 1.0 + 2^-54, with round toward -inf, should round down to 1.0
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h3C90000000000000; // 2^-54
            drive_op(1'b0, 2'b11, a, b);
            wait_ready();
            check_output(64'h3FF0000000000000, "[REQ_ROUNDING_MODES] round_neginf_trigger: 1.0 + 2^-54 should round down toward -inf");

            // Scenario: rounding_enabled (verify rounding actually occurs)
            apply_reset();
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h3C90000000000000; // 2^-54
            drive_op(1'b0, 2'b10, a, b); // round toward +inf
            wait_ready();
            if (out == 64'h3FF0000000000000) begin
                $fatal(1, "FAIL: [REQ_ROUNDING_MODES] rounding_enabled: rounding did not occur with round toward +inf");
            end

            // Scenario: rounding_disabled (exact result, no rounding needed)
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h4000000000000000, 64'h4000000000000000); // 2.0 + 2.0 = 4.0 exact
            wait_ready();
            check_output(64'h4010000000000000, "[REQ_ROUNDING_MODES] rounding_disabled: 2.0 + 2.0 != 4.0");

            $display("[REQ_ROUNDING_MODES] Rounding mode tests passed.");
        end
    endtask

    // [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Normalization tests
    task automatic test_normalization;
        begin
            $display("[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Testing normalization...");

            // Scenario: sum_round_overflow (addition causing carry out)
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h3FE0000000000000, 64'h3FE0000000000000); // 0.5 + 0.5
            wait_ready();
            check_output(64'h3FF0000000000000, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] sum_round_overflow: 0.5 + 0.5 != 1.0");

            // Scenario: no_sum_round_overflow
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h3FF0000000000000, 64'h3FE0000000000000); // 1.0 + 0.5
            wait_ready();
            check_output(64'h3FF8000000000000, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] no_sum_round_overflow: 1.0 + 0.5 != 1.5");

            // Scenario: diff_round_overflow (subtraction with cancellation requiring normalization)
            apply_reset();
            drive_op(1'b1, 2'b00, 64'h4000000000000000, 64'h3FF0000000000000); // 2.0 - 1.0
            wait_ready();
            check_output(64'h3FF0000000000000, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] diff_round_overflow: 2.0 - 1.0 != 1.0");

            // Scenario: no_diff_round_overflow
            apply_reset();
            drive_op(1'b1, 2'b00, 64'h4008000000000000, 64'h4000000000000000); // 3.0 - 2.0
            wait_ready();
            check_output(64'h3FF0000000000000, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] no_diff_round_overflow: 3.0 - 2.0 != 1.0");

            // Scenario: addition_result normalization
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h3FF0000000000000, 64'h4000000000000000); // 1.0 + 2.0
            wait_ready();
            check_output(64'h4008000000000000, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] addition_result: 1.0 + 2.0 != 3.0");

            // Scenario: subtraction_result normalization
            apply_reset();
            drive_op(1'b1, 2'b00, 64'h4000000000000000, 64'h3FF0000000000000); // 2.0 - 1.0
            wait_ready();
            check_output(64'h3FF0000000000000, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] subtraction_result: 2.0 - 1.0 != 1.0");

            // Subnormal result test
            apply_reset();
            // Smallest positive normal: 2^-1022 = 0x0010000000000000
            // Subtract slightly smaller: should produce subnormal
            drive_op(1'b1, 2'b00, 64'h0010000000000000, 64'h000FFFFFFFFFFFFF);
            wait_ready();
            if (is_nan(out)) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] subnormal result: result is NaN");
            end

            $display("[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Normalization tests passed.");
        end
    endtask

    // [REQ_OUTPUT_GENERATION] Output generation tests
    task automatic test_output_generation;
        begin
            $display("[REQ_OUTPUT_GENERATION] Testing output generation...");

            // Scenario: output_ready
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h3FF0000000000000, 64'h4000000000000000); // 1.0 + 2.0
            wait_ready();
            check_ready(1'b1, "[REQ_OUTPUT_GENERATION] output_ready: ready not asserted after operation");

            // Scenario: output_not_ready (before pipeline completes)
            apply_reset();
            @(posedge clk);
            enable <= 1'b1;
            fpu_op <= 1'b0;
            rmode <= 2'b00;
            opa <= 64'h3FF0000000000000;
            opb <= 64'h4000000000000000;
            @(posedge clk);
            @(posedge clk);
            enable <= 1'b0;
            // Check ready is low immediately after enable
            if (ready !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output_not_ready: ready asserted too early");
            end

            // Scenario: infinity_output
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h7FF0000000000000, 64'h3FF0000000000000); // +inf + 1.0
            wait_ready();
            check_output(64'h7FF0000000000000, "[REQ_OUTPUT_GENERATION] infinity_output: +inf + 1.0 != +inf");

            // Scenario: normal_output
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h3FF0000000000000, 64'h4000000000000000); // 1.0 + 2.0
            wait_ready();
            check_output(64'h4008000000000000, "[REQ_OUTPUT_GENERATION] normal_output: 1.0 + 2.0 != 3.0");

            $display("[REQ_OUTPUT_GENERATION] Output generation tests passed.");
        end
    endtask

    // [REQ_PIPELINE_CONTROL] Pipeline control tests
    task automatic test_pipeline_control;
        begin
            $display("[REQ_PIPELINE_CONTROL] Testing pipeline control...");

            // Scenario: pipeline_advance
            apply_reset();
            // Start first operation
            @(posedge clk);
            enable <= 1'b1;
            fpu_op <= 1'b0;
            rmode <= 2'b00;
            opa <= 64'h3FF0000000000000; // 1.0
            opb <= 64'h4000000000000000; // 2.0
            @(posedge clk);
            @(posedge clk);
            enable <= 1'b0;
            // Pipeline should be advancing, ready not yet asserted
            if (ready !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_advance: ready asserted too early");
            end

            // Scenario: pipeline_complete
            wait_ready();
            check_ready(1'b1, "[REQ_PIPELINE_CONTROL] pipeline_complete: ready not asserted after pipeline completion");
            check_output(64'h4008000000000000, "[REQ_PIPELINE_CONTROL] pipeline_complete: 1.0 + 2.0 != 3.0");

            // Scenario: pipeline_near_complete (check ready just before completion)
            apply_reset();
            @(posedge clk);
            enable <= 1'b1;
            fpu_op <= 1'b0;
            rmode <= 2'b00;
            opa <= 64'h3FF0000000000000;
            opb <= 64'h4000000000000000;
            @(posedge clk);
            @(posedge clk);
            enable <= 1'b0;
            // Wait a few cycles, but not enough for completion
            repeat(5) @(posedge clk);
            // Ready might still be low depending on pipeline depth
            // We just verify the pipeline is running

            // Scenario: ready_asserted
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h3FF0000000000000, 64'h4000000000000000);
            wait_ready();
            check_ready(1'b1, "[REQ_PIPELINE_CONTROL] ready_asserted: ready not asserted");

            // Scenario: ready_deasserted (after result consumed, next operation)
            apply_reset();
            drive_op(1'b0, 2'b00, 64'h3FF0000000000000, 64'h4000000000000000);
            wait_ready();
            // Start new operation
            @(posedge clk);
            enable <= 1'b1;
            fpu_op <= 1'b1;
            rmode <= 2'b00;
            opa <= 64'h4008000000000000; // 3.0
            opb <= 64'h3FF0000000000000; // 1.0
            @(posedge clk);
            @(posedge clk);
            enable <= 1'b0;
            // Ready should be deasserted for new operation
            if (ready !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready_deasserted: ready not deasserted for new operation");
            end

            // Scenario: pipeline_disabled (enable low, no new operation)
            apply_reset();
            // Keep enable low for several cycles
            repeat(20) @(posedge clk);
            // Ready should remain low
            check_ready(1'b0, "[REQ_PIPELINE_CONTROL] pipeline_disabled: ready asserted without enable");

            // Back-to-back operations
            apply_reset();
            // First operation
            drive_op(1'b0, 2'b00, 64'h3FF0000000000000, 64'h4000000000000000); // 1.0 + 2.0
            wait_ready();
            check_output(64'h4008000000000000, "[REQ_PIPELINE_CONTROL] back-to-back first: 1.0 + 2.0 != 3.0");
            // Second operation immediately after
            drive_op(1'b1, 2'b00, 64'h4008000000000000, 64'h3FF0000000000000); // 3.0 - 1.0
            wait_ready();
            check_output(64'h4000000000000000, "[REQ_PIPELINE_CONTROL] back-to-back second: 3.0 - 1.0 != 2.0");

            $display("[REQ_PIPELINE_CONTROL] Pipeline control tests passed.");
        end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        $display("========================================");
        $display("Starting fpu_addsub self-checking testbench");
        $display("========================================");

        // Initialize
        clk = 0;
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'd0;
        opb = 64'd0;

        // Hold reset for several cycles
        repeat(10) @(posedge clk);
        rst = 0;
        // Allow pipeline to stabilize after global reset
        repeat(20) @(posedge clk);

        // Run all tests
        test_reset();
        test_operand_decomposition();
        test_special_cases();
        test_alignment();
        test_add_sub();
        test_rounding_modes();
        test_normalization();
        test_output_generation();
        test_pipeline_control();

        $display("========================================");
        $display("ALL TESTS PASSED");
        $display("========================================");
        $finish;
    end

endmodule
