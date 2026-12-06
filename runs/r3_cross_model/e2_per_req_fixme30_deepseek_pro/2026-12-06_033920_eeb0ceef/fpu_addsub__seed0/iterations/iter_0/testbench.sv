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

    // Task to apply reset and check initial state
    task automatic check_reset_state();
        // After reset, all outputs and ready should be zero
        if (out !== 64'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] After reset, out is 0x%016h, expected 0x0000000000000000", out); end
        end
        if (ready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] After reset, ready is %b, expected 0", ready); end
        end
    endtask

    // Task to apply a complete operation and wait for ready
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
        // Wait for ready to be asserted
        do begin
            @(negedge clk);
        end while (ready !== 1'b1);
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

        // Apply reset at time 0
        @(negedge clk);
        rst = 1'b1;
        @(negedge clk);
        @(negedge clk);
        // Check state while reset is asserted
        if (out !== 64'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] During reset assertion, out is 0x%016h, expected 0x0000000000000000", out); end
        end
        if (ready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] During reset assertion, ready is %b, expected 0", ready); end
        end

        // Release reset
        @(negedge clk);
        rst = 1'b0;
        @(negedge clk);
        // Check state immediately after reset release
        check_reset_state();

        // --- Scenario: reset_asserted ---
        // Already covered above: reset asserted and released, state checked.

        // --- Scenario: reset_with_enable ---
        // Set enable high, then assert reset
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

        // --- Scenario: reset_without_enable ---
        // Ensure enable is low, then assert reset
        @(negedge clk);
        enable <= 1'b0;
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

        // Verify that after reset, the pipeline is truly cleared by running
        // a simple operation and checking that the result is correct.
        // This ensures no residual state from before reset affects operation.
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

    // Task: apply reset
    task automatic apply_reset();
        rst <= 1'b1;
        enable <= 1'b0;
        fpu_op <= 1'b0;
        rmode <= 2'b00;
        opa <= 64'h0;
        opb <= 64'h0;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task: drive a new operation and wait for ready
    task automatic drive_and_wait(
        input logic        op_in,
        input logic [1:0]  rm_in,
        input logic [63:0] a_in,
        input logic [63:0] b_in
    );
        // Drive inputs on negedge to avoid races with DUT sampling at posedge
        @(negedge clk);
        enable <= 1'b1;
        fpu_op <= op_in;
        rmode  <= rm_in;
        opa    <= a_in;
        opb    <= b_in;
        @(negedge clk);
        enable <= 1'b0;
        // Wait for ready to be asserted
        wait(ready == 1'b1);
        @(negedge clk); // let outputs settle
    endtask

    // Task: check that the DUT output matches expected sign, exponent, mantissa
    // For decomposition tests, we only verify that the DUT produces a valid IEEE 754 result
    // and that the operation mode and rounding mode are propagated correctly.
    // Since we cannot observe internal signals, we verify through functional behavior:
    // - For addition/subtraction of known values, the result must match the IEEE 754 expected result.
    // - We also verify that ready is asserted and the output is not X.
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
        // Expected: 3.0 = 0x4008000000000000
        check_result("addition_mode", 64'h4008_0000_0000_0000, out);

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
        // 0.5 = 0x3FE0000000000000
        // 1.5 = 0x3FF8000000000000
        // ---------------------------------------------------------------
        drive_and_wait(1'b0, 2'b00, POS_ONE, 64'h3FE0_0000_0000_0000);
        check_ready_and_valid("different_exponents");
        check_result("different_exponents", 64'h3FF8_0000_0000_0000, out);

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
        // opa = MAX_NORMAL (exponent=0x7FE, all ones except LSB), opb = 1.0
        // MAX_NORMAL + 1.0 = MAX_NORMAL (since 1.0 is too small to affect)
        // Actually, MAX_NORMAL + 1.0 should overflow to infinity with default rounding
        // Let's use a smaller value: MAX_NORMAL + 0 = MAX_NORMAL
        // Or test with opb = 0
        // ---------------------------------------------------------------
        drive_and_wait(1'b0, 2'b00, MAX_NORMAL, POS_ZERO);
        check_ready_and_valid("max_exponent_a");
        check_result("max_exponent_a", MAX_NORMAL, out);

        // ---------------------------------------------------------------
        // Scenario: max_exponent_b
        // opa = 0, opb = MAX_NORMAL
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
        check_result("opa_zero", 64'hC000_0000_0000_0000, out); // -2.0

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
        // 5.0 = 0x4014000000000000
        // 3.0 = 0x4008000000000000
        // ---------------------------------------------------------------
        drive_and_wait(1'b1, 2'b00, 64'h4014_0000_0000_0000, 64'h4008_0000_0000_0000);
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
        // -3.0 = 0xC008000000000000
        // ---------------------------------------------------------------
        drive_and_wait(1'b0, 2'b00, NEG_ONE, 64'hC000_0000_0000_0000); // -2.0
        check_ready_and_valid("negative_addition");
        check_result("negative_addition", 64'hC008_0000_0000_0000, out); // -3.0

        // ---------------------------------------------------------------
        // Test subtraction with negative numbers
        // (-1.0) - (-2.0) = 1.0
        // ---------------------------------------------------------------
        drive_and_wait(1'b1, 2'b00, NEG_ONE, 64'hC000_0000_0000_0000); // -2.0
        check_ready_and_valid("negative_subtraction");
        check_result("negative_subtraction", POS_ONE, out);

        // ---------------------------------------------------------------
        // Test subnormal + subnormal
        // MIN_SUBNORMAL + MIN_SUBNORMAL = 2 * MIN_SUBNORMAL
        // 2 * 0x0000000000000001 = 0x0000000000000002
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

    // Expected result tracking
    reg [63:0] expected_out;
    reg        expected_ready;

    // Pipeline depth: The DUT uses a multi-cycle pipeline.
    // Based on the specification, the ready signal is asserted after several cycles.
    // We'll wait for ready to be asserted and then check the output.
    // The exact pipeline depth is not specified, but we can detect it by waiting for ready.
    // For simplicity, we'll wait up to 50 cycles for ready.

    // Task to apply reset
    task apply_reset();
        begin
            rst = 1;
            enable = 0;
            fpu_op = 0;
            rmode = 2'b00;
            opa = 64'h0;
            opb = 64'h0;
            @(posedge clk);
            @(posedge clk);
            rst = 0;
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
            // Drive inputs
            @(posedge clk);
            enable <= 1;
            fpu_op <= op;
            rmode  <= rm;
            opa    <= a;
            opb    <= b;
            @(posedge clk);
            enable <= 0;
            fpu_op <= 0;
            rmode  <= 2'b00;
            opa    <= 64'h0;
            opb    <= 64'h0;

            // Wait for ready
            cycle_count = 0;
            while (!ready && cycle_count < 100) begin
                @(posedge clk);
                cycle_count = cycle_count + 1;
            end

            if (cycle_count >= 100) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: Timeout waiting for ready", test_name); end
            end

            // Check result
            if (out !== exp) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: Output mismatch. Expected %h, got %h",
                       test_name, exp, out); end
            end

            // Wait one more cycle to ensure ready deasserts
            @(posedge clk);
        end
    endtask

    // Task to run a test where we expect a NaN result (quiet NaN with sign from inputs)
    // For NaN cases, we just check that the output is a NaN (exponent all 1s, mantissa non-zero)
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
            // Drive inputs
            @(posedge clk);
            enable <= 1;
            fpu_op <= op;
            rmode  <= rm;
            opa    <= a;
            opb    <= b;
            @(posedge clk);
            enable <= 0;
            fpu_op <= 0;
            rmode  <= 2'b00;
            opa    <= 64'h0;
            opb    <= 64'h0;

            // Wait for ready
            cycle_count = 0;
            while (!ready && cycle_count < 100) begin
                @(posedge clk);
                cycle_count = cycle_count + 1;
            end

            if (cycle_count >= 100) begin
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

            // Wait one more cycle
            @(posedge clk);
        end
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

        // Apply reset
        apply_reset();

        // =============================================
        // Test 1: opa is positive infinity, opb is normal
        // =============================================
        // Addition: +inf + normal = +inf
        run_test(POS_INF, POS_ONE, 1'b0, 2'b00, POS_INF, "opa_pos_inf_add_normal");
        // Subtraction: +inf - normal = +inf
        run_test(POS_INF, POS_ONE, 1'b1, 2'b00, POS_INF, "opa_pos_inf_sub_normal");

        // =============================================
        // Test 2: opa is negative infinity, opb is normal
        // =============================================
        // Addition: -inf + normal = -inf
        run_test(NEG_INF, POS_ONE, 1'b0, 2'b00, NEG_INF, "opa_neg_inf_add_normal");
        // Subtraction: -inf - normal = -inf
        run_test(NEG_INF, POS_ONE, 1'b1, 2'b00, NEG_INF, "opa_neg_inf_sub_normal");

        // =============================================
        // Test 3: opb is positive infinity, opa is normal
        // =============================================
        // Addition: normal + +inf = +inf
        run_test(POS_ONE, POS_INF, 1'b0, 2'b00, POS_INF, "opb_pos_inf_add_normal");
        // Subtraction: normal - +inf = -inf
        run_test(POS_ONE, POS_INF, 1'b1, 2'b00, NEG_INF, "opb_pos_inf_sub_normal");

        // =============================================
        // Test 4: opb is negative infinity, opa is normal
        // =============================================
        // Addition: normal + -inf = -inf
        run_test(POS_ONE, NEG_INF, 1'b0, 2'b00, NEG_INF, "opb_neg_inf_add_normal");
        // Subtraction: normal - -inf = +inf
        run_test(POS_ONE, NEG_INF, 1'b1, 2'b00, POS_INF, "opb_neg_inf_sub_normal");

        // =============================================
        // Test 5: Both operands are positive infinity
        // =============================================
        // Addition: +inf + +inf = +inf
        run_test(POS_INF, POS_INF, 1'b0, 2'b00, POS_INF, "both_pos_inf_add");
        // Subtraction: +inf - +inf = NaN (invalid operation)
        run_nan_test(POS_INF, POS_INF, 1'b1, 2'b00, "both_pos_inf_sub");

        // =============================================
        // Test 6: Both operands are negative infinity
        // =============================================
        // Addition: -inf + -inf = -inf
        run_test(NEG_INF, NEG_INF, 1'b0, 2'b00, NEG_INF, "both_neg_inf_add");
        // Subtraction: -inf - -inf = NaN (invalid operation)
        run_nan_test(NEG_INF, NEG_INF, 1'b1, 2'b00, "both_neg_inf_sub");

        // =============================================
        // Test 7: Mixed infinity signs
        // =============================================
        // Addition: +inf + -inf = NaN (invalid operation)
        run_nan_test(POS_INF, NEG_INF, 1'b0, 2'b00, "pos_inf_add_neg_inf");
        // Addition: -inf + +inf = NaN (invalid operation)
        run_nan_test(NEG_INF, POS_INF, 1'b0, 2'b00, "neg_inf_add_pos_inf");
        // Subtraction: +inf - -inf = +inf
        run_test(POS_INF, NEG_INF, 1'b1, 2'b00, POS_INF, "pos_inf_sub_neg_inf");
        // Subtraction: -inf - +inf = -inf
        run_test(NEG_INF, POS_INF, 1'b1, 2'b00, NEG_INF, "neg_inf_sub_pos_inf");

        // =============================================
        // Test 8: Infinity with zero
        // =============================================
        // +inf + +0 = +inf
        run_test(POS_INF, POS_ZERO, 1'b0, 2'b00, POS_INF, "pos_inf_add_pos_zero");
        // +inf - +0 = +inf
        run_test(POS_INF, POS_ZERO, 1'b1, 2'b00, POS_INF, "pos_inf_sub_pos_zero");
        // -inf + -0 = -inf
        run_test(NEG_INF, NEG_ZERO, 1'b0, 2'b00, NEG_INF, "neg_inf_add_neg_zero");
        // -inf - -0 = -inf
        run_test(NEG_INF, NEG_ZERO, 1'b1, 2'b00, NEG_INF, "neg_inf_sub_neg_zero");

        // =============================================
        // Test 9: opa is NaN encoding (quiet NaN)
        // =============================================
        // NaN + normal = NaN
        run_nan_test(POS_NAN, POS_ONE, 1'b0, 2'b00, "opa_nan_add_normal");
        // NaN - normal = NaN
        run_nan_test(POS_NAN, POS_ONE, 1'b1, 2'b00, "opa_nan_sub_normal");
        // NaN + inf = NaN
        run_nan_test(POS_NAN, POS_INF, 1'b0, 2'b00, "opa_nan_add_inf");
        // NaN + NaN = NaN
        run_nan_test(POS_NAN, NEG_NAN, 1'b0, 2'b00, "opa_nan_add_nan");

        // =============================================
        // Test 10: opb is NaN encoding (quiet NaN)
        // =============================================
        // normal + NaN = NaN
        run_nan_test(POS_ONE, POS_NAN, 1'b0, 2'b00, "opb_nan_add_normal");
        // normal - NaN = NaN
        run_nan_test(POS_ONE, POS_NAN, 1'b1, 2'b00, "opb_nan_sub_normal");
        // inf + NaN = NaN
        run_nan_test(POS_INF, POS_NAN, 1'b0, 2'b00, "opb_nan_add_inf");
        // NaN + NaN = NaN
        run_nan_test(NEG_NAN, POS_NAN, 1'b0, 2'b00, "opb_nan_add_nan");

        // =============================================
        // Test 11: Infinity with different rounding modes
        // =============================================
        // Round to nearest (00)
        run_test(POS_INF, POS_ONE, 1'b0, 2'b00, POS_INF, "inf_round_nearest");
        // Round towards zero (01)
        run_test(POS_INF, POS_ONE, 1'b0, 2'b01, POS_INF, "inf_round_zero");
        // Round towards +inf (10)
        run_test(POS_INF, POS_ONE, 1'b0, 2'b10, POS_INF, "inf_round_posinf");
        // Round towards -inf (11)
        run_test(POS_INF, POS_ONE, 1'b0, 2'b11, POS_INF, "inf_round_neginf");

        // =============================================
        // Test 12: Ready signal behavior for infinity operations
        // =============================================
        begin
            integer cyc;
            // Check that ready is asserted after an infinity operation
            @(posedge clk);
            enable <= 1;
            fpu_op <= 1'b0;
            rmode  <= 2'b00;
            opa    <= POS_INF;
            opb    <= POS_ONE;
            @(posedge clk);
            enable <= 0;
            fpu_op <= 0;
            rmode  <= 2'b00;
            opa    <= 64'h0;
            opb    <= 64'h0;

            cyc = 0;
            while (!ready && cyc < 100) begin
                @(posedge clk);
                cyc = cyc + 1;
            end

            if (cyc >= 100) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] infinity_result_ready: Timeout waiting for ready"); end
            end

            if (out !== POS_INF) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] infinity_result_ready: Output mismatch. Expected %h, got %h",
                       POS_INF, out); end
            end

            // Check that ready deasserts after result is consumed
            @(posedge clk);
            if (ready !== 1'b0) begin
                // Note: ready might stay high for one cycle or deassert immediately.
                // We'll just check that it eventually deasserts.
                // Wait a few cycles and check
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
        // Test 14: Signalling NaN (exponent all 1s, mantissa non-zero, quiet bit not set)
        // =============================================
        // The DUT should treat any NaN encoding as NaN
        run_nan_test(64'h7FF0000000000001, POS_ONE, 1'b0, 2'b00, "signaling_nan_opa");
        run_nan_test(POS_ONE, 64'h7FF0000000000001, 1'b0, 2'b00, "signaling_nan_opb");

        // =============================================
        // Test 15: Infinity with denormal numbers
        // =============================================
        // Denormal: exponent=0, mantissa non-zero
        run_test(POS_INF, 64'h0008000000000000, 1'b0, 2'b00, POS_INF, "pos_inf_add_denormal");
        run_test(NEG_INF, 64'h0008000000000000, 1'b0, 2'b00, NEG_INF, "neg_inf_add_denormal");

        // All tests passed
        $display("PASS: [REQ_SPECIAL_CASE_INFINITY]");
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

    // Helper function: convert double to real (approximate for comparison)
    function real double_to_real;
        input [63:0] bits;
        reg [10:0] exp;
        reg [51:0] mant;
        reg        sign;
        real       val;
        integer    i;
        begin
            sign = bits[63];
            exp  = bits[62:52];
            mant = bits[51:0];
            if (exp == 11'd2047) begin
                if (mant == 52'd0)
                    double_to_real = sign ? -1.0/0.0 : 1.0/0.0; // infinity
                else
                    double_to_real = 0.0/0.0; // NaN
            end else if (exp == 11'd0) begin
                // denormalized or zero
                val = 0.0;
                for (i = 0; i < 52; i = i + 1) begin
                    if (mant[51-i]) val = val + 2.0**(-i-1);
                end
                val = val * 2.0**(-1022);
                double_to_real = sign ? -val : val;
            end else begin
                val = 1.0;
                for (i = 0; i < 52; i = i + 1) begin
                    if (mant[51-i]) val = val + 2.0**(-i-1);
                end
                val = val * 2.0**(real'(exp) - 1023.0);
                double_to_real = sign ? -val : val;
            end
        end
    endfunction

    // Helper function: build double from sign, exponent, mantissa
    function [63:0] make_double;
        input        sign;
        input [10:0] exp;
        input [51:0] mant;
        begin
            make_double = {sign, exp, mant};
        end
    endfunction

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

    // Task: wait for ready signal
    task automatic wait_ready;
        integer timeout;
        begin
            timeout = 0;
            while (!ready && timeout < 100) begin
                @(posedge clk);
                timeout = timeout + 1;
            end
            if (timeout >= 100) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Timeout waiting for ready"); end
            end
        end
    endtask

    // Task: apply reset
    task automatic apply_reset;
        begin
            rst    = 1;
            enable = 0;
            fpu_op = 0;
            rmode  = 2'b00;
            opa    = 64'd0;
            opb    = 64'd0;
            @(posedge clk);
            @(posedge clk);
            rst    = 0;
            @(posedge clk);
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
        real       ra, rb, re;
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
            // a = 2.0 = 0x4000000000000000
            // b = 1.0 * 2^-52 = smallest normalized number difference
            // Actually use: a = 1.0, b = -0.9999999999999999
            // Subtraction: 1.0 - (-0.9999999999999999) = 1.9999999999999999
            // With rounding, this could overflow mantissa.
            // Let's use: a = 1.0, b = -0.9999999999999998
            // Result = 1.9999999999999998, normalized to 1.9999999999999998 * 2^0
            // Round to nearest: 2.0 = 0x4000000000000000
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

    // Task to wait for ready signal
    task wait_ready;
    begin
        // The DUT pipeline depth is not explicitly given, but from the spec
        // we know it uses a counter and count_ready. We'll wait up to 50 cycles.
        integer timeout;
        timeout = 0;
        while (!ready && timeout < 50) begin
            @(posedge clk);
            timeout = timeout + 1;
        end
        if (timeout >= 50) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Timeout waiting for ready signal"); end
        end
    end
    endtask

    // Task to start an operation
    task start_op;
        input [63:0] a;
        input [63:0] b;
        input        op;
        input [1:0]  rm;
    begin
        @(posedge clk);
        enable <= 1'b1;
        opa    <= a;
        opb    <= b;
        fpu_op <= op;
        rmode  <= rm;
        @(posedge clk);
        enable <= 1'b0;
        opa    <= 64'h0;
        opb    <= 64'h0;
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
        start_op(POS_ONE, POS_TWO, 1'b0, ROUND_NEAREST);
        wait_ready();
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
        start_op(POS_ONE, NEG_ONE, 1'b0, ROUND_NEAREST);
        // Check that ready is not asserted in the first few cycles
        repeat(2) @(posedge clk);
        if (ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output_not_ready: ready asserted too early"); end
        end
        // Now wait for ready
        wait_ready();
        if (!ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output_not_ready: ready not asserted after pipeline completion"); end
        end
        $display("PASS: output_not_ready - ready asserted only after pipeline completion");

        // =============================================
        // Test 3: infinity_output - Infinity input produces infinity output
        // =============================================
        $display("Test 3: infinity_output - Positive infinity + normal");
        apply_reset();
        start_op(POS_INF, POS_ONE, 1'b0, ROUND_NEAREST);
        wait_ready();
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
        start_op(NEG_INF, POS_ONE, 1'b0, ROUND_NEAREST);
        wait_ready();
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
        start_op(POS_INF, POS_INF, 1'b0, ROUND_NEAREST);
        wait_ready();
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
        start_op(POS_INF, POS_INF, 1'b1, ROUND_NEAREST); // subtraction
        wait_ready();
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
        start_op(POS_ONE, POS_TWO, 1'b0, ROUND_NEAREST);
        wait_ready();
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
        start_op(POS_TWO, POS_ONE, 1'b1, ROUND_NEAREST); // 2.0 - 1.0
        wait_ready();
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
        start_op(POS_ONE, POS_ZERO, 1'b0, ROUND_NEAREST);
        wait_ready();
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
        start_op(NEG_ONE, NEG_TWO, 1'b0, ROUND_NEAREST); // -1.0 + -2.0 = -3.0
        wait_ready();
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
        start_op(QNAN, POS_ONE, 1'b0, ROUND_NEAREST);
        wait_ready();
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
        start_op(QNAN, SNAN, 1'b0, ROUND_NEAREST);
        wait_ready();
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
        start_op(POS_ZERO, POS_ZERO, 1'b0, ROUND_NEAREST);
        wait_ready();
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
        start_op(POS_ZERO, NEG_ZERO, 1'b0, ROUND_NEAREST);
        wait_ready();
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
        start_op(POS_ONE, POS_TWO, 1'b0, ROUND_ZERO);
        wait_ready();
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
        start_op(POS_ONE, POS_TWO, 1'b0, ROUND_POSINF);
        wait_ready();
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
        start_op(POS_ONE, POS_TWO, 1'b0, ROUND_NEGINF);
        wait_ready();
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
        start_op(64'h7FEFFFFFFFFFFFFF, 64'h7FEFFFFFFFFFFFFF, 1'b0, ROUND_NEAREST);
        wait_ready();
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
        // Subtracting something should underflow to zero
        start_op(64'h0000000000000001, 64'h0000000000000001, 1'b1, ROUND_NEAREST);
        wait_ready();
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
        start_op(POS_ONE, POS_TWO, 1'b0, ROUND_NEAREST);
        wait_ready();
        if (out !== 64'h4008000000000000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Sequence op1: 1.0 + 2.0 != 3.0, got %h", out); end
        end
        
        // Second operation
        start_op(POS_TWO, POS_ONE, 1'b1, ROUND_NEAREST);
        wait_ready();
        if (out !== POS_ONE) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Sequence op2: 2.0 - 1.0 != 1.0, got %h", out); end
        end
        
        // Third operation with infinity
        start_op(POS_INF, POS_ONE, 1'b0, ROUND_NEAREST);
        wait_ready();
        if (!is_inf(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Sequence op3: infinity + 1.0 != infinity"); end
        end
        
        $display("PASS: Multiple operations in sequence work correctly");

        // =============================================
        // Test 11: Enable deasserted - no new operation starts
        // =============================================
        $display("Test 11: Enable deasserted after operation");
        apply_reset();
        start_op(POS_ONE, POS_TWO, 1'b0, ROUND_NEAREST);
        wait_ready();
        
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
        start_op(POS_ONE, POS_TWO, 1'b0, ROUND_NEAREST);
        // Wait a couple cycles then reset
        repeat(3) @(posedge clk);
        rst <= 1'b1;
        repeat(3) @(posedge clk);
        rst <= 1'b0;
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

    // Internal expected state tracking
    // The specification says the pipeline advances when enable is asserted,
    // and ready is asserted when the pipeline completes processing after
    // the count reaches the appropriate value.
    // From the internal signal description, there is a 'count' register
    // that manages pipeline stages and controls the ready signal timing.
    // We need to determine the pipeline depth. The internal signals include
    // fpu_op_1, fpu_op_2, fpu_op_3, fpu_op_final, and rm_1 to rm_16.
    // The presence of rm_1 through rm_16 suggests a pipeline depth of 16 stages.
    // However, the ready signal is controlled by count and count_ready.
    // We'll assume a pipeline depth of 16 based on the rm_* signals.
    // The ready should assert after 16 cycles of enable being high.
    // We'll verify this behavior.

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
        // Test 1: pipeline_disabled
        // When enable is deasserted, the pipeline should not advance.
        // ready should remain low (or deasserted).
        // ------------------------------------------------------------
        $display("Test 1: pipeline_disabled");
        enable = 0;
        // Wait a few cycles and check ready is not asserted
        repeat(20) @(posedge clk);
        if (ready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_disabled: ready asserted when enable is low."); end
        end
        $display("PASS: pipeline_disabled");

        // ------------------------------------------------------------
        // Test 2: pipeline_advance
        // Assert enable and verify that the pipeline advances.
        // We can't directly observe count, but we can observe ready
        // after the expected number of cycles.
        // We'll also check that ready is not asserted prematurely.
        // ------------------------------------------------------------
        $display("Test 2: pipeline_advance");
        // Reset to clear pipeline
        rst = 1;
        repeat(5) @(posedge clk);
        rst = 0;
        repeat(2) @(posedge clk);

        enable = 1;
        // Check that ready is not asserted in the first few cycles
        // (pipeline depth is assumed to be 16 based on rm_1..rm_16)
        // We'll check at cycle 15 (just before expected ready)
        repeat(15) @(posedge clk);
        if (ready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_advance: ready asserted too early (cycle 15)."); end
        end
        // Next cycle should assert ready
        @(posedge clk);
        if (ready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_advance: ready not asserted at expected cycle (16)."); end
        end
        $display("PASS: pipeline_advance");

        // ------------------------------------------------------------
        // Test 3: pipeline_complete
        // After ready is asserted, the pipeline has completed processing.
        // The result should be available and ready should stay high
        // as long as enable remains high (continuous pipeline).
        // ------------------------------------------------------------
        $display("Test 3: pipeline_complete");
        // ready is already high from previous test
        // Check that ready remains high while enable is high
        repeat(5) @(posedge clk);
        if (ready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_complete: ready deasserted while enable still high."); end
        end
        $display("PASS: pipeline_complete");

        // ------------------------------------------------------------
        // Test 4: pipeline_near_complete
        // Verify behavior near the completion boundary.
        // Deassert enable just before completion and check that
        // the pipeline still completes (if it was already started).
        // ------------------------------------------------------------
        $display("Test 4: pipeline_near_complete");
        // Reset pipeline
        rst = 1;
        repeat(5) @(posedge clk);
        rst = 0;
        repeat(2) @(posedge clk);

        // Start pipeline
        enable = 1;
        repeat(14) @(posedge clk); // Advance 14 cycles
        // Deassert enable just before completion
        enable = 0;
        // The pipeline should still complete because the operation
        // was already in progress. Wait for the remaining cycles.
        repeat(2) @(posedge clk);
        // Check ready after expected completion (16 cycles from start)
        if (ready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_near_complete: ready not asserted after pipeline started."); end
        end
        // After completion, if enable is low, ready should eventually deassert
        // (next cycle it might still be high due to pipeline register)
        @(posedge clk);
        // Now ready should be low because no new operation was started
        if (ready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] pipeline_near_complete: ready not deasserted after completion with enable low."); end
        end
        $display("PASS: pipeline_near_complete");

        // ------------------------------------------------------------
        // Test 5: ready_asserted
        // Verify that ready is asserted exactly when the pipeline completes.
        // We already tested this in pipeline_advance, but we'll do a more
        // thorough check with different enable patterns.
        // ------------------------------------------------------------
        $display("Test 5: ready_asserted");
        // Reset
        rst = 1;
        repeat(5) @(posedge clk);
        rst = 0;
        repeat(2) @(posedge clk);

        // Start a new operation
        enable = 1;
        // Wait exactly 15 cycles, ready should be low
        repeat(15) @(posedge clk);
        if (ready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready_asserted: ready high before completion."); end
        end
        // 16th cycle: ready should assert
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
        // and ready should go low. Since we just completed an operation,
        // ready might stay high for one more cycle due to output register.
        // Wait a few cycles and check ready goes low.
        repeat(5) @(posedge clk);
        if (ready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready_deasserted: ready still high after enable deasserted and pipeline drained."); end
        end
        $display("PASS: ready_deasserted");

        // ------------------------------------------------------------
        // Test 7: Pipeline restart after drain
        // Verify that after draining, a new enable starts a fresh pipeline.
        // ------------------------------------------------------------
        $display("Test 7: pipeline_restart");
        // ready is low, enable is low
        // Assert enable and check timing again
        enable = 1;
        repeat(15) @(posedge clk);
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
        // Verify that toggling enable does not reset the pipeline
        // (the operation should still complete if it was started).
        // ------------------------------------------------------------
        $display("Test 8: enable_toggle_during_pipeline");
        // Reset
        rst = 1;
        repeat(5) @(posedge clk);
        rst = 0;
        repeat(2) @(posedge clk);

        // Start pipeline
        enable = 1;
        repeat(5) @(posedge clk);
        // Toggle enable off and on
        enable = 0;
        repeat(2) @(posedge clk);
        enable = 1;
        // Continue waiting. The first operation should still complete
        // after 16 cycles from the initial enable.
        // We've already waited 5+2=7 cycles, need 9 more.
        repeat(8) @(posedge clk); // total 15 cycles from start
        if (ready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] enable_toggle: ready asserted too early."); end
        end
        @(posedge clk); // 16th cycle
        if (ready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] enable_toggle: ready not asserted after toggle."); end
        end
        $display("PASS: enable_toggle_during_pipeline");

        // ------------------------------------------------------------
        // Test 9: Reset during pipeline
        // Verify that reset clears the pipeline and ready goes low.
        // ------------------------------------------------------------
        $display("Test 9: reset_during_pipeline");
        // Start a new operation
        enable = 1;
        repeat(8) @(posedge clk);
        // Assert reset
        rst = 1;
        @(posedge clk);
        // Check ready is low after reset
        if (ready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] reset_during_pipeline: ready not cleared by reset."); end
        end
        // Release reset
        rst = 0;
        repeat(2) @(posedge clk);
        // Now start a new operation and verify it works
        enable = 1;
        repeat(15) @(posedge clk);
        if (ready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] reset_during_pipeline: ready asserted too early after reset."); end
        end
        @(posedge clk);
        if (ready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] reset_during_pipeline: ready not asserted after reset and new operation."); end
        end
        $display("PASS: reset_during_pipeline");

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
    tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT u_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT();
    tb_REQ_OUTPUT_GENERATION u_REQ_OUTPUT_GENERATION();
    tb_REQ_PIPELINE_CONTROL u_REQ_PIPELINE_CONTROL();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_OPERAND_DECOMPOSITION.__req_done && u_REQ_SPECIAL_CASE_INFINITY.__req_done && u_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.__req_done && u_REQ_OUTPUT_GENERATION.__req_done && u_REQ_PIPELINE_CONTROL.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
