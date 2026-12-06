module tb_REQ_OPERAND_SELECTION;

    // DUT interface signals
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

    // Clock generation: 10 time units period
    always #5 clk = ~clk;

    // Helper function: extract sign bit from 64-bit IEEE 754
    function automatic bit get_sign(input [63:0] val);
        return val[63];
    endfunction

    // Helper function: extract exponent from 64-bit IEEE 754
    function automatic [10:0] get_exponent(input [63:0] val);
        return val[62:52];
    endfunction

    // Helper function: extract fraction from 64-bit IEEE 754
    function automatic [51:0] get_fraction(input [63:0] val);
        return val[51:0];
    endfunction

    // Helper function: check if value is zero (positive or negative)
    function automatic bit is_zero(input [63:0] val);
        return (get_exponent(val) == 11'd0) && (get_fraction(val) == 52'd0);
    endfunction

    // Helper function: check if value is denormalized
    function automatic bit is_denorm(input [63:0] val);
        return (get_exponent(val) == 11'd0) && (get_fraction(val) != 52'd0);
    endfunction

    // Helper function: check if value is infinity
    function automatic bit is_inf(input [63:0] val);
        return (get_exponent(val) == 11'h7FF) && (get_fraction(val) == 52'd0);
    endfunction

    // Helper function: check if value is NaN
    function automatic bit is_nan(input [63:0] val);
        return (get_exponent(val) == 11'h7FF) && (get_fraction(val) != 52'd0);
    endfunction

    // Helper function: compare magnitudes of two 64-bit floats (ignoring sign)
    // Returns 1 if |a| > |b|, 0 if |a| < |b|, 1 if equal
    function automatic bit mag_greater(input [63:0] a, input [63:0] b);
        logic [10:0] exp_a, exp_b;
        logic [51:0] frac_a, frac_b;

        exp_a  = get_exponent(a);
        exp_b  = get_exponent(b);
        frac_a = get_fraction(a);
        frac_b = get_fraction(b);

        if (exp_a > exp_b) return 1'b1;
        if (exp_a < exp_b) return 1'b0;
        return (frac_a >= frac_b);
    endfunction

    // Helper function: compare two 64-bit floats for equality (including -0 == +0)
    function automatic bit float_equal(input [63:0] a, input [63:0] b);
        if (is_zero(a) && is_zero(b)) return 1'b1;
        if (is_nan(a) || is_nan(b)) return 1'b0;
        return (a == b);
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

    // Task: perform one subtraction operation and check operand selection
    // The DUT specification states: subtraction is always performed as larger minus smaller.
    // The DUT internally compares operands using exponent and mantissa (magnitude comparison,
    // ignoring sign). The operand with larger magnitude becomes the minuend, the smaller
    // magnitude becomes the subtrahend. The sign of the result is determined by the
    // original signs and which operand had larger magnitude.
    //
    // Expected behavior:
    // - Compare |opa| and |opb| (magnitudes only, ignoring sign bits)
    // - larger_mag = operand with greater magnitude
    // - smaller_mag = operand with lesser magnitude
    // - Result magnitude = |larger_mag| - |smaller_mag|
    // - Result sign = sign of larger_mag (since larger - smaller always yields
    //   the sign of the larger operand when subtracting magnitudes)
    task automatic check_operand_selection(
        input [63:0] a,
        input [63:0] b,
        input [2:0]  op
    );
        logic        expected_sign;
        logic [63:0] larger_mag, smaller_mag;
        logic        a_has_larger_mag;

        // Determine which operand has larger magnitude (ignoring sign)
        if (mag_greater(a, b)) begin
            a_has_larger_mag = 1'b1;
            larger_mag  = a;
            smaller_mag = b;
        end else begin
            a_has_larger_mag = 1'b0;
            larger_mag  = b;
            smaller_mag = a;
        end

        // Expected sign: sign of the operand with larger magnitude
        // (since larger - smaller preserves the sign of the larger)
        expected_sign = get_sign(larger_mag);

        // Drive inputs
        opa <= a;
        opb <= b;
        fpu_op <= op;
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;

        // Wait one more cycle for output to settle (DUT is sequential)
        @(posedge clk);

        // Check sign output
        if (sign !== expected_sign) begin
            $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] Sign mismatch. opa=%h, opb=%h, expected_sign=%b, got=%b",
                   a, b, expected_sign, sign);
        end

        // For equal operands (including +0 == -0), result should be zero
        if (float_equal(a, b)) begin
            if (diff_2 !== 56'd0 || exponent_2 !== 11'd0) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] Equal operands should produce zero result. opa=%h, opb=%h, diff_2=%h, exponent_2=%h",
                       a, b, diff_2, exponent_2);
            end
        end

        // For operands with different magnitudes, verify result is non-zero
        // (unless the difference underflows to zero, which is acceptable)
        if (!mag_greater(a, b) && mag_greater(b, a)) begin
            // a and b have different magnitudes
            // Result should generally be non-zero, but underflow is possible
            // No strict check here; sign check above is sufficient for operand selection
        end

    endtask

    // Test scenarios
    initial begin
        // Initialize
        clk = 1'b0;
        rst = 1'b1;
        enable = 1'b0;
        opa = 64'd0;
        opb = 64'd0;
        fpu_op = 3'd0;

        // Apply reset
        repeat(2) @(posedge clk);
        rst = 1'b0;
        repeat(2) @(posedge clk);

        $display("Starting REQ_OPERAND_SELECTION tests...");

        // ============================================
        // Scenario 1: a_greater_than_b_selection
        // |a| > |b|, so a is larger magnitude
        // ============================================
        $display("Test: a_greater_than_b_selection");

        // Test 1.1: Normal numbers, |a| > |b|, both positive
        // a = 5.0 (0x4014000000000000), b = 3.0 (0x4008000000000000)
        check_operand_selection(64'h4014000000000000, 64'h4008000000000000, 3'd0);

        // Test 1.2: Normal numbers, |a| > |b|, both negative
        // a = -5.0 (0xC014000000000000), b = -2.0 (0xC000000000000000)
        // |a|=5 > |b|=2, larger_mag=a, expected_sign=1 (negative)
        check_operand_selection(64'hC014000000000000, 64'hC000000000000000, 3'd0);

        // Test 1.3: a positive, b negative, |a| > |b|
        // a = 5.0 (0x4014000000000000), b = -1.0 (0xBFF0000000000000)
        // |a|=5 > |b|=1, larger_mag=a, expected_sign=0 (positive)
        check_operand_selection(64'h4014000000000000, 64'hBFF0000000000000, 3'd0);

        // Test 1.4: a negative, b positive, |a| > |b|
        // a = -5.0 (0xC014000000000000), b = 1.0 (0x3FF0000000000000)
        // |a|=5 > |b|=1, larger_mag=a, expected_sign=1 (negative)
        check_operand_selection(64'hC014000000000000, 64'h3FF0000000000000, 3'd0);

        // Test 1.5: a is denormalized, b is zero, |a| > |b|
        // a = smallest denormalized positive (0x0000000000000001)
        // b = +0 (0x0000000000000000)
        check_operand_selection(64'h0000000000000001, 64'h0000000000000000, 3'd0);

        // Test 1.6: Large exponent difference, |a| > |b|
        // a = 1.0e10 (approx 0x4202A05F20000000), b = 1.0 (0x3FF0000000000000)
        check_operand_selection(64'h4202A05F20000000, 64'h3FF0000000000000, 3'd0);

        // Test 1.7: |a| > |b| with denormalized numbers
        // a = 0x0000000000000002, b = 0x0000000000000001
        check_operand_selection(64'h0000000000000002, 64'h0000000000000001, 3'd0);

        // Test 1.8: |a| > |b|, one denormalized, one normalized
        // a = normalized small (0x0010000000000000 = 2.225e-308)
        // b = denormalized (0x000FFFFFFFFFFFFF = max denormalized)
        check_operand_selection(64'h0010000000000000, 64'h000FFFFFFFFFFFFF, 3'd0);

        // Test 1.9: |a| > |b|, infinity and normal
        // a = +inf (0x7FF0000000000000), b = 1.0 (0x3FF0000000000000)
        check_operand_selection(64'h7FF0000000000000, 64'h3FF0000000000000, 3'd0);

        // ============================================
        // Scenario 2: a_less_than_b_selection
        // |a| < |b|, so b is larger magnitude
        // ============================================
        $display("Test: a_less_than_b_selection");

        // Test 2.1: Normal numbers, |a| < |b|, both positive
        // a = 3.0 (0x4008000000000000), b = 5.0 (0x4014000000000000)
        check_operand_selection(64'h4008000000000000, 64'h4014000000000000, 3'd0);

        // Test 2.2: Normal numbers, |a| < |b|, both negative
        // a = -2.0 (0xC000000000000000), b = -5.0 (0xC014000000000000)
        // |a|=2 < |b|=5, larger_mag=b, expected_sign=1 (negative)
        check_operand_selection(64'hC000000000000000, 64'hC014000000000000, 3'd0);

        // Test 2.3: a positive, b negative, |a| < |b|
        // a = 1.0 (0x3FF0000000000000), b = -5.0 (0xC014000000000000)
        // |a|=1 < |b|=5, larger_mag=b, expected_sign=1 (negative)
        check_operand_selection(64'h3FF0000000000000, 64'hC014000000000000, 3'd0);

        // Test 2.4: a negative, b positive, |a| < |b|
        // a = -1.0 (0xBFF0000000000000), b = 5.0 (0x4014000000000000)
        // |a|=1 < |b|=5, larger_mag=b, expected_sign=0 (positive)
        check_operand_selection(64'hBFF0000000000000, 64'h4014000000000000, 3'd0);

        // Test 2.5: a is zero, b is denormalized, |a| < |b|
        // a = +0 (0x0000000000000000), b = smallest denormalized (0x0000000000000001)
        check_operand_selection(64'h0000000000000000, 64'h0000000000000001, 3'd0);

        // Test 2.6: Large exponent difference, |a| < |b|
        // a = 1.0 (0x3FF0000000000000), b = 1.0e10 (0x4202A05F20000000)
        check_operand_selection(64'h3FF0000000000000, 64'h4202A05F20000000, 3'd0);

        // Test 2.7: |a| < |b| with denormalized numbers
        // a = 0x0000000000000001, b = 0x0000000000000002
        check_operand_selection(64'h0000000000000001, 64'h0000000000000002, 3'd0);

        // Test 2.8: |a| < |b|, one denormalized, one normalized
        // a = denormalized (0x000FFFFFFFFFFFFF)
        // b = normalized small (0x0010000000000000)
        check_operand_selection(64'h000FFFFFFFFFFFFF, 64'h0010000000000000, 3'd0);

        // Test 2.9: |a| < |b|, normal and infinity
        // a = 1.0 (0x3FF0000000000000), b = +inf (0x7FF0000000000000)
        check_operand_selection(64'h3FF0000000000000, 64'h7FF0000000000000, 3'd0);

        // ============================================
        // Scenario 3: a_equal_b_selection
        // |a| == |b|, operands have equal magnitude
        // ============================================
        $display("Test: a_equal_b_selection");

        // Test 3.1: Both positive zero
        check_operand_selection(64'h0000000000000000, 64'h0000000000000000, 3'd0);

        // Test 3.2: Both negative zero
        check_operand_selection(64'h8000000000000000, 64'h8000000000000000, 3'd0);

        // Test 3.3: +0 and -0 (equal magnitude, both zero)
        check_operand_selection(64'h0000000000000000, 64'h8000000000000000, 3'd0);

        // Test 3.4: -0 and +0 (reverse order)
        check_operand_selection(64'h8000000000000000, 64'h0000000000000000, 3'd0);

        // Test 3.5: Same positive normal number
        // a = b = 3.14159 (approx 0x400921FB54442D18)
        check_operand_selection(64'h400921FB54442D18, 64'h400921FB54442D18, 3'd0);

        // Test 3.6: Same negative normal number
        // a = b = -2.71828 (approx 0xC005BF0A8B145769)
        check_operand_selection(64'hC005BF0A8B145769, 64'hC005BF0A8B145769, 3'd0);

        // Test 3.7: Same denormalized number
        // a = b = 0x0000000000000001
        check_operand_selection(64'h0000000000000001, 64'h0000000000000001, 3'd0);

        // Test 3.8: Both infinity (same sign)
        // a = b = +inf (0x7FF0000000000000)
        check_operand_selection(64'h7FF0000000000000, 64'h7FF0000000000000, 3'd0);

        // Test 3.9: Both negative infinity
        // a = b = -inf (0xFFF0000000000000)
        check_operand_selection(64'hFFF0000000000000, 64'hFFF0000000000000, 3'd0);

        // Test 3.10: +inf and -inf (equal magnitude, both infinity)
        check_operand_selection(64'h7FF0000000000000, 64'hFFF0000000000000, 3'd0);

        // ============================================
        // Additional corner cases
        // ============================================
        $display("Test: Additional corner cases");

        // Test: NaN handling - NaN compared with normal number
        // NaN exponent is all 1s, fraction non-zero, so magnitude comparison
        // treats NaN as having maximum exponent. The DUT will select NaN as larger.
        // a = NaN (0x7FF8000000000000), b = 1.0 (0x3FF0000000000000)
        check_operand_selection(64'h7FF8000000000000, 64'h3FF0000000000000, 3'd0);

        // Test: NaN and NaN (both quiet NaN)
        check_operand_selection(64'h7FF8000000000000, 64'h7FF8000000000000, 3'd0);

        // Test: Different fpu_op values (should not affect operand selection)
        // |a| > |b| with fpu_op = 3'b001
        check_operand_selection(64'h4014000000000000, 64'h4008000000000000, 3'b001);
        // |a| < |b| with fpu_op = 3'b010
        check_operand_selection(64'h4008000000000000, 64'h4014000000000000, 3'b010);
        // |a| == |b| with fpu_op = 3'b100
        check_operand_selection(64'h400921FB54442D18, 64'h400921FB54442D18, 3'b100);

        // Test: Negative zero and positive denormalized
        // a = -0 (0x8000000000000000), b = 0x0000000000000001
        check_operand_selection(64'h8000000000000000, 64'h0000000000000001, 3'd0);

        // Test: Positive zero and negative denormalized
        // a = +0 (0x0000000000000000), b = 0x8000000000000001
        check_operand_selection(64'h0000000000000000, 64'h8000000000000001, 3'd0);

        // All tests passed
        $display("PASS: [REQ_OPERAND_SELECTION]");
        $finish;
    end

endmodule
