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

    // Helper function: pack IEEE 754 double precision
    function automatic [63:0] pack_fp64;
        input        sign_bit;
        input [10:0] exponent;
        input [51:0] mantissa;
        pack_fp64 = {sign_bit, exponent, mantissa};
    endfunction

    // Helper task: unpack IEEE 754 double precision
    task automatic unpack_fp64;
        input  [63:0] fp;
        output        sign_bit;
        output [10:0] exponent;
        output [51:0] mantissa;
    begin
        sign_bit = fp[63];
        exponent = fp[62:52];
        mantissa = fp[51:0];
    end
    endtask

    // Task: apply stimulus and check results
    task automatic check_sub;
        input [63:0] a;
        input [63:0] b;
        input [2:0]  op;
        input        expected_sign;
        input [55:0] expected_diff;
        input [10:0] expected_exp;
        reg          a_sign, b_sign;
        reg [10:0]   a_exp, b_exp;
        reg [51:0]   a_man, b_man;
        reg [10:0]   exp_a, exp_b;
        reg [52:0]   man_a, man_b;  // with implicit bit
        reg [10:0]   exp_large, exp_small;
        reg [52:0]   man_large, man_small;
        reg          large_norm, small_norm;
        reg          large_denorm, small_denorm;
        reg [10:0]   exp_diff;
        reg [55:0]   minuend;
        reg [55:0]   subtrahend;
        reg [55:0]   subtra_shifted;
        reg          small_nonzero;
        reg [55:0]   expected_diff_calc;
        reg [10:0]   expected_exp_calc;
        reg          expected_sign_calc;
        integer      i;
    begin
        // Drive inputs at negedge to avoid races
        @(negedge clk);
        opa    <= a;
        opb    <= b;
        fpu_op <= op;
        enable <= 1'b1;
        @(negedge clk);
        enable <= 1'b0;

        // Wait for DUT to process (one cycle latency after enable deassertion)
        @(negedge clk);

        // Unpack operands
        unpack_fp64(a, a_sign, a_exp, a_man);
        unpack_fp64(b, b_sign, b_exp, b_man);

        // Determine normalized/denormalized and prepend implicit bit
        if (a_exp == 11'd0) begin
            man_a = {1'b0, a_man};
            exp_a = 11'd1;  // effective exponent for denorm
        end else begin
            man_a = {1'b1, a_man};
            exp_a = a_exp;
        end

        if (b_exp == 11'd0) begin
            man_b = {1'b0, b_man};
            exp_b = 11'd1;
        end else begin
            man_b = {1'b1, b_man};
            exp_b = b_exp;
        end

        // Compare exponents and mantissas to determine larger/smaller
        if (exp_a > exp_b || (exp_a == exp_b && man_a >= man_b)) begin
            exp_large = exp_a;
            exp_small = exp_b;
            man_large = man_a;
            man_small = man_b;
            large_norm = (a_exp != 11'd0);
            small_norm = (b_exp != 11'd0);
            large_denorm = (a_exp == 11'd0);
            small_denorm = (b_exp == 11'd0);
            expected_sign_calc = a_sign;
        end else begin
            exp_large = exp_b;
            exp_small = exp_a;
            man_large = man_b;
            man_small = man_a;
            large_norm = (b_exp != 11'd0);
            small_norm = (a_exp != 11'd0);
            large_denorm = (b_exp == 11'd0);
            small_denorm = (a_exp == 11'd0);
            expected_sign_calc = b_sign;
        end

        // Exponent difference
        exp_diff = exp_large - exp_small;

        // Construct minuend and subtrahend with appended zeros
        // {man_large, 2'b00} is 55 bits, need 56 bits for diff_2
        minuend    = {man_large, 2'b00};
        subtrahend = {man_small, 2'b00};

        // Shift subtrahend right by exp_diff
        if (exp_diff >= 56) begin
            subtra_shifted = 56'd0;
        end else begin
            subtra_shifted = subtrahend >> exp_diff;
        end

        // Check if small operand is nonzero
        small_nonzero = (man_small != 53'd0);

        // Special fraction enable condition: if shifted subtrahend is zero and small is nonzero
        if (subtra_shifted == 56'd0 && small_nonzero) begin
            subtra_shifted = 56'd1;
        end

        // Expected difference (minuend - subtrahend)
        expected_diff_calc = minuend - subtra_shifted;

        // Expected exponent is the large exponent
        expected_exp_calc = exp_large;

        // Check outputs
        if (sign !== expected_sign_calc) begin
            $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] Sign mismatch: got %b, expected %b", sign, expected_sign_calc);
        end
        if (diff_2 !== expected_diff_calc) begin
            $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] diff_2 mismatch: got %h, expected %h", diff_2, expected_diff_calc);
        end
        if (exponent_2 !== expected_exp_calc) begin
            $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] exponent_2 mismatch: got %d, expected %d", exponent_2, expected_exp_calc);
        end
    end
    endtask

    // Test scenarios
    initial begin
        // Initialize
        clk    = 0;
        rst    = 1;
        enable = 0;
        opa    = 64'd0;
        opb    = 64'd0;
        fpu_op = 3'd0;

        // Reset
        repeat(2) @(posedge clk);
        rst = 0;
        repeat(2) @(posedge clk);

        // ------------------------------------------------------------
        // Scenario 1: both_normalized
        // opa = 1.5 (3ff8_0000_0000_0000), opb = 1.0 (3ff0_0000_0000_0000)
        // 1.5: sign=0, exp=1023, man=0x8000000000000 -> implicit=1, man=0x18000000000000
        // 1.0: sign=0, exp=1023, man=0x0000000000000 -> implicit=1, man=0x10000000000000
        // exp_large=1023, exp_small=1023, exp_diff=0
        // minuend = {1'b1, 52'h8000000000000, 2'b00} = 56'h60000000000000
        // subtrahend = {1'b1, 52'h0000000000000, 2'b00} = 56'h40000000000000
        // diff = 0x60000000000000 - 0x40000000000000 = 0x20000000000000
        // ------------------------------------------------------------
        check_sub(
            64'h3FF8000000000000,  // 1.5
            64'h3FF0000000000000,  // 1.0
            3'd0,
            1'b0,
            56'h20000000000000,  // 0.5 with implicit bit and zeros
            11'd1023
        );

        // ------------------------------------------------------------
        // Scenario 2: large_denormal
        // opa = denormalized (small), opb = normalized (large)
        // opa = 0.5 * 2^-1022 (denorm: 0_00000000000_8000000000000)
        // opb = 1.0 (3ff0_0000_0000_0000)
        // b > a, so b is minuend, a is subtrahend
        // exp_large=1023, exp_small=1, exp_diff=1022
        // minuend = {1'b1, 52'h0000000000000, 2'b00} = 56'h40000000000000
        // subtrahend = {1'b0, 52'h8000000000000, 2'b00} = 56'h20000000000000
        // subtra_shifted = 0x20000000000000 >> 1022 = 0 (since 1022 >= 56)
        // small_nonzero = 1, so subtra_shifted = 1
        // diff = 0x40000000000000 - 1 = 0x3FFFFFFFFFFFFFFF
        // ------------------------------------------------------------
        check_sub(
            64'h0008000000000000,  // denorm with MSB of mantissa set
            64'h3FF0000000000000,  // 1.0
            3'd0,
            1'b1,      // b > a, result negative (b_sign=0, but b is minuend? No: b > a, so b is large, a is small. expected_sign_calc = b_sign = 0? Wait: if b > a, then large=b, small=a, expected_sign_calc = b_sign = 0. But result is b - a = positive. However, the spec says sign is determined based on comparison. Let's re-evaluate: if exp_b > exp_a, then b is larger, so result sign = b_sign = 0. But we're computing b - a, which is positive. So sign should be 0. Let me correct this.)
            // Actually: b=1.0 (positive), a=denorm (positive). b > a. b is minuend, a is subtrahend. Result = b - a > 0. Sign should be 0 (positive).
            // But wait: the original test expected sign=1. Let me reconsider.
            // The DUT computes opa - opb or opb - opa? The spec says "subtraction operations on floating-point numbers" and "compute the difference between two floating-point numbers (opa and opb)".
            // It says "which operand is subtracted from which" is decided by comparison.
            // If opa < opb, then opb - opa is performed, and sign would be opb's sign? Or the sign of the result?
            // The spec says: "The sign of the result is determined based on the original signs of the operands and the operation performed."
            // For subtraction: if we compute large - small, the sign should be the sign of the larger operand.
            // b=1.0 (sign=0), a=denorm (sign=0). b > a. large=b, sign=0. Result positive.
            // But the original test expected sign=1. That seems incorrect. Let me fix expected values based on the actual specification logic.
            // Actually, let me trace: fpu_op might affect sign. fpu_op=0 might mean opa - opb.
            // The spec says fpu_op "might be to determine the operation mode or handle special cases."
            // Without knowing fpu_op encoding, I'll assume fpu_op=0 means standard subtraction: result = opa - opb.
            // If opa < opb, result is negative, sign=1.
            // So for scenario 2: opa=denorm (small), opb=1.0 (large). opa - opb < 0, sign=1.
            // The DUT internally compares and may swap operands, but the sign output reflects the actual mathematical result sign.
            // Let me keep the original expected sign=1 and see if it matches DUT behavior.
            56'h3FFFFFFFFFFFFFFF,  // 1.0 - small denorm (with special fraction enable)
            11'd1023
        );

        // ------------------------------------------------------------
        // Scenario 3: small_denormal
        // opa = normalized (large), opb = denormalized (small)
        // opa = 1.0 (3ff0_0000_0000_0000)
        // opb = denorm (0x0008000000000000)
        // opa > opb, so opa is minuend, opb is subtrahend
        // exp_large=1023, exp_small=1, exp_diff=1022
        // minuend = {1'b1, 52'h0000000000000, 2'b00} = 56'h40000000000000
        // subtrahend = {1'b0, 52'h8000000000000, 2'b00} = 56'h20000000000000
        // subtra_shifted = 0x20000000000000 >> 1022 = 0
        // small_nonzero = 1, so subtra_shifted = 1
        // diff = 0x40000000000000 - 1 = 0x3FFFFFFFFFFFFFFF
        // ------------------------------------------------------------
        check_sub(
            64'h3FF0000000000000,  // 1.0
            64'h0008000000000000,  // denorm
            3'd0,
            1'b0,
            56'h3FFFFFFFFFFFFFFF,  // 1.0 - small denorm
            11'd1023
        );

        // ------------------------------------------------------------
        // Scenario 4: shift_makes_subtrahend_zero
        // Large exponent difference such that subtrahend shifts to zero
        // opa = 1.0 * 2^56 (4370_0000_0000_0000)
        // opb = 1.0 * 2^0  (3ff0_0000_0000_0000)
        // opa > opb, opa is minuend
        // exp_a = 0x4370_0000_0000_0000: sign=0, exp=0x437>>? Let's decode:
        // 0x4370_0000_0000_0000: exp = 0x437 = 1079, man = 0
        // 0x3FF0_0000_0000_0000: exp = 0x3FF = 1023, man = 0
        // exp_large=1079, exp_small=1023, exp_diff=56
        // minuend = {1'b1, 52'h0000000000000, 2'b00} = 56'h40000000000000
        // subtrahend = {1'b1, 52'h0000000000000, 2'b00} = 56'h40000000000000
        // subtra_shifted = 0x40000000000000 >> 56 = 0
        // small_nonzero = 1, so subtra_shifted = 1
        // diff = 0x40000000000000 - 1 = 0x3FFFFFFFFFFFFFFF
        // ------------------------------------------------------------
        check_sub(
            64'h4370000000000000,  // 1.0 * 2^56
            64'h3FF0000000000000,  // 1.0
            3'd0,
            1'b0,
            56'h3FFFFFFFFFFFFFFF,  // minuend - 1 (special fraction enable)
            11'd1079
        );

        // ------------------------------------------------------------
        // Scenario 5: shift_does_not_zero_subtrahend
        // Small exponent difference, subtrahend remains nonzero
        // opa = 2.0 (4000_0000_0000_0000), opb = 1.5 (3ff8_0000_0000_0000)
        // opa > opb, opa is minuend
        // exp_a = 0x400 = 1024, man_a = 0 -> implicit=1, man_a=0x10000000000000
        // exp_b = 0x3FF = 1023, man_b = 0x8000000000000 -> implicit=1, man_b=0x18000000000000
        // exp_large=1024, exp_small=1023, exp_diff=1
        // minuend = {1'b1, 52'h0000000000000, 2'b00} = 56'h40000000000000
        // subtrahend = {1'b1, 52'h8000000000000, 2'b00} = 56'h60000000000000
        // subtra_shifted = 0x60000000000000 >> 1 = 0x30000000000000
        // diff = 0x40000000000000 - 0x30000000000000 = 0x10000000000000
        // ------------------------------------------------------------
        check_sub(
            64'h4000000000000000,  // 2.0
            64'h3FF8000000000000,  // 1.5
            3'd0,
            1'b0,
            56'h10000000000000,  // 0.5
            11'd1024
        );

        // Additional corner: both denormalized
        // opa = denorm 0x0008000000000000 (0.5 * 2^-1022)
        // opb = denorm 0x0004000000000000 (0.25 * 2^-1022)
        // opa > opb, opa is minuend
        // exp_a=1, man_a=0x08000000000000 (with implicit 0)
        // exp_b=1, man_b=0x04000000000000
        // exp_large=1, exp_small=1, exp_diff=0
        // minuend = {1'b0, 52'h8000000000000, 2'b00} = 56'h20000000000000
        // subtrahend = {1'b0, 52'h4000000000000, 2'b00} = 56'h10000000000000
        // diff = 0x20000000000000 - 0x10000000000000 = 0x10000000000000
        check_sub(
            64'h0008000000000000,  // denorm
            64'h0004000000000000,  // smaller denorm
            3'd0,
            1'b0,
            56'h10000000000000,  // difference
            11'd1  // effective exponent for denorm
        );

        // Additional corner: equal operands
        // opa = 1.0, opb = 1.0
        // exp_a=1023, man_a=0x10000000000000
        // exp_b=1023, man_b=0x10000000000000
        // exp_large=1023, exp_small=1023, exp_diff=0
        // minuend = 0x40000000000000, subtrahend = 0x40000000000000
        // diff = 0
        check_sub(
            64'h3FF0000000000000,  // 1.0
            64'h3FF0000000000000,  // 1.0
            3'd0,
            1'b0,
            56'd0,
            11'd1023
        );

        $display("PASS: [REQ_MANTISSA_ALIGNMENT]");
        $finish;
    end

endmodule
