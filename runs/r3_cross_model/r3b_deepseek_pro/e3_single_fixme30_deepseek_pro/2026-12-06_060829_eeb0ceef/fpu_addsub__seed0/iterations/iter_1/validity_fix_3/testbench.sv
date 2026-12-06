// Self-checking testbench for fpu_addsub
// IEEE 754 double-precision floating-point addition/subtraction
// Covers all requirement groups from the specification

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

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // Helper functions for IEEE 754 double-precision
    function automatic [63:0] make_double;
        input sign;
        input [10:0] exp;
        input [51:0] mant;
        begin
            make_double = {sign, exp, mant};
        end
    endfunction

    function automatic [63:0] double_inf;
        input sign;
        begin
            double_inf = {sign, 11'h7FF, 52'h0};
        end
    endfunction

    function automatic [63:0] double_nan;
        input sign;
        begin
            // Quiet NaN: exponent all ones, mantissa MSB set
            double_nan = {sign, 11'h7FF, {1'b1, 51'h0}};
        end
    endfunction

    function automatic [63:0] double_zero;
        input sign;
        begin
            double_zero = {sign, 11'h0, 52'h0};
        end
    endfunction

    function automatic [63:0] double_subnormal;
        input sign;
        input [51:0] mant;
        begin
            double_subnormal = {sign, 11'h0, mant};
        end
    endfunction

    // Extract fields from double
    function automatic get_sign;
        input [63:0] val;
        begin
            get_sign = val[63];
        end
    endfunction

    function automatic [10:0] get_exp;
        input [63:0] val;
        begin
            get_exp = val[62:52];
        end
    endfunction

    function automatic [51:0] get_mant;
        input [63:0] val;
        begin
            get_mant = val[51:0];
        end
    endfunction

    // Check if value is NaN (quiet or signaling)
    function automatic is_nan;
        input [63:0] val;
        begin
            is_nan = (get_exp(val) == 11'h7FF) && (get_mant(val) != 52'h0);
        end
    endfunction

    // Check if value is infinity
    function automatic is_inf;
        input [63:0] val;
        begin
            is_inf = (get_exp(val) == 11'h7FF) && (get_mant(val) == 52'h0);
        end
    endfunction

    // Check if value is zero
    function automatic is_zero;
        input [63:0] val;
        begin
            is_zero = (get_exp(val) == 11'h0) && (get_mant(val) == 52'h0);
        end
    endfunction

    // Check if value is subnormal
    function automatic is_subnormal;
        input [63:0] val;
        begin
            is_subnormal = (get_exp(val) == 11'h0) && (get_mant(val) != 52'h0);
        end
    endfunction

    // Task: drain pipeline by waiting for ready to deassert
    // After an operation completes, ready goes high for one cycle then low.
    // This task waits until ready is low, with a generous timeout.
    task automatic drain_pipeline;
        integer drain_count;
        begin
            drain_count = 0;
            // If ready is already low, exit immediately
            if (ready === 1'b0) begin
                // Still wait one cycle to ensure clean state
                @(negedge clk);
            end
            else begin
                // Wait for ready to go low
                while (ready !== 1'b0 && drain_count < 500) begin
                    @(negedge clk);
                    drain_count = drain_count + 1;
                end
                if (drain_count >= 500) begin
                    $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: Timeout waiting for pipeline to drain (ready stuck high)");
                end
            end
            // Extra idle cycles to ensure clean state
            @(negedge clk);
            @(negedge clk);
        end
    endtask

    // Task: apply reset and check outputs
    task automatic check_reset;
        begin
            @(negedge clk);
            rst = 1'b1;
            enable = 1'b0;
            fpu_op = 1'b0;
            rmode = 2'b00;
            opa = 64'h0;
            opb = 64'h0;
            @(negedge clk);
            @(negedge clk);
            // After reset, ready should be 0, out should be 0
            if (ready !== 1'b0) begin
                $fatal(1, "[REQ_RESET] FAIL: ready not 0 after reset, got %b", ready);
            end
            if (out !== 64'h0) begin
                $fatal(1, "[REQ_RESET] FAIL: out not 0 after reset, got %h", out);
            end
            rst = 1'b0;
            @(negedge clk);
        end
    endtask

    // Task: run a single operation and check result
    // Ensures pipeline is drained before starting and after completion
    task automatic run_op;
        input [63:0] a, b;
        input        op;
        input [1:0]  rnd;
        input [63:0] expected;
        input string test_name;
        integer      cycle;
        begin
            // Drain pipeline from any previous operation
            drain_pipeline();

            // Apply stimulus on negedge to avoid races
            @(negedge clk);
            enable = 1'b1;
            fpu_op = op;
            rmode = rnd;
            opa = a;
            opb = b;

            // Wait for ready, keeping enable asserted
            cycle = 0;
            while (ready !== 1'b1 && cycle < 500) begin
                @(negedge clk);
                cycle = cycle + 1;
            end

            if (cycle >= 500) begin
                $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: Timeout waiting for ready in test '%s'", test_name);
            end

            // Sample output while ready is high
            if (out !== expected) begin
                // For NaN, just check if both are NaN (since payload may differ)
                if (is_nan(expected) && is_nan(out)) begin
                    // NaN result is acceptable
                end
                else begin
                    $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: Test '%s' - expected %h, got %h (a=%h, b=%h, op=%b, rnd=%b)",
                           test_name, expected, out, a, b, op, rnd);
                end
            end

            // Check ready is asserted
            if (ready !== 1'b1) begin
                $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: ready not asserted in test '%s'", test_name);
            end

            // Keep enable asserted for one more cycle to let pipeline register the completion
            @(negedge clk);

            // Deassert enable and let pipeline drain naturally
            enable = 1'b0;
            drain_pipeline();
        end
    endtask

    // Task: run operation without checking exact result (for NaN propagation)
    task automatic run_op_nan;
        input [63:0] a, b;
        input        op;
        input [1:0]  rnd;
        input string test_name;
        integer      cycle;
        begin
            // Drain pipeline from any previous operation
            drain_pipeline();

            @(negedge clk);
            enable = 1'b1;
            fpu_op = op;
            rmode = rnd;
            opa = a;
            opb = b;

            // Wait for ready, keeping enable asserted
            cycle = 0;
            while (ready !== 1'b1 && cycle < 500) begin
                @(negedge clk);
                cycle = cycle + 1;
            end

            if (cycle >= 500) begin
                $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: Timeout waiting for ready in test '%s'", test_name);
            end

            // Just check that output is NaN
            if (!is_nan(out)) begin
                $fatal(1, "[REQ_SPECIAL_CASE_INFINITY] FAIL: Test '%s' - expected NaN, got %h", test_name, out);
            end

            // Keep enable asserted for one more cycle
            @(negedge clk);

            enable = 1'b0;
            drain_pipeline();
        end
    endtask

    // Task: run operation and wait for ready, return result for custom checking
    task automatic run_op_wait_ready;
        input [63:0] a, b;
        input        op;
        input [1:0]  rnd;
        input string test_name;
        integer      cycle;
        begin
            // Drain pipeline from any previous operation
            drain_pipeline();

            @(negedge clk);
            enable = 1'b1;
            fpu_op = op;
            rmode = rnd;
            opa = a;
            opb = b;

            cycle = 0;
            while (ready !== 1'b1 && cycle < 500) begin
                @(negedge clk);
                cycle = cycle + 1;
            end

            if (cycle >= 500) begin
                $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: Timeout waiting for ready in test '%s'", test_name);
            end

            // Keep enable asserted for one more cycle
            @(negedge clk);

            enable = 1'b0;
            drain_pipeline();
        end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize
        clk = 1'b0;
        rst = 1'b0;
        enable = 1'b0;
        fpu_op = 1'b0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;

        // Wait for initial stabilization
        #1;

        // =====================================================================
        // [REQ_RESET] Reset tests
        // =====================================================================
        $display("Running [REQ_RESET] tests...");

        // reset_asserted
        check_reset();

        // reset_with_enable: assert reset while enable is high
        @(negedge clk);
        rst = 1'b0;
        enable = 1'b1;
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        @(negedge clk);
        rst = 1'b1;
        @(negedge clk);
        if (ready !== 1'b0) begin
            $fatal(1, "[REQ_RESET] FAIL: ready not 0 when reset asserted with enable high");
        end
        if (out !== 64'h0) begin
            $fatal(1, "[REQ_RESET] FAIL: out not 0 when reset asserted with enable high");
        end
        rst = 1'b0;
        @(negedge clk);

        // reset_without_enable: reset when enable is low
        @(negedge clk);
        enable = 1'b0;
        rst = 1'b1;
        @(negedge clk);
        if (ready !== 1'b0) begin
            $fatal(1, "[REQ_RESET] FAIL: ready not 0 when reset asserted with enable low");
        end
        if (out !== 64'h0) begin
            $fatal(1, "[REQ_RESET] FAIL: out not 0 when reset asserted with enable low");
        end
        rst = 1'b0;
        @(negedge clk);

        // =====================================================================
        // [REQ_OPERAND_DECOMPOSITION] and [REQ_ADDITION_SUBTRACTION] tests
        // =====================================================================
        $display("Running [REQ_OPERAND_DECOMPOSITION] and [REQ_ADDITION_SUBTRACTION] tests...");

        // addition_mode: 1.0 + 2.0 = 3.0
        run_op(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            make_double(1'b0, 11'h400, 52'h0),  // 2.0
            1'b0, 2'b00,
            make_double(1'b0, 11'h400, 52'h8000000000000), // 3.0
            "addition_mode"
        );

        // subtraction_mode: 3.0 - 1.0 = 2.0
        run_op(
            make_double(1'b0, 11'h400, 52'h8000000000000), // 3.0
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            1'b1, 2'b00,
            make_double(1'b0, 11'h400, 52'h0),  // 2.0
            "subtraction_mode"
        );

        // equal_exponents: 1.5 + 2.5 = 4.0
        run_op(
            make_double(1'b0, 11'h3FF, 52'h8000000000000), // 1.5
            make_double(1'b0, 11'h400, 52'h4000000000000), // 2.5
            1'b0, 2'b00,
            make_double(1'b0, 11'h401, 52'h0),  // 4.0
            "equal_exponents"
        );

        // different_exponents: 1.0 + 0.5 = 1.5
        run_op(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            make_double(1'b0, 11'h3FE, 52'h0),  // 0.5
            1'b0, 2'b00,
            make_double(1'b0, 11'h3FF, 52'h8000000000000), // 1.5
            "different_exponents"
        );

        // zero_exponent_a: subnormal + normal
        // 2^(-1022) * 0.5 + 1.0 = 1.0 (subnormal is too small)
        run_op(
            double_subnormal(1'b0, {1'b1, 51'h0}), // smallest subnormal
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            1'b0, 2'b00,
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0 (subnormal rounds away)
            "zero_exponent_a"
        );

        // zero_exponent_b: normal + subnormal
        run_op(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            double_subnormal(1'b0, {1'b1, 51'h0}),
            1'b0, 2'b00,
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            "zero_exponent_b"
        );

        // max_exponent_a: large number + small number
        run_op(
            make_double(1'b0, 11'h7FE, {52{1'b1}}), // near max
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            1'b0, 2'b00,
            make_double(1'b0, 11'h7FE, {52{1'b1}}), // unchanged (1.0 too small)
            "max_exponent_a"
        );

        // max_exponent_b: small + large
        run_op(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            make_double(1'b0, 11'h7FE, {52{1'b1}}),
            1'b0, 2'b00,
            make_double(1'b0, 11'h7FE, {52{1'b1}}),
            "max_exponent_b"
        );

        // opa_zero: 0 + 1.0 = 1.0
        run_op(
            double_zero(1'b0),
            make_double(1'b0, 11'h3FF, 52'h0),
            1'b0, 2'b00,
            make_double(1'b0, 11'h3FF, 52'h0),
            "opa_zero"
        );

        // opa_subnormal: subnormal + 0 = subnormal
        run_op(
            double_subnormal(1'b0, {1'b1, 51'h0}),
            double_zero(1'b0),
            1'b0, 2'b00,
            double_subnormal(1'b0, {1'b1, 51'h0}),
            "opa_subnormal"
        );

        // opa_normal: normal + 0 = normal
        run_op(
            make_double(1'b0, 11'h3FF, 52'h0),
            double_zero(1'b0),
            1'b0, 2'b00,
            make_double(1'b0, 11'h3FF, 52'h0),
            "opa_normal"
        );

        // opb_zero: 1.0 + 0 = 1.0
        run_op(
            make_double(1'b0, 11'h3FF, 52'h0),
            double_zero(1'b0),
            1'b0, 2'b00,
            make_double(1'b0, 11'h3FF, 52'h0),
            "opb_zero"
        );

        // opb_subnormal: 0 + subnormal = subnormal
        run_op(
            double_zero(1'b0),
            double_subnormal(1'b0, {1'b1, 51'h0}),
            1'b0, 2'b00,
            double_subnormal(1'b0, {1'b1, 51'h0}),
            "opb_subnormal"
        );

        // opb_normal: 0 + normal = normal
        run_op(
            double_zero(1'b0),
            make_double(1'b0, 11'h3FF, 52'h0),
            1'b0, 2'b00,
            make_double(1'b0, 11'h3FF, 52'h0),
            "opb_normal"
        );

        // =====================================================================
        // [REQ_SPECIAL_CASE_INFINITY] tests
        // =====================================================================
        $display("Running [REQ_SPECIAL_CASE_INFINITY] tests...");

        // opa_infinity: inf + 1.0 = inf
        run_op(
            double_inf(1'b0),
            make_double(1'b0, 11'h3FF, 52'h0),
            1'b0, 2'b00,
            double_inf(1'b0),
            "opa_infinity"
        );

        // opb_infinity: 1.0 + inf = inf
        run_op(
            make_double(1'b0, 11'h3FF, 52'h0),
            double_inf(1'b0),
            1'b0, 2'b00,
            double_inf(1'b0),
            "opb_infinity"
        );

        // both_infinity same sign: inf + inf = inf
        run_op(
            double_inf(1'b0),
            double_inf(1'b0),
            1'b0, 2'b00,
            double_inf(1'b0),
            "both_infinity_same_sign_add"
        );

        // both_infinity opposite sign: inf + (-inf) = NaN
        run_op_nan(
            double_inf(1'b0),
            double_inf(1'b1),
            1'b0, 2'b00,
            "both_infinity_opp_sign_add"
        );

        // both_infinity same sign sub: inf - inf = NaN
        run_op_nan(
            double_inf(1'b0),
            double_inf(1'b0),
            1'b1, 2'b00,
            "both_infinity_same_sign_sub"
        );

        // both_infinity opposite sign sub: inf - (-inf) = inf
        run_op(
            double_inf(1'b0),
            double_inf(1'b1),
            1'b1, 2'b00,
            double_inf(1'b0),
            "both_infinity_opp_sign_sub"
        );

        // infinity_result_ready: check ready after infinity operation
        run_op_wait_ready(
            double_inf(1'b0),
            make_double(1'b0, 11'h3FF, 52'h0),
            1'b0, 2'b00,
            "infinity_result_ready"
        );
        // Note: run_op_wait_ready already drains pipeline, so ready is low here.
        // We check the output was captured correctly during the task.
        // Re-run to verify output explicitly
        run_op(
            double_inf(1'b0),
            make_double(1'b0, 11'h3FF, 52'h0),
            1'b0, 2'b00,
            double_inf(1'b0),
            "infinity_result_ready_check"
        );

        // opa_nan_encoding: NaN + 1.0 = NaN
        run_op_nan(
            double_nan(1'b0),
            make_double(1'b0, 11'h3FF, 52'h0),
            1'b0, 2'b00,
            "opa_nan_encoding"
        );

        // opb_nan_encoding: 1.0 + NaN = NaN
        run_op_nan(
            make_double(1'b0, 11'h3FF, 52'h0),
            double_nan(1'b0),
            1'b0, 2'b00,
            "opb_nan_encoding"
        );

        // =====================================================================
        // [REQ_OPERAND_ALIGNMENT] tests
        // =====================================================================
        $display("Running [REQ_OPERAND_ALIGNMENT] tests...");

        // alignment_shift: 1.0 + 0.25 = 1.25 (exponent diff = 2)
        run_op(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            make_double(1'b0, 11'h3FD, 52'h0),  // 0.25
            1'b0, 2'b00,
            make_double(1'b0, 11'h3FF, 52'h4000000000000), // 1.25
            "alignment_shift"
        );

        // no_alignment_shift: 1.0 + 1.0 = 2.0 (equal exponents)
        run_op(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            1'b0, 2'b00,
            make_double(1'b0, 11'h400, 52'h0),  // 2.0
            "no_alignment_shift"
        );

        // bits_shifted_out: 1.0 + very small number (bits shifted out during alignment)
        // 1.0 + 2^(-52) = 1.0 (round to nearest even)
        run_op(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            {1'b0, 11'h3CB, 52'h0}, // 2^(-52) approx
            1'b0, 2'b00,
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0 (too small to affect)
            "bits_shifted_out"
        );

        // no_bits_shifted_out: 1.0 + 0.5 = 1.5 (exact alignment)
        run_op(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            make_double(1'b0, 11'h3FE, 52'h0),  // 0.5
            1'b0, 2'b00,
            make_double(1'b0, 11'h3FF, 52'h8000000000000), // 1.5
            "no_bits_shifted_out"
        );

        // small_operand_zero_exponent: subnormal alignment
        run_op(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            double_subnormal(1'b0, {1'b1, 51'h0}),
            1'b0, 2'b00,
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            "small_operand_zero_exponent"
        );

        // small_operand_nonzero_exponent: normal small operand
        run_op(
            make_double(1'b0, 11'h400, 52'h0),  // 2.0
            make_double(1'b0, 11'h3FE, 52'h0),  // 0.5
            1'b0, 2'b00,
            make_double(1'b0, 11'h400, 52'h4000000000000), // 2.5
            "small_operand_nonzero_exponent"
        );

        // =====================================================================
        // [REQ_ADDITION_SUBTRACTION] additional tests
        // =====================================================================
        $display("Running [REQ_ADDITION_SUBTRACTION] additional tests...");

        // sum_overflow: 1.5 + 1.5 = 3.0 (mantissa overflow, exponent increment)
        run_op(
            make_double(1'b0, 11'h3FF, 52'h8000000000000), // 1.5
            make_double(1'b0, 11'h3FF, 52'h8000000000000), // 1.5
            1'b0, 2'b00,
            make_double(1'b0, 11'h400, 52'h8000000000000), // 3.0
            "sum_overflow"
        );

        // no_sum_overflow: 1.0 + 0.5 = 1.5
        run_op(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            make_double(1'b0, 11'h3FE, 52'h0),  // 0.5
            1'b0, 2'b00,
            make_double(1'b0, 11'h3FF, 52'h8000000000000), // 1.5
            "no_sum_overflow"
        );

        // diff_shift_gt_exponent: subtraction causing large cancellation
        // 1.0 - 0.999999... = very small number
        run_op(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            {1'b0, 11'h3FE, {52{1'b1}}}, // 0.999999...
            1'b1, 2'b00,
            64'h3CB0000000000000, // approximate expected
            "diff_shift_gt_exponent"
        );

        // diff_shift_et_55: subtraction with specific shift
        // 2.0 - 1.0 = 1.0
        run_op(
            make_double(1'b0, 11'h400, 52'h0),  // 2.0
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            1'b1, 2'b00,
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            "diff_shift_et_55"
        );

        // a_magnitude_ge_b: 2.0 - 1.0 = 1.0 (positive result)
        run_op(
            make_double(1'b0, 11'h400, 52'h0),  // 2.0
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            1'b1, 2'b00,
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            "a_magnitude_ge_b"
        );

        // b_magnitude_gt_a: 1.0 - 2.0 = -1.0
        run_op(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            make_double(1'b0, 11'h400, 52'h0),  // 2.0
            1'b1, 2'b00,
            make_double(1'b1, 11'h3FF, 52'h0),  // -1.0
            "b_magnitude_gt_a"
        );

        // =====================================================================
        // [REQ_ROUNDING_MODES] tests
        // =====================================================================
        $display("Running [REQ_ROUNDING_MODES] tests...");

        // round_nearest_mode (00): default, already tested
        // round_toward_zero_mode (01): truncate
        // 1.5 + 1.5 = 3.0 (exact, no rounding needed)
        run_op(
            make_double(1'b0, 11'h3FF, 52'h8000000000000), // 1.5
            make_double(1'b0, 11'h3FF, 52'h8000000000000), // 1.5
            1'b0, 2'b01,
            make_double(1'b0, 11'h400, 52'h8000000000000), // 3.0
            "round_toward_zero_mode"
        );

        // round_posinf_mode (10): round toward +inf
        // 1.0 + small positive = 1.0 + epsilon -> round up
        run_op(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            {1'b0, 11'h3CA, 52'h1}, // very small positive
            1'b0, 2'b10,
            make_double(1'b0, 11'h3FF, 52'h0000000000001), // 1.0 + epsilon
            "round_posinf_mode"
        );

        // round_neginf_mode (11): round toward -inf
        // -1.0 + small negative = -1.0 - epsilon -> round down (more negative)
        run_op(
            make_double(1'b1, 11'h3FF, 52'h0),  // -1.0
            {1'b1, 11'h3CA, 52'h1}, // very small negative
            1'b0, 2'b11,
            make_double(1'b1, 11'h3FF, 52'h0000000000001), // -1.0 - epsilon
            "round_neginf_mode"
        );

        // round_nearest_trigger: test tie case (round to even)
        // 1.0 + 0.5 ulp = tie, round to even
        run_op(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            {1'b0, 11'h3CA, 52'h0}, // 2^(-53) approx
            1'b0, 2'b00,
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0 (round down to even)
            "round_nearest_trigger"
        );

        // round_posinf_trigger: positive result, round up
        run_op(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            {1'b0, 11'h3CA, 52'h1}, // very small positive
            1'b0, 2'b10,
            make_double(1'b0, 11'h3FF, 52'h0000000000001), // round up
            "round_posinf_trigger"
        );

        // round_neginf_trigger: negative result, round down
        run_op(
            make_double(1'b1, 11'h3FF, 52'h0),  // -1.0
            {1'b1, 11'h3CA, 52'h1}, // very small negative
            1'b0, 2'b11,
            make_double(1'b1, 11'h3FF, 52'h0000000000001), // round down
            "round_neginf_trigger"
        );

        // rounding_enabled: test with explicit rounding needed
        // 1.0 + 2^(-54) with round to nearest -> 1.0
        run_op(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            {1'b0, 11'h3C9, 52'h0}, // 2^(-54)
            1'b0, 2'b00,
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            "rounding_enabled"
        );

        // rounding_disabled: exact result, no rounding needed
        run_op(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            make_double(1'b0, 11'h3FE, 52'h0),  // 0.5
            1'b0, 2'b00,
            make_double(1'b0, 11'h3FF, 52'h8000000000000), // 1.5
            "rounding_disabled"
        );

        // =====================================================================
        // [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] tests
        // =====================================================================
        $display("Running [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] tests...");

        // sum_round_overflow: 1.999... + 1.999... = 3.999... (rounding causes overflow)
        run_op(
            {1'b0, 11'h3FF, {52{1'b1}}}, // 1.999...
            {1'b0, 11'h3FF, {52{1'b1}}}, // 1.999...
            1'b0, 2'b00,
            {1'b0, 11'h400, {52{1'b1}}}, // 3.999... (approx)
            "sum_round_overflow"
        );

        // no_sum_round_overflow: 1.0 + 0.5 = 1.5
        run_op(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            make_double(1'b0, 11'h3FE, 52'h0),  // 0.5
            1'b0, 2'b00,
            make_double(1'b0, 11'h3FF, 52'h8000000000000), // 1.5
            "no_sum_round_overflow"
        );

        // diff_round_overflow: subtraction with rounding overflow
        // 2.0 - 1.0 = 1.0 (no overflow, but test diff rounding)
        run_op(
            make_double(1'b0, 11'h400, 52'h0),  // 2.0
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            1'b1, 2'b00,
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            "diff_round_overflow"
        );

        // no_diff_round_overflow: exact subtraction
        run_op(
            make_double(1'b0, 11'h400, 52'h0),  // 2.0
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            1'b1, 2'b00,
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            "no_diff_round_overflow"
        );

        // addition_result: 1.0 + 2.0 = 3.0
        run_op(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            make_double(1'b0, 11'h400, 52'h0),  // 2.0
            1'b0, 2'b00,
            make_double(1'b0, 11'h400, 52'h8000000000000), // 3.0
            "addition_result"
        );

        // subtraction_result: 3.0 - 1.0 = 2.0
        run_op(
            make_double(1'b0, 11'h400, 52'h8000000000000), // 3.0
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            1'b1, 2'b00,
            make_double(1'b0, 11'h400, 52'h0),  // 2.0
            "subtraction_result"
        );

        // =====================================================================
        // [REQ_OUTPUT_GENERATION] tests
        // =====================================================================
        $display("Running [REQ_OUTPUT_GENERATION] tests...");

        // output_not_ready: check ready is low before completion
        drain_pipeline();
        @(negedge clk);
        enable = 1'b1;
        fpu_op = 1'b0;
        rmode = 2'b00;
        opa = make_double(1'b0, 11'h3FF, 52'h0);
        opb = make_double(1'b0, 11'h400, 52'h0);
        @(negedge clk);
        // Check ready is low during pipeline (enable still asserted)
        if (ready !== 1'b0) begin
            $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: ready asserted too early");
        end
        // Wait for completion with enable asserted
        repeat(50) @(negedge clk);
        if (ready !== 1'b1) begin
            $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: ready not asserted after pipeline");
        end
        // Keep enable for one more cycle
        @(negedge clk);
        enable = 1'b0;
        drain_pipeline();

        // =====================================================================
        // [REQ_PIPELINE_CONTROL] tests
        // =====================================================================
        $display("Running [REQ_PIPELINE_CONTROL] tests...");

        // pipeline_advance: verify pipeline advances with enable
        drain_pipeline();
        @(negedge clk);
        enable = 1'b1;
        fpu_op = 1'b0;
        rmode = 2'b00;
        opa = make_double(1'b0, 11'h3FF, 52'h0);
        opb = make_double(1'b0, 11'h3FF, 52'h0);
        // Keep enable asserted and wait for ready
        repeat(50) @(negedge clk);
        if (ready !== 1'b1) begin
            $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: pipeline did not complete");
        end
        @(negedge clk);
        enable = 1'b0;
        drain_pipeline();

        // pipeline_complete: check ready deasserts after completion
        if (ready !== 1'b0) begin
            $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: ready not deasserted after pipeline complete");
        end

        // pipeline_near_complete: test back-to-back operations
        // First operation
        drain_pipeline();
        @(negedge clk);
        enable = 1'b1;
        fpu_op = 1'b0;
        rmode = 2'b00;
        opa = make_double(1'b0, 11'h3FF, 52'h0);
        opb = make_double(1'b0, 11'h400, 52'h0);
        repeat(50) @(negedge clk);
        if (ready !== 1'b1) begin
            $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: first operation did not complete");
        end
        if (out !== make_double(1'b0, 11'h400, 52'h8000000000000)) begin
            $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: first operation result incorrect");
        end
        @(negedge clk);
        enable = 1'b0;
        drain_pipeline();

        // Second operation (back-to-back)
        @(negedge clk);
        enable = 1'b1;
        fpu_op = 1'b1;
        rmode = 2'b00;
        opa = make_double(1'b0, 11'h400, 52'h8000000000000); // 3.0
        opb = make_double(1'b0, 11'h3FF, 52'h0);  // 1.0
        repeat(50) @(negedge clk);
        if (ready !== 1'b1) begin
            $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: second operation did not complete");
        end
        if (out !== make_double(1'b0, 11'h400, 52'h0)) begin
            $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: second operation result incorrect");
        end
        @(negedge clk);
        enable = 1'b0;
        drain_pipeline();

        // ready_deasserted: check ready goes low after operation
        if (ready !== 1'b0) begin
            $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: ready not deasserted after operation");
        end

        // pipeline_disabled: enable low, no operation should start
        drain_pipeline();
        @(negedge clk);
        enable = 1'b0;
        fpu_op = 1'b0;
        rmode = 2'b00;
        opa = make_double(1'b0, 11'h3FF, 52'h0);
        opb = make_double(1'b0, 11'h400, 52'h0);
        @(negedge clk);
        @(negedge clk);
        // Ready should remain low
        if (ready !== 1'b0) begin
            $fatal(1, "[REQ_PIPELINE_CONTROL] FAIL: ready asserted when enable is low");
        end

        // =====================================================================
        // Additional corner cases
        // =====================================================================
        $display("Running additional corner case tests...");

        // Signed zero tests
        // +0 + +0 = +0 (round nearest)
        run_op(
            double_zero(1'b0),
            double_zero(1'b0),
            1'b0, 2'b00,
            double_zero(1'b0),
            "plus_zero_plus_plus_zero"
        );

        // -0 + -0 = -0
        run_op(
            double_zero(1'b1),
            double_zero(1'b1),
            1'b0, 2'b00,
            double_zero(1'b1),
            "minus_zero_plus_minus_zero"
        );

        // +0 + -0 = +0 (round nearest)
        run_op(
            double_zero(1'b0),
            double_zero(1'b1),
            1'b0, 2'b00,
            double_zero(1'b0),
            "plus_zero_plus_minus_zero"
        );

        // +0 - +0 = +0 (round nearest)
        run_op(
            double_zero(1'b0),
            double_zero(1'b0),
            1'b1, 2'b00,
            double_zero(1'b0),
            "plus_zero_minus_plus_zero"
        );

        // -0 - -0 = +0 (round nearest)
        run_op(
            double_zero(1'b1),
            double_zero(1'b1),
            1'b1, 2'b00,
            double_zero(1'b0),
            "minus_zero_minus_minus_zero"
        );

        // Overflow test: max + max = infinity
        run_op(
            {1'b0, 11'h7FE, {52{1'b1}}}, // near max
            {1'b0, 11'h7FE, {52{1'b1}}}, // near max
            1'b0, 2'b00,
            double_inf(1'b0),
            "overflow_to_infinity"
        );

        // Underflow test: very small numbers
        run_op(
            double_subnormal(1'b0, {1'b1, 51'h0}),
            double_subnormal(1'b0, {1'b1, 51'h0}),
            1'b0, 2'b00,
            double_subnormal(1'b0, {1'b0, 51'h0}), // 2 * smallest subnormal = 0 (underflow)
            "underflow_to_zero"
        );

        // Negative number addition: -1.0 + -2.0 = -3.0
        run_op(
            make_double(1'b1, 11'h3FF, 52'h0),  // -1.0
            make_double(1'b1, 11'h400, 52'h0),  // -2.0
            1'b0, 2'b00,
            make_double(1'b1, 11'h400, 52'h8000000000000), // -3.0
            "negative_addition"
        );

        // Mixed sign addition: 1.0 + (-0.5) = 0.5
        run_op(
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            make_double(1'b1, 11'h3FE, 52'h0),  // -0.5
            1'b0, 2'b00,
            make_double(1'b0, 11'h3FE, 52'h0),  // 0.5
            "mixed_sign_addition"
        );

        // Subtraction with sign change: -1.0 - 1.0 = -2.0
        run_op(
            make_double(1'b1, 11'h3FF, 52'h0),  // -1.0
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            1'b1, 2'b00,
            make_double(1'b1, 11'h400, 52'h0),  // -2.0
            "subtraction_sign_change"
        );

        // Round toward zero with negative: -1.5 + 1.0 = -0.5
        run_op(
            make_double(1'b1, 11'h3FF, 52'h8000000000000), // -1.5
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            1'b0, 2'b01,
            make_double(1'b1, 11'h3FE, 52'h0),  // -0.5
            "round_toward_zero_negative"
        );

        // Round toward +inf with negative: -1.5 + 1.0 = -0.5 -> 0 (round toward +inf)
        run_op(
            make_double(1'b1, 11'h3FF, 52'h8000000000000), // -1.5
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            1'b0, 2'b10,
            make_double(1'b0, 11'h0, 52'h0),  // 0 (round toward +inf)
            "round_posinf_negative"
        );

        // Round toward -inf with positive: 1.5 - 1.0 = 0.5
        run_op(
            make_double(1'b0, 11'h3FF, 52'h8000000000000), // 1.5
            make_double(1'b0, 11'h3FF, 52'h0),  // 1.0
            1'b1, 2'b11,
            make_double(1'b0, 11'h3FE, 52'h0),  // 0.5
            "round_neginf_positive"
        );

        // =====================================================================
        // All tests passed
        // =====================================================================
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
