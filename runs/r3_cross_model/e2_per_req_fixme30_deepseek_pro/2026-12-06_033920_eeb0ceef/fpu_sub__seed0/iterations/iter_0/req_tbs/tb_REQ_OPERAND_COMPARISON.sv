`timescale 1ns / 1ps

module tb_REQ_OPERAND_COMPARISON;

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

    // Helper function: build a 64-bit IEEE 754 double from sign, exponent, mantissa
    function automatic [63:0] make_double(input logic s, input logic [10:0] e, input logic [51:0] m);
        make_double = {s, e, m};
    endfunction

    // Helper function: extract sign
    function automatic logic get_sign(input [63:0] val);
        get_sign = val[63];
    endfunction

    // Helper function: extract exponent
    function automatic logic [10:0] get_exp(input [63:0] val);
        get_exp = val[62:52];
    endfunction

    // Helper function: extract mantissa
    function automatic logic [51:0] get_man(input [63:0] val);
        get_man = val[51:0];
    endfunction

    // Task to apply stimulus and check comparison flags
    // We cannot directly observe internal flags, but we can infer them from the outputs
    // sign, diff_2, exponent_2. The specification says the module sets flags:
    // expa_gt_expb, expa_et_expb, mana_gtet_manb, a_gtet_b.
    // We will check the sign output and the resulting diff_2/exponent_2 to verify
    // that the comparison logic works correctly.
    // Specifically, sign should reflect the sign of the result of opa - opb.
    // If opa >= opb, sign should be 0 (positive or zero result).
    // If opa < opb, sign should be 1 (negative result).
    // We will also check that the subtraction result is correct for various cases.

    task automatic check_sub(
        input [63:0] a,
        input [63:0] b,
        input [2:0]  op,
        input        expected_sign,
        input [55:0] expected_diff,
        input [10:0] expected_exp
    );
        @(negedge clk);
        opa <= a;
        opb <= b;
        fpu_op <= op;
        enable <= 1'b1;
        @(negedge clk);
        enable <= 1'b0;
        // Wait for the result to propagate (one cycle latency assumed)
        @(negedge clk);
        // Check sign
        if (sign !== expected_sign) begin
            $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Sign mismatch. opa=%h, opb=%h, expected_sign=%b, got=%b",
                   a, b, expected_sign, sign);
        end
        // Check diff_2
        if (diff_2 !== expected_diff) begin
            $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] diff_2 mismatch. opa=%h, opb=%h, expected=%h, got=%h",
                   a, b, expected_diff, diff_2);
        end
        // Check exponent_2
        if (exponent_2 !== expected_exp) begin
            $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] exponent_2 mismatch. opa=%h, opb=%h, expected=%h, got=%h",
                   a, b, expected_exp, exponent_2);
        end
    endtask

    // Task to apply stimulus and only check sign (for comparison flag verification)
    task automatic check_comparison_sign(
        input [63:0] a,
        input [63:0] b,
        input [2:0]  op,
        input        expected_sign
    );
        @(negedge clk);
        opa <= a;
        opb <= b;
        fpu_op <= op;
        enable <= 1'b1;
        @(negedge clk);
        enable <= 1'b0;
        @(negedge clk);
        if (sign !== expected_sign) begin
            $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Sign mismatch for comparison. opa=%h, opb=%h, expected_sign=%b, got=%b",
                   a, b, expected_sign, sign);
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
        fpu_op = 3'b0;

        // Apply reset
        repeat(2) @(negedge clk);
        rst = 0;
        repeat(2) @(negedge clk);

        // ------------------------------------------------------------
        // Test 1: exponent_a > exponent_b
        // opa = 2.0 (0x4000000000000000), opb = 1.0 (0x3FF0000000000000)
        // Expected: opa > opb, sign = 0, result = 1.0
        // ------------------------------------------------------------
        check_sub(
            .a(64'h4000000000000000), // 2.0
            .b(64'h3FF0000000000000), // 1.0
            .op(3'b0),
            .expected_sign(1'b0),
            .expected_diff(56'h10000000000000), // 1.0 mantissa normalized
            .expected_exp(11'h3FF) // exponent 1023
        );

        // ------------------------------------------------------------
        // Test 2: exponent_a < exponent_b
        // opa = 1.0, opb = 2.0
        // Expected: opa < opb, sign = 1, result = -1.0
        // ------------------------------------------------------------
        check_sub(
            .a(64'h3FF0000000000000), // 1.0
            .b(64'h4000000000000000), // 2.0
            .op(3'b0),
            .expected_sign(1'b1),
            .expected_diff(56'h10000000000000), // 1.0 mantissa
            .expected_exp(11'h3FF)
        );

        // ------------------------------------------------------------
        // Test 3: exponent_a == exponent_b, mantissa_a > mantissa_b
        // opa = 1.5 (0x3FF8000000000000), opb = 1.0 (0x3FF0000000000000)
        // Expected: opa > opb, sign = 0, result = 0.5
        // ------------------------------------------------------------
        check_sub(
            .a(64'h3FF8000000000000), // 1.5
            .b(64'h3FF0000000000000), // 1.0
            .op(3'b0),
            .expected_sign(1'b0),
            .expected_diff(56'h10000000000000), // 0.5 mantissa normalized (1.0 * 2^-1)
            .expected_exp(11'h3FE) // exponent 1022
        );

        // ------------------------------------------------------------
        // Test 4: exponent_a == exponent_b, mantissa_a < mantissa_b
        // opa = 1.0, opb = 1.5
        // Expected: opa < opb, sign = 1, result = -0.5
        // ------------------------------------------------------------
        check_sub(
            .a(64'h3FF0000000000000), // 1.0
            .b(64'h3FF8000000000000), // 1.5
            .op(3'b0),
            .expected_sign(1'b1),
            .expected_diff(56'h10000000000000), // 0.5 mantissa
            .expected_exp(11'h3FE)
        );

        // ------------------------------------------------------------
        // Test 5: exponent_a == exponent_b, mantissa_a == mantissa_b
        // opa = 1.0, opb = 1.0
        // Expected: opa == opb, sign = 0, result = 0.0
        // ------------------------------------------------------------
        check_sub(
            .a(64'h3FF0000000000000), // 1.0
            .b(64'h3FF0000000000000), // 1.0
            .op(3'b0),
            .expected_sign(1'b0),
            .expected_diff(56'h0),
            .expected_exp(11'h0)
        );

        // ------------------------------------------------------------
        // Test 6: Denormalized numbers
        // opa = smallest positive denormalized (0x0000000000000001)
        // opb = 0.0
        // Expected: opa > opb, sign = 0
        // ------------------------------------------------------------
        check_sub(
            .a(64'h0000000000000001), // smallest denormalized
            .b(64'h0000000000000000), // 0.0
            .op(3'b0),
            .expected_sign(1'b0),
            .expected_diff(56'h00000000000001), // mantissa
            .expected_exp(11'h000) // exponent 0
        );

        // ------------------------------------------------------------
        // Test 7: Negative numbers
        // opa = -1.0 (0xBFF0000000000000), opb = -2.0 (0xC000000000000000)
        // Expected: opa > opb (since -1 > -2), sign = 0, result = 1.0
        // ------------------------------------------------------------
        check_sub(
            .a(64'hBFF0000000000000), // -1.0
            .b(64'hC000000000000000), // -2.0
            .op(3'b0),
            .expected_sign(1'b0),
            .expected_diff(56'h10000000000000), // 1.0
            .expected_exp(11'h3FF)
        );

        // ------------------------------------------------------------
        // Test 8: Mixed signs
        // opa = 1.0, opb = -1.0
        // Expected: opa > opb, sign = 0, result = 2.0
        // ------------------------------------------------------------
        check_sub(
            .a(64'h3FF0000000000000), // 1.0
            .b(64'hBFF0000000000000), // -1.0
            .op(3'b0),
            .expected_sign(1'b0),
            .expected_diff(56'h10000000000000), // 2.0 mantissa (1.0 * 2^1)
            .expected_exp(11'h400) // exponent 1024
        );

        // ------------------------------------------------------------
        // Test 9: Zero operands
        // opa = 0.0, opb = 0.0
        // Expected: opa == opb, sign = 0, result = 0.0
        // ------------------------------------------------------------
        check_sub(
            .a(64'h0000000000000000),
            .b(64'h0000000000000000),
            .op(3'b0),
            .expected_sign(1'b0),
            .expected_diff(56'h0),
            .expected_exp(11'h0)
        );

        // ------------------------------------------------------------
        // Test 10: Large exponent difference
        // opa = 2^100 (approx 0x4630000000000000), opb = 1.0
        // Expected: opa > opb, sign = 0
        // ------------------------------------------------------------
        check_sub(
            .a(64'h4630000000000000), // large number
            .b(64'h3FF0000000000000), // 1.0
            .op(3'b0),
            .expected_sign(1'b0),
            .expected_diff(56'h0FFFFFFFFFFFFF), // approximate mantissa
            .expected_exp(11'h462) // exponent adjusted
        );

        // ------------------------------------------------------------
        // Additional corner cases for comparison flags
        // We'll use check_comparison_sign to verify sign only for many cases
        // ------------------------------------------------------------

        // Case: exponent_a > exponent_b, both positive
        check_comparison_sign(64'h4000000000000000, 64'h3FF0000000000000, 3'b0, 1'b0);

        // Case: exponent_a < exponent_b, both positive
        check_comparison_sign(64'h3FF0000000000000, 64'h4000000000000000, 3'b0, 1'b1);

        // Case: exponent_a == exponent_b, mantissa_a > mantissa_b
        check_comparison_sign(64'h3FF8000000000000, 64'h3FF0000000000000, 3'b0, 1'b0);

        // Case: exponent_a == exponent_b, mantissa_a < mantissa_b
        check_comparison_sign(64'h3FF0000000000000, 64'h3FF8000000000000, 3'b0, 1'b1);

        // Case: exponent_a == exponent_b, mantissa_a == mantissa_b
        check_comparison_sign(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b0, 1'b0);

        // Case: both negative, exponent_a > exponent_b (more negative)
        check_comparison_sign(64'hC000000000000000, 64'hBFF0000000000000, 3'b0, 1'b1);

        // Case: both negative, exponent_a < exponent_b (less negative)
        check_comparison_sign(64'hBFF0000000000000, 64'hC000000000000000, 3'b0, 1'b0);

        // Case: positive vs negative
        check_comparison_sign(64'h3FF0000000000000, 64'hBFF0000000000000, 3'b0, 1'b0);

        // Case: negative vs positive
        check_comparison_sign(64'hBFF0000000000000, 64'h3FF0000000000000, 3'b0, 1'b1);

        // Case: zero vs positive
        check_comparison_sign(64'h0000000000000000, 64'h3FF0000000000000, 3'b0, 1'b1);

        // Case: positive vs zero
        check_comparison_sign(64'h3FF0000000000000, 64'h0000000000000000, 3'b0, 1'b0);

        // Case: zero vs negative
        check_comparison_sign(64'h0000000000000000, 64'hBFF0000000000000, 3'b0, 1'b0);

        // Case: negative vs zero
        check_comparison_sign(64'hBFF0000000000000, 64'h0000000000000000, 3'b0, 1'b1);

        // Case: denormalized vs normalized
        check_comparison_sign(64'h0008000000000000, 64'h3FF0000000000000, 3'b0, 1'b1);

        // Case: normalized vs denormalized
        check_comparison_sign(64'h3FF0000000000000, 64'h0008000000000000, 3'b0, 1'b0);

        // Case: both denormalized, different values
        check_comparison_sign(64'h0000000000000002, 64'h0000000000000001, 3'b0, 1'b0);
        check_comparison_sign(64'h0000000000000001, 64'h0000000000000002, 3'b0, 1'b1);

        // Case: both denormalized, equal
        check_comparison_sign(64'h0000000000000001, 64'h0000000000000001, 3'b0, 1'b0);

        // Case: NaN handling (if supported, sign may be arbitrary, but we check it doesn't crash)
        // We'll just ensure no fatal error occurs
        check_comparison_sign(64'h7FF8000000000000, 64'h3FF0000000000000, 3'b0, 1'b0); // NaN vs normal

        // Case: Infinity handling
        check_comparison_sign(64'h7FF0000000000000, 64'h3FF0000000000000, 3'b0, 1'b0); // +inf vs normal
        check_comparison_sign(64'h3FF0000000000000, 64'h7FF0000000000000, 3'b0, 1'b1); // normal vs +inf
        check_comparison_sign(64'hFFF0000000000000, 64'h3FF0000000000000, 3'b0, 1'b1); // -inf vs normal
        check_comparison_sign(64'h3FF0000000000000, 64'hFFF0000000000000, 3'b0, 1'b0); // normal vs -inf

        // All tests passed
        $display("PASS: [REQ_OPERAND_COMPARISON]");
        $finish;
    end

endmodule
