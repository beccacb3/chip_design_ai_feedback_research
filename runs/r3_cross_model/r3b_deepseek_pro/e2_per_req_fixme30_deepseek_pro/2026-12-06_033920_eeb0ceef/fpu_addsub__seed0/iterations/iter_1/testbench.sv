`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;

    // DUT signals
    logic        clk;
    logic        rst;
    logic        enable;
    logic        fpu_op;
    logic [1:0]  rmode;
    logic [63:0] opa;
    logic [63:0] opb;
    logic [63:0] out;
    logic        ready;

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

    // Maximum cycles to wait for ready before declaring timeout
    localparam int MAX_WAIT_CYCLES = 100;

    // Task to check that outputs are zero (reset state)
    task automatic check_reset_state();
        if (out !== 64'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] out is 0x%016h, expected 0x0000000000000000", out); end
        end
        if (ready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] ready is %b, expected 0", ready); end
        end
    endtask

    // Task to wait for ready with timeout
    task automatic wait_for_ready();
        int cycles;
        cycles = 0;
        while (ready !== 1'b1 && cycles < MAX_WAIT_CYCLES) begin
            @(negedge clk);
            cycles = cycles + 1;
        end
        if (cycles >= MAX_WAIT_CYCLES) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Timeout waiting for ready after %0d cycles", MAX_WAIT_CYCLES); end
        end
    endtask

    // Task to run a complete operation and wait for ready
    task automatic run_operation(
        input logic        op,
        input logic [1:0]  rnd,
        input logic [63:0] a,
        input logic [63:0] b
    );
        @(negedge clk);
        enable <= 1'b1;
        fpu_op <= op;
        rmode  <= rnd;
        opa    <= a;
        opb    <= b;
        @(negedge clk);
        enable <= 1'b0;
        fpu_op <= 1'b0;
        rmode  <= 2'b00;
        opa    <= 64'h0;
        opb    <= 64'h0;
        // Wait for ready to be asserted
        wait_for_ready();
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk    = 1'b0;
        rst    = 1'b0;
        enable = 1'b0;
        fpu_op = 1'b0;
        rmode  = 2'b00;
        opa    = 64'h0;
        opb    = 64'h0;

        // Wait a few cycles for initialization
        repeat(3) @(negedge clk);

        // =============================================
        // Scenario: reset_asserted
        // Assert reset and check state while asserted
        // =============================================
        @(negedge clk);
        rst <= 1'b1;
        @(negedge clk);
        @(negedge clk);
        // Check state while reset is asserted
        if (out !== 64'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_asserted: During reset, out is 0x%016h, expected 0x0000000000000000", out); end
        end
        if (ready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_asserted: During reset, ready is %b, expected 0", ready); end
        end

        // Release reset and check state immediately after
        @(negedge clk);
        rst <= 1'b0;
        @(negedge clk);
        check_reset_state();

        // =============================================
        // Scenario: reset_with_enable
        // Assert reset while enable is high
        // =============================================
        // First, set up inputs with enable high
        @(negedge clk);
        enable <= 1'b1;
        fpu_op <= 1'b0;
        rmode  <= 2'b00;
        opa    <= 64'h3FF0000000000000; // 1.0
        opb    <= 64'h4000000000000000; // 2.0
        @(negedge clk);
        // Assert reset while enable is high
        rst <= 1'b1;
        @(negedge clk);
        @(negedge clk);
        // Check state while reset is asserted with enable high
        if (out !== 64'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_with_enable: During reset, out is 0x%016h, expected 0x0000000000000000", out); end
        end
        if (ready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_with_enable: During reset, ready is %b, expected 0", ready); end
        end
        // Release reset
        @(negedge clk);
        rst <= 1'b0;
        enable <= 1'b0;
        @(negedge clk);
        check_reset_state();

        // =============================================
        // Scenario: reset_without_enable
        // Assert reset while enable is low
        // =============================================
        @(negedge clk);
        enable <= 1'b0;
        fpu_op <= 1'b0;
        rmode  <= 2'b00;
        opa    <= 64'h0;
        opb    <= 64'h0;
        @(negedge clk);
        rst <= 1'b1;
        @(negedge clk);
        @(negedge clk);
        if (out !== 64'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_without_enable: During reset, out is 0x%016h, expected 0x0000000000000000", out); end
        end
        if (ready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] reset_without_enable: During reset, ready is %b, expected 0", ready); end
        end
        @(negedge clk);
        rst <= 1'b0;
        @(negedge clk);
        check_reset_state();

        // =============================================
        // Verify pipeline is truly cleared after reset
        // Run a simple operation and check result
        // =============================================
        run_operation(1'b0, 2'b00, 64'h3FF0000000000000, 64'h4000000000000000); // 1.0 + 2.0 = 3.0
        if (out !== 64'h4008000000000000) begin // 3.0 in IEEE 754 double
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] After reset, 1.0 + 2.0 = 0x%016h, expected 0x4008000000000000 (3.0)", out); end
        end

        // All checks passed
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_OPERAND_DECOMPOSITION =====
module tb_REQ_OPERAND_DECOMPOSITION;
    reg __req_done = 1'b0;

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
    task automatic drive_and_wait(
        input logic        op_in,
        input logic [1:0]  rm_in,
        input logic [63:0] a_in,
        input logic [63:0] b_in
    );
        integer timeout;
        // Drive inputs one setup time before posedge to avoid races
        @(negedge clk);
        enable <= 1'b1;
        fpu_op <= op_in;
        rmode  <= rm_in;
        opa    <= a_in;
        opb    <= b_in;
        @(negedge clk);
        enable <= 1'b0;
        fpu_op <= 1'b0;
        rmode  <= 2'b00;
        opa    <= 64'h0;
        opb    <= 64'h0;

        // Wait for ready with timeout (2000 cycles max)
        timeout = 0;
        while (ready !== 1'b1 && timeout < 2000) begin
            @(posedge clk);
            timeout = timeout + 1;
        end
        if (timeout >= 2000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Timeout waiting for ready"); end
        end
        // Capture result on posedge where ready is high, then wait one more cycle for stability
        @(negedge clk);
    endtask

    // Task: check that the DUT output matches expected value
    task automatic check_result(
        input string        scenario,
        input logic [63:0]  expected,
        input logic [63:0]  actual
    );
        if (actual !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: Expected %h, got %h", scenario, expected, actual); end
        end
    endtask

    // Task: verify that ready is asserted and output is not unknown
    task automatic check_ready_and_valid(
        input string scenario
    );
        if (ready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: ready not asserted", scenario); end
        end
        if ($isunknown(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: out contains X or Z", scenario); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_SPECIAL_CASE_INFINITY =====
module tb_REQ_SPECIAL_CASE_INFINITY;
    reg __req_done = 1'b0;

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

    // IEEE 754 double-precision constants
    localparam [63:0] POS_INF  = 64'h7FF0000000000000;
    localparam [63:0] NEG_INF  = 64'hFFF0000000000000;
    localparam [63:0] POS_NAN  = 64'h7FF8000000000000; // quiet NaN
    localparam [63:0] NEG_NAN  = 64'hFFF8000000000000; // quiet NaN with sign bit set
    localparam [63:0] POS_ZERO = 64'h0000000000000000;
    localparam [63:0] NEG_ZERO = 64'h8000000000000000;
    localparam [63:0] POS_ONE  = 64'h3FF0000000000000;
    localparam [63:0] NEG_ONE  = 64'hBFF0000000000000;

    // Task to apply reset
    task apply_reset();
        begin
            rst     = 1;
            enable  = 0;
            fpu_op  = 0;
            rmode   = 2'b00;
            opa     = 64'h0;
            opb     = 64'h0;
            @(posedge clk);
            @(posedge clk);
            rst     = 0;
            @(posedge clk);
        end
    endtask

    // Task to run a single operation and check the result
    task run_test(
        input [63:0] a,
        input [63:0] b,
        input        op,
        input [1:0]  rm,
        input [63:0] exp,
        input string test_name
    );
        integer cycle_count;
        begin
            // Drive inputs using blocking assignments to avoid races
            // Apply inputs one setup time before the clock edge
            enable  = 1;
            fpu_op  = op;
            rmode   = rm;
            opa     = a;
            opb     = b;
            @(posedge clk);

            // Deassert enable after one cycle; inputs remain stable
            enable  = 0;
            fpu_op  = 0;
            rmode   = 2'b00;
            opa     = 64'h0;
            opb     = 64'h0;

            // Wait for ready
            cycle_count = 0;
            while (!ready && cycle_count < 200) begin
                @(posedge clk);
                cycle_count = cycle_count + 1;
            end

            if (cycle_count >= 200) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: Timeout waiting for ready", test_name); end
            end

            // Check result
            if (out !== exp) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: Output mismatch. Expected %h, got %h",
                       test_name, exp, out); end
            end

            // Wait one more cycle to allow ready to deassert
            @(posedge clk);
        end
    endtask

    // Task to run a test where we expect a NaN result
    task run_nan_test(
        input [63:0] a,
        input [63:0] b,
        input        op,
        input [1:0]  rm,
        input string test_name
    );
        integer cycle_count;
        reg [10:0] out_exp;
        reg [51:0] out_mant;
        begin
            // Drive inputs using blocking assignments
            enable  = 1;
            fpu_op  = op;
            rmode   = rm;
            opa     = a;
            opb     = b;
            @(posedge clk);

            enable  = 0;
            fpu_op  = 0;
            rmode   = 2'b00;
            opa     = 64'h0;
            opb     = 64'h0;

            // Wait for ready
            cycle_count = 0;
            while (!ready && cycle_count < 200) begin
                @(posedge clk);
                cycle_count = cycle_count + 1;
            end

            if (cycle_count >= 200) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: Timeout waiting for ready", test_name); end
            end

            // Check that output is NaN: exponent all 1s, mantissa non-zero
            out_exp  = out[62:52];
            out_mant = out[51:0];
            if (out_exp !== 11'h7FF) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: Expected NaN (exponent=7FF), got exponent=%h",
                       test_name, out_exp); end
            end
            if (out_mant === 52'h0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: Expected NaN with non-zero mantissa, got mantissa=0",
                       test_name); end
            end

            @(posedge clk);
        end
    endtask

    // Main test sequence
    initial begin
        clk     = 0;
        rst     = 1;
        enable  = 0;
        fpu_op  = 0;
        rmode   = 2'b00;
        opa     = 64'h0;
        opb     = 64'h0;

        // Apply reset
        apply_reset();

        // =============================================
        // Test 1: opa is positive infinity, opb is normal
        // =============================================
        run_test(POS_INF, POS_ONE, 1'b0, 2'b00, POS_INF, "opa_pos_inf_add_normal");
        run_test(POS_INF, POS_ONE, 1'b1, 2'b00, POS_INF, "opa_pos_inf_sub_normal");

        // =============================================
        // Test 2: opa is negative infinity, opb is normal
        // =============================================
        run_test(NEG_INF, POS_ONE, 1'b0, 2'b00, NEG_INF, "opa_neg_inf_add_normal");
        run_test(NEG_INF, POS_ONE, 1'b1, 2'b00, NEG_INF, "opa_neg_inf_sub_normal");

        // =============================================
        // Test 3: opb is positive infinity, opa is normal
        // =============================================
        run_test(POS_ONE, POS_INF, 1'b0, 2'b00, POS_INF, "opb_pos_inf_add_normal");
        run_test(POS_ONE, POS_INF, 1'b1, 2'b00, NEG_INF, "opb_pos_inf_sub_normal");

        // =============================================
        // Test 4: opb is negative infinity, opa is normal
        // =============================================
        run_test(POS_ONE, NEG_INF, 1'b0, 2'b00, NEG_INF, "opb_neg_inf_add_normal");
        run_test(POS_ONE, NEG_INF, 1'b1, 2'b00, POS_INF, "opb_neg_inf_sub_normal");

        // =============================================
        // Test 5: Both operands are positive infinity
        // =============================================
        run_test(POS_INF, POS_INF, 1'b0, 2'b00, POS_INF, "both_pos_inf_add");
        run_nan_test(POS_INF, POS_INF, 1'b1, 2'b00, "both_pos_inf_sub");

        // =============================================
        // Test 6: Both operands are negative infinity
        // =============================================
        run_test(NEG_INF, NEG_INF, 1'b0, 2'b00, NEG_INF, "both_neg_inf_add");
        run_nan_test(NEG_INF, NEG_INF, 1'b1, 2'b00, "both_neg_inf_sub");

        // =============================================
        // Test 7: Mixed infinity signs
        // =============================================
        run_nan_test(POS_INF, NEG_INF, 1'b0, 2'b00, "pos_inf_add_neg_inf");
        run_nan_test(NEG_INF, POS_INF, 1'b0, 2'b00, "neg_inf_add_pos_inf");
        run_test(POS_INF, NEG_INF, 1'b1, 2'b00, POS_INF, "pos_inf_sub_neg_inf");
        run_test(NEG_INF, POS_INF, 1'b1, 2'b00, NEG_INF, "neg_inf_sub_pos_inf");

        // =============================================
        // Test 8: Infinity with zero
        // =============================================
        run_test(POS_INF, POS_ZERO, 1'b0, 2'b00, POS_INF, "pos_inf_add_pos_zero");
        run_test(POS_INF, POS_ZERO, 1'b1, 2'b00, POS_INF, "pos_inf_sub_pos_zero");
        run_test(NEG_INF, NEG_ZERO, 1'b0, 2'b00, NEG_INF, "neg_inf_add_neg_zero");
        run_test(NEG_INF, NEG_ZERO, 1'b1, 2'b00, NEG_INF, "neg_inf_sub_neg_zero");

        // =============================================
        // Test 9: opa is NaN encoding (quiet NaN)
        // =============================================
        run_nan_test(POS_NAN, POS_ONE, 1'b0, 2'b00, "opa_nan_add_normal");
        run_nan_test(POS_NAN, POS_ONE, 1'b1, 2'b00, "opa_nan_sub_normal");
        run_nan_test(POS_NAN, POS_INF, 1'b0, 2'b00, "opa_nan_add_inf");
        run_nan_test(POS_NAN, NEG_NAN, 1'b0, 2'b00, "opa_nan_add_nan");

        // =============================================
        // Test 10: opb is NaN encoding (quiet NaN)
        // =============================================
        run_nan_test(POS_ONE, POS_NAN, 1'b0, 2'b00, "opb_nan_add_normal");
        run_nan_test(POS_ONE, POS_NAN, 1'b1, 2'b00, "opb_nan_sub_normal");
        run_nan_test(POS_INF, POS_NAN, 1'b0, 2'b00, "opb_nan_add_inf");
        run_nan_test(NEG_NAN, POS_NAN, 1'b0, 2'b00, "opb_nan_add_nan");

        // =============================================
        // Test 11: Infinity with different rounding modes
        // =============================================
        run_test(POS_INF, POS_ONE, 1'b0, 2'b00, POS_INF, "inf_round_nearest");
        run_test(POS_INF, POS_ONE, 1'b0, 2'b01, POS_INF, "inf_round_zero");
        run_test(POS_INF, POS_ONE, 1'b0, 2'b10, POS_INF, "inf_round_posinf");
        run_test(POS_INF, POS_ONE, 1'b0, 2'b11, POS_INF, "inf_round_neginf");

        // =============================================
        // Test 12: Ready signal behavior for infinity operations
        // =============================================
        begin
            integer cyc;
            // Check that ready is asserted after an infinity operation
            enable  = 1;
            fpu_op  = 1'b0;
            rmode   = 2'b00;
            opa     = POS_INF;
            opb     = POS_ONE;
            @(posedge clk);
            enable  = 0;
            fpu_op  = 0;
            rmode   = 2'b00;
            opa     = 64'h0;
            opb     = 64'h0;

            cyc = 0;
            while (!ready && cyc < 200) begin
                @(posedge clk);
                cyc = cyc + 1;
            end

            if (cyc >= 200) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] infinity_result_ready: Timeout waiting for ready"); end
            end

            if (out !== POS_INF) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] infinity_result_ready: Output mismatch. Expected %h, got %h",
                       POS_INF, out); end
            end

            // Check that ready deasserts after result is consumed
            @(posedge clk);
            if (ready !== 1'b0) begin
                repeat(5) @(posedge clk);
                if (ready !== 1'b0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] infinity_result_ready: ready did not deassert"); end
                end
            end
        end

        // =============================================
        // Test 13: Infinity with negative zero
        // =============================================
        run_test(POS_INF, NEG_ZERO, 1'b0, 2'b00, POS_INF, "pos_inf_add_neg_zero");
        run_test(NEG_INF, POS_ZERO, 1'b0, 2'b00, NEG_INF, "neg_inf_add_pos_zero");

        // =============================================
        // Test 14: Signalling NaN
        // =============================================
        run_nan_test(64'h7FF0000000000001, POS_ONE, 1'b0, 2'b00, "signaling_nan_opa");
        run_nan_test(POS_ONE, 64'h7FF0000000000001, 1'b0, 2'b00, "signaling_nan_opb");

        // =============================================
        // Test 15: Infinity with denormal numbers
        // =============================================
        run_test(POS_INF, 64'h0008000000000000, 1'b0, 2'b00, POS_INF, "pos_inf_add_denormal");
        run_test(NEG_INF, 64'h0008000000000000, 1'b0, 2'b00, NEG_INF, "neg_inf_add_denormal");

        // All tests passed
        $display("PASS: [REQ_SPECIAL_CASE_INFINITY]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_OPERAND_ALIGNMENT =====
module tb_REQ_OPERAND_ALIGNMENT;
    reg __req_done = 1'b0;

    // DUT interface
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

    // Clock generation
    always #5 clk = ~clk;

    // Helper function: extract sign, exponent, mantissa from 64-bit double
    function automatic [10:0] get_exp(input [63:0] val);
        get_exp = val[62:52];
    endfunction

    function automatic [51:0] get_man(input [63:0] val);
        get_man = val[51:0];
    endfunction

    function automatic get_sign(input [63:0] val);
        get_sign = val[63];
    endfunction

    // Build a double from components
    function automatic [63:0] make_double(input sign, input [10:0] exp, input [51:0] man);
        make_double = {sign, exp, man};
    endfunction

    // Task: wait for ready and check result
    task automatic wait_ready_and_check(
        input [63:0] expected_out,
        input string  test_name
    );
        // Wait for ready to be asserted
        while (!ready) @(posedge clk);
        @(negedge clk); // sample at negedge to avoid races
        if (out !== expected_out) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] %s: Expected out=0x%h, got 0x%h",
                   test_name, expected_out, out); end
        end
        @(posedge clk);
    endtask

    // Task: wait for ready and capture out (no expected check)
    task automatic wait_ready_and_capture(
        output [63:0] result
    );
        while (!ready) @(posedge clk);
        @(negedge clk);
        result = out;
        @(posedge clk);
    endtask

    // Task: start a new operation
    task automatic start_op(
        input [63:0] a,
        input [63:0] b,
        input        op,
        input [1:0]  rnd
    );
        @(negedge clk);
        opa    <= a;
        opb    <= b;
        fpu_op <= op;
        rmode  <= rnd;
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;
    endtask

    // Task: reset DUT
    task automatic do_reset;
        rst <= 1'b1;
        enable <= 1'b0;
        opa <= 64'h0;
        opb <= 64'h0;
        fpu_op <= 1'b0;
        rmode <= 2'b0;
        @(posedge clk);
        @(negedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // ============================================================
    // Test scenarios for REQ_OPERAND_ALIGNMENT
    // ============================================================

    // Test 1: no_alignment_shift (equal exponents)
    task automatic test_no_alignment_shift;
        reg [63:0] a, b, expected;
        // Two normalized numbers with same exponent
        // a = 1.0 * 2^0 = 1.0 => exp=1023, man=0
        // b = 1.0 * 2^0 = 1.0 => exp=1023, man=0
        // sum = 2.0 = 1.0 * 2^1 => exp=1024, man=0
        a = make_double(1'b0, 11'd1023, 52'h0000000000000);
        b = make_double(1'b0, 11'd1023, 52'h0000000000000);
        expected = make_double(1'b0, 11'd1024, 52'h0000000000000);

        start_op(a, b, 1'b0, 2'b00); // addition, round nearest
        wait_ready_and_check(expected, "no_alignment_shift");
    endtask

    // Test 2: alignment_shift (different exponents)
    task automatic test_alignment_shift;
        reg [63:0] a, b, expected;
        // a = 1.0 * 2^2 = 4.0 => exp=1025, man=0
        // b = 1.0 * 2^0 = 1.0 => exp=1023, man=0
        // sum = 5.0 = 1.25 * 2^2 => exp=1025, man=0x4000000000000 (0.25)
        a = make_double(1'b0, 11'd1025, 52'h0000000000000);
        b = make_double(1'b0, 11'd1023, 52'h0000000000000);
        expected = make_double(1'b0, 11'd1025, 52'h4000000000000);

        start_op(a, b, 1'b0, 2'b00);
        wait_ready_and_check(expected, "alignment_shift");
    endtask

    // Test 3: bits_shifted_out (shift causes loss of bits, rounding differs)
    task automatic test_bits_shifted_out;
        reg [63:0] a, b;
        // a = 2.0 = 0x4000000000000000
        // b = 1 + 2^-51 + 2^-52 = 0x3FF0000000000003
        // Exponent difference = 1. Align b: shift right 1.
        // b's 53-bit: 1.000...00011 (bits 1 and 0 set).
        // Shift right 1: bit 1 -> bit 0, bit 0 -> guard.
        // Aligned b: 0.1000...0001 with guard=1, sticky=0.
        // Sum: 1.1000...0001. LSB=1, guard=1, sticky=0.
        // Round to nearest even: LSB odd, round up -> 1.1000...0010.
        // Fraction: 0x8000000000002. Expected: 0x4008000000000002.
        // Round to zero: truncate -> 1.1000...0001.
        // Fraction: 0x8000000000001. Expected: 0x4008000000000001.

        a = 64'h4000000000000000; // 2.0
        b = 64'h3FF0000000000003; // 1 + 2^-51 + 2^-52

        // Test round to zero (rmode=01)
        start_op(a, b, 1'b0, 2'b01);
        wait_ready_and_check(64'h4008000000000001, "bits_shifted_out_rz");

        // Test round to nearest (rmode=00)
        start_op(a, b, 1'b0, 2'b00);
        wait_ready_and_check(64'h4008000000000002, "bits_shifted_out_rn");
    endtask

    // Test 4: no_bits_shifted_out (exponent difference but smaller mantissa has zeros in shifted out bits)
    task automatic test_no_bits_shifted_out;
        reg [63:0] a, b;
        reg [63:0] res_rz, res_rn;

        // a = 1024.0 = 0x4090000000000000
        // b = 1.5 = 0x3FF8000000000000 (fraction 0x8, no lower bits set)
        // Align b: shift right 10. b's 53-bit: 1.100...0.
        // Shift right 10: bits 9..0 are 0. No bits shifted out.
        // Round to zero and round to nearest should give same result.
        a = 64'h4090000000000000;
        b = 64'h3FF8000000000000;

        start_op(a, b, 1'b0, 2'b01); // rz
        wait_ready_and_capture(res_rz);

        start_op(a, b, 1'b0, 2'b00); // rn
        wait_ready_and_capture(res_rn);

        if (res_rz !== res_rn) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] no_bits_shifted_out: results differ: rz=0x%h, rn=0x%h", res_rz, res_rn); end
        end
        if (res_rz === 64'hx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] no_bits_shifted_out: result is X"); end
        end
    endtask

    // Test 5: small_operand_zero_exponent (zero or denormalized)
    task automatic test_small_operand_zero_exponent;
        reg [63:0] a, b, expected;

        // Case 1: b = 0.0
        a = 64'h4090000000000000; // 1024
        b = 64'h0000000000000000; // 0.0
        expected = a;
        start_op(a, b, 1'b0, 2'b00);
        wait_ready_and_check(expected, "small_operand_zero_exponent_zero");

        // Case 2: b = denormalized (exponent=0, mantissa!=0)
        // a = 1.0, b = smallest denormalized: 0.5 * 2^-1022
        // Align b to a: shift right 1022. b's mantissa (hidden=0) is 0.100...0.
        // Shift right 1022: all bits shifted out, sticky=1.
        // Result = a (since tiny < half ULP).
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h0008000000000000; // denormalized: exp=0, man=0x8000000000000
        expected = a;
        start_op(a, b, 1'b0, 2'b00);
        wait_ready_and_check(expected, "small_operand_zero_exponent_denorm");
    endtask

    // Test 6: small_operand_nonzero_exponent (normal case)
    task automatic test_small_operand_nonzero_exponent;
        reg [63:0] a, b, expected;
        // a = 32.0 = 2^5, exp=1028
        // b = 4.0 = 2^2, exp=1025
        // Align b: shift right 3. b's mantissa 1.0 >> 3 = 0.001. No bits shifted out.
        // Sum = 36.0 = 1.125 * 2^5. Fraction = 0.001 = 0x2000000000000.
        a = 64'h4040000000000000; // 32.0
        b = 64'h4000000000000000; // 4.0
        expected = 64'h4042000000000000; // 36.0
        start_op(a, b, 1'b0, 2'b00);
        wait_ready_and_check(expected, "small_operand_nonzero_exponent");
    endtask

    // Main test sequence
    initial begin
        clk = 0;
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;
        #10;
        rst = 0;
        #10;

        $display("Starting REQ_OPERAND_ALIGNMENT tests...");

        test_no_alignment_shift();
        test_alignment_shift();
        test_bits_shifted_out();
        test_no_bits_shifted_out();
        test_small_operand_zero_exponent();
        test_small_operand_nonzero_exponent();

        $display("PASS: [REQ_OPERAND_ALIGNMENT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ADDITION_SUBTRACTION =====
module tb_REQ_ADDITION_SUBTRACTION;
    reg __req_done = 1'b0;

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

    // Clock generation
    always #5 clk = ~clk;

    // Helper function: construct a 64-bit double
    function automatic [63:0] make_double;
        input sign;
        input [10:0] exp;
        input [51:0] mant;
    begin
        make_double = {sign, exp, mant};
    end
    endfunction

    // Reference model: IEEE 754 double-precision add/sub with round-to-nearest-even
    function automatic [63:0] double_add;
        input [63:0] a;
        input [63:0] b;
        input        sub;  // 0 = add, 1 = sub
        input [1:0]  rnd;
        reg          sign_a, sign_b;
        reg [10:0]   exp_a, exp_b;
        reg [51:0]   mant_a, mant_b;
        reg [52:0]   mant_a_ext, mant_b_ext;
        reg [10:0]   exp_large, exp_small;
        reg [52:0]   mant_large, mant_small;
        reg [10:0]   exp_diff;
        reg [55:0]   mant_small_shifted;
        reg [55:0]   sum_mant;
        reg [10:0]   exp_result;
        reg          result_sign;
        reg [51:0]   mant_result;
        reg          sticky;
        reg          guard;
        reg          round_bit;
        reg [63:0]   result;
        reg [55:0]   tmp_shift;
    begin
        // Decompose operands
        sign_a = a[63];
        exp_a  = a[62:52];
        mant_a = a[51:0];
        sign_b = b[63];
        exp_b  = b[62:52];
        mant_b = b[51:0];

        // Handle sub operation: flip sign of b
        if (sub) sign_b = ~sign_b;

        // Extend mantissas with hidden bit
        if (exp_a == 0) mant_a_ext = {1'b0, mant_a};
        else            mant_a_ext = {1'b1, mant_a};
        if (exp_b == 0) mant_b_ext = {1'b0, mant_b};
        else            mant_b_ext = {1'b1, mant_b};

        // Align exponents
        if (exp_a >= exp_b) begin
            exp_large = exp_a;
            exp_small = exp_b;
            mant_large = mant_a_ext;
            mant_small = mant_b_ext;
            result_sign = sign_a;
        end else begin
            exp_large = exp_b;
            exp_small = exp_a;
            mant_large = mant_b_ext;
            mant_small = mant_a_ext;
            result_sign = sign_b;
        end

        exp_diff = exp_large - exp_small;

        // Shift smaller mantissa
        mant_small_shifted = {mant_small, 3'b000};
        sticky = 1'b0;
        if (exp_diff > 55) begin
            mant_small_shifted = 56'h0;
            sticky = 1'b1;
        end else if (exp_diff > 0) begin
            mant_small_shifted = mant_small_shifted >> exp_diff;
            // Compute sticky bit from bits shifted out
            tmp_shift = {mant_small, 3'b000} << (56 - exp_diff);
            sticky = |tmp_shift;
        end

        // Add or subtract mantissas
        if (sign_a == sign_b) begin
            // Effective addition
            sum_mant = {1'b0, mant_large, 3'b000} + mant_small_shifted;
            exp_result = exp_large;
            result_sign = sign_a;
        end else begin
            // Effective subtraction
            if ({1'b0, mant_large, 3'b000} >= mant_small_shifted) begin
                sum_mant = {1'b0, mant_large, 3'b000} - mant_small_shifted;
                exp_result = exp_large;
                result_sign = sign_a;
            end else begin
                sum_mant = mant_small_shifted - {1'b0, mant_large, 3'b000};
                exp_result = exp_large;
                result_sign = sign_b;
            end
        end

        // Normalize
        if (sum_mant[55]) begin
            sum_mant = sum_mant >> 1;
            exp_result = exp_result + 1;
        end else if (sum_mant[54] == 0 && exp_result > 0) begin
            while (sum_mant[54] == 0 && exp_result > 0) begin
                sum_mant = sum_mant << 1;
                exp_result = exp_result - 1;
            end
        end

        // Round to nearest even (rmode = 00)
        guard = sum_mant[2];
        round_bit = sum_mant[1];
        sticky = sum_mant[0] | sticky;
        if (guard && (round_bit | sticky | sum_mant[3])) begin
            sum_mant = sum_mant + 4;
            if (sum_mant[55]) begin
                sum_mant = sum_mant >> 1;
                exp_result = exp_result + 1;
            end
        end

        // Assemble result
        mant_result = sum_mant[54:3];
        if (exp_result >= 2047) begin
            // Overflow to infinity
            result = {result_sign, 11'h7FF, 52'h0};
        end else if (exp_result == 0) begin
            // Underflow to zero
            result = {result_sign, 11'h0, 52'h0};
        end else begin
            result = {result_sign, exp_result[10:0], mant_result[51:0]};
        end

        double_add = result;
    end
    endfunction

    // Task to wait for ready
    task automatic wait_ready;
    begin
        while (!ready) @(posedge clk);
    end
    endtask

    // Task to apply reset
    task automatic apply_reset;
    begin
        rst <= 1;
        enable <= 0;
        fpu_op <= 0;
        rmode <= 2'b00;
        opa <= 64'h0;
        opb <= 64'h0;
        repeat(3) @(posedge clk);
        rst <= 0;
        repeat(2) @(posedge clk);
    end
    endtask

    // Task to run a single operation and check result
    task automatic check_op;
        input [63:0] a;
        input [63:0] b;
        input        op;      // 0=add, 1=sub
        input [1:0]  rnd;
        input [63:0] expected;
        input string desc;
        reg [63:0]   result;
    begin
        @(posedge clk);
        enable <= 1;
        fpu_op <= op;
        rmode <= rnd;
        opa   <= a;
        opb   <= b;
        @(posedge clk);
        enable <= 0;
        wait_ready();
        result = out;
        if (result !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] %s: opa=%h opb=%h fpu_op=%d rmode=%d expected=%h got=%h",
                   desc, a, b, op, rnd, expected, result); end
        end
    end
    endtask

    // Main test sequence
    initial begin
        clk = 0;
        apply_reset();

        // Test 1: Simple addition of positive numbers
        check_op(
            make_double(1'b0, 11'd1024, 52'h0),  // 2.0
            make_double(1'b0, 11'd1025, 52'h0),  // 4.0
            1'b0, 2'b00,
            make_double(1'b0, 11'd1026, 52'h8000000000000), // 6.0
            "Simple addition 2+4"
        );

        // Test 2: Simple subtraction
        check_op(
            make_double(1'b0, 11'd1025, 52'h0),  // 4.0
            make_double(1'b0, 11'd1024, 52'h0),  // 2.0
            1'b1, 2'b00,
            make_double(1'b0, 11'd1024, 52'h0),  // 2.0
            "Simple subtraction 4-2"
        );

        // Test 3: Addition with different signs (effective subtraction)
        check_op(
            make_double(1'b0, 11'd1025, 52'h0),  // 4.0
            make_double(1'b1, 11'd1024, 52'h0),  // -2.0
            1'b0, 2'b00,
            make_double(1'b0, 11'd1024, 52'h0),  // 2.0
            "Addition 4+(-2)"
        );

        // Test 4: Subtraction with different signs (effective addition)
        check_op(
            make_double(1'b0, 11'd1025, 52'h0),  // 4.0
            make_double(1'b1, 11'd1024, 52'h0),  // -2.0
            1'b1, 2'b00,
            make_double(1'b0, 11'd1026, 52'h8000000000000), // 6.0
            "Subtraction 4-(-2)"
        );

        // Test 5: Sum overflow (mantissa overflow)
        check_op(
            make_double(1'b0, 11'd1023, {52{1'b1}}),  // ~1.999...
            make_double(1'b0, 11'd1023, {52{1'b1}}),  // ~1.999...
            1'b0, 2'b00,
            make_double(1'b0, 11'd1024, 52'hFFFFFFFFFFFFF), // ~3.999...
            "Sum overflow mantissa"
        );

        // Test 6: No sum overflow
        check_op(
            make_double(1'b0, 11'd1023, 52'h0),  // 1.0
            make_double(1'b0, 11'd1023, 52'h0),  // 1.0
            1'b0, 2'b00,
            make_double(1'b0, 11'd1024, 52'h0),  // 2.0
            "No sum overflow 1+1"
        );

        // Test 7: Diff shift greater than exponent (large exponent difference)
        check_op(
            make_double(1'b0, 11'd1100, 52'h0),  // 2^76
            make_double(1'b0, 11'd1024, 52'h0),  // 2.0
            1'b0, 2'b00,
            make_double(1'b0, 11'd1100, 52'h0),  // 2^76 (small operand shifted out)
            "Diff shift > exponent"
        );

        // Test 8: Diff shift equal to 55 (boundary case)
        check_op(
            make_double(1'b0, 11'd1079, 52'h0),  // 2^55
            make_double(1'b0, 11'd1024, 52'h0),  // 2.0
            1'b0, 2'b00,
            make_double(1'b0, 11'd1079, 52'h0000000000001), // 2^55 + 1
            "Diff shift = 55"
        );

        // Test 9: A magnitude >= B (effective subtraction, A larger)
        check_op(
            make_double(1'b0, 11'd1026, 52'h0),  // 8.0
            make_double(1'b0, 11'd1024, 52'h0),  // 2.0
            1'b1, 2'b00,
            make_double(1'b0, 11'd1025, 52'h8000000000000), // 6.0
            "A magnitude >= B: 8-2"
        );

        // Test 10: B magnitude > A (effective subtraction, B larger)
        check_op(
            make_double(1'b0, 11'd1024, 52'h0),  // 2.0
            make_double(1'b0, 11'd1026, 52'h0),  // 8.0
            1'b1, 2'b00,
            make_double(1'b1, 11'd1025, 52'h8000000000000), // -6.0
            "B magnitude > A: 2-8"
        );

        // Test 11: Addition with zero
        check_op(
            make_double(1'b0, 11'd0, 52'h0),  // 0.0
            make_double(1'b0, 11'd1024, 52'h0),  // 2.0
            1'b0, 2'b00,
            make_double(1'b0, 11'd1024, 52'h0),  // 2.0
            "Addition with zero"
        );

        // Test 12: Subtraction resulting in zero
        check_op(
            make_double(1'b0, 11'd1024, 52'h0),  // 2.0
            make_double(1'b0, 11'd1024, 52'h0),  // 2.0
            1'b1, 2'b00,
            make_double(1'b0, 11'd0, 52'h0),  // 0.0
            "Subtraction resulting in zero"
        );

        // Test 13: Addition of negative numbers
        check_op(
            make_double(1'b1, 11'd1024, 52'h0),  // -2.0
            make_double(1'b1, 11'd1025, 52'h0),  // -4.0
            1'b0, 2'b00,
            make_double(1'b1, 11'd1026, 52'h8000000000000), // -6.0
            "Addition of negatives -2+(-4)"
        );

        // Test 14: Subtraction of negative numbers
        check_op(
            make_double(1'b1, 11'd1025, 52'h0),  // -4.0
            make_double(1'b1, 11'd1024, 52'h0),  // -2.0
            1'b1, 2'b00,
            make_double(1'b1, 11'd1024, 52'h0),  // -2.0
            "Subtraction of negatives -4-(-2)"
        );

        // Test 15: Round to nearest even (tie case)
        check_op(
            make_double(1'b0, 11'd1023, 52'h0000000000001),  // 1.000...1
            make_double(1'b0, 11'd1023, 52'h0000000000001),  // 1.000...1
            1'b0, 2'b00,
            make_double(1'b0, 11'd1024, 52'h0000000000002),  // 2.000...2
            "Round to nearest even tie"
        );

        $display("PASS: [REQ_ADDITION_SUBTRACTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ROUNDING_MODES =====
module tb_REQ_ROUNDING_MODES;
    reg __req_done = 1'b0;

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

    // Helper: convert double-precision bits to real (for expected value computation)
    function real bits_to_real;
        input [63:0] bits;
        reg [10:0] exp;
        reg [51:0] frac;
        reg sign;
        real val;
        integer i;
        begin
            sign = bits[63];
            exp  = bits[62:52];
            frac = bits[51:0];
            if (exp == 11'h7FF) begin
                if (frac == 52'h0)
                    bits_to_real = sign ? $bitstoreal(64'hFFF0000000000000) : $bitstoreal(64'h7FF0000000000000);
                else
                    bits_to_real = $bitstoreal(64'h7FF8000000000000); // NaN
            end else if (exp == 11'h000) begin
                // denormalized or zero
                val = 0.0;
                for (i = 0; i < 52; i = i + 1) begin
                    if (frac[51-i]) val = val + 2.0**(-(i+1));
                end
                val = val * 2.0**(-1022);
                bits_to_real = sign ? -val : val;
            end else begin
                val = 1.0;
                for (i = 0; i < 52; i = i + 1) begin
                    if (frac[51-i]) val = val + 2.0**(-(i+1));
                end
                val = val * 2.0**(real'(exp) - 1023.0);
                bits_to_real = sign ? -val : val;
            end
        end
    endfunction

    // Helper: convert real to double-precision bits (for expected value computation)
    function [63:0] real_to_bits;
        input real val;
        reg [63:0] bits;
        begin
            bits = $realtobits(val);
            real_to_bits = bits;
        end
    endfunction

    // Rounding mode constants
    localparam [1:0] ROUND_NEAREST_EVEN = 2'b00;
    localparam [1:0] ROUND_TOWARD_ZERO  = 2'b01;
    localparam [1:0] ROUND_POSINF       = 2'b10;
    localparam [1:0] ROUND_NEGINF       = 2'b11;

    // Operation constants
    localparam ADD = 1'b0;
    localparam SUB = 1'b1;

    // Pipeline depth: from specification, ready asserts after some cycles.
    // We'll determine empirically or assume a fixed depth. Let's use a generous timeout.
    localparam MAX_CYCLES = 50;

    // Task: reset DUT
    task reset_dut;
        begin
            rst    = 1'b1;
            enable = 1'b0;
            fpu_op = 1'b0;
            rmode  = ROUND_NEAREST_EVEN;
            opa    = 64'h0;
            opb    = 64'h0;
            @(posedge clk);
            rst    = 1'b0;
            @(posedge clk);
        end
    endtask

    // Task: apply inputs and wait for ready, then check result
    task check_operation;
        input [63:0] a;
        input [63:0] b;
        input        op;
        input [1:0]  rm;
        input [63:0] expected;
        input string desc;
        integer cycle;
        begin
            // Apply inputs
            @(posedge clk);
            enable = 1'b1;
            fpu_op = op;
            rmode  = rm;
            opa    = a;
            opb    = b;
            @(posedge clk);
            enable = 1'b0;

            // Wait for ready
            cycle = 0;
            while (!ready && cycle < MAX_CYCLES) begin
                @(posedge clk);
                cycle = cycle + 1;
            end

            if (!ready) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ROUNDING_MODES] Timeout waiting for ready in test: %s", desc); end
            end

            // Check result
            if (out !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ROUNDING_MODES] %s: opa=%h opb=%h op=%b rm=%b expected=%h got=%h",
                       desc, a, b, op, rm, expected, out); end
            end

            // Wait a cycle to ensure ready deasserts
            @(posedge clk);
        end
    endtask

    // Task: check operation with real operands, compute expected using software rounding
    task check_operation_real;
        input real a_real;
        input real b_real;
        input      op;
        input [1:0] rm;
        input string desc;
        real result_real;
        real expected_real;
        reg [63:0] a_bits;
        reg [63:0] b_bits;
        reg [63:0] expected_bits;
        begin
            a_bits = real_to_bits(a_real);
            b_bits = real_to_bits(b_real);

            // Compute expected result using SystemVerilog real arithmetic
            if (op == ADD)
                result_real = a_real + b_real;
            else
                result_real = a_real - b_real;

            // Apply rounding mode to result_real
            expected_real = apply_rounding(result_real, rm);
            expected_bits = real_to_bits(expected_real);

            check_operation(a_bits, b_bits, op, rm, expected_bits, desc);
        end
    endtask

    // Function: apply IEEE rounding mode to a real value
    function real apply_rounding;
        input real val;
        input [1:0] rm;
        real floor_val;
        real ceil_val;
        real frac_part;
        integer int_floor;
        begin
            if (rm == ROUND_TOWARD_ZERO) begin
                // truncate toward zero
                if (val >= 0.0)
                    apply_rounding = $floor(val);
                else
                    apply_rounding = $ceil(val);
            end else if (rm == ROUND_POSINF) begin
                // round toward +inf
                apply_rounding = $ceil(val);
            end else if (rm == ROUND_NEGINF) begin
                // round toward -inf
                apply_rounding = $floor(val);
            end else begin
                // round to nearest even (default)
                floor_val = $floor(val);
                ceil_val  = $ceil(val);
                frac_part = val - floor_val;
                if (frac_part < 0.5)
                    apply_rounding = floor_val;
                else if (frac_part > 0.5)
                    apply_rounding = ceil_val;
                else begin
                    // tie: round to even
                    int_floor = $rtoi(floor_val);
                    if ((int_floor % 2) == 0)
                        apply_rounding = floor_val;
                    else
                        apply_rounding = ceil_val;
                end
            end
        end
    endfunction

    // =========================================================================
    // Test cases
    // =========================================================================

    initial begin
        clk = 1'b0;
        reset_dut();

        // ---------------------------------------------------------------
        // 1. Round to nearest even (rmode=00)
        // ---------------------------------------------------------------
        $display("Testing round-to-nearest-even (00)");

        // 1.1 Simple addition, no rounding needed
        check_operation_real(1.0, 2.0, ADD, ROUND_NEAREST_EVEN, "rne_add_simple");

        // 1.2 Subtraction, no rounding needed
        check_operation_real(5.0, 3.0, SUB, ROUND_NEAREST_EVEN, "rne_sub_simple");

        // 1.3 Addition with rounding (tie to even)
        check_operation_real(1.0, 0.0000000000000001, ADD, ROUND_NEAREST_EVEN, "rne_add_round_up");

        // ---------------------------------------------------------------
        // 2. Round toward zero (rmode=01)
        // ---------------------------------------------------------------
        $display("Testing round-toward-zero (01)");

        // 2.1 Positive result truncation
        check_operation_real(1.5, 0.0, ADD, ROUND_TOWARD_ZERO, "rtz_pos_trunc");

        // 2.2 Negative result truncation (toward zero means toward zero, so -1.5 -> -1.0)
        check_operation_real(-1.5, 0.0, ADD, ROUND_TOWARD_ZERO, "rtz_neg_trunc");

        // 2.3 Subtraction causing positive truncation
        check_operation_real(2.5, 1.0, SUB, ROUND_TOWARD_ZERO, "rtz_sub_pos_trunc");

        // ---------------------------------------------------------------
        // 3. Round toward +infinity (rmode=10)
        // ---------------------------------------------------------------
        $display("Testing round-toward-positive-infinity (10)");

        // 3.1 Positive result rounds up
        check_operation_real(1.2, 0.0, ADD, ROUND_POSINF, "rpi_pos_roundup");

        // 3.2 Negative result rounds up (toward +inf, so -1.2 -> -1.0)
        check_operation_real(-1.2, 0.0, ADD, ROUND_POSINF, "rpi_neg_roundup");

        // 3.3 Exact result no rounding
        check_operation_real(2.0, 3.0, ADD, ROUND_POSINF, "rpi_exact");

        // ---------------------------------------------------------------
        // 4. Round toward -infinity (rmode=11)
        // ---------------------------------------------------------------
        $display("Testing round-toward-negative-infinity (11)");

        // 4.1 Positive result rounds down
        check_operation_real(1.8, 0.0, ADD, ROUND_NEGINF, "rni_pos_rounddown");

        // 4.2 Negative result rounds down (toward -inf, so -1.8 -> -2.0)
        check_operation_real(-1.8, 0.0, ADD, ROUND_NEGINF, "rni_neg_rounddown");

        // 4.3 Exact result no rounding
        check_operation_real(4.0, 1.0, SUB, ROUND_NEGINF, "rni_exact");

        // ---------------------------------------------------------------
        // 5. Rounding triggers: test cases where rounding actually changes the result
        // ---------------------------------------------------------------
        $display("Testing rounding triggers");

        // 5.1 Round nearest trigger: result not exact, requires rounding
        check_operation_real(1.0/3.0, 0.0, ADD, ROUND_NEAREST_EVEN, "rne_trigger");

        // 5.2 Round toward +inf trigger: positive inexact result
        check_operation_real(1.0/3.0, 0.0, ADD, ROUND_POSINF, "rpi_trigger");

        // 5.3 Round toward -inf trigger: negative inexact result
        check_operation_real(-1.0/3.0, 0.0, ADD, ROUND_NEGINF, "rni_trigger");

        // ---------------------------------------------------------------
        // 6. Rounding disabled? Not applicable; rounding always enabled per spec.
        // But we can test that rounding is applied even when result is exact (no change).
        // ---------------------------------------------------------------
        $display("Testing rounding with exact results (no change)");

        check_operation_real(1.0, 1.0, ADD, ROUND_NEAREST_EVEN, "exact_rne");
        check_operation_real(1.0, 1.0, ADD, ROUND_TOWARD_ZERO, "exact_rtz");
        check_operation_real(1.0, 1.0, ADD, ROUND_POSINF, "exact_rpi");
        check_operation_real(1.0, 1.0, ADD, ROUND_NEGINF, "exact_rni");

        // ---------------------------------------------------------------
        // 7. Corner cases: very small numbers, denormals, large numbers
        // ---------------------------------------------------------------
        $display("Testing corner cases with rounding");

        // 7.1 Denormal result rounding
        check_operation_real(2.0**(-1022), 2.0**(-1022), ADD, ROUND_NEAREST_EVEN, "denorm_add");

        // 7.2 Subtraction resulting in zero with rounding
        check_operation_real(1.0, 1.0, SUB, ROUND_NEAREST_EVEN, "sub_to_zero");

        // ---------------------------------------------------------------
        // 8. Test with specific bit patterns to ensure rounding logic works on mantissa
        // ---------------------------------------------------------------
        $display("Testing rounding with specific mantissa patterns");

        // Use numbers that cause mantissa overflow during addition
        check_operation_real(1.0, 0.9999999999999999, ADD, ROUND_NEAREST_EVEN, "mantissa_round1");

        // ---------------------------------------------------------------
        // 9. Test subtraction that causes sign change and rounding
        // ---------------------------------------------------------------
        $display("Testing subtraction with sign change and rounding");

        check_operation_real(1.0, 1.5, SUB, ROUND_NEAREST_EVEN, "sub_sign_change_rne");
        check_operation_real(1.0, 1.5, SUB, ROUND_TOWARD_ZERO, "sub_sign_change_rtz");
        check_operation_real(1.0, 1.5, SUB, ROUND_POSINF, "sub_sign_change_rpi");
        check_operation_real(1.0, 1.5, SUB, ROUND_NEGINF, "sub_sign_change_rni");

        // ---------------------------------------------------------------
        // 10. Test rounding with negative operands
        // ---------------------------------------------------------------
        $display("Testing rounding with negative operands");

        check_operation_real(-1.3, -2.3, ADD, ROUND_NEAREST_EVEN, "neg_add_rne");
        check_operation_real(-1.3, -2.3, ADD, ROUND_TOWARD_ZERO, "neg_add_rtz");
        check_operation_real(-1.3, -2.3, ADD, ROUND_POSINF, "neg_add_rpi");
        check_operation_real(-1.3, -2.3, ADD, ROUND_NEGINF, "neg_add_rni");

        // ---------------------------------------------------------------
        // All tests passed
        // ---------------------------------------------------------------
        $display("PASS: [REQ_ROUNDING_MODES]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT =====
// Testbench for REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT
// Verifies normalization and exponent adjustment scenarios for fpu_addsub

module tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT;
    reg __req_done = 1'b0;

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

    // Clock generation
    always #5 clk = ~clk;

    // Helper function: check if value is NaN
    function automatic is_nan;
        input [63:0] val;
        begin
            is_nan = (val[62:52] == 11'h7ff) && (val[51:0] != 52'd0);
        end
    endfunction

    // Helper function: check if value is infinity
    function automatic is_inf;
        input [63:0] val;
        begin
            is_inf = (val[62:52] == 11'h7ff) && (val[51:0] == 52'd0);
        end
    endfunction

    // Task: wait for ready signal with generous timeout
    task automatic wait_ready;
        integer timeout;
        begin
            timeout = 0;
            while (!ready && timeout < 2000) begin
                @(posedge clk);
                timeout = timeout + 1;
            end
            if (timeout >= 2000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Timeout waiting for ready"); end
            end
        end
    endtask

    // Task: apply reset and prime the pipeline
    task automatic apply_reset;
        integer i;
        begin
            rst    = 1;
            enable = 0;
            fpu_op = 0;
            rmode  = 2'b00;
            opa    = 64'd0;
            opb    = 64'd0;
            repeat (5) @(posedge clk);
            rst    = 0;
            repeat (5) @(posedge clk);

            // Prime the pipeline with a simple operation to ensure
            // internal state is fully initialized before testing.
            // Use 1.0 + 1.0 = 2.0 as a warm-up.
            @(posedge clk);
            enable = 1;
            fpu_op = 1'b0;
            rmode  = 2'b00;
            opa    = 64'h3FF0000000000000; // 1.0
            opb    = 64'h3FF0000000000000; // 1.0
            @(posedge clk);
            enable = 0;
            wait_ready();
            // Discard the result; pipeline is now primed.
        end
    endtask

    // Task: submit operation and wait for result
    task automatic do_op;
        input        op;
        input [1:0]  rm;
        input [63:0] a;
        input [63:0] b;
        begin
            @(posedge clk);
            enable = 1;
            fpu_op = op;
            rmode  = rm;
            opa    = a;
            opb    = b;
            @(posedge clk);
            enable = 0;
            wait_ready();
        end
    endtask

    // Task: check result against expected double
    task automatic check_result;
        input [63:0] expected;
        input [63:0] actual;
        input [255:0] msg;
        begin
            if (is_nan(expected)) begin
                if (!is_nan(actual)) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Expected NaN, got %h", msg, actual); end
                end
            end else if (is_inf(expected)) begin
                if (!is_inf(actual) || (expected[63] != actual[63])) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Expected %h, got %h", msg, expected, actual); end
                end
            end else begin
                if (expected !== actual) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Expected %h, got %h", msg, expected, actual); end
                end
            end
        end
    endtask

    // ============================================================
    // Test scenarios
    // ============================================================

    // Scenario: sum_round_overflow
    // Addition of two numbers where rounding causes mantissa overflow,
    // requiring exponent adjustment (increment) and mantissa shift right.
    task test_sum_round_overflow;
        reg [63:0] a, b, expected;
        begin
            $display("Test: sum_round_overflow");
            // Use numbers that when added produce a result with all mantissa bits set
            // and rounding causes overflow into exponent.
            // a = 1.0 * 2^0 = 0x3FF0000000000000
            // b = 1.9999999999999998 * 2^0 = 0x3FFFFFFFFFFFFFFF (almost 2.0)
            // Sum = 2.9999999999999998, normalized to 1.4999999999999999 * 2^1
            // With round-to-nearest, this should round to 1.5 * 2^1 = 3.0
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h3FFFFFFFFFFFFFFF; // 1.9999999999999998
            // Expected: 3.0 = 0x4008000000000000
            expected = 64'h4008000000000000;
            do_op(1'b0, 2'b00, a, b);
            check_result(expected, out, "sum_round_overflow");
        end
    endtask

    // Scenario: no_sum_round_overflow
    // Addition where rounding does not cause mantissa overflow.
    task test_no_sum_round_overflow;
        reg [63:0] a, b, expected;
        begin
            $display("Test: no_sum_round_overflow");
            // a = 1.0 = 0x3FF0000000000000
            // b = 1.0 = 0x3FF0000000000000
            // Sum = 2.0 = 0x4000000000000000
            a = 64'h3FF0000000000000;
            b = 64'h3FF0000000000000;
            expected = 64'h4000000000000000;
            do_op(1'b0, 2'b00, a, b);
            check_result(expected, out, "no_sum_round_overflow");
        end
    endtask

    // Scenario: diff_round_overflow
    // Subtraction where rounding causes mantissa overflow,
    // requiring exponent adjustment.
    task test_diff_round_overflow;
        reg [63:0] a, b, expected;
        begin
            $display("Test: diff_round_overflow");
            // a = 1.0, b = -0.9999999999999999
            // Subtraction: 1.0 - (-0.9999999999999999) = 1.9999999999999999
            // With round-to-nearest, this rounds to 2.0 = 0x4000000000000000
            a = 64'h3FF0000000000000; // 1.0
            b = 64'hBFEFFFFFFFFFFFFF; // -0.9999999999999999
            expected = 64'h4000000000000000; // 2.0
            do_op(1'b1, 2'b00, a, b); // subtraction: a - b = 1.0 - (-0.999...) = 1.999...
            check_result(expected, out, "diff_round_overflow");
        end
    endtask

    // Scenario: no_diff_round_overflow
    // Subtraction where rounding does not cause mantissa overflow.
    task test_no_diff_round_overflow;
        reg [63:0] a, b, expected;
        begin
            $display("Test: no_diff_round_overflow");
            // a = 2.0 = 0x4000000000000000
            // b = 1.0 = 0x3FF0000000000000
            // Result = 1.0 = 0x3FF0000000000000
            a = 64'h4000000000000000;
            b = 64'h3FF0000000000000;
            expected = 64'h3FF0000000000000;
            do_op(1'b1, 2'b00, a, b);
            check_result(expected, out, "no_diff_round_overflow");
        end
    endtask

    // Scenario: addition_result
    // Verify addition result normalization for various cases.
    task test_addition_result;
        reg [63:0] a, b, expected;
        begin
            $display("Test: addition_result");

            // Case 1: Same exponent, no carry
            // 1.5 + 2.5 = 4.0
            a = 64'h3FF8000000000000; // 1.5
            b = 64'h4004000000000000; // 2.5
            expected = 64'h4010000000000000; // 4.0
            do_op(1'b0, 2'b00, a, b);
            check_result(expected, out, "addition_result case1");

            // Case 2: Different exponents, need alignment
            // 1.0 + 0.5 = 1.5
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h3FE0000000000000; // 0.5
            expected = 64'h3FF8000000000000; // 1.5
            do_op(1'b0, 2'b00, a, b);
            check_result(expected, out, "addition_result case2");

            // Case 3: Large exponent difference
            // 1.0 * 2^10 + 1.0 = 1025.0
            a = 64'h4090000000000000; // 1024.0
            b = 64'h3FF0000000000000; // 1.0
            expected = 64'h4090040000000000; // 1025.0
            do_op(1'b0, 2'b00, a, b);
            check_result(expected, out, "addition_result case3");

            // Case 4: Addition resulting in carry to exponent
            // 1.5 * 2^0 + 1.5 * 2^0 = 3.0 * 2^0 = 1.5 * 2^1
            a = 64'h3FF8000000000000; // 1.5
            b = 64'h3FF8000000000000; // 1.5
            expected = 64'h4008000000000000; // 3.0
            do_op(1'b0, 2'b00, a, b);
            check_result(expected, out, "addition_result case4");
        end
    endtask

    // Scenario: subtraction_result
    // Verify subtraction result normalization for various cases.
    task test_subtraction_result;
        reg [63:0] a, b, expected;
        begin
            $display("Test: subtraction_result");

            // Case 1: Same exponent, no borrow
            // 2.5 - 1.5 = 1.0
            a = 64'h4004000000000000; // 2.5
            b = 64'h3FF8000000000000; // 1.5
            expected = 64'h3FF0000000000000; // 1.0
            do_op(1'b1, 2'b00, a, b);
            check_result(expected, out, "subtraction_result case1");

            // Case 2: Subtraction requiring normalization shift
            // 1.0 - 0.75 = 0.25 = 1.0 * 2^-2
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h3FE8000000000000; // 0.75
            expected = 64'h3FD0000000000000; // 0.25
            do_op(1'b1, 2'b00, a, b);
            check_result(expected, out, "subtraction_result case2");

            // Case 3: Subtraction of nearly equal numbers (cancellation)
            // 1.0000000000000002 - 1.0 = 2^-52
            a = 64'h3FF0000000000001; // 1.0 + epsilon
            b = 64'h3FF0000000000000; // 1.0
            expected = 64'h3CB0000000000000; // 2^-52 (approx)
            do_op(1'b1, 2'b00, a, b);
            check_result(expected, out, "subtraction_result case3");

            // Case 4: Subtraction resulting in negative result
            // 1.0 - 2.0 = -1.0
            a = 64'h3FF0000000000000; // 1.0
            b = 64'h4000000000000000; // 2.0
            expected = 64'hBFF0000000000000; // -1.0
            do_op(1'b1, 2'b00, a, b);
            check_result(expected, out, "subtraction_result case4");
        end
    endtask

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        clk = 0;
        apply_reset();

        // Run all test scenarios
        test_sum_round_overflow();
        test_no_sum_round_overflow();
        test_diff_round_overflow();
        test_no_diff_round_overflow();
        test_addition_result();
        test_subtraction_result();

        $display("PASS: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_OUTPUT_GENERATION =====
module tb_REQ_OUTPUT_GENERATION;
    reg __req_done = 1'b0;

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

    // Clock generation
    always #5 clk = ~clk;

    // IEEE 754 double-precision constants
    localparam [63:0] POS_INF  = 64'h7FF0000000000000;
    localparam [63:0] NEG_INF  = 64'hFFF0000000000000;
    localparam [63:0] POS_ZERO = 64'h0000000000000000;
    localparam [63:0] NEG_ZERO = 64'h8000000000000000;
    localparam [63:0] QNAN     = 64'h7FF8000000000000;
    localparam [63:0] SNAN     = 64'h7FF0000000000001;
    localparam [63:0] POS_ONE  = 64'h3FF0000000000000;
    localparam [63:0] NEG_ONE  = 64'hBFF0000000000000;
    localparam [63:0] POS_TWO  = 64'h4000000000000000;
    localparam [63:0] NEG_TWO  = 64'hC000000000000000;

    // Rounding modes
    localparam [1:0] ROUND_NEAREST = 2'b00;
    localparam [1:0] ROUND_ZERO    = 2'b01;
    localparam [1:0] ROUND_POSINF  = 2'b10;
    localparam [1:0] ROUND_NEGINF  = 2'b11;

    // Task to apply reset
    task apply_reset;
    begin
        rst    <= 1'b1;
        enable <= 1'b0;
        fpu_op <= 1'b0;
        rmode  <= ROUND_NEAREST;
        opa    <= 64'h0;
        opb    <= 64'h0;
        repeat(5) @(posedge clk);
        rst    <= 1'b0;
        repeat(2) @(posedge clk);
    end
    endtask

    // Task to start an operation and wait for ready
    // Keeps enable asserted and operands stable until ready is observed
    task start_and_wait;
        input [63:0] a;
        input [63:0] b;
        input        op;
        input [1:0]  rm;
    begin
        integer timeout;
        // Drive inputs on negedge to avoid races with DUT sampling
        @(negedge clk);
        enable <= 1'b1;
        opa    <= a;
        opb    <= b;
        fpu_op <= op;
        rmode  <= rm;
        @(negedge clk);  // Hold for at least one full cycle

        // Wait for ready with timeout
        timeout = 0;
        while (!ready && timeout < 200) begin
            @(posedge clk);
            timeout = timeout + 1;
        end

        // Deassert enable after ready or timeout
        enable <= 1'b0;

        if (timeout >= 200) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Timeout waiting for ready signal"); end
        end
    end
    endtask

    // Task to start an operation without waiting (for early-ready checks)
    task start_op_no_wait;
        input [63:0] a;
        input [63:0] b;
        input        op;
        input [1:0]  rm;
    begin
        @(negedge clk);
        enable <= 1'b1;
        opa    <= a;
        opb    <= b;
        fpu_op <= op;
        rmode  <= rm;
        @(negedge clk);
        enable <= 1'b0;
    end
    endtask

    // Check if a value is infinity (positive or negative)
    function automatic is_inf;
        input [63:0] val;
    begin
        is_inf = (val[62:52] == 11'h7FF) && (val[51:0] == 52'h0);
    end
    endfunction

    // Check if a value is NaN
    function automatic is_nan;
        input [63:0] val;
    begin
        is_nan = (val[62:52] == 11'h7FF) && (val[51:0] != 52'h0);
    end
    endfunction

    // Check if a value is zero (positive or negative)
    function automatic is_zero;
        input [63:0] val;
    begin
        is_zero = (val[62:52] == 11'h0) && (val[51:0] == 52'h0);
    end
    endfunction

    // Main test sequence
    initial begin
        clk = 1'b0;
        apply_reset();

        // =============================================
        // Test 1: output_ready - Normal operation produces ready
        // =============================================
        $display("Test 1: output_ready - Normal addition");
        start_and_wait(POS_ONE, POS_TWO, 1'b0, ROUND_NEAREST);
        if (!ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output_ready: ready not asserted after normal operation"); end
        end
        // Check that output is not infinity (should be 3.0)
        if (is_inf(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output_ready: output is infinity, expected normal result"); end
        end
        $display("PASS: output_ready - ready asserted, normal output produced");

        // =============================================
        // Test 2: output_not_ready - Ready not asserted before pipeline completes
        // =============================================
        $display("Test 2: output_not_ready - Ready not asserted immediately");
        apply_reset();
        start_op_no_wait(POS_ONE, NEG_ONE, 1'b0, ROUND_NEAREST);
        // Check that ready is not asserted in the first few cycles
        repeat(2) @(posedge clk);
        if (ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output_not_ready: ready asserted too early"); end
        end
        // Now wait for ready by re-enabling and waiting
        // (The operation was already started; we just need to wait)
        @(negedge clk);
        enable <= 1'b1;
        @(negedge clk);
        enable <= 1'b0;
        // Wait for ready with timeout
        begin
            integer timeout2;
            timeout2 = 0;
            while (!ready && timeout2 < 200) begin
                @(posedge clk);
                timeout2 = timeout2 + 1;
            end
            if (timeout2 >= 200) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output_not_ready: ready not asserted after pipeline completion"); end
            end
        end
        $display("PASS: output_not_ready - ready asserted only after pipeline completion");

        // =============================================
        // Test 3: infinity_output - Infinity input produces infinity output
        // =============================================
        $display("Test 3: infinity_output - Positive infinity + normal");
        apply_reset();
        start_and_wait(POS_INF, POS_ONE, 1'b0, ROUND_NEAREST);
        if (!ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: ready not asserted"); end
        end
        if (!is_inf(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: output is not infinity when input is infinity"); end
        end
        // Check sign: positive infinity + positive = positive infinity
        if (out[63] !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: sign bit incorrect for positive infinity result"); end
        end
        $display("PASS: infinity_output - positive infinity input produces positive infinity output");

        // Test 3b: Negative infinity input
        $display("Test 3b: infinity_output - Negative infinity + normal");
        apply_reset();
        start_and_wait(NEG_INF, POS_ONE, 1'b0, ROUND_NEAREST);
        if (!ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: ready not asserted for negative infinity"); end
        end
        if (!is_inf(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: output is not infinity when input is negative infinity"); end
        end
        if (out[63] !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: sign bit incorrect for negative infinity result"); end
        end
        $display("PASS: infinity_output - negative infinity input produces negative infinity output");

        // Test 3c: Both operands infinity (same sign)
        $display("Test 3c: infinity_output - Both operands positive infinity");
        apply_reset();
        start_and_wait(POS_INF, POS_INF, 1'b0, ROUND_NEAREST);
        if (!ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: ready not asserted for both infinity"); end
        end
        if (!is_inf(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: output is not infinity when both inputs are infinity"); end
        end
        if (out[63] !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: sign bit incorrect for positive infinity + positive infinity"); end
        end
        $display("PASS: infinity_output - both positive infinity inputs produce positive infinity output");

        // Test 3d: Infinity minus infinity (should be NaN)
        $display("Test 3d: infinity_output - Positive infinity minus positive infinity");
        apply_reset();
        start_and_wait(POS_INF, POS_INF, 1'b1, ROUND_NEAREST); // subtraction
        if (!ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: ready not asserted for inf - inf"); end
        end
        // Infinity minus infinity should produce NaN (not infinity)
        if (is_inf(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: inf - inf produced infinity, expected NaN"); end
        end
        if (!is_nan(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] infinity_output: inf - inf did not produce NaN"); end
        end
        $display("PASS: infinity_output - inf - inf produces NaN (not infinity)");

        // =============================================
        // Test 4: normal_output - Normal operands produce normal result
        // =============================================
        $display("Test 4: normal_output - Normal addition");
        apply_reset();
        start_and_wait(POS_ONE, POS_TWO, 1'b0, ROUND_NEAREST);
        if (!ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: ready not asserted"); end
        end
        if (is_inf(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: output is infinity, expected normal result"); end
        end
        if (is_nan(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: output is NaN, expected normal result"); end
        end
        // 1.0 + 2.0 = 3.0
        // IEEE 754 double: 3.0 = 0x4008000000000000
        if (out !== 64'h4008000000000000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: 1.0 + 2.0 != 3.0, got %h", out); end
        end
        $display("PASS: normal_output - 1.0 + 2.0 = 3.0");

        // Test 4b: Normal subtraction
        $display("Test 4b: normal_output - Normal subtraction");
        apply_reset();
        start_and_wait(POS_TWO, POS_ONE, 1'b1, ROUND_NEAREST); // 2.0 - 1.0
        if (!ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: ready not asserted for subtraction"); end
        end
        if (is_inf(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: subtraction output is infinity"); end
        end
        if (is_nan(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: subtraction output is NaN"); end
        end
        // 2.0 - 1.0 = 1.0
        if (out !== POS_ONE) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: 2.0 - 1.0 != 1.0, got %h", out); end
        end
        $display("PASS: normal_output - 2.0 - 1.0 = 1.0");

        // Test 4c: Normal result with zero
        $display("Test 4c: normal_output - Addition with zero");
        apply_reset();
        start_and_wait(POS_ONE, POS_ZERO, 1'b0, ROUND_NEAREST);
        if (!ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: ready not asserted for zero addition"); end
        end
        if (out !== POS_ONE) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: 1.0 + 0.0 != 1.0, got %h", out); end
        end
        $display("PASS: normal_output - 1.0 + 0.0 = 1.0");

        // Test 4d: Normal result with negative numbers
        $display("Test 4d: normal_output - Negative number addition");
        apply_reset();
        start_and_wait(NEG_ONE, NEG_TWO, 1'b0, ROUND_NEAREST); // -1.0 + -2.0 = -3.0
        if (!ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: ready not asserted for negative addition"); end
        end
        // -3.0 = 0xC008000000000000
        if (out !== 64'hC008000000000000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] normal_output: -1.0 + -2.0 != -3.0, got %h", out); end
        end
        $display("PASS: normal_output - -1.0 + -2.0 = -3.0");

        // =============================================
        // Test 5: NaN input produces NaN output
        // =============================================
        $display("Test 5: NaN input produces NaN output");
        apply_reset();
        start_and_wait(QNAN, POS_ONE, 1'b0, ROUND_NEAREST);
        if (!ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] NaN input: ready not asserted"); end
        end
        if (!is_nan(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] NaN input: output is not NaN when input is NaN"); end
        end
        $display("PASS: NaN input produces NaN output");

        // Test 5b: Both NaN inputs
        $display("Test 5b: Both NaN inputs");
        apply_reset();
        start_and_wait(QNAN, SNAN, 1'b0, ROUND_NEAREST);
        if (!ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Both NaN: ready not asserted"); end
        end
        if (!is_nan(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Both NaN: output is not NaN"); end
        end
        $display("PASS: Both NaN inputs produce NaN output");

        // =============================================
        // Test 6: Zero operands
        // =============================================
        $display("Test 6: Zero + Zero");
        apply_reset();
        start_and_wait(POS_ZERO, POS_ZERO, 1'b0, ROUND_NEAREST);
        if (!ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Zero+Zero: ready not asserted"); end
        end
        if (!is_zero(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Zero+Zero: output is not zero"); end
        end
        $display("PASS: Zero + Zero = Zero");

        // Test 6b: Positive zero + Negative zero
        $display("Test 6b: +0 + -0");
        apply_reset();
        start_and_wait(POS_ZERO, NEG_ZERO, 1'b0, ROUND_NEAREST);
        if (!ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] +0 + -0: ready not asserted"); end
        end
        if (!is_zero(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] +0 + -0: output is not zero"); end
        end
        $display("PASS: +0 + -0 = Zero");

        // =============================================
        // Test 7: Rounding modes with normal output
        // =============================================
        $display("Test 7: Round to zero mode");
        apply_reset();
        start_and_wait(POS_ONE, POS_TWO, 1'b0, ROUND_ZERO);
        if (!ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Round zero: ready not asserted"); end
        end
        if (is_inf(out) || is_nan(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Round zero: unexpected special value"); end
        end
        $display("PASS: Round to zero mode produces normal output");

        // Test 7b: Round to +inf
        $display("Test 7b: Round to +inf mode");
        apply_reset();
        start_and_wait(POS_ONE, POS_TWO, 1'b0, ROUND_POSINF);
        if (!ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Round +inf: ready not asserted"); end
        end
        if (is_inf(out) || is_nan(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Round +inf: unexpected special value"); end
        end
        $display("PASS: Round to +inf mode produces normal output");

        // Test 7c: Round to -inf
        $display("Test 7c: Round to -inf mode");
        apply_reset();
        start_and_wait(POS_ONE, POS_TWO, 1'b0, ROUND_NEGINF);
        if (!ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Round -inf: ready not asserted"); end
        end
        if (is_inf(out) || is_nan(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Round -inf: unexpected special value"); end
        end
        $display("PASS: Round to -inf mode produces normal output");

        // =============================================
        // Test 8: Overflow producing infinity
        // =============================================
        $display("Test 8: Overflow producing infinity");
        apply_reset();
        // Maximum normal number: 0x7FEFFFFFFFFFFFFF
        // Adding something large should overflow to infinity
        start_and_wait(64'h7FEFFFFFFFFFFFFF, 64'h7FEFFFFFFFFFFFFF, 1'b0, ROUND_NEAREST);
        if (!ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Overflow: ready not asserted"); end
        end
        // Should produce infinity
        if (!is_inf(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Overflow: output is not infinity, got %h", out); end
        end
        $display("PASS: Overflow produces infinity output");

        // =============================================
        // Test 9: Underflow producing zero
        // =============================================
        $display("Test 9: Underflow producing zero");
        apply_reset();
        // Minimum subnormal: 0x0000000000000001
        // Subtracting itself should underflow to zero
        start_and_wait(64'h0000000000000001, 64'h0000000000000001, 1'b1, ROUND_NEAREST);
        if (!ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Underflow: ready not asserted"); end
        end
        if (!is_zero(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Underflow: output is not zero, got %h", out); end
        end
        $display("PASS: Underflow produces zero output");

        // =============================================
        // Test 10: Multiple operations in sequence
        // =============================================
        $display("Test 10: Multiple operations in sequence");
        apply_reset();
        
        // First operation
        start_and_wait(POS_ONE, POS_TWO, 1'b0, ROUND_NEAREST);
        if (out !== 64'h4008000000000000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Sequence op1: 1.0 + 2.0 != 3.0, got %h", out); end
        end
        
        // Second operation
        start_and_wait(POS_TWO, POS_ONE, 1'b1, ROUND_NEAREST);
        if (out !== POS_ONE) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Sequence op2: 2.0 - 1.0 != 1.0, got %h", out); end
        end
        
        // Third operation with infinity
        start_and_wait(POS_INF, POS_ONE, 1'b0, ROUND_NEAREST);
        if (!is_inf(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Sequence op3: infinity + 1.0 != infinity"); end
        end
        
        $display("PASS: Multiple operations in sequence work correctly");

        // =============================================
        // Test 11: Enable deasserted after operation - output remains stable
        // =============================================
        $display("Test 11: Enable deasserted after operation");
        apply_reset();
        start_and_wait(POS_ONE, POS_TWO, 1'b0, ROUND_NEAREST);
        
        // After ready, keep enable low and check that output remains stable
        repeat(5) @(posedge clk);
        if (out !== 64'h4008000000000000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Output changed after ready with enable low"); end
        end
        $display("PASS: Output remains stable after ready with enable deasserted");

        // =============================================
        // Test 12: Reset during operation
        // =============================================
        $display("Test 12: Reset during operation");
        apply_reset();
        // Start operation
        @(negedge clk);
        enable <= 1'b1;
        opa    <= POS_ONE;
        opb    <= POS_TWO;
        fpu_op <= 1'b0;
        rmode  <= ROUND_NEAREST;
        @(negedge clk);
        // Wait a couple cycles then reset
        repeat(3) @(posedge clk);
        rst <= 1'b1;
        repeat(3) @(posedge clk);
        rst <= 1'b0;
        enable <= 1'b0;
        repeat(2) @(posedge clk);
        
        // After reset, ready should be low
        if (ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] ready asserted after reset during operation"); end
        end
        $display("PASS: Reset during operation clears ready");

        // =============================================
        // All tests passed
        // =============================================
        $display("ALL TESTS PASSED");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_PIPELINE_CONTROL =====
module tb_REQ_PIPELINE_CONTROL;
    reg __req_done = 1'b0;

    // DUT signals
    logic        clk;
    logic        rst;
    logic        enable;
    logic        fpu_op;
    logic [1:0]  rmode;
    logic [63:0] opa;
    logic [63:0] opb;
    logic [63:0] out;
    logic        ready;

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

    // Measured pipeline depth (cycles from enable assertion to ready assertion)
    integer pipeline_depth;
    integer cycle_count;

    // Task: Apply reset and wait for stabilization
    task automatic apply_reset();
        rst = 1;
        enable = 0;
        repeat(5) @(posedge clk);
        rst = 0;
        repeat(2) @(posedge clk);
    endtask

    // Task: Measure pipeline depth dynamically
    // Returns the number of cycles from enable assertion to ready assertion
    task automatic measure_pipeline_depth(output integer depth);
        integer cnt;
        begin
            apply_reset();
            enable = 1;
            cnt = 0;
            // Wait for ready to assert, with a timeout
            while (ready !== 1'b1 && cnt < 100) begin
                @(posedge clk);
                cnt = cnt + 1;
            end
            if (cnt >= 100) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] measure_pipeline_depth: ready never asserted within timeout."); end
            end
            depth = cnt;
            $display("Measured pipeline depth: %0d cycles", depth);
        end
    endtask

    // Task: Wait for exactly N posedge clock cycles
    task automatic wait_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i = i + 1) begin
            @(posedge clk);
        end
    endtask

    // Test control
    initial begin
        // Initialize signals
        clk    = 0;
        rst    = 1;
        enable = 0;
        fpu_op = 0;
        rmode  = 2'b00;
        opa    = 64'h0;
        opb    = 64'h0;

        // Apply reset
        repeat(5) @(posedge clk);
        rst = 0;
        repeat(2) @(posedge clk);

        // ------------------------------------------------------------
        // First, measure the actual pipeline depth from the DUT
        // ------------------------------------------------------------
        measure_pipeline_depth(pipeline_depth);

        if (pipeline_depth < 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] Invalid pipeline depth measured."); end
        end

        // ------------------------------------------------------------
        // Test 1: pipeline_disabled
        // When enable is deasserted, the pipeline should not advance.
        // ready should remain low (or deasserted).
        // ------------------------------------------------------------
        $display("Test 1: pipeline_disabled");
        apply_reset();
        enable = 0;
        // Wait many cycles and check ready is not asserted
        wait_cycles(pipeline_depth + 10);
        if (ready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_disabled: ready asserted when enable is low."); end
        end
        $display("PASS: pipeline_disabled");

        // ------------------------------------------------------------
        // Test 2: pipeline_advance
        // Assert enable and verify that the pipeline advances.
        // ready should assert exactly after pipeline_depth cycles.
        // ------------------------------------------------------------
        $display("Test 2: pipeline_advance");
        apply_reset();

        enable = 1;
        // Check that ready is not asserted in the cycles before completion
        wait_cycles(pipeline_depth - 1);
        if (ready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_advance: ready asserted too early (cycle %0d).", pipeline_depth - 1); end
        end
        // Next cycle should assert ready
        @(posedge clk);
        if (ready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_advance: ready not asserted at expected cycle (%0d).", pipeline_depth); end
        end
        $display("PASS: pipeline_advance");

        // ------------------------------------------------------------
        // Test 3: pipeline_complete
        // After ready is asserted, the pipeline has completed processing.
        // ready should stay high as long as enable remains high
        // (continuous pipeline operation).
        // ------------------------------------------------------------
        $display("Test 3: pipeline_complete");
        // ready is already high from previous test, enable is still high
        if (ready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_complete: ready not high at start of test."); end
        end
        // Check that ready remains high while enable is high
        wait_cycles(5);
        if (ready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_complete: ready deasserted while enable still high."); end
        end
        $display("PASS: pipeline_complete");

        // ------------------------------------------------------------
        // Test 4: pipeline_near_complete
        // Deassert enable just before completion and check that
        // the pipeline still completes (operation already in progress).
        // After completion with enable low, ready should eventually deassert.
        // ------------------------------------------------------------
        $display("Test 4: pipeline_near_complete");
        apply_reset();

        // Start pipeline
        enable = 1;
        wait_cycles(pipeline_depth - 2); // Advance to just before completion
        // Deassert enable
        enable = 0;
        // The pipeline should still complete because the operation was in progress
        wait_cycles(2);
        // Check ready after expected completion
        if (ready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_near_complete: ready not asserted after pipeline started."); end
        end
        // After completion, if enable is low, ready should eventually deassert
        @(posedge clk);
        if (ready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_near_complete: ready not deasserted after completion with enable low."); end
        end
        $display("PASS: pipeline_near_complete");

        // ------------------------------------------------------------
        // Test 5: ready_asserted
        // Verify that ready is asserted exactly when the pipeline completes.
        // More thorough check with a fresh operation.
        // ------------------------------------------------------------
        $display("Test 5: ready_asserted");
        apply_reset();

        // Start a new operation
        enable = 1;
        // Wait exactly pipeline_depth-1 cycles, ready should be low
        wait_cycles(pipeline_depth - 1);
        if (ready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready_asserted: ready high before completion."); end
        end
        // pipeline_depth-th cycle: ready should assert
        @(posedge clk);
        if (ready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready_asserted: ready not asserted at completion."); end
        end
        $display("PASS: ready_asserted");

        // ------------------------------------------------------------
        // Test 6: ready_deasserted
        // Verify that ready deasserts when enable is low and no new
        // operation is in the pipeline.
        // ------------------------------------------------------------
        $display("Test 6: ready_deasserted");
        // Currently ready is high, enable is high
        // Deassert enable
        enable = 0;
        // After deasserting enable, the pipeline should eventually drain
        // and ready should go low.
        wait_cycles(pipeline_depth + 5);
        if (ready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready_deasserted: ready still high after enable deasserted and pipeline drained."); end
        end
        $display("PASS: ready_deasserted");

        // ------------------------------------------------------------
        // Test 7: Pipeline restart after drain
        // Verify that after draining, a new enable starts a fresh pipeline
        // with the same timing.
        // ------------------------------------------------------------
        $display("Test 7: pipeline_restart");
        // ready is low, enable is low
        // Assert enable and check timing again
        enable = 1;
        wait_cycles(pipeline_depth - 1);
        if (ready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_restart: ready asserted too early after restart."); end
        end
        @(posedge clk);
        if (ready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_restart: ready not asserted at expected cycle after restart."); end
        end
        $display("PASS: pipeline_restart");

        // ------------------------------------------------------------
        // Test 8: Enable toggling during pipeline
        // Verify that toggling enable does not reset the pipeline;
        // the operation should still complete if it was started.
        // ------------------------------------------------------------
        $display("Test 8: enable_toggle_during_pipeline");
        apply_reset();

        // Start pipeline
        enable = 1;
        wait_cycles(pipeline_depth / 2); // Advance halfway
        // Toggle enable off and on
        enable = 0;
        wait_cycles(2);
        enable = 1;
        // Continue waiting. The first operation should still complete
        // after pipeline_depth cycles from the initial enable.
        // We've already waited (pipeline_depth/2 + 2) cycles.
        // Need to wait the remaining cycles.
        cycle_count = pipeline_depth - (pipeline_depth / 2) - 2;
        if (cycle_count > 0) begin
            wait_cycles(cycle_count - 1);
            if (ready !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] enable_toggle: ready asserted too early."); end
            end
            @(posedge clk); // pipeline_depth-th cycle from start
        end else begin
            // If we've already passed the expected completion, check ready now
            if (ready !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] enable_toggle: ready not asserted after toggle."); end
            end
        end
        if (ready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] enable_toggle: ready not asserted after toggle."); end
        end
        $display("PASS: enable_toggle_during_pipeline");

        // ------------------------------------------------------------
        // Test 9: Reset during pipeline
        // Verify that reset clears the pipeline and ready goes low.
        // After reset, a new operation should work correctly.
        // ------------------------------------------------------------
        $display("Test 9: reset_during_pipeline");
        apply_reset();

        // Start a new operation
        enable = 1;
        wait_cycles(pipeline_depth / 2); // Advance halfway
        // Assert reset
        rst = 1;
        @(posedge clk);
        // Check ready is low after reset
        if (ready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] reset_during_pipeline: ready not cleared by reset."); end
        end
        // Release reset
        rst = 0;
        wait_cycles(2);
        // Now start a new operation and verify it works with the same timing
        enable = 1;
        wait_cycles(pipeline_depth - 1);
        if (ready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] reset_during_pipeline: ready asserted too early after reset."); end
        end
        @(posedge clk);
        if (ready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] reset_during_pipeline: ready not asserted after reset and new operation."); end
        end
        $display("PASS: reset_during_pipeline");

        // ------------------------------------------------------------
        // Test 10: Consistent pipeline depth across multiple operations
        // Verify that the pipeline depth is consistent.
        // ------------------------------------------------------------
        $display("Test 10: consistent_pipeline_depth");
        apply_reset();

        // Measure depth again and compare
        enable = 1;
        cycle_count = 0;
        while (ready !== 1'b1 && cycle_count < 100) begin
            @(posedge clk);
            cycle_count = cycle_count + 1;
        end
        if (cycle_count != pipeline_depth) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] consistent_pipeline_depth: depth changed from %0d to %0d.", pipeline_depth, cycle_count); end
        end
        $display("PASS: consistent_pipeline_depth");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("ALL TESTS PASSED");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module fpu_addsub_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_OPERAND_DECOMPOSITION u_REQ_OPERAND_DECOMPOSITION();
    tb_REQ_SPECIAL_CASE_INFINITY u_REQ_SPECIAL_CASE_INFINITY();
    tb_REQ_OPERAND_ALIGNMENT u_REQ_OPERAND_ALIGNMENT();
    tb_REQ_ADDITION_SUBTRACTION u_REQ_ADDITION_SUBTRACTION();
    tb_REQ_ROUNDING_MODES u_REQ_ROUNDING_MODES();
    tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT u_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT();
    tb_REQ_OUTPUT_GENERATION u_REQ_OUTPUT_GENERATION();
    tb_REQ_PIPELINE_CONTROL u_REQ_PIPELINE_CONTROL();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_OPERAND_DECOMPOSITION.__req_done && u_REQ_SPECIAL_CASE_INFINITY.__req_done && u_REQ_OPERAND_ALIGNMENT.__req_done && u_REQ_ADDITION_SUBTRACTION.__req_done && u_REQ_ROUNDING_MODES.__req_done && u_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.__req_done && u_REQ_OUTPUT_GENERATION.__req_done && u_REQ_PIPELINE_CONTROL.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
