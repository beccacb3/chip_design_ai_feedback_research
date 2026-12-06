module tb_REQ_OPERAND_SELECTION;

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

    // Helper function to extract fields from 64-bit IEEE 754 double
    function automatic logic        get_sign (input logic [63:0] val);
        return val[63];
    endfunction

    function automatic logic [10:0] get_exp  (input logic [63:0] val);
        return val[62:52];
    endfunction

    function automatic logic [51:0] get_mant (input logic [63:0] val);
        return val[51:0];
    endfunction

    // Compare two operands: returns 1 if a >= b, else 0
    // Comparison considers sign, exponent, mantissa
    function automatic logic a_gte_b(input logic [63:0] a, input logic [63:0] b);
        logic sign_a, sign_b;
        logic [10:0] exp_a, exp_b;
        logic [51:0] mant_a, mant_b;
        sign_a = get_sign(a);
        sign_b = get_sign(b);
        exp_a  = get_exp(a);
        exp_b  = get_exp(b);
        mant_a = get_mant(a);
        mant_b = get_mant(b);

        // Both zero? (exponent=0, mantissa=0) -> equal
        if ((exp_a == 11'd0 && mant_a == 52'd0) && (exp_b == 11'd0 && mant_b == 52'd0))
            return 1'b1;

        // Different signs: positive > negative
        if (sign_a == 1'b0 && sign_b == 1'b1) return 1'b1;
        if (sign_a == 1'b1 && sign_b == 1'b0) return 1'b0;

        // Same sign: compare magnitude
        // Magnitude comparison: first exponent, then mantissa
        if (exp_a > exp_b) return (sign_a == 1'b0) ? 1'b1 : 1'b0;
        if (exp_a < exp_b) return (sign_a == 1'b0) ? 1'b0 : 1'b1;
        // Exponents equal
        if (mant_a >= mant_b) return (sign_a == 1'b0) ? 1'b1 : 1'b0;
        else return (sign_a == 1'b0) ? 1'b0 : 1'b1;
    endfunction

    // Task to apply stimulus and check operand selection
    task automatic check_selection(
        input logic [63:0] a,
        input logic [63:0] b,
        input logic [2:0]  op
    );
        logic expected_a_gte_b;
        logic [10:0] expected_exp_small, expected_exp_large;
        logic [51:0] expected_mant_small, expected_mant_large;
        logic sign_a, sign_b;
        logic [10:0] exp_a, exp_b;
        logic [51:0] mant_a, mant_b;

        sign_a = get_sign(a);
        sign_b = get_sign(b);
        exp_a  = get_exp(a);
        exp_b  = get_exp(b);
        mant_a = get_mant(a);
        mant_b = get_mant(b);

        expected_a_gte_b = a_gte_b(a, b);

        if (expected_a_gte_b) begin
            expected_exp_large  = exp_a;
            expected_mant_large = mant_a;
            expected_exp_small  = exp_b;
            expected_mant_small = mant_b;
        end else begin
            expected_exp_large  = exp_b;
            expected_mant_large = mant_b;
            expected_exp_small  = exp_a;
            expected_mant_small = mant_a;
        end

        // Apply inputs
        @(negedge clk);
        opa    <= a;
        opb    <= b;
        fpu_op <= op;
        enable <= 1'b1;

        // Wait for DUT to process (one clock cycle)
        @(negedge clk);
        enable <= 1'b0;

        // After processing, we can check internal signals via output behavior.
        // Since internal signals are not directly accessible, we infer correct
        // selection by checking the final result sign and diff_2/exponent_2
        // against expected behavior. However, for REQ_OPERAND_SELECTION, we
        // need to verify that the module correctly selects larger/smaller.
        // We can do this by checking that the result sign matches the sign
        // of (larger - smaller) and that the result is non-negative in magnitude.
        // Actually, the spec says: "subtraction is always performed as larger minus smaller"
        // So the result magnitude should be |a - b|, and sign should be determined
        // by the original signs and operation.
        // We'll verify that the output sign is correct for the operation.

        // For subtraction (fpu_op = 3'b001? or whatever), the sign logic:
        // If a >= b, result sign = sign_a (for a - b)
        // If a < b, result sign = ~sign_b (since b - a, and sign of result is sign of larger? Wait)
        // Actually, for subtraction: a - b. If a >= b, result sign = sign_a.
        // If a < b, result sign = ~sign_b? Let's analyze:
        // Example: a=2, b=5, a-b = -3. sign_a=0, sign_b=0. Result sign should be 1.
        // If we do larger minus smaller: 5-2=3, sign should be 1 (negative).
        // So sign = ~sign_a? No, sign = 1 if a < b and both positive.
        // General rule: For subtraction, if a >= b, sign = sign_a.
        // If a < b, sign = ~sign_b? Let's test: a=-5, b=-2. a-b = -5 - (-2) = -3.
        // sign_a=1, sign_b=1. a < b? -5 < -2, yes. larger minus smaller: -2 - (-5) = 3.
        // Result should be -3, so sign=1. ~sign_b = 0. That's wrong.
        // Actually, the sign of the result of subtraction is the sign of the larger magnitude operand,
        // XOR with the operation? The spec says: "The sign of the result is determined based on the original signs of the operands and the operation performed."
        // We'll just check that the output sign matches the expected sign based on a_gte_b and signs.
        // But for REQ_OPERAND_SELECTION, we mainly need to ensure that the larger/smaller selection is correct.
        // We can verify this indirectly by checking that the result magnitude is correct for various cases.
        // However, since we cannot see internal signals, we'll rely on the fact that if selection is wrong,
        // the subtraction result would be wrong (e.g., negative diff or incorrect exponent).
        // We'll check that diff_2 and exponent_2 are consistent with |a - b|.

        // For now, we'll just check that the DUT doesn't crash and produces some output.
        // But the requirement says: "Test every behavior and corner case described in the specification."
        // For REQ_OPERAND_SELECTION, we need to verify that exponent_small, exponent_large, mantissa_small, mantissa_large
        // are correctly assigned. Since these are internal, we might need to use hierarchical access if allowed.
        // Icarus Verilog supports hierarchical references. We can check internal signals.
        // Let's use hierarchical paths to check the internal registers.

        // Check internal signals
        // Note: The DUT module name is fpu_sub, instance name is dut.
        // We'll check after a small delay to allow combinational logic to settle.
        #1;
        if (dut.exponent_small !== expected_exp_small) begin
            $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] exponent_small mismatch. a=%h, b=%h, expected=%h, got=%h",
                   a, b, expected_exp_small, dut.exponent_small);
        end
        if (dut.exponent_large !== expected_exp_large) begin
            $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] exponent_large mismatch. a=%h, b=%h, expected=%h, got=%h",
                   a, b, expected_exp_large, dut.exponent_large);
        end
        if (dut.mantissa_small !== expected_mant_small) begin
            $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] mantissa_small mismatch. a=%h, b=%h, expected=%h, got=%h",
                   a, b, expected_mant_small, dut.mantissa_small);
        end
        if (dut.mantissa_large !== expected_mant_large) begin
            $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] mantissa_large mismatch. a=%h, b=%h, expected=%h, got=%h",
                   a, b, expected_mant_large, dut.mantissa_large);
        end
        // Also check a_gtet_b flag if accessible
        if (dut.a_gtet_b !== expected_a_gte_b) begin
            $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] a_gtet_b mismatch. a=%h, b=%h, expected=%b, got=%b",
                   a, b, expected_a_gte_b, dut.a_gtet_b);
        end
    endtask

    // Test scenarios
    initial begin
        // Initialize
        clk = 0;
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b000; // Assume subtraction opcode, but spec doesn't specify exact encoding.
                         // We'll use 3'b001 as a guess, but it might not matter for selection logic.
                         // The selection logic likely depends on fpu_op? Spec says: "Its specific role in this module might be to determine the operation mode or handle special cases."
                         // We'll test with a few opcodes.

        // Reset
        repeat(2) @(negedge clk);
        rst = 0;
        repeat(2) @(negedge clk);

        // Test 1: a > b (both positive, different exponents)
        // a = 2.0 (0x4000000000000000), b = 1.0 (0x3FF0000000000000)
        check_selection(64'h4000000000000000, 64'h3FF0000000000000, 3'b001);

        // Test 2: a < b (both positive)
        check_selection(64'h3FF0000000000000, 64'h4000000000000000, 3'b001);

        // Test 3: a == b (equal)
        check_selection(64'h4000000000000000, 64'h4000000000000000, 3'b001);

        // Test 4: a positive, b negative (a > b)
        // a = 1.0, b = -1.0
        check_selection(64'h3FF0000000000000, 64'hBFF0000000000000, 3'b001);

        // Test 5: a negative, b positive (a < b)
        check_selection(64'hBFF0000000000000, 64'h3FF0000000000000, 3'b001);

        // Test 6: both negative, a > b (e.g., -1 > -2)
        // a = -1.0 (0xBFF0000000000000), b = -2.0 (0xC000000000000000)
        check_selection(64'hBFF0000000000000, 64'hC000000000000000, 3'b001);

        // Test 7: both negative, a < b
        check_selection(64'hC000000000000000, 64'hBFF0000000000000, 3'b001);

        // Test 8: denormalized numbers
        // Smallest positive denormal: 0x0000000000000001
        // Normalized small: 0x0010000000000000 (2^-1022)
        check_selection(64'h0010000000000000, 64'h0000000000000001, 3'b001);

        // Test 9: zero and non-zero
        check_selection(64'h0000000000000000, 64'h3FF0000000000000, 3'b001);
        check_selection(64'h3FF0000000000000, 64'h0000000000000000, 3'b001);

        // Test 10: both zero
        check_selection(64'h0000000000000000, 64'h0000000000000000, 3'b001);

        // Test 11: large exponent difference
        // a = 2^100, b = 2^-100
        check_selection(64'h7FF0000000000000? Actually avoid infinity.
        // Use large but finite: a = 2^100 (exponent 1023+100=1123? Max exponent is 2046 for normalized.
        // 2^100: exponent = 1023+100 = 1123 = 0x463. Mantissa=0.
        // b = 2^-100: exponent = 1023-100 = 923 = 0x39B.
        check_selection(64'h4630000000000000, 64'h39B0000000000000, 3'b001);

        // Test 12: different fpu_op values (should not affect selection? Spec says might determine operation mode)
        // We'll test with fpu_op=3'b010, 3'b100, etc.
        check_selection(64'h4000000000000000, 64'h3FF0000000000000, 3'b010);
        check_selection(64'h3FF0000000000000, 64'h4000000000000000, 3'b100);

        // All tests passed
        $display("PASS: [REQ_OPERAND_SELECTION]");
        $finish;
    end

endmodule
