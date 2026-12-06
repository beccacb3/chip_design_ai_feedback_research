module tb_REQ_OPERAND_DECOMPOSITION;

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
        rst    = 1'b1;
        enable = 1'b0;
        opa    = 64'h0;
        opb    = 64'h0;
        fpu_op = 3'b0;
        @(posedge clk);
        rst    = 1'b0;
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

        // Wait a small delta to allow DUT internal registers to settle
        // after the clock edge that sampled the inputs.
        #1;

        exp_a_expected = get_exponent(expected_opa);
        exp_b_expected = get_exponent(expected_opb);
        man_a_expected = get_mantissa(expected_opa);
        man_b_expected = get_mantissa(expected_opb);

        // Check exponent_a
        if (dut.exponent_a !== exp_a_expected) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: exponent_a mismatch. Expected %h, got %h",
                   scenario, exp_a_expected, dut.exponent_a);
        end

        // Check exponent_b
        if (dut.exponent_b !== exp_b_expected) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: exponent_b mismatch. Expected %h, got %h",
                   scenario, exp_b_expected, dut.exponent_b);
        end

        // Check mantissa_a
        if (dut.mantissa_a !== man_a_expected) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: mantissa_a mismatch. Expected %h, got %h",
                   scenario, man_a_expected, dut.mantissa_a);
        end

        // Check mantissa_b
        if (dut.mantissa_b !== man_b_expected) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: mantissa_b mismatch. Expected %h, got %h",
                   scenario, man_b_expected, dut.mantissa_b);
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
        $finish;
    end

endmodule
