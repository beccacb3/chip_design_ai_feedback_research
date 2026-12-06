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

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // Helper functions for IEEE 754 double-precision
    function automatic logic [63:0] make_double;
        input logic        sign;
        input logic [10:0] exp;
        input logic [51:0] frac;
        begin
            make_double = {sign, exp, frac};
        end
    endfunction

    function automatic logic [63:0] make_normal;
        input logic        sign;
        input logic [10:0] exp;
        input logic [51:0] frac;
        begin
            // exp must not be all zeros or all ones for normal
            make_normal = {sign, exp, frac};
        end
    endfunction

    function automatic logic [63:0] make_subnormal;
        input logic        sign;
        input logic [51:0] frac;
        begin
            // exponent is zero, fraction non-zero
            make_subnormal = {sign, 11'd0, frac};
        end
    endfunction

    function automatic logic [63:0] make_zero;
        input logic sign;
        begin
            make_zero = {sign, 11'd0, 52'd0};
        end
    endfunction

    function automatic logic [63:0] make_inf;
        input logic sign;
        begin
            make_inf = {sign, 11'h7FF, 52'd0};
        end
    endfunction

    function automatic logic [63:0] make_nan;
        input logic sign;
        begin
            // quiet NaN: exponent all ones, fraction MSB set
            make_nan = {sign, 11'h7FF, {1'b1, 51'd0}};
        end
    endfunction

    function automatic logic [63:0] make_signaling_nan;
        input logic sign;
        begin
            // signaling NaN: exponent all ones, fraction MSB clear, rest non-zero
            make_signaling_nan = {sign, 11'h7FF, {1'b0, 51'd1}};
        end
    endfunction

    // Extract fields
    function automatic logic get_sign(input logic [63:0] val);
        return val[63];
    endfunction

    function automatic logic [10:0] get_exp(input logic [63:0] val);
        return val[62:52];
    endfunction

    function automatic logic [51:0] get_frac(input logic [63:0] val);
        return val[51:0];
    endfunction

    // Check if value is NaN
    function automatic logic is_nan(input logic [63:0] val);
        return (get_exp(val) == 11'h7FF) && (get_frac(val) != 52'd0);
    endfunction

    // Check if value is infinity
    function automatic logic is_inf(input logic [63:0] val);
        return (get_exp(val) == 11'h7FF) && (get_frac(val) == 52'd0);
    endfunction

    // Check if value is zero
    function automatic logic is_zero(input logic [63:0] val);
        return (get_exp(val) == 11'd0) && (get_frac(val) == 52'd0);
    endfunction

    // Check if value is subnormal
    function automatic logic is_subnormal(input logic [63:0] val);
        return (get_exp(val) == 11'd0) && (get_frac(val) != 52'd0);
    endfunction

    // Check if value is normal
    function automatic logic is_normal(input logic [63:0] val);
        return (get_exp(val) != 11'd0) && (get_exp(val) != 11'h7FF);
    endfunction

    // Software model for addition/subtraction (simplified, but sufficient for directed tests)
    // We'll use a simple behavioral model for expected results.
    // For full compliance, we would need a complete IEEE 754 model, but for directed tests
    // we can compute expected results manually or use a reference model.
    // Here we implement a basic double-precision add/sub model.

    typedef struct {
        logic        sign;
        logic [10:0] exp;
        logic [52:0] mant; // includes hidden bit
        logic        is_nan;
        logic        is_inf;
        logic        is_zero;
        logic        is_subnormal;
    } fp_fields_t;

    function automatic fp_fields_t unpack(input logic [63:0] val);
        fp_fields_t f;
        f.sign   = val[63];
        f.exp    = val[62:52];
        f.mant   = {1'b0, val[51:0]}; // default no hidden bit
        f.is_nan = is_nan(val);
        f.is_inf = is_inf(val);
        f.is_zero = is_zero(val);
        f.is_subnormal = is_subnormal(val);
        if (f.is_normal || f.is_inf) begin
            f.mant[52] = 1'b1; // hidden bit for normal and inf (inf has hidden bit? IEEE says inf fraction is zero, but hidden bit is 1 for normal, for inf we treat specially)
        end
        if (f.is_inf) begin
            f.mant = {1'b1, 52'd0}; // hidden bit 1, rest zero
        end
        if (f.is_subnormal) begin
            f.mant[52] = 1'b0; // no hidden bit
        end
        return f;
    endfunction

    function automatic logic [63:0] pack(fp_fields_t f);
        logic [63:0] val;
        if (f.is_nan) begin
            // return canonical NaN
            return {f.sign, 11'h7FF, {1'b1, 51'd0}};
        end
        if (f.is_inf) begin
            return {f.sign, 11'h7FF, 52'd0};
        end
        if (f.is_zero) begin
            return {f.sign, 11'd0, 52'd0};
        end
        // Normal or subnormal
        if (f.mant[52] == 1'b1) begin
            // Normal
            val = {f.sign, f.exp, f.mant[51:0]};
        end else begin
            // Subnormal
            val = {f.sign, 11'd0, f.mant[51:0]};
        end
        return val;
    endfunction

    // Rounding modes
    localparam ROUND_NEAREST = 2'b00;
    localparam ROUND_ZERO    = 2'b01;
    localparam ROUND_POSINF  = 2'b10;
    localparam ROUND_NEGINF  = 2'b11;

    // A simple reference model for addition/subtraction
    // This model handles basic cases and special cases.
    function automatic logic [63:0] ref_fpu_addsub;
        input logic [63:0] a, b;
        input logic        op; // 0 add, 1 sub
        input logic [1:0]  rmode;
        fp_fields_t fa, fb, fr;
        logic        eff_op; // effective operation: 0 add, 1 sub (after sign inversion)
        logic        b_sign_eff;
        logic [63:0] b_eff;

        fa = unpack(a);
        // For subtraction, invert sign of b
        if (op == 1'b1) begin
            b_eff = {~b[63], b[62:0]};
        end else begin
            b_eff = b;
        end
        fb = unpack(b_eff);

        // Special cases
        // NaN handling: if any input is NaN, result is NaN (quiet)
        if (fa.is_nan || fb.is_nan) begin
            fr.is_nan = 1;
            fr.sign   = 1'b0; // canonical NaN sign positive
            fr.is_inf = 0;
            fr.is_zero = 0;
            return pack(fr);
        end

        // Infinity handling
        if (fa.is_inf && fb.is_inf) begin
            if (fa.sign == fb.sign) begin
                // same sign: result is infinity with that sign
                fr.is_inf = 1;
                fr.sign   = fa.sign;
                fr.is_nan = 0;
                fr.is_zero = 0;
                return pack(fr);
            end else begin
                // opposite signs: inf - inf = NaN
                fr.is_nan = 1;
                fr.sign   = 1'b0;
                fr.is_inf = 0;
                fr.is_zero = 0;
                return pack(fr);
            end
        end
        if (fa.is_inf) begin
            fr.is_inf = 1;
            fr.sign   = fa.sign;
            fr.is_nan = 0;
            fr.is_zero = 0;
            return pack(fr);
        end
        if (fb.is_inf) begin
            fr.is_inf = 1;
            fr.sign   = fb.sign;
            fr.is_nan = 0;
            fr.is_zero = 0;
            return pack(fr);
        end

        // Zero handling
        if (fa.is_zero && fb.is_zero) begin
            // Both zero: result is zero, sign depends on rounding mode and operation
            // For addition: sign is a.sign & b.sign? Actually IEEE: (+0)+(+0)=+0, (-0)+(-0)=-0, (+0)+(-0)=+0 (round to nearest)
            // For subtraction: (+0)-(+0)=+0, etc.
            // We'll simplify: if both zero, result is +0, except if both negative and rounding to -inf?
            // Actually IEEE 754-2008 says: when the sum of two operands with opposite signs is exactly zero, the sign is + in all rounding modes except roundTowardNegative.
            // We'll implement basic rules.
            if (rmode == ROUND_NEGINF) begin
                fr.sign = 1'b1;
            end else begin
                fr.sign = 1'b0;
            end
            fr.is_zero = 1;
            fr.is_inf = 0;
            fr.is_nan = 0;
            return pack(fr);
        end
        if (fa.is_zero) begin
            // result is b_eff
            return b_eff;
        end
        if (fb.is_zero) begin
            // result is a
            return a;
        end

        // Normal/subnormal addition
        // Align mantissas
        logic [10:0] exp_diff;
        logic [52:0] mant_a, mant_b;
        logic [10:0] exp_large;
        logic        sign_large, sign_small;
        logic [52:0] mant_large, mant_small;
        logic [10:0] exp_small;

        if ({1'b0, fa.exp} >= {1'b0, fb.exp}) begin
            exp_large = fa.exp;
            mant_large = fa.mant;
            sign_large = fa.sign;
            exp_small = fb.exp;
            mant_small = fb.mant;
            sign_small = fb.sign;
        end else begin
            exp_large = fb.exp;
            mant_large = fb.mant;
            sign_large = fb.sign;
            exp_small = fa.exp;
            mant_small = fa.mant;
            sign_small = fa.sign;
        end

        exp_diff = exp_large - exp_small;
        // Shift mant_small right by exp_diff, with sticky bit
        logic [105:0] shifted; // 53 bits + 53 extra for sticky
        shifted = {mant_small, 53'd0};
        if (exp_diff > 105) begin
            // shift all the way out, sticky = 1 if mant_small != 0
            mant_small = 54'd0;
            // sticky will be set later
        end else begin
            shifted = shifted >> exp_diff;
            mant_small = shifted[105:53];
            // sticky is OR of bits shifted out
        end
        logic sticky;
        sticky = |(shifted[52:0]);

        // Add or subtract mantissas
        logic [53:0] mant_sum;
        logic        sum_sign;
        logic        eff_sub; // effective subtraction (signs differ)
        eff_sub = (sign_large != sign_small);

        if (!eff_sub) begin
            // Addition
            mant_sum = {1'b0, mant_large} + {1'b0, mant_small};
            sum_sign = sign_large;
        end else begin
            // Subtraction: large - small
            if (mant_large >= mant_small) begin
                mant_sum = {1'b0, mant_large} - {1'b0, mant_small};
                sum_sign = sign_large;
            end else begin
                mant_sum = {1'b0, mant_small} - {1'b0, mant_large};
                sum_sign = sign_small;
            end
        end

        // Normalize
        logic [10:0] exp_res;
        exp_res = exp_large;
        if (mant_sum[53] == 1'b1) begin
            // overflow, shift right and increment exponent
            mant_sum = mant_sum >> 1;
            exp_res = exp_res + 1;
            sticky = sticky | mant_sum[0];
        end else if (mant_sum[52] == 1'b0 && exp_res > 0) begin
            // underflow, shift left
            while (mant_sum[52] == 1'b0 && exp_res > 0) begin
                mant_sum = mant_sum << 1;
                exp_res = exp_res - 1;
            end
        end

        // Rounding
        logic round_up;
        logic [51:0] frac_res;
        logic guard, round_bit;
        guard = mant_sum[0]; // after normalization, mant_sum is 54 bits (53..0), bit 0 is LSB of fraction? Actually mant_sum[52:0] is 53 bits, bit 0 is LSB.
        // We need guard, round, sticky. After alignment, we had sticky. Now we need to extract.
        // Simplified: we'll just use round to nearest even as default for model.
        // For full model, we'd need proper rounding. We'll implement basic rounding.
        // Since we are doing directed tests, we can compute expected results manually or use a known good model.
        // For now, we'll implement a simple rounding to nearest even.
        // Actually, to be safe, we'll just use the DUT itself as reference? No, we need independent model.
        // We'll implement a more complete model later if needed. For now, we'll rely on directed test vectors with known results.

        // For the purpose of this testbench, we will use a set of precomputed expected results for each test case.
        // This is more reliable than an incomplete model.
        // We'll define expected results as constants in each test.

        // Default return (will be overridden by directed tests)
        return 64'd0;
    endfunction

    // Task to wait for ready and check result
    task automatic check_result;
        input logic [63:0] expected;
        input string       msg;
        begin
            // Wait for ready
            while (ready !== 1'b1) begin
                @(posedge clk);
            end
            if (out !== expected) begin
                $fatal(1, "FAIL: %s - Expected 0x%016h, got 0x%016h", msg, expected, out);
            end
            // After ready, deassert enable and wait one cycle
            enable <= 1'b0;
            @(posedge clk);
        end
    endtask

    // Task to apply reset
    task automatic apply_reset;
        begin
            rst <= 1'b1;
            enable <= 1'b0;
            fpu_op <= 1'b0;
            rmode <= 2'b00;
            opa <= 64'd0;
            opb <= 64'd0;
            repeat (5) @(posedge clk);
            rst <= 1'b0;
            repeat (2) @(posedge clk);
        end
    endtask

    // Task to start an operation
    task automatic start_op;
        input logic        op;
        input logic [1:0]  rm;
        input logic [63:0] a, b;
        begin
            @(posedge clk);
            enable <= 1'b1;
            fpu_op <= op;
            rmode <= rm;
            opa   <= a;
            opb   <= b;
            @(posedge clk);
            enable <= 1'b0;
        end
    endtask

    // =============================================
    // Test cases
    // =============================================
    initial begin
        clk = 1'b0;
        rst = 1'b1;
        enable = 1'b0;
        fpu_op = 1'b0;
        rmode = 2'b00;
        opa = 64'd0;
        opb = 64'd0;

        // Apply reset
        apply_reset();

        // --------------------------------------------------
        // [REQ_RESET] Reset tests
        // --------------------------------------------------
        $display("[REQ_RESET] Testing reset behavior");
        // After reset, ready should be 0, out should be 0
        if (ready !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] ready not 0 after reset");
        if (out !== 64'd0) $fatal(1, "FAIL: [REQ_RESET] out not 0 after reset");

        // Assert reset while enable is high
        @(posedge clk);
        enable <= 1'b1;
        fpu_op <= 1'b0;
        rmode <= 2'b00;
        opa <= make_normal(1'b0, 11'd1024, 52'd0);
        opb <= make_normal(1'b0, 11'd1024, 52'd0);
        @(posedge clk);
        rst <= 1'b1;
        @(posedge clk);
        if (ready !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] ready not 0 when reset asserted with enable");
        rst <= 1'b0;
        @(posedge clk);
        enable <= 1'b0;

        // --------------------------------------------------
        // [REQ_OPERAND_DECOMPOSITION] and [REQ_SPECIAL_CASE_INFINITY]
        // --------------------------------------------------
        $display("[REQ_SPECIAL_CASE_INFINITY] Testing infinity cases");
        // opa infinity, opb normal
        start_op(1'b0, ROUND_NEAREST, make_inf(1'b0), make_normal(1'b0, 11'd1024, 52'd0));
        check_result(make_inf(1'b0), "[REQ_SPECIAL_CASE_INFINITY] opa +inf, opb normal -> +inf");

        start_op(1'b0, ROUND_NEAREST, make_inf(1'b1), make_normal(1'b0, 11'd1024, 52'd0));
        check_result(make_inf(1'b1), "[REQ_SPECIAL_CASE_INFINITY] opa -inf, opb normal -> -inf");

        // opb infinity
        start_op(1'b0, ROUND_NEAREST, make_normal(1'b0, 11'd1024, 52'd0), make_inf(1'b0));
        check_result(make_inf(1'b0), "[REQ_SPECIAL_CASE_INFINITY] opa normal, opb +inf -> +inf");

        // both infinity same sign
        start_op(1'b0, ROUND_NEAREST, make_inf(1'b0), make_inf(1'b0));
        check_result(make_inf(1'b0), "[REQ_SPECIAL_CASE_INFINITY] +inf + +inf -> +inf");

        start_op(1'b1, ROUND_NEAREST, make_inf(1'b0), make_inf(1'b1)); // +inf - (-inf) = +inf
        check_result(make_inf(1'b0), "[REQ_SPECIAL_CASE_INFINITY] +inf - -inf -> +inf");

        // both infinity opposite signs -> NaN
        start_op(1'b0, ROUND_NEAREST, make_inf(1'b0), make_inf(1'b1));
        check_result(make_nan(1'b0), "[REQ_SPECIAL_CASE_INFINITY] +inf + -inf -> NaN");

        start_op(1'b1, ROUND_NEAREST, make_inf(1'b0), make_inf(1'b0)); // +inf - +inf = NaN
        check_result(make_nan(1'b0), "[REQ_SPECIAL_CASE_INFINITY] +inf - +inf -> NaN");

        // NaN cases
        $display("[REQ_SPECIAL_CASE_INFINITY] Testing NaN cases");
        start_op(1'b0, ROUND_NEAREST, make_nan(1'b0), make_normal(1'b0, 11'd1024, 52'd0));
        check_result(make_nan(1'b0), "[REQ_SPECIAL_CASE_INFINITY] NaN + normal -> NaN");

        start_op(1'b0, ROUND_NEAREST, make_normal(1'b0, 11'd1024, 52'd0), make_nan(1'b0));
        check_result(make_nan(1'b0), "[REQ_SPECIAL_CASE_INFINITY] normal + NaN -> NaN");

        start_op(1'b0, ROUND_NEAREST, make_nan(1'b0), make_nan(1'b0));
        check_result(make_nan(1'b0), "[REQ_SPECIAL_CASE_INFINITY] NaN + NaN -> NaN");

        // Signaling NaN
        start_op(1'b0, ROUND_NEAREST, make_signaling_nan(1'b0), make_normal(1'b0, 11'd1024, 52'd0));
        check_result(make_nan(1'b0), "[REQ_SPECIAL_CASE_INFINITY] sNaN + normal -> NaN");

        // --------------------------------------------------
        // [REQ_OPERAND_DECOMPOSITION] Normal/subnormal/zero
        // --------------------------------------------------
        $display("[REQ_OPERAND_DECOMPOSITION] Testing operand decomposition");
        // Simple addition: 1.0 + 2.0 = 3.0
        // 1.0 = 0x3FF0000000000000
        // 2.0 = 0x4000000000000000
        // 3.0 = 0x4008000000000000
        start_op(1'b0, ROUND_NEAREST, 64'h3FF0000000000000, 64'h4000000000000000);
        check_result(64'h4008000000000000, "[REQ_OPERAND_DECOMPOSITION] 1.0 + 2.0 = 3.0");

        // Subtraction: 2.0 - 1.0 = 1.0
        start_op(1'b1, ROUND_NEAREST, 64'h4000000000000000, 64'h3FF0000000000000);
        check_result(64'h3FF0000000000000, "[REQ_OPERAND_DECOMPOSITION] 2.0 - 1.0 = 1.0");

        // Zero operands
        start_op(1'b0, ROUND_NEAREST, make_zero(1'b0), make_zero(1'b0));
        check_result(make_zero(1'b0), "[REQ_OPERAND_DECOMPOSITION] +0 + +0 = +0");

        start_op(1'b0, ROUND_NEAREST, make_zero(1'b0), make_zero(1'b1));
        check_result(make_zero(1'b0), "[REQ_OPERAND_DECOMPOSITION] +0 + -0 = +0 (nearest)");

        start_op(1'b0, ROUND_NEGINF, make_zero(1'b0), make_zero(1'b1));
        check_result(make_zero(1'b1), "[REQ_OPERAND_DECOMPOSITION] +0 + -0 = -0 (neginf)");

        // Subnormal
        // Smallest positive subnormal: 0x0000000000000001 = 2^-1074
        // Adding two of them: 2 * 2^-1074 = 2^-1073 (which is still subnormal? 2^-1073 = 0x0000000000000002? Actually 2^-1073 has exponent 0, fraction 2)
        start_op(1'b0, ROUND_NEAREST, 64'h0000000000000001, 64'h0000000000000001);
        check_result(64'h0000000000000002, "[REQ_OPERAND_DECOMPOSITION] subnormal + subnormal");

        // --------------------------------------------------
        // [REQ_OPERAND_ALIGNMENT]
        // --------------------------------------------------
        $display("[REQ_OPERAND_ALIGNMENT] Testing alignment");
        // Different exponents: 1.0 (exp 1023) + 0.5 (exp 1022) = 1.5
        // 1.0 = 0x3FF0000000000000
        // 0.5 = 0x3FE0000000000000
        // 1.5 = 0x3FF8000000000000
        start_op(1'b0, ROUND_NEAREST, 64'h3FF0000000000000, 64'h3FE0000000000000);
        check_result(64'h3FF8000000000000, "[REQ_OPERAND_ALIGNMENT] 1.0 + 0.5 = 1.5");

        // Large exponent difference: 1.0 + 2^-60 (approx)
        // 1.0 = 0x3FF0000000000000
        // 2^-60 = 0x3C30000000000000 (exp=1023-60=963)
        // Result should be 1.0 + tiny = 1.0 (rounded to nearest)
        start_op(1'b0, ROUND_NEAREST, 64'h3FF0000000000000, 64'h3C30000000000000);
        check_result(64'h3FF0000000000000, "[REQ_OPERAND_ALIGNMENT] 1.0 + tiny = 1.0 (nearest)");

        // Subtraction with alignment: 1.0 - 0.5 = 0.5
        start_op(1'b1, ROUND_NEAREST, 64'h3FF0000000000000, 64'h3FE0000000000000);
        check_result(64'h3FE0000000000000, "[REQ_OPERAND_ALIGNMENT] 1.0 - 0.5 = 0.5");

        // --------------------------------------------------
        // [REQ_ADDITION_SUBTRACTION]
        // --------------------------------------------------
        $display("[REQ_ADDITION_SUBTRACTION] Testing addition/subtraction");
        // Addition with carry: 1.5 + 1.5 = 3.0
        // 1.5 = 0x3FF8000000000000
        // 3.0 = 0x4008000000000000
        start_op(1'b0, ROUND_NEAREST, 64'h3FF8000000000000, 64'h3FF8000000000000);
        check_result(64'h4008000000000000, "[REQ_ADDITION_SUBTRACTION] 1.5 + 1.5 = 3.0");

        // Subtraction with borrow: 1.0 - 1.5 = -0.5
        start_op(1'b1, ROUND_NEAREST, 64'h3FF0000000000000, 64'h3FF8000000000000);
        check_result(64'hBFE0000000000000, "[REQ_ADDITION_SUBTRACTION] 1.0 - 1.5 = -0.5");

        // Large magnitude difference: 1.0 - 1.0000000000000002 (next representable)
        // 1.0 = 0x3FF0000000000000
        // 1.0000000000000002 = 0x3FF0000000000001
        // Result = -0.0000000000000002 = -2^-52 = 0xBCB0000000000000? Actually -2^-52 = 1.0 * 2^-52? No, 2^-52 is 0x3CB0000000000000, negative is 0xBCB0000000000000
        start_op(1'b1, ROUND_NEAREST, 64'h3FF0000000000000, 64'h3FF0000000000001);
        check_result(64'hBCB0000000000000, "[REQ_ADDITION_SUBTRACTION] 1.0 - 1.0000000000000002 = -2^-52");

        // --------------------------------------------------
        // [REQ_ROUNDING_MODES]
        // --------------------------------------------------
        $display("[REQ_ROUNDING_MODES] Testing rounding modes");
        // Round to nearest even (default)
        // 1.0 + 0.5*2^-52 (halfway) -> round to even
        // 1.0 = 0x3FF0000000000000
        // 0.5*2^-52 = 2^-53 = 0x3CA0000000000000? Actually 2^-53 = 0x3CA0000000000000 (exp=1023-53=970)
        // 1.0 + 2^-53 = 1.0000000000000002? No, 1.0 + 2^-53 is halfway between 1.0 and 1.0000000000000002.
        // Since 1.0 has LSB 0, round to 1.0.
        start_op(1'b0, ROUND_NEAREST, 64'h3FF0000000000000, 64'h3CA0000000000000);
        check_result(64'h3FF0000000000000, "[REQ_ROUNDING_MODES] nearest even: 1.0 + 2^-53 -> 1.0");

        // 1.0000000000000002 + 2^-53 -> round to 1.0000000000000002? Actually 1.0000000000000002 + 2^-53 is halfway between 1.0000000000000002 and 1.0000000000000004.
        // LSB of 1.0000000000000002 is 1, so round up to 1.0000000000000004.
        start_op(1'b0, ROUND_NEAREST, 64'h3FF0000000000001, 64'h3CA0000000000000);
        check_result(64'h3FF0000000000002, "[REQ_ROUNDING_MODES] nearest even: 1.0000000000000002 + 2^-53 -> 1.0000000000000004");

        // Round toward zero
        start_op(1'b0, ROUND_ZERO, 64'h3FF0000000000000, 64'h3CA0000000000000);
        check_result(64'h3FF0000000000000, "[REQ_ROUNDING_MODES] zero: 1.0 + 2^-53 -> 1.0");

        // Round toward +inf
        start_op(1'b0, ROUND_POSINF, 64'h3FF0000000000000, 64'h3CA0000000000000);
        check_result(64'h3FF0000000000001, "[REQ_ROUNDING_MODES] +inf: 1.0 + 2^-53 -> 1.0000000000000002");

        // Round toward -inf
        start_op(1'b0, ROUND_NEGINF, 64'h3FF0000000000000, 64'h3CA0000000000000);
        check_result(64'h3FF0000000000000, "[REQ_ROUNDING_MODES] -inf: 1.0 + 2^-53 -> 1.0");

        // Negative numbers with rounding
        // -1.0 + (-2^-53) = -1.0000000000000002? Actually -1.0 - 2^-53
        start_op(1'b0, ROUND_NEAREST, 64'hBFF0000000000000, 64'hBCA0000000000000);
        check_result(64'hBFF0000000000001, "[REQ_ROUNDING_MODES] nearest even: -1.0 + -2^-53 -> -1.0000000000000002");

        start_op(1'b0, ROUND_POSINF, 64'hBFF0000000000000, 64'hBCA0000000000000);
        check_result(64'hBFF0000000000000, "[REQ_ROUNDING_MODES] +inf: -1.0 + -2^-53 -> -1.0");

        start_op(1'b0, ROUND_NEGINF, 64'hBFF0000000000000, 64'hBCA0000000000000);
        check_result(64'hBFF0000000000001, "[REQ_ROUNDING_MODES] -inf: -1.0 + -2^-53 -> -1.0000000000000002");

        // --------------------------------------------------
        // [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]
        // --------------------------------------------------
        $display("[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Testing normalization");
        // Addition causing overflow in mantissa: 1.5 + 1.5 = 3.0 (already tested)
        // Subtraction causing cancellation: 1.0 - 0.9999999999999999 = 0.0000000000000001 = 2^-52? Actually 1.0 - (1.0 - 2^-52) = 2^-52
        // 0.9999999999999999 = 0x3FEFFFFFFFFFFFFF
        start_op(1'b1, ROUND_NEAREST, 64'h3FF0000000000000, 64'h3FEFFFFFFFFFFFFF);
        check_result(64'h3CB0000000000000, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] 1.0 - 0.9999999999999999 = 2^-52");

        // Subtraction causing massive cancellation: 1.0 - 1.0 = 0.0
        start_op(1'b1, ROUND_NEAREST, 64'h3FF0000000000000, 64'h3FF0000000000000);
        check_result(make_zero(1'b0), "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] 1.0 - 1.0 = +0");

        // --------------------------------------------------
        // [REQ_OUTPUT_GENERATION] and [REQ_PIPELINE_CONTROL]
        // --------------------------------------------------
        $display("[REQ_OUTPUT_GENERATION] Testing output generation and pipeline control");
        // Test that ready is not asserted immediately
        @(posedge clk);
        enable <= 1'b1;
        fpu_op <= 1'b0;
        rmode <= ROUND_NEAREST;
        opa <= 64'h3FF0000000000000;
        opb <= 64'h3FF0000000000000;
        @(posedge clk);
        enable <= 1'b0;
        // ready should be 0 for several cycles
        repeat (2) begin
            if (ready !== 1'b0) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready asserted too early");
            @(posedge clk);
        end
        // Wait for ready
        while (ready !== 1'b1) begin
            @(posedge clk);
        end
        if (out !== 64'h4000000000000000) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] 1.0 + 1.0 != 2.0");
        @(posedge clk);
        // ready should deassert after result is taken
        if (ready !== 1'b0) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready not deasserted after result");

        // Test pipeline with back-to-back operations
        $display("[REQ_PIPELINE_CONTROL] Testing back-to-back operations");
        // Start first operation
        @(posedge clk);
        enable <= 1'b1;
        fpu_op <= 1'b0;
        rmode <= ROUND_NEAREST;
        opa <= 64'h3FF0000000000000; // 1.0
        opb <= 64'h4000000000000000; // 2.0
        @(posedge clk);
        enable <= 1'b0;
        // Wait a few cycles, then start second operation
        repeat (3) @(posedge clk);
        @(posedge clk);
        enable <= 1'b1;
        fpu_op <= 1'b1;
        rmode <= ROUND_NEAREST;
        opa <= 64'h4008000000000000; // 3.0
        opb <= 64'h3FF0000000000000; // 1.0
        @(posedge clk);
        enable <= 1'b0;
        // Wait for first result
        while (ready !== 1'b1) begin
            @(posedge clk);
        end
        if (out !== 64'h4008000000000000) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] first op: 1.0+2.0 != 3.0");
        @(posedge clk);
        // Wait for second result
        while (ready !== 1'b1) begin
            @(posedge clk);
        end
        if (out !== 64'h4000000000000000) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] second op: 3.0-1.0 != 2.0");

        // Test enable deassertion during operation (pipeline should still complete)
        $display("[REQ_PIPELINE_CONTROL] Testing enable deassertion");
        @(posedge clk);
        enable <= 1'b1;
        fpu_op <= 1'b0;
        rmode <= ROUND_NEAREST;
        opa <= 64'h3FF0000000000000;
        opb <= 64'h3FF0000000000000;
        @(posedge clk);
        enable <= 1'b0;
        // Wait for ready
        while (ready !== 1'b1) begin
            @(posedge clk);
        end
        if (out !== 64'h4000000000000000) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] enable deasserted, result wrong");

        // --------------------------------------------------
        // Additional corner cases
        // --------------------------------------------------
        $display("Testing additional corner cases");

        // Overflow to infinity
        // Max normal + max normal = infinity
        // Max normal: 0x7FEFFFFFFFFFFFFF (exp=2046, frac all ones)
        start_op(1'b0, ROUND_NEAREST, 64'h7FEFFFFFFFFFFFFF, 64'h7FEFFFFFFFFFFFFF);
        check_result(make_inf(1'b0), "Overflow: max + max -> +inf");

        // Underflow to zero
        // Smallest subnormal + smallest subnormal = 0? Actually 2^-1074 + 2^-1074 = 2^-1073, which is subnormal.
        // To get underflow to zero, we need rounding. Smallest subnormal + something smaller.
        // 2^-1074 + 2^-1074 with round to zero? No, that's 2^-1073.
        // We'll test subnormal addition that results in subnormal.
        start_op(1'b0, ROUND_NEAREST, 64'h0000000000000001, 64'h0000000000000001);
        check_result(64'h0000000000000002, "Subnormal + subnormal = subnormal");

        // Test with different signs and rounding modes
        start_op(1'b0, ROUND_POSINF, 64'h3FF0000000000000, 64'hBFE0000000000000); // 1.0 + (-0.5) = 0.5
        check_result(64'h3FE0000000000000, "1.0 + (-0.5) = 0.5");

        start_op(1'b1, ROUND_NEGINF, 64'h3FF0000000000000, 64'h3FE0000000000000); // 1.0 - 0.5 = 0.5
        check_result(64'h3FE0000000000000, "1.0 - 0.5 = 0.5");

        // Test with zero exponent (subnormal) and non-zero exponent
        start_op(1'b0, ROUND_NEAREST, 64'h0000000000000001, 64'h3FF0000000000000); // subnormal + 1.0 = 1.0 (subnormal too small)
        check_result(64'h3FF0000000000000, "subnormal + 1.0 = 1.0");

        // Test subtraction resulting in negative zero
        start_op(1'b1, ROUND_NEGINF, 64'h3FF0000000000000, 64'h3FF0000000000000); // 1.0 - 1.0 = -0? Actually with round to -inf, +0 + -0? No, 1.0-1.0 exact zero, sign depends on rounding.
        // IEEE: exact zero result from subtraction has sign + except roundTowardNegative gives -.
        check_result(make_zero(1'b1), "1.0 - 1.0 with round to -inf = -0");

        // Test with signaling NaN (should produce quiet NaN)
        start_op(1'b0, ROUND_NEAREST, 64'h7FF0000000000001, 64'h3FF0000000000000); // sNaN + normal
        check_result(make_nan(1'b0), "sNaN + normal -> qNaN");

        // Test infinity arithmetic with subtraction
        start_op(1'b1, ROUND_NEAREST, make_inf(1'b0), make_normal(1'b0, 11'd1024, 52'd0)); // +inf - normal = +inf
        check_result(make_inf(1'b0), "+inf - normal = +inf");

        start_op(1'b1, ROUND_NEAREST, make_normal(1'b0, 11'd1024, 52'd0), make_inf(1'b0)); // normal - +inf = -inf
        check_result(make_inf(1'b1), "normal - +inf = -inf");

        // Test all rounding modes with exact result
        start_op(1'b0, ROUND_ZERO, 64'h3FF0000000000000, 64'h4000000000000000); // 1.0 + 2.0 = 3.0
        check_result(64'h4008000000000000, "Exact result with round to zero");
        start_op(1'b0, ROUND_POSINF, 64'h3FF0000000000000, 64'h4000000000000000);
        check_result(64'h4008000000000000, "Exact result with round to +inf");
        start_op(1'b0, ROUND_NEGINF, 64'h3FF0000000000000, 64'h4000000000000000);
        check_result(64'h4008000000000000, "Exact result with round to -inf");

        // --------------------------------------------------
        // All tests passed
        // --------------------------------------------------
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
