`timescale 1ns / 1ps

module tb_REQ_OPERAND_DECOMPOSITION;

    // DUT signals
    reg         clk;
    reg         rst;
    reg         enable;
    reg         fpu_op;
    reg  [1:0]  rmode;
    reg  [63:0] opa;
    reg  [63:0] opb;
    wire [63:0] out;
    wire        ready;

    // DUT instantiation
    fpu_addsub dut (
        .clk    (clk),
        .rst    (rst),
        .enable (enable),
        .fpu_op (fpu_op),
        .rmode  (rmode),
        .opa    (opa),
        .opb    (opb),
        .out    (out),
        .ready  (ready)
    );

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // Helper function: build a 64-bit double from sign, exponent, mantissa
    function automatic [63:0] make_double(input logic sign, input logic [10:0] exp, input logic [51:0] mant);
        make_double = {sign, exp, mant};
    endfunction

    // Helper function: extract sign bit
    function automatic logic get_sign(input [63:0] val);
        get_sign = val[63];
    endfunction

    // Helper function: extract exponent
    function automatic [10:0] get_exp(input [63:0] val);
        get_exp = val[62:52];
    endfunction

    // Helper function: extract mantissa
    function automatic [51:0] get_mant(input [63:0] val);
        get_mant = val[51:0];
    endfunction

    // Task: apply reset and wait for clean state
    task automatic apply_reset();
        rst    <= 1'b1;
        enable <= 1'b0;
        fpu_op <= 1'b0;
        rmode  <= 2'b00;
        opa    <= 64'h0;
        opb    <= 64'h0;
        repeat(4) @(posedge clk);
        rst    <= 1'b0;
        repeat(2) @(posedge clk);
    endtask

    // Task: drive a new operation and wait for ready with timeout
    // Holds enable high for one full clock cycle to ensure DUT latches inputs
    task automatic drive_and_wait(
        input logic        op_in,
        input logic [1:0]  rm_in,
        input logic [63:0] a_in,
        input logic [63:0] b_in
    );
        integer timeout;
        // Drive inputs at negedge to avoid races with posedge sampling
        @(negedge clk);
        enable <= 1'b1;
        fpu_op <= op_in;
        rmode  <= rm_in;
        opa    <= a_in;
        opb    <= b_in;

        // Hold through one full posedge
        @(posedge clk);
        // Deassert enable after the posedge, but keep other inputs stable
        // for at least one more cycle to prevent corruption of latched values
        @(negedge clk);
        enable <= 1'b0;

        // Keep inputs stable for one more cycle
        @(negedge clk);
        fpu_op <= 1'b0;
        rmode  <= 2'b00;
        opa    <= 64'h0;
        opb    <= 64'h0;

        // Wait for ready with timeout (5000 cycles max to accommodate deep pipelines)
        timeout = 0;
        while (ready !== 1'b1 && timeout < 5000) begin
            @(posedge clk);
            timeout = timeout + 1;
        end
        if (timeout >= 5000) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Timeout waiting for ready");
        end
        // Capture result on posedge where ready is high, then wait one more negedge for stability
        @(negedge clk);
    endtask

    // Task: check that the DUT output matches expected value
    task automatic check_result(
        input string        scenario,
        input logic [63:0]  expected,
        input logic [63:0]  actual
    );
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: Expected %h, got %h", scenario, expected, actual);
        end
    endtask

    // Task: verify that ready is asserted and output is not unknown
    task automatic check_ready_and_valid(
        input string scenario
    );
        if (ready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: ready not asserted", scenario);
        end
        if ($isunknown(out)) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: out contains X or Z", scenario);
        end
    endtask

    // =========================================================================
    // Test data definitions
    // =========================================================================

    // Some useful constants
    localparam logic [63:0] POS_ZERO      = 64'h0000_0000_0000_0000;
    localparam logic [63:0] NEG_ZERO      = 64'h8000_0000_0000_0000;
    localparam logic [63:0] POS_ONE       = 64'h3FF0_0000_0000_0000;
    localparam logic [63:0] NEG_ONE       = 64'hBFF0_0000_0000_0000;
    localparam logic [63:0] POS_TWO       = 64'h4000_0000_0000_0000;
    localparam logic [63:0] NEG_TWO       = 64'hC000_0000_0000_0000;
    localparam logic [63:0] POS_THREE     = 64'h4008_0000_0000_0000;
    localparam logic [63:0] NEG_THREE     = 64'hC008_0000_0000_0000;
    localparam logic [63:0] POS_HALF      = 64'h3FE0_0000_0000_0000;
    localparam logic [63:0] POS_ONE_HALF  = 64'h3FF8_0000_0000_0000;
    localparam logic [63:0] POS_FIVE      = 64'h4014_0000_0000_0000;
    localparam logic [63:0] POS_INF       = 64'h7FF0_0000_0000_0000;
    localparam logic [63:0] NEG_INF       = 64'hFFF0_0000_0000_0000;
    localparam logic [63:0] QNAN          = 64'h7FF8_0000_0000_0000;
    localparam logic [63:0] SNAN          = 64'h7FF0_0000_0000_0001;
    localparam logic [63:0] MAX_NORMAL    = 64'h7FEF_FFFF_FFFF_FFFF;
    localparam logic [63:0] MIN_NORMAL    = 64'h0010_0000_0000_0000;
    localparam logic [63:0] MAX_SUBNORMAL = 64'h000F_FFFF_FFFF_FFFF;
    localparam logic [63:0] MIN_SUBNORMAL = 64'h0000_0000_0000_0001;

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize
        clk    = 1'b0;
        rst    = 1'b1;
        enable = 1'b0;
        fpu_op = 1'b0;
        rmode  = 2'b00;
        opa    = 64'h0;
        opb    = 64'h0;

        // Apply reset
        apply_reset();

        // ---------------------------------------------------------------
        // Scenario: addition_mode
        // Test basic addition: 1.0 + 2.0 = 3.0
        // ---------------------------------------------------------------
        drive_and_wait(1'b0, 2'b00, POS_ONE, POS_TWO);
        check_ready_and_valid("addition_mode");
        check_result("addition_mode", POS_THREE, out);

        // ---------------------------------------------------------------
        // Scenario: subtraction_mode
        // Test basic subtraction: 2.0 - 1.0 = 1.0
        // ---------------------------------------------------------------
        drive_and_wait(1'b1, 2'b00, POS_TWO, POS_ONE);
        check_ready_and_valid("subtraction_mode");
        check_result("subtraction_mode", POS_ONE, out);

        // ---------------------------------------------------------------
        // Scenario: equal_exponents
        // 1.0 + 1.0 = 2.0 (both have exponent 0x3FF)
        // ---------------------------------------------------------------
        drive_and_wait(1'b0, 2'b00, POS_ONE, POS_ONE);
        check_ready_and_valid("equal_exponents");
        check_result("equal_exponents", POS_TWO, out);

        // ---------------------------------------------------------------
        // Scenario: different_exponents
        // 1.0 + 0.5 = 1.5
        // ---------------------------------------------------------------
        drive_and_wait(1'b0, 2'b00, POS_ONE, POS_HALF);
        check_ready_and_valid("different_exponents");
        check_result("different_exponents", POS_ONE_HALF, out);

        // ---------------------------------------------------------------
        // Scenario: zero_exponent_a
        // opa = +0 (exponent=0, mantissa=0), opb = 1.0
        // 0 + 1.0 = 1.0
        // ---------------------------------------------------------------
        drive_and_wait(1'b0, 2'b00, POS_ZERO, POS_ONE);
        check_ready_and_valid("zero_exponent_a");
        check_result("zero_exponent_a", POS_ONE, out);

        // ---------------------------------------------------------------
        // Scenario: zero_exponent_b
        // opa = 1.0, opb = +0
        // 1.0 + 0 = 1.0
        // ---------------------------------------------------------------
        drive_and_wait(1'b0, 2'b00, POS_ONE, POS_ZERO);
        check_ready_and_valid("zero_exponent_b");
        check_result("zero_exponent_b", POS_ONE, out);

        // ---------------------------------------------------------------
        // Scenario: max_exponent_a
        // opa = MAX_NORMAL, opb = +0
        // MAX_NORMAL + 0 = MAX_NORMAL
        // ---------------------------------------------------------------
        drive_and_wait(1'b0, 2'b00, MAX_NORMAL, POS_ZERO);
        check_ready_and_valid("max_exponent_a");
        check_result("max_exponent_a", MAX_NORMAL, out);

        // ---------------------------------------------------------------
        // Scenario: max_exponent_b
        // opa = +0, opb = MAX_NORMAL
        // ---------------------------------------------------------------
        drive_and_wait(1'b0, 2'b00, POS_ZERO, MAX_NORMAL);
        check_ready_and_valid("max_exponent_b");
        check_result("max_exponent_b", MAX_NORMAL, out);

        // ---------------------------------------------------------------
        // Scenario: opa_zero
        // opa = +0, opb = 2.0, subtraction: 0 - 2.0 = -2.0
        // ---------------------------------------------------------------
        drive_and_wait(1'b1, 2'b00, POS_ZERO, POS_TWO);
        check_ready_and_valid("opa_zero");
        check_result("opa_zero", NEG_TWO, out);

        // ---------------------------------------------------------------
        // Scenario: opa_subnormal
        // opa = MIN_SUBNORMAL (smallest positive subnormal), opb = 0
        // MIN_SUBNORMAL + 0 = MIN_SUBNORMAL
        // ---------------------------------------------------------------
        drive_and_wait(1'b0, 2'b00, MIN_SUBNORMAL, POS_ZERO);
        check_ready_and_valid("opa_subnormal");
        check_result("opa_subnormal", MIN_SUBNORMAL, out);

        // ---------------------------------------------------------------
        // Scenario: opa_normal
        // opa = 1.0 (normal), opb = 0
        // ---------------------------------------------------------------
        drive_and_wait(1'b0, 2'b00, POS_ONE, POS_ZERO);
        check_ready_and_valid("opa_normal");
        check_result("opa_normal", POS_ONE, out);

        // ---------------------------------------------------------------
        // Scenario: opb_zero
        // opa = 2.0, opb = +0, subtraction: 2.0 - 0 = 2.0
        // ---------------------------------------------------------------
        drive_and_wait(1'b1, 2'b00, POS_TWO, POS_ZERO);
        check_ready_and_valid("opb_zero");
        check_result("opb_zero", POS_TWO, out);

        // ---------------------------------------------------------------
        // Scenario: opb_subnormal
        // opa = 0, opb = MIN_SUBNORMAL
        // ---------------------------------------------------------------
        drive_and_wait(1'b0, 2'b00, POS_ZERO, MIN_SUBNORMAL);
        check_ready_and_valid("opb_subnormal");
        check_result("opb_subnormal", MIN_SUBNORMAL, out);

        // ---------------------------------------------------------------
        // Scenario: opb_normal
        // opa = 0, opb = 1.0
        // ---------------------------------------------------------------
        drive_and_wait(1'b0, 2'b00, POS_ZERO, POS_ONE);
        check_ready_and_valid("opb_normal");
        check_result("opb_normal", POS_ONE, out);

        // ---------------------------------------------------------------
        // Additional checks for operation mode propagation:
        // Verify that fpu_op is correctly used for subtraction
        // 5.0 - 3.0 = 2.0
        // ---------------------------------------------------------------
        drive_and_wait(1'b1, 2'b00, POS_FIVE, POS_THREE);
        check_ready_and_valid("fpu_op_subtraction");
        check_result("fpu_op_subtraction", POS_TWO, out);

        // ---------------------------------------------------------------
        // Verify rounding mode propagation:
        // Test round toward zero (rmode=2'b01)
        // 1.0 + 1.0 = 2.0 (exact, no rounding needed)
        // ---------------------------------------------------------------
        drive_and_wait(1'b0, 2'b01, POS_ONE, POS_ONE);
        check_ready_and_valid("rmode_round_toward_zero");
        check_result("rmode_round_toward_zero", POS_TWO, out);

        // Test round toward +inf (rmode=2'b10)
        drive_and_wait(1'b0, 2'b10, POS_ONE, POS_ONE);
        check_ready_and_valid("rmode_round_posinf");
        check_result("rmode_round_posinf", POS_TWO, out);

        // Test round toward -inf (rmode=2'b11)
        drive_and_wait(1'b0, 2'b11, POS_ONE, POS_ONE);
        check_ready_and_valid("rmode_round_neginf");
        check_result("rmode_round_neginf", POS_TWO, out);

        // ---------------------------------------------------------------
        // Test with negative numbers to ensure sign decomposition
        // (-1.0) + (-2.0) = -3.0
        // ---------------------------------------------------------------
        drive_and_wait(1'b0, 2'b00, NEG_ONE, NEG_TWO);
        check_ready_and_valid("negative_addition");
        check_result("negative_addition", NEG_THREE, out);

        // ---------------------------------------------------------------
        // Test subtraction with negative numbers
        // (-1.0) - (-2.0) = 1.0
        // ---------------------------------------------------------------
        drive_and_wait(1'b1, 2'b00, NEG_ONE, NEG_TWO);
        check_ready_and_valid("negative_subtraction");
        check_result("negative_subtraction", POS_ONE, out);

        // ---------------------------------------------------------------
        // Test subnormal + subnormal
        // MIN_SUBNORMAL + MIN_SUBNORMAL = 2 * MIN_SUBNORMAL
        // ---------------------------------------------------------------
        drive_and_wait(1'b0, 2'b00, MIN_SUBNORMAL, MIN_SUBNORMAL);
        check_ready_and_valid("subnormal_plus_subnormal");
        check_result("subnormal_plus_subnormal", 64'h0000_0000_0000_0002, out);

        // ---------------------------------------------------------------
        // Test subnormal + normal
        // MIN_SUBNORMAL + 1.0 = 1.0 (subnormal is too small to affect)
        // ---------------------------------------------------------------
        drive_and_wait(1'b0, 2'b00, MIN_SUBNORMAL, POS_ONE);
        check_ready_and_valid("subnormal_plus_normal");
        check_result("subnormal_plus_normal", POS_ONE, out);

        // ---------------------------------------------------------------
        // Test normal + subnormal
        // ---------------------------------------------------------------
        drive_and_wait(1'b0, 2'b00, POS_ONE, MIN_SUBNORMAL);
        check_ready_and_valid("normal_plus_subnormal");
        check_result("normal_plus_subnormal", POS_ONE, out);

        // ---------------------------------------------------------------
        // Test with max exponent difference
        // MAX_NORMAL + MIN_SUBNORMAL = MAX_NORMAL
        // ---------------------------------------------------------------
        drive_and_wait(1'b0, 2'b00, MAX_NORMAL, MIN_SUBNORMAL);
        check_ready_and_valid("max_exponent_diff");
        check_result("max_exponent_diff", MAX_NORMAL, out);

        // ---------------------------------------------------------------
        // Test subtraction resulting in zero: 1.0 - 1.0 = +0
        // ---------------------------------------------------------------
        drive_and_wait(1'b1, 2'b00, POS_ONE, POS_ONE);
        check_ready_and_valid("subtraction_to_zero");
        check_result("subtraction_to_zero", POS_ZERO, out);

        // ---------------------------------------------------------------
        // Test subtraction with different signs: 1.0 - (-1.0) = 2.0
        // ---------------------------------------------------------------
        drive_and_wait(1'b1, 2'b00, POS_ONE, NEG_ONE);
        check_ready_and_valid("subtraction_diff_signs");
        check_result("subtraction_diff_signs", POS_TWO, out);

        // ---------------------------------------------------------------
        // Test addition with different signs: 1.0 + (-1.0) = +0
        // ---------------------------------------------------------------
        drive_and_wait(1'b0, 2'b00, POS_ONE, NEG_ONE);
        check_ready_and_valid("addition_diff_signs");
        check_result("addition_diff_signs", POS_ZERO, out);

        // All tests passed
        $display("PASS: [REQ_OPERAND_DECOMPOSITION]");
        $finish;
    end

endmodule
