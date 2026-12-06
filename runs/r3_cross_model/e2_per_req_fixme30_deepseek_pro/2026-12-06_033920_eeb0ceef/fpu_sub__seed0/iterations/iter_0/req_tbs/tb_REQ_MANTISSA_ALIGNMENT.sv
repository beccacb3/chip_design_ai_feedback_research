`timescale 1ns / 1ps

module tb_REQ_MANTISSA_ALIGNMENT;

    // DUT signals
    reg         clk;
    reg         rst;
    reg         enable;
    reg  [63:0] opa;
    reg  [63:0] opb;
    reg  [2:0]  fpu_op;
    wire        sign;
    wire [55:0] diff_2;
    wire [10:0] exponent_2;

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

    // Helper function: extract sign, exponent, mantissa from 64-bit IEEE 754 double
    function automatic logic        get_sign   (input [63:0] val);
        return val[63];
    endfunction

    function automatic logic [10:0] get_exp    (input [63:0] val);
        return val[62:52];
    endfunction

    function automatic logic [51:0] get_mant   (input [63:0] val);
        return val[51:0];
    endfunction

    // Helper function: pack double
    function automatic [63:0] pack_double (
        input logic        s,
        input logic [10:0] e,
        input logic [51:0] m
    );
        return {s, e, m};
    endfunction

    // Task: apply reset
    task automatic apply_reset();
        rst <= 1'b1;
        enable <= 1'b0;
        opa <= 64'h0;
        opb <= 64'h0;
        fpu_op <= 3'b0;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task: run one operation and capture outputs
    task automatic run_op (
        input [63:0] a,
        input [63:0] b,
        input [2:0]  op
    );
        opa <= a;
        opb <= b;
        fpu_op <= op;
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;
        @(posedge clk); // wait one more cycle for outputs to settle
    endtask

    // =====================================================================
    // Test scenarios for REQ_MANTISSA_ALIGNMENT
    // =====================================================================

    // Internal expected model for mantissa alignment
    // We model the DUT behavior:
    // 1. Decompose opa, opb
    // 2. Compare exponents, determine large/small
    // 3. Construct minuend = {leading_bit, mantissa_large, 2'b00}
    //    leading_bit = 1 if normalized (exp != 0), else 0
    // 4. Construct subtrahend = {leading_bit, mantissa_small, 2'b00}
    // 5. Shift subtrahend right by exponent_diff
    //    If shifted subtrahend becomes zero and small_is_nonzero,
    //    then subtrahend becomes 1.
    // 6. diff = minuend - subtrahend
    // 7. Normalize diff, adjust exponent
    // We check diff_2 and exponent_2 against expected values.

    // Task to compute expected result for mantissa alignment test
    task automatic check_alignment (
        input [63:0] a,
        input [63:0] b,
        input [2:0]  op,
        input string  scenario
    );
        logic        sign_a, sign_b;
        logic [10:0] exp_a, exp_b;
        logic [51:0] mant_a, mant_b;
        logic        a_denorm, b_denorm;
        logic [10:0] exp_large, exp_small;
        logic [51:0] mant_large, mant_small;
        logic        large_denorm, small_denorm;
        logic [10:0] exponent_diff;
        logic [55:0] minuend;
        logic [55:0] subtrahend;
        logic [55:0] subtra_shifted;
        logic        small_is_nonzero;
        logic [55:0] diff;
        logic [10:0] exp_result;
        logic [55:0] diff_result;
        logic [10:0] exp_expected;
        logic [55:0] diff_expected;
        integer      shift_count;
        logic [55:0] diff_temp;

        // Decompose
        sign_a = get_sign(a);
        sign_b = get_sign(b);
        exp_a  = get_exp(a);
        exp_b  = get_exp(b);
        mant_a = get_mant(a);
        mant_b = get_mant(b);

        a_denorm = (exp_a == 11'd0);
        b_denorm = (exp_b == 11'd0);

        // Determine large/small based on exponent, then mantissa
        if (exp_a > exp_b) begin
            exp_large = exp_a;
            exp_small = exp_b;
            mant_large = mant_a;
            mant_small = mant_b;
            large_denorm = a_denorm;
            small_denorm = b_denorm;
        end else if (exp_b > exp_a) begin
            exp_large = exp_b;
            exp_small = exp_a;
            mant_large = mant_b;
            mant_small = mant_a;
            large_denorm = b_denorm;
            small_denorm = a_denorm;
        end else begin
            // exponents equal
            if (mant_a >= mant_b) begin
                exp_large = exp_a;
                exp_small = exp_b;
                mant_large = mant_a;
                mant_small = mant_b;
                large_denorm = a_denorm;
                small_denorm = b_denorm;
            end else begin
                exp_large = exp_b;
                exp_small = exp_a;
                mant_large = mant_b;
                mant_small = mant_a;
                large_denorm = b_denorm;
                small_denorm = a_denorm;
            end
        end

        // exponent_diff
        if (large_denorm && small_denorm) begin
            exponent_diff = 11'd0;
        end else if (large_denorm && !small_denorm) begin
            exponent_diff = 11'd0;
        end else if (!large_denorm && small_denorm) begin
            exponent_diff = exp_large - exp_small - 11'd1;
        end else begin
            exponent_diff = exp_large - exp_small;
        end

        // Build minuend
        minuend = { (large_denorm ? 1'b0 : 1'b1), mant_large, 2'b00 };

        // Build subtrahend
        subtrahend = { (small_denorm ? 1'b0 : 1'b1), mant_small, 2'b00 };

        // Check small_is_nonzero
        small_is_nonzero = (exp_small != 11'd0) || (mant_small != 52'd0);

        // Shift subtrahend right by exponent_diff
        if (exponent_diff >= 56) begin
            subtra_shifted = 56'd0;
        end else begin
            subtra_shifted = subtrahend >> exponent_diff;
        end

        // Special case: if shifted becomes zero and small is nonzero, substitute 1
        if ((subtra_shifted == 56'd0) && small_is_nonzero) begin
            subtra_shifted = 56'd1;
        end

        // diff = minuend - subtra_shifted
        diff = minuend - subtra_shifted;

        // Normalization: shift left until MSB is 1, adjust exponent
        exp_result = exp_large;
        diff_temp = diff;
        shift_count = 0;
        if (diff_temp != 56'd0) begin
            while (diff_temp[55] == 1'b0) begin
                diff_temp = diff_temp << 1;
                shift_count = shift_count + 1;
                if (shift_count > 55) break;
            end
            // After normalization, the leading 1 is at bit 55
            // The output diff_2 should be the normalized mantissa with the leading 1
            // According to spec, diff_2 is 56 bits: the normalized mantissa
            diff_expected = diff_temp;
            // Adjust exponent
            if (exp_result >= shift_count)
                exp_expected = exp_result - shift_count;
            else
                exp_expected = 11'd0;
        end else begin
            // diff is zero
            diff_expected = 56'd0;
            exp_expected = 11'd0;
        end

        // Run DUT
        run_op(a, b, op);

        // Check outputs
        if (diff_2 !== diff_expected) begin
            $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] Scenario %s: diff_2 mismatch. Got %h, expected %h",
                   scenario, diff_2, diff_expected);
        end
        if (exponent_2 !== exp_expected) begin
            $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] Scenario %s: exponent_2 mismatch. Got %d, expected %d",
                   scenario, exponent_2, exp_expected);
        end
    endtask

    // =====================================================================
    // Main test sequence
    // =====================================================================
    initial begin
        clk = 0;
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;

        // Apply reset
        apply_reset();

        // ---------------------------------------------------------------
        // Scenario: both_normalized
        // ---------------------------------------------------------------
        begin
            // opa = 2.0, opb = 1.0
            // 2.0: 0 10000000000 000...0
            // 1.0: 0 01111111111 000...0
            logic [63:0] a, b;
            a = pack_double(1'b0, 11'd1024, 52'd0); // 2.0
            b = pack_double(1'b0, 11'd1023, 52'd0); // 1.0
            check_alignment(a, b, 3'b000, "both_normalized_2minus1");

            // opa = 1.5, opb = 1.0
            // 1.5: 0 01111111111 100...0
            a = pack_double(1'b0, 11'd1023, {1'b1, 51'd0}); // 1.5
            b = pack_double(1'b0, 11'd1023, 52'd0); // 1.0
            check_alignment(a, b, 3'b000, "both_normalized_1p5minus1");

            // opa = 1.0, opb = 2.0 (large exponent difference)
            a = pack_double(1'b0, 11'd1023, 52'd0); // 1.0
            b = pack_double(1'b0, 11'd1024, 52'd0); // 2.0
            check_alignment(a, b, 3'b000, "both_normalized_1minus2");
        end

        // ---------------------------------------------------------------
        // Scenario: large_denormal
        // ---------------------------------------------------------------
        begin
            // large operand is denormalized, small is normalized
            // Denormal: exp=0, mantissa != 0
            // Normalized: exp=1, mantissa=0 (smallest normalized)
            logic [63:0] a, b;
            // large denormal: 0 00000000000 000...001 (smallest denormal)
            a = pack_double(1'b0, 11'd0, 52'd1);
            // small normalized: 0 00000000001 000...0 (2^-1022)
            b = pack_double(1'b0, 11'd1, 52'd0);
            check_alignment(a, b, 3'b000, "large_denormal_small_normalized");

            // Swap: large denormal as opb
            check_alignment(b, a, 3'b000, "large_denormal_small_normalized_swap");
        end

        // ---------------------------------------------------------------
        // Scenario: small_denormal
        // ---------------------------------------------------------------
        begin
            // large normalized, small denormal
            logic [63:0] a, b;
            // large normalized: 0 00000000001 000...0 (2^-1022)
            a = pack_double(1'b0, 11'd1, 52'd0);
            // small denormal: 0 00000000000 000...001
            b = pack_double(1'b0, 11'd0, 52'd1);
            check_alignment(a, b, 3'b000, "small_denormal_large_normalized");

            // Swap
            check_alignment(b, a, 3'b000, "small_denormal_large_normalized_swap");
        end

        // ---------------------------------------------------------------
        // Scenario: shift_makes_subtrahend_zero
        // ---------------------------------------------------------------
        begin
            // Exponent difference large enough that shifting subtrahend right
            // makes it zero, but small operand is nonzero.
            // Use normalized numbers with large exponent difference.
            logic [63:0] a, b;
            // a: large exponent, b: small exponent, b nonzero
            // a = 2^10, b = 2^-10 (approx)
            a = pack_double(1'b0, 11'd1033, 52'd0); // 2^10
            b = pack_double(1'b0, 11'd1013, 52'd0); // 2^-10
            // exponent_diff = 20, subtrahend = {1'b1, 52'd0, 2'b00} >> 20 = 0
            // small_is_nonzero = 1, so subtrahend becomes 1
            check_alignment(a, b, 3'b000, "shift_makes_subtrahend_zero_case1");

            // Another case: a normalized, b denormal with very small value
            a = pack_double(1'b0, 11'd1024, 52'd0); // 2.0
            b = pack_double(1'b0, 11'd0, 52'd1);    // smallest denormal
            // exponent_diff = 1024 - 0 - 1 = 1023 (since large norm, small denorm)
            // subtrahend shifted right by 1023 -> 0, small nonzero -> becomes 1
            check_alignment(a, b, 3'b000, "shift_makes_subtrahend_zero_case2");
        end

        // ---------------------------------------------------------------
        // Scenario: shift_does_not_zero_subtrahend
        // ---------------------------------------------------------------
        begin
            // Exponent difference small enough that shifted subtrahend > 0
            logic [63:0] a, b;
            // a = 2.0, b = 1.0 (diff=1)
            a = pack_double(1'b0, 11'd1024, 52'd0);
            b = pack_double(1'b0, 11'd1023, 52'd0);
            check_alignment(a, b, 3'b000, "shift_does_not_zero_subtrahend_2minus1");

            // a = 4.0, b = 1.0 (diff=2)
            a = pack_double(1'b0, 11'd1025, 52'd0);
            b = pack_double(1'b0, 11'd1023, 52'd0);
            check_alignment(a, b, 3'b000, "shift_does_not_zero_subtrahend_4minus1");

            // a = 1.0, b = 1.5 (diff=0, but mantissa comparison)
            a = pack_double(1'b0, 11'd1023, 52'd0);
            b = pack_double(1'b0, 11'd1023, {1'b1, 51'd0});
            check_alignment(a, b, 3'b000, "shift_does_not_zero_subtrahend_1minus1p5");
        end

        // Additional corner: both denormal
        begin
            logic [63:0] a, b;
            a = pack_double(1'b0, 11'd0, 52'd2);
            b = pack_double(1'b0, 11'd0, 52'd1);
            check_alignment(a, b, 3'b000, "both_denormal");
        end

        // Additional corner: zero operands
        begin
            logic [63:0] a, b;
            a = 64'h0; // +0
            b = 64'h0; // +0
            check_alignment(a, b, 3'b000, "both_zero");
        end

        // Additional corner: one zero, one nonzero
        begin
            logic [63:0] a, b;
            a = pack_double(1'b0, 11'd1024, 52'd0); // 2.0
            b = 64'h0; // 0
            check_alignment(a, b, 3'b000, "nonzero_minus_zero");
            check_alignment(b, a, 3'b000, "zero_minus_nonzero");
        end

        $display("PASS: [REQ_MANTISSA_ALIGNMENT]");
        $finish;
    end

endmodule
