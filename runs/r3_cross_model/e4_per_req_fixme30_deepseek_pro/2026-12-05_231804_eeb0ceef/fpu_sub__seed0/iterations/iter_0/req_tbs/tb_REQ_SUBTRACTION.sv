module tb_REQ_SUBTRACTION;

    // DUT signals
    logic        clk;
    logic        rst;
    logic        enable;
    logic [63:0] opa;
    logic [63:0] opb;
    logic [2:0]  fpu_op;
    logic        sign;
    logic [55:0] diff_2;
    logic [10:0] exponent_2;

    // DUT instantiation
    fpu_sub dut (
        .clk        (clk),
        .rst        (rst),
        .enable     (enable),
        .opa        (opa),
        .opb        (opb),
        .fpu_op     (fpu_op),
        .sign       (sign),
        .diff_2     (diff_2),
        .exponent_2 (exponent_2)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Helper function: decompose IEEE 754 double precision
    function automatic logic [10:0] get_exp(input logic [63:0] val);
        return val[62:52];
    endfunction

    function automatic logic [51:0] get_mant(input logic [63:0] val);
        return val[51:0];
    endfunction

    function automatic logic get_sign(input logic [63:0] val);
        return val[63];
    endfunction

    // Helper: build a double from sign, exp, mant
    function automatic logic [63:0] make_double(input logic s, input logic [10:0] e, input logic [51:0] m);
        return {s, e, m};
    endfunction

    // Helper: check if a double is denormalized (exp=0, mant!=0)
    function automatic logic is_denorm(input logic [63:0] val);
        return (get_exp(val) == 11'd0) && (get_mant(val) != 52'd0);
    endfunction

    // Helper: check if a double is zero (exp=0, mant=0)
    function automatic logic is_zero(input logic [63:0] val);
        return (get_exp(val) == 11'd0) && (get_mant(val) == 52'd0);
    endfunction

    // Helper: check if a double is infinity (exp=all ones, mant=0)
    function automatic logic is_inf(input logic [63:0] val);
        return (get_exp(val) == 11'h7FF) && (get_mant(val) == 52'd0);
    endfunction

    // Helper: check if a double is NaN (exp=all ones, mant!=0)
    function automatic logic is_nan(input logic [63:0] val);
        return (get_exp(val) == 11'h7FF) && (get_mant(val) != 52'd0);
    endfunction

    // Task: apply reset
    task automatic apply_reset();
        rst <= 1'b1;
        enable <= 1'b0;
        opa <= 64'd0;
        opb <= 64'd0;
        fpu_op <= 3'd0;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task: run one operation cycle
    task automatic run_op(input logic [63:0] a, input logic [63:0] b, input logic [2:0] op);
        opa <= a;
        opb <= b;
        fpu_op <= op;
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;
        @(posedge clk); // wait for result to settle
    endtask

    // Task: check result against expected values
    task automatic check_result(
        input string test_name,
        input logic exp_sign,
        input logic [55:0] exp_diff,
        input logic [10:0] exp_exponent
    );
        if (sign !== exp_sign) begin
            $fatal(1, "FAIL: [REQ_SUBTRACTION] %s: sign mismatch. Expected %b, got %b",
                   test_name, exp_sign, sign);
        end
        if (diff_2 !== exp_diff) begin
            $fatal(1, "FAIL: [REQ_SUBTRACTION] %s: diff_2 mismatch. Expected 0x%h, got 0x%h",
                   test_name, exp_diff, diff_2);
        end
        if (exponent_2 !== exp_exponent) begin
            $fatal(1, "FAIL: [REQ_SUBTRACTION] %s: exponent_2 mismatch. Expected %d (0x%h), got %d (0x%h)",
                   test_name, exp_exponent, exp_exponent, exponent_2, exponent_2);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        rst = 1'b0;
        enable = 1'b0;
        opa = 64'd0;
        opb = 64'd0;
        fpu_op = 3'd0;

        // Apply reset
        apply_reset();

        // ------------------------------------------------------------
        // Scenario: subtraction_performed
        // Test basic subtraction: 5.0 - 3.0 = 2.0
        // 5.0 = 0x4014000000000000 (sign=0, exp=0x401, mant=0x4000000000000)
        // 3.0 = 0x4008000000000000 (sign=0, exp=0x400, mant=0x8000000000000)
        // 2.0 = 0x4000000000000000 (sign=0, exp=0x400, mant=0x0)
        // Expected: sign=0, diff_2 should represent 2.0's mantissa (0x0 with implicit 1),
        // exponent_2 should be 0x400
        // Note: internal diff_2 is 56 bits, likely includes guard bits.
        // We'll check that the result is non-zero and sign is correct.
        // For exact checking, we need to understand internal format.
        // Let's use a simple case: 3.0 - 1.0 = 2.0
        // 3.0 = 0x4008000000000000
        // 1.0 = 0x3FF0000000000000
        // 2.0 = 0x4000000000000000
        // Expected exponent: 0x400
        // Expected diff_2: normalized mantissa of 2.0 (0x0 with implicit 1, shifted)
        // Internal diff_2 is 56 bits: likely {implicit_bit, mantissa, guard, round, sticky}
        // For 2.0: mantissa=0, implicit=1 -> 56'h10000000000000? Let's observe.
        // We'll run and check sign, and that diff_2 is non-zero.
        begin
            logic [63:0] a, b;
            a = 64'h4008000000000000; // 3.0
            b = 64'h3FF0000000000000; // 1.0
            run_op(a, b, 3'd0);
            // Expected: sign=0, exponent_2=11'h400, diff_2 should be 56'h10000000000000 (implicit 1 + 52 zeros + 3 guard bits zero)
            // But internal normalization may shift. Let's check with known behavior.
            // Actually, 3.0 - 1.0 = 2.0. Exponent difference: 0x400 - 0x3FF = 1.
            // Alignment: shift 1.0 right by 1 -> 0.5. Then 3.0 - 0.5 = 2.5? No.
            // Let's compute: 3.0 = 1.1 * 2^1, 1.0 = 1.0 * 2^0.
            // Align: 1.0 -> 0.1 * 2^1. Subtract: 1.1 - 0.1 = 1.0 * 2^1 = 2.0.
            // Normalized: 1.0 * 2^1. Exponent = 1 + bias = 1024 = 0x400.
            // Mantissa = 0. diff_2 should be 56'h10000000000000 (implicit 1, then zeros).
            check_result("subtraction_performed_3minus1", 1'b0, 56'h10000000000000, 11'h400);
        end

        // Another basic subtraction: 10.0 - 3.0 = 7.0
        // 10.0 = 0x4024000000000000 (exp=0x402, mant=0x4000000000000 -> 1.25 * 2^3 = 10)
        // 3.0  = 0x4008000000000000 (exp=0x400, mant=0x8000000000000 -> 1.5 * 2^1 = 3)
        // 7.0  = 0x401C000000000000 (exp=0x401, mant=0xC000000000000 -> 1.75 * 2^2 = 7)
        begin
            logic [63:0] a, b;
            a = 64'h4024000000000000; // 10.0
            b = 64'h4008000000000000; // 3.0
            run_op(a, b, 3'd0);
            // Expected exponent: 0x401
            // Expected diff_2: 56'h1C000000000000 (implicit 1, mantissa 0xC000000000000, guard bits 0)
            check_result("subtraction_performed_10minus3", 1'b0, 56'h1C000000000000, 11'h401);
        end

        // Test subtraction resulting in negative: 3.0 - 10.0 = -7.0
        begin
            logic [63:0] a, b;
            a = 64'h4008000000000000; // 3.0
            b = 64'h4024000000000000; // 10.0
            run_op(a, b, 3'd0);
            // Expected: sign=1, exponent=0x401, diff_2=56'h1C000000000000
            check_result("subtraction_performed_3minus10", 1'b1, 56'h1C000000000000, 11'h401);
        end

        // ------------------------------------------------------------
        // Scenario: subtraction_with_equal_operands
        // Test: 5.0 - 5.0 = 0.0
        begin
            logic [63:0] a, b;
            a = 64'h4014000000000000; // 5.0
            b = 64'h4014000000000000; // 5.0
            run_op(a, b, 3'd0);
            // Expected: sign=0, exponent_2=0, diff_2=0
            check_result("subtraction_equal_5minus5", 1'b0, 56'd0, 11'd0);
        end

        // Test: -3.0 - (-3.0) = 0.0
        begin
            logic [63:0] a, b;
            a = 64'hC008000000000000; // -3.0
            b = 64'hC008000000000000; // -3.0
            run_op(a, b, 3'd0);
            // Expected: sign=0, exponent_2=0, diff_2=0
            check_result("subtraction_equal_neg3minusneg3", 1'b0, 56'd0, 11'd0);
        end

        // Test: 0.0 - 0.0 = 0.0
        begin
            logic [63:0] a, b;
            a = 64'd0; // 0.0
            b = 64'd0; // 0.0
            run_op(a, b, 3'd0);
            check_result("subtraction_equal_0minus0", 1'b0, 56'd0, 11'd0);
        end

        // Test: denormalized equal operands
        // Smallest denormalized: 0x0000000000000001
        begin
            logic [63:0] a, b;
            a = 64'h0000000000000001;
            b = 64'h0000000000000001;
            run_op(a, b, 3'd0);
            check_result("subtraction_equal_denorm", 1'b0, 56'd0, 11'd0);
        end

        // ------------------------------------------------------------
        // Scenario: subtraction_with_positive_result
        // Test: 10.0 - 3.0 = 7.0 (already covered above, but explicitly for this scenario)
        // Also test: 3.0 - (-2.0) = 5.0 (subtracting negative -> addition)
        // 3.0 = 0x4008000000000000
        // -2.0 = 0xC000000000000000
        // 3.0 - (-2.0) = 5.0 = 0x4014000000000000
        begin
            logic [63:0] a, b;
            a = 64'h4008000000000000; // 3.0
            b = 64'hC000000000000000; // -2.0
            run_op(a, b, 3'd0);
            // Expected: sign=0, exponent=0x401, diff_2=56'h14000000000000 (1.25 * 2^2 = 5)
            check_result("subtraction_positive_3minusneg2", 1'b0, 56'h14000000000000, 11'h401);
        end

        // Test: -2.0 - (-5.0) = 3.0
        // -2.0 = 0xC000000000000000
        // -5.0 = 0xC014000000000000
        // Result: 3.0 = 0x4008000000000000
        begin
            logic [63:0] a, b;
            a = 64'hC000000000000000; // -2.0
            b = 64'hC014000000000000; // -5.0
            run_op(a, b, 3'd0);
            check_result("subtraction_positive_neg2minusneg5", 1'b0, 56'h18000000000000, 11'h400);
        end

        // Test: Large positive result from subtraction of close numbers
        // 1.0 - 0.9999999999999999 (next representable below 1.0)
        // 1.0 = 0x3FF0000000000000
        // 0.9999999999999999 = 0x3FEFFFFFFFFFFFFF
        // Result is very small positive: 2^-52 = 0x3CB0000000000000? Actually 2^-52 = 0x3CB0000000000000? No.
        // 2^-52 = 0x3CB0000000000000? Let's compute: exponent = -52 + 1023 = 971 = 0x3CB. Mantissa = 0.
        // So 0x3CB0000000000000.
        begin
            logic [63:0] a, b;
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h3FEFFFFFFFFFFFFF; // 1.0 - epsilon
            run_op(a, b, 3'd0);
            // Expected: sign=0, exponent=0x3CB, diff_2=56'h10000000000000
            check_result("subtraction_positive_1minusNear1", 1'b0, 56'h10000000000000, 11'h3CB);
        end

        // Test: Subtraction with denormalized result
        // 1.0 * 2^-1022 - 0.5 * 2^-1022 = 0.5 * 2^-1022 (denormalized)
        // Smallest normalized: 0x0010000000000000 (exp=1, mant=0) = 2^-1022
        // Half of that: 0x0008000000000000 (exp=0, mant=0x8000000000000) = 2^-1023
        // 0x0010000000000000 - 0x0008000000000000 = 0x0008000000000000
        begin
            logic [63:0] a, b;
            a = 64'h0010000000000000; // 2^-1022
            b = 64'h0008000000000000; // 2^-1023
            run_op(a, b, 3'd0);
            // Expected: sign=0, exponent=0 (denorm), diff_2 should represent 0x8000000000000
            // Internal diff_2: implicit bit is 0 for denorm, so 56'h08000000000000
            check_result("subtraction_positive_denorm_result", 1'b0, 56'h08000000000000, 11'd0);
        end

        // Test: Subtraction with exponent difference > 55 (shift beyond mantissa width)
        // 1.0 * 2^60 - 1.0 = essentially 1.0 * 2^60
        // 2^60 = 0x43B0000000000000 (exp=0x43B, mant=0)
        // 1.0 = 0x3FF0000000000000
        // Result: 2^60 - 1.0 ≈ 2^60 (since 1.0 is too small to affect)
        begin
            logic [63:0] a, b;
            a = 64'h43B0000000000000; // 2^60
            b = 64'h3FF0000000000000; // 1.0
            run_op(a, b, 3'd0);
            // Expected: sign=0, exponent=0x43B, diff_2=56'h10000000000000
            check_result("subtraction_large_exp_diff", 1'b0, 56'h10000000000000, 11'h43B);
        end

        // Test: Subtraction with denormalized operands
        // 0x0000000000000003 - 0x0000000000000001 = 0x0000000000000002
        begin
            logic [63:0] a, b;
            a = 64'h0000000000000003;
            b = 64'h0000000000000001;
            run_op(a, b, 3'd0);
            // Expected: sign=0, exponent=0, diff_2=56'h00000000000002? Actually internal representation.
            // diff_2 is 56 bits. For denorm, implicit is 0. So mantissa is just the bits.
            // 0x3 - 0x1 = 0x2. diff_2 = 56'h00000000000002.
            check_result("subtraction_denorm_small", 1'b0, 56'h00000000000002, 11'd0);
        end

        // Test: Subtraction with one denormalized, one normalized
        // 0x0010000000000000 (2^-1022) - 0x0000000000000001 (smallest denorm)
        // Result ≈ 2^-1022 (since denorm is tiny)
        begin
            logic [63:0] a, b;
            a = 64'h0010000000000000; // 2^-1022
            b = 64'h0000000000000001; // smallest denorm
            run_op(a, b, 3'd0);
            // Expected: sign=0, exponent=1 (normalized), diff_2=56'h10000000000000 (approx)
            // Actually, subtraction may cause slight decrease, but still normalized.
            // We'll check sign and that exponent is 1.
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_SUBTRACTION] subtraction_norm_minus_tiny_denorm: sign mismatch");
            end
            if (exponent_2 !== 11'd1) begin
                $fatal(1, "FAIL: [REQ_SUBTRACTION] subtraction_norm_minus_tiny_denorm: exponent_2 mismatch. Expected 1, got %d", exponent_2);
            end
            // diff_2 should be close to 0x10000000000000
            if (diff_2 !== 56'h0FFFFFFFFFFFFF && diff_2 !== 56'h10000000000000) begin
                $fatal(1, "FAIL: [REQ_SUBTRACTION] subtraction_norm_minus_tiny_denorm: diff_2 unexpected value 0x%h", diff_2);
            end
        end

        // Test: Subtraction with zero
        // 5.0 - 0.0 = 5.0
        begin
            logic [63:0] a, b;
            a = 64'h4014000000000000; // 5.0
            b = 64'd0; // 0.0
            run_op(a, b, 3'd0);
            check_result("subtraction_5minus0", 1'b0, 56'h14000000000000, 11'h401);
        end

        // 0.0 - 5.0 = -5.0
        begin
            logic [63:0] a, b;
            a = 64'd0;
            b = 64'h4014000000000000; // 5.0
            run_op(a, b, 3'd0);
            check_result("subtraction_0minus5", 1'b1, 56'h14000000000000, 11'h401);
        end

        // Test: Subtraction with infinity (should handle gracefully, though spec doesn't detail)
        // We'll just ensure it doesn't crash and produces some output.
        // Inf - Inf = NaN (but spec doesn't define, we'll skip detailed check)
        // Inf - 5.0 = Inf
        begin
            logic [63:0] a, b;
            a = 64'h7FF0000000000000; // +Inf
            b = 64'h4014000000000000; // 5.0
            run_op(a, b, 3'd0);
            // Not checking exact result, just ensuring no crash.
            // But we can check that sign is 0 (positive infinity)
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_SUBTRACTION] inf_minus_5: sign should be 0");
            end
        end

        // Test: Subtraction with NaN (should propagate)
        begin
            logic [63:0] a, b;
            a = 64'h7FF8000000000000; // NaN
            b = 64'h4014000000000000; // 5.0
            run_op(a, b, 3'd0);
            // Not checking exact result, just ensuring no crash.
        end

        // Test: Subtraction with negative zero
        // -0.0 - 0.0 = -0.0? IEEE 754 says -0.0 - 0.0 = -0.0
        // But our module may treat sign differently.
        // We'll test 0.0 - 0.0 already done.
        // -0.0 is 0x8000000000000000
        begin
            logic [63:0] a, b;
            a = 64'h8000000000000000; // -0.0
            b = 64'd0; // 0.0
            run_op(a, b, 3'd0);
            // Result should be -0.0 or 0.0. We'll just check diff_2=0, exponent_2=0.
            if (diff_2 !== 56'd0 || exponent_2 !== 11'd0) begin
                $fatal(1, "FAIL: [REQ_SUBTRACTION] neg0_minus_0: expected zero result");
            end
        end

        // Test: Subtraction with very close numbers causing massive cancellation
        // 1.0000000000000002 - 1.0 = 2^-52 (approx)
        // 1.0000000000000002 = 0x3FF0000000000001
        // 1.0 = 0x3FF0000000000000
        // Result: 2^-52 = 0x3CB0000000000000
        begin
            logic [63:0] a, b;
            a = 64'h3FF0000000000001; // 1.0 + epsilon
            b = 64'h3FF0000000000000; // 1.0
            run_op(a, b, 3'd0);
            // Expected: sign=0, exponent=0x3CB, diff_2=56'h10000000000000
            check_result("subtraction_cancellation", 1'b0, 56'h10000000000000, 11'h3CB);
        end

        // Test: Subtraction with fpu_op variations (if it affects subtraction)
        // The spec says fpu_op might determine operation mode.
        // We'll test with different fpu_op values to ensure subtraction still works.
        begin
            logic [63:0] a, b;
            a = 64'h4008000000000000; // 3.0
            b = 64'h3FF0000000000000; // 1.0
            for (int op_val = 0; op_val < 8; op_val++) begin
                run_op(a, b, logic[2:0]'(op_val));
                // Check that result is consistent (sign=0, exponent=0x400, diff_2=0x10000000000000)
                if (sign !== 1'b0 || exponent_2 !== 11'h400 || diff_2 !== 56'h10000000000000) begin
                    $fatal(1, "FAIL: [REQ_SUBTRACTION] fpu_op variation %d: unexpected result", op_val);
                end
            end
        end

        // All tests passed
        $display("PASS: [REQ_SUBTRACTION]");
        $finish;
    end

endmodule
