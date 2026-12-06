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

    // Helper function: extract sign bit from 64-bit double
    function automatic logic get_sign(input [63:0] val);
        get_sign = val[63];
    endfunction

    // Helper function: extract exponent from 64-bit double
    function automatic logic [10:0] get_exp(input [63:0] val);
        get_exp = val[62:52];
    endfunction

    // Helper function: extract mantissa from 64-bit double
    function automatic logic [51:0] get_mant(input [63:0] val);
        get_mant = val[51:0];
    endfunction

    // Helper function: check if value is NaN (quiet or signaling)
    function automatic logic is_nan(input [63:0] val);
        is_nan = (get_exp(val) == 11'h7FF) && (get_mant(val) != 52'h0);
    endfunction

    // Helper function: check if value is infinity
    function automatic logic is_inf(input [63:0] val);
        is_inf = (get_exp(val) == 11'h7FF) && (get_mant(val) == 52'h0);
    endfunction

    // Helper function: check if value is zero (positive or negative)
    function automatic logic is_zero(input [63:0] val);
        is_zero = (get_exp(val) == 11'h000) && (get_mant(val) == 52'h0);
    endfunction

    // Helper function: check if value is subnormal
    function automatic logic is_subnormal(input [63:0] val);
        is_subnormal = (get_exp(val) == 11'h000) && (get_mant(val) != 52'h0);
    endfunction

    // Helper function: check if value is normal
    function automatic logic is_normal(input [63:0] val);
        logic [10:0] e;
        e = get_exp(val);
        is_normal = (e != 11'h000) && (e != 11'h7FF);
    endfunction

    // Helper function: check if output is a valid IEEE 754 double (not X or Z)
    function automatic logic is_valid_double(input [63:0] val);
        is_valid_double = (^val === 1'bx) ? 1'b0 : 1'b1;
    endfunction

    // Task: apply reset
    task automatic apply_reset;
        rst    = 1'b1;
        enable = 1'b0;
        fpu_op = 1'b0;
        rmode  = 2'b00;
        opa    = 64'h0;
        opb    = 64'h0;
        @(posedge clk);
        rst    = 1'b0;
        @(posedge clk);
    endtask

    // Task: start an operation and wait for ready
    task automatic run_operation(
        input logic        op_sel,
        input logic [1:0]  rnd,
        input logic [63:0] a,
        input logic [63:0] b
    );
        @(posedge clk);
        enable <= 1'b1;
        fpu_op <= op_sel;
        rmode  <= rnd;
        opa    <= a;
        opb    <= b;
        @(posedge clk);
        enable <= 1'b0;
        // Wait for ready with timeout
        repeat (100) begin
            if (ready) break;
            @(posedge clk);
        end
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Timeout waiting for ready");
        end
    endtask

    // Task: verify that output is a valid IEEE 754 double
    task automatic check_output_valid(input string scenario);
        if (!is_valid_double(out)) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: Output contains X or Z: %h", scenario, out);
        end
    endtask

    // Task: verify NaN result
    task automatic check_nan_result(input string scenario);
        if (!is_nan(out)) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: Expected NaN, got %h (exp=%h, mant=%h)",
                   scenario, out, get_exp(out), get_mant(out));
        end
    endtask

    // Task: verify infinity result with expected sign
    task automatic check_inf_result(input string scenario, input logic expected_sign);
        if (!is_inf(out)) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: Expected infinity, got %h", scenario, out);
        end
        if (get_sign(out) !== expected_sign) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: Expected infinity sign %b, got %b",
                   scenario, expected_sign, get_sign(out));
        end
    endtask

    // Task: verify zero result
    task automatic check_zero_result(input string scenario);
        if (!is_zero(out)) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: Expected zero, got %h", scenario, out);
        end
    endtask

    // Task: verify result is normal
    task automatic check_normal_result(input string scenario);
        if (!is_normal(out) && !is_zero(out)) begin
            // Subnormal is also acceptable for underflow cases
            if (!is_subnormal(out)) begin
                $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: Expected normal/subnormal result, got %h (exp=%h)",
                       scenario, out, get_exp(out));
            end
        end
    endtask

    // Task: verify that result sign matches expected for simple cases
    task automatic check_result_sign(input string scenario, input logic expected_sign);
        if (get_sign(out) !== expected_sign) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] %s: Expected sign %b, got %b",
                   scenario, expected_sign, get_sign(out));
        end
    endtask

    // Main test sequence
    initial begin
        // Test vectors built with direct concatenation
        logic [63:0] normal_pos;      // 2.0
        logic [63:0] normal_neg;      // -2.0
        logic [63:0] normal_small;    // 1.0
        logic [63:0] normal_large;    // 4.0
        logic [63:0] subnormal_pos;   // smallest positive subnormal
        logic [63:0] subnormal_neg;   // smallest negative subnormal
        logic [63:0] zero_pos;
        logic [63:0] zero_neg;
        logic [63:0] max_exp_pos;
        logic [63:0] max_exp_neg;
        logic [63:0] inf_pos;
        logic [63:0] inf_neg;
        logic [63:0] nan_quiet;
        logic [63:0] nan_signaling;

        // Rounding modes
        logic [1:0] rmode_rn;  // round to nearest even
        logic [1:0] rmode_rz;  // round towards zero
        logic [1:0] rmode_ri;  // round towards +inf
        logic [1:0] rmode_rd;  // round towards -inf

        // Initialize test vectors
        normal_pos    = {1'b0, 11'd1024, 52'h0};           // 2.0
        normal_neg    = {1'b1, 11'd1024, 52'h0};           // -2.0
        normal_small  = {1'b0, 11'd1023, 52'h0};           // 1.0
        normal_large  = {1'b0, 11'd1025, 52'h0};           // 4.0
        subnormal_pos = {1'b0, 11'h000, 52'h1};            // smallest positive subnormal
        subnormal_neg = {1'b1, 11'h000, 52'h1};            // smallest negative subnormal
        zero_pos      = 64'h0000000000000000;
        zero_neg      = 64'h8000000000000000;
        max_exp_pos   = {1'b0, 11'h7FE, {52{1'b1}}};
        max_exp_neg   = {1'b1, 11'h7FE, {52{1'b1}}};
        inf_pos       = {1'b0, 11'h7FF, 52'h0};
        inf_neg       = {1'b1, 11'h7FF, 52'h0};
        nan_quiet     = {1'b0, 11'h7FF, 52'h8000000000000};  // quiet NaN
        nan_signaling = {1'b0, 11'h7FF, 52'h4000000000000};  // signaling NaN

        // Initialize rounding modes
        rmode_rn = 2'b00;
        rmode_rz = 2'b01;
        rmode_ri = 2'b10;
        rmode_rd = 2'b11;

        clk = 1'b0;
        apply_reset();

        $display("==============================================");
        $display("Starting REQ_OPERAND_DECOMPOSITION tests...");
        $display("==============================================");

        // =============================================
        // Scenario: addition_mode
        // =============================================
        $display("Test: addition_mode with normal operands");
        run_operation(1'b0, rmode_rn, normal_small, normal_small);
        check_output_valid("addition_mode");
        check_normal_result("addition_mode");

        // =============================================
        // Scenario: subtraction_mode
        // =============================================
        $display("Test: subtraction_mode with normal operands");
        run_operation(1'b1, rmode_rn, normal_pos, normal_small);
        check_output_valid("subtraction_mode");
        check_normal_result("subtraction_mode");

        // =============================================
        // Scenario: equal_exponents
        // =============================================
        $display("Test: equal_exponents");
        run_operation(1'b0, rmode_rn, normal_small, normal_small);
        check_output_valid("equal_exponents");
        check_normal_result("equal_exponents");

        // =============================================
        // Scenario: different_exponents
        // =============================================
        $display("Test: different_exponents");
        run_operation(1'b0, rmode_rn, normal_large, normal_small);
        check_output_valid("different_exponents");
        check_normal_result("different_exponents");

        // =============================================
        // Scenario: zero_exponent_a (subnormal opa)
        // =============================================
        $display("Test: zero_exponent_a (subnormal opa)");
        run_operation(1'b0, rmode_rn, subnormal_pos, normal_small);
        check_output_valid("zero_exponent_a");
        check_normal_result("zero_exponent_a");

        // =============================================
        // Scenario: zero_exponent_b (subnormal opb)
        // =============================================
        $display("Test: zero_exponent_b (subnormal opb)");
        run_operation(1'b0, rmode_rn, normal_small, subnormal_pos);
        check_output_valid("zero_exponent_b");
        check_normal_result("zero_exponent_b");

        // =============================================
        // Scenario: max_exponent_a
        // =============================================
        $display("Test: max_exponent_a");
        run_operation(1'b0, rmode_rn, max_exp_pos, normal_small);
        check_output_valid("max_exponent_a");
        check_normal_result("max_exponent_a");

        // =============================================
        // Scenario: max_exponent_b
        // =============================================
        $display("Test: max_exponent_b");
        run_operation(1'b0, rmode_rn, normal_small, max_exp_pos);
        check_output_valid("max_exponent_b");
        check_normal_result("max_exponent_b");

        // =============================================
        // Scenario: opa_zero
        // =============================================
        $display("Test: opa_zero");
        run_operation(1'b0, rmode_rn, zero_pos, normal_small);
        check_output_valid("opa_zero");
        // opa=0, opb=1.0 => result should be 1.0
        if (out !== normal_small) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] opa_zero: Expected %h, got %h", normal_small, out);
        end

        // =============================================
        // Scenario: opa_subnormal
        // =============================================
        $display("Test: opa_subnormal");
        run_operation(1'b0, rmode_rn, subnormal_pos, normal_small);
        check_output_valid("opa_subnormal");
        check_normal_result("opa_subnormal");

        // =============================================
        // Scenario: opa_normal
        // =============================================
        $display("Test: opa_normal");
        run_operation(1'b0, rmode_rn, normal_pos, normal_small);
        check_output_valid("opa_normal");
        check_normal_result("opa_normal");

        // =============================================
        // Scenario: opb_zero
        // =============================================
        $display("Test: opb_zero");
        run_operation(1'b0, rmode_rn, normal_small, zero_pos);
        check_output_valid("opb_zero");
        // opa=1.0, opb=0 => result should be 1.0
        if (out !== normal_small) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] opb_zero: Expected %h, got %h", normal_small, out);
        end

        // =============================================
        // Scenario: opb_subnormal
        // =============================================
        $display("Test: opb_subnormal");
        run_operation(1'b0, rmode_rn, normal_small, subnormal_pos);
        check_output_valid("opb_subnormal");
        check_normal_result("opb_subnormal");

        // =============================================
        // Scenario: opb_normal
        // =============================================
        $display("Test: opb_normal");
        run_operation(1'b0, rmode_rn, normal_small, normal_pos);
        check_output_valid("opb_normal");
        check_normal_result("opb_normal");

        // =============================================
        // Additional: subtraction with subnormal
        // =============================================
        $display("Test: subtraction with subnormal");
        run_operation(1'b1, rmode_rn, normal_small, subnormal_pos);
        check_output_valid("sub_subnormal");
        check_normal_result("sub_subnormal");

        // =============================================
        // Additional: subtraction with zero
        // =============================================
        $display("Test: subtraction with zero");
        run_operation(1'b1, rmode_rn, normal_small, zero_pos);
        check_output_valid("sub_zero");
        if (out !== normal_small) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] sub_zero: Expected %h, got %h", normal_small, out);
        end

        // =============================================
        // Additional: subtraction with max exponent
        // =============================================
        $display("Test: subtraction with max exponent");
        run_operation(1'b1, rmode_rn, max_exp_pos, normal_small);
        check_output_valid("sub_max_exp");
        check_normal_result("sub_max_exp");

        // =============================================
        // Rounding mode propagation tests
        // =============================================
        $display("Test: round towards zero");
        run_operation(1'b0, rmode_rz, normal_small, normal_small);
        check_output_valid("rmode_rz");
        check_normal_result("rmode_rz");

        $display("Test: round towards +inf");
        run_operation(1'b0, rmode_ri, normal_small, normal_small);
        check_output_valid("rmode_ri");
        check_normal_result("rmode_ri");

        $display("Test: round towards -inf");
        run_operation(1'b0, rmode_rd, normal_small, normal_small);
        check_output_valid("rmode_rd");
        check_normal_result("rmode_rd");

        // =============================================
        // NaN propagation tests
        // =============================================
        $display("Test: NaN propagation (opa NaN)");
        run_operation(1'b0, rmode_rn, nan_quiet, normal_small);
        check_output_valid("nan_opa");
        check_nan_result("nan_opa");

        $display("Test: NaN propagation (opb NaN)");
        run_operation(1'b0, rmode_rn, normal_small, nan_quiet);
        check_output_valid("nan_opb");
        check_nan_result("nan_opb");

        $display("Test: NaN propagation (signaling NaN)");
        run_operation(1'b0, rmode_rn, nan_signaling, normal_small);
        check_output_valid("nan_signaling");
        check_nan_result("nan_signaling");

        // =============================================
        // Infinity handling tests
        // =============================================
        $display("Test: Infinity + normal");
        run_operation(1'b0, rmode_rn, inf_pos, normal_small);
        check_output_valid("inf_add_normal");
        check_inf_result("inf_add_normal", 1'b0);

        $display("Test: Normal + infinity");
        run_operation(1'b0, rmode_rn, normal_small, inf_pos);
        check_output_valid("normal_add_inf");
        check_inf_result("normal_add_inf", 1'b0);

        $display("Test: +inf + +inf");
        run_operation(1'b0, rmode_rn, inf_pos, inf_pos);
        check_output_valid("inf_add_inf_same");
        check_inf_result("inf_add_inf_same", 1'b0);

        $display("Test: +inf + -inf (should be NaN)");
        run_operation(1'b0, rmode_rn, inf_pos, inf_neg);
        check_output_valid("inf_add_inf_opp");
        check_nan_result("inf_add_inf_opp");

        $display("Test: +inf - +inf (should be NaN)");
        run_operation(1'b1, rmode_rn, inf_pos, inf_pos);
        check_output_valid("inf_sub_inf_same");
        check_nan_result("inf_sub_inf_same");

        $display("Test: +inf - -inf");
        run_operation(1'b1, rmode_rn, inf_pos, inf_neg);
        check_output_valid("inf_sub_inf_opp");
        check_inf_result("inf_sub_inf_opp", 1'b0);

        // =============================================
        // Zero handling tests
        // =============================================
        $display("Test: Zero + Zero");
        run_operation(1'b0, rmode_rn, zero_pos, zero_pos);
        check_output_valid("zero_plus_zero");
        check_zero_result("zero_plus_zero");

        $display("Test: Zero - Zero");
        run_operation(1'b1, rmode_rn, zero_pos, zero_pos);
        check_output_valid("zero_minus_zero");
        check_zero_result("zero_minus_zero");

        $display("Test: +0 + -0");
        run_operation(1'b0, rmode_rn, zero_pos, zero_neg);
        check_output_valid("pzero_add_nzero");
        check_zero_result("pzero_add_nzero");

        // =============================================
        // Negative operand tests
        // =============================================
        $display("Test: Negative + Positive");
        run_operation(1'b0, rmode_rn, normal_neg, normal_pos);
        check_output_valid("neg_add_pos");
        check_zero_result("neg_add_pos");  // -2.0 + 2.0 = 0

        $display("Test: Negative - Negative");
        run_operation(1'b1, rmode_rn, normal_neg, normal_neg);
        check_output_valid("neg_sub_neg");
        check_zero_result("neg_sub_neg");  // -2.0 - (-2.0) = 0

        // =============================================
        // Subnormal + Subnormal
        // =============================================
        $display("Test: Subnormal + Subnormal");
        run_operation(1'b0, rmode_rn, subnormal_pos, subnormal_pos);
        check_output_valid("sub_add_sub");
        // Result should be valid (may be subnormal or normal after rounding)
        if (!is_valid_double(out)) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] sub_add_sub: Invalid output");
        end

        // =============================================
        // Max exponent + Max exponent (should overflow to infinity)
        // =============================================
        $display("Test: Max exponent + Max exponent");
        run_operation(1'b0, rmode_rn, max_exp_pos, max_exp_pos);
        check_output_valid("max_add_max");
        // Should overflow to +infinity
        check_inf_result("max_add_max", 1'b0);

        // =============================================
        // Negative zero tests
        // =============================================
        $display("Test: Negative zero operand");
        run_operation(1'b0, rmode_rn, zero_neg, normal_small);
        check_output_valid("neg_zero_add");
        if (out !== normal_small) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] neg_zero_add: Expected %h, got %h", normal_small, out);
        end

        // =============================================
        // Negative infinity tests
        // =============================================
        $display("Test: Negative infinity + normal");
        run_operation(1'b0, rmode_rn, inf_neg, normal_small);
        check_output_valid("neginf_add_normal");
        check_inf_result("neginf_add_normal", 1'b1);

        // =============================================
        // Subtraction producing negative result
        // =============================================
        $display("Test: Subtraction producing negative result");
        run_operation(1'b1, rmode_rn, normal_small, normal_pos);
        check_output_valid("sub_neg_result");
        check_result_sign("sub_neg_result", 1'b1);  // 1.0 - 2.0 = -1.0

        // =============================================
        // Verify ready signal behavior
        // =============================================
        $display("Test: ready signal deasserts after operation starts");
        @(posedge clk);
        enable <= 1'b1;
        fpu_op <= 1'b0;
        rmode  <= rmode_rn;
        opa    <= normal_small;
        opb    <= normal_small;
        @(posedge clk);
        enable <= 1'b0;
        // ready should eventually assert
        repeat (100) begin
            if (ready) break;
            @(posedge clk);
        end
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] ready_timeout: ready did not assert");
        end
        // After result is consumed, check that ready stays high until next enable
        @(posedge clk);
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] ready_hold: ready deasserted prematurely");
        end

        $display("==============================================");
        $display("PASS: [REQ_OPERAND_DECOMPOSITION]");
        $display("==============================================");
        $finish;
    end

endmodule
