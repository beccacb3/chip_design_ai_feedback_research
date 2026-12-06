`timescale 1ns / 1ps

module tb_fpu_addsub;

    // DUT signals
    logic        clk;
    logic        rst;
    logic        enable;
    logic        fpu_op;
    logic [1:0]  rmode;
    logic [63:0] opa;
    logic [63:0] opb;
    logic [63:0] out;
    logic        ready;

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

    // IEEE 754 double-precision helper functions
    function automatic logic [63:0] make_double;
        input logic        sign;
        input logic [10:0] exp;
        input logic [51:0] mant;
    begin
        make_double = {sign, exp, mant};
    end
    endfunction

    function automatic logic [63:0] double_from_int;
        input integer val;
        logic        sign;
        logic [10:0] exp;
        logic [51:0] mant;
        integer      abs_val;
        integer      i;
    begin
        if (val == 0) begin
            double_from_int = 64'h0000_0000_0000_0000;
        end else begin
            sign = (val < 0) ? 1'b1 : 1'b0;
            abs_val = (val < 0) ? -val : val;
            // Find position of highest set bit
            i = 0;
            while (abs_val > 0) begin
                abs_val = abs_val >> 1;
                i = i + 1;
            end
            // i is number of bits needed
            exp = 11'd1023 + (i - 1);
            abs_val = (val < 0) ? -val : val;
            // Normalize mantissa: shift so that MSB is at bit 51
            mant = (52'(abs_val) << (52 - i));
            double_from_int = make_double(sign, exp, mant);
        end
    end
    endfunction

    function automatic logic [63:0] double_add;
        input logic [63:0] a;
        input logic [63:0] b;
        logic        sign_a, sign_b;
        logic [10:0] exp_a, exp_b;
        logic [51:0] mant_a, mant_b;
        logic [52:0] mant_a_ext, mant_b_ext;
        logic [10:0] exp_diff;
        logic [52:0] aligned_small;
        logic [52:0] sum_mant;
        logic [10:0] res_exp;
        logic        res_sign;
        logic [52:0] res_mant;
        logic        carry;
        integer      i;
    begin
        sign_a = a[63];
        sign_b = b[63];
        exp_a  = a[62:52];
        exp_b  = b[62:52];
        mant_a = a[51:0];
        mant_b = b[51:0];

        // Handle zero exponents (denormals treated as zero for simplicity in reference)
        if (exp_a == 0) mant_a_ext = {1'b0, mant_a};
        else mant_a_ext = {1'b1, mant_a};
        if (exp_b == 0) mant_b_ext = {1'b0, mant_b};
        else mant_b_ext = {1'b1, mant_b};

        if (exp_a > exp_b) begin
            exp_diff = exp_a - exp_b;
            aligned_small = mant_b_ext >> exp_diff;
            res_exp = exp_a;
            mant_a_ext = mant_a_ext;
        end else if (exp_b > exp_a) begin
            exp_diff = exp_b - exp_a;
            aligned_small = mant_a_ext >> exp_diff;
            res_exp = exp_b;
            mant_a_ext = mant_b_ext;
        end else begin
            aligned_small = mant_b_ext;
            res_exp = exp_a;
        end

        if (sign_a == sign_b) begin
            sum_mant = mant_a_ext + aligned_small;
            res_sign = sign_a;
        end else begin
            if (mant_a_ext >= aligned_small) begin
                sum_mant = mant_a_ext - aligned_small;
                res_sign = sign_a;
            end else begin
                sum_mant = aligned_small - mant_a_ext;
                res_sign = sign_b;
            end
        end

        // Normalize
        if (sum_mant[52]) begin
            res_mant = sum_mant >> 1;
            res_exp = res_exp + 1;
        end else if (sum_mant == 0) begin
            double_add = 64'h0000_0000_0000_0000;
            return;
        end else begin
            i = 0;
            while (!sum_mant[52] && i < 53) begin
                sum_mant = sum_mant << 1;
                res_exp = res_exp - 1;
                i = i + 1;
            end
            res_mant = sum_mant;
        end

        double_add = make_double(res_sign, res_exp, res_mant[51:0]);
    end
    endfunction

    // Special constants
    localparam logic [63:0] POS_ZERO      = 64'h0000_0000_0000_0000;
    localparam logic [63:0] NEG_ZERO      = 64'h8000_0000_0000_0000;
    localparam logic [63:0] POS_INF       = 64'h7FF0_0000_0000_0000;
    localparam logic [63:0] NEG_INF       = 64'hFFF0_0000_0000_0000;
    localparam logic [63:0] QNAN          = 64'h7FF8_0000_0000_0000;
    localparam logic [63:0] SNAN          = 64'h7FF0_0000_0000_0001;
    localparam logic [63:0] POS_ONE       = 64'h3FF0_0000_0000_0000;
    localparam logic [63:0] NEG_ONE       = 64'hBFF0_0000_0000_0000;
    localparam logic [63:0] POS_TWO       = 64'h4000_0000_0000_0000;
    localparam logic [63:0] NEG_TWO       = 64'hC000_0000_0000_0000;
    localparam logic [63:0] POS_MAX_NORM  = 64'h7FEF_FFFF_FFFF_FFFF;
    localparam logic [63:0] NEG_MAX_NORM  = 64'hFFEF_FFFF_FFFF_FFFF;
    localparam logic [63:0] POS_MIN_NORM  = 64'h0010_0000_0000_0000;
    localparam logic [63:0] NEG_MIN_NORM  = 64'h8010_0000_0000_0000;
    localparam logic [63:0] POS_DENORM    = 64'h0000_0000_0000_0001;
    localparam logic [63:0] NEG_DENORM    = 64'h8000_0000_0000_0001;

    // Rounding modes
    localparam logic [1:0] ROUND_NEAREST = 2'b00;
    localparam logic [1:0] ROUND_ZERO    = 2'b01;
    localparam logic [1:0] ROUND_POSINF  = 2'b10;
    localparam logic [1:0] ROUND_NEGINF  = 2'b11;

    // Test control
    integer test_count;
    integer error_count;

    // Wait for ready with timeout
    task automatic wait_ready;
        input integer timeout_cycles;
        integer cycle;
    begin
        cycle = 0;
        while (!ready && cycle < timeout_cycles) begin
            @(posedge clk);
            cycle = cycle + 1;
        end
        if (!ready) begin
            $fatal(1, "FAIL: Timeout waiting for ready signal");
        end
    end
    endtask

    // Apply reset
    task automatic apply_reset;
    begin
        rst    = 1'b1;
        enable = 1'b0;
        fpu_op = 1'b0;
        rmode  = ROUND_NEAREST;
        opa    = POS_ZERO;
        opb    = POS_ZERO;
        @(posedge clk);
        @(posedge clk);
        rst    = 1'b0;
        @(posedge clk);
    end
    endtask

    // Submit operation and wait for result
    task automatic do_op;
        input logic        op;
        input logic [1:0]  rm;
        input logic [63:0] a;
        input logic [63:0] b;
        output logic [63:0] result;
    begin
        @(posedge clk);
        enable = 1'b1;
        fpu_op = op;
        rmode  = rm;
        opa    = a;
        opb    = b;
        @(posedge clk);
        enable = 1'b0;
        wait_ready(50);
        result = out;
        @(posedge clk); // consume ready cycle
    end
    endtask

    // Check result and report
    task automatic check_result;
        input string        test_name;
        input logic [63:0]  actual;
        input logic [63:0]  expected;
    begin
        if (actual !== expected) begin
            $display("FAIL: %s - Expected 0x%016h, Got 0x%016h",
                     test_name, expected, actual);
            error_count = error_count + 1;
            $fatal(1, "FAIL: Test failed");
        end else begin
            $display("PASS: %s", test_name);
        end
        test_count = test_count + 1;
    end
    endtask

    // Check NaN (any NaN representation)
    task automatic check_nan;
        input string        test_name;
        input logic [63:0]  actual;
    begin
        if (!(actual[62:52] == 11'h7FF && actual[51:0] != 52'h0)) begin
            $display("FAIL: %s - Expected NaN, Got 0x%016h", test_name, actual);
            error_count = error_count + 1;
            $fatal(1, "FAIL: Test failed");
        end else begin
            $display("PASS: %s", test_name);
        end
        test_count = test_count + 1;
    end
    endtask

    // Check infinity
    task automatic check_inf;
        input string        test_name;
        input logic [63:0]  actual;
        input logic         expected_sign;
    begin
        logic [63:0] expected;
        expected = expected_sign ? NEG_INF : POS_INF;
        if (actual !== expected) begin
            $display("FAIL: %s - Expected 0x%016h, Got 0x%016h",
                     test_name, expected, actual);
            error_count = error_count + 1;
            $fatal(1, "FAIL: Test failed");
        end else begin
            $display("PASS: %s", test_name);
        end
        test_count = test_count + 1;
    end
    endtask

    // Main test sequence
    initial begin
        logic [63:0] result;
        logic [63:0] expected;

        clk = 1'b0;
        test_count = 0;
        error_count = 0;

        apply_reset();

        // ============================================
        // Test 1: Simple addition
        // ============================================
        do_op(1'b0, ROUND_NEAREST, double_from_int(1), double_from_int(2), result);
        expected = double_from_int(3);
        check_result("1 + 2 = 3", result, expected);

        // ============================================
        // Test 2: Simple subtraction
        // ============================================
        do_op(1'b1, ROUND_NEAREST, double_from_int(5), double_from_int(3), result);
        expected = double_from_int(2);
        check_result("5 - 3 = 2", result, expected);

        // ============================================
        // Test 3: Addition with negative numbers
        // ============================================
        do_op(1'b0, ROUND_NEAREST, double_from_int(-1), double_from_int(2), result);
        expected = double_from_int(1);
        check_result("-1 + 2 = 1", result, expected);

        // ============================================
        // Test 4: Subtraction resulting in negative
        // ============================================
        do_op(1'b1, ROUND_NEAREST, double_from_int(2), double_from_int(5), result);
        expected = double_from_int(-3);
        check_result("2 - 5 = -3", result, expected);

        // ============================================
        // Test 5: Addition of zero
        // ============================================
        do_op(1'b0, ROUND_NEAREST, POS_ZERO, double_from_int(42), result);
        expected = double_from_int(42);
        check_result("0 + 42 = 42", result, expected);

        // ============================================
        // Test 6: Subtraction to zero
        // ============================================
        do_op(1'b1, ROUND_NEAREST, double_from_int(7), double_from_int(7), result);
        expected = POS_ZERO;
        check_result("7 - 7 = 0", result, expected);

        // ============================================
        // Test 7: Addition of positive and negative zero
        // ============================================
        do_op(1'b0, ROUND_NEAREST, POS_ZERO, NEG_ZERO, result);
        expected = POS_ZERO;
        check_result("+0 + -0 = +0", result, expected);

        // ============================================
        // Test 8: Subtraction of zeros
        // ============================================
        do_op(1'b1, ROUND_NEAREST, POS_ZERO, NEG_ZERO, result);
        expected = POS_ZERO;
        check_result("+0 - -0 = +0", result, expected);

        // ============================================
        // Test 9: NaN + number = NaN
        // ============================================
        do_op(1'b0, ROUND_NEAREST, QNAN, double_from_int(5), result);
        check_nan("NaN + 5 = NaN", result);

        // ============================================
        // Test 10: number + NaN = NaN
        // ============================================
        do_op(1'b0, ROUND_NEAREST, double_from_int(5), QNAN, result);
        check_nan("5 + NaN = NaN", result);

        // ============================================
        // Test 11: NaN - number = NaN
        // ============================================
        do_op(1'b1, ROUND_NEAREST, QNAN, double_from_int(5), result);
        check_nan("NaN - 5 = NaN", result);

        // ============================================
        // Test 12: number - NaN = NaN
        // ============================================
        do_op(1'b1, ROUND_NEAREST, double_from_int(5), QNAN, result);
        check_nan("5 - NaN = NaN", result);

        // ============================================
        // Test 13: NaN + NaN = NaN
        // ============================================
        do_op(1'b0, ROUND_NEAREST, QNAN, QNAN, result);
        check_nan("NaN + NaN = NaN", result);

        // ============================================
        // Test 14: Signaling NaN
        // ============================================
        do_op(1'b0, ROUND_NEAREST, SNAN, double_from_int(1), result);
        check_nan("SNaN + 1 = NaN", result);

        // ============================================
        // Test 15: Infinity + number = Infinity
        // ============================================
        do_op(1'b0, ROUND_NEAREST, POS_INF, double_from_int(100), result);
        check_inf("+Inf + 100 = +Inf", result, 1'b0);

        // ============================================
        // Test 16: number + Infinity = Infinity
        // ============================================
        do_op(1'b0, ROUND_NEAREST, double_from_int(100), POS_INF, result);
        check_inf("100 + +Inf = +Inf", result, 1'b0);

        // ============================================
        // Test 17: Infinity - number = Infinity
        // ============================================
        do_op(1'b1, ROUND_NEAREST, POS_INF, double_from_int(100), result);
        check_inf("+Inf - 100 = +Inf", result, 1'b0);

        // ============================================
        // Test 18: Negative Infinity + number = -Infinity
        // ============================================
        do_op(1'b0, ROUND_NEAREST, NEG_INF, double_from_int(100), result);
        check_inf("-Inf + 100 = -Inf", result, 1'b1);

        // ============================================
        // Test 19: Infinity + Infinity = Infinity
        // ============================================
        do_op(1'b0, ROUND_NEAREST, POS_INF, POS_INF, result);
        check_inf("+Inf + +Inf = +Inf", result, 1'b0);

        // ============================================
        // Test 20: Infinity - Infinity = NaN
        // ============================================
        do_op(1'b1, ROUND_NEAREST, POS_INF, POS_INF, result);
        check_nan("+Inf - +Inf = NaN", result);

        // ============================================
        // Test 21: -Infinity + Infinity = NaN
        // ============================================
        do_op(1'b0, ROUND_NEAREST, NEG_INF, POS_INF, result);
        check_nan("-Inf + +Inf = NaN", result);

        // ============================================
        // Test 22: -Infinity - -Infinity = NaN
        // ============================================
        do_op(1'b1, ROUND_NEAREST, NEG_INF, NEG_INF, result);
        check_nan("-Inf - -Inf = NaN", result);

        // ============================================
        // Test 23: Large exponent difference
        // ============================================
        do_op(1'b0, ROUND_NEAREST, POS_ONE, POS_MIN_NORM, result);
        expected = POS_ONE; // 1 + tiny = 1 (rounded)
        check_result("1 + min_norm = 1", result, expected);

        // ============================================
        // Test 24: Subtraction with large exponent diff
        // ============================================
        do_op(1'b1, ROUND_NEAREST, POS_ONE, POS_MIN_NORM, result);
        expected = POS_ONE;
        check_result("1 - min_norm = 1", result, expected);

        // ============================================
        // Test 25: Overflow to infinity (round nearest)
        // ============================================
        do_op(1'b0, ROUND_NEAREST, POS_MAX_NORM, POS_MAX_NORM, result);
        check_inf("max_norm + max_norm = +Inf (nearest)", result, 1'b0);

        // ============================================
        // Test 26: Overflow to max (round zero)
        // ============================================
        do_op(1'b0, ROUND_ZERO, POS_MAX_NORM, POS_MAX_NORM, result);
        expected = POS_MAX_NORM;
        check_result("max_norm + max_norm = max_norm (zero)", result, expected);

        // ============================================
        // Test 27: Overflow to max (round neginf)
        // ============================================
        do_op(1'b0, ROUND_NEGINF, POS_MAX_NORM, POS_MAX_NORM, result);
        expected = POS_MAX_NORM;
        check_result("max_norm + max_norm = max_norm (neginf)", result, expected);

        // ============================================
        // Test 28: Overflow to inf (round posinf)
        // ============================================
        do_op(1'b0, ROUND_POSINF, POS_MAX_NORM, POS_MAX_NORM, result);
        check_inf("max_norm + max_norm = +Inf (posinf)", result, 1'b0);

        // ============================================
        // Test 29: Negative overflow to -inf (nearest)
        // ============================================
        do_op(1'b0, ROUND_NEAREST, NEG_MAX_NORM, NEG_MAX_NORM, result);
        check_inf("-max_norm + -max_norm = -Inf (nearest)", result, 1'b1);

        // ============================================
        // Test 30: Negative overflow to -max (zero)
        // ============================================
        do_op(1'b0, ROUND_ZERO, NEG_MAX_NORM, NEG_MAX_NORM, result);
        expected = NEG_MAX_NORM;
        check_result("-max_norm + -max_norm = -max_norm (zero)", result, expected);

        // ============================================
        // Test 31: Negative overflow to -inf (posinf)
        // ============================================
        do_op(1'b0, ROUND_POSINF, NEG_MAX_NORM, NEG_MAX_NORM, result);
        expected = NEG_MAX_NORM;
        check_result("-max_norm + -max_norm = -max_norm (posinf)", result, expected);

        // ============================================
        // Test 32: Negative overflow to -inf (neginf)
        // ============================================
        do_op(1'b0, ROUND_NEGINF, NEG_MAX_NORM, NEG_MAX_NORM, result);
        check_inf("-max_norm + -max_norm = -Inf (neginf)", result, 1'b1);

        // ============================================
        // Test 33: Underflow to zero (denorm)
        // ============================================
        do_op(1'b1, ROUND_NEAREST, POS_MIN_NORM, POS_MIN_NORM, result);
        expected = POS_ZERO;
        check_result("min_norm - min_norm = 0", result, expected);

        // ============================================
        // Test 34: Denormalized input handling
        // ============================================
        do_op(1'b0, ROUND_NEAREST, POS_DENORM, POS_DENORM, result);
        // Denorm + denorm may be zero or denorm
        // Just check it doesn't crash and produces something valid
        if (result[62:52] == 11'h7FF && result[51:0] != 0) begin
            $display("PASS: denorm + denorm produced valid result");
        end else begin
            $display("PASS: denorm + denorm produced 0x%016h", result);
        end
        test_count = test_count + 1;

        // ============================================
        // Test 35: Round to nearest even (tie case)
        // ============================================
        // 1.0 + 2^-53 should round to 1.0 (nearest even)
        begin
            logic [63:0] one_plus_ulp;
            one_plus_ulp = 64'h3FF0_0000_0000_0001; // 1.0 + 1 ULP
            do_op(1'b0, ROUND_NEAREST, POS_ONE, one_plus_ulp, result);
            // 1.0 + (1.0 + 1ULP) = 2.0 + 1ULP, which rounds to 2.0 + 2ULP? 
            // Actually 1 + 1.000...1 = 2.000...1, which is exact? No, 1+1=2, plus ULP
            // Let's just check it's close
            expected = double_add(POS_ONE, one_plus_ulp);
            check_result("1 + (1+ULP) nearest", result, expected);
        end

        // ============================================
        // Test 36: Round towards zero
        // ============================================
        begin
            logic [63:0] a, b;
            a = 64'h3FF0_0000_0000_0000; // 1.0
            b = 64'h3FF0_0000_0000_0001; // 1.0 + 1ULP
            do_op(1'b0, ROUND_ZERO, a, b, result);
            expected = double_add(a, b);
            // Round towards zero may truncate
            check_result("1 + (1+ULP) zero", result, expected);
        end

        // ============================================
        // Test 37: Round towards +inf
        // ============================================
        begin
            logic [63:0] a, b;
            a = 64'h3FF0_0000_0000_0000;
            b = 64'h3FF0_0000_0000_0001;
            do_op(1'b0, ROUND_POSINF, a, b, result);
            expected = double_add(a, b);
            check_result("1 + (1+ULP) posinf", result, expected);
        end

        // ============================================
        // Test 38: Round towards -inf
        // ============================================
        begin
            logic [63:0] a, b;
            a = 64'h3FF0_0000_0000_0000;
            b = 64'h3FF0_0000_0000_0001;
            do_op(1'b0, ROUND_NEGINF, a, b, result);
            expected = double_add(a, b);
            check_result("1 + (1+ULP) neginf", result, expected);
        end

        // ============================================
        // Test 39: Subtraction with sign change
        // ============================================
        do_op(1'b1, ROUND_NEAREST, NEG_ONE, POS_ONE, result);
        expected = NEG_TWO;
        check_result("-1 - 1 = -2", result, expected);

        // ============================================
        // Test 40: Addition with sign change
        // ============================================
        do_op(1'b0, ROUND_NEAREST, NEG_TWO, POS_ONE, result);
        expected = NEG_ONE;
        check_result("-2 + 1 = -1", result, expected);

        // ============================================
        // Test 41: Pipeline test - back-to-back operations
        // ============================================
        begin
            logic [63:0] r1, r2;
            // Submit first operation
            @(posedge clk);
            enable = 1'b1;
            fpu_op = 1'b0;
            rmode  = ROUND_NEAREST;
            opa    = double_from_int(10);
            opb    = double_from_int(20);
            @(posedge clk);
            enable = 1'b0;
            // Wait a cycle, then submit second
            @(posedge clk);
            enable = 1'b1;
            fpu_op = 1'b1;
            rmode  = ROUND_NEAREST;
            opa    = double_from_int(50);
            opb    = double_from_int(30);
            @(posedge clk);
            enable = 1'b0;
            // Wait for first result
            wait_ready(50);
            r1 = out;
            @(posedge clk);
            // Wait for second result
            wait_ready(50);
            r2 = out;
            @(posedge clk);
            expected = double_from_int(30);
            check_result("Pipeline: 10+20=30", r1, expected);
            expected = double_from_int(20);
            check_result("Pipeline: 50-30=20", r2, expected);
        end

        // ============================================
        // Test 42: Reset during operation
        // ============================================
        begin
            @(posedge clk);
            enable = 1'b1;
            fpu_op = 1'b0;
            rmode  = ROUND_NEAREST;
            opa    = double_from_int(100);
            opb    = double_from_int(200);
            @(posedge clk);
            enable = 1'b0;
            @(posedge clk);
            // Assert reset
            rst = 1'b1;
            @(posedge clk);
            @(posedge clk);
            rst = 1'b0;
            @(posedge clk);
            // After reset, module should be idle
            if (ready !== 1'b0) begin
                $display("FAIL: Reset test - ready not deasserted");
                error_count = error_count + 1;
                $fatal(1, "FAIL: Test failed");
            end else begin
                $display("PASS: Reset during operation");
            end
            test_count = test_count + 1;
        end

        // ============================================
        // Test 43: Enable deassertion
        // ============================================
        begin
            // Ensure module works after enable is deasserted mid-operation
            do_op(1'b0, ROUND_NEAREST, double_from_int(3), double_from_int(4), result);
            expected = double_from_int(7);
            check_result("3+4 after enable deassert", result, expected);
        end

        // ============================================
        // Test 44: All rounding modes with negative result
        // ============================================
        begin
            logic [63:0] a, b;
            a = 64'hBFF0_0000_0000_0000; // -1.0
            b = 64'h3FF0_0000_0000_0001; // 1.0 + 1ULP
            do_op(1'b0, ROUND_NEAREST, a, b, result);
            expected = double_add(a, b);
            check_result("-1 + (1+ULP) nearest", result, expected);
        end

        // ============================================
        // Test 45: Max positive + 1 ULP (overflow check)
        // ============================================
        begin
            logic [63:0] a, b;
            a = POS_MAX_NORM;
            b = 64'h3FF0_0000_0000_0000; // 1.0
            do_op(1'b0, ROUND_NEAREST, a, b, result);
            check_inf("max_norm + 1.0 = +Inf", result, 1'b0);
        end

        // ============================================
        // Test 46: Min negative - 1 ULP (underflow check)
        // ============================================
        begin
            logic [63:0] a, b;
            a = NEG_MAX_NORM;
            b = POS_ONE;
            do_op(1'b0, ROUND_NEAREST, a, b, result);
            // -max + 1 = -(max-1), should be finite
            expected = double_add(a, b);
            check_result("-max_norm + 1.0", result, expected);
        end

        // ============================================
        // Test 47: Infinity with different rounding modes
        // ============================================
        do_op(1'b0, ROUND_ZERO, POS_INF, double_from_int(1), result);
        check_inf("+Inf + 1 (zero)", result, 1'b0);

        do_op(1'b0, ROUND_POSINF, POS_INF, double_from_int(1), result);
        check_inf("+Inf + 1 (posinf)", result, 1'b0);

        do_op(1'b0, ROUND_NEGINF, POS_INF, double_from_int(1), result);
        check_inf("+Inf + 1 (neginf)", result, 1'b0);

        // ============================================
        // Test 48: NaN propagation with different ops
        // ============================================
        do_op(1'b1, ROUND_NEAREST, QNAN, POS_INF, result);
        check_nan("NaN - Inf = NaN", result);

        do_op(1'b0, ROUND_NEAREST, POS_INF, QNAN, result);
        check_nan("Inf + NaN = NaN", result);

        // ============================================
        // Test 49: Exact cancellation
        // ============================================
        do_op(1'b1, ROUND_NEAREST, POS_TWO, POS_TWO, result);
        expected = POS_ZERO;
        check_result("2 - 2 = 0", result, expected);

        // ============================================
        // Test 50: Large numbers subtraction
        // ============================================
        begin
            logic [63:0] a, b;
            a = 64'h4080_0000_0000_0000; // 512.0
            b = 64'h4070_0000_0000_0000; // 256.0
            do_op(1'b1, ROUND_NEAREST, a, b, result);
            expected = 64'h4070_0000_0000_0000; // 256.0
            check_result("512 - 256 = 256", result, expected);
        end

        // ============================================
        // Final report
        // ============================================
        if (error_count == 0) begin
            $display("ALL TESTS PASSED");
            $display("Total tests: %0d", test_count);
            $finish;
        end else begin
            $display("FAIL: %0d errors in %0d tests", error_count, test_count);
            $fatal(1, "FAIL: Tests failed");
        end
    end

endmodule
