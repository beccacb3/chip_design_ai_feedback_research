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

        // Apply inputs at negedge to avoid races with DUT sampling
        @(negedge clk);
        opa    <= a;
        opb    <= b;
        fpu_op <= op;
        enable <= 1'b1;

        // Wait for DUT to process: keep enable asserted for at least one full
        // clock cycle so the sequential logic latches the comparison result.
        // The DUT updates its internal registers on the rising edge.
        @(negedge clk);
        // Now the DUT has seen enable=1 for a full cycle and should have
        // updated its internal state. Deassert enable and check.
        enable <= 1'b0;

        // Allow a small delay for combinational logic to settle after the
        // last clock edge, then sample internal signals.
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
        fpu_op = 3'b000;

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
