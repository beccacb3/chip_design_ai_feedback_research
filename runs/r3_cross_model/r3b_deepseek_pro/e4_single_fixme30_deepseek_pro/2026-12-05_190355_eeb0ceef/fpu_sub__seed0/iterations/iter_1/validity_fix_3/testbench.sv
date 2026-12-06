// Self-checking testbench for fpu_sub module
// Tests all behaviors and corner cases from the specification

`timescale 1ns / 1ps

module tb_fpu_sub;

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

    // Helper function: create 64-bit IEEE 754 double from sign, exponent, mantissa
    function [63:0] make_double;
        input        s;
        input [10:0] e;
        input [51:0] m;
        begin
            make_double = {s, e, m};
        end
    endfunction

    // Helper function: compare two doubles by magnitude (ignoring sign)
    // Returns 1 if |a| > |b|, 0 if |a| < |b|, and for equal magnitude
    // returns 1 if |a| == |b| (treating a as >= b)
    function compare_magnitude_ge;
        input [63:0] a;
        input [63:0] b;
        reg [10:0] exp_a, exp_b;
        reg [51:0] man_a, man_b;
        begin
            exp_a = a[62:52];
            exp_b = b[62:52];
            man_a = a[51:0];
            man_b = b[51:0];
            if (exp_a > exp_b)
                compare_magnitude_ge = 1'b1;
            else if (exp_a < exp_b)
                compare_magnitude_ge = 1'b0;
            else if (man_a >= man_b)
                compare_magnitude_ge = 1'b1;
            else
                compare_magnitude_ge = 1'b0;
        end
    endfunction

    // Helper function: compute expected sign per specification
    // If |a| >= |b|: sign = opa[63]
    // If |a| < |b|:  sign = ~opb[63] ^ (fpu_op == 3'b000)
    function compute_expected_sign;
        input [63:0] a;
        input [63:0] b;
        input [2:0]  op;
        reg           a_ge_b_mag;
        begin
            a_ge_b_mag = compare_magnitude_ge(a, b);
            if (a_ge_b_mag)
                compute_expected_sign = a[63];
            else
                compute_expected_sign = (~b[63]) ^ (op == 3'b000);
        end
    endfunction

    // Task: apply reset and check outputs
    task test_reset;
        begin
            @(negedge clk);
            rst <= 1'b1;
            enable <= 1'b0;
            opa <= 64'd0;
            opb <= 64'd0;
            fpu_op <= 3'b000;
            @(negedge clk);
            // Check outputs after reset
            if (sign !== 1'b0) begin
                $fatal(1, "[REQ_RESET] FAIL: sign not zero after reset, got %b", sign);
            end
            if (diff_2 !== 56'd0) begin
                $fatal(1, "[REQ_RESET] FAIL: diff_2 not zero after reset, got %h", diff_2);
            end
            if (exponent_2 !== 11'd0) begin
                $fatal(1, "[REQ_RESET] FAIL: exponent_2 not zero after reset, got %d", exponent_2);
            end
            $display("[REQ_RESET] PASS: reset_asserted");
        end
    endtask

    // Task: apply reset with enable high
    task test_reset_with_enable;
        begin
            @(negedge clk);
            rst <= 1'b1;
            enable <= 1'b1;
            opa <= make_double(1'b0, 11'd1024, 52'h123456789ABCD);
            opb <= make_double(1'b1, 11'd1023, 52'hFEDCBA9876543);
            fpu_op <= 3'b000;
            @(negedge clk);
            if (sign !== 1'b0) begin
                $fatal(1, "[REQ_RESET] FAIL: sign not zero after reset with enable, got %b", sign);
            end
            if (diff_2 !== 56'd0) begin
                $fatal(1, "[REQ_RESET] FAIL: diff_2 not zero after reset with enable, got %h", diff_2);
            end
            if (exponent_2 !== 11'd0) begin
                $fatal(1, "[REQ_RESET] FAIL: exponent_2 not zero after reset with enable, got %d", exponent_2);
            end
            $display("[REQ_RESET] PASS: reset_asserted_with_enable");
        end
    endtask

    // Task: test operand decomposition (verify module produces outputs for valid inputs)
    task test_operand_decomposition;
        input [63:0] a;
        input [63:0] b;
        input [2:0]  op;
        begin
            @(negedge clk);
            rst <= 1'b0;
            enable <= 1'b1;
            opa <= a;
            opb <= b;
            fpu_op <= op;
            @(negedge clk);
            // Verify outputs are not unknown
            if (sign === 1'bx || sign === 1'bz) begin
                $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: sign is unknown for opa=%h opb=%h", a, b);
            end
            if (exponent_2 === 11'bx) begin
                $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: exponent_2 is unknown for opa=%h opb=%h", a, b);
            end
            if (diff_2 === 56'bx) begin
                $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: diff_2 is unknown for opa=%h opb=%h", a, b);
            end
            $display("[REQ_OPERAND_DECOMPOSITION] PASS: enabled_operation with opa=%h opb=%h", a, b);
        end
    endtask

    // Task: test operand comparison and sign determination
    task test_comparison_and_sign;
        input [63:0] a;
        input [63:0] b;
        input [2:0]  op;
        reg expected_sign;
        begin
            expected_sign = compute_expected_sign(a, b, op);
            @(negedge clk);
            rst <= 1'b0;
            enable <= 1'b1;
            opa <= a;
            opb <= b;
            fpu_op <= op;
            @(negedge clk);
            if (sign !== expected_sign) begin
                $fatal(1, "[REQ_SIGN_DETERMINATION] FAIL: sign mismatch. opa=%h opb=%h fpu_op=%d expected=%b got=%b",
                       a, b, op, expected_sign, sign);
            end
            $display("[REQ_SIGN_DETERMINATION] PASS: sign correct for opa=%h opb=%h fpu_op=%d", a, b, op);
        end
    endtask

    // Task: test subtraction result for specific cases
    task test_subtraction_result;
        input [63:0] a;
        input [63:0] b;
        input [2:0]  op;
        input        expected_sign;
        input [10:0] expected_exp;
        input [55:0] expected_diff;
        begin
            @(negedge clk);
            rst <= 1'b0;
            enable <= 1'b1;
            opa <= a;
            opb <= b;
            fpu_op <= op;
            @(negedge clk);
            if (sign !== expected_sign) begin
                $fatal(1, "[REQ_FINAL_RESULT_COMPOSITION] FAIL: sign mismatch. opa=%h opb=%h expected=%b got=%b",
                       a, b, expected_sign, sign);
            end
            if (exponent_2 !== expected_exp) begin
                $fatal(1, "[REQ_FINAL_RESULT_COMPOSITION] FAIL: exponent_2 mismatch. opa=%h opb=%h expected=%d got=%d",
                       a, b, expected_exp, exponent_2);
            end
            if (diff_2 !== expected_diff) begin
                $fatal(1, "[REQ_FINAL_RESULT_COMPOSITION] FAIL: diff_2 mismatch. opa=%h opb=%h expected=%h got=%h",
                       a, b, expected_diff, diff_2);
            end
            $display("[REQ_FINAL_RESULT_COMPOSITION] PASS: result correct for opa=%h opb=%h", a, b);
        end
    endtask

    // Task: test denormal detection and alignment (verify no X/Z outputs)
    task test_denormal_handling;
        input [63:0] a;
        input [63:0] b;
        input [2:0]  op;
        begin
            @(negedge clk);
            rst <= 1'b0;
            enable <= 1'b1;
            opa <= a;
            opb <= b;
            fpu_op <= op;
            @(negedge clk);
            if (sign === 1'bx || sign === 1'bz) begin
                $fatal(1, "[REQ_DENORMAL_DETECTION] FAIL: sign is unknown for denormal operands");
            end
            if (exponent_2 === 11'bx) begin
                $fatal(1, "[REQ_DENORMAL_DETECTION] FAIL: exponent_2 is unknown for denormal operands");
            end
            if (diff_2 === 56'bx) begin
                $fatal(1, "[REQ_DENORMAL_DETECTION] FAIL: diff_2 is unknown for denormal operands");
            end
            $display("[REQ_DENORMAL_DETECTION] PASS: denormal handling for opa=%h opb=%h", a, b);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        rst = 1'b0;
        enable = 1'b0;
        opa = 64'd0;
        opb = 64'd0;
        fpu_op = 3'b000;

        // Wait for initial stabilization
        #2;

        // ============================================
        // [REQ_RESET] Reset tests
        // ============================================
        $display("=== Testing [REQ_RESET] ===");
        test_reset();
        test_reset_with_enable();

        // ============================================
        // [REQ_OPERAND_DECOMPOSITION] Tests
        // ============================================
        $display("=== Testing [REQ_OPERAND_DECOMPOSITION] ===");

        // Test with nonzero operands
        test_operand_decomposition(
            make_double(1'b0, 11'd1024, 52'h123456789ABCD),
            make_double(1'b0, 11'd1023, 52'hFEDCBA9876543),
            3'b000
        );

        // Test with denormal operand
        test_operand_decomposition(
            make_double(1'b0, 11'd0, 52'h0000000000001),
            make_double(1'b0, 11'd1024, 52'h123456789ABCD),
            3'b000
        );

        // Test with zero operand
        test_operand_decomposition(
            make_double(1'b0, 11'd0, 52'd0),
            make_double(1'b0, 11'd1024, 52'h123456789ABCD),
            3'b000
        );

        // Test with enable low (pipeline disabled)
        @(negedge clk);
        rst <= 1'b0;
        enable <= 1'b0;
        opa <= make_double(1'b0, 11'd1024, 52'h123456789ABCD);
        opb <= make_double(1'b0, 11'd1023, 52'hFEDCBA9876543);
        fpu_op <= 3'b000;
        @(negedge clk);
        // Outputs should remain unchanged from previous state (not X)
        if (sign === 1'bx || sign === 1'bz) begin
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: sign unknown when disabled");
        end
        if (exponent_2 === 11'bx) begin
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: exponent_2 unknown when disabled");
        end
        if (diff_2 === 56'bx) begin
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: diff_2 unknown when disabled");
        end
        $display("[REQ_OPERAND_DECOMPOSITION] PASS: pipeline_disabled");

        // ============================================
        // [REQ_OPERAND_COMPARISON] Tests
        // ============================================
        $display("=== Testing [REQ_OPERAND_COMPARISON] ===");

        // exponent_a > exponent_b
        test_comparison_and_sign(
            make_double(1'b0, 11'd1025, 52'h1000000000000),
            make_double(1'b0, 11'd1024, 52'h2000000000000),
            3'b000
        );

        // exponent_a == exponent_b, mantissa_a > mantissa_b
        test_comparison_and_sign(
            make_double(1'b0, 11'd1024, 52'h2000000000000),
            make_double(1'b0, 11'd1024, 52'h1000000000000),
            3'b000
        );

        // exponent_a == exponent_b, mantissa_a == mantissa_b
        test_comparison_and_sign(
            make_double(1'b0, 11'd1024, 52'h123456789ABCD),
            make_double(1'b0, 11'd1024, 52'h123456789ABCD),
            3'b000
        );

        // exponent_a < exponent_b
        test_comparison_and_sign(
            make_double(1'b0, 11'd1023, 52'h1000000000000),
            make_double(1'b0, 11'd1024, 52'h2000000000000),
            3'b000
        );

        // ============================================
        // [REQ_SIGN_DETERMINATION] Tests
        // ============================================
        $display("=== Testing [REQ_SIGN_DETERMINATION] ===");

        // a > b (by magnitude), positive opa
        test_comparison_and_sign(
            make_double(1'b0, 11'd1025, 52'h1000000000000),
            make_double(1'b0, 11'd1024, 52'h1000000000000),
            3'b000
        );

        // a > b (by magnitude), negative opa
        // |a| > |b|, so sign = opa[63] = 1
        test_comparison_and_sign(
            make_double(1'b1, 11'd1025, 52'h1000000000000),
            make_double(1'b0, 11'd1024, 52'h1000000000000),
            3'b000
        );

        // a == b (by magnitude), opa negative, opb positive, subtraction
        // |a| == |b|, so sign = opa[63] = 1
        test_comparison_and_sign(
            make_double(1'b1, 11'd1025, 52'h1000000000000),
            make_double(1'b0, 11'd1025, 52'h1000000000000),
            3'b000
        );

        // a == b (by magnitude), opa positive, opb negative, subtraction
        // |a| == |b|, so sign = opa[63] = 0
        test_comparison_and_sign(
            make_double(1'b0, 11'd1025, 52'h1000000000000),
            make_double(1'b1, 11'd1025, 52'h1000000000000),
            3'b000
        );

        // a < b (by magnitude), subtraction operation (fpu_op == 0)
        // opa positive, opb positive: sign = ~0 ^ 1 = 1 ^ 1 = 0
        test_comparison_and_sign(
            make_double(1'b0, 11'd1024, 52'h1000000000000),
            make_double(1'b0, 11'd1025, 52'h1000000000000),
            3'b000
        );

        // a < b (by magnitude), other operation (fpu_op != 0)
        // opa positive, opb positive: sign = ~0 ^ 0 = 1 ^ 0 = 1
        test_comparison_and_sign(
            make_double(1'b0, 11'd1024, 52'h1000000000000),
            make_double(1'b0, 11'd1025, 52'h1000000000000),
            3'b001
        );

        // a < b (by magnitude), opb negative, subtraction
        // opa positive, opb negative: sign = ~1 ^ 1 = 0 ^ 1 = 1
        test_comparison_and_sign(
            make_double(1'b0, 11'd1024, 52'h1000000000000),
            make_double(1'b1, 11'd1025, 52'h1000000000000),
            3'b000
        );

        // a < b (by magnitude), opb negative, other operation
        // opa positive, opb negative: sign = ~1 ^ 0 = 0 ^ 0 = 0
        test_comparison_and_sign(
            make_double(1'b0, 11'd1024, 52'h1000000000000),
            make_double(1'b1, 11'd1025, 52'h1000000000000),
            3'b001
        );

        // a < b (by magnitude), opa negative, opb positive, subtraction
        // sign = ~0 ^ 1 = 1 ^ 1 = 0
        test_comparison_and_sign(
            make_double(1'b1, 11'd1024, 52'h1000000000000),
            make_double(1'b0, 11'd1025, 52'h1000000000000),
            3'b000
        );

        // a < b (by magnitude), opa negative, opb negative, subtraction
        // sign = ~1 ^ 1 = 0 ^ 1 = 1
        test_comparison_and_sign(
            make_double(1'b1, 11'd1024, 52'h1000000000000),
            make_double(1'b1, 11'd1025, 52'h1000000000000),
            3'b000
        );

        // ============================================
        // [REQ_OPERAND_SELECTION] Tests
        // ============================================
        $display("=== Testing [REQ_OPERAND_SELECTION] ===");

        // a > b selection (by magnitude): 3.0 - 1.0 = 2.0
        test_subtraction_result(
            make_double(1'b0, 11'd1025, 52'h8000000000000),  // 1.5 * 2^1 = 3.0
            make_double(1'b0, 11'd1024, 52'h0000000000000),  // 1.0 * 2^0 = 1.0
            3'b000,
            1'b0,
            11'd1025,
            {1'b0, 52'h0000000000000, 3'b0}  // 2.0 = 1.0 * 2^1
        );

        // a < b selection (by magnitude): 1.0 - 3.0 = -2.0
        test_subtraction_result(
            make_double(1'b0, 11'd1024, 52'h0000000000000),  // 1.0
            make_double(1'b0, 11'd1025, 52'h8000000000000),  // 3.0
            3'b000,
            1'b1,  // sign negative because |a| < |b|
            11'd1025,
            {1'b0, 52'h0000000000000, 3'b0}  // 2.0 magnitude
        );

        // a == b selection (by magnitude): result zero
        test_subtraction_result(
            make_double(1'b0, 11'd1024, 52'h123456789ABCD),
            make_double(1'b0, 11'd1024, 52'h123456789ABCD),
            3'b000,
            1'b0,
            11'd0,
            56'd0
        );

        // ============================================
        // [REQ_DENORMAL_DETECTION] Tests
        // ============================================
        $display("=== Testing [REQ_DENORMAL_DETECTION] ===");

        // Small operand denormal
        test_denormal_handling(
            make_double(1'b0, 11'd1024, 52'h8000000000000),  // Normal
            make_double(1'b0, 11'd0, 52'h0000000000001),     // Denormal
            3'b000
        );

        // Large operand denormal
        test_denormal_handling(
            make_double(1'b0, 11'd0, 52'h0000000000001),     // Denormal
            make_double(1'b0, 11'd1024, 52'h8000000000000),  // Normal
            3'b000
        );

        // Both denormal
        test_denormal_handling(
            make_double(1'b0, 11'd0, 52'h0000000000002),
            make_double(1'b0, 11'd0, 52'h0000000000001),
            3'b000
        );

        // Small operand zero
        test_denormal_handling(
            make_double(1'b0, 11'd1024, 52'h8000000000000),
            make_double(1'b0, 11'd0, 52'd0),
            3'b000
        );

        // ============================================
        // [REQ_EXPONENT_ALIGNMENT] Tests
        // ============================================
        $display("=== Testing [REQ_EXPONENT_ALIGNMENT] ===");

        // Normal exponent difference: 4.0 - 1.0 = 3.0
        test_subtraction_result(
            make_double(1'b0, 11'd1026, 52'h0000000000000),  // 1.0 * 2^2 = 4.0
            make_double(1'b0, 11'd1024, 52'h0000000000000),  // 1.0 * 2^0 = 1.0
            3'b000,
            1'b0,
            11'd1025,  // 3.0 = 1.5 * 2^1
            {1'b0, 52'h8000000000000, 3'b0}
        );

        // Equal exponents: 1.5 - 1.0 = 0.5
        test_subtraction_result(
            make_double(1'b0, 11'd1024, 52'h8000000000000),  // 1.5
            make_double(1'b0, 11'd1024, 52'h0000000000000),  // 1.0
            3'b000,
            1'b0,
            11'd1022,  // 0.5 = 1.0 * 2^-1
            {1'b0, 52'h0000000000000, 3'b0}
        );

        // ============================================
        // [REQ_MANTISSA_ALIGNMENT] Tests
        // ============================================
        $display("=== Testing [REQ_MANTISSA_ALIGNMENT] ===");

        // Both normalized: 2.0 - 1.0 = 1.0
        test_subtraction_result(
            make_double(1'b0, 11'd1025, 52'h0000000000000),  // 2.0
            make_double(1'b0, 11'd1024, 52'h0000000000000),  // 1.0
            3'b000,
            1'b0,
            11'd1024,  // 1.0
            {1'b0, 52'h0000000000000, 3'b0}
        );

        // Large denormal case
        test_denormal_handling(
            make_double(1'b0, 11'd0, 52'h8000000000000),     // Denormal
            make_double(1'b0, 11'd0, 52'h4000000000000),     // Denormal
            3'b000
        );

        // ============================================
        // [REQ_SUBTRACTION] Tests
        // ============================================
        $display("=== Testing [REQ_SUBTRACTION] ===");

        // Basic subtraction: 1.5 - 1.0 = 0.5
        test_subtraction_result(
            make_double(1'b0, 11'd1024, 52'h8000000000000),  // 1.5
            make_double(1'b0, 11'd1024, 52'h0000000000000),  // 1.0
            3'b000,
            1'b0,
            11'd1022,  // 0.5
            {1'b0, 52'h0000000000000, 3'b0}
        );

        // Subtraction with equal operands
        test_subtraction_result(
            make_double(1'b0, 11'd1024, 52'h123456789ABCD),
            make_double(1'b0, 11'd1024, 52'h123456789ABCD),
            3'b000,
            1'b0,
            11'd0,
            56'd0
        );

        // Subtraction with positive result: 3.0 - 1.0 = 2.0
        test_subtraction_result(
            make_double(1'b0, 11'd1025, 52'h8000000000000),  // 3.0
            make_double(1'b0, 11'd1024, 52'h0000000000000),  // 1.0
            3'b000,
            1'b0,
            11'd1025,  // 2.0
            {1'b0, 52'h0000000000000, 3'b0}
        );

        // ============================================
        // [REQ_NORMALIZATION_SHIFT_DETECTION] Tests
        // ============================================
        $display("=== Testing [REQ_NORMALIZATION_SHIFT_DETECTION] ===");

        // diff MSB set (no shift needed): 3.0 - 1.0 = 2.0
        test_subtraction_result(
            make_double(1'b0, 11'd1025, 52'h8000000000000),  // 3.0
            make_double(1'b0, 11'd1024, 52'h0000000000000),  // 1.0
            3'b000,
            1'b0,
            11'd1025,  // 2.0
            {1'b0, 52'h0000000000000, 3'b0}
        );

        // diff second bit set (shift by 1): 1.5 - 1.0 = 0.5
        test_subtraction_result(
            make_double(1'b0, 11'd1024, 52'h8000000000000),  // 1.5
            make_double(1'b0, 11'd1024, 52'h0000000000000),  // 1.0
            3'b000,
            1'b0,
            11'd1022,  // 0.5
            {1'b0, 52'h0000000000000, 3'b0}
        );

        // diff zero
        test_subtraction_result(
            make_double(1'b0, 11'd1024, 52'h123456789ABCD),
            make_double(1'b0, 11'd1024, 52'h123456789ABCD),
            3'b000,
            1'b0,
            11'd0,
            56'd0
        );

        // ============================================
        // [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Tests
        // ============================================
        $display("=== Testing [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] ===");

        // Normal shift: 3.5 - 1.0 = 2.5
        test_subtraction_result(
            make_double(1'b0, 11'd1025, 52'hC000000000000),  // 1.75 * 2^1 = 3.5
            make_double(1'b0, 11'd1024, 52'h0000000000000),  // 1.0
            3'b000,
            1'b0,
            11'd1025,  // 2.5 = 1.25 * 2^1
            {1'b0, 52'h4000000000000, 3'b0}
        );

        // Shift exceeds exponent (result becomes denormal)
        // 1.0 * 2^-1022 - 1.5 * 2^-1022 = -0.5 * 2^-1022 (denormal)
        test_subtraction_result(
            make_double(1'b0, 11'd1, 52'h0000000000000),     // 1.0 * 2^-1022
            make_double(1'b0, 11'd1, 52'h8000000000000),     // 1.5 * 2^-1022
            3'b000,
            1'b1,  // negative result
            11'd0,  // exponent becomes 0 (denormal)
            {1'b0, 52'h8000000000000, 3'b0}  // 0.5 * 2^-1022 as denormal
        );

        // ============================================
        // [REQ_FINAL_RESULT_COMPOSITION] Tests
        // ============================================
        $display("=== Testing [REQ_FINAL_RESULT_COMPOSITION] ===");

        // Normal output: 2.0 - 1.0 = 1.0
        test_subtraction_result(
            make_double(1'b0, 11'd1025, 52'h0000000000000),  // 2.0
            make_double(1'b0, 11'd1024, 52'h0000000000000),  // 1.0
            3'b000,
            1'b0,
            11'd1024,  // 1.0
            {1'b0, 52'h0000000000000, 3'b0}
        );

        // Normalized input, denormal output
        test_subtraction_result(
            make_double(1'b0, 11'd1, 52'h0000000000000),     // Smallest normal
            make_double(1'b0, 11'd1, 52'h8000000000000),     // 1.5 * smallest normal
            3'b000,
            1'b1,
            11'd0,  // Denormal output
            {1'b0, 52'h8000000000000, 3'b0}
        );

        // Shift equals 55 output (result zero)
        test_subtraction_result(
            make_double(1'b0, 11'd1024, 52'h123456789ABCD),
            make_double(1'b0, 11'd1024, 52'h123456789ABCD),
            3'b000,
            1'b0,
            11'd0,
            56'd0
        );

        // ============================================
        // Additional corner cases
        // ============================================
        $display("=== Testing additional corner cases ===");

        // Negative operands: -2.0 - (-1.0) = -1.0
        test_subtraction_result(
            make_double(1'b1, 11'd1025, 52'h0000000000000),  // -2.0
            make_double(1'b1, 11'd1024, 52'h0000000000000),  // -1.0
            3'b000,
            1'b1,  // -2.0 - (-1.0) = -1.0
            11'd1024,
            {1'b0, 52'h0000000000000, 3'b0}
        );

        // Mixed signs: 1.0 - (-1.0) = 2.0
        test_subtraction_result(
            make_double(1'b0, 11'd1024, 52'h0000000000000),  // 1.0
            make_double(1'b1, 11'd1024, 52'h0000000000000),  // -1.0
            3'b000,
            1'b0,  // 1.0 - (-1.0) = 2.0
            11'd1025,
            {1'b0, 52'h0000000000000, 3'b0}
        );

        // Very large exponent difference
        test_subtraction_result(
            make_double(1'b0, 11'd1100, 52'h0000000000000),  // Large number
            make_double(1'b0, 11'd1000, 52'h0000000000000),  // Smaller number
            3'b000,
            1'b0,
            11'd1100,  // Result close to large number
            {1'b0, 52'h0000000000000, 3'b0}
        );

        // fpu_op != 0: 2.0 - 1.0 = 1.0
        test_subtraction_result(
            make_double(1'b0, 11'd1025, 52'h0000000000000),  // 2.0
            make_double(1'b0, 11'd1024, 52'h0000000000000),  // 1.0
            3'b001,
            1'b0,  // |a| > |b|, sign from opa
            11'd1024,  // 1.0
            {1'b0, 52'h0000000000000, 3'b0}
        );

        // Denormal and normal mixed
        test_denormal_handling(
            make_double(1'b0, 11'd0, 52'hFFFFFFFFFFFFF),     // Largest denormal
            make_double(1'b0, 11'd1, 52'h0000000000000),     // Smallest normal
            3'b000
        );

        // Zero operands: +0 - +0 = +0
        test_subtraction_result(
            make_double(1'b0, 11'd0, 52'd0),  // +0
            make_double(1'b0, 11'd0, 52'd0),  // +0
            3'b000,
            1'b0,
            11'd0,
            56'd0
        );

        // Normal minus zero: 1.0 - 0.0 = 1.0
        test_subtraction_result(
            make_double(1'b0, 11'd1024, 52'h0000000000000),  // 1.0
            make_double(1'b0, 11'd0, 52'd0),                 // 0.0
            3'b000,
            1'b0,
            11'd1024,
            {1'b0, 52'h0000000000000, 3'b0}
        );

        // Negative zero minus positive zero: -0 - +0 = -0
        test_subtraction_result(
            make_double(1'b1, 11'd0, 52'd0),  // -0
            make_double(1'b0, 11'd0, 52'd0),  // +0
            3'b000,
            1'b1,  // -0 - 0 = -0
            11'd0,
            56'd0
        );

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Timeout to prevent infinite simulation
    initial begin
        #10000;
        $fatal(1, "FAIL: timeout - tests did not complete");
    end

endmodule
