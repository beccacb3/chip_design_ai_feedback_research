`timescale 1ns / 1ps

module tb_REQ_SIGN_DETERMINATION;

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
    function [63:0] make_double;
        input        s;
        input [10:0] e;
        input [51:0] m;
        make_double = {s, e, m};
    endfunction

    // Helper function: compare two 64-bit operands for a >= b
    // Returns 1 if a >= b (considering sign, exponent, mantissa as magnitude)
    function automatic logic a_gte_b;
        input [63:0] a;
        input [63:0] b;
        logic        sign_a, sign_b;
        logic [10:0] exp_a, exp_b;
        logic [51:0] man_a, man_b;
    begin
        sign_a = a[63];
        sign_b = b[63];
        exp_a  = a[62:52];
        exp_b  = b[62:52];
        man_a  = a[51:0];
        man_b  = b[51:0];

        // Both positive: larger exponent or same exponent with larger mantissa is greater
        if (!sign_a && !sign_b) begin
            if (exp_a > exp_b)
                a_gte_b = 1'b1;
            else if (exp_a < exp_b)
                a_gte_b = 1'b0;
            else
                a_gte_b = (man_a >= man_b);
        end
        // Both negative: larger exponent means more negative (smaller), so invert
        else if (sign_a && sign_b) begin
            if (exp_a > exp_b)
                a_gte_b = 1'b0;
            else if (exp_a < exp_b)
                a_gte_b = 1'b1;
            else
                a_gte_b = (man_a <= man_b);
        end
        // Mixed signs: positive is always greater than negative
        else if (!sign_a && sign_b) begin
            a_gte_b = 1'b1;
        end
        else begin
            a_gte_b = 1'b0;
        end
    end
    endfunction

    // Helper function: compute expected sign per specification
    function automatic logic compute_expected_sign;
        input [63:0] a;
        input [63:0] b;
        input [2:0]  op;
        logic        a_ge_b;
        logic        sign_a;
        logic        sign_b;
    begin
        a_ge_b = a_gte_b(a, b);
        sign_a = a[63];
        sign_b = b[63];

        if (a_ge_b) begin
            // When a >= b, sign = sign bit of opa
            compute_expected_sign = sign_a;
        end else begin
            // When a < b, sign = (inverted sign of opb) XOR (fpu_op == 3'b000)
            compute_expected_sign = (~sign_b) ^ (op == 3'b000);
        end
    end
    endfunction

    // Task: apply stimulus and check sign after one clock cycle
    task automatic check_sign;
        input [63:0] a;
        input [63:0] b;
        input [2:0]  op;
        reg          expected;
        reg          captured_sign;
    begin
        // Compute expected sign using specification rules
        expected = compute_expected_sign(a, b, op);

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

        if (captured_sign !== expected) begin
            $fatal(1, "FAIL: [REQ_SIGN_DETERMINATION] opa=%h opb=%h fpu_op=%b expected_sign=%b got=%b",
                   a, b, op, expected, captured_sign);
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
    reg [63:0] a_pos_large;  // positive, larger
    reg [63:0] b_pos_small;  // positive, smaller
    reg [63:0] a_neg_large;  // negative, larger magnitude (more negative)
    reg [63:0] b_neg_small;  // negative, smaller magnitude (less negative)

    reg [63:0] a_pos_small;
    reg [63:0] b_pos_large;
    reg [63:0] a_neg_small;
    reg [63:0] b_neg_large;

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
        // Test 1: a > b, opa positive, fpu_op = 000
        check_sign(a_pos_large, b_pos_small, 3'b000);

        // Test 2: a > b, opa negative, fpu_op = 000
        check_sign(a_neg_large, b_neg_small, 3'b000);

        // =============================================
        // Scenario: a_less_than_b_subtraction
        // When a < b and fpu_op == 3'b000 (subtraction),
        // sign = (inverted sign of opb) XOR 1
        // =============================================
        // Test 3: a < b, opb positive, fpu_op = 000
        // inverted sign of opb = 1, XOR 1 = 0
        check_sign(a_pos_small, b_pos_large, 3'b000);

        // Test 4: a < b, opb negative, fpu_op = 000
        // inverted sign of opb = 0, XOR 1 = 1
        check_sign(a_neg_small, b_neg_large, 3'b000);

        // =============================================
        // Scenario: a_less_than_b_other_op
        // When a < b and fpu_op != 3'b000,
        // sign = (inverted sign of opb) XOR 0 = inverted sign of opb
        // =============================================
        // Test 5: a < b, opb positive, fpu_op = 001
        // inverted sign of opb = 1, XOR 0 = 1
        check_sign(a_pos_small, b_pos_large, 3'b001);

        // Test 6: a < b, opb negative, fpu_op = 010
        // inverted sign of opb = 0, XOR 0 = 0
        check_sign(a_neg_small, b_neg_large, 3'b010);

        // =============================================
        // Scenario: a_greater_than_b_positive_opa
        // =============================================
        check_sign(a_pos_large, b_pos_small, 3'b000);

        // =============================================
        // Scenario: a_greater_than_b_negative_opa
        // =============================================
        check_sign(a_neg_large, b_neg_small, 3'b000);

        // =============================================
        // Scenario: b_selected_positive_sign_bit
        // a < b, opb positive, fpu_op = 000 => sign = 0
        // =============================================
        check_sign(a_pos_small, b_pos_large, 3'b000);

        // =============================================
        // Scenario: b_selected_negative_sign_bit
        // a < b, opb negative, fpu_op = 000 => sign = 1
        // =============================================
        check_sign(a_neg_small, b_neg_large, 3'b000);

        // Additional edge: a == b (a >= b case)
        // a == b, opa positive
        check_sign(a_pos_large, a_pos_large, 3'b000);
        // a == b, opa negative
        check_sign(a_neg_large, a_neg_large, 3'b000);

        // Additional edge: a < b with fpu_op = 111 (non-subtraction)
        // inverted sign of opb (0) XOR 0 = 0
        check_sign(a_pos_small, b_pos_large, 3'b111);

        // Additional edge: a < b with fpu_op = 111, opb negative
        // inverted sign of opb (1) XOR 0 = 1
        check_sign(a_neg_small, b_neg_large, 3'b111);

        // Additional edge: a > b with non-subtraction op
        // sign = opa sign bit
        check_sign(a_pos_large, b_pos_small, 3'b010);
        check_sign(a_neg_large, b_neg_small, 3'b010);

        // All tests passed
        $display("PASS: [REQ_SIGN_DETERMINATION]");
        $finish;
    end

endmodule
