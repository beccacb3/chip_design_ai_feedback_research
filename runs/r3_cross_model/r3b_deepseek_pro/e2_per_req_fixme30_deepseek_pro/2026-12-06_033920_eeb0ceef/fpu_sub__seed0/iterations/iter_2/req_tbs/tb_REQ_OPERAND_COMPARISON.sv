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

    // -----------------------------------------------------------------------
    // Helper: wait for DUT pipeline to produce a valid result.
    // The DUT has a multi-cycle latency. We apply stimulus, then wait
    // enough cycles for the result to settle before checking.
    // -----------------------------------------------------------------------
    task automatic wait_for_result();
        // The DUT requires several cycles to complete the subtraction.
        // After deasserting enable, we wait a conservative number of cycles
        // to ensure the output is valid. 10 cycles is safe for a typical
        // multi-cycle FPU pipeline.
        repeat(10) @(negedge clk);
    endtask

    // -----------------------------------------------------------------------
    // Task: apply stimulus and check full subtraction result
    // -----------------------------------------------------------------------
    task automatic check_sub(
        input [63:0] a,
        input [63:0] b,
        input [2:0]  op,
        input        expected_sign,
        input [55:0] expected_diff,
        input [10:0] expected_exp
    );
        // Drive inputs on negedge to avoid races with DUT sampling
        @(negedge clk);
        opa   <= a;
        opb   <= b;
        fpu_op <= op;
        enable <= 1'b1;
        @(negedge clk);
        enable <= 1'b0;

        // Wait for the result to propagate through the pipeline
        wait_for_result();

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

    // -----------------------------------------------------------------------
    // Task: apply stimulus and only check sign (for comparison flag verification)
    // -----------------------------------------------------------------------
    task automatic check_comparison_sign(
        input [63:0] a,
        input [63:0] b,
        input [2:0]  op,
        input        expected_sign
    );
        @(negedge clk);
        opa   <= a;
        opb   <= b;
        fpu_op <= op;
        enable <= 1'b1;
        @(negedge clk);
        enable <= 1'b0;

        wait_for_result();

        if (sign !== expected_sign) begin
            $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Sign mismatch for comparison. opa=%h, opb=%h, expected_sign=%b, got=%b",
                   a, b, expected_sign, sign);
        end
    endtask

    // -----------------------------------------------------------------------
    // Main test sequence
    // -----------------------------------------------------------------------
    initial begin
        // Initialize
        clk    = 0;
        rst    = 1;
        enable = 0;
        opa    = 64'h0;
        opb    = 64'h0;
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
        check_sub(64'h4000000000000000, 64'h3FF0000000000000, 3'b0, 1'b0, 56'h10000000000000, 11'h3FF);

        // ------------------------------------------------------------
        // Test 2: exponent_a < exponent_b
        // opa = 1.0, opb = 2.0
        // Expected: opa < opb, sign = 1, result = -1.0
        // ------------------------------------------------------------
        check_sub(64'h3FF0000000000000, 64'h4000000000000000, 3'b0, 1'b1, 56'h10000000000000, 11'h3FF);

        // ------------------------------------------------------------
        // Test 3: exponent_a == exponent_b, mantissa_a > mantissa_b
        // opa = 1.5 (0x3FF8000000000000), opb = 1.0 (0x3FF0000000000000)
        // Expected: opa > opb, sign = 0, result = 0.5
        // ------------------------------------------------------------
        check_sub(64'h3FF8000000000000, 64'h3FF0000000000000, 3'b0, 1'b0, 56'h10000000000000, 11'h3FE);

        // ------------------------------------------------------------
        // Test 4: exponent_a == exponent_b, mantissa_a < mantissa_b
        // opa = 1.0, opb = 1.5
        // Expected: opa < opb, sign = 1, result = -0.5
        // ------------------------------------------------------------
        check_sub(64'h3FF0000000000000, 64'h3FF8000000000000, 3'b0, 1'b1, 56'h10000000000000, 11'h3FE);

        // ------------------------------------------------------------
        // Test 5: exponent_a == exponent_b, mantissa_a == mantissa_b
        // opa = 1.0, opb = 1.0
        // Expected: opa == opb, sign = 0, result = 0.0
        // ------------------------------------------------------------
        check_sub(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b0, 1'b0, 56'h0, 11'h0);

        // ------------------------------------------------------------
        // Test 6: Denormalized numbers
        // opa = smallest positive denormalized (0x0000000000000001)
        // opb = 0.0
        // Expected: opa > opb, sign = 0
        // ------------------------------------------------------------
        check_sub(64'h0000000000000001, 64'h0000000000000000, 3'b0, 1'b0, 56'h00000000000001, 11'h000);

        // ------------------------------------------------------------
        // Test 7: Negative numbers
        // opa = -1.0 (0xBFF0000000000000), opb = -2.0 (0xC000000000000000)
        // Expected: opa > opb (since -1 > -2), sign = 0, result = 1.0
        // ------------------------------------------------------------
        check_sub(64'hBFF0000000000000, 64'hC000000000000000, 3'b0, 1'b0, 56'h10000000000000, 11'h3FF);

        // ------------------------------------------------------------
        // Test 8: Mixed signs
        // opa = 1.0, opb = -1.0
        // Expected: opa > opb, sign = 0, result = 2.0
        // ------------------------------------------------------------
        check_sub(64'h3FF0000000000000, 64'hBFF0000000000000, 3'b0, 1'b0, 56'h10000000000000, 11'h400);

        // ------------------------------------------------------------
        // Test 9: Zero operands
        // opa = 0.0, opb = 0.0
        // Expected: opa == opb, sign = 0, result = 0.0
        // ------------------------------------------------------------
        check_sub(64'h0000000000000000, 64'h0000000000000000, 3'b0, 1'b0, 56'h0, 11'h0);

        // ------------------------------------------------------------
        // Test 10: Large exponent difference
        // opa = 2^100 (approx 0x4630000000000000), opb = 1.0
        // Expected: opa > opb, sign = 0
        // ------------------------------------------------------------
        check_sub(64'h4630000000000000, 64'h3FF0000000000000, 3'b0, 1'b0, 56'h0FFFFFFFFFFFFF, 11'h462);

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
        check_comparison_sign(64'h7FF8000000000000, 64'h3FF0000000000000, 3'b0, 1'b0);

        // Case: Infinity handling
        check_comparison_sign(64'h7FF0000000000000, 64'h3FF0000000000000, 3'b0, 1'b0);
        check_comparison_sign(64'h3FF0000000000000, 64'h7FF0000000000000, 3'b0, 1'b1);
        check_comparison_sign(64'hFFF0000000000000, 64'h3FF0000000000000, 3'b0, 1'b1);
        check_comparison_sign(64'h3FF0000000000000, 64'hFFF0000000000000, 3'b0, 1'b0);

        // All tests passed
        $display("PASS: [REQ_OPERAND_COMPARISON]");
        $finish;
    end

endmodule
