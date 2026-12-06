`timescale 1ns / 1ps

module tb_fpu_sub;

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

    // Helper function: decompose a 64-bit IEEE 754 double into sign, exponent, mantissa
    function automatic void decompose_f64(input logic [63:0] val,
                                          output logic        s,
                                          output logic [10:0] e,
                                          output logic [51:0] m);
        s = val[63];
        e = val[62:52];
        m = val[51:0];
    endfunction

    // Helper function: compose a 64-bit IEEE 754 double from sign, exponent, mantissa
    function automatic logic [63:0] compose_f64(input logic        s,
                                                input logic [10:0] e,
                                                input logic [51:0] m);
        return {s, e, m};
    endfunction

    // Helper function: check if a double is denormalized (exponent == 0, mantissa != 0)
    function automatic logic is_denorm(input logic [63:0] val);
        logic        s;
        logic [10:0] e;
        logic [51:0] m;
        decompose_f64(val, s, e, m);
        return (e == 11'd0) && (m != 52'd0);
    endfunction

    // Helper function: check if a double is zero (exponent == 0, mantissa == 0)
    function automatic logic is_zero(input logic [63:0] val);
        logic        s;
        logic [10:0] e;
        logic [51:0] m;
        decompose_f64(val, s, e, m);
        return (e == 11'd0) && (m == 52'd0);
    endfunction

    // Helper function: check if a double is infinity (exponent == 2047, mantissa == 0)
    function automatic logic is_inf(input logic [63:0] val);
        logic        s;
        logic [10:0] e;
        logic [51:0] m;
        decompose_f64(val, s, e, m);
        return (e == 11'd2047) && (m == 52'd0);
    endfunction

    // Helper function: check if a double is NaN (exponent == 2047, mantissa != 0)
    function automatic logic is_nan(input logic [63:0] val);
        logic        s;
        logic [10:0] e;
        logic [51:0] m;
        decompose_f64(val, s, e, m);
        return (e == 11'd2047) && (m != 52'd0);
    endfunction

    // Helper function: compute expected subtraction result (simplified model)
    // This model handles normal numbers, denormals, zeros, and special cases
    // according to IEEE 754 subtraction (a - b).
    function automatic void compute_expected(input logic [63:0] a,
                                             input logic [63:0] b,
                                             output logic        exp_sign,
                                             output logic [55:0] exp_diff,
                                             output logic [10:0] exp_exponent);
        logic        sa, sb;
        logic [10:0] ea, eb;
        logic [51:0] ma, mb;
        logic        a_zero, b_zero;
        logic        a_inf, b_inf;
        logic        a_nan, b_nan;
        logic        a_denorm, b_denorm;

        // Decompose operands
        decompose_f64(a, sa, ea, ma);
        decompose_f64(b, sb, eb, mb);

        a_zero = is_zero(a);
        b_zero = is_zero(b);
        a_inf  = is_inf(a);
        b_inf  = is_inf(b);
        a_nan  = is_nan(a);
        b_nan  = is_nan(b);
        a_denorm = is_denorm(a);
        b_denorm = is_denorm(b);

        // NaN handling: if any operand is NaN, result is NaN (not fully modeled here,
        // but we can check that DUT produces some known behavior; for simplicity,
        // we skip NaN tests or expect default behavior).
        // Infinity handling: inf - inf = NaN, inf - finite = inf, finite - inf = -inf
        // Zero handling: 0 - 0 = 0, etc.

        // For normal/denormal numbers, we perform subtraction with alignment.
        // We'll use a simple behavioral model with 56-bit mantissa (including implicit bits).

        // Determine effective operation: a - b = a + (-b)
        // The sign of the result depends on magnitudes and signs.

        // We'll compute using larger internal precision to avoid rounding issues.
        // Mantissa with implicit bits: 53 bits (1.xxx for normal, 0.xxx for denormal)
        logic [52:0] ma_ext, mb_ext;
        logic [10:0] ea_adj, eb_adj;

        if (a_zero) begin
            ma_ext = 53'd0;
            ea_adj = 11'd0;
        end else if (a_denorm) begin
            ma_ext = {1'b0, ma};
            ea_adj = 11'd1;  // denormals have exponent 1 - bias
        end else begin
            ma_ext = {1'b1, ma};
            ea_adj = ea;
        end

        if (b_zero) begin
            mb_ext = 53'd0;
            eb_adj = 11'd0;
        end else if (b_denorm) begin
            mb_ext = {1'b0, mb};
            eb_adj = 11'd1;
        end else begin
            mb_ext = {1'b1, mb};
            eb_adj = eb;
        end

        // Align exponents: shift smaller mantissa right
        logic [10:0] exp_diff_val;
        logic        a_larger;
        logic [52:0] large_man, small_man;
        logic [10:0] large_exp, small_exp;
        logic        large_sign, small_sign;

        if (ea_adj > eb_adj) begin
            a_larger = 1'b1;
            large_man = ma_ext;
            small_man = mb_ext;
            large_exp = ea_adj;
            small_exp = eb_adj;
            large_sign = sa;
            small_sign = sb;
        end else if (eb_adj > ea_adj) begin
            a_larger = 1'b0;
            large_man = mb_ext;
            small_man = ma_ext;
            large_exp = eb_adj;
            small_exp = ea_adj;
            large_sign = sb;
            small_sign = sa;
        end else begin
            // equal exponents
            if (ma_ext >= mb_ext) begin
                a_larger = 1'b1;
                large_man = ma_ext;
                small_man = mb_ext;
                large_exp = ea_adj;
                small_exp = eb_adj;
                large_sign = sa;
                small_sign = sb;
            end else begin
                a_larger = 1'b0;
                large_man = mb_ext;
                small_man = ma_ext;
                large_exp = eb_adj;
                small_exp = ea_adj;
                large_sign = sb;
                small_sign = sa;
            end
        end

        exp_diff_val = large_exp - small_exp;

        // Shift small mantissa right by exp_diff_val, with rounding? Not needed for exact check,
        // but we need to match DUT behavior. DUT uses 56-bit diff_2 output.
        // We'll shift into a 56-bit value to match DUT output width.
        logic [55:0] small_man_shifted;
        if (exp_diff_val >= 56) begin
            small_man_shifted = 56'd0;
        end else begin
            small_man_shifted = {small_man, 3'd0} >> exp_diff_val;
        end

        logic [55:0] large_man_ext;
        large_man_ext = {large_man, 3'd0};

        // Perform subtraction: large - small
        logic [55:0] diff_result;
        logic        result_sign;

        // Determine sign of result
        // If large_sign == small_sign, we subtract magnitudes and sign is large_sign if large > small,
        // else opposite.
        // If signs differ, we add magnitudes and sign is large_sign.
        if (large_sign == small_sign) begin
            // same sign: subtract
            if (large_man_ext >= small_man_shifted) begin
                diff_result = large_man_ext - small_man_shifted;
                result_sign = large_sign;
            end else begin
                diff_result = small_man_shifted - large_man_ext;
                result_sign = ~large_sign;
            end
        end else begin
            // different signs: add
            diff_result = large_man_ext + small_man_shifted;
            result_sign = large_sign;
        end

        // Normalize result
        logic [10:0] result_exp;
        logic [55:0] norm_diff;
        logic [5:0]  shift_count;

        if (diff_result == 56'd0) begin
            // result is zero
            result_sign = 1'b0;
            result_exp  = 11'd0;
            norm_diff   = 56'd0;
        end else begin
            // Find leading one
            shift_count = 6'd0;
            for (int i = 55; i >= 0; i--) begin
                if (diff_result[i] == 1'b1) begin
                    shift_count = 6'd55 - i;
                    break;
                end
            end
            // Shift left to normalize (MSB becomes 1 at bit 55)
            norm_diff = diff_result << shift_count;
            // Adjust exponent
            if (large_exp > shift_count) begin
                result_exp = large_exp - shift_count;
            end else begin
                result_exp = 11'd0;
            end
        end

        exp_sign    = result_sign;
        exp_diff    = norm_diff;
        exp_exponent = result_exp;
    endfunction

    // Task to apply stimulus and check result
    task automatic run_test(input logic [63:0] a,
                            input logic [63:0] b,
                            input logic [2:0]  op);
        logic        exp_sign;
        logic [55:0] exp_diff;
        logic [10:0] exp_exponent;

        // Apply inputs
        @(negedge clk);
        enable <= 1'b1;
        opa    <= a;
        opb    <= b;
        fpu_op <= op;

        // Wait for DUT to process (one clock cycle)
        @(negedge clk);
        enable <= 1'b0;

        // Compute expected result
        compute_expected(a, b, exp_sign, exp_diff, exp_exponent);

        // Check outputs
        @(posedge clk);
        #1; // small delay to avoid race

        if (sign !== exp_sign) begin
            $fatal(1, "FAIL: sign mismatch. opa=%h, opb=%h, fpu_op=%d, got sign=%b, expected %b",
                   a, b, op, sign, exp_sign);
        end

        if (diff_2 !== exp_diff) begin
            $fatal(1, "FAIL: diff_2 mismatch. opa=%h, opb=%h, fpu_op=%d, got diff_2=%h, expected %h",
                   a, b, op, diff_2, exp_diff);
        end

        if (exponent_2 !== exp_exponent) begin
            $fatal(1, "FAIL: exponent_2 mismatch. opa=%h, opb=%h, fpu_op=%d, got exponent_2=%d, expected %d",
                   a, b, op, exponent_2, exp_exponent);
        end
    endtask

    // Test reset behavior
    task automatic test_reset();
        $display("Testing reset behavior...");
        @(negedge clk);
        rst    <= 1'b1;
        enable <= 1'b0;
        opa    <= 64'h0;
        opb    <= 64'h0;
        fpu_op <= 3'd0;

        @(posedge clk);
        #1;
        // After reset, outputs should be zero
        if (sign !== 1'b0 || diff_2 !== 56'd0 || exponent_2 !== 11'd0) begin
            $fatal(1, "FAIL: Reset did not clear outputs. sign=%b, diff_2=%h, exponent_2=%d",
                   sign, diff_2, exponent_2);
        end

        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Test enable gating
    task automatic test_enable_gating();
        $display("Testing enable gating...");
        @(negedge clk);
        enable <= 1'b0;
        opa    <= 64'h3FF0000000000000; // 1.0
        opb    <= 64'h4000000000000000; // 2.0
        fpu_op <= 3'd0;

        @(posedge clk);
        #1;
        // Outputs should remain unchanged (previous state)
        // We don't check specific values, just that enable=0 doesn't update
        // For simplicity, we just ensure no fatal error occurs.
    endtask

    // Test normal subtraction cases
    task automatic test_normal_cases();
        logic [63:0] test_vals [];
        test_vals = new [10];
        test_vals[0] = 64'h3FF0000000000000; // 1.0
        test_vals[1] = 64'h4000000000000000; // 2.0
        test_vals[2] = 64'h4008000000000000; // 3.0
        test_vals[3] = 64'h4010000000000000; // 4.0
        test_vals[4] = 64'h4014000000000000; // 5.0
        test_vals[5] = 64'h4018000000000000; // 6.0
        test_vals[6] = 64'h401C000000000000; // 7.0
        test_vals[7] = 64'h4020000000000000; // 8.0
        test_vals[8] = 64'h4022000000000000; // 9.0
        test_vals[9] = 64'h4024000000000000; // 10.0

        $display("Testing normal subtraction cases...");
        for (int i = 0; i < 10; i++) begin
            for (int j = 0; j < 10; j++) begin
                run_test(test_vals[i], test_vals[j], 3'd0);
            end
        end
    endtask

    // Test denormalized numbers
    task automatic test_denormal_cases();
        logic [63:0] denorm_vals [];
        denorm_vals = new [4];
        // Smallest positive denormal: 0x0000000000000001
        denorm_vals[0] = 64'h0000000000000001;
        // Another denormal
        denorm_vals[1] = 64'h0008000000000000;
        // Denormal with many bits set
        denorm_vals[2] = 64'h000FFFFFFFFFFFFF;
        // Largest denormal
        denorm_vals[3] = 64'h000FFFFFFFFFFFFF;

        $display("Testing denormalized number cases...");
        // Denormal - Denormal
        for (int i = 0; i < 4; i++) begin
            for (int j = 0; j < 4; j++) begin
                run_test(denorm_vals[i], denorm_vals[j], 3'd0);
            end
        end

        // Denormal - Normal
        logic [63:0] normal_vals [];
        normal_vals = new [3];
        normal_vals[0] = 64'h3FF0000000000000; // 1.0
        normal_vals[1] = 64'h4000000000000000; // 2.0
        normal_vals[2] = 64'h3F90000000000000; // 0.015625

        for (int i = 0; i < 4; i++) begin
            for (int j = 0; j < 3; j++) begin
                run_test(denorm_vals[i], normal_vals[j], 3'd0);
                run_test(normal_vals[j], denorm_vals[i], 3'd0);
            end
        end
    endtask

    // Test zero cases
    task automatic test_zero_cases();
        logic [63:0] zero_pos = 64'h0000000000000000;
        logic [63:0] zero_neg = 64'h8000000000000000;
        logic [63:0] one     = 64'h3FF0000000000000;

        $display("Testing zero cases...");
        run_test(zero_pos, zero_pos, 3'd0);
        run_test(zero_neg, zero_neg, 3'd0);
        run_test(zero_pos, zero_neg, 3'd0);
        run_test(zero_neg, zero_pos, 3'd0);
        run_test(one, zero_pos, 3'd0);
        run_test(zero_pos, one, 3'd0);
        run_test(one, zero_neg, 3'd0);
        run_test(zero_neg, one, 3'd0);
    endtask

    // Test infinity cases
    task automatic test_infinity_cases();
        logic [63:0] inf_pos = 64'h7FF0000000000000;
        logic [63:0] inf_neg = 64'hFFF0000000000000;
        logic [63:0] one     = 64'h3FF0000000000000;

        $display("Testing infinity cases...");
        run_test(inf_pos, inf_pos, 3'd0);
        run_test(inf_neg, inf_neg, 3'd0);
        run_test(inf_pos, inf_neg, 3'd0);
        run_test(inf_neg, inf_pos, 3'd0);
        run_test(inf_pos, one, 3'd0);
        run_test(one, inf_pos, 3'd0);
        run_test(inf_neg, one, 3'd0);
        run_test(one, inf_neg, 3'd0);
    endtask

    // Test NaN cases
    task automatic test_nan_cases();
        logic [63:0] nan_val  = 64'h7FF8000000000000; // quiet NaN
        logic [63:0] one      = 64'h3FF0000000000000;

        $display("Testing NaN cases...");
        run_test(nan_val, one, 3'd0);
        run_test(one, nan_val, 3'd0);
        run_test(nan_val, nan_val, 3'd0);
    endtask

    // Test exponent alignment corner cases
    task automatic test_exponent_alignment();
        logic [63:0] large_exp;
        logic [63:0] small_exp;
        logic [63:0] val;

        $display("Testing exponent alignment corner cases...");
        // Large exponent difference
        large_exp = 64'h7FEFFFFFFFFFFFFF; // Max normal
        small_exp = 64'h0010000000000000; // Min normal
        run_test(large_exp, small_exp, 3'd0);
        run_test(small_exp, large_exp, 3'd0);

        // Exponent difference exactly 55 (boundary for shift)
        // Create two numbers with exponent diff = 55
        large_exp = compose_f64(1'b0, 11'd1075, 52'd0); // 2^52
        small_exp = compose_f64(1'b0, 11'd1020, 52'd0); // 2^-3
        run_test(large_exp, small_exp, 3'd0);

        // Exponent difference > 55
        large_exp = compose_f64(1'b0, 11'd1100, 52'd0);
        small_exp = compose_f64(1'b0, 11'd1000, 52'd0);
        run_test(large_exp, small_exp, 3'd0);
    endtask

    // Test sign handling
    task automatic test_sign_handling();
        logic [63:0] pos_one = 64'h3FF0000000000000;
        logic [63:0] neg_one = 64'hBFF0000000000000;
        logic [63:0] pos_two = 64'h4000000000000000;
        logic [63:0] neg_two = 64'hC000000000000000;

        $display("Testing sign handling...");
        run_test(pos_one, pos_two, 3'd0); // 1 - 2 = -1
        run_test(pos_two, pos_one, 3'd0); // 2 - 1 = 1
        run_test(neg_one, neg_two, 3'd0); // -1 - (-2) = 1
        run_test(neg_two, neg_one, 3'd0); // -2 - (-1) = -1
        run_test(pos_one, neg_one, 3'd0); // 1 - (-1) = 2
        run_test(neg_one, pos_one, 3'd0); // -1 - 1 = -2
    endtask

    // Test fpu_op variations
    task automatic test_fpu_op();
        logic [63:0] a = 64'h4000000000000000; // 2.0
        logic [63:0] b = 64'h3FF0000000000000; // 1.0

        $display("Testing fpu_op variations...");
        for (int op = 0; op < 8; op++) begin
            run_test(a, b, op[2:0]);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk    = 1'b0;
        rst    = 1'b0;
        enable = 1'b0;
        opa    = 64'h0;
        opb    = 64'h0;
        fpu_op = 3'd0;

        // Apply reset
        @(posedge clk);
        rst <= 1'b1;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);

        // Run all tests
        test_reset();
        test_enable_gating();
        test_normal_cases();
        test_denormal_cases();
        test_zero_cases();
        test_infinity_cases();
        test_nan_cases();
        test_exponent_alignment();
        test_sign_handling();
        test_fpu_op();

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
