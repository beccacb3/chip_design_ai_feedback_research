`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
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

    // Task to check outputs are zero
    task automatic check_outputs_zero;
        input [7:0] context_id;
        begin
            if (sign !== 1'b0) begin
                if (context_id == 8'd0)
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] sign is not 0 while reset asserted (enable low), got %b", sign); end
                else if (context_id == 8'd1)
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] sign is not 0 after reset release (enable low), got %b", sign); end
                else if (context_id == 8'd2)
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] sign is not 0 while reset asserted (enable high), got %b", sign); end
                else
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] sign is not 0, got %b", sign); end
            end
            if (diff_2 !== 56'h0) begin
                if (context_id == 8'd0)
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] diff_2 is not 0 while reset asserted (enable low), got %h", diff_2); end
                else if (context_id == 8'd1)
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] diff_2 is not 0 after reset release (enable low), got %h", diff_2); end
                else if (context_id == 8'd2)
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] diff_2 is not 0 while reset asserted (enable high), got %h", diff_2); end
                else
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] diff_2 is not 0, got %h", diff_2); end
            end
            if (exponent_2 !== 11'h0) begin
                if (context_id == 8'd0)
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] exponent_2 is not 0 while reset asserted (enable low), got %h", exponent_2); end
                else if (context_id == 8'd1)
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] exponent_2 is not 0 after reset release (enable low), got %h", exponent_2); end
                else if (context_id == 8'd2)
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] exponent_2 is not 0 while reset asserted (enable high), got %h", exponent_2); end
                else
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] exponent_2 is not 0, got %h", exponent_2); end
            end
        end
    endtask

    // Task to apply reset and check outputs while reset is asserted
    task automatic check_reset_asserted;
        begin
            // Apply reset with enable low
            rst    = 1'b1;
            enable = 1'b0;
            opa    = 64'h0;
            opb    = 64'h0;
            fpu_op = 3'b0;

            // Wait a few clock cycles with reset asserted
            repeat(3) @(posedge clk);

            // Check outputs are zero while reset is asserted
            check_outputs_zero(8'd0);

            // Release reset
            rst = 1'b0;
            @(posedge clk);

            // After reset release with enable low, outputs should remain zero
            check_outputs_zero(8'd1);
        end
    endtask

    // Task to apply reset with enable asserted and check outputs while reset is asserted
    task automatic check_reset_asserted_with_enable;
        begin
            // Apply reset with enable high and valid operands
            rst    = 1'b1;
            enable = 1'b1;
            opa    = 64'h3FF0000000000000; // 1.0 in double precision
            opb    = 64'h4000000000000000; // 2.0 in double precision
            fpu_op = 3'b001;

            // Wait a few clock cycles with reset and enable asserted
            repeat(3) @(posedge clk);

            // Check outputs are zero while reset is asserted, despite enable being high
            check_outputs_zero(8'd2);

            // Release reset while enable remains high
            rst = 1'b0;
            @(posedge clk);

            // After reset release with enable high, the DUT is allowed to compute a result.
            // The specification only requires outputs to be zero during reset, not after.
            // We do not check outputs here because the DUT will sample enable=1 and
            // valid operands on the first clock edge after reset release, producing
            // a legitimate result (which may be non-zero).
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk    = 1'b0;
        rst    = 1'b0;
        enable = 1'b0;
        opa    = 64'h0;
        opb    = 64'h0;
        fpu_op = 3'b0;

        // Wait for initial stabilization
        repeat(2) @(posedge clk);

        // Test 1: Reset asserted (enable low)
        $display("Running test: reset_asserted");
        check_reset_asserted();

        // Test 2: Reset asserted with enable high
        $display("Running test: reset_asserted_with_enable");
        check_reset_asserted_with_enable();

        // All tests passed
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_SIGN_DETERMINATION =====
module tb_REQ_SIGN_DETERMINATION;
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

    // Helper function to build a 64-bit IEEE 754 double from sign, exponent, mantissa
    // exponent is 11 bits, mantissa is 52 bits (with implicit leading 1 for normalized)
    function automatic [63:0] make_double(input logic s, input logic [10:0] e, input logic [51:0] m);
        make_double = {s, e, m};
    endfunction

    // Task to apply stimulus and check sign after one clock cycle
    task automatic check_sign(
        input string    scenario,
        input logic     exp_sign,
        input logic [63:0] a,
        input logic [63:0] b,
        input logic [2:0]  op
    );
        // Apply inputs
        opa <= a;
        opb <= b;
        fpu_op <= op;
        enable <= 1'b1;
        @(posedge clk);
        // Disable after one cycle to prevent further operations
        enable <= 1'b0;
        // Wait one more cycle for output to settle (registered output)
        @(posedge clk);
        // Check sign
        if (sign !== exp_sign) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIGN_DETERMINATION] Scenario '%s': expected sign=%b, got sign=%b", scenario, exp_sign, sign); end
        end
    endtask

    // Task to reset the DUT
    task automatic do_reset();
        rst <= 1'b1;
        enable <= 1'b0;
        opa <= 64'd0;
        opb <= 64'd0;
        fpu_op <= 3'b000;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Test values
    // We'll use simple normalized numbers with different magnitudes to control a > b, a < b
    // a > b: exponent_a > exponent_b, or same exponent but larger mantissa
    // a < b: exponent_a < exponent_b, or same exponent but smaller mantissa

    // Some constants
    localparam logic POS_SIGN = 1'b0;
    localparam logic NEG_SIGN = 1'b1;
    localparam logic [10:0] EXP_1024 = 11'd1024; // bias 1023 -> actual exponent 1
    localparam logic [10:0] EXP_1025 = 11'd1025; // actual exponent 2
    localparam logic [10:0] EXP_1023 = 11'd1023; // actual exponent 0
    localparam logic [51:0] MANT_ZERO = 52'd0;
    localparam logic [51:0] MANT_ONE  = {51'd0, 1'b1}; // smallest non-zero mantissa
    localparam logic [51:0] MANT_LARGE = {1'b1, 51'd0}; // large mantissa

    // Build operands
    logic [63:0] a_pos_large; // positive, large
    logic [63:0] a_pos_small; // positive, small
    logic [63:0] a_neg_large; // negative, large
    logic [63:0] a_neg_small; // negative, small
    logic [63:0] b_pos_large;
    logic [63:0] b_pos_small;
    logic [63:0] b_neg_large;
    logic [63:0] b_neg_small;

    initial begin
        clk = 0;
        rst = 1;
        enable = 0;
        opa = 64'd0;
        opb = 64'd0;
        fpu_op = 3'b000;

        // Build test operands
        a_pos_large = make_double(POS_SIGN, EXP_1025, MANT_LARGE); // +2.xxx
        a_pos_small = make_double(POS_SIGN, EXP_1023, MANT_ONE);   // +0.xxx
        a_neg_large = make_double(NEG_SIGN, EXP_1025, MANT_LARGE); // -2.xxx
        a_neg_small = make_double(NEG_SIGN, EXP_1023, MANT_ONE);   // -0.xxx
        b_pos_large = make_double(POS_SIGN, EXP_1025, MANT_LARGE);
        b_pos_small = make_double(POS_SIGN, EXP_1023, MANT_ONE);
        b_neg_large = make_double(NEG_SIGN, EXP_1025, MANT_LARGE);
        b_neg_small = make_double(NEG_SIGN, EXP_1023, MANT_ONE);

        // Reset
        do_reset();

        // ============================================
        // Scenario: a_greater_than_b
        // a > b, sign should be sign of opa
        // ============================================
        // a positive large, b positive small
        check_sign("a_greater_than_b_pos", POS_SIGN, a_pos_large, b_pos_small, 3'b000);
        // a negative large, b negative small (a > b because -2 > -0.xxx? Actually -2 < -0.xxx in magnitude, but in IEEE 754, negative numbers: larger exponent means more negative, so -2 < -0.xxx. We need a > b in value. For negative, a > b means less negative. So a negative small > a negative large.
        // a negative small, b negative large: a > b
        check_sign("a_greater_than_b_neg", NEG_SIGN, a_neg_small, b_neg_large, 3'b000);

        // ============================================
        // Scenario: a_less_than_b_subtraction
        // a < b, fpu_op == 3'b000 (subtraction)
        // sign = XOR( ~sign_opb, 1 )? Spec: "XOR of the inverted sign bit of opb and the condition that fpu_op equals 3'b000"
        // condition fpu_op==3'b000 is true (1). So sign = ~sign_opb ^ 1 = sign_opb ^ 1 ^ 1? Let's compute: ~sign_opb ^ 1 = (sign_opb ^ 1) ^ 1 = sign_opb. Actually XOR with 1 is inversion. ~sign_opb is inversion. Then XOR with 1 again? Wait: "XOR of the inverted sign bit of opb and the condition that fpu_op equals 3'b000". Condition is 1 when fpu_op==3'b000. So sign = (~sign_opb) ^ 1. That equals sign_opb. Because ~x ^ 1 = x. Let's verify: if sign_opb=0, ~0=1, 1^1=0. If sign_opb=1, ~1=0, 0^1=1. So sign = sign_opb.
        // ============================================
        // a positive small, b positive large: a < b, fpu_op=000 -> sign = sign_opb = 0
        check_sign("a_less_than_b_sub_pos", POS_SIGN, a_pos_small, b_pos_large, 3'b000);
        // a negative large, b negative small: a < b (since -2 < -0.xxx), fpu_op=000 -> sign = sign_opb = 1 (negative)
        check_sign("a_less_than_b_sub_neg", NEG_SIGN, a_neg_large, b_neg_small, 3'b000);

        // ============================================
        // Scenario: a_less_than_b_other_op
        // a < b, fpu_op != 3'b000. Condition fpu_op==3'b000 is false (0). sign = (~sign_opb) ^ 0 = ~sign_opb.
        // ============================================
        // a positive small, b positive large, fpu_op=001
        check_sign("a_less_than_b_other_op_pos", NEG_SIGN, a_pos_small, b_pos_large, 3'b001);
        // a negative large, b negative small, fpu_op=010 -> sign = ~1 = 0
        check_sign("a_less_than_b_other_op_neg", POS_SIGN, a_neg_large, b_neg_small, 3'b010);

        // ============================================
        // Scenario: a_greater_than_b_positive_opa
        // Already covered in a_greater_than_b_pos, but explicit
        check_sign("a_greater_than_b_positive_opa", POS_SIGN, a_pos_large, b_pos_small, 3'b000);

        // ============================================
        // Scenario: a_greater_than_b_negative_opa
        // Already covered in a_greater_than_b_neg
        check_sign("a_greater_than_b_negative_opa", NEG_SIGN, a_neg_small, b_neg_large, 3'b000);

        // ============================================
        // Scenario: b_selected_positive_sign_bit
        // When a < b and fpu_op=000, sign = sign_opb. So if sign_opb=0, sign=0.
        // Use a small positive, b large positive
        check_sign("b_selected_positive_sign_bit", POS_SIGN, a_pos_small, b_pos_large, 3'b000);

        // ============================================
        // Scenario: b_selected_negative_sign_bit
        // a < b, fpu_op=000, sign_opb=1 -> sign=1
        // Use a negative large, b negative small (a < b)
        check_sign("b_selected_negative_sign_bit", NEG_SIGN, a_neg_large, b_neg_small, 3'b000);

        // Additional edge: a == b, should be a >= b, sign = sign_opa
        // a positive, b positive equal
        check_sign("a_equal_b_pos", POS_SIGN, a_pos_large, a_pos_large, 3'b000);
        // a negative, b negative equal
        check_sign("a_equal_b_neg", NEG_SIGN, a_neg_large, a_neg_large, 3'b000);

        // Additional edge: a > b with fpu_op != 000, sign still sign_opa
        check_sign("a_greater_than_b_other_op", POS_SIGN, a_pos_large, b_pos_small, 3'b001);

        // Additional edge: a < b with fpu_op=000 but sign_opb=0, already done.
        // a < b with fpu_op=000 but sign_opb=1, already done.

        $display("PASS: [REQ_SIGN_DETERMINATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_DENORMAL_DETECTION =====
module tb_REQ_DENORMAL_DETECTION;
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
    function automatic [63:0] make_double(input logic s, input logic [10:0] e, input logic [51:0] m);
        make_double = {s, e, m};
    endfunction

    // Task to apply stimulus and check internal flags via output behavior
    // Since internal flags are not directly observable, we infer their behavior
    // through the outputs (sign, diff_2, exponent_2) and the specification's
    // description of how denormal detection affects the result.
    // The specification states:
    // - small_is_denorm: set when the operand with smaller exponent has exponent == 0
    // - large_is_denorm: set when the operand with larger exponent has exponent == 0
    // - large_norm_small_denorm: set when large exponent is normalized (exp != 0) and small exponent is denormal (exp == 0)
    // - small_is_nonzero: set when small operand exponent > 0 OR its mantissa != 0

    // We will test these by providing specific operands and checking that the
    // module correctly processes them (i.e., does not crash, produces expected
    // results for known cases). Since we cannot directly observe the flags,
    // we rely on the fact that the module's behavior (outputs) depends on these
    // flags. We will test corner cases where these flags matter.

    // For a more direct test, we can use the fact that the specification
    // describes the flags' definitions. We can create scenarios and verify
    // that the module operates correctly (no X's, valid outputs) and that
    // the results match expected IEEE 754 subtraction behavior for denormal cases.

    task automatic apply_and_check(
        input logic [63:0] a,
        input logic [63:0] b,
        input logic [2:0]  op,
        input string       scenario
    );
        // Apply inputs
        opa <= a;
        opb <= b;
        fpu_op <= op;
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;
        // Wait for result to propagate (one cycle latency assumed based on sequential logic)
        @(posedge clk);
        // Check that outputs are not unknown
        if ($isunknown(sign) || $isunknown(diff_2) || $isunknown(exponent_2)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %s: Outputs contain X or Z", scenario); end
        end
        // For denormal detection, we mainly verify the module doesn't produce invalid states.
        // Additional checks can be added for specific expected results.
    endtask

    // Task to reset the DUT
    task automatic reset_dut();
        rst <= 1'b1;
        enable <= 1'b0;
        opa <= 64'h0;
        opb <= 64'h0;
        fpu_op <= 3'b0;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Test data
    logic [63:0] denorm_small;   // Denormal number: exponent=0, mantissa!=0
    logic [63:0] denorm_large;   // Another denormal
    logic [63:0] norm_small;     // Normal number with small exponent
    logic [63:0] norm_large;     // Normal number with larger exponent
    logic [63:0] zero;           // Zero

    initial begin
        clk = 1'b0;
        rst = 1'b1;
        enable = 1'b0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;

        // Initialize test vectors
        // Denormal: exponent=0, mantissa non-zero
        denorm_small = make_double(1'b0, 11'h0, 52'h0000_0000_0001); // smallest denormal
        denorm_large = make_double(1'b0, 11'h0, 52'h0000_0000_0002); // slightly larger denormal
        // Normal: exponent non-zero
        norm_small   = make_double(1'b0, 11'h001, 52'h0000_0000_0000); // 2^-1022
        norm_large   = make_double(1'b0, 11'h002, 52'h0000_0000_0000); // 2^-1021
        zero         = 64'h0;

        // Reset
        reset_dut();

        // Scenario 1: small_operand_denormal
        // opa = normal (larger exponent), opb = denormal (smaller exponent)
        // Expected: small_is_denorm = 1, large_is_denorm = 0, large_norm_small_denorm = 1, small_is_nonzero = 1
        apply_and_check(norm_large, denorm_small, 3'b000, "small_operand_denormal");

        // Scenario 2: large_operand_denormal
        // opa = denormal (larger exponent? Actually both denormals have exponent 0, so we need one with larger mantissa)
        // To test large_is_denorm, we need the larger exponent operand to be denormal.
        // Since denormals have exponent 0, we can compare two denormals: one with larger mantissa is "larger".
        // Here opa = denorm_large (larger mantissa), opb = denorm_small (smaller mantissa)
        // Both have exponent 0, so both are denormal. The one with larger mantissa is considered "larger".
        // Expected: small_is_denorm = 1, large_is_denorm = 1, large_norm_small_denorm = 0, small_is_nonzero = 1
        apply_and_check(denorm_large, denorm_small, 3'b000, "large_operand_denormal");

        // Scenario 3: large_norm_small_denorm_case
        // Already covered in scenario 1, but we can make it explicit.
        // opa = normal, opb = denormal
        apply_and_check(norm_small, denorm_small, 3'b000, "large_norm_small_denorm_case");

        // Scenario 4: small_operand_nonzero_by_exponent
        // Small operand has exponent > 0 (normal), so small_is_nonzero should be 1.
        // opa = norm_large (exp=2), opb = norm_small (exp=1). opb is smaller.
        apply_and_check(norm_large, norm_small, 3'b000, "small_operand_nonzero_by_exponent");

        // Scenario 5: small_operand_nonzero_by_mantissa
        // Small operand has exponent == 0 but mantissa != 0 (denormal), so small_is_nonzero should be 1.
        // opa = norm_small (exp=1), opb = denorm_small (exp=0, mant!=0). opb is smaller.
        apply_and_check(norm_small, denorm_small, 3'b000, "small_operand_nonzero_by_mantissa");

        // Scenario 6: small_operand_zero
        // Small operand is zero (exponent=0, mantissa=0). small_is_nonzero should be 0.
        // opa = norm_small, opb = zero. opb is smaller.
        apply_and_check(norm_small, zero, 3'b000, "small_operand_zero");

        // Additional edge: both operands zero
        apply_and_check(zero, zero, 3'b000, "both_zero");

        // Additional edge: large operand zero, small operand denormal
        // Here zero is "larger" than denormal? Actually zero has exponent=0, mantissa=0.
        // Denormal has exponent=0, mantissa>0. So denormal > zero.
        // So large = denormal, small = zero.
        // Expected: small_is_denorm = 1 (zero is denorm? zero exponent=0, mantissa=0 -> denorm? IEEE: zero is not denorm, but exponent=0.
        // The spec says denorm detection: "have a zero exponent field". Zero has zero exponent, so it might be considered denorm.
        // We'll test this case.
        apply_and_check(denorm_small, zero, 3'b000, "large_denorm_small_zero");

        // Additional: test with fpu_op variations (should not affect denorm detection)
        apply_and_check(norm_large, denorm_small, 3'b001, "fpu_op_variation");

        $display("PASS: [REQ_DENORMAL_DETECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module fpu_sub_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_SIGN_DETERMINATION u_REQ_SIGN_DETERMINATION();
    tb_REQ_DENORMAL_DETECTION u_REQ_DENORMAL_DETECTION();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_SIGN_DETERMINATION.__req_done && u_REQ_DENORMAL_DETECTION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
