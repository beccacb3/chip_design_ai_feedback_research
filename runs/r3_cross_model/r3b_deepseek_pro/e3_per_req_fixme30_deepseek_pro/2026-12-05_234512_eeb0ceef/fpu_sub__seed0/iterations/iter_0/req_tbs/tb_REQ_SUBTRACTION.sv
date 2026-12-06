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

    // Helper function: convert 64-bit IEEE 754 double to real (approximate)
    // This is used for expected value computation.
    function real f64_to_real(input [63:0] bits);
        logic [10:0] exp;
        logic [51:0] frac;
        logic        sgn;
        real         val;
        integer      i;
        real         frac_val;
        sgn  = bits[63];
        exp  = bits[62:52];
        frac = bits[51:0];
        if (exp == 11'd2047) begin
            // NaN or Infinity - not used in these tests
            val = 0.0;
        end else if (exp == 0) begin
            // Denormalized or zero
            frac_val = 0.0;
            for (i = 0; i < 52; i++) begin
                if (frac[51-i])
                    frac_val = frac_val + 2.0**(-(i+1));
            end
            val = frac_val * (2.0**(-1022));
        end else begin
            // Normalized
            frac_val = 1.0;
            for (i = 0; i < 52; i++) begin
                if (frac[51-i])
                    frac_val = frac_val + 2.0**(-(i+1));
            end
            val = frac_val * (2.0**(real'(exp) - 1023.0));
        end
        if (sgn) val = -val;
        return val;
    endfunction

    // Helper function: convert real to 64-bit IEEE 754 double (approximate)
    function [63:0] real_to_f64(input real r);
        logic [63:0] bits;
        logic        sgn;
        logic [10:0] exp;
        logic [51:0] frac;
        real         mant;
        real         abs_r;
        integer      e;
        real         two_pow;
        integer      i;
        if (r < 0.0) begin
            sgn = 1'b1;
            abs_r = -r;
        end else begin
            sgn = 1'b0;
            abs_r = r;
        end
        if (abs_r == 0.0) begin
            bits = {sgn, 11'd0, 52'd0};
            return bits;
        end
        // Find exponent
        e = 0;
        two_pow = 1.0;
        if (abs_r >= 1.0) begin
            while (two_pow * 2.0 <= abs_r) begin
                two_pow = two_pow * 2.0;
                e = e + 1;
            end
        end else begin
            while (two_pow > abs_r) begin
                two_pow = two_pow / 2.0;
                e = e - 1;
            end
        end
        exp = e + 1023;
        mant = abs_r / two_pow;
        // mant is in [1.0, 2.0)
        mant = mant - 1.0;
        frac = 0;
        for (i = 0; i < 52; i++) begin
            mant = mant * 2.0;
            if (mant >= 1.0) begin
                frac[51-i] = 1'b1;
                mant = mant - 1.0;
            end else begin
                frac[51-i] = 1'b0;
            end
        end
        bits = {sgn, exp, frac};
        return bits;
    endfunction

    // Task: apply reset
    task apply_reset();
        rst = 1'b1;
        enable = 1'b0;
        opa = 64'd0;
        opb = 64'd0;
        fpu_op = 3'd0;
        @(posedg clk);
        rst = 1'b0;
        @(posedg clk);
    endtask

    // Task: perform a subtraction operation and check result
    task check_subtraction(
        input [63:0] a,
        input [63:0] b,
        input [2:0]  op
    );
        real expected_real;
        real result_real;
        real diff_real;
        logic [63:0] expected_bits;
        logic [63:0] result_bits;
        logic [10:0] expected_exp;
        logic [55:0] expected_diff;
        logic        expected_sign;
        logic [10:0] result_exp;
        logic [55:0] result_diff;
        logic        result_sign;
        logic [63:0] a_reg, b_reg;
        logic [2:0]  op_reg;

        // Drive inputs
        a_reg = a;
        b_reg = b;
        op_reg = op;
        @(negedge clk);
        opa = a_reg;
        opb = b_reg;
        fpu_op = op_reg;
        enable = 1'b1;
        @(negedge clk);
        enable = 1'b0;

        // Wait for DUT to process (pipeline depth is 1 cycle based on spec)
        @(posedg clk);

        // Capture outputs
        result_sign = sign;
        result_diff = diff_2;
        result_exp  = exponent_2;

        // Compute expected result using real arithmetic
        expected_real = f64_to_real(a) - f64_to_real(b);
        expected_bits = real_to_f64(expected_real);

        // Extract expected fields
        expected_sign = expected_bits[63];
        expected_exp  = expected_bits[62:52];
        // The mantissa part: DUT outputs 56-bit diff_2 which includes the implicit 1 and guard bits?
        // From spec: diff_2 is [55:0] mantissa part adjusted for normalization.
        // We'll reconstruct the expected mantissa from the real result.
        // Since DUT internal format may have extra precision, we check if the result
        // is consistent with the expected real value within tolerance.

        // Reconstruct DUT result as real for comparison
        result_bits = {result_sign, result_exp, result_diff[55:4]}; // approximate
        result_real = f64_to_real(result_bits);

        // Check sign
        if (result_sign !== expected_sign) begin
            $fatal(1, "FAIL: Sign mismatch. opa=%h, opb=%h, expected_sign=%b, got=%b",
                   a, b, expected_sign, result_sign);
        end

        // Check exponent and diff approximately
        // Since exact bit-level matching may be tricky due to rounding,
        // we check that the real value is close.
        diff_real = result_real - expected_real;
        if (diff_real < 0.0) diff_real = -diff_real;
        // Allow small error due to rounding in conversion
        if (diff_real > 0.0001 && expected_real != 0.0) begin
            $fatal(1, "FAIL: Result mismatch. opa=%h, opb=%h, expected_real=%f, got_real=%f",
                   a, b, expected_real, result_real);
        end

        // Additional check: if expected is zero, diff_2 should be zero
        if (expected_real == 0.0) begin
            if (result_diff != 56'd0) begin
                $fatal(1, "FAIL: Zero result expected non-zero diff_2. opa=%h, opb=%h, diff_2=%h",
                       a, b, result_diff);
            end
        end

        $display("PASS: Subtraction opa=%h - opb=%h = sign=%b exp=%h diff=%h (real=%f)",
                 a, b, result_sign, result_exp, result_diff, result_real);
    endtask

    // Test scenarios
    initial begin
        clk = 1'b0;
        apply_reset();

        // Scenario 1: subtraction_performed - basic subtraction
        $display("--- Test: subtraction_performed ---");
        // 3.0 - 2.0 = 1.0
        check_subtraction(64'h4008000000000000, 64'h4000000000000000, 3'd0);
        // 5.0 - 1.0 = 4.0
        check_subtraction(64'h4014000000000000, 64'h3FF0000000000000, 3'd0);
        // 10.0 - 3.0 = 7.0
        check_subtraction(64'h4024000000000000, 64'h4008000000000000, 3'd0);
        // Negative result: 1.0 - 3.0 = -2.0
        check_subtraction(64'h3FF0000000000000, 64'h4008000000000000, 3'd0);
        // Large numbers: 1e10 - 1e9 = 9e9
        check_subtraction(64'h4202A05F20000000, 64'h41CDCD6500000000, 3'd0);

        // Scenario 2: subtraction_with_equal_operands
        $display("--- Test: subtraction_with_equal_operands ---");
        // 2.0 - 2.0 = 0.0
        check_subtraction(64'h4000000000000000, 64'h4000000000000000, 3'd0);
        // 0.0 - 0.0 = 0.0
        check_subtraction(64'h0000000000000000, 64'h0000000000000000, 3'd0);
        // -1.0 - (-1.0) = 0.0
        check_subtraction(64'hBFF0000000000000, 64'hBFF0000000000000, 3'd0);
        // 1.5 - 1.5 = 0.0
        check_subtraction(64'h3FF8000000000000, 64'h3FF8000000000000, 3'd0);

        // Scenario 3: subtraction_with_positive_result
        $display("--- Test: subtraction_with_positive_result ---");
        // 5.0 - 2.0 = 3.0 (positive)
        check_subtraction(64'h4014000000000000, 64'h4000000000000000, 3'd0);
        // 0.0 - (-1.0) = 1.0 (positive)
        check_subtraction(64'h0000000000000000, 64'hBFF0000000000000, 3'd0);
        // -1.0 - (-3.0) = 2.0 (positive)
        check_subtraction(64'hBFF0000000000000, 64'hC008000000000000, 3'd0);
        // Denormalized: smallest positive denormal - 0 = denormal
        check_subtraction(64'h0000000000000001, 64'h0000000000000000, 3'd0);
        // 1.0 - 0.5 = 0.5 (positive)
        check_subtraction(64'h3FF0000000000000, 64'h3FE0000000000000, 3'd0);

        // Additional corner cases
        $display("--- Test: Corner cases ---");
        // Subtraction with different exponents
        check_subtraction(64'h4030000000000000, 64'h3FF0000000000000, 3'd0); // 16.0 - 1.0 = 15.0
        // Subtraction resulting in denormal
        // 1.0 * 2^-1022 - 0.5 * 2^-1022 = 0.5 * 2^-1022 (denormal)
        check_subtraction(64'h0010000000000000, 64'h0008000000000000, 3'd0);
        // Subtraction with zero
        check_subtraction(64'h4000000000000000, 64'h0000000000000000, 3'd0); // 2.0 - 0 = 2.0
        check_subtraction(64'h0000000000000000, 64'h4000000000000000, 3'd0); // 0 - 2.0 = -2.0

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
