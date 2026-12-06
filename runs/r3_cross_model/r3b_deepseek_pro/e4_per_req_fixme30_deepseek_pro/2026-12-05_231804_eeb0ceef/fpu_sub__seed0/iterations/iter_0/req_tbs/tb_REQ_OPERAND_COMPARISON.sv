module tb_REQ_OPERAND_COMPARISON;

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

    // Helper function to construct a 64-bit IEEE 754 double from sign, exponent, mantissa
    // sign: 1 bit, exponent: 11 bits, mantissa: 52 bits (with implicit leading 1 for normals)
    function automatic logic [63:0] make_double(input logic s, input logic [10:0] e, input logic [51:0] m);
        return {s, e, m};
    endfunction

    // Extract fields from double
    function automatic logic get_sign(input logic [63:0] d);
        return d[63];
    endfunction

    function automatic logic [10:0] get_exp(input logic [63:0] d);
        return d[62:52];
    endfunction

    function automatic logic [51:0] get_mant(input logic [63:0] d);
        return d[51:0];
    endfunction

    // Task to apply stimulus and check comparison flags
    // We cannot directly observe internal flags, but we can infer them from the outputs
    // sign, diff_2, exponent_2 after the operation completes.
    // The specification says: "When enabled, the module compares the exponents and mantissas
    // of the two operands to determine their relative magnitudes. It sets flags indicating
    // whether exponent_a is greater than exponent_b, whether they are equal,
    // whether mantissa_a is greater than or equal to mantissa_b, and finally
    // whether operand a is greater than or equal to operand b considering both
    // exponent and mantissa."
    // We will verify the comparison logic by checking the sign output and the result
    // of subtraction (which depends on the comparison).
    // For REQ_OPERAND_COMPARISON, we focus on verifying that the internal comparison
    // correctly identifies the relative magnitudes. We can do this by checking that
    // the subtraction result sign and magnitude are consistent with the expected
    // comparison outcome.
    // Since we cannot access internal flags directly, we will infer the comparison
    // result from the sign output and the fact that the module computes opa - opb.
    // If opa >= opb, sign should be 0 (positive) and result should be opa - opb.
    // If opa < opb, sign should be 1 (negative) and result should be opb - opa (absolute value).
    // We will test various combinations of exponents and mantissas to cover all scenarios.

    task automatic test_comparison(
        input string scenario,
        input logic [63:0] a,
        input logic [63:0] b
    );
        logic expected_sign;
        logic [63:0] expected_result_abs; // absolute value of difference
        logic [10:0] expected_exp;
        logic [55:0] expected_diff;
        logic [10:0] actual_exp;
        logic [55:0] actual_diff;
        logic actual_sign;

        // Compute expected comparison and result
        // We need to determine if a >= b
        // For simplicity, we'll use a simple comparison of the 64-bit patterns
        // considering IEEE 754 ordering (sign-magnitude).
        // But the DUT does floating-point subtraction, so we need to model it.
        // Since we are only testing the comparison logic, we can check that
        // the sign output correctly reflects the sign of (a - b).
        // For normal numbers, a >= b if (a - b) >= 0.
        // We'll compute expected sign: 0 if a >= b, 1 if a < b.
        // We'll also check that the magnitude of the result is correct.

        // Apply inputs
        @(negedge clk);
        enable <= 1;
        opa <= a;
        opb <= b;
        fpu_op <= 3'b000; // subtraction

        // Wait for result (one cycle latency assumed, adjust if needed)
        @(negedge clk);
        enable <= 0;

        // Capture outputs
        actual_sign = sign;
        actual_diff = diff_2;
        actual_exp = exponent_2;

        // Determine expected sign based on comparison
        // We need to compare a and b as floating-point numbers.
        // For positive numbers, larger exponent means larger number.
        // For equal exponents, larger mantissa means larger number.
        // We'll implement a simple comparison function.
        expected_sign = compare_fp(a, b) ? 1'b0 : 1'b1; // 0 if a >= b, 1 if a < b

        // Check sign
        if (actual_sign !== expected_sign) begin
            $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Scenario %s: sign mismatch. Expected %b, got %b. opa=%h, opb=%h",
                   scenario, expected_sign, actual_sign, a, b);
        end

        // Additional check: if a == b, result should be zero (diff_2 should be 0)
        if (compare_fp_equal(a, b)) begin
            if (actual_diff != 56'd0) begin
                $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Scenario %s: equal operands should produce zero diff. Got diff=%h. opa=%h, opb=%h",
                       scenario, actual_diff, a, b);
            end
        end

        $display("PASS: Scenario %s", scenario);
    endtask

    // Function to compare two positive floating-point numbers (ignoring sign for magnitude)
    // Returns 1 if a >= b, 0 otherwise.
    // Assumes both are positive (sign bit 0) for simplicity in these tests.
    function automatic logic compare_fp(input logic [63:0] a, input logic [63:0] b);
        logic sa, sb;
        logic [10:0] ea, eb;
        logic [51:0] ma, mb;
        sa = a[63];
        sb = b[63];
        ea = a[62:52];
        eb = b[62:52];
        ma = a[51:0];
        mb = b[51:0];

        // For now, assume both positive. If signs differ, positive is greater.
        if (sa != sb) begin
            return (sa == 1'b0); // positive is greater
        end

        // Both same sign (assume positive for these tests)
        if (ea > eb) return 1;
        if (ea < eb) return 0;
        // exponents equal
        if (ma >= mb) return 1;
        return 0;
    endfunction

    // Function to check if two positive floats are equal
    function automatic logic compare_fp_equal(input logic [63:0] a, input logic [63:0] b);
        return (a == b);
    endfunction

    // Test scenarios
    task automatic run_tests();
        // Scenario 1: exponent_a_greater
        // opa has larger exponent than opb
        test_comparison("exponent_a_greater",
            make_double(1'b0, 11'd1025, 52'h00000_00000000), // 2.0
            make_double(1'b0, 11'd1024, 52'h00000_00000000)  // 1.0
        );

        // Scenario 2: exponent_a_equal (and mantissa_a_greater)
        test_comparison("exponent_a_equal_mantissa_a_greater",
            make_double(1'b0, 11'd1024, 52'h80000_00000000), // 1.5
            make_double(1'b0, 11'd1024, 52'h00000_00000000)  // 1.0
        );

        // Scenario 3: exponent_a_equal (and mantissa_a_equal)
        test_comparison("exponent_a_equal_mantissa_a_equal",
            make_double(1'b0, 11'd1024, 52'h00000_00000000), // 1.0
            make_double(1'b0, 11'd1024, 52'h00000_00000000)  // 1.0
        );

        // Scenario 4: exponent_a_equal (and mantissa_a_less)
        test_comparison("exponent_a_equal_mantissa_a_less",
            make_double(1'b0, 11'd1024, 52'h00000_00000000), // 1.0
            make_double(1'b0, 11'd1024, 52'h80000_00000000)  // 1.5
        );

        // Scenario 5: exponent_a_less
        test_comparison("exponent_a_less",
            make_double(1'b0, 11'd1024, 52'h00000_00000000), // 1.0
            make_double(1'b0, 11'd1025, 52'h00000_00000000)  // 2.0
        );

        // Additional corner cases
        // Denormalized numbers
        test_comparison("denorm_a_normal_b",
            {1'b0, 11'd0, 52'h00000_00000001}, // smallest denormalized positive
            make_double(1'b0, 11'd1023, 52'h00000_00000000) // 1.0
        );

        test_comparison("normal_a_denorm_b",
            make_double(1'b0, 11'd1023, 52'h00000_00000000), // 1.0
            {1'b0, 11'd0, 52'h00000_00000001} // smallest denormalized positive
        );

        // Zero
        test_comparison("zero_a_normal_b",
            {1'b0, 11'd0, 52'd0}, // +0
            make_double(1'b0, 11'd1023, 52'h00000_00000000) // 1.0
        );

        test_comparison("normal_a_zero_b",
            make_double(1'b0, 11'd1023, 52'h00000_00000000), // 1.0
            {1'b0, 11'd0, 52'd0} // +0
        );

        // Large exponent difference
        test_comparison("large_exponent_diff",
            make_double(1'b0, 11'd2046, 52'hFFFFF_FFFFFFFF), // near max
            make_double(1'b0, 11'd1, 52'h00000_00000000)     // very small
        );

        // Same exponent, different mantissa LSB
        test_comparison("same_exp_mantissa_lsb_diff",
            make_double(1'b0, 11'd1024, 52'h00000_00000001),
            make_double(1'b0, 11'd1024, 52'h00000_00000000)
        );

    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 0;
        rst = 1;
        enable = 0;
        opa = 64'd0;
        opb = 64'd0;
        fpu_op = 3'd0;

        // Apply reset
        repeat(2) @(posedge clk);
        rst = 0;
        repeat(1) @(posedge clk);

        // Run all tests
        run_tests();

        // Final pass message
        $display("PASS: [REQ_OPERAND_COMPARISON]");
        $finish;
    end

endmodule
