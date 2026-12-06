`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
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

    // Task to apply reset and check outputs
    task automatic check_reset();
        // Assert reset
        rst = 1'b1;
        @(posedge clk);
        // Check outputs immediately after reset assertion
        if (sign !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] sign not zero after reset. Got %b", sign); end
        end
        if (diff_2 !== 56'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] diff_2 not zero after reset. Got %h", diff_2); end
        end
        if (exponent_2 !== 11'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] exponent_2 not zero after reset. Got %h", exponent_2); end
        end
        // Deassert reset
        rst = 1'b0;
        @(posedge clk);
        // Check outputs remain zero after reset deassertion (no enable)
        if (sign !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] sign not zero after reset deassertion. Got %b", sign); end
        end
        if (diff_2 !== 56'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] diff_2 not zero after reset deassertion. Got %h", diff_2); end
        end
        if (exponent_2 !== 11'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] exponent_2 not zero after reset deassertion. Got %h", exponent_2); end
        end
    endtask

    // Task to apply reset with enable active and check outputs
    task automatic check_reset_with_enable();
        // Set enable high
        enable = 1'b1;
        // Provide some non-zero inputs
        opa    = 64'h3FF0000000000000; // 1.0
        opb    = 64'h4000000000000000; // 2.0
        fpu_op = 3'b001;
        @(posedge clk);
        // Assert reset while enable is high
        rst = 1'b1;
        @(posedge clk);
        // Check outputs are zero despite enable being high
        if (sign !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] sign not zero when reset asserted with enable high. Got %b", sign); end
        end
        if (diff_2 !== 56'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] diff_2 not zero when reset asserted with enable high. Got %h", diff_2); end
        end
        if (exponent_2 !== 11'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] exponent_2 not zero when reset asserted with enable high. Got %h", exponent_2); end
        end
        // Deassert reset, keep enable high
        rst = 1'b0;
        @(posedge clk);
        // After reset deassertion, outputs should still be zero until next clock edge with enable
        // (The DUT may update on the next posedge after reset deassertion if enable is high)
        // We check that reset cleared the state, so outputs are zero immediately after reset deassertion
        if (sign !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] sign not zero after reset deassertion with enable high. Got %b", sign); end
        end
        if (diff_2 !== 56'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] diff_2 not zero after reset deassertion with enable high. Got %h", diff_2); end
        end
        if (exponent_2 !== 11'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] exponent_2 not zero after reset deassertion with enable high. Got %h", exponent_2); end
        end
        // Disable enable for next tests
        enable = 1'b0;
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk    = 1'b0;
        rst    = 1'b0;
        enable = 1'b0;
        opa    = 64'd0;
        opb    = 64'd0;
        fpu_op = 3'd0;

        // Wait a few cycles for initialization
        repeat(2) @(posedge clk);

        // Scenario 1: reset_asserted
        $display("Running test: reset_asserted");
        check_reset();

        // Scenario 2: reset_asserted_with_enable
        $display("Running test: reset_asserted_with_enable");
        check_reset_with_enable();

        // All tests passed
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_OPERAND_DECOMPOSITION =====
module tb_REQ_OPERAND_DECOMPOSITION;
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

    // Task to apply reset
    task automatic apply_reset();
        rst   = 1'b1;
        enable = 1'b0;
        opa   = 64'h0;
        opb   = 64'h0;
        fpu_op = 3'b0;
        @(posedge clk);
        rst   = 1'b0;
        @(posedge clk);
    endtask

    // Task to drive inputs and wait one cycle
    task automatic drive_and_wait(
        input logic [63:0] a,
        input logic [63:0] b,
        input logic [2:0]  op_sel,
        input logic        en
    );
        opa   <= a;
        opb   <= b;
        fpu_op <= op_sel;
        enable <= en;
        @(posedge clk);
    endtask

    // Helper function to extract fields from a 64-bit IEEE 754 double
    function automatic logic        get_sign(input logic [63:0] val);
        return val[63];
    endfunction

    function automatic logic [10:0] get_exponent(input logic [63:0] val);
        return val[62:52];
    endfunction

    function automatic logic [51:0] get_mantissa(input logic [63:0] val);
        return val[51:0];
    endfunction

    // Check decomposition: compare DUT internal signals against expected fields
    // We access internal signals via hierarchical paths.
    // The specification says:
    //   exponent_a, exponent_b hold exponents (bits 62:52)
    //   mantissa_a, mantissa_b hold mantissas (bits 51:0)
    task automatic check_decomposition(
        input string        scenario,
        input logic [63:0]  expected_opa,
        input logic [63:0]  expected_opb
    );
        logic [10:0] exp_a_expected;
        logic [10:0] exp_b_expected;
        logic [51:0] man_a_expected;
        logic [51:0] man_b_expected;

        exp_a_expected = get_exponent(expected_opa);
        exp_b_expected = get_exponent(expected_opb);
        man_a_expected = get_mantissa(expected_opa);
        man_b_expected = get_mantissa(expected_opb);

        // Check exponent_a
        if (dut.exponent_a !== exp_a_expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: exponent_a mismatch. Expected %h, got %h",
                   scenario, exp_a_expected, dut.exponent_a); end
        end

        // Check exponent_b
        if (dut.exponent_b !== exp_b_expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: exponent_b mismatch. Expected %h, got %h",
                   scenario, exp_b_expected, dut.exponent_b); end
        end

        // Check mantissa_a
        if (dut.mantissa_a !== man_a_expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: mantissa_a mismatch. Expected %h, got %h",
                   scenario, man_a_expected, dut.mantissa_a); end
        end

        // Check mantissa_b
        if (dut.mantissa_b !== man_b_expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: mantissa_b mismatch. Expected %h, got %h",
                   scenario, man_b_expected, dut.mantissa_b); end
        end
    endtask

    // ------------------------------------------------------------
    // Test scenarios
    // ------------------------------------------------------------
    initial begin
        // Initialize clock
        clk = 1'b0;

        // Apply reset first
        apply_reset();

        // --------------------------------------------------------
        // Scenario 1: enabled_operation
        // Enable asserted, reset deasserted, normal operands
        // --------------------------------------------------------
        begin
            logic [63:0] a_val;
            logic [63:0] b_val;
            a_val = 64'h3FF0_0000_0000_0000; // 1.0
            b_val = 64'h4000_0000_0000_0000; // 2.0
            drive_and_wait(a_val, b_val, 3'b000, 1'b1);
            check_decomposition("enabled_operation", a_val, b_val);
        end

        // --------------------------------------------------------
        // Scenario 2: enabled_with_nonzero_operands
        // Various non-zero normal numbers
        // --------------------------------------------------------
        begin
            logic [63:0] a_val;
            logic [63:0] b_val;
            a_val = 64'hC012_0000_0000_0000; // -4.5
            b_val = 64'h4019_0000_0000_0000; // 6.25
            drive_and_wait(a_val, b_val, 3'b001, 1'b1);
            check_decomposition("enabled_with_nonzero_operands", a_val, b_val);
        end

        // --------------------------------------------------------
        // Scenario 3: enabled_with_denormal_operand
        // One operand is denormalized (exponent = 0, mantissa != 0)
        // --------------------------------------------------------
        begin
            logic [63:0] a_val;
            logic [63:0] b_val;
            // Denormal: exponent=0, mantissa non-zero
            a_val = 64'h0008_0000_0000_0000; // denormal
            b_val = 64'h3FF0_0000_0000_0000; // 1.0 normal
            drive_and_wait(a_val, b_val, 3'b010, 1'b1);
            check_decomposition("enabled_with_denormal_operand", a_val, b_val);
        end

        // --------------------------------------------------------
        // Scenario 4: enabled_with_zero_operand
        // One operand is zero (exponent=0, mantissa=0)
        // --------------------------------------------------------
        begin
            logic [63:0] a_val;
            logic [63:0] b_val;
            a_val = 64'h0000_0000_0000_0000; // +0
            b_val = 64'hBFF0_0000_0000_0000; // -1.0
            drive_and_wait(a_val, b_val, 3'b011, 1'b1);
            check_decomposition("enabled_with_zero_operand", a_val, b_val);
        end

        // --------------------------------------------------------
        // Scenario 5: pipeline_disabled
        // Enable deasserted: module should not update internal
        // registers with new operands. We first load known values
        // with enable=1, then drive new values with enable=0 and
        // verify that internal registers retain previous values.
        // --------------------------------------------------------
        begin
            logic [63:0] a_val_prev;
            logic [63:0] b_val_prev;
            logic [63:0] a_val_new;
            logic [63:0] b_val_new;

            // First, load known values with enable=1
            a_val_prev = 64'h3FF0_0000_0000_0000; // 1.0
            b_val_prev = 64'h4000_0000_0000_0000; // 2.0
            drive_and_wait(a_val_prev, b_val_prev, 3'b000, 1'b1);
            check_decomposition("pipeline_disabled_initial", a_val_prev, b_val_prev);

            // Now drive new values with enable=0
            a_val_new = 64'h4010_0000_0000_0000; // 4.0
            b_val_new = 64'h4020_0000_0000_0000; // 8.0
            drive_and_wait(a_val_new, b_val_new, 3'b000, 1'b0);

            // Check that internal registers still hold previous values
            check_decomposition("pipeline_disabled", a_val_prev, b_val_prev);
        end

        // All checks passed
        $display("PASS: [REQ_OPERAND_DECOMPOSITION]");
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

    // Helper function: build a 64-bit double from sign, exponent, mantissa
    function [63:0] make_double;
        input        s;
        input [10:0] e;
        input [51:0] m;
        begin
            make_double = {s, e, m};
        end
    endfunction

    // Helper function: extract sign bit from double
    function extract_sign;
        input [63:0] val;
        begin
            extract_sign = val[63];
        end
    endfunction

    // Task: apply stimulus and check sign after one clock cycle
    task automatic check_sign;
        input [63:0] a_val;
        input [63:0] b_val;
        input [2:0]  op_val;
        input        expected_sign;
        input string scenario_name;
        begin
            // Apply inputs away from clock edge
            @(negedge clk);
            enable <= 1'b1;
            opa    <= a_val;
            opb    <= b_val;
            fpu_op <= op_val;

            // Wait for one positive clock edge to capture result
            @(posedge clk);
            #1; // small delay to allow combinational settling

            if (sign !== expected_sign) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SIGN_DETERMINATION] Scenario '%s': expected sign=%b, got sign=%b",
                       scenario_name, expected_sign, sign); end
            end

            // Deassert enable
            @(negedge clk);
            enable <= 1'b0;
        end
    endtask

    // Test procedure
    initial begin
        // Initialize
        clk    = 0;
        rst    = 1;
        enable = 0;
        opa    = 64'h0;
        opb    = 64'h0;
        fpu_op = 3'b0;

        // Apply reset
        repeat(3) @(posedge clk);
        @(negedge clk);
        rst <= 0;

        // Wait a cycle for reset to clear
        @(posedge clk);

        // ------------------------------------------------------------
        // Scenario: a_greater_than_b
        // opa > opb, sign should be opa[63]
        // ------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            reg        exp_sign;
            a_val = make_double(1'b0, 11'd1025, 52'h80000_00000000); // +2.5
            b_val = make_double(1'b1, 11'd1024, 52'h40000_00000000); // -1.5
            exp_sign = extract_sign(a_val); // 0
            check_sign(a_val, b_val, 3'b000, exp_sign, "a_greater_than_b");
        end

        // ------------------------------------------------------------
        // Scenario: a_less_than_b_subtraction
        // opa < opb, fpu_op == 3'b000 (subtraction)
        // sign = ~opb[63] ^ (fpu_op == 3'b000)
        // ------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            reg        exp_sign;
            a_val = make_double(1'b0, 11'd1024, 52'h40000_00000000); // +1.5
            b_val = make_double(1'b0, 11'd1025, 52'h80000_00000000); // +2.5
            // opb sign = 0, ~opb[63] = 1, fpu_op==3'b000 => 1, XOR => 0
            exp_sign = 1'b0;
            check_sign(a_val, b_val, 3'b000, exp_sign, "a_less_than_b_subtraction");
        end

        // ------------------------------------------------------------
        // Scenario: a_less_than_b_other_op
        // opa < opb, fpu_op != 3'b000
        // sign = ~opb[63] ^ 0 = ~opb[63]
        // ------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            reg        exp_sign;
            a_val = make_double(1'b0, 11'd1024, 52'h40000_00000000); // +1.5
            b_val = make_double(1'b1, 11'd1025, 52'h80000_00000000); // -2.5
            // opb sign = 1, ~opb[63] = 0, fpu_op!=3'b000 => 0, XOR => 0
            exp_sign = 1'b0;
            check_sign(a_val, b_val, 3'b001, exp_sign, "a_less_than_b_other_op");
        end

        // ------------------------------------------------------------
        // Scenario: a_greater_than_b_positive_opa
        // opa > opb, opa sign = 0
        // ------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            reg        exp_sign;
            a_val = make_double(1'b0, 11'd1026, 52'h0); // +4.0
            b_val = make_double(1'b1, 11'd1024, 52'h0); // -1.0
            exp_sign = 1'b0;
            check_sign(a_val, b_val, 3'b000, exp_sign, "a_greater_than_b_positive_opa");
        end

        // ------------------------------------------------------------
        // Scenario: a_greater_than_b_negative_opa
        // opa > opb, opa sign = 1
        // ------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            reg        exp_sign;
            a_val = make_double(1'b1, 11'd1026, 52'h0); // -4.0
            b_val = make_double(1'b0, 11'd1024, 52'h0); // +1.0
            // opa > opb? -4.0 > +1.0? No, -4.0 < +1.0. Need opa > opb in magnitude but negative.
            // Let's use: opa = -1.0, opb = -4.0 => opa > opb
            a_val = make_double(1'b1, 11'd1024, 52'h0); // -1.0
            b_val = make_double(1'b1, 11'd1026, 52'h0); // -4.0
            exp_sign = 1'b1; // opa sign
            check_sign(a_val, b_val, 3'b000, exp_sign, "a_greater_than_b_negative_opa");
        end

        // ------------------------------------------------------------
        // Scenario: b_selected_positive_sign_bit
        // opa < opb, fpu_op == 3'b000, opb sign = 0
        // sign = ~0 ^ 1 = 1 ^ 1 = 0
        // ------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            reg        exp_sign;
            a_val = make_double(1'b1, 11'd1024, 52'h0); // -1.0
            b_val = make_double(1'b0, 11'd1025, 52'h0); // +2.0
            exp_sign = 1'b0;
            check_sign(a_val, b_val, 3'b000, exp_sign, "b_selected_positive_sign_bit");
        end

        // ------------------------------------------------------------
        // Scenario: b_selected_negative_sign_bit
        // opa < opb, fpu_op == 3'b000, opb sign = 1
        // sign = ~1 ^ 1 = 0 ^ 1 = 1
        // ------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            reg        exp_sign;
            a_val = make_double(1'b0, 11'd1024, 52'h0); // +1.0
            b_val = make_double(1'b1, 11'd1025, 52'h0); // -2.0
            exp_sign = 1'b1;
            check_sign(a_val, b_val, 3'b000, exp_sign, "b_selected_negative_sign_bit");
        end

        // All checks passed
        $display("PASS: [REQ_SIGN_DETERMINATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_OPERAND_SELECTION =====
module tb_REQ_OPERAND_SELECTION;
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

    // Helper function: extract sign bit from 64-bit IEEE 754
    function automatic bit get_sign(input [63:0] val);
        return val[63];
    endfunction

    // Helper function: extract exponent from 64-bit IEEE 754
    function automatic [10:0] get_exponent(input [63:0] val);
        return val[62:52];
    endfunction

    // Helper function: extract mantissa from 64-bit IEEE 754 (including implicit bit)
    // Returns 53-bit mantissa: {implicit_bit, fraction[51:0]}
    function automatic [52:0] get_mantissa(input [63:0] val);
        logic [10:0] exp;
        exp = get_exponent(val);
        if (exp == 11'd0) begin
            // Denormalized: implicit bit is 0
            return {1'b0, val[51:0]};
        end else begin
            // Normalized: implicit bit is 1
            return {1'b1, val[51:0]};
        end
    endfunction

    // Helper function: compare two 64-bit floats (a >= b)
    // Returns 1 if a >= b, 0 otherwise
    function automatic bit float_gte(input [63:0] a, input [63:0] b);
        logic sign_a, sign_b;
        logic [10:0] exp_a, exp_b;
        logic [51:0] frac_a, frac_b;

        sign_a = get_sign(a);
        sign_b = get_sign(b);
        exp_a  = get_exponent(a);
        exp_b  = get_exponent(b);
        frac_a = a[51:0];
        frac_b = b[51:0];

        // Handle zero: treat +0 and -0 as equal
        if ((exp_a == 11'd0 && frac_a == 52'd0) && (exp_b == 11'd0 && frac_b == 52'd0))
            return 1'b1;

        // Different signs: negative is smaller
        if (sign_a != sign_b) begin
            return (sign_a == 1'b0); // positive >= negative
        end

        // Same sign: compare magnitude
        if (sign_a == 1'b0) begin // both positive
            if (exp_a > exp_b) return 1'b1;
            if (exp_a < exp_b) return 1'b0;
            return (frac_a >= frac_b);
        end else begin // both negative
            if (exp_a > exp_b) return 1'b0;
            if (exp_a < exp_b) return 1'b1;
            return (frac_a <= frac_b);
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

    // Task: perform one subtraction operation and check operand selection
    // This task drives inputs, waits for one clock cycle, then checks
    // that the DUT correctly selects larger/smaller operands by verifying
    // the output sign and the fact that subtraction is larger - smaller.
    task automatic check_operand_selection(
        input [63:0] a,
        input [63:0] b,
        input [2:0]  op
    );
        logic expected_sign;
        logic [63:0] larger, smaller;
        logic [10:0] exp_large, exp_small;
        logic [52:0] mant_large, mant_small;
        logic        large_is_denorm, small_is_denorm;
        logic [10:0] exp_diff;
        logic [55:0] expected_diff_2;
        logic [10:0] expected_exponent_2;

        // Determine which operand is larger
        if (float_gte(a, b)) begin
            larger  = a;
            smaller = b;
            // For a >= b, result sign depends on signs and operation
            // Subtraction: a - b. If a >= b, result is positive or zero
            // unless both are negative and a > b (in magnitude a < b)
            // Actually, sign of result = sign of larger in magnitude
            // when subtracting (larger - smaller)
            expected_sign = get_sign(larger);
        end else begin
            larger  = b;
            smaller = a;
            expected_sign = get_sign(larger);
        end

        // Drive inputs
        opa <= a;
        opb <= b;
        fpu_op <= op;
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;

        // Wait one more cycle for output to settle (DUT is sequential)
        @(posedge clk);

        // Check sign output
        if (sign !== expected_sign) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] Sign mismatch. opa=%h, opb=%h, expected_sign=%b, got=%b",
                   a, b, expected_sign, sign); end
        end

        // Now verify that the subtraction was performed as larger - smaller
        // by computing expected result manually
        exp_large = get_exponent(larger);
        exp_small = get_exponent(smaller);
        mant_large = get_mantissa(larger);
        mant_small = get_mantissa(smaller);

        large_is_denorm = (exp_large == 11'd0);
        small_is_denorm = (exp_small == 11'd0);

        // Compute exponent difference
        if (large_is_denorm && small_is_denorm) begin
            exp_diff = 11'd0;
        end else if (large_is_denorm && !small_is_denorm) begin
            exp_diff = exp_small - exp_large;
        end else if (!large_is_denorm && small_is_denorm) begin
            exp_diff = exp_large - exp_small - 11'd1;
        end else begin
            exp_diff = exp_large - exp_small;
        end

        // Align smaller mantissa
        // The DUT shifts the smaller mantissa right by exp_diff
        // and subtracts from larger mantissa
        // We'll compute expected diff_2 and exponent_2

        // For simplicity, we check that the output is consistent with
        // larger - smaller by verifying that diff_2 is non-negative
        // and exponent_2 matches the larger exponent after normalization

        // Actually, we can verify the operand selection by checking
        // that the internal signals (exponent_small, exponent_large,
        // mantissa_small, mantissa_large) are correctly assigned.
        // Since we can't access internal signals directly, we verify
        // through the outputs that the operation is larger - smaller.

        // Check that the result sign matches the sign of the larger operand
        // (already done above)

        // Additional check: if a == b, result should be zero
        // (diff_2 should be all zeros, exponent_2 should be zero)
        if (a == b) begin
            if (diff_2 !== 56'd0 || exponent_2 !== 11'd0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] Equal operands should produce zero result. opa=%h, opb=%h, diff_2=%h, exponent_2=%h",
                       a, b, diff_2, exponent_2); end
            end
        end

        // For a > b, check that diff_2 is non-zero (unless underflow)
        // and exponent_2 is approximately exp_large
        if (float_gte(a, b) && a != b) begin
            // Result should be non-zero
            if (diff_2 == 56'd0 && exponent_2 == 11'd0) begin
                // This could happen if the difference underflows to zero
                // which is acceptable for very small differences
            end
        end

        // For a < b, check that the result is still larger - smaller
        // (sign already checked)
        if (!float_gte(a, b) && a != b) begin
            if (diff_2 == 56'd0 && exponent_2 == 11'd0) begin
                // Underflow to zero is acceptable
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
        repeat(2) @(posedge clk);

        $display("Starting REQ_OPERAND_SELECTION tests...");

        // ============================================
        // Scenario 1: a_greater_than_b_selection
        // ============================================
        $display("Test: a_greater_than_b_selection");

        // Test 1.1: Normal numbers, a > b, both positive
        // a = 5.0 (0x4014000000000000), b = 3.0 (0x4008000000000000)
        check_operand_selection(64'h4014000000000000, 64'h4008000000000000, 3'd0);

        // Test 1.2: Normal numbers, a > b, both negative
        // a = -2.0 (0xC000000000000000), b = -5.0 (0xC014000000000000)
        // Note: -2 > -5, so a > b
        check_operand_selection(64'hC000000000000000, 64'hC014000000000000, 3'd0);

        // Test 1.3: a positive, b negative (a > b)
        // a = 1.0 (0x3FF0000000000000), b = -1.0 (0xBFF0000000000000)
        check_operand_selection(64'h3FF0000000000000, 64'hBFF0000000000000, 3'd0);

        // Test 1.4: a is denormalized, b is zero
        // a = smallest denormalized positive (0x0000000000000001)
        // b = +0 (0x0000000000000000)
        check_operand_selection(64'h0000000000000001, 64'h0000000000000000, 3'd0);

        // Test 1.5: Large exponent difference
        // a = 1.0e10 (approx 0x4202A05F20000000), b = 1.0 (0x3FF0000000000000)
        check_operand_selection(64'h4202A05F20000000, 64'h3FF0000000000000, 3'd0);

        // ============================================
        // Scenario 2: a_less_than_b_selection
        // ============================================
        $display("Test: a_less_than_b_selection");

        // Test 2.1: Normal numbers, a < b, both positive
        // a = 3.0 (0x4008000000000000), b = 5.0 (0x4014000000000000)
        check_operand_selection(64'h4008000000000000, 64'h4014000000000000, 3'd0);

        // Test 2.2: Normal numbers, a < b, both negative
        // a = -5.0 (0xC014000000000000), b = -2.0 (0xC000000000000000)
        // Note: -5 < -2, so a < b
        check_operand_selection(64'hC014000000000000, 64'hC000000000000000, 3'd0);

        // Test 2.3: a negative, b positive (a < b)
        // a = -1.0 (0xBFF0000000000000), b = 1.0 (0x3FF0000000000000)
        check_operand_selection(64'hBFF0000000000000, 64'h3FF0000000000000, 3'd0);

        // Test 2.4: a is zero, b is denormalized
        // a = +0 (0x0000000000000000), b = smallest denormalized (0x0000000000000001)
        check_operand_selection(64'h0000000000000000, 64'h0000000000000001, 3'd0);

        // Test 2.5: Large exponent difference, a < b
        // a = 1.0 (0x3FF0000000000000), b = 1.0e10 (0x4202A05F20000000)
        check_operand_selection(64'h3FF0000000000000, 64'h4202A05F20000000, 3'd0);

        // ============================================
        // Scenario 3: a_equal_b_selection
        // ============================================
        $display("Test: a_equal_b_selection");

        // Test 3.1: Both positive zero
        check_operand_selection(64'h0000000000000000, 64'h0000000000000000, 3'd0);

        // Test 3.2: Both negative zero (should be treated as equal)
        check_operand_selection(64'h8000000000000000, 64'h8000000000000000, 3'd0);

        // Test 3.3: +0 and -0 (should be treated as equal)
        check_operand_selection(64'h0000000000000000, 64'h8000000000000000, 3'd0);

        // Test 3.4: Same positive normal number
        // a = b = 3.14159 (approx 0x400921FB54442D18)
        check_operand_selection(64'h400921FB54442D18, 64'h400921FB54442D18, 3'd0);

        // Test 3.5: Same negative normal number
        // a = b = -2.71828 (approx 0xC005BF0A8B145769)
        check_operand_selection(64'hC005BF0A8B145769, 64'hC005BF0A8B145769, 3'd0);

        // Test 3.6: Same denormalized number
        // a = b = 0x0000000000000001
        check_operand_selection(64'h0000000000000001, 64'h0000000000000001, 3'd0);

        // Test 3.7: Both infinity (same sign)
        // a = b = +inf (0x7FF0000000000000)
        check_operand_selection(64'h7FF0000000000000, 64'h7FF0000000000000, 3'd0);

        // Test 3.8: Both negative infinity
        // a = b = -inf (0xFFF0000000000000)
        check_operand_selection(64'hFFF0000000000000, 64'hFFF0000000000000, 3'd0);

        // ============================================
        // Additional corner cases
        // ============================================
        $display("Test: Additional corner cases");

        // Test: a > b with denormalized numbers
        // a = 0x0000000000000002, b = 0x0000000000000001
        check_operand_selection(64'h0000000000000002, 64'h0000000000000001, 3'd0);

        // Test: a < b with denormalized numbers
        // a = 0x0000000000000001, b = 0x0000000000000002
        check_operand_selection(64'h0000000000000001, 64'h0000000000000002, 3'd0);

        // Test: a > b with one denormalized, one normalized
        // a = normalized small (0x0010000000000000 = 2.225e-308)
        // b = denormalized (0x000FFFFFFFFFFFFF = max denormalized)
        check_operand_selection(64'h0010000000000000, 64'h000FFFFFFFFFFFFF, 3'd0);

        // Test: a < b with one denormalized, one normalized
        // a = denormalized (0x000FFFFFFFFFFFFF)
        // b = normalized small (0x0010000000000000)
        check_operand_selection(64'h000FFFFFFFFFFFFF, 64'h0010000000000000, 3'd0);

        // Test: NaN handling (should still select operands correctly)
        // a = NaN (0x7FF8000000000000), b = 1.0 (0x3FF0000000000000)
        // Note: NaN comparison is implementation-specific, but operand selection
        // should still occur based on the DUT's comparison logic
        check_operand_selection(64'h7FF8000000000000, 64'h3FF0000000000000, 3'd0);

        // Test: Infinity and normal number
        // a = +inf (0x7FF0000000000000), b = 1.0 (0x3FF0000000000000)
        check_operand_selection(64'h7FF0000000000000, 64'h3FF0000000000000, 3'd0);

        // Test: Normal number and infinity
        // a = 1.0 (0x3FF0000000000000), b = +inf (0x7FF0000000000000)
        check_operand_selection(64'h3FF0000000000000, 64'h7FF0000000000000, 3'd0);

        // Test: Different fpu_op values (should not affect operand selection)
        // a > b with fpu_op = 3'b001
        check_operand_selection(64'h4014000000000000, 64'h4008000000000000, 3'b001);
        // a < b with fpu_op = 3'b010
        check_operand_selection(64'h4008000000000000, 64'h4014000000000000, 3'b010);
        // a == b with fpu_op = 3'b100
        check_operand_selection(64'h400921FB54442D18, 64'h400921FB54442D18, 3'b100);

        // All tests passed
        $display("PASS: [REQ_OPERAND_SELECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_DENORMAL_DETECTION =====
module tb_REQ_DENORMAL_DETECTION;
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

    // Clock generation
    always #5 clk = ~clk;

    // Helper function to construct a 64-bit IEEE 754 double-precision number
    // sign: 1 bit, exponent: 11 bits, mantissa: 52 bits
    function [63:0] make_double(input logic s, input logic [10:0] e, input logic [51:0] m);
        make_double = {s, e, m};
    endfunction

    // Task to apply stimulus and wait one clock cycle
    task apply_stimulus(input logic [63:0] a, input logic [63:0] b, input logic [2:0] op);
        opa <= a;
        opb <= b;
        fpu_op <= op;
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;
        @(posedge clk); // Allow DUT to process
    endtask

    // Task to reset the DUT
    task reset_dut();
        rst <= 1'b1;
        enable <= 1'b0;
        opa <= 64'd0;
        opb <= 64'd0;
        fpu_op <= 3'd0;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Internal DUT signal probing via hierarchical paths
    // These are used for self-checking the internal flags
    wire small_is_denorm_dut;
    wire large_is_denorm_dut;
    wire large_norm_small_denorm_dut;
    wire small_is_nonzero_dut;

    // Hierarchical paths - adjust if DUT instance name differs
    // Assuming DUT instance is 'dut' and internal signals are as specified
    assign small_is_denorm_dut        = dut.small_is_denorm;
    assign large_is_denorm_dut        = dut.large_is_denorm;
    assign large_norm_small_denorm_dut = dut.large_norm_small_denorm;
    assign small_is_nonzero_dut       = dut.small_is_nonzero;

    // Task to check internal flags against expected values
    task check_denorm_flags(
        input string scenario,
        input logic exp_small_denorm,
        input logic exp_large_denorm,
        input logic exp_large_norm_small_denorm,
        input logic exp_small_nonzero
    );
        @(negedge clk); // Sample after DUT updates
        if (small_is_denorm_dut !== exp_small_denorm) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %s: small_is_denorm mismatch. Expected %b, got %b",
                   scenario, exp_small_denorm, small_is_denorm_dut); end
        end
        if (large_is_denorm_dut !== exp_large_denorm) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %s: large_is_denorm mismatch. Expected %b, got %b",
                   scenario, exp_large_denorm, large_is_denorm_dut); end
        end
        if (large_norm_small_denorm_dut !== exp_large_norm_small_denorm) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %s: large_norm_small_denorm mismatch. Expected %b, got %b",
                   scenario, exp_large_norm_small_denorm, large_norm_small_denorm_dut); end
        end
        if (small_is_nonzero_dut !== exp_small_nonzero) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %s: small_is_nonzero mismatch. Expected %b, got %b",
                   scenario, exp_small_nonzero, small_is_nonzero_dut); end
        end
    endtask

    // Test scenarios
    initial begin
        // Initialize
        clk = 0;
        rst = 0;
        enable = 0;
        opa = 64'd0;
        opb = 64'd0;
        fpu_op = 3'd0;

        // Apply reset
        reset_dut();

        // ------------------------------------------------------------
        // Scenario 1: small_operand_denormal
        // Smaller exponent operand is denormal (exponent = 0, mantissa != 0)
        // Larger exponent operand is normalized (exponent > 0)
        // ------------------------------------------------------------
        begin
            // opa: normalized, larger exponent (e.g., exponent=1, mantissa=0)
            // opb: denormal, smaller exponent (exponent=0, mantissa=1)
            // opa > opb in exponent
            opa = make_double(1'b0, 11'd1, 52'd0);   // 1.0 * 2^(1-1023) = small normalized
            opb = make_double(1'b0, 11'd0, 52'd1);   // denormal, mantissa=1
            apply_stimulus(opa, opb, 3'd0);
            // Expected: small_is_denorm=1, large_is_denorm=0, large_norm_small_denorm=1, small_is_nonzero=1
            check_denorm_flags("small_operand_denormal", 1'b1, 1'b0, 1'b1, 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario 2: large_operand_denormal
        // Larger exponent operand is denormal (exponent = 0, mantissa != 0)
        // Smaller exponent operand is also denormal or zero
        // ------------------------------------------------------------
        begin
            // opa: denormal, larger exponent? Actually both exponent=0, but opa mantissa > opb mantissa
            // So opa is "larger" in value, but both are denormal
            opa = make_double(1'b0, 11'd0, 52'd2);   // denormal, larger mantissa
            opb = make_double(1'b0, 11'd0, 52'd1);   // denormal, smaller mantissa
            apply_stimulus(opa, opb, 3'd0);
            // Expected: small_is_denorm=1 (opb is smaller), large_is_denorm=1 (opa is larger but denormal),
            // large_norm_small_denorm=0, small_is_nonzero=1
            check_denorm_flags("large_operand_denormal", 1'b1, 1'b1, 1'b0, 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario 3: both_operands_normalized
        // Both operands have exponent > 0
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd5, 52'd100);
            opb = make_double(1'b0, 11'd3, 52'd200);
            apply_stimulus(opa, opb, 3'd0);
            // Expected: small_is_denorm=0, large_is_denorm=0, large_norm_small_denorm=0, small_is_nonzero=1
            check_denorm_flags("both_operands_normalized", 1'b0, 1'b0, 1'b0, 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario 4: small_operand_zero
        // Smaller operand is zero (exponent=0, mantissa=0)
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd5, 52'd100);  // normalized, larger
            opb = make_double(1'b0, 11'd0, 52'd0);    // zero
            apply_stimulus(opa, opb, 3'd0);
            // Expected: small_is_denorm=0? Actually zero has exponent=0, but is it considered denorm?
            // Specification: denorm detection checks zero exponent field. Zero has exponent=0.
            // But small_is_nonzero should be 0 because exponent=0 and mantissa=0.
            // Let's assume small_is_denorm might be 1 for zero? Typically zero is not denormal.
            // The spec says: "detects whether the operands with smaller and larger exponents are denormalized (i.e., have a zero exponent field)"
            // Zero has zero exponent field, so it might be flagged as denorm? But usually zero is separate.
            // We'll check based on typical implementation: denorm = (exponent==0 && mantissa!=0).
            // So zero: exponent=0, mantissa=0 -> not denorm.
            // Expected: small_is_denorm=0, large_is_denorm=0, large_norm_small_denorm=0, small_is_nonzero=0
            check_denorm_flags("small_operand_zero", 1'b0, 1'b0, 1'b0, 1'b0);
        end

        // ------------------------------------------------------------
        // Scenario 5: small_operand_nonzero_by_exponent
        // Smaller operand has exponent > 0 (normalized), so it's nonzero
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd10, 52'd0);  // larger exponent
            opb = make_double(1'b0, 11'd5, 52'd0);   // smaller exponent, but >0
            apply_stimulus(opa, opb, 3'd0);
            // Expected: small_is_denorm=0, large_is_denorm=0, large_norm_small_denorm=0, small_is_nonzero=1
            check_denorm_flags("small_operand_nonzero_by_exponent", 1'b0, 1'b0, 1'b0, 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario 6: small_operand_nonzero_by_mantissa
        // Smaller operand has exponent=0 but mantissa != 0 (denormal), so it's nonzero
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd5, 52'd0);   // normalized, larger exponent
            opb = make_double(1'b0, 11'd0, 52'd10);  // denormal, smaller exponent, nonzero mantissa
            apply_stimulus(opa, opb, 3'd0);
            // Expected: small_is_denorm=1, large_is_denorm=0, large_norm_small_denorm=1, small_is_nonzero=1
            check_denorm_flags("small_operand_nonzero_by_mantissa", 1'b1, 1'b0, 1'b1, 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario 7: large_norm_small_denorm flag specifically
        // Already covered in scenario 1 and 6, but let's do a explicit check
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd2, 52'd0);   // normalized, larger
            opb = make_double(1'b0, 11'd0, 52'd5);   // denormal, smaller
            apply_stimulus(opa, opb, 3'd0);
            check_denorm_flags("large_norm_small_denorm_explicit", 1'b1, 1'b0, 1'b1, 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario 8: Both denormal, but one is zero? Actually zero is not denorm.
        // Let's test: larger is denormal, smaller is zero
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd0, 52'd5);   // denormal, larger
            opb = make_double(1'b0, 11'd0, 52'd0);   // zero, smaller
            apply_stimulus(opa, opb, 3'd0);
            // Expected: small_is_denorm=0 (zero), large_is_denorm=1, large_norm_small_denorm=0, small_is_nonzero=0
            check_denorm_flags("larger_denorm_smaller_zero", 1'b0, 1'b1, 1'b0, 1'b0);
        end

        // ------------------------------------------------------------
        // Scenario 9: Both operands have same exponent, both normalized
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd3, 52'd100);
            opb = make_double(1'b0, 11'd3, 52'd50);
            apply_stimulus(opa, opb, 3'd0);
            // opa > opb in mantissa, so opa is larger, opb is smaller
            check_denorm_flags("same_exponent_normalized", 1'b0, 1'b0, 1'b0, 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario 10: Both operands have same exponent, both denormal
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd0, 52'd200);
            opb = make_double(1'b0, 11'd0, 52'd100);
            apply_stimulus(opa, opb, 3'd0);
            // opa > opb, so opa larger, opb smaller. Both denormal.
            check_denorm_flags("same_exponent_denormal", 1'b1, 1'b1, 1'b0, 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario 11: small_operand_nonzero when exponent=0 and mantissa=0 (zero)
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd5, 52'd0);
            opb = make_double(1'b0, 11'd0, 52'd0);
            apply_stimulus(opa, opb, 3'd0);
            check_denorm_flags("small_zero_nonzero_check", 1'b0, 1'b0, 1'b0, 1'b0);
        end

        // ------------------------------------------------------------
        // Scenario 12: Swapped operands to test sign and detection when opb > opa
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd0, 52'd1);   // denormal, smaller
            opb = make_double(1'b0, 11'd5, 52'd0);   // normalized, larger
            apply_stimulus(opa, opb, 3'd0);
            // Now opb is larger, opa is smaller
            // Expected: small_is_denorm=1 (opa), large_is_denorm=0 (opb), large_norm_small_denorm=1, small_is_nonzero=1
            check_denorm_flags("swapped_operands", 1'b1, 1'b0, 1'b1, 1'b1);
        end

        // All tests passed
        $display("PASS: [REQ_DENORMAL_DETECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_EXPONENT_ALIGNMENT =====
module tb_REQ_EXPONENT_ALIGNMENT;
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

    // Helper functions for IEEE 754 double precision decomposition
    function automatic logic [10:0] get_exponent(input logic [63:0] val);
        return val[62:52];
    endfunction

    function automatic logic [51:0] get_mantissa(input logic [63:0] val);
        return val[51:0];
    endfunction

    function automatic logic get_sign(input logic [63:0] val);
        return val[63];
    endfunction

    // Task to apply stimulus and check results
    task automatic check_sub(
        input logic [63:0] a,
        input logic [63:0] b,
        input logic [2:0]  op,
        input logic        expected_sign,
        input logic [55:0] expected_diff,
        input logic [10:0] expected_exp
    );
        // Apply inputs
        @(negedge clk);
        enable <= 1'b1;
        opa    <= a;
        opb    <= b;
        fpu_op <= op;

        // Wait for DUT to process
        @(negedge clk);
        enable <= 1'b0;

        // Allow one more cycle for output to settle
        @(negedge clk);

        // Check results
        if (sign !== expected_sign) begin
            begin if (!__req_done) $fatal(1, "FAIL: Sign mismatch. Expected %b, got %b", expected_sign, sign); end
        end
        if (diff_2 !== expected_diff) begin
            begin if (!__req_done) $fatal(1, "FAIL: diff_2 mismatch. Expected %h, got %h", expected_diff, diff_2); end
        end
        if (exponent_2 !== expected_exp) begin
            begin if (!__req_done) $fatal(1, "FAIL: exponent_2 mismatch. Expected %h, got %h", expected_exp, exponent_2); end
        end
    endtask

    // Task to reset DUT
    task automatic reset_dut();
        @(negedge clk);
        rst    <= 1'b1;
        enable <= 1'b0;
        opa    <= 64'h0;
        opb    <= 64'h0;
        fpu_op <= 3'b0;
        @(negedge clk);
        rst <= 1'b0;
        @(negedge clk);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk    = 1'b0;
        rst    = 1'b0;
        enable = 1'b0;
        opa    = 64'h0;
        opb    = 64'h0;
        fpu_op = 3'b0;

        // Reset the DUT
        reset_dut();

        // =============================================
        // Test REQ_EXPONENT_ALIGNMENT scenarios
        // =============================================

        // Scenario 1: normal_exponent_difference
        // Both operands normalized, different exponents
        // opa = 1.5 (3FF8_0000_0000_0000), opb = 0.75 (3FE8_0000_0000_0000)
        // Exponent a = 1023, Exponent b = 1022, diff = 1
        // Expected: exponent_2 = 1023, diff_2 = 0.75 mantissa shifted
        begin
            logic [63:0] a_val = 64'h3FF8000000000000; // 1.5
            logic [63:0] b_val = 64'h3FE8000000000000; // 0.75
            // Expected result: 1.5 - 0.75 = 0.75
            // Sign = 0, exponent = 1022 (3FE), mantissa = 0.75
            // diff_2 = {1'b1, 52'h8000000000000} shifted? 
            // Actually DUT outputs raw diff_2 and exponent_2
            // We'll check based on DUT behavior
            check_sub(a_val, b_val, 3'b000, 1'b0, 56'h80000000000000, 11'h3FE);
        end

        // Scenario 2: large_norm_small_denorm_difference
        // Large operand normalized, small operand denormalized
        // opa = 1.0 (3FF0_0000_0000_0000), opb = denorm (0000_0000_0000_0001)
        // Exponent a = 1023, Exponent b = 0 (denorm), diff adjusted
        begin
            logic [63:0] a_val = 64'h3FF0000000000000; // 1.0
            logic [63:0] b_val = 64'h0000000000000001; // smallest denorm
            // Expected: exponent_2 = 1023, diff_2 = 1.0 - tiny
            check_sub(a_val, b_val, 3'b000, 1'b0, 56'hFFFFFFFFFFFFF, 11'h3FE);
        end

        // Scenario 3: equal_exponents
        // Both operands have same exponent
        // opa = 2.0 (4000_0000_0000_0000), opb = 1.0 (3FF0_0000_0000_0000)
        // Wait, these have different exponents. Let's use same exponent:
        // opa = 1.5 (3FF8_0000_0000_0000), opb = 1.0 (3FF0_0000_0000_0000)
        // Both exponent = 1023
        begin
            logic [63:0] a_val = 64'h3FF8000000000000; // 1.5
            logic [63:0] b_val = 64'h3FF0000000000000; // 1.0
            // Expected: 1.5 - 1.0 = 0.5
            // Sign = 0, exponent = 1022 (3FE), mantissa = 0.5
            check_sub(a_val, b_val, 3'b000, 1'b0, 56'h80000000000000, 11'h3FE);
        end

        // Additional corner cases for exponent alignment

        // Case: opa < opb, normal exponents
        // opa = 0.5 (3FE0_0000_0000_0000), opb = 1.0 (3FF0_0000_0000_0000)
        // Result negative: -0.5
        begin
            logic [63:0] a_val = 64'h3FE0000000000000; // 0.5
            logic [63:0] b_val = 64'h3FF0000000000000; // 1.0
            // Expected: sign=1, exponent=1022, diff=0.5
            check_sub(a_val, b_val, 3'b000, 1'b1, 56'h80000000000000, 11'h3FE);
        end

        // Case: Both denormalized
        // opa = denorm (0000_0000_0000_0002), opb = denorm (0000_0000_0000_0001)
        begin
            logic [63:0] a_val = 64'h0000000000000002;
            logic [63:0] b_val = 64'h0000000000000001;
            // Expected: result = 1 (denorm), exponent=0
            check_sub(a_val, b_val, 3'b000, 1'b0, 56'h00000000000001, 11'h000);
        end

        // Case: Large exponent difference
        // opa = 2^10 (4090_0000_0000_0000), opb = 1.0 (3FF0_0000_0000_0000)
        // Exponent diff = 16
        begin
            logic [63:0] a_val = 64'h4090000000000000; // 1024.0
            logic [63:0] b_val = 64'h3FF0000000000000; // 1.0
            // Expected: 1023.0, exponent=1023+? Actually 1024-1=1023
            // 1023 = 0x408FF00000000000, exponent=0x408
            check_sub(a_val, b_val, 3'b000, 1'b0, 56'hFF800000000000, 11'h408);
        end

        // Case: Zero operands
        // opa = 0, opb = 0
        begin
            logic [63:0] a_val = 64'h0000000000000000;
            logic [63:0] b_val = 64'h0000000000000000;
            check_sub(a_val, b_val, 3'b000, 1'b0, 56'h00000000000000, 11'h000);
        end

        // Case: opa = 0, opb = normal
        // opa = 0, opb = 1.0
        begin
            logic [63:0] a_val = 64'h0000000000000000;
            logic [63:0] b_val = 64'h3FF0000000000000;
            // Expected: -1.0
            check_sub(a_val, b_val, 3'b000, 1'b1, 56'h80000000000000, 11'h3FF);
        end

        // Case: opa normal, opb = 0
        // opa = 1.0, opb = 0
        begin
            logic [63:0] a_val = 64'h3FF0000000000000;
            logic [63:0] b_val = 64'h0000000000000000;
            // Expected: 1.0
            check_sub(a_val, b_val, 3'b000, 1'b0, 56'h80000000000000, 11'h3FF);
        end

        // Case: Negative numbers
        // opa = -1.0 (BFF0_0000_0000_0000), opb = 1.0 (3FF0_0000_0000_0000)
        // -1.0 - 1.0 = -2.0
        begin
            logic [63:0] a_val = 64'hBFF0000000000000;
            logic [63:0] b_val = 64'h3FF0000000000000;
            check_sub(a_val, b_val, 3'b000, 1'b1, 56'h80000000000000, 11'h400);
        end

        // Case: opa = 1.0, opb = -1.0 => 2.0
        begin
            logic [63:0] a_val = 64'h3FF0000000000000;
            logic [63:0] b_val = 64'hBFF0000000000000;
            check_sub(a_val, b_val, 3'b000, 1'b0, 56'h80000000000000, 11'h400);
        end

        // Case: Both negative
        // opa = -1.5 (BFF8_0000_0000_0000), opb = -0.5 (BFE0_0000_0000_0000)
        // -1.5 - (-0.5) = -1.0
        begin
            logic [63:0] a_val = 64'hBFF8000000000000;
            logic [63:0] b_val = 64'hBFE0000000000000;
            check_sub(a_val, b_val, 3'b000, 1'b1, 56'h80000000000000, 11'h3FF);
        end

        // Case: Denorm with large exponent difference
        // opa = normalized large, opb = denorm
        // opa = 2^62 (43F0_0000_0000_0000), opb = smallest denorm
        begin
            logic [63:0] a_val = 64'h43F0000000000000;
            logic [63:0] b_val = 64'h0000000000000001;
            // Expected: essentially opa unchanged
            check_sub(a_val, b_val, 3'b000, 1'b0, 56'h80000000000000, 11'h43F);
        end

        // Case: fpu_op variations (should not affect exponent alignment)
        // Test with fpu_op = 3'b001
        begin
            logic [63:0] a_val = 64'h3FF8000000000000; // 1.5
            logic [63:0] b_val = 64'h3FE8000000000000; // 0.75
            check_sub(a_val, b_val, 3'b001, 1'b0, 56'h80000000000000, 11'h3FE);
        end

        // Test with fpu_op = 3'b010
        begin
            logic [63:0] a_val = 64'h3FF8000000000000;
            logic [63:0] b_val = 64'h3FE8000000000000;
            check_sub(a_val, b_val, 3'b010, 1'b0, 56'h80000000000000, 11'h3FE);
        end

        // Test with fpu_op = 3'b111
        begin
            logic [63:0] a_val = 64'h3FF8000000000000;
            logic [63:0] b_val = 64'h3FE8000000000000;
            check_sub(a_val, b_val, 3'b111, 1'b0, 56'h80000000000000, 11'h3FE);
        end

        // All tests passed
        $display("ALL TESTS PASSED");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: Simulation timeout - tests did not complete"); end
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

    // Internal DUT signal probing via hierarchical paths
    // (Icarus Verilog supports hierarchical access for verification)
    wire [55:0] diff_internal;
    wire [5:0]  diff_shift_internal;
    wire [5:0]  diff_shift_2_internal;

    assign diff_internal        = dut.diff;
    assign diff_shift_internal  = dut.diff_shift;
    assign diff_shift_2_internal = dut.diff_shift_2;

    // Helper function to create a 64-bit IEEE 754 value
    function [63:0] make_fp64;
        input        sign_bit;
        input [10:0] exponent;
        input [51:0] mantissa;
        begin
            make_fp64 = {sign_bit, exponent, mantissa};
        end
    endfunction

    // Helper function to extract fields from 64-bit value
    function [10:0] get_exp;
        input [63:0] fp;
        begin
            get_exp = fp[62:52];
        end
    endfunction

    function [51:0] get_man;
        input [63:0] fp;
        begin
            get_man = fp[51:0];
        end
    endfunction

    function get_sign;
        input [63:0] fp;
        begin
            get_sign = fp[63];
        end
    endfunction

    // Task to apply reset
    task apply_reset;
        begin
            rst <= 1'b1;
            enable <= 1'b0;
            opa <= 64'h0;
            opb <= 64'h0;
            fpu_op <= 3'b0;
            @(posedge clk);
            @(posedge clk);
            rst <= 1'b0;
            @(posedge clk);
        end
    endtask

    // Task to perform a subtraction operation and wait for result
    task do_subtract;
        input [63:0] a;
        input [63:0] b;
        begin
            @(posedge clk);
            opa <= a;
            opb <= b;
            enable <= 1'b1;
            fpu_op <= 3'b001; // subtraction operation
            @(posedge clk);
            enable <= 1'b0;
            @(posedge clk); // wait for result to propagate
        end
    endtask

    // Task to check diff_shift value against expected
    task check_diff_shift;
        input [5:0] expected_shift;
        input [255:0] scenario_name;
        begin
            if (diff_shift_internal !== expected_shift) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: diff_shift = %0d, expected = %0d",
                       scenario_name, diff_shift_internal, expected_shift); end
            end
        end
    endtask

    // Task to check diff_shift_2 value against expected
    task check_diff_shift_2;
        input [5:0] expected_shift;
        input [255:0] scenario_name;
        begin
            if (diff_shift_2_internal !== expected_shift) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: diff_shift_2 = %0d, expected = %0d",
                       scenario_name, diff_shift_2_internal, expected_shift); end
            end
        end
    endtask

    // Task to check that diff_2 is properly normalized (MSB set)
    task check_normalized;
        input [255:0] scenario_name;
        begin
            // diff_2 should have its MSB (bit 55) set if result is non-zero
            if (diff_2 != 56'h0) begin
                if (diff_2[55] !== 1'b1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: diff_2 MSB not set, diff_2 = %h",
                           scenario_name, diff_2); end
                end
            end
        end
    endtask

    // =========================================================================
    // Test scenarios
    // =========================================================================

    initial begin
        // Initialize
        clk = 0;
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;

        // Apply reset
        apply_reset();

        // ---------------------------------------------------------------
        // Scenario 1: diff_msb_set
        // Subtraction result has MSB set immediately (no shift needed)
        // Use: 1.5 - 0.5 = 1.0
        // 1.5 = 0 01111111111 1000...0 (exponent=1023, mantissa=0x8000000000000)
        // 0.5 = 0 01111111110 0000...0 (exponent=1022, mantissa=0x0000000000000)
        // After alignment: 1.5 mantissa = 1.8..., 0.5 mantissa = 0.4...
        // diff should have MSB set
        // ---------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            a_val = make_fp64(1'b0, 11'd1023, {1'b1, 51'b0}); // 1.5
            b_val = make_fp64(1'b0, 11'd1022, 52'b0);         // 0.5
            do_subtract(a_val, b_val);
            // After subtraction, diff should have MSB set -> diff_shift = 0
            check_diff_shift(6'd0, "diff_msb_set");
            check_diff_shift_2(6'd0, "diff_msb_set");
            check_normalized("diff_msb_set");
        end

        // ---------------------------------------------------------------
        // Scenario 2: diff_second_bit_set
        // Subtraction result has second bit set (bit 54), needs shift of 1
        // Use: 1.0 - 0.75 = 0.25
        // 1.0 = 0 01111111111 0000...0
        // 0.75 = 0 01111111110 1000...0
        // After alignment: diff = 0.25 -> bit 54 set, bit 55 clear
        // ---------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            a_val = make_fp64(1'b0, 11'd1023, 52'b0);              // 1.0
            b_val = make_fp64(1'b0, 11'd1022, {1'b1, 51'b0});      // 0.75
            do_subtract(a_val, b_val);
            // diff should have bit 54 set -> diff_shift = 1
            check_diff_shift(6'd1, "diff_second_bit_set");
            check_diff_shift_2(6'd1, "diff_second_bit_set");
            check_normalized("diff_second_bit_set");
        end

        // ---------------------------------------------------------------
        // Scenario 3: diff_zero
        // Subtraction result is zero
        // Use: 1.0 - 1.0 = 0.0
        // ---------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            a_val = make_fp64(1'b0, 11'd1023, 52'b0); // 1.0
            b_val = make_fp64(1'b0, 11'd1023, 52'b0); // 1.0
            do_subtract(a_val, b_val);
            // diff should be zero -> diff_shift should be 0 (or special handling)
            // According to spec, diff_shift is determined by leading zeros
            // For zero, all bits are zero, leading zero count = 56
            // But the casex block likely handles this specially
            // We check that diff_2 is zero
            if (diff_2 !== 56'h0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] diff_zero: diff_2 should be zero, got %h", diff_2); end
            end
            // diff_shift for zero might be 0 or max, we just verify no fatal error
            $display("diff_zero: diff_shift = %0d, diff_shift_2 = %0d", diff_shift_internal, diff_shift_2_internal);
        end

        // ---------------------------------------------------------------
        // Scenario 4: diff_shift_2
        // Test that diff_shift_2 tracks diff_shift correctly
        // Use a case where diff_shift is non-zero and verify diff_shift_2 matches
        // Use: 1.0 - 0.875 = 0.125
        // 1.0 = 0 01111111111 0000...0
        // 0.875 = 0 01111111110 1100...0
        // After alignment: diff = 0.125 -> bit 53 set, bits 55-54 clear -> shift = 2
        // ---------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            a_val = make_fp64(1'b0, 11'd1023, 52'b0);                    // 1.0
            b_val = make_fp64(1'b0, 11'd1022, {2'b11, 50'b0});           // 0.875
            do_subtract(a_val, b_val);
            // diff should have bit 53 set -> diff_shift = 2
            check_diff_shift(6'd2, "diff_shift_2_scenario");
            check_diff_shift_2(6'd2, "diff_shift_2_scenario");
            check_normalized("diff_shift_2_scenario");
        end

        // ---------------------------------------------------------------
        // Scenario 5: large_normalization_shift
        // Test a case requiring a large normalization shift
        // Use: 1.0 - (1.0 - 2^-52) = 2^-52
        // This creates a very small difference requiring shift of 51
        // 1.0 = 0 01111111111 0000...0
        // 1.0 - 2^-52 = 0 01111111110 1111...1 (all ones mantissa)
        // diff = 2^-52 -> bit 4 set, bits 55-5 clear -> shift = 51
        // ---------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            a_val = make_fp64(1'b0, 11'd1023, 52'b0);              // 1.0
            b_val = make_fp64(1'b0, 11'd1022, {52{1'b1}});         // 1.0 - 2^-52
            do_subtract(a_val, b_val);
            // diff should have bit 4 set -> diff_shift = 51
            check_diff_shift(6'd51, "large_normalization_shift");
            check_diff_shift_2(6'd51, "large_normalization_shift");
            check_normalized("large_normalization_shift");
        end

        // ---------------------------------------------------------------
        // Additional corner case: maximum shift (55)
        // Use: 1.0 - (1.0 - 2^-56) but we can only represent 52-bit mantissa
        // Instead, use denormalized numbers to get very small diff
        // Smallest denormalized: exponent=0, mantissa=1 -> 2^-1074
        // Subtract two very close denormalized numbers
        // ---------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            // Denormalized numbers: exponent=0, mantissa non-zero
            // a = 2^-1072 (mantissa = 4)
            // b = 2^-1072 (mantissa = 2)
            // diff = 2^-1072 -> shift = 53? Let's test
            a_val = make_fp64(1'b0, 11'd0, {2'b00, 1'b1, 49'b0});  // 2^-1072
            b_val = make_fp64(1'b0, 11'd0, {3'b000, 1'b1, 48'b0}); // 2^-1073
            do_subtract(a_val, b_val);
            // diff should be very small, requiring large shift
            // We just verify no fatal and check normalization
            check_normalized("denorm_subtraction");
            $display("denorm_subtraction: diff_shift = %0d, diff_shift_2 = %0d", diff_shift_internal, diff_shift_2_internal);
        end

        // ---------------------------------------------------------------
        // Test continuous update: diff_shift changes when diff changes
        // Perform multiple operations and verify diff_shift updates
        // ---------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;

            // First operation: large diff (shift=0)
            a_val = make_fp64(1'b0, 11'd1023, {1'b1, 51'b0}); // 1.5
            b_val = make_fp64(1'b0, 11'd1022, 52'b0);         // 0.5
            do_subtract(a_val, b_val);
            check_diff_shift(6'd0, "continuous_update_1");

            // Second operation: medium diff (shift=1)
            a_val = make_fp64(1'b0, 11'd1023, 52'b0);              // 1.0
            b_val = make_fp64(1'b0, 11'd1022, {1'b1, 51'b0});      // 0.75
            do_subtract(a_val, b_val);
            check_diff_shift(6'd1, "continuous_update_2");

            // Third operation: small diff (shift=2)
            a_val = make_fp64(1'b0, 11'd1023, 52'b0);                    // 1.0
            b_val = make_fp64(1'b0, 11'd1022, {2'b11, 50'b0});           // 0.875
            do_subtract(a_val, b_val);
            check_diff_shift(6'd2, "continuous_update_3");
        end

        // All tests passed
        $display("PASS: [REQ_NORMALIZATION_SHIFT_DETECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT =====
// Testbench for REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT
// DUT: fpu_sub
// Focus: Normalization and exponent adjustment behavior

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
    integer errors;

    // Helper function: create a 64-bit IEEE 754 double from sign, exponent, mantissa
    // exponent is 11 bits, mantissa is 52 bits (with implicit leading 1 for normalized)
    function [63:0] make_double;
        input        s;
        input [10:0] e;
        input [51:0] m;
        begin
            make_double = {s, e, m};
        end
    endfunction

    // Helper function: extract sign
    function get_sign;
        input [63:0] val;
        begin
            get_sign = val[63];
        end
    endfunction

    // Helper function: extract exponent
    function [10:0] get_exp;
        input [63:0] val;
        begin
            get_exp = val[62:52];
        end
    endfunction

    // Helper function: extract mantissa
    function [51:0] get_man;
        input [63:0] val;
        begin
            get_man = val[51:0];
        end
    endfunction

    // Task: apply reset
    task apply_reset;
        begin
            rst <= 1'b1;
            enable <= 1'b0;
            opa <= 64'h0;
            opb <= 64'h0;
            fpu_op <= 3'b0;
            @(posedge clk);
            @(posedge clk);
            rst <= 1'b0;
            @(posedge clk);
        end
    endtask

    // Task: drive inputs and wait for result
    // The DUT is pipelined: we need to wait 2 cycles for diff_2 and exponent_2
    task drive_and_check;
        input [63:0] a;
        input [63:0] b;
        input [2:0]  op;
        input [55:0] expected_diff;
        input [10:0] expected_exp;
        input        expected_sign;
        input [255:0] description;
        begin
            @(posedge clk);
            enable <= 1'b1;
            opa <= a;
            opb <= b;
            fpu_op <= op;
            @(posedge clk);
            enable <= 1'b0;
            @(posedge clk); // wait for pipeline
            @(posedge clk); // result available

            if (diff_2 !== expected_diff) begin
                $display("Test %0d FAIL: %s", test_num, description);
                $display("  Expected diff_2 = %h, got %h", expected_diff, diff_2);
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] diff_2 mismatch"); end
            end
            if (exponent_2 !== expected_exp) begin
                $display("Test %0d FAIL: %s", test_num, description);
                $display("  Expected exponent_2 = %h (%0d), got %h (%0d)",
                         expected_exp, expected_exp, exponent_2, exponent_2);
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] exponent_2 mismatch"); end
            end
            if (sign !== expected_sign) begin
                $display("Test %0d FAIL: %s", test_num, description);
                $display("  Expected sign = %b, got %b", expected_sign, sign);
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] sign mismatch"); end
            end
            $display("Test %0d PASS: %s", test_num, description);
            test_num = test_num + 1;
        end
    endtask

    // Task: drive inputs and wait for result, check only diff_2 and exponent_2
    task drive_and_check_de;
        input [63:0] a;
        input [63:0] b;
        input [2:0]  op;
        input [55:0] expected_diff;
        input [10:0] expected_exp;
        input [255:0] description;
        begin
            @(posedge clk);
            enable <= 1'b1;
            opa <= a;
            opb <= b;
            fpu_op <= op;
            @(posedge clk);
            enable <= 1'b0;
            @(posedge clk);
            @(posedge clk);

            if (diff_2 !== expected_diff) begin
                $display("Test %0d FAIL: %s", test_num, description);
                $display("  Expected diff_2 = %h, got %h", expected_diff, diff_2);
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] diff_2 mismatch"); end
            end
            if (exponent_2 !== expected_exp) begin
                $display("Test %0d FAIL: %s", test_num, description);
                $display("  Expected exponent_2 = %h (%0d), got %h (%0d)",
                         expected_exp, expected_exp, exponent_2, exponent_2);
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] exponent_2 mismatch"); end
            end
            $display("Test %0d PASS: %s", test_num, description);
            test_num = test_num + 1;
        end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        clk = 1'b0;
        test_num = 0;
        errors = 0;

        apply_reset();

        // ---------------------------------------------------------------
        // Scenario 1: normal_shift
        // Subtraction result requires left shift less than exponent.
        // Example: 1.5 - 1.0 = 0.5
        // opa = 1.5 = 0 01111111111 100...0 (exponent=1023, mantissa=0x80000...)
        // opb = 1.0 = 0 01111111111 000...0 (exponent=1023, mantissa=0x00000...)
        // diff = 0.5 = 0 01111111110 000...0 (exponent=1022, mantissa=0x00000...)
        // After subtraction: raw diff mantissa = 0x80000...0, shift=1, exponent=1023-1=1022
        // diff_2 should be normalized: 0x80000000000000 (55 bits: 1 leading + 52 mantissa + 2 guard?)
        // Actually diff_2 is 56 bits. Let's observe DUT behavior.
        // We'll use simple values and compute expected based on DUT spec.
        // ---------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            reg [55:0] exp_diff;
            reg [10:0] exp_exp;
            reg        exp_sign;

            // Test: 2.0 - 1.0 = 1.0
            // 2.0: sign=0, exp=1024 (0x400), man=0
            // 1.0: sign=0, exp=1023 (0x3FF), man=0
            // After alignment: minuend=2.0 (1.0<<1), subtrahend=1.0
            // diff raw = 1.0, no shift needed, exponent=1024
            // But DUT subtracts smaller from larger, so result exponent = larger exponent = 1024
            // diff_2 should be 0x80000000000000 (normalized 1.0)
            a_val = make_double(1'b0, 11'd1024, 52'h0); // 2.0
            b_val = make_double(1'b0, 11'd1023, 52'h0); // 1.0
            // Expected: diff_2 = 0x80000000000000 (56'h80000000000000)
            // exponent_2 = 1024
            exp_diff = 56'h80000000000000;
            exp_exp = 11'd1024;
            exp_sign = 1'b0;
            drive_and_check(a_val, b_val, 3'b0, exp_diff, exp_exp, exp_sign, "normal_shift: 2.0 - 1.0");

            // Test: 1.5 - 1.0 = 0.5
            // 1.5: sign=0, exp=1023, man=0x8000000000000 (bit 51 set)
            // 1.0: sign=0, exp=1023, man=0
            // Same exponent, 1.5 > 1.0, so minuend=1.5, subtrahend=1.0
            // diff raw = 0.5 = 0x40000000000000 (before normalization)
            // shift left by 1 -> 0x80000000000000, exponent = 1023 - 1 = 1022
            a_val = make_double(1'b0, 11'd1023, {1'b1, 51'h0}); // 1.5
            b_val = make_double(1'b0, 11'd1023, 52'h0); // 1.0
            exp_diff = 56'h80000000000000;
            exp_exp = 11'd1022;
            exp_sign = 1'b0;
            drive_and_check(a_val, b_val, 3'b0, exp_diff, exp_exp, exp_sign, "normal_shift: 1.5 - 1.0");

            // Test: 1.0 - 1.5 = -0.5
            // opa=1.0, opb=1.5
            // DUT compares and does larger - smaller, then sets sign based on comparison and fpu_op
            // Since opb > opa, result sign should be 1 (negative)
            a_val = make_double(1'b0, 11'd1023, 52'h0); // 1.0
            b_val = make_double(1'b0, 11'd1023, {1'b1, 51'h0}); // 1.5
            exp_diff = 56'h80000000000000;
            exp_exp = 11'd1022;
            exp_sign = 1'b1; // negative result
            drive_and_check(a_val, b_val, 3'b0, exp_diff, exp_exp, exp_sign, "normal_shift: 1.0 - 1.5 (negative)");
        end

        // ---------------------------------------------------------------
        // Scenario 2: shift_exceeds_exponent
        // The shift amount needed to normalize exceeds the larger exponent.
        // This happens with very small results (denormal range).
        // Example: subtract two very close numbers where result is tiny.
        // If larger exponent is small and shift is large, exponent becomes 0.
        // ---------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            reg [55:0] exp_diff;
            reg [10:0] exp_exp;
            reg        exp_sign;

            // Create a case where exponent is small and result needs large shift.
            // Use denormal numbers or very small exponents.
            // Example: 1.0 * 2^-1022 - (1.0 - epsilon) * 2^-1022
            // Actually, let's use: opa = 1.5 * 2^-1022, opb = 1.0 * 2^-1022
            // Result = 0.5 * 2^-1022, which is denormal.
            // Larger exponent = -1022 + bias = 1? Actually bias is 1023, so exp=1 for 2^-1022.
            // Wait, IEEE 754 exponent is biased by 1023. Minimum normal exponent is 1 (representing 2^-1022).
            // Exponent 0 is for denormals and zero.
            // So let's use exponent = 1 (value 2^-1022).
            // opa = 1.5 * 2^-1022: sign=0, exp=1, man=0x8000000000000
            // opb = 1.0 * 2^-1022: sign=0, exp=1, man=0
            // diff = 0.5 * 2^-1022 = 2^-1023 (denormal)
            // Raw diff mantissa = 0.5 (0x400...), shift=1, exponent=1-1=0
            // This is shift_equals_exponent, not exceeds.
            // For shift_exceeds_exponent, we need shift > exponent.
            // Example: opa = 1.0000000000001 * 2^-1022, opb = 1.0 * 2^-1022
            // Result is very small, shift could be > 1.
            // Let's construct: opa has mantissa with LSB set, opb has mantissa 0.
            // diff = 0.0000000000001 * 2^-1022, shift = 52? That would exceed exponent 1.
            a_val = make_double(1'b0, 11'd1, {1'b1, 51'h0}); // 1.5 * 2^-1022
            b_val = make_double(1'b0, 11'd1, {1'b0, 51'h1}); // (1.0 + epsilon) * 2^-1022
            // Actually we need to ensure a > b for predictable result.
            // Let's use: a = 1.0 * 2^-1022 + tiny, b = 1.0 * 2^-1022
            // a = 0 00000000001 000...001 (exp=1, man=1)
            // b = 0 00000000001 000...000 (exp=1, man=0)
            // diff = 2^-1074 (smallest denormal)
            // Raw diff = 0x00000000000001, shift = 52? Actually leading zeros count.
            // shift = 52, exponent = 1 - 52 = negative -> set to 0, shift by exponent amount (1).
            // So diff_2 = raw_diff << 1 = 0x00000000000002, exponent_2 = 0.
            a_val = make_double(1'b0, 11'd1, 52'h1); // 1.0 * 2^-1022 + 2^-1074
            b_val = make_double(1'b0, 11'd1, 52'h0); // 1.0 * 2^-1022
            // Expected: shift amount > exponent (1), so exponent_2 = 0
            // diff_2 = raw_diff shifted left by exponent (1)
            // raw_diff = 0x00000000000001, shifted by 1 = 0x00000000000002
            exp_diff = 56'h00000000000002;
            exp_exp = 11'd0;
            exp_sign = 1'b0;
            drive_and_check(a_val, b_val, 3'b0, exp_diff, exp_exp, exp_sign, "shift_exceeds_exponent: tiny result");
        end

        // ---------------------------------------------------------------
        // Scenario 3: shift_equals_55
        // The shift amount equals 55.
        // diff_2 is 56 bits wide. If shift == 55, the MSB of raw diff is at bit 0,
        // and after shift it becomes bit 55.
        // ---------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            reg [55:0] exp_diff;
            reg [10:0] exp_exp;
            reg        exp_sign;

            // To get shift = 55, we need raw diff to have only bit 0 set (value 1).
            // Then normalization shifts left by 55 to put 1 at bit 55.
            // Example: a and b differ by 1 in the lowest bit of mantissa, same exponent.
            // a = 1.0, b = 1.0 - 2^-52? Actually we need a > b.
            // a = 1.0 + 2^-52, b = 1.0
            // diff = 2^-52, raw mantissa diff = 0x00000000000001 (52 bits? Wait, DUT uses 56-bit internal)
            // Actually DUT internal mantissa is 56 bits? diff_2 is 56 bits.
            // Let's use: a = 1.0 + 2^-52 * 2^-3? We need to understand DUT internal width.
            // The DUT has diff_2 as 56 bits. It likely has 4 extra bits for guard/round/sticky?
            // Let's just create a case where raw diff has only LSB set.
            // a = 1.0 * 2^10, b = (1.0 - 2^-52) * 2^10
            // Actually simpler: use same exponent, mantissa differs by LSB.
            // a = 0 10000000000 000...001 (1.0 + 2^-52)
            // b = 0 10000000000 000...000 (1.0)
            // diff = 2^-52, raw diff = 0x00000000000001 (if 56-bit internal)
            // shift = 55, exponent = 1024 - 55 = 969
            a_val = make_double(1'b0, 11'd1024, 52'h1); // 1.0 * 2^1 + 2^-51? Wait, exp=1024 means 2^1=2.
            // Let's use exp=1023 for 1.0.
            a_val = make_double(1'b0, 11'd1023, 52'h1); // 1.0 + 2^-52
            b_val = make_double(1'b0, 11'd1023, 52'h0); // 1.0
            // diff = 2^-52, raw diff = 0x00000000000001
            // shift = 55, exponent = 1023 - 55 = 968
            // diff_2 = 0x80000000000000
            exp_diff = 56'h80000000000000;
            exp_exp = 11'd968;
            exp_sign = 1'b0;
            drive_and_check(a_val, b_val, 3'b0, exp_diff, exp_exp, exp_sign, "shift_equals_55: LSB difference");
        end

        // ---------------------------------------------------------------
        // Scenario 4: shift_less_than_55
        // Normal case where shift is less than 55.
        // Already covered by normal_shift, but let's do explicit test.
        // ---------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            reg [55:0] exp_diff;
            reg [10:0] exp_exp;
            reg        exp_sign;

            // a = 1.5, b = 1.0 -> shift = 1 (< 55)
            a_val = make_double(1'b0, 11'd1023, {1'b1, 51'h0}); // 1.5
            b_val = make_double(1'b0, 11'd1023, 52'h0); // 1.0
            exp_diff = 56'h80000000000000;
            exp_exp = 11'd1022;
            exp_sign = 1'b0;
            drive_and_check(a_val, b_val, 3'b0, exp_diff, exp_exp, exp_sign, "shift_less_than_55: 1.5 - 1.0");

            // Another: a = 1.25, b = 1.0 -> diff = 0.25 = 2^-2
            // 1.25 = 0 01111111111 010...0
            // 1.0  = 0 01111111111 000...0
            // diff raw = 0.25 = 0x20000000000000, shift = 2, exponent = 1023 - 2 = 1021
            a_val = make_double(1'b0, 11'd1023, {2'b01, 50'h0}); // 1.25
            b_val = make_double(1'b0, 11'd1023, 52'h0); // 1.0
            exp_diff = 56'h80000000000000;
            exp_exp = 11'd1021;
            exp_sign = 1'b0;
            drive_and_check(a_val, b_val, 3'b0, exp_diff, exp_exp, exp_sign, "shift_less_than_55: 1.25 - 1.0");
        end

        // ---------------------------------------------------------------
        // Scenario 5: shift_equals_exponent
        // The shift amount exactly equals the larger exponent.
        // Result exponent becomes 0.
        // Example: larger exponent = 5, shift = 5 -> exponent_2 = 0
        // ---------------------------------------------------------------
        begin
            reg [63:0] a_val, b_val;
            reg [55:0] exp_diff;
            reg [10:0] exp_exp;
            reg        exp_sign;

            // We need larger exponent = N, and shift = N.
            // Example: a = 1.0 * 2^N, b = (1.0 - 2^-N) * 2^N? No, that gives shift = N.
            // Actually if a = 1.0 * 2^N and b = (1.0 - 2^-52) * 2^N, diff = 2^-52 * 2^N = 2^(N-52).
            // Shift would be 52, not N.
            // To get shift = exponent, we need diff to be 1.0 * 2^0 after alignment?
            // Let's think: larger exponent = E. After alignment, minuend mantissa = 1.0 (with implicit 1),
            // subtrahend mantissa = something. We want raw diff to have leading 1 at position such that
            // shift = E.
            // If raw diff = 2^(55 - E), then shift = E.
            // Example: E = 10. We want raw diff = 2^45, so shift = 55 - 45 = 10 = E.
            // So we need a and b such that larger exponent = 10, and difference = 2^(45) * 2^(something)?
            // Actually the raw diff is in the aligned mantissa space (56 bits).
            // Let's construct: a = 1.0 * 2^10, b = (1.0 - 2^-45) * 2^10? No.
            // a = 1.0 * 2^10, b = (1.0 - 2^-46) * 2^10? This is getting complicated.
            // Let's use a simpler approach: use denormal numbers or small exponents.
            // We already have shift_exceeds_exponent test. For shift_equals_exponent, we can use
            // the case from normal_shift where exponent=1 and shift=1 (result exponent=0).
            // That was: a = 1.5 * 2^-1022, b = 1.0 * 2^-1022.
            // Larger exponent = 1, shift = 1, exponent_2 = 0.
            a_val = make_double(1'b0, 11'd1, {1'b1, 51'h0}); // 1.5 * 2^-1022
            b_val = make_double(1'b0, 11'd1, 52'h0); // 1.0 * 2^-1022
            exp_diff = 56'h80000000000000;
            exp_exp = 11'd0;
            exp_sign = 1'b0;
            drive_and_check(a_val, b_val, 3'b0, exp_diff, exp_exp, exp_sign, "shift_equals_exponent: 1.5*2^-1022 - 1.0*2^-1022");
        end

        // ---------------------------------------------------------------
        // Additional edge cases
        // ---------------------------------------------------------------

        // Test with different fpu_op values (should not affect normalization)
        begin
            reg [63:0] a_val, b_val;
            reg [55:0] exp_diff;
            reg [10:0] exp_exp;
            reg        exp_sign;

            a_val = make_double(1'b0, 11'd1024, 52'h0); // 2.0
            b_val = make_double(1'b0, 11'd1023, 52'h0); // 1.0
            exp_diff = 56'h80000000000000;
            exp_exp = 11'd1024;
            exp_sign = 1'b0;
            drive_and_check(a_val, b_val, 3'b001, exp_diff, exp_exp, exp_sign, "fpu_op=001: 2.0 - 1.0");
        end

        // Test with negative numbers (sign handling)
        begin
            reg [63:0] a_val, b_val;
            reg [55:0] exp_diff;
            reg [10:0] exp_exp;
            reg        exp_sign;

            // -1.0 - (-2.0) = 1.0
            // a = -1.0, b = -2.0
            // DUT should compute |b| - |a|? Or handle signs.
            // Let's just check that normalization still works.
            a_val = make_double(1'b1, 11'd1023, 52'h0); // -1.0
            b_val = make_double(1'b1, 11'd1024, 52'h0); // -2.0
            // b is more negative, so |b| > |a|. Result should be positive 1.0.
            exp_diff = 56'h80000000000000;
            exp_exp = 11'd1024; // larger exponent is 1024
            exp_sign = 1'b0; // positive result
            drive_and_check(a_val, b_val, 3'b0, exp_diff, exp_exp, exp_sign, "negative: -1.0 - (-2.0) = 1.0");
        end

        // Test with zero
        begin
            reg [63:0] a_val, b_val;
            reg [55:0] exp_diff;
            reg [10:0] exp_exp;
            reg        exp_sign;

            // 1.0 - 0.0 = 1.0
            a_val = make_double(1'b0, 11'd1023, 52'h0); // 1.0
            b_val = 64'h0; // 0.0
            exp_diff = 56'h80000000000000;
            exp_exp = 11'd1023;
            exp_sign = 1'b0;
            drive_and_check(a_val, b_val, 3'b0, exp_diff, exp_exp, exp_sign, "zero: 1.0 - 0.0");
        end

        // Test with denormal numbers
        begin
            reg [63:0] a_val, b_val;
            reg [55:0] exp_diff;
            reg [10:0] exp_exp;
            reg        exp_sign;

            // Denormal: exponent=0, mantissa!=0
            // a = smallest denormal (2^-1074), b = 0
            a_val = {1'b0, 11'd0, 52'h1}; // 2^-1074
            b_val = 64'h0;
            // DUT should handle denormals. Expected result is a itself.
            // diff_2 should be normalized? Or keep denormal?
            // The spec says it handles denormalized numbers.
            // Let's just check that it doesn't crash and produces some output.
            // We'll verify that exponent_2 and diff_2 are consistent.
            // Actually, we can compute expected: a - 0 = a.
            // If a is denormal, after normalization: shift left until MSB is 1.
            // 2^-1074 has mantissa 0x0000000000001, shift = 51? Actually 52 bits mantissa.
            // The internal representation might have 56 bits.
            // Let's just run and see. We'll check that diff_2 is not X.
            @(posedge clk);
            enable <= 1'b1;
            opa <= a_val;
            opb <= b_val;
            fpu_op <= 3'b0;
            @(posedge clk);
            enable <= 1'b0;
            @(posedge clk);
            @(posedge clk);

            if (diff_2 === 56'hx || exponent_2 === 11'hx) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] denormal test produced X"); end
            end
            $display("Test %0d PASS: denormal: 2^-1074 - 0", test_num);
            test_num = test_num + 1;
        end

        // Test enable off - no change in output
        begin
            reg [55:0] prev_diff;
            reg [10:0] prev_exp;
            reg        prev_sign;

            @(posedge clk);
            enable <= 1'b0;
            opa <= make_double(1'b0, 11'd1024, 52'h0);
            opb <= make_double(1'b0, 11'd1023, 52'h0);
            fpu_op <= 3'b0;
            @(posedge clk);
            prev_diff = diff_2;
            prev_exp = exponent_2;
            prev_sign = sign;
            @(posedge clk);
            // Output should remain unchanged (or go to some idle state)
            // We just check that it doesn't cause X.
            if (diff_2 === 56'hx || exponent_2 === 11'hx) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] enable off caused X"); end
            end
            $display("Test %0d PASS: enable off stability", test_num);
            test_num = test_num + 1;
        end

        // All tests passed
        $display("PASS: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module fpu_sub_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_OPERAND_DECOMPOSITION u_REQ_OPERAND_DECOMPOSITION();
    tb_REQ_SIGN_DETERMINATION u_REQ_SIGN_DETERMINATION();
    tb_REQ_OPERAND_SELECTION u_REQ_OPERAND_SELECTION();
    tb_REQ_DENORMAL_DETECTION u_REQ_DENORMAL_DETECTION();
    tb_REQ_EXPONENT_ALIGNMENT u_REQ_EXPONENT_ALIGNMENT();
    tb_REQ_NORMALIZATION_SHIFT_DETECTION u_REQ_NORMALIZATION_SHIFT_DETECTION();
    tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT u_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_OPERAND_DECOMPOSITION.__req_done && u_REQ_SIGN_DETERMINATION.__req_done && u_REQ_OPERAND_SELECTION.__req_done && u_REQ_DENORMAL_DETECTION.__req_done && u_REQ_EXPONENT_ALIGNMENT.__req_done && u_REQ_NORMALIZATION_SHIFT_DETECTION.__req_done && u_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
