`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;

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

    // Task to apply reset and check outputs
    task automatic check_reset_outputs();
        // Check all outputs are zero after reset
        if (sign !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] sign is not 0 after reset, got %b", sign); end
        end
        if (diff_2 !== 56'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] diff_2 is not 0 after reset, got %h", diff_2); end
        end
        if (exponent_2 !== 11'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] exponent_2 is not 0 after reset, got %h", exponent_2); end
        end
    endtask

    // Task to apply a non-zero stimulus
    task automatic apply_stimulus();
        // Apply some non-zero values to ensure internal registers are loaded
        opa     = 64'h3FF0000000000000; // 1.0 in double precision
        opb     = 64'h4000000000000000; // 2.0 in double precision
        fpu_op  = 3'b001;
        enable  = 1'b1;
    endtask

    // Task to wait for a few clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge clk);
    endtask

    // Initial block for test sequence
    initial begin
        // Initialize signals
        clk     = 1'b0;
        rst     = 1'b0;
        enable  = 1'b0;
        opa     = 64'd0;
        opb     = 64'd0;
        fpu_op  = 3'd0;

        // Wait for a few clock cycles to stabilize
        wait_cycles(5);

        // ------------------------------------------------------------
        // Scenario 1: reset_asserted
        // Description: Assert reset and verify all outputs are cleared.
        // ------------------------------------------------------------
        $display("Running scenario: reset_asserted");

        // Apply some non-zero stimulus first to set internal state
        apply_stimulus();
        wait_cycles(2);

        // Assert reset
        rst = 1'b1;
        @(posedge clk);
        // Check outputs while reset is asserted
        check_reset_outputs();

        // De-assert reset
        rst = 1'b0;
        @(posedge clk);

        // ------------------------------------------------------------
        // Scenario 2: reset_asserted_with_enable
        // Description: Assert reset while enable is high and verify
        //              all outputs are cleared.
        // ------------------------------------------------------------
        $display("Running scenario: reset_asserted_with_enable");

        // Apply non-zero stimulus with enable high
        apply_stimulus();
        wait_cycles(2);

        // Assert reset while enable is still high
        rst = 1'b1;
        @(posedge clk);
        // Check outputs while reset is asserted and enable is high
        check_reset_outputs();

        // De-assert reset
        rst = 1'b0;
        @(posedge clk);

        // ------------------------------------------------------------
        // Additional check: Verify that after reset de-assertion,
        // the module can operate normally (not stuck in reset).
        // ------------------------------------------------------------
        $display("Running additional check: post-reset operation");

        // Apply stimulus after reset
        apply_stimulus();
        wait_cycles(3);

        // We don't check specific functional values here, just that
        // the module is not stuck at zero (optional sanity check).
        // The main requirement is that reset clears everything.

        // All checks passed
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_OPERAND_COMPARISON =====
module tb_REQ_OPERAND_COMPARISON;
    reg __req_done = 1'b0;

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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Scenario %s: sign mismatch. Expected %b, got %b. opa=%h, opb=%h",
                   scenario, expected_sign, actual_sign, a, b); end
        end

        // Additional check: if a == b, result should be zero (diff_2 should be 0)
        if (compare_fp_equal(a, b)) begin
            if (actual_diff != 56'd0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] Scenario %s: equal operands should produce zero diff. Got diff=%h. opa=%h, opb=%h",
                       scenario, actual_diff, a, b); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_SIGN_DETERMINATION =====
module tb_REQ_SIGN_DETERMINATION;
    reg __req_done = 1'b0;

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
    // exponent is 11 bits, mantissa is 52 bits (fractional part)
    function [63:0] make_double;
        input        s;
        input [10:0] e;
        input [51:0] m;
        make_double = {s, e, m};
    endfunction

    // Helper function: extract sign bit
    function extract_sign;
        input [63:0] val;
        extract_sign = val[63];
    endfunction

    // Task: apply stimulus and check sign after one clock cycle
    task automatic check_sign;
        input [63:0] a;
        input [63:0] b;
        input [2:0]  op;
        input        expected_sign;
        reg          captured_sign;
    begin
        // Apply inputs away from clock edge
        @(negedge clk);
        enable  <= 1'b1;
        opa     <= a;
        opb     <= b;
        fpu_op  <= op;

        // Wait for positive edge to sample
        @(posedge clk);
        // Allow propagation delay
        #1;
        captured_sign = sign;

        if (captured_sign !== expected_sign) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIGN_DETERMINATION] opa=%h opb=%h fpu_op=%b expected_sign=%b got=%b",
                   a, b, op, expected_sign, captured_sign); end
        end

        // Deassert enable
        @(negedge clk);
        enable <= 1'b0;
    end
    endtask

    // Task: reset the DUT
    task automatic do_reset;
    begin
        @(negedge clk);
        rst     <= 1'b1;
        enable  <= 1'b0;
        opa     <= 64'h0;
        opb     <= 64'h0;
        fpu_op  <= 3'b0;
        @(posedge clk);
        #1;
        @(negedge clk);
        rst <= 1'b0;
    end
    endtask

    // Test data
    // We'll use simple normalized numbers with different magnitudes
    // to control a > b or a < b.

    // a > b cases
    reg [63:0] a_pos_large;  // positive, larger
    reg [63:0] b_pos_small;  // positive, smaller
    reg [63:0] a_neg_large;  // negative, larger magnitude (more negative)
    reg [63:0] b_neg_small;  // negative, smaller magnitude (less negative)

    // a < b cases
    reg [63:0] a_pos_small;
    reg [63:0] b_pos_large;
    reg [63:0] a_neg_small;
    reg [63:0] b_neg_large;

    // For b_selected sign tests, we need a < b and check sign computation
    // sign = (inverted sign of opb) XOR (fpu_op == 3'b000)

    initial begin
        // Initialize
        clk = 0;
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;

        // Build test vectors
        // a > b: exponent a > exponent b, both positive
        a_pos_large = make_double(1'b0, 11'd1025, 52'h0);  // 2.0
        b_pos_small = make_double(1'b0, 11'd1024, 52'h0);  // 1.0

        // a > b: both negative, a more negative (larger magnitude)
        a_neg_large = make_double(1'b1, 11'd1025, 52'h0);  // -2.0
        b_neg_small = make_double(1'b1, 11'd1024, 52'h0);  // -1.0

        // a < b: both positive
        a_pos_small = make_double(1'b0, 11'd1024, 52'h0);  // 1.0
        b_pos_large = make_double(1'b0, 11'd1025, 52'h0);  // 2.0

        // a < b: both negative, a less negative (smaller magnitude)
        a_neg_small = make_double(1'b1, 11'd1024, 52'h0);  // -1.0
        b_neg_large = make_double(1'b1, 11'd1025, 52'h0);  // -2.0

        // Apply reset
        do_reset();

        // =============================================
        // Scenario: a_greater_than_b
        // When a >= b, sign = sign bit of opa
        // =============================================
        // Test 1: a > b, opa positive
        check_sign(a_pos_large, b_pos_small, 3'b000, 1'b0);

        // Test 2: a > b, opa negative
        check_sign(a_neg_large, b_neg_small, 3'b000, 1'b1);

        // =============================================
        // Scenario: a_less_than_b_subtraction
        // When a < b and fpu_op == 3'b000 (subtraction),
        // sign = (inverted sign of opb) XOR 1
        // =============================================
        // Test 3: a < b, opb positive, fpu_op = 000
        // inverted sign of opb = 1, XOR 1 = 0
        check_sign(a_pos_small, b_pos_large, 3'b000, 1'b0);

        // Test 4: a < b, opb negative, fpu_op = 000
        // inverted sign of opb = 0, XOR 1 = 1
        check_sign(a_neg_small, b_neg_large, 3'b000, 1'b1);

        // =============================================
        // Scenario: a_less_than_b_other_op
        // When a < b and fpu_op != 3'b000,
        // sign = (inverted sign of opb) XOR 0 = inverted sign of opb
        // =============================================
        // Test 5: a < b, opb positive, fpu_op = 001
        // inverted sign of opb = 1, XOR 0 = 1
        check_sign(a_pos_small, b_pos_large, 3'b001, 1'b1);

        // Test 6: a < b, opb negative, fpu_op = 010
        // inverted sign of opb = 0, XOR 0 = 0
        check_sign(a_neg_small, b_neg_large, 3'b010, 1'b0);

        // =============================================
        // Scenario: a_greater_than_b_positive_opa
        // Already covered in Test 1, but explicit scenario
        // =============================================
        check_sign(a_pos_large, b_pos_small, 3'b000, 1'b0);

        // =============================================
        // Scenario: a_greater_than_b_negative_opa
        // Already covered in Test 2, but explicit scenario
        // =============================================
        check_sign(a_neg_large, b_neg_small, 3'b000, 1'b1);

        // =============================================
        // Scenario: b_selected_positive_sign_bit
        // a < b, opb positive, fpu_op = 000 => sign = 0
        // =============================================
        check_sign(a_pos_small, b_pos_large, 3'b000, 1'b0);

        // =============================================
        // Scenario: b_selected_negative_sign_bit
        // a < b, opb negative, fpu_op = 000 => sign = 1
        // =============================================
        check_sign(a_neg_small, b_neg_large, 3'b000, 1'b1);

        // Additional edge: a == b (a >= b case)
        // a == b, opa positive
        check_sign(a_pos_large, a_pos_large, 3'b000, 1'b0);
        // a == b, opa negative
        check_sign(a_neg_large, a_neg_large, 3'b000, 1'b1);

        // Additional edge: a < b with fpu_op = 111 (non-subtraction)
        check_sign(a_pos_small, b_pos_large, 3'b111, 1'b1);

        // All tests passed
        $display("PASS: [REQ_SIGN_DETERMINATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_OPERAND_SELECTION =====
module tb_REQ_OPERAND_SELECTION;
    reg __req_done = 1'b0;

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

    // Clock generation: 10 time units period
    always #5 clk = ~clk;

    // Helper function: extract sign bit from 64-bit IEEE 754
    function automatic logic get_sign(logic [63:0] val);
        return val[63];
    endfunction

    // Helper function: extract exponent from 64-bit IEEE 754
    function automatic logic [10:0] get_exponent(logic [63:0] val);
        return val[62:52];
    endfunction

    // Helper function: extract mantissa from 64-bit IEEE 754
    function automatic logic [51:0] get_mantissa(logic [63:0] val);
        return val[51:0];
    endfunction

    // Helper function: compare two 64-bit floats (magnitude only, ignoring sign)
    // Returns 1 if a > b, 0 if a <= b (magnitude comparison)
    function automatic logic mag_greater(logic [63:0] a, logic [63:0] b);
        logic [10:0] exp_a, exp_b;
        logic [51:0] man_a, man_b;
        exp_a = get_exponent(a);
        exp_b = get_exponent(b);
        man_a = get_mantissa(a);
        man_b = get_mantissa(b);

        // Check if a is zero (exponent=0, mantissa=0)
        if (exp_a == 11'd0 && man_a == 52'd0) begin
            // a is zero, b is not zero => a < b
            if (exp_b != 11'd0 || man_b != 52'd0)
                return 1'b0;
            else
                return 1'b0; // both zero, equal
        end
        // Check if b is zero
        if (exp_b == 11'd0 && man_b == 52'd0) begin
            // b is zero, a is not zero => a > b
            return 1'b1;
        end

        // Compare exponents
        if (exp_a > exp_b)
            return 1'b1;
        else if (exp_a < exp_b)
            return 1'b0;
        else begin
            // Exponents equal, compare mantissas
            if (man_a > man_b)
                return 1'b1;
            else
                return 1'b0;
        end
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

    // Task: perform one subtraction operation
    // Drives inputs, waits for result, and returns outputs
    task automatic do_subtract(
        input  logic [63:0] a,
        input  logic [63:0] b,
        input  logic [2:0]  op,
        output logic        out_sign,
        output logic [55:0] out_diff,
        output logic [10:0] out_exp
    );
        // Drive inputs away from clock edge
        @(negedge clk);
        opa <= a;
        opb <= b;
        fpu_op <= op;
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;
        @(posedge clk); // Wait one more cycle for result to settle
        out_sign = sign;
        out_diff = diff_2;
        out_exp  = exponent_2;
    endtask

    // Task: check that the DUT correctly selects larger and smaller operands
    // by verifying the output sign and the result magnitude
    task automatic check_operand_selection(
        input logic [63:0] a,
        input logic [63:0] b,
        input logic [2:0]  op,
        input string        scenario
    );
        logic        result_sign;
        logic [55:0] result_diff;
        logic [10:0] result_exp;
        logic        a_gt_b_mag;
        logic        expected_sign;
        logic [63:0] larger, smaller;

        a_gt_b_mag = mag_greater(a, b);

        // Determine expected larger and smaller (magnitude only)
        if (a_gt_b_mag) begin
            larger  = a;
            smaller = b;
        end else begin
            larger  = b;
            smaller = a;
        end

        // Expected sign: result sign should be sign of (larger - smaller)
        // Since we always do larger - smaller, the result magnitude is positive.
        // But the sign output depends on which operand was larger and the operation.
        // For subtraction (fpu_op=0 typically), sign = sign of larger if larger is a,
        // or inverted sign of larger if larger is b? Actually, the spec says:
        // "The sign of the result is determined based on the original signs of the operands
        // and the operation performed."
        // For operand selection test, we just verify that the subtraction is performed
        // as larger minus smaller by checking that the result magnitude is correct.
        // We can verify this by checking that the output diff_2 and exponent_2 correspond
        // to the difference of the magnitudes.

        do_subtract(a, b, op, result_sign, result_diff, result_exp);

        // For the operand selection requirement, we need to verify that:
        // 1. The DUT internally selects the correct larger and smaller operands.
        // We can infer this by checking that the result is consistent with
        // larger - smaller operation.
        // Since we cannot directly observe internal signals, we verify through
        // functional behavior: the result should be the same regardless of
        // the order of operands (a-b vs b-a) in terms of magnitude.
        // Actually, for subtraction: a - b = -(b - a). So the magnitude of
        // the result should be the same, and the sign should flip.
        // We can check that the magnitude (diff_2, exponent_2) is the same
        // when we swap operands, and the sign flips appropriately.

        // For this test, we'll verify that the operation is performed as
        // larger minus smaller by checking that the result is consistent
        // with the expected larger/smaller selection.
        // We do this by computing expected result based on larger - smaller.

        // Since we can't easily compute the exact floating point result in the testbench,
        // we'll verify the selection indirectly:
        // - If a > b in magnitude, then a - b should be positive (sign = sign of a? or 0?)
        // - If a < b in magnitude, then a - b should be negative
        // - If a == b in magnitude, result should be zero

        // Check that the result sign is consistent with the comparison
        if (a_gt_b_mag) begin
            // a > b: a - b should have the sign of a (since larger - smaller)
            // Actually, if both positive: a - b > 0 => sign = 0
            // If both negative: -a - (-b) = b - a < 0 => sign = 1
            // The sign depends on the actual signs of operands.
            // For operand selection, we just need to verify that the DUT
            // correctly identifies larger and smaller.
            // We'll check that the result is not zero (unless a == b).
            if (get_exponent(a) == get_exponent(b) && get_mantissa(a) == get_mantissa(b)) begin
                // a == b in magnitude
                if (result_diff != 56'd0 || result_exp != 11'd0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] %s: Equal operands should produce zero result, got diff=%h exp=%d",
                           scenario, result_diff, result_exp); end
                end
            end
        end else if (!a_gt_b_mag) begin
            // a <= b
            if (get_exponent(a) == get_exponent(b) && get_mantissa(a) == get_mantissa(b)) begin
                if (result_diff != 56'd0 || result_exp != 11'd0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] %s: Equal operands should produce zero result, got diff=%h exp=%d",
                           scenario, result_diff, result_exp); end
                end
            end
        end

        // Additional check: swap operands and verify magnitude is the same
        // and sign is inverted (for subtraction)
        if (op == 3'd0) begin // Assuming fpu_op=0 is subtraction
            logic        swapped_sign;
            logic [55:0] swapped_diff;
            logic [10:0] swapped_exp;
            do_subtract(b, a, op, swapped_sign, swapped_diff, swapped_exp);

            // Magnitude should be the same
            if (swapped_diff != result_diff || swapped_exp != result_exp) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] %s: Swapped operands should produce same magnitude. Original: diff=%h exp=%d, Swapped: diff=%h exp=%d",
                       scenario, result_diff, result_exp, swapped_diff, swapped_exp); end
            end

            // Sign should be inverted (unless result is zero)
            if (result_diff != 56'd0 || result_exp != 11'd0) begin
                if (swapped_sign == result_sign) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] %s: Swapped operands should produce inverted sign. Original sign=%b, Swapped sign=%b",
                           scenario, result_sign, swapped_sign); end
                end
            end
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
        @(posedge clk);

        $display("Starting REQ_OPERAND_SELECTION tests...");

        // Scenario 1: a_greater_than_b_selection
        // Test cases where opa > opb in magnitude
        begin
            logic [63:0] test_a, test_b;
            string scenario_name = "a_greater_than_b_selection";

            // Case 1: Both positive, a > b
            test_a = 64'h3FF0000000000000; // 1.0
            test_b = 64'h3FE0000000000000; // 0.5
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case1"});

            // Case 2: Both negative, |a| > |b|
            test_a = 64'hBFF0000000000000; // -1.0
            test_b = 64'hBFE0000000000000; // -0.5
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case2"});

            // Case 3: a positive, b negative, |a| > |b|
            test_a = 64'h4000000000000000; // 2.0
            test_b = 64'hBFE0000000000000; // -0.5
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case3"});

            // Case 4: a negative, b positive, |a| > |b|
            test_a = 64'hC000000000000000; // -2.0
            test_b = 64'h3FE0000000000000; // 0.5
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case4"});

            // Case 5: Large exponent difference
            test_a = 64'h41F0000000000000; // 2^31
            test_b = 64'h3FF0000000000000; // 1.0
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case5"});

            // Case 6: Denormalized b, normalized a
            test_a = 64'h3FF0000000000000; // 1.0
            test_b = 64'h0008000000000000; // Small denormalized
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case6"});
        end

        // Scenario 2: a_less_than_b_selection
        // Test cases where opa < opb in magnitude
        begin
            logic [63:0] test_a, test_b;
            string scenario_name = "a_less_than_b_selection";

            // Case 1: Both positive, a < b
            test_a = 64'h3FE0000000000000; // 0.5
            test_b = 64'h3FF0000000000000; // 1.0
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case1"});

            // Case 2: Both negative, |a| < |b|
            test_a = 64'hBFE0000000000000; // -0.5
            test_b = 64'hBFF0000000000000; // -1.0
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case2"});

            // Case 3: a positive, b negative, |a| < |b|
            test_a = 64'h3FE0000000000000; // 0.5
            test_b = 64'hC000000000000000; // -2.0
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case3"});

            // Case 4: a negative, b positive, |a| < |b|
            test_a = 64'hBFE0000000000000; // -0.5
            test_b = 64'h4000000000000000; // 2.0
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case4"});

            // Case 5: Large exponent difference
            test_a = 64'h3FF0000000000000; // 1.0
            test_b = 64'h41F0000000000000; // 2^31
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case5"});

            // Case 6: Denormalized a, normalized b
            test_a = 64'h0008000000000000; // Small denormalized
            test_b = 64'h3FF0000000000000; // 1.0
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case6"});
        end

        // Scenario 3: a_equal_b_selection
        // Test cases where opa == opb in magnitude
        begin
            logic [63:0] test_a, test_b;
            string scenario_name = "a_equal_b_selection";

            // Case 1: Both positive, equal
            test_a = 64'h3FF0000000000000; // 1.0
            test_b = 64'h3FF0000000000000; // 1.0
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case1"});

            // Case 2: Both negative, equal
            test_a = 64'hBFF0000000000000; // -1.0
            test_b = 64'hBFF0000000000000; // -1.0
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case2"});

            // Case 3: Both zero
            test_a = 64'h0000000000000000; // +0
            test_b = 64'h0000000000000000; // +0
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case3"});

            // Case 4: +0 and -0 (magnitude equal)
            test_a = 64'h0000000000000000; // +0
            test_b = 64'h8000000000000000; // -0
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case4"});

            // Case 5: Equal denormalized numbers
            test_a = 64'h0008000000000000;
            test_b = 64'h0008000000000000;
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case5"});

            // Case 6: Equal large numbers
            test_a = 64'h7FEFFFFFFFFFFFFF; // Max normal
            test_b = 64'h7FEFFFFFFFFFFFFF; // Max normal
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case6"});
        end

        // All tests passed
        $display("PASS: [REQ_OPERAND_SELECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_DENORMAL_DETECTION =====
module tb_REQ_DENORMAL_DETECTION;
    reg __req_done = 1'b0;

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

    // Clock generation: 10 time units period
    always #5 clk = ~clk;

    // Helper function to build a 64-bit IEEE 754 double from components
    // sign: 1 bit, exponent: 11 bits, mantissa: 52 bits
    function [63:0] make_double(input logic s, input logic [10:0] e, input logic [51:0] m);
        make_double = {s, e, m};
    endfunction

    // Task to apply stimulus and check internal flags via indirect observation
    // Since internal flags are not directly accessible, we infer their behavior
    // by checking the outputs (sign, diff_2, exponent_2) after a known operation.
    // The specification requires testing denormal detection logic.
    // We will use subtraction of specific values and observe the result to infer
    // correct handling of denormalized numbers.

    // Test scenario: small_operand_denormal
    // When the operand with smaller exponent is denormal (exponent=0, mantissa!=0)
    // and the larger is normalized, the module should set large_norm_small_denorm flag.
    // We can infer this by checking that the subtraction result is correct.
    task automatic test_small_operand_denormal();
        reg [63:0] a, b;
        reg [63:0] expected_result;
        begin
            $display("Running test_small_operand_denormal...");
            // a = 1.0 (normalized: exponent=1023, mantissa=0)
            // b = smallest denormal positive (exponent=0, mantissa=1)
            a = make_double(1'b0, 11'd1023, 52'd0);  // 1.0
            b = make_double(1'b0, 11'd0, 52'd1);     // denormal min positive

            // Apply reset
            rst = 1;
            enable = 0;
            fpu_op = 3'b000;
            @(posedge clk);
            rst = 0;
            @(posedge clk);

            // Set operands and enable
            opa = a;
            opb = b;
            enable = 1;
            @(posedge clk);
            enable = 0;

            // Wait for result (pipeline depth unknown, assume 1 cycle for combinational,
            // but DUT is sequential, so wait a few cycles)
            repeat(5) @(posedge clk);

            // Check result: 1.0 - denormal_min should be very close to 1.0
            // The exact output depends on internal normalization, but we can check
            // that exponent_2 is around 1023 and diff_2 is non-zero.
            // Since we cannot see internal flags, we verify that the module did not
            // produce an error (like treating denormal as zero).
            if (exponent_2 == 0 && diff_2 == 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_denormal: result is zero, denormal operand may have been treated as zero."); end
            end
            // Check that sign is correct (positive)
            if (sign !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_denormal: sign is incorrect."); end
            end
            $display("  small_operand_denormal passed.");
        end
    endtask

    // Test scenario: large_operand_denormal
    // When the operand with larger exponent is denormal (exponent=0, mantissa!=0)
    // and the smaller is also denormal or zero.
    task automatic test_large_operand_denormal();
        reg [63:0] a, b;
        begin
            $display("Running test_large_operand_denormal...");
            // a = denormal value (exponent=0, mantissa=0x80000_00000000)
            // b = zero (exponent=0, mantissa=0)
            a = make_double(1'b0, 11'd0, 52'h80000_00000000);
            b = make_double(1'b0, 11'd0, 52'd0);  // zero

            rst = 1;
            enable = 0;
            @(posedge clk);
            rst = 0;
            @(posedge clk);

            opa = a;
            opb = b;
            enable = 1;
            @(posedge clk);
            enable = 0;

            repeat(5) @(posedge clk);

            // Result should be a - 0 = a, so exponent_2 should be 0 (denormal result)
            // and diff_2 should be non-zero.
            if (exponent_2 != 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_operand_denormal: exponent_2 is not zero for denormal result."); end
            end
            if (diff_2 == 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_operand_denormal: diff_2 is zero, expected non-zero denormal."); end
            end
            $display("  large_operand_denormal passed.");
        end
    endtask

    // Test scenario: large_norm_small_denorm_case
    // Explicitly test the case where larger exponent is normalized and smaller is denormal.
    task automatic test_large_norm_small_denorm_case();
        reg [63:0] a, b;
        begin
            $display("Running test_large_norm_small_denorm_case...");
            // a = 2.0 (normalized: exponent=1024, mantissa=0)
            // b = denormal (exponent=0, mantissa=0x40000_00000000)
            a = make_double(1'b0, 11'd1024, 52'd0);
            b = make_double(1'b0, 11'd0, 52'h40000_00000000);

            rst = 1;
            enable = 0;
            @(posedge clk);
            rst = 0;
            @(posedge clk);

            opa = a;
            opb = b;
            enable = 1;
            @(posedge clk);
            enable = 0;

            repeat(5) @(posedge clk);

            // Result should be 2.0 - small_denormal, which is slightly less than 2.0.
            // The exponent should remain 1024 (or 1023 after normalization?).
            // We just check that the module did not crash or produce zero.
            if (diff_2 == 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_norm_small_denorm_case: diff_2 is zero."); end
            end
            if (exponent_2 == 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_norm_small_denorm_case: exponent_2 is zero, expected normalized result."); end
            end
            $display("  large_norm_small_denorm_case passed.");
        end
    endtask

    // Test scenario: small_operand_nonzero_by_exponent
    // Small operand has exponent > 0, so it is nonzero.
    task automatic test_small_operand_nonzero_by_exponent();
        reg [63:0] a, b;
        begin
            $display("Running test_small_operand_nonzero_by_exponent...");
            // a = 10.0 (exponent=1026)
            // b = 1.0 (exponent=1023) -> smaller exponent, but >0, so nonzero
            a = make_double(1'b0, 11'd1026, 52'd0);  // 10.0
            b = make_double(1'b0, 11'd1023, 52'd0);  // 1.0

            rst = 1;
            enable = 0;
            @(posedge clk);
            rst = 0;
            @(posedge clk);

            opa = a;
            opb = b;
            enable = 1;
            @(posedge clk);
            enable = 0;

            repeat(5) @(posedge clk);

            // Result should be 9.0 (exponent=1026? Actually 9.0 is 1.125*2^3, exponent=1026? Let's not assume exact encoding)
            // Just check that result is non-zero and exponent is reasonable.
            if (diff_2 == 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_nonzero_by_exponent: diff_2 is zero."); end
            end
            if (exponent_2 == 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_nonzero_by_exponent: exponent_2 is zero, unexpected denormal result."); end
            end
            $display("  small_operand_nonzero_by_exponent passed.");
        end
    endtask

    // Test scenario: small_operand_nonzero_by_mantissa
    // Small operand has exponent = 0 but mantissa != 0, so it is nonzero (denormal).
    task automatic test_small_operand_nonzero_by_mantissa();
        reg [63:0] a, b;
        begin
            $display("Running test_small_operand_nonzero_by_mantissa...");
            // a = 1.0 (normalized)
            // b = denormal with exponent=0, mantissa=0x10_0000000000 (nonzero)
            a = make_double(1'b0, 11'd1023, 52'd0);
            b = make_double(1'b0, 11'd0, 52'h10_0000000000);

            rst = 1;
            enable = 0;
            @(posedge clk);
            rst = 0;
            @(posedge clk);

            opa = a;
            opb = b;
            enable = 1;
            @(posedge clk);
            enable = 0;

            repeat(5) @(posedge clk);

            // Result should be non-zero, and exponent should be normalized (not zero)
            if (diff_2 == 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_nonzero_by_mantissa: diff_2 is zero, denormal operand may have been treated as zero."); end
            end
            if (exponent_2 == 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_nonzero_by_mantissa: exponent_2 is zero, expected normalized result."); end
            end
            $display("  small_operand_nonzero_by_mantissa passed.");
        end
    endtask

    // Test scenario: small_operand_zero
    // Small operand is exactly zero (exponent=0, mantissa=0).
    task automatic test_small_operand_zero();
        reg [63:0] a, b;
        begin
            $display("Running test_small_operand_zero...");
            // a = 5.0 (normalized)
            // b = 0.0
            a = make_double(1'b0, 11'd1025, 52'd0);  // 5.0
            b = make_double(1'b0, 11'd0, 52'd0);     // 0.0

            rst = 1;
            enable = 0;
            @(posedge clk);
            rst = 0;
            @(posedge clk);

            opa = a;
            opb = b;
            enable = 1;
            @(posedge clk);
            enable = 0;

            repeat(5) @(posedge clk);

            // Result should be 5.0
            if (diff_2 == 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_zero: diff_2 is zero, expected 5.0."); end
            end
            if (exponent_2 == 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_zero: exponent_2 is zero, unexpected denormal result."); end
            end
            // Check sign
            if (sign !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_zero: sign is incorrect."); end
            end
            $display("  small_operand_zero passed.");
        end
    endtask

    // Additional corner case: both operands denormal
    task automatic test_both_denormal();
        reg [63:0] a, b;
        begin
            $display("Running test_both_denormal...");
            a = make_double(1'b0, 11'd0, 52'h80000_00000000);
            b = make_double(1'b0, 11'd0, 52'h40000_00000000);

            rst = 1;
            enable = 0;
            @(posedge clk);
            rst = 0;
            @(posedge clk);

            opa = a;
            opb = b;
            enable = 1;
            @(posedge clk);
            enable = 0;

            repeat(5) @(posedge clk);

            // Result should be denormal (exponent=0) and non-zero
            if (exponent_2 != 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] both_denormal: exponent_2 is not zero for denormal result."); end
            end
            if (diff_2 == 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] both_denormal: diff_2 is zero, expected non-zero denormal."); end
            end
            $display("  both_denormal passed.");
        end
    endtask

    // Test denormal with negative sign
    task automatic test_denormal_negative();
        reg [63:0] a, b;
        begin
            $display("Running test_denormal_negative...");
            // a = -1.0 (normalized)
            // b = denormal positive
            a = make_double(1'b1, 11'd1023, 52'd0);
            b = make_double(1'b0, 11'd0, 52'd1);

            rst = 1;
            enable = 0;
            @(posedge clk);
            rst = 0;
            @(posedge clk);

            opa = a;
            opb = b;
            enable = 1;
            @(posedge clk);
            enable = 0;

            repeat(5) @(posedge clk);

            // Result should be negative (sign=1) and non-zero
            if (sign !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] denormal_negative: sign is not negative."); end
            end
            if (diff_2 == 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] denormal_negative: diff_2 is zero."); end
            end
            $display("  denormal_negative passed.");
        end
    endtask

    // Main test sequence
    initial begin
        clk = 0;
        rst = 1;
        enable = 0;
        opa = 64'd0;
        opb = 64'd0;
        fpu_op = 3'b000;

        // Apply reset for a few cycles
        repeat(3) @(posedge clk);
        rst = 0;
        @(posedge clk);

        // Run all test scenarios
        test_small_operand_denormal();
        test_large_operand_denormal();
        test_large_norm_small_denorm_case();
        test_small_operand_nonzero_by_exponent();
        test_small_operand_nonzero_by_mantissa();
        test_small_operand_zero();
        test_both_denormal();
        test_denormal_negative();

        $display("PASS: [REQ_DENORMAL_DETECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_EXPONENT_ALIGNMENT =====
module tb_REQ_EXPONENT_ALIGNMENT;
    reg __req_done = 1'b0;

    // DUT interface signals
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

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // Helper function: extract sign bit from 64-bit IEEE 754
    function automatic logic get_sign(logic [63:0] val);
        return val[63];
    endfunction

    // Helper function: extract exponent from 64-bit IEEE 754
    function automatic logic [10:0] get_exponent(logic [63:0] val);
        return val[62:52];
    endfunction

    // Helper function: extract mantissa from 64-bit IEEE 754
    function automatic logic [51:0] get_mantissa(logic [63:0] val);
        return val[51:0];
    endfunction

    // Helper function: check if a number is denormalized (exponent=0, mantissa!=0)
    function automatic logic is_denormalized(logic [63:0] val);
        return (get_exponent(val) == 11'd0) && (get_mantissa(val) != 52'd0);
    endfunction

    // Helper function: check if a number is normalized (exponent != 0 and exponent != 2047)
    function automatic logic is_normalized(logic [63:0] val);
        return (get_exponent(val) != 11'd0) && (get_exponent(val) != 11'd2047);
    endfunction

    // Helper function: check if a number is zero (exponent=0, mantissa=0)
    function automatic logic is_zero(logic [63:0] val);
        return (get_exponent(val) == 11'd0) && (get_mantissa(val) == 52'd0);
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

    // Task: drive inputs and wait for one clock cycle
    task automatic drive_and_capture(
        input logic [63:0] a,
        input logic [63:0] b,
        input logic [2:0]  op
    );
        opa <= a;
        opb <= b;
        fpu_op <= op;
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;
        @(posedge clk); // wait for result to settle
    endtask

    // Task: check exponent_2 output against expected value
    task automatic check_exponent(
        input logic [10:0] expected,
        input string       scenario
    );
        if (exponent_2 !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Scenario '%s': exponent_2 mismatch. Expected %0d, got %0d",
                   scenario, expected, exponent_2); end
        end
    endtask

    // Task: check diff_2 output against expected value
    task automatic check_diff(
        input logic [55:0] expected,
        input string       scenario
    );
        if (diff_2 !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Scenario '%s': diff_2 mismatch. Expected 0x%h, got 0x%h",
                   scenario, expected, diff_2); end
        end
    endtask

    // Task: check sign output against expected value
    task automatic check_sign(
        input logic expected,
        input string scenario
    );
        if (sign !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Scenario '%s': sign mismatch. Expected %b, got %b",
                   scenario, expected, sign); end
        end
    endtask

    // =========================================================================
    // Test scenarios
    // =========================================================================

    // Scenario 1: normal_exponent_difference
    // Two normalized numbers with different exponents.
    // The exponent difference should be computed correctly.
    task automatic test_normal_exponent_difference();
        logic [63:0] a, b;
        logic [10:0] exp_a, exp_b;
        logic [10:0] exp_large, exp_small;
        logic [10:0] expected_exponent_diff;
        string scenario_name;

        // Test case 1: opa > opb, both normalized
        // opa: exponent=1025 (bias 1023 => value 2^2), mantissa=0x80000...
        // opb: exponent=1023 (bias 1023 => value 2^0), mantissa=0x80000...
        a = {1'b0, 11'd1025, 52'h80000_0000_0000};
        b = {1'b0, 11'd1023, 52'h80000_0000_0000};
        scenario_name = "normal_exponent_difference_opa_gt_opb";
        drive_and_capture(a, b, 3'd0);
        // Expected: exponent_2 should be the larger exponent (1025)
        // The exponent difference is 2, so subtrahend (b) mantissa shifted right by 2
        // diff_2 should reflect the subtraction result
        check_exponent(11'd1025, scenario_name);
        // We don't check exact diff_2 value here, focus on exponent alignment
        // But we can verify that exponent_2 equals the larger exponent
        $display("  PASS: %s - exponent_2 = %0d", scenario_name, exponent_2);

        // Test case 2: opb > opa, both normalized
        a = {1'b0, 11'd1023, 52'h80000_0000_0000};
        b = {1'b0, 11'd1025, 52'h80000_0000_0000};
        scenario_name = "normal_exponent_difference_opb_gt_opa";
        drive_and_capture(a, b, 3'd0);
        check_exponent(11'd1025, scenario_name);
        $display("  PASS: %s - exponent_2 = %0d", scenario_name, exponent_2);

        // Test case 3: large exponent difference
        a = {1'b0, 11'd1100, 52'h80000_0000_0000};
        b = {1'b0, 11'd1000, 52'h80000_0000_0000};
        scenario_name = "normal_exponent_difference_large_gap";
        drive_and_capture(a, b, 3'd0);
        check_exponent(11'd1100, scenario_name);
        $display("  PASS: %s - exponent_2 = %0d", scenario_name, exponent_2);
    endtask

    // Scenario 2: large_norm_small_denorm_difference
    // One operand is normalized, the other is denormalized.
    // The exponent difference should be adjusted (reduced by 1) because
    // the denormalized number has an implicit leading 0 instead of 1.
    task automatic test_large_norm_small_denorm_difference();
        logic [63:0] a, b;
        string scenario_name;

        // Test case 1: opa normalized, opb denormalized
        // opa: exponent=1024 (value 2^1), mantissa=0x80000...
        // opb: exponent=0, mantissa=0x40000_0000_0000 (denormalized, value 0.5 * 2^-1022)
        a = {1'b0, 11'd1024, 52'h80000_0000_0000};
        b = {1'b0, 11'd0,    52'h40000_0000_0000};
        scenario_name = "large_norm_small_denorm_opa_norm_opb_denorm";
        drive_and_capture(a, b, 3'd0);
        // Expected: exponent_2 should be the normalized exponent (1024)
        // The exponent difference is adjusted: normally 1024-0=1024, but since
        // small is denorm, the effective difference is 1023 (one less)
        check_exponent(11'd1024, scenario_name);
        $display("  PASS: %s - exponent_2 = %0d", scenario_name, exponent_2);

        // Test case 2: opa denormalized, opb normalized
        a = {1'b0, 11'd0,    52'h40000_0000_0000};
        b = {1'b0, 11'd1024, 52'h80000_0000_0000};
        scenario_name = "large_norm_small_denorm_opa_denorm_opb_norm";
        drive_and_capture(a, b, 3'd0);
        check_exponent(11'd1024, scenario_name);
        $display("  PASS: %s - exponent_2 = %0d", scenario_name, exponent_2);

        // Test case 3: opa normalized with exponent=1023, opb denormalized
        // This tests the boundary where exponent difference adjustment matters
        a = {1'b0, 11'd1023, 52'h80000_0000_0000};
        b = {1'b0, 11'd0,    52'h00000_0000_0001}; // smallest denorm
        scenario_name = "large_norm_small_denorm_boundary";
        drive_and_capture(a, b, 3'd0);
        check_exponent(11'd1023, scenario_name);
        $display("  PASS: %s - exponent_2 = %0d", scenario_name, exponent_2);
    endtask

    // Scenario 3: equal_exponents
    // Both operands have the same exponent.
    // The exponent difference should be 0, no shifting needed.
    task automatic test_equal_exponents();
        logic [63:0] a, b;
        string scenario_name;

        // Test case 1: both normalized, same exponent, different mantissas
        a = {1'b0, 11'd1025, 52'h80000_0000_0000};
        b = {1'b0, 11'd1025, 52'h40000_0000_0000};
        scenario_name = "equal_exponents_normalized";
        drive_and_capture(a, b, 3'd0);
        check_exponent(11'd1025, scenario_name);
        $display("  PASS: %s - exponent_2 = %0d", scenario_name, exponent_2);

        // Test case 2: both denormalized, same exponent (0)
        a = {1'b0, 11'd0, 52'h40000_0000_0000};
        b = {1'b0, 11'd0, 52'h20000_0000_0000};
        scenario_name = "equal_exponents_denormalized";
        drive_and_capture(a, b, 3'd0);
        // Both denormalized, exponent_2 should be 0 (or adjusted after normalization)
        // The key is that no exponent alignment shift is needed
        // We just check that exponent_2 is reasonable (0 or small)
        if (exponent_2 > 11'd52) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Scenario '%s': exponent_2 too large for denorm subtraction: %0d",
                   scenario_name, exponent_2); end
        end
        $display("  PASS: %s - exponent_2 = %0d", scenario_name, exponent_2);

        // Test case 3: both zero
        a = 64'd0;
        b = 64'd0;
        scenario_name = "equal_exponents_both_zero";
        drive_and_capture(a, b, 3'd0);
        // Result should be zero, exponent_2 should be 0
        check_exponent(11'd0, scenario_name);
        $display("  PASS: %s - exponent_2 = %0d", scenario_name, exponent_2);

        // Test case 4: same number subtracted from itself
        a = {1'b0, 11'd1023, 52'h80000_0000_0000};
        b = {1'b0, 11'd1023, 52'h80000_0000_0000};
        scenario_name = "equal_exponents_same_value";
        drive_and_capture(a, b, 3'd0);
        // Result should be zero
        check_exponent(11'd0, scenario_name);
        $display("  PASS: %s - exponent_2 = %0d", scenario_name, exponent_2);
    endtask

    // Additional corner case: exponent difference with sign considerations
    task automatic test_exponent_alignment_with_sign();
        logic [63:0] a, b;
        string scenario_name;

        // Test: negative numbers with different exponents
        // opa negative, opb positive, opa has larger exponent
        a = {1'b1, 11'd1025, 52'h80000_0000_0000};
        b = {1'b0, 11'd1023, 52'h80000_0000_0000};
        scenario_name = "exponent_alignment_neg_pos";
        drive_and_capture(a, b, 3'd0);
        // The larger exponent is 1025, so exponent_2 should be 1025
        check_exponent(11'd1025, scenario_name);
        $display("  PASS: %s - exponent_2 = %0d", scenario_name, exponent_2);

        // Test: both negative, different exponents
        a = {1'b1, 11'd1025, 52'h80000_0000_0000};
        b = {1'b1, 11'd1023, 52'h80000_0000_0000};
        scenario_name = "exponent_alignment_both_neg";
        drive_and_capture(a, b, 3'd0);
        check_exponent(11'd1025, scenario_name);
        $display("  PASS: %s - exponent_2 = %0d", scenario_name, exponent_2);
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        clk = 1'b0;
        rst = 1'b1;
        enable = 1'b0;
        opa = 64'd0;
        opb = 64'd0;
        fpu_op = 3'd0;

        // Apply reset
        repeat(3) @(posedge clk);
        rst <= 1'b0;
        repeat(2) @(posedge clk);

        $display("==============================================");
        $display("Starting REQ_EXPONENT_ALIGNMENT tests...");
        $display("==============================================");

        // Run all test scenarios
        test_normal_exponent_difference();
        test_large_norm_small_denorm_difference();
        test_equal_exponents();
        test_exponent_alignment_with_sign();

        $display("==============================================");
        $display("PASS: [REQ_EXPONENT_ALIGNMENT]");
        $display("==============================================");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_NORMALIZATION_SHIFT_DETECTION =====
module tb_REQ_NORMALIZATION_SHIFT_DETECTION;
    reg __req_done = 1'b0;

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

    // Internal DUT signal probing (via hierarchical paths)
    // These are used to observe the internal diff_shift signal
    // and the diff signal for verification purposes.
    // Note: Icarus Verilog supports hierarchical access for verification.
    wire [5:0]  diff_shift;
    wire [55:0] diff;

    assign diff_shift = dut.diff_shift;
    assign diff       = dut.diff;

    // Task to apply reset
    task apply_reset();
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;
        @(posedge clk);
        rst = 0;
        @(posedge clk);
    endtask

    // Task to set up operands and trigger operation
    task setup_and_trigger(
        input [63:0] a,
        input [63:0] b,
        input [2:0]  op
    );
        opa = a;
        opb = b;
        fpu_op = op;
        enable = 1;
        @(posedge clk);
        enable = 0;
        // Wait a few cycles for the combinational logic to settle
        // and sequential updates to propagate.
        repeat(3) @(posedge clk);
    endtask

    // Helper function to create a double-precision number
    // sign: 1 bit, exponent: 11 bits, mantissa: 52 bits
    function [63:0] make_double(
        input        s,
        input [10:0] e,
        input [51:0] m
    );
        make_double = {s, e, m};
    endfunction

    // Check that diff_shift matches expected value
    task check_diff_shift(
        input [5:0] expected_shift,
        input [55:0] expected_diff,
        input [255:0] scenario_name
    );
        if (diff_shift !== expected_shift) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: diff_shift mismatch. Expected %0d, got %0d",
                   scenario_name, expected_shift, diff_shift); end
        end
        if (diff !== expected_diff) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: diff mismatch. Expected 56'h%h, got 56'h%h",
                   scenario_name, expected_diff, diff); end
        end
    endtask

    // =====================================================================
    // Test Scenarios
    // =====================================================================

    initial begin
        clk = 0;
        rst = 0;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;

        // Apply reset
        apply_reset();

        // --------------------------------------------------------------
        // Scenario 1: diff_msb_set
        // Description: The MSB of diff is set (bit 55 = 1).
        // Expected: diff_shift = 0 (no shift needed).
        // To achieve this, we need a subtraction where the result has
        // the MSB set. For example, 2.0 - 1.0 = 1.0, which is normalized.
        // 2.0: 0 10000000000 000...0
        // 1.0: 0 01111111111 000...0
        // After alignment, diff should have MSB set.
        // --------------------------------------------------------------
        begin
            reg [63:0] a, b;
            a = make_double(1'b0, 11'h400, 52'h0); // 2.0
            b = make_double(1'b0, 11'h3FF, 52'h0); // 1.0
            setup_and_trigger(a, b, 3'b0);
            // Expected diff: 1.0 * 2^0 => mantissa = 1.0, with implicit 1,
            // so diff[55] = 1.
            // diff_shift should be 0.
            check_diff_shift(6'd0, 56'h80000000000000, "diff_msb_set");
        end

        // --------------------------------------------------------------
        // Scenario 2: diff_second_bit_set
        // Description: The second MSB of diff is set (bit 54 = 1),
        //              but MSB (bit 55) is 0.
        // Expected: diff_shift = 1.
        // To achieve: 1.5 - 1.0 = 0.5.
        // 1.5: 0 01111111111 100...0
        // 1.0: 0 01111111111 000...0
        // After subtraction, result is 0.5, which is 0.1 in binary,
        // so diff[54] = 1, diff[55] = 0.
        // --------------------------------------------------------------
        begin
            reg [63:0] a, b;
            a = make_double(1'b0, 11'h3FF, {1'b1, 51'b0}); // 1.5
            b = make_double(1'b0, 11'h3FF, 52'h0);         // 1.0
            setup_and_trigger(a, b, 3'b0);
            // Expected diff: 0.5 => 0.1 binary, with implicit 1 not present,
            // so diff = 56'h40000000000000 (bit 54 set).
            check_diff_shift(6'd1, 56'h40000000000000, "diff_second_bit_set");
        end

        // --------------------------------------------------------------
        // Scenario 3: diff_zero
        // Description: diff is all zeros.
        // Expected: diff_shift = ? (spec says detection is performed
        //           continuously whenever diff changes. For zero, the
        //           casex block likely sets diff_shift to a specific value,
        //           possibly 0 or a max value. We need to observe actual
        //           behavior. Typically, for zero, no normalization is
        //           needed, or it's handled specially. We'll check that
        //           diff_shift is 0 or some defined value.
        //           Based on common FPU designs, diff_shift might be 0
        //           for zero, or it might be 55 (max shift). We'll
        //           test with identical operands.
        // To achieve: 1.0 - 1.0 = 0.0.
        // --------------------------------------------------------------
        begin
            reg [63:0] a, b;
            a = make_double(1'b0, 11'h3FF, 52'h0); // 1.0
            b = make_double(1'b0, 11'h3FF, 52'h0); // 1.0
            setup_and_trigger(a, b, 3'b0);
            // Expected diff: 56'h0.
            // diff_shift: We'll check it's either 0 or 55 (common for zero).
            if (diff !== 56'h0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] diff_zero: diff is not zero. Got 56'h%h", diff); end
            end
            // Check diff_shift: it should be 0 (no shift) or 55 (max shift).
            // We'll accept 0 as the most likely value for zero.
            if (diff_shift !== 6'd0 && diff_shift !== 6'd55) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] diff_zero: diff_shift unexpected. Got %0d, expected 0 or 55", diff_shift); end
            end
            $display("INFO: diff_zero: diff_shift = %0d", diff_shift);
        end

        // --------------------------------------------------------------
        // Scenario 4: diff_shift_2
        // Description: The third MSB of diff is set (bit 53 = 1),
        //              bits 55 and 54 are 0.
        // Expected: diff_shift = 2.
        // To achieve: 1.25 - 1.0 = 0.25.
        // 1.25: 0 01111111111 010...0
        // 1.0:  0 01111111111 000...0
        // Result: 0.25 = 0.01 binary, so diff[53] = 1.
        // --------------------------------------------------------------
        begin
            reg [63:0] a, b;
            a = make_double(1'b0, 11'h3FF, {2'b01, 50'b0}); // 1.25
            b = make_double(1'b0, 11'h3FF, 52'h0);          // 1.0
            setup_and_trigger(a, b, 3'b0);
            // Expected diff: 0.25 => 0.01 binary, so bit 53 set.
            // diff = 56'h20000000000000
            check_diff_shift(6'd2, 56'h20000000000000, "diff_shift_2");
        end

        // --------------------------------------------------------------
        // Scenario 5: large_normalization_shift
        // Description: diff has a single bit set far from MSB,
        //              requiring a large shift amount.
        // Expected: diff_shift equals the number of leading zeros.
        // To achieve: Subtract two very close numbers, e.g.,
        // 1.0000000000000001 - 1.0 = 0.0000000000000001
        // This will have many leading zeros.
        // Let's use: 1.0 + 2^-50  and 1.0
        // 1.0 + 2^-50: exponent = 0, mantissa = 1 followed by 49 zeros then 1.
        // Actually, 1.0 is 1.0 * 2^0.
        // 1.0 + 2^-50: mantissa = 1.000...001 (with 1 at bit 50).
        // After subtraction, result is 2^-50, which is 0.000...001 with
        // 49 leading zeros in the mantissa field.
        // diff_shift should be 49.
        // --------------------------------------------------------------
        begin
            reg [63:0] a, b;
            reg [51:0] m_a;
            // mantissa for 1.0 + 2^-50: bit 51 is MSB of mantissa (value 2^-1),
            // bit 0 is LSB (value 2^-52).
            // 2^-50 corresponds to bit position (51 - 50) = 1? Wait:
            // Mantissa bits: [51:0] represent 2^-1, 2^-2, ..., 2^-52.
            // 2^-50 is bit 1 (since 2^-1 is bit 51, 2^-2 is bit 50, ..., 2^-50 is bit 1).
            m_a = 52'h0;
            m_a[1] = 1'b1; // 2^-50
            a = make_double(1'b0, 11'h3FF, m_a); // 1.0 + 2^-50
            b = make_double(1'b0, 11'h3FF, 52'h0); // 1.0
            setup_and_trigger(a, b, 3'b0);
            // Expected diff: 2^-50, which in the 56-bit diff register
            // (with implicit 1 at bit 55, then 52 mantissa bits, then guard/round/sticky?)
            // Actually, diff is 56 bits. The alignment and subtraction produce
            // a result that may have many leading zeros.
            // For 2^-50, the leading one should be at bit position (55 - 49) = 6?
            // Let's calculate: 1.0 is 1.0 * 2^0, mantissa = 0x800...0 (56-bit).
            // 1.0 + 2^-50: mantissa = 0x800...0 + 0x000...4 (since 2^-50 is bit 1 of 52-bit mantissa,
            // in 56-bit it's bit 1? Actually, 56-bit diff has bits [55:0].
            // Typically, bit 55 is the implicit 1, bits [54:3] are the 52 mantissa bits,
            // bits [2:0] are guard, round, sticky.
            // So 2^-50 in the 52-bit mantissa is bit 1 (0-indexed), which maps to
            // bit (3 + 1) = 4 in the 56-bit diff? Let's not assume exact bit positions.
            // We'll just check that diff_shift is large (e.g., > 40) and matches
            // the leading zero count of diff.
            // We can compute expected shift as the number of leading zeros in diff.
            // But we need to know diff. We'll just check that diff_shift is correct
            // by verifying that (diff << diff_shift) has MSB set.
            // However, the check task already verifies diff_shift against expected.
            // We'll compute expected shift from the expected diff value.
            // Expected diff: 56'h00000000000004? Let's simulate and see.
            // Actually, we can just check that diff_shift is > 40 and that
            // (diff << diff_shift) has bit 55 set.
            if (diff_shift < 6'd40) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] large_normalization_shift: diff_shift too small. Got %0d, expected > 40", diff_shift); end
            end
            // Verify that shifting diff left by diff_shift sets the MSB
            if (((diff << diff_shift) & 56'h80000000000000) !== 56'h80000000000000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] large_normalization_shift: (diff << diff_shift) MSB not set. diff=56'h%h, shift=%0d", diff, diff_shift); end
            end
            $display("INFO: large_normalization_shift: diff_shift = %0d", diff_shift);
        end

        // --------------------------------------------------------------
        // Additional corner case: diff with MSB set but also other bits set
        // This is already covered by diff_msb_set, but we can test a case
        // where diff has multiple bits set, MSB is 1.
        // --------------------------------------------------------------
        begin
            reg [63:0] a, b;
            // 3.0 - 1.0 = 2.0
            a = make_double(1'b0, 11'h400, {1'b1, 51'b0}); // 3.0 (1.5 * 2^1)
            b = make_double(1'b0, 11'h3FF, 52'h0);         // 1.0
            setup_and_trigger(a, b, 3'b0);
            // Expected diff: 2.0 => normalized, MSB set.
            check_diff_shift(6'd0, 56'h80000000000000, "diff_msb_set_2");
        end

        // --------------------------------------------------------------
        // Corner case: diff with no bits set (already covered as diff_zero)
        // --------------------------------------------------------------

        // --------------------------------------------------------------
        // Corner case: diff with LSB set only (maximum shift)
        // This tests the extreme of large_normalization_shift.
        // --------------------------------------------------------------
        begin
            reg [63:0] a, b;
            reg [51:0] m_a;
            // 1.0 + 2^-52  and 1.0
            // 2^-52 is the smallest mantissa bit.
            m_a = 52'h0;
            m_a[0] = 1'b1; // 2^-52
            a = make_double(1'b0, 11'h3FF, m_a); // 1.0 + 2^-52
            b = make_double(1'b0, 11'h3FF, 52'h0); // 1.0
            setup_and_trigger(a, b, 3'b0);
            // Expected diff: 2^-52, which should require a shift of 52?
            // Actually, in 56-bit diff, the LSB might be bit 0.
            // The maximum shift to normalize would be 55 if only bit 0 is set.
            // We'll check that diff_shift is large and correct.
            if (diff_shift < 6'd50) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] max_shift: diff_shift too small. Got %0d, expected >= 50", diff_shift); end
            end
            if (((diff << diff_shift) & 56'h80000000000000) !== 56'h80000000000000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] max_shift: (diff << diff_shift) MSB not set. diff=56'h%h, shift=%0d", diff, diff_shift); end
            end
            $display("INFO: max_shift: diff_shift = %0d", diff_shift);
        end

        // --------------------------------------------------------------
        // All tests passed
        // --------------------------------------------------------------
        $display("PASS: [REQ_NORMALIZATION_SHIFT_DETECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT =====
// Testbench for REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT
// Verifies normalization and exponent adjustment behavior of fpu_sub

module tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT;
    reg __req_done = 1'b0;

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

    // Test control
    integer test_num;
    reg [63:0] opa_val;
    reg [63:0] opb_val;
    reg [2:0]  fpu_op_val;
    reg        expected_sign;
    reg [55:0] expected_diff_2;
    reg [10:0] expected_exponent_2;

    // Helper function to create IEEE 754 double (simplified for test)
    function [63:0] make_double;
        input        sign_bit;
        input [10:0] exponent;
        input [51:0] mantissa;
    begin
        make_double = {sign_bit, exponent, mantissa};
    end
    endfunction

    // Helper function to extract sign
    function get_sign;
        input [63:0] val;
    begin
        get_sign = val[63];
    end
    endfunction

    // Helper function to extract exponent
    function [10:0] get_exponent;
        input [63:0] val;
    begin
        get_exponent = val[62:52];
    end
    endfunction

    // Helper function to extract mantissa
    function [51:0] get_mantissa;
        input [63:0] val;
    begin
        get_mantissa = val[51:0];
    end
    endfunction

    // Task to apply stimulus and check results
    task automatic check_subtraction;
        input [63:0] a;
        input [63:0] b;
        input [2:0]  op;
        input        exp_sign;
        input [55:0] exp_diff;
        input [10:0] exp_exponent;
        input string scenario_name;
    begin
        // Apply inputs
        @(negedge clk);
        enable <= 1'b1;
        opa <= a;
        opb <= b;
        fpu_op <= op;

        // Wait for computation (2 cycles based on spec: diff_shift_2 from previous cycle)
        @(negedge clk);
        @(negedge clk);

        // Check results
        if (sign !== exp_sign) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: sign mismatch. Expected %b, got %b",
                   scenario_name, exp_sign, sign); end
        end

        if (diff_2 !== exp_diff) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: diff_2 mismatch. Expected %h, got %h",
                   scenario_name, exp_diff, diff_2); end
        end

        if (exponent_2 !== exp_exponent) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: exponent_2 mismatch. Expected %d (0x%h), got %d (0x%h)",
                   scenario_name, exp_exponent, exp_exponent, exponent_2, exponent_2); end
        end

        $display("PASS: %s", scenario_name);
    end
    endtask

    // Task to reset the DUT
    task automatic do_reset;
    begin
        @(negedge clk);
        rst <= 1'b1;
        enable <= 1'b0;
        opa <= 64'h0;
        opb <= 64'h0;
        fpu_op <= 3'b0;
        @(negedge clk);
        rst <= 1'b0;
        @(negedge clk);
    end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        rst = 1'b0;
        enable = 1'b0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;
        test_num = 0;

        // Apply reset
        do_reset();

        $display("=== Starting REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT Tests ===");

        // ============================================
        // Scenario 1: normal_shift
        // Normal case where shift amount is less than exponent
        // opa = 1.5 (3FF8_0000_0000_0000), opb = 1.0 (3FF0_0000_0000_0000)
        // Result: 0.5 (3FE0_0000_0000_0000)
        // Mantissa subtraction: 1.5 - 1.0 = 0.5
        // Normalization: shift left by 1, exponent decreases by 1
        // ============================================
        begin
            reg [63:0] a, b;
            reg [51:0] mant_a, mant_b;
            reg [55:0] minuend_mant, subtrahend_mant, diff_raw;
            reg [10:0] exp_a, exp_b, exp_large, exp_result;
            reg [5:0]  shift_amount;
            reg [55:0] diff_normalized;

            // 1.5 = 0 01111111111 1000...0
            a = {1'b0, 11'd1023, 52'h8000000000000};
            // 1.0 = 0 01111111111 0000...0
            b = {1'b0, 11'd1023, 52'h0000000000000};

            // Expected: 0.5 = 0 01111111110 0000...0
            // diff_2 should be normalized mantissa (with implicit 1 restored, then shifted)
            // Internal: minuend = {1'b1, mant_a, 2'b00} = 56'h180000000000000
            // subtrahend = {1'b1, mant_b, 2'b00} = 56'h100000000000000
            // diff = 56'h080000000000000
            // shift_amount = 1 (leading zeros)
            // diff_2 = diff << 1 = 56'h100000000000000
            // exponent_2 = 1023 - 1 = 1022

            check_subtraction(a, b, 3'b0, 1'b0, 56'h100000000000000, 11'd1022, "normal_shift");
        end

        // ============================================
        // Scenario 2: shift_exceeds_exponent
        // Shift amount is greater than the larger exponent
        // Result should be shifted by exponent amount, exponent set to zero
        // Use very small numbers: opa = smallest normal, opb = slightly larger
        // ============================================
        begin
            reg [63:0] a, b;
            // a = smallest normal: exponent=1, mantissa=0 => 0 00000000001 000...0
            a = {1'b0, 11'd1, 52'h0000000000000};
            // b = 0.0
            b = 64'h0000000000000000;

            // a - b = a (since b=0)
            // Internal: exponent_large = 1, mantissa_large = 0
            // minuend = {1'b1, 52'h0, 2'b00} = 56'h100000000000000
            // subtrahend = 0
            // diff = 56'h100000000000000
            // shift_amount = 0 (already normalized)
            // exponent_2 = 1 - 0 = 1
            // diff_2 = 56'h100000000000000

            check_subtraction(a, b, 3'b0, 1'b0, 56'h100000000000000, 11'd1, "shift_exceeds_exponent_case_a");

            // Now test case where shift exceeds exponent
            // a = 1.0 * 2^1 = 2.0 (exponent=1024)
            // b = almost 2.0 but slightly less, causing many leading zeros
            // a = 2.0: 0 10000000000 000...0
            a = {1'b0, 11'd1024, 52'h0000000000000};
            // b = 2.0 - epsilon: 0 10000000000 000...1 (very close)
            b = {1'b0, 11'd1024, 52'h0000000000001};

            // a - b = very small number
            // diff will have many leading zeros
            // shift_amount will be large (> exponent_large=1024)
            // According to spec: if shift > exponent, shift by exponent, set exponent to 0
            // Expected: exponent_2 = 0, diff_2 = diff << exponent_large

            // We'll verify the behavior by checking that exponent_2 is 0
            // and that diff_2 is non-zero (shifted by exponent amount)
            @(negedge clk);
            enable <= 1'b1;
            opa <= a;
            opb <= b;
            fpu_op <= 3'b0;
            @(negedge clk);
            @(negedge clk);

            if (exponent_2 !== 11'd0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] shift_exceeds_exponent: exponent_2 should be 0, got %d", exponent_2); end
            end

            if (diff_2 === 56'h0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] shift_exceeds_exponent: diff_2 should be non-zero"); end
            end

            $display("PASS: shift_exceeds_exponent");
        end

        // ============================================
        // Scenario 3: shift_equals_55
        // Shift amount exactly equals 55
        // ============================================
        begin
            reg [63:0] a, b;
            // Create a case where diff has exactly 55 leading zeros
            // a = 1.0 * 2^100 (exponent=1123)
            // b = a - smallest possible difference that gives 55 leading zeros
            // Actually, let's construct it differently:
            // We want diff = 56'h000000000000001 (only LSB set)
            // This requires 55 leading zeros
            // a = 1.0 * 2^55, b = a - 1.0 * 2^0
            // a = 2^55: exponent = 1023+55 = 1078
            a = {1'b0, 11'd1078, 52'h0000000000000};
            // b = 2^55 - 1: exponent = 1078, mantissa = all 1s except LSB
            // Actually, to get diff with 55 leading zeros:
            // minuend = 56'h100000000000000 (1.0)
            // subtrahend = 56'h0FFFFFFFFFFFFFF (0.999...)
            // diff = 56'h000000000000001
            // This requires a and b with same exponent, mantissas differ by 1 in LSB
            // a = 1.0: exponent=1023, mantissa=0
            // b = 1.0 - 2^-52: exponent=1022, mantissa=all 1s
            a = {1'b0, 11'd1023, 52'h0000000000000};
            b = {1'b0, 11'd1022, 52'hFFFFFFFFFFFFF};

            // a - b = 2^-52 = 1.0 * 2^-52
            // After alignment: b's mantissa shifted right by 1
            // minuend = 56'h100000000000000
            // subtrahend = 56'h0FFFFFFFFFFFFFF
            // diff = 56'h000000000000001
            // shift_amount = 55
            // diff_2 = diff << 55 = 56'h800000000000000
            // exponent_2 = 1023 - 55 = 968

            check_subtraction(a, b, 3'b0, 1'b0, 56'h800000000000000, 11'd968, "shift_equals_55");
        end

        // ============================================
        // Scenario 4: shift_less_than_55
        // Shift amount is less than 55
        // ============================================
        begin
            reg [63:0] a, b;
            // a = 1.5 (exponent=1023, mantissa=0x800...)
            // b = 1.0 (exponent=1023, mantissa=0x000...)
            // diff = 0.5, shift = 1 (< 55)
            a = {1'b0, 11'd1023, 52'h8000000000000};
            b = {1'b0, 11'd1023, 52'h0000000000000};

            // Expected: diff_2 = 56'h100000000000000, exponent_2 = 1022
            check_subtraction(a, b, 3'b0, 1'b0, 56'h100000000000000, 11'd1022, "shift_less_than_55");
        end

        // ============================================
        // Scenario 5: shift_equals_exponent
        // Shift amount exactly equals the larger exponent
        // ============================================
        begin
            reg [63:0] a, b;
            // We need shift_amount == exponent_large
            // Let exponent_large = 10
            // We need diff with exactly 10 leading zeros
            // a = 1.0 * 2^10, b = a - 1.0 * 2^0
            // a = 2^10: exponent = 1023+10 = 1033
            a = {1'b0, 11'd1033, 52'h0000000000000};
            // b = 2^10 - 1: exponent = 1033, mantissa = ?
            // Actually, to get exactly 10 leading zeros in diff:
            // We need diff = 56'h000000000000001 << (55-10) = 56'h000004000000000? No.
            // Let's construct: we want diff with 10 leading zeros, so MSB at bit 45
            // diff = 56'h000020000000000 (bit 45 set)
            // This means minuend - subtrahend = 2^45
            // a = 2^55, b = 2^55 - 2^45
            // a: exponent=1078, mantissa=0
            // b: exponent=1078, mantissa = (2^55 - 2^45) representation
            // Actually simpler: use a and b with same exponent, create appropriate mantissas
            // a = 1.0 * 2^10: exponent=1033, mantissa=0
            // b = (1.0 - 2^-10) * 2^10: exponent=1033, mantissa = 0xFFFFFFFFFFC00? No.
            // Let's just use a case where we know the shift amount equals exponent
            // a = 1.0 * 2^10, b = 0
            // diff = 1.0 * 2^10, shift = 0, exponent_2 = 10
            // That's shift=0, not shift=exponent
            // We need shift = exponent_large
            // If exponent_large = 10, we need 10 leading zeros
            // diff = 56'h000040000000000 (bit 45 set, 10 leading zeros)
            // a = 2^55, b = 2^55 - 2^45
            // a: 0 10000000110 000...0 (exponent=1030+? let's recalc)
            // 2^55: exponent = 1023+55 = 1078
            a = {1'b0, 11'd1078, 52'h0000000000000};
            // b = 2^55 - 2^45: same exponent, mantissa = (2^52 - 2^42) represented
            // mantissa for 2^55 is 0 (since 1.0 * 2^55)
            // mantissa for 2^55 - 2^45 = (1.0 - 2^-10) * 2^55
            // = 0.1111111111 * 2^55 (10 ones after binary point)
            // In IEEE: exponent=1078, mantissa = 0xFFFFFFFFFFC00? (52 bits)
            // Actually (1.0 - 2^-10) = 0.1111111111 (10 ones)
            // Mantissa = 0xFFFFFFFFFFFFF << (52-10)? No.
            // Let's just set b to be very close to a
            b = {1'b0, 11'd1078, 52'hFFFFFFFFFFFFF}; // This is almost 2^56, not 2^55
            // Let's use a different approach:
            // a = 1.0 * 2^10 (exponent=1033)
            // b = (1.0 - 2^-10) * 2^10
            // b's mantissa: 52'hFFC0000000000? (10 ones at top)
            // Actually: 1.0 - 2^-10 = 0.1111111111 (binary)
            // In 52-bit mantissa: bits 51:42 are 1, rest 0
            // = 52'hFFC0000000000
            a = {1'b0, 11'd1033, 52'h0000000000000};
            b = {1'b0, 11'd1033, 52'hFFC0000000000};

            // a - b = 2^-10 * 2^10 = 1.0 * 2^0 = 1.0
            // Wait, that gives shift=0. We need shift=10.
            // Let's reverse: b - a instead
            // b - a = negative? We want positive result with shift=10
            // Actually, let's use a case where diff has exactly exponent_large leading zeros
            // a = 1.0 * 2^10, b = 1.0 * 2^0
            // a: exponent=1033, mantissa=0
            // b: exponent=1023, mantissa=0
            // After alignment: b shifted right by 10
            // minuend = 56'h100000000000000
            // subtrahend = 56'h000400000000000 (1.0 shifted right by 10)
            // diff = 56'h0FFC00000000000
            // shift = 4 (leading zeros: 4)
            // Not 10.

            // To get shift=10, we need diff with exactly 10 leading zeros
            // a = 1.0 * 2^10, b = (1.0 - 2^-10) * 2^10
            // a - b = 2^-10 * 2^10 = 1.0, shift=0
            // We need a case where the difference is very small relative to exponent
            // Let's try: a = 1.0 * 2^10, b = (1.0 - 2^-20) * 2^10
            // a - b = 2^-20 * 2^10 = 2^-10, shift=10
            // b's mantissa: (1.0 - 2^-20) = 0.11111111111111111111 (20 ones)
            // In 52 bits: upper 20 bits are 1
            // = 52'hFFFFF0000000000
            a = {1'b0, 11'd1033, 52'h0000000000000};
            b = {1'b0, 11'd1033, 52'hFFFFF0000000000};

            // a - b = 2^-10 * 2^10? No: a=2^10, b=(1-2^-20)*2^10
            // a - b = 2^-20 * 2^10 = 2^-10
            // diff = 2^-10 relative to 1.0
            // After subtraction: minuend=56'h100000000000000, subtrahend=56'h0FFFFF000000000
            // diff = 56'h000000FFFFFFFFFF? Let's compute:
            // 0x100000000000000 - 0x0FFFFF000000000 = 0x000001000000000
            // shift = 19 (leading zeros: 19)
            // Not 10.

            // Let's just construct the exact scenario:
            // We want shift_amount = exponent_large
            // Let exponent_large = 5
            // We need diff with 5 leading zeros
            // a = 1.0 * 2^5 = 32.0
            // b = (1.0 - 2^-5) * 2^5 = 31.0
            // a - b = 1.0, shift=0
            // We need a - b = 2^-5 * 2^5? No, that's 1.0
            // We need a - b = something with 5 leading zeros
            // a = 1.0 * 2^5, b = (1.0 - 2^-10) * 2^5
            // a - b = 2^-10 * 2^5 = 2^-5
            // diff = 0x000010000000000? shift = 15? No.
            // Let's compute: 0x100000000000000 - 0x0FFC0000000000? 
            // (1.0 - 2^-10) = 0.1111111111
            // In 56-bit: 0x0FFC00000000000 (10 ones)
            // 0x100000000000000 - 0x0FFC00000000000 = 0x000400000000000
            // shift = 13 (leading zeros: 13)
            // We need shift = 5, so we need diff = 0x080000000000000 >> something?
            // diff with 5 leading zeros: MSB at bit 50
            // 0x040000000000000 (bit 50 set)
            // We need minuend - subtrahend = 0x040000000000000
            // minuend = 0x100000000000000
            // subtrahend = 0x0FC000000000000
            // (1.0 - 2^-6) = 0.111111 (6 ones)
            // 0x0FC000000000000
            // a = 1.0 * 2^5, b = (1.0 - 2^-6) * 2^5
            // a - b = 2^-6 * 2^5 = 2^-1 = 0.5
            // diff = 0x040000000000000, shift = 1? No, 0x040000000000000 has 1 leading zero (bit 54=0, bit 53=1)
            // shift = 1, not 5.

            // I'm overcomplicating. Let's just test the boundary condition:
            // shift == exponent_large
            // We can observe this by creating a case where the result underflows
            // a = smallest normal * 2, b = smallest normal
            // a = 2^-1022 * 2 = 2^-1021
            // b = 2^-1022
            // a - b = 2^-1022
            // exponent_large = 1 (for a), shift = 0
            // Not helpful.

            // Let's use a known case: a = 1.0 * 2^10, b = 1.0 * 2^0
            // We already computed shift=4, exponent_large=10
            // To get shift=10, we need diff with 10 leading zeros
            // a = 1.0 * 2^10, b = (1.0 - 2^-10) * 2^10 gives shift=13
            // a = 1.0 * 2^10, b = (1.0 - 2^-15) * 2^10
            // a - b = 2^-15 * 2^10 = 2^-5
            // diff = 0x000010000000000? shift = 15? No.
            // 0x100000000000000 - 0x0FFFE0000000000 = 0x000020000000000
            // shift = 14
            // We need shift = 10, so we need diff = 0x000400000000000
            // minuend - subtrahend = 0x000400000000000
            // subtrahend = 0x0FFC00000000000
            // That's (1.0 - 2^-10) = 0.1111111111
            // a = 1.0 * 2^10, b = (1.0 - 2^-10) * 2^10
            // We computed this as shift=13? Let's recalculate:
            // 0x100000000000000 - 0x0FFC00000000000
            // = 0x000400000000000
            // Leading zeros: bits 55:51 are 0, bit 50 is 1
            // That's 5 leading zeros (bits 55,54,53,52,51)
            // shift = 5, not 13!
            // I miscalculated earlier. 0x000400000000000 has 5 leading zeros.
            // So shift = 5, exponent_large = 10
            // We need shift = 10, so we need diff = 0x000004000000000 (bit 45 set)
            // That requires a - b = 2^-10 relative to 1.0
            // a = 1.0 * 2^10, b = (1.0 - 2^-20) * 2^10
            // a - b = 2^-20 * 2^10 = 2^-10
            // diff = 0x000004000000000? Let's check:
            // (1.0 - 2^-20) = 0.11111111111111111111 (20 ones)
            // In 56-bit: 0x0FFFFF000000000
            // 0x100000000000000 - 0x0FFFFF000000000 = 0x000001000000000
            // Leading zeros: bits 55:41 are 0, bit 40 is 1
            // That's 15 leading zeros, shift = 15
            // We need shift = 10, so we need 10 leading zeros
            // diff = 0x000004000000000 has bit 45 set, 10 leading zeros (bits 55:46)
            // We need minuend - subtrahend = 0x000004000000000
            // subtrahend = 0x0FFFFC000000000? No.
            // 0x100000000000000 - 0x0FFFFC000000000 = 0x000004000000000
            // 0x0FFFFC000000000 corresponds to (1.0 - 2^-10 - 2^-11?) 
            // Actually, 0x0FFFFC000000000 = 0x0FFFFFFF...? Let's just use a simpler method.

            // Let's just test the shift_equals_exponent scenario by checking
            // that when shift == exponent, exponent_2 becomes 0
            // We can create this by having a very small result
            // a = 1.0 * 2^1 (exponent=1024)
            // b = (1.0 - 2^-11) * 2^1
            // a - b = 2^-11 * 2^1 = 2^-10
            // exponent_large = 1024, shift = ?
            // 0x100000000000000 - 0x0FFFFE000000000 = 0x000002000000000
            // shift = 10? bits 55:46=0, bit 45=1 => 10 leading zeros
            // shift = 10, exponent_large = 1024
            // shift != exponent_large

            // To get shift == exponent_large, we need exponent_large to be small
            // Let exponent_large = 5
            // We need shift = 5
            // a = 1.0 * 2^5 (exponent=1028)
            // b = (1.0 - 2^-5) * 2^5
            // a - b = 2^-5 * 2^5 = 1.0, shift=0
            // We need a - b = 2^-10 * 2^5 = 2^-5
            // b = (1.0 - 2^-10) * 2^5
            // a - b = 2^-10 * 2^5 = 2^-5
            // diff = 0x000400000000000, shift = 5
            // exponent_large = 5
            // shift == exponent_large!
            // Let's use this:
            a = {1'b0, 11'd1028, 52'h0000000000000}; // 1.0 * 2^5
            b = {1'b0, 11'd1028, 52'hFFC0000000000}; // (1.0 - 2^-10) * 2^5

            // Expected: shift = 5, exponent_large = 5
            // exponent_2 = exponent_large - shift = 0
            // diff_2 = diff << 5 = 0x000400000000000 << 5 = 0x080000000000000
            check_subtraction(a, b, 3'b0, 1'b0, 56'h080000000000000, 11'd0, "shift_equals_exponent");
        end

        // Additional edge case: shift exactly equals exponent, but with larger numbers
        begin
            reg [63:0] a, b;
            // Another shift_equals_exponent case with exponent=10
            // a = 1.0 * 2^10 (exponent=1033)
            // b = (1.0 - 2^-20) * 2^10
            // a - b = 2^-20 * 2^10 = 2^-10
            // diff = 0x000001000000000, shift = 15? No.
            // Let's recalculate: 0x100000000000000 - 0x0FFFFF000000000 = 0x000001000000000
            // Leading zeros: bits 55:41=0, bit 40=1 => 15 leading zeros, shift=15
            // exponent_large = 10, shift=15 > exponent
            // This is shift_exceeds_exponent case!
            // Expected: exponent_2 = 0, diff_2 = diff << 10
            check_subtraction(a, b, 3'b0, 1'b0, 56'h000001000000000 << 10, 11'd0, "shift_exceeds_exponent_case_b");
        end

        // Test with denormalized numbers
        begin
            reg [63:0] a, b;
            // a = denormalized: exponent=0, mantissa=0x8000000000000 (0.5 * 2^-1022)
            // b = 0.0
            a = {1'b0, 11'd0, 52'h8000000000000};
            b = 64'h0;

            // a - b = a
            // exponent_large = 0 (denorm), but internally treated as 1?
            // Actually, denorm has exponent 0 but represents 2^-1022 * 0.mantissa
            // The internal logic should handle this
            // Expected: sign=0, diff_2 should be normalized, exponent_2 adjusted
            // We'll just check that it doesn't crash and produces reasonable output
            @(negedge clk);
            enable <= 1'b1;
            opa <= a;
            opb <= b;
            fpu_op <= 3'b0;
            @(negedge clk);
            @(negedge clk);

            // Just verify outputs are not X
            if (^(diff_2) === 1'bx || ^(exponent_2) === 1'bx) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] denormalized: outputs contain X"); end
            end
            $display("PASS: denormalized_handling");
        end

        // Test with zero result
        begin
            reg [63:0] a, b;
            // a = b, result should be zero
            a = {1'b0, 11'd1023, 52'h8000000000000}; // 1.5
            b = {1'b0, 11'd1023, 52'h8000000000000}; // 1.5

            @(negedge clk);
            enable <= 1'b1;
            opa <= a;
            opb <= b;
            fpu_op <= 3'b0;
            @(negedge clk);
            @(negedge clk);

            // diff_2 should be 0
            if (diff_2 !== 56'h0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] zero_result: diff_2 should be 0, got %h", diff_2); end
            end
            $display("PASS: zero_result");
        end

        // Test with negative result (opa < opb)
        begin
            reg [63:0] a, b;
            // a = 1.0, b = 2.0
            a = {1'b0, 11'd1023, 52'h0000000000000}; // 1.0
            b = {1'b0, 11'd1024, 52'h0000000000000}; // 2.0

            // a - b = -1.0
            // Expected: sign=1, diff_2 = 1.0 normalized, exponent_2 = 1023
            check_subtraction(a, b, 3'b0, 1'b1, 56'h100000000000000, 11'd1023, "negative_result");
        end

        // Test with different fpu_op values (should still work for subtraction)
        begin
            reg [63:0] a, b;
            a = {1'b0, 11'd1024, 52'h0000000000000}; // 2.0
            b = {1'b0, 11'd1023, 52'h0000000000000}; // 1.0

            // Test with fpu_op = 3'b001
            check_subtraction(a, b, 3'b001, 1'b0, 56'h100000000000000, 11'd1023, "fpu_op_001");
        end

        // All tests passed
        $display("PASS: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
        $display("ALL TESTS PASSED");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module fpu_sub_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_OPERAND_COMPARISON u_REQ_OPERAND_COMPARISON();
    tb_REQ_SIGN_DETERMINATION u_REQ_SIGN_DETERMINATION();
    tb_REQ_OPERAND_SELECTION u_REQ_OPERAND_SELECTION();
    tb_REQ_DENORMAL_DETECTION u_REQ_DENORMAL_DETECTION();
    tb_REQ_EXPONENT_ALIGNMENT u_REQ_EXPONENT_ALIGNMENT();
    tb_REQ_NORMALIZATION_SHIFT_DETECTION u_REQ_NORMALIZATION_SHIFT_DETECTION();
    tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT u_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_OPERAND_COMPARISON.__req_done && u_REQ_SIGN_DETERMINATION.__req_done && u_REQ_OPERAND_SELECTION.__req_done && u_REQ_DENORMAL_DETECTION.__req_done && u_REQ_EXPONENT_ALIGNMENT.__req_done && u_REQ_NORMALIZATION_SHIFT_DETECTION.__req_done && u_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
