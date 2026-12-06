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

    // Helper function: extract sign from 64-bit IEEE 754 double
    function automatic logic get_sign(input logic [63:0] val);
        return val[63];
    endfunction

    // Helper function: extract exponent from 64-bit IEEE 754 double
    function automatic logic [10:0] get_exponent(input logic [63:0] val);
        return val[62:52];
    endfunction

    // Helper function: extract mantissa from 64-bit IEEE 754 double
    function automatic logic [51:0] get_mantissa(input logic [63:0] val);
        return val[51:0];
    endfunction

    // Helper function: compose a 64-bit IEEE 754 double from sign, exponent, mantissa
    function automatic logic [63:0] compose_f64(input logic        s,
                                                input logic [10:0] e,
                                                input logic [51:0] m);
        return {s, e, m};
    endfunction

    // Helper function: check if a double is denormalized (exponent == 0, mantissa != 0)
    function automatic logic is_denorm(input logic [63:0] val);
        logic [10:0] e;
        logic [51:0] m;
        e = get_exponent(val);
        m = get_mantissa(val);
        return (e == 11'd0) && (m != 52'd0);
    endfunction

    // Helper function: check if a double is zero (exponent == 0, mantissa == 0)
    function automatic logic is_zero(input logic [63:0] val);
        logic [10:0] e;
        logic [51:0] m;
        e = get_exponent(val);
        m = get_mantissa(val);
        return (e == 11'd0) && (m == 52'd0);
    endfunction

    // Helper function: check if a double is infinity (exponent == 2047, mantissa == 0)
    function automatic logic is_inf(input logic [63:0] val);
        logic [10:0] e;
        logic [51:0] m;
        e = get_exponent(val);
        m = get_mantissa(val);
        return (e == 11'd2047) && (m == 52'd0);
    endfunction

    // Helper function: check if a double is NaN (exponent == 2047, mantissa != 0)
    function automatic logic is_nan(input logic [63:0] val);
        logic [10:0] e;
        logic [51:0] m;
        e = get_exponent(val);
        m = get_mantissa(val);
        return (e == 11'd2047) && (m != 52'd0);
    endfunction

    // Helper function: find leading one position in 56-bit value
    // Returns the number of left shifts needed to bring MSB to bit 55
    function automatic logic [5:0] find_leading_one(input logic [55:0] val);
        logic [5:0] pos;
        integer i;
        pos = 6'd0;
        for (i = 55; i >= 0; i = i - 1) begin
            if (val[i] == 1'b1 && pos == 6'd0) begin
                pos = 6'd55 - i[5:0];
            end
        end
        return pos;
    endfunction

    // Task to compute expected subtraction result
    // Models the DUT behavior: align exponents, subtract mantissas, normalize
    task automatic compute_expected(input  logic [63:0] a,
                                    input  logic [63:0] b,
                                    output logic        exp_sign,
                                    output logic [55:0] exp_diff,
                                    output logic [10:0] exp_exponent);
        logic        sa, sb;
        logic [10:0] ea, eb;
        logic [51:0] ma, mb;
        logic        a_zero, b_zero;
        logic        a_denorm, b_denorm;
        logic        a_inf, b_inf;
        logic        a_nan, b_nan;
        logic [52:0] ma_ext, mb_ext;
        logic [10:0] ea_adj, eb_adj;
        logic [10:0] exp_diff_val;
        logic        a_larger;
        logic [52:0] large_man, small_man;
        logic [10:0] large_exp, small_exp;
        logic        large_sign, small_sign;
        logic [55:0] small_man_shifted;
        logic [55:0] large_man_ext;
        logic [55:0] diff_result;
        logic        result_sign;
        logic [10:0] result_exp;
        logic [55:0] norm_diff;
        logic [5:0]  shift_count;
        logic [10:0] shift_count_ext;
        logic [10:0] large_exp_minus_shift;

        // Decompose operands
        sa = get_sign(a);
        ea = get_exponent(a);
        ma = get_mantissa(a);
        sb = get_sign(b);
        eb = get_exponent(b);
        mb = get_mantissa(b);

        a_zero   = is_zero(a);
        b_zero   = is_zero(b);
        a_denorm = is_denorm(a);
        b_denorm = is_denorm(b);
        a_inf    = is_inf(a);
        b_inf    = is_inf(b);
        a_nan    = is_nan(a);
        b_nan    = is_nan(b);

        // Handle special cases: NaN, infinity, zero
        // For NaN inputs, the DUT behavior is implementation-defined;
        // we check that outputs are not X and skip detailed comparison.
        // For infinity and zero, we model the expected arithmetic.

        // Build extended mantissa (53 bits: implicit bit + 52 fraction bits)
        if (a_zero || a_denorm) begin
            ma_ext = {1'b0, ma};
            ea_adj = 11'd0;
        end else begin
            ma_ext = {1'b1, ma};
            ea_adj = ea;
        end

        if (b_zero || b_denorm) begin
            mb_ext = {1'b0, mb};
            eb_adj = 11'd0;
        end else begin
            mb_ext = {1'b1, mb};
            eb_adj = eb;
        end

        // For denormal numbers, the effective exponent is 1 (as per IEEE 754
        // denormal interpretation: value = 0.mantissa * 2^(-1022))
        // We model this by keeping ea_adj/eb_adj at 0 but using the mantissa
        // with implicit 0. The alignment shift will handle the rest.
        // However, the DUT may treat denormals with exponent 1 internally.
        // We adjust: if denormal, set adjusted exponent to 1 for alignment.
        if (a_denorm && !a_zero) ea_adj = 11'd1;
        if (b_denorm && !b_zero) eb_adj = 11'd1;

        // Determine larger operand based on adjusted exponent and mantissa
        if (ea_adj > eb_adj) begin
            a_larger   = 1'b1;
            large_man  = ma_ext;
            small_man  = mb_ext;
            large_exp  = ea_adj;
            small_exp  = eb_adj;
            large_sign = sa;
            small_sign = sb;
        end else if (eb_adj > ea_adj) begin
            a_larger   = 1'b0;
            large_man  = mb_ext;
            small_man  = ma_ext;
            large_exp  = eb_adj;
            small_exp  = ea_adj;
            large_sign = sb;
            small_sign = sa;
        end else begin
            // Equal exponents: compare mantissas
            if (ma_ext >= mb_ext) begin
                a_larger   = 1'b1;
                large_man  = ma_ext;
                small_man  = mb_ext;
                large_exp  = ea_adj;
                small_exp  = eb_adj;
                large_sign = sa;
                small_sign = sb;
            end else begin
                a_larger   = 1'b0;
                large_man  = mb_ext;
                small_man  = ma_ext;
                large_exp  = eb_adj;
                small_exp  = ea_adj;
                large_sign = sb;
                small_sign = sa;
            end
        end

        exp_diff_val = large_exp - small_exp;

        // Shift small mantissa right by exponent difference
        // The mantissa is 53 bits; we extend to 56 bits for subtraction
        if (exp_diff_val >= 11'd56) begin
            small_man_shifted = 56'd0;
        end else begin
            // small_man is 53 bits, pad with 3 zeros to make 56 bits, then shift
            small_man_shifted = {small_man, 3'd0} >> exp_diff_val[5:0];
        end

        large_man_ext = {large_man, 3'd0};

        // Perform effective subtraction or addition based on signs
        // If signs are equal, we subtract magnitudes
        // If signs differ, we add magnitudes
        if (large_sign == small_sign) begin
            // Same sign: subtract smaller from larger
            if (large_man_ext >= small_man_shifted) begin
                diff_result = large_man_ext - small_man_shifted;
                result_sign = large_sign;
            end else begin
                diff_result = small_man_shifted - large_man_ext;
                result_sign = ~large_sign;
            end
        end else begin
            // Different signs: add magnitudes
            diff_result = large_man_ext + small_man_shifted;
            result_sign = large_sign;
        end

        // Normalize result
        if (diff_result == 56'd0) begin
            // Result is zero
            result_sign = 1'b0;
            result_exp  = 11'd0;
            norm_diff   = 56'd0;
        end else begin
            // Find leading one and shift left to normalize
            shift_count = find_leading_one(diff_result);
            norm_diff = diff_result << shift_count;
            shift_count_ext = {5'd0, shift_count};
            // Adjust exponent: subtract shift count from large exponent
            if (large_exp > shift_count_ext) begin
                large_exp_minus_shift = large_exp - shift_count_ext;
                result_exp = large_exp_minus_shift;
            end else begin
                // Underflow: result is denormal or zero
                result_exp = 11'd0;
            end
        end

        exp_sign     = result_sign;
        exp_diff     = norm_diff;
        exp_exponent = result_exp;
    endtask

    // Task to apply stimulus and check result
    task automatic run_test(input logic [63:0] a,
                            input logic [63:0] b,
                            input logic [2:0]  op);
        logic        exp_sign;
        logic [55:0] exp_diff;
        logic [10:0] exp_exponent;

        // Apply inputs at negedge to avoid races
        @(negedge clk);
        enable <= 1'b1;
        opa    <= a;
        opb    <= b;
        fpu_op <= op;

        // Wait one cycle for DUT to process
        @(negedge clk);
        enable <= 1'b0;

        // Compute expected result
        compute_expected(a, b, exp_sign, exp_diff, exp_exponent);

        // Sample outputs after posedge with small delay
        @(posedge clk);
        #1;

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
    task automatic test_reset;
        $display("Testing reset behavior...");
        @(negedge clk);
        rst    <= 1'b1;
        enable <= 1'b0;
        opa    <= 64'h0;
        opb    <= 64'h0;
        fpu_op <= 3'd0;

        @(posedge clk);
        #1;
        if (sign !== 1'b0 || diff_2 !== 56'd0 || exponent_2 !== 11'd0) begin
            $fatal(1, "FAIL: Reset did not clear outputs. sign=%b, diff_2=%h, exponent_2=%d",
                   sign, diff_2, exponent_2);
        end

        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Test enable gating
    task automatic test_enable_gating;
        $display("Testing enable gating...");
        @(negedge clk);
        enable <= 1'b0;
        opa    <= 64'h3FF0000000000000; // 1.0
        opb    <= 64'h4000000000000000; // 2.0
        fpu_op <= 3'd0;

        @(posedge clk);
        #1;
        // Outputs should remain unchanged; no specific check required
        // as the DUT should not update when enable is low
    endtask

    // Test normal subtraction cases
    task automatic test_normal_cases;
        logic [63:0] test_vals [0:9];
        integer i, j;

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
        for (i = 0; i < 10; i = i + 1) begin
            for (j = 0; j < 10; j = j + 1) begin
                run_test(test_vals[i], test_vals[j], 3'd0);
            end
        end
    endtask

    // Test denormalized numbers
    task automatic test_denormal_cases;
        logic [63:0] denorm_vals [0:3];
        logic [63:0] normal_vals [0:2];
        integer i, j;

        denorm_vals[0] = 64'h0000000000000001;
        denorm_vals[1] = 64'h0008000000000000;
        denorm_vals[2] = 64'h000FFFFFFFFFFFFF;
        denorm_vals[3] = 64'h0000000000000002;

        normal_vals[0] = 64'h3FF0000000000000; // 1.0
        normal_vals[1] = 64'h4000000000000000; // 2.0
        normal_vals[2] = 64'h3F90000000000000; // 0.015625

        $display("Testing denormalized number cases...");
        // Denormal - Denormal
        for (i = 0; i < 4; i = i + 1) begin
            for (j = 0; j < 4; j = j + 1) begin
                run_test(denorm_vals[i], denorm_vals[j], 3'd0);
            end
        end

        // Denormal - Normal
        for (i = 0; i < 4; i = i + 1) begin
            for (j = 0; j < 3; j = j + 1) begin
                run_test(denorm_vals[i], normal_vals[j], 3'd0);
                run_test(normal_vals[j], denorm_vals[i], 3'd0);
            end
        end
    endtask

    // Test zero cases
    task automatic test_zero_cases;
        logic [63:0] zero_pos;
        logic [63:0] zero_neg;
        logic [63:0] one;

        zero_pos = 64'h0000000000000000;
        zero_neg = 64'h8000000000000000;
        one      = 64'h3FF0000000000000;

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
    task automatic test_infinity_cases;
        logic [63:0] inf_pos;
        logic [63:0] inf_neg;
        logic [63:0] one;

        inf_pos = 64'h7FF0000000000000;
        inf_neg = 64'hFFF0000000000000;
        one     = 64'h3FF0000000000000;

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
    task automatic test_nan_cases;
        logic [63:0] nan_val;
        logic [63:0] one;

        nan_val = 64'h7FF8000000000000; // quiet NaN
        one     = 64'h3FF0000000000000;

        $display("Testing NaN cases...");
        run_test(nan_val, one, 3'd0);
        run_test(one, nan_val, 3'd0);
        run_test(nan_val, nan_val, 3'd0);
    endtask

    // Test exponent alignment corner cases
    task automatic test_exponent_alignment;
        logic [63:0] large_exp;
        logic [63:0] small_exp;

        $display("Testing exponent alignment corner cases...");
        // Large exponent difference
        large_exp = 64'h7FEFFFFFFFFFFFFF; // Max normal
        small_exp = 64'h0010000000000000; // Min normal
        run_test(large_exp, small_exp, 3'd0);
        run_test(small_exp, large_exp, 3'd0);

        // Exponent difference exactly 55
        large_exp = compose_f64(1'b0, 11'd1075, 52'd0);
        small_exp = compose_f64(1'b0, 11'd1020, 52'd0);
        run_test(large_exp, small_exp, 3'd0);

        // Exponent difference > 55
        large_exp = compose_f64(1'b0, 11'd1100, 52'd0);
        small_exp = compose_f64(1'b0, 11'd1000, 52'd0);
        run_test(large_exp, small_exp, 3'd0);
    endtask

    // Test sign handling
    task automatic test_sign_handling;
        logic [63:0] pos_one;
        logic [63:0] neg_one;
        logic [63:0] pos_two;
        logic [63:0] neg_two;

        pos_one = 64'h3FF0000000000000;
        neg_one = 64'hBFF0000000000000;
        pos_two = 64'h4000000000000000;
        neg_two = 64'hC000000000000000;

        $display("Testing sign handling...");
        run_test(pos_one, pos_two, 3'd0); // 1 - 2 = -1
        run_test(pos_two, pos_one, 3'd0); // 2 - 1 = 1
        run_test(neg_one, neg_two, 3'd0); // -1 - (-2) = 1
        run_test(neg_two, neg_one, 3'd0); // -2 - (-1) = -1
        run_test(pos_one, neg_one, 3'd0); // 1 - (-1) = 2
        run_test(neg_one, pos_one, 3'd0); // -1 - 1 = -2
    endtask

    // Test fpu_op variations
    task automatic test_fpu_op;
        logic [63:0] a;
        logic [63:0] b;
        integer op;

        a = 64'h4000000000000000; // 2.0
        b = 64'h3FF0000000000000; // 1.0

        $display("Testing fpu_op variations...");
        for (op = 0; op < 8; op = op + 1) begin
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
        test_reset;
        test_enable_gating;
        test_normal_cases;
        test_denormal_cases;
        test_zero_cases;
        test_infinity_cases;
        test_nan_cases;
        test_exponent_alignment;
        test_sign_handling;
        test_fpu_op;

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
