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
            $fatal(1, "FAIL: [REQ_SIGN_DETERMINATION] opa=%h opb=%h fpu_op=%b expected_sign=%b got=%b",
                   a, b, op, expected_sign, captured_sign);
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
        $finish;
    end

endmodule
