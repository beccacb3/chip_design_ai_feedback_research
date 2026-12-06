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

    // Maximum wait cycles for multi-cycle DUT operation
    // The normalization may shift up to 55 positions plus pipeline overhead
    localparam int MAX_WAIT_CYCLES = 100;

    // Helper function to construct a 64-bit IEEE 754 double from sign, exponent, mantissa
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

    // Determine if magnitude of a >= magnitude of b
    function automatic logic mag_compare_ge(input logic [63:0] a, input logic [63:0] b);
        logic [10:0] ea, eb;
        logic [51:0] ma, mb;
        logic        a_is_denorm, b_is_denorm;
        logic        a_is_zero, b_is_zero;
        ea = a[62:52];
        eb = b[62:52];
        ma = a[51:0];
        mb = b[51:0];
        a_is_denorm = (ea == 11'd0) && (ma != 52'd0);
        b_is_denorm = (eb == 11'd0) && (mb != 52'd0);
        a_is_zero   = (ea == 11'd0) && (ma == 52'd0);
        b_is_zero   = (eb == 11'd0) && (mb == 52'd0);

        if (a_is_zero && b_is_zero) return 1;
        if (a_is_zero) return 0;
        if (b_is_zero) return 1;

        if (!a_is_denorm && !b_is_denorm) begin
            if (ea > eb) return 1;
            if (ea < eb) return 0;
        end else if (a_is_denorm && !b_is_denorm) begin
            return 0;
        end else if (!a_is_denorm && b_is_denorm) begin
            return 1;
        end else begin
            if (ma > mb) return 1;
            if (ma < mb) return 0;
            return 1;
        end

        if (ma > mb) return 1;
        if (ma < mb) return 0;
        return 1;
    endfunction

    // Check if two positive floats are equal in magnitude
    function automatic logic mag_compare_eq(input logic [63:0] a, input logic [63:0] b);
        return (a[62:0] == b[62:0]);
    endfunction

    // Check if a double represents zero (positive or negative)
    function automatic logic is_zero(input logic [63:0] d);
        return (d[62:0] == 63'd0);
    endfunction

    // Wait for DUT to complete its multi-cycle operation
    // Returns when diff_2 stabilizes or max cycles reached
    task automatic wait_for_result();
        int cycles;
        logic [55:0] prev_diff;
        logic [10:0] prev_exp;
        logic        prev_sign;
        logic        stable;
        cycles = 0;
        stable = 0;
        prev_diff = diff_2;
        prev_exp  = exponent_2;
        prev_sign = sign;
        while (cycles < MAX_WAIT_CYCLES && !stable) begin
            @(negedge clk);
            cycles = cycles + 1;
            if (diff_2 == prev_diff && exponent_2 == prev_exp && sign == prev_sign) begin
                stable = 1;
            end else begin
                prev_diff = diff_2;
                prev_exp  = exponent_2;
                prev_sign = sign;
                stable = 0;
            end
        end
    endtask

    // Task to apply stimulus and verify comparison logic
    task automatic test_comparison(
        input string scenario,
        input logic [63:0] a,
        input logic [63:0] b
    );
        logic        sa, sb;
        logic [10:0] ea, eb;
        logic [51:0] ma, mb;
        logic        a_gtet_b_expected;
        logic        expa_gt_expb_expected;
        logic        expa_et_expb_expected;
        logic        mana_gtet_manb_expected;
        logic        actual_sign;
        logic [55:0] actual_diff;
        logic [10:0] actual_exp;

        sa = a[63];
        sb = b[63];
        ea = a[62:52];
        eb = b[62:52];
        ma = a[51:0];
        mb = b[51:0];

        // Compute expected comparison flags
        expa_gt_expb_expected = (ea > eb);
        expa_et_expb_expected = (ea == eb);
        mana_gtet_manb_expected = (ma >= mb);
        a_gtet_b_expected = mag_compare_ge(a, b);

        // Apply inputs on negedge to avoid races
        @(negedge clk);
        enable <= 1;
        opa <= a;
        opb <= b;
        fpu_op <= 3'b000; // subtraction

        // Deassert enable after one cycle
        @(negedge clk);
        enable <= 0;

        // Wait for multi-cycle DUT to finish computation
        wait_for_result();

        // Capture outputs
        actual_sign = sign;
        actual_diff = diff_2;
        actual_exp = exponent_2;

        // Verify comparison by checking subtraction result correctness
        if (sa == sb) begin
            // Same sign: result should be positive magnitude of difference
            if (actual_sign !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Scenario %s: sign should be 0 for same-sign subtraction. Got %b. opa=%h, opb=%h",
                       scenario, actual_sign, a, b);
            end

            // If operands are equal in magnitude, diff should be zero
            if (mag_compare_eq(a, b)) begin
                if (actual_diff != 56'd0) begin
                    $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Scenario %s: equal operands should produce zero diff. Got diff=%h. opa=%h, opb=%h",
                           scenario, actual_diff, a, b);
                end
            end else begin
                // Non-equal: diff should be non-zero
                if (actual_diff == 56'd0) begin
                    $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Scenario %s: unequal operands should produce non-zero diff. opa=%h, opb=%h",
                           scenario, a, b);
                end
            end
        end else begin
            // Different signs: subtraction becomes addition of magnitudes
            if (is_zero(a) && is_zero(b)) begin
                if (actual_diff != 56'd0) begin
                    $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Scenario %s: zero operands should produce zero diff. Got diff=%h. opa=%h, opb=%h",
                           scenario, actual_diff, a, b);
                end
            end else begin
                // Non-zero operands with different signs: result should be non-zero
                if (actual_diff == 56'd0) begin
                    $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Scenario %s: non-zero operands with different signs should produce non-zero diff. opa=%h, opb=%h",
                           scenario, a, b);
                end
            end
        end

        $display("PASS: Scenario %s", scenario);
    endtask

    // Test scenarios
    task automatic run_tests();
        // Scenario 1: exponent_a_greater
        test_comparison("exponent_a_greater",
            make_double(1'b0, 11'd1025, 52'h00000_00000000), // 2.0
            make_double(1'b0, 11'd1024, 52'h00000_00000000)  // 1.0
        );

        // Scenario 2: exponent_a_equal, mantissa_a_greater
        test_comparison("exponent_a_equal_mantissa_a_greater",
            make_double(1'b0, 11'd1024, 52'h80000_00000000), // 1.5
            make_double(1'b0, 11'd1024, 52'h00000_00000000)  // 1.0
        );

        // Scenario 3: exponent_a_equal, mantissa_a_equal
        test_comparison("exponent_a_equal_mantissa_a_equal",
            make_double(1'b0, 11'd1024, 52'h00000_00000000), // 1.0
            make_double(1'b0, 11'd1024, 52'h00000_00000000)  // 1.0
        );

        // Scenario 4: exponent_a_equal, mantissa_a_less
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

        // Zero cases
        test_comparison("zero_a_normal_b",
            {1'b0, 11'd0, 52'd0}, // +0
            make_double(1'b0, 11'd1023, 52'h00000_00000000) // 1.0
        );

        test_comparison("normal_a_zero_b",
            make_double(1'b0, 11'd1023, 52'h00000_00000000), // 1.0
            {1'b0, 11'd0, 52'd0} // +0
        );

        // Both zero
        test_comparison("zero_a_zero_b",
            {1'b0, 11'd0, 52'd0}, // +0
            {1'b0, 11'd0, 52'd0}  // +0
        );

        // Large exponent difference
        test_comparison("large_exponent_diff",
            make_double(1'b0, 11'd2046, 52'hFFFFF_FFFFFFFF), // near max
            make_double(1'b0, 11'd1,    52'h00000_00000000)  // very small
        );

        // Same exponent, mantissa LSB difference
        test_comparison("same_exp_mantissa_lsb_diff",
            make_double(1'b0, 11'd1024, 52'h00000_00000001),
            make_double(1'b0, 11'd1024, 52'h00000_00000000)
        );

        // Different signs, same magnitude
        test_comparison("diff_sign_same_mag",
            make_double(1'b0, 11'd1024, 52'h00000_00000000), // +1.0
            make_double(1'b1, 11'd1024, 52'h00000_00000000)  // -1.0
        );

        // Both negative, exponent_a_greater
        test_comparison("both_neg_exponent_a_greater",
            make_double(1'b1, 11'd1025, 52'h00000_00000000), // -2.0
            make_double(1'b1, 11'd1024, 52'h00000_00000000)  // -1.0
        );

        // Both negative, exponent_a_less
        test_comparison("both_neg_exponent_a_less",
            make_double(1'b1, 11'd1024, 52'h00000_00000000), // -1.0
            make_double(1'b1, 11'd1025, 52'h00000_00000000)  // -2.0
        );

        // Different signs, both zero
        test_comparison("diff_sign_both_zero",
            {1'b0, 11'd0, 52'd0}, // +0
            {1'b1, 11'd0, 52'd0}  // -0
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
