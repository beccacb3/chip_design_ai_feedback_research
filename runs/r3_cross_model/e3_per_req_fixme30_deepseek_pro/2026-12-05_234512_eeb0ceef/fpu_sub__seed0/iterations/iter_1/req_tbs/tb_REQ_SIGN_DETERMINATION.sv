module tb_REQ_SIGN_DETERMINATION;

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
            $fatal(1, "FAIL: [REQ_SIGN_DETERMINATION] Scenario '%s': expected sign=%b, got sign=%b", scenario, exp_sign, sign);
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
        $finish;
    end

endmodule
