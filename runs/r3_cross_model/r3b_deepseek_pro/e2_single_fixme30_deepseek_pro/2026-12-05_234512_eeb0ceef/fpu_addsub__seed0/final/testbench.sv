`timescale 1ns / 1ps

module tb_fpu_addsub;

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

    // Rounding mode constants
    localparam ROUND_NEAREST = 2'b00;
    localparam ROUND_ZERO    = 2'b01;
    localparam ROUND_POSINF  = 2'b10;
    localparam ROUND_NEGINF  = 2'b11;

    // Maximum pipeline depth to wait for ready (generous timeout)
    localparam int MAX_PIPELINE_CYCLES = 100;

    // Helper functions for IEEE 754 double-precision construction
    function automatic logic [63:0] make_double(input logic sign, input logic [10:0] exp, input logic [51:0] frac);
        make_double = {sign, exp, frac};
    endfunction

    function automatic logic [63:0] make_normal(input logic sign, input logic [10:0] exp, input logic [51:0] frac);
        make_normal = {sign, exp, frac};
    endfunction

    function automatic logic [63:0] make_subnormal(input logic sign, input logic [51:0] frac);
        make_subnormal = {sign, 11'd0, frac};
    endfunction

    function automatic logic [63:0] make_zero(input logic sign);
        make_zero = {sign, 11'd0, 52'd0};
    endfunction

    function automatic logic [63:0] make_inf(input logic sign);
        make_inf = {sign, 11'h7FF, 52'd0};
    endfunction

    function automatic logic [63:0] make_nan(input logic sign);
        make_nan = {sign, 11'h7FF, {1'b1, 51'd0}};
    endfunction

    function automatic logic [63:0] make_signaling_nan(input logic sign);
        make_signaling_nan = {sign, 11'h7FF, {1'b0, 51'd1}};
    endfunction

    // Extract fields from double
    function automatic logic get_sign(input logic [63:0] val);
        get_sign = val[63];
    endfunction

    function automatic logic [10:0] get_exp(input logic [63:0] val);
        get_exp = val[62:52];
    endfunction

    function automatic logic [51:0] get_frac(input logic [63:0] val);
        get_frac = val[51:0];
    endfunction

    // Check if value is NaN
    function automatic logic is_nan(input logic [63:0] val);
        logic [10:0] exp;
        logic [51:0] frac;
        exp = get_exp(val);
        frac = get_frac(val);
        is_nan = (exp == 11'h7FF) && (frac != 52'd0);
    endfunction

    // Check if value is infinity
    function automatic logic is_inf(input logic [63:0] val);
        logic [10:0] exp;
        logic [51:0] frac;
        exp = get_exp(val);
        frac = get_frac(val);
        is_inf = (exp == 11'h7FF) && (frac == 52'd0);
    endfunction

    // Check if value is zero
    function automatic logic is_zero(input logic [63:0] val);
        logic [10:0] exp;
        logic [51:0] frac;
        exp = get_exp(val);
        frac = get_frac(val);
        is_zero = (exp == 11'd0) && (frac == 52'd0);
    endfunction

    // Check if value is subnormal
    function automatic logic is_subnormal(input logic [63:0] val);
        logic [10:0] exp;
        logic [51:0] frac;
        exp = get_exp(val);
        frac = get_frac(val);
        is_subnormal = (exp == 11'd0) && (frac != 52'd0);
    endfunction

    // Check if value is normal
    function automatic logic is_normal(input logic [63:0] val);
        logic [10:0] exp;
        exp = get_exp(val);
        is_normal = (exp != 11'd0) && (exp != 11'h7FF);
    endfunction

    // Task to wait for ready with timeout and check result
    task automatic wait_ready_and_check(input logic [63:0] expected, input string msg);
        int cycle_count;
        begin
            cycle_count = 0;
            // Wait for ready with timeout
            while (ready !== 1'b1 && cycle_count < MAX_PIPELINE_CYCLES) begin
                @(posedge clk);
                cycle_count = cycle_count + 1;
            end
            if (cycle_count >= MAX_PIPELINE_CYCLES) begin
                $fatal(1, "FAIL: %s - Timeout waiting for ready (pipeline did not complete)", msg);
            end
            if (out !== expected) begin
                $fatal(1, "FAIL: %s - Expected 0x%016h, got 0x%016h", msg, expected, out);
            end
            // Wait one cycle after ready to allow deassertion
            @(posedge clk);
        end
    endtask

    // Task to apply reset and initialize DUT
    task automatic apply_reset();
        begin
            rst   <= 1'b1;
            enable <= 1'b0;
            fpu_op <= 1'b0;
            rmode  <= 2'b00;
            opa    <= 64'd0;
            opb    <= 64'd0;
            repeat (5) @(posedge clk);
            rst   <= 1'b0;
            repeat (2) @(posedge clk);
        end
    endtask

    // Task to start an operation and keep enable asserted until ready
    // The DUT uses enable as a continuous pipeline advance signal.
    // We set the operation inputs, assert enable, and wait for ready.
    // After ready, we deassert enable and clear inputs.
    task automatic start_op_and_wait(input logic op, input logic [1:0] rm, input logic [63:0] a, input logic [63:0] b);
        begin
            @(posedge clk);
            enable <= 1'b1;
            fpu_op <= op;
            rmode  <= rm;
            opa    <= a;
            opb    <= b;
            // Wait for ready while keeping enable asserted
            // The DUT pipeline advances each cycle while enable is high
            @(posedge clk);
            // Now wait for ready (enable stays high)
            while (ready !== 1'b1) begin
                @(posedge clk);
            end
            // Deassert enable after result is available
            enable <= 1'b0;
            fpu_op <= 1'b0;
            rmode  <= 2'b00;
            opa    <= 64'd0;
            opb    <= 64'd0;
        end
    endtask

    // Task to start an operation, keep enable high, wait for ready, check result
    task automatic run_op_and_check(input logic op, input logic [1:0] rm, input logic [63:0] a, input logic [63:0] b,
                                    input logic [63:0] expected, input string msg);
        begin
            start_op_and_wait(op, rm, a, b);
            // Result is available now (ready was high when we exited start_op_and_wait)
            if (out !== expected) begin
                $fatal(1, "FAIL: %s - Expected 0x%016h, got 0x%016h", msg, expected, out);
            end
            // Wait one cycle to observe ready deassertion
            @(posedge clk);
        end
    endtask

    // =============================================
    // Test cases
    // =============================================
    initial begin
        clk    = 1'b0;
        rst    = 1'b1;
        enable = 1'b0;
        fpu_op = 1'b0;
        rmode  = 2'b00;
        opa    = 64'd0;
        opb    = 64'd0;

        // Apply reset
        apply_reset();

        // --------------------------------------------------
        // [REQ_RESET] Reset tests
        // --------------------------------------------------
        $display("[REQ_RESET] Testing reset behavior");
        // After reset, ready should be 0, out should be 0
        if (ready !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] ready not 0 after reset");
        if (out !== 64'd0) $fatal(1, "FAIL: [REQ_RESET] out not 0 after reset");

        // Assert reset while enable is high
        @(posedge clk);
        enable <= 1'b1;
        fpu_op <= 1'b0;
        rmode  <= 2'b00;
        opa    <= make_normal(1'b0, 11'd1024, 52'd0);
        opb    <= make_normal(1'b0, 11'd1024, 52'd0);
        @(posedge clk);
        rst    <= 1'b1;
        @(posedge clk);
        if (ready !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] ready not 0 when reset asserted with enable");
        rst    <= 1'b0;
        @(posedge clk);
        enable <= 1'b0;

        // --------------------------------------------------
        // [REQ_SPECIAL_CASE_INFINITY] Infinity and NaN tests
        // --------------------------------------------------
        $display("[REQ_SPECIAL_CASE_INFINITY] Testing infinity cases");
        // opa infinity, opb normal
        run_op_and_check(1'b0, ROUND_NEAREST, make_inf(1'b0), make_normal(1'b0, 11'd1024, 52'd0),
                         make_inf(1'b0), "[REQ_SPECIAL_CASE_INFINITY] opa +inf, opb normal -> +inf");

        run_op_and_check(1'b0, ROUND_NEAREST, make_inf(1'b1), make_normal(1'b0, 11'd1024, 52'd0),
                         make_inf(1'b1), "[REQ_SPECIAL_CASE_INFINITY] opa -inf, opb normal -> -inf");

        // opb infinity
        run_op_and_check(1'b0, ROUND_NEAREST, make_normal(1'b0, 11'd1024, 52'd0), make_inf(1'b0),
                         make_inf(1'b0), "[REQ_SPECIAL_CASE_INFINITY] opa normal, opb +inf -> +inf");

        // both infinity same sign
        run_op_and_check(1'b0, ROUND_NEAREST, make_inf(1'b0), make_inf(1'b0),
                         make_inf(1'b0), "[REQ_SPECIAL_CASE_INFINITY] +inf + +inf -> +inf");

        run_op_and_check(1'b1, ROUND_NEAREST, make_inf(1'b0), make_inf(1'b1),
                         make_inf(1'b0), "[REQ_SPECIAL_CASE_INFINITY] +inf - -inf -> +inf");

        // both infinity opposite signs -> NaN
        run_op_and_check(1'b0, ROUND_NEAREST, make_inf(1'b0), make_inf(1'b1),
                         make_nan(1'b0), "[REQ_SPECIAL_CASE_INFINITY] +inf + -inf -> NaN");

        run_op_and_check(1'b1, ROUND_NEAREST, make_inf(1'b0), make_inf(1'b0),
                         make_nan(1'b0), "[REQ_SPECIAL_CASE_INFINITY] +inf - +inf -> NaN");

        // NaN cases
        $display("[REQ_SPECIAL_CASE_INFINITY] Testing NaN cases");
        run_op_and_check(1'b0, ROUND_NEAREST, make_nan(1'b0), make_normal(1'b0, 11'd1024, 52'd0),
                         make_nan(1'b0), "[REQ_SPECIAL_CASE_INFINITY] NaN + normal -> NaN");

        run_op_and_check(1'b0, ROUND_NEAREST, make_normal(1'b0, 11'd1024, 52'd0), make_nan(1'b0),
                         make_nan(1'b0), "[REQ_SPECIAL_CASE_INFINITY] normal + NaN -> NaN");

        run_op_and_check(1'b0, ROUND_NEAREST, make_nan(1'b0), make_nan(1'b0),
                         make_nan(1'b0), "[REQ_SPECIAL_CASE_INFINITY] NaN + NaN -> NaN");

        // Signaling NaN
        run_op_and_check(1'b0, ROUND_NEAREST, make_signaling_nan(1'b0), make_normal(1'b0, 11'd1024, 52'd0),
                         make_nan(1'b0), "[REQ_SPECIAL_CASE_INFINITY] sNaN + normal -> NaN");

        // --------------------------------------------------
        // [REQ_OPERAND_DECOMPOSITION] Normal/subnormal/zero
        // --------------------------------------------------
        $display("[REQ_OPERAND_DECOMPOSITION] Testing operand decomposition");
        // Simple addition: 1.0 + 2.0 = 3.0
        run_op_and_check(1'b0, ROUND_NEAREST, 64'h3FF0000000000000, 64'h4000000000000000,
                         64'h4008000000000000, "[REQ_OPERAND_DECOMPOSITION] 1.0 + 2.0 = 3.0");

        // Subtraction: 2.0 - 1.0 = 1.0
        run_op_and_check(1'b1, ROUND_NEAREST, 64'h4000000000000000, 64'h3FF0000000000000,
                         64'h3FF0000000000000, "[REQ_OPERAND_DECOMPOSITION] 2.0 - 1.0 = 1.0");

        // Zero operands
        run_op_and_check(1'b0, ROUND_NEAREST, make_zero(1'b0), make_zero(1'b0),
                         make_zero(1'b0), "[REQ_OPERAND_DECOMPOSITION] +0 + +0 = +0");

        run_op_and_check(1'b0, ROUND_NEAREST, make_zero(1'b0), make_zero(1'b1),
                         make_zero(1'b0), "[REQ_OPERAND_DECOMPOSITION] +0 + -0 = +0 (nearest)");

        run_op_and_check(1'b0, ROUND_NEGINF, make_zero(1'b0), make_zero(1'b1),
                         make_zero(1'b1), "[REQ_OPERAND_DECOMPOSITION] +0 + -0 = -0 (neginf)");

        // Subnormal
        run_op_and_check(1'b0, ROUND_NEAREST, 64'h0000000000000001, 64'h0000000000000001,
                         64'h0000000000000002, "[REQ_OPERAND_DECOMPOSITION] subnormal + subnormal");

        // --------------------------------------------------
        // [REQ_OPERAND_ALIGNMENT]
        // --------------------------------------------------
        $display("[REQ_OPERAND_ALIGNMENT] Testing alignment");
        // Different exponents: 1.0 + 0.5 = 1.5
        run_op_and_check(1'b0, ROUND_NEAREST, 64'h3FF0000000000000, 64'h3FE0000000000000,
                         64'h3FF8000000000000, "[REQ_OPERAND_ALIGNMENT] 1.0 + 0.5 = 1.5");

        // Large exponent difference: 1.0 + tiny = 1.0 (rounded to nearest)
        run_op_and_check(1'b0, ROUND_NEAREST, 64'h3FF0000000000000, 64'h3C30000000000000,
                         64'h3FF0000000000000, "[REQ_OPERAND_ALIGNMENT] 1.0 + tiny = 1.0 (nearest)");

        // Subtraction with alignment: 1.0 - 0.5 = 0.5
        run_op_and_check(1'b1, ROUND_NEAREST, 64'h3FF0000000000000, 64'h3FE0000000000000,
                         64'h3FE0000000000000, "[REQ_OPERAND_ALIGNMENT] 1.0 - 0.5 = 0.5");

        // --------------------------------------------------
        // [REQ_ADDITION_SUBTRACTION]
        // --------------------------------------------------
        $display("[REQ_ADDITION_SUBTRACTION] Testing addition/subtraction");
        // Addition with carry: 1.5 + 1.5 = 3.0
        run_op_and_check(1'b0, ROUND_NEAREST, 64'h3FF8000000000000, 64'h3FF8000000000000,
                         64'h4008000000000000, "[REQ_ADDITION_SUBTRACTION] 1.5 + 1.5 = 3.0");

        // Subtraction with borrow: 1.0 - 1.5 = -0.5
        run_op_and_check(1'b1, ROUND_NEAREST, 64'h3FF0000000000000, 64'h3FF8000000000000,
                         64'hBFE0000000000000, "[REQ_ADDITION_SUBTRACTION] 1.0 - 1.5 = -0.5");

        // Large magnitude difference: 1.0 - 1.0000000000000002 = -2^-52
        run_op_and_check(1'b1, ROUND_NEAREST, 64'h3FF0000000000000, 64'h3FF0000000000001,
                         64'hBCB0000000000000, "[REQ_ADDITION_SUBTRACTION] 1.0 - 1.0000000000000002 = -2^-52");

        // --------------------------------------------------
        // [REQ_ROUNDING_MODES]
        // --------------------------------------------------
        $display("[REQ_ROUNDING_MODES] Testing rounding modes");
        // Round to nearest even: 1.0 + 2^-53 -> 1.0 (LSB of 1.0 is 0)
        run_op_and_check(1'b0, ROUND_NEAREST, 64'h3FF0000000000000, 64'h3CA0000000000000,
                         64'h3FF0000000000000, "[REQ_ROUNDING_MODES] nearest even: 1.0 + 2^-53 -> 1.0");

        // Round to nearest even: 1.0000000000000002 + 2^-53 -> 1.0000000000000004 (LSB of 1.0000000000000002 is 1)
        run_op_and_check(1'b0, ROUND_NEAREST, 64'h3FF0000000000001, 64'h3CA0000000000000,
                         64'h3FF0000000000002, "[REQ_ROUNDING_MODES] nearest even: 1.0000000000000002 + 2^-53 -> 1.0000000000000004");

        // Round toward zero
        run_op_and_check(1'b0, ROUND_ZERO, 64'h3FF0000000000000, 64'h3CA0000000000000,
                         64'h3FF0000000000000, "[REQ_ROUNDING_MODES] zero: 1.0 + 2^-53 -> 1.0");

        // Round toward +inf
        run_op_and_check(1'b0, ROUND_POSINF, 64'h3FF0000000000000, 64'h3CA0000000000000,
                         64'h3FF0000000000001, "[REQ_ROUNDING_MODES] +inf: 1.0 + 2^-53 -> 1.0000000000000002");

        // Round toward -inf
        run_op_and_check(1'b0, ROUND_NEGINF, 64'h3FF0000000000000, 64'h3CA0000000000000,
                         64'h3FF0000000000000, "[REQ_ROUNDING_MODES] -inf: 1.0 + 2^-53 -> 1.0");

        // Negative numbers with rounding
        run_op_and_check(1'b0, ROUND_NEAREST, 64'hBFF0000000000000, 64'hBCA0000000000000,
                         64'hBFF0000000000001, "[REQ_ROUNDING_MODES] nearest even: -1.0 + -2^-53 -> -1.0000000000000002");

        run_op_and_check(1'b0, ROUND_POSINF, 64'hBFF0000000000000, 64'hBCA0000000000000,
                         64'hBFF0000000000000, "[REQ_ROUNDING_MODES] +inf: -1.0 + -2^-53 -> -1.0");

        run_op_and_check(1'b0, ROUND_NEGINF, 64'hBFF0000000000000, 64'hBCA0000000000000,
                         64'hBFF0000000000001, "[REQ_ROUNDING_MODES] -inf: -1.0 + -2^-53 -> -1.0000000000000002");

        // --------------------------------------------------
        // [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]
        // --------------------------------------------------
        $display("[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Testing normalization");
        // Subtraction causing cancellation: 1.0 - 0.9999999999999999 = 2^-52
        run_op_and_check(1'b1, ROUND_NEAREST, 64'h3FF0000000000000, 64'h3FEFFFFFFFFFFFFF,
                         64'h3CB0000000000000, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] 1.0 - 0.9999999999999999 = 2^-52");

        // Subtraction causing massive cancellation: 1.0 - 1.0 = +0
        run_op_and_check(1'b1, ROUND_NEAREST, 64'h3FF0000000000000, 64'h3FF0000000000000,
                         make_zero(1'b0), "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] 1.0 - 1.0 = +0");

        // --------------------------------------------------
        // [REQ_OUTPUT_GENERATION] and [REQ_PIPELINE_CONTROL]
        // --------------------------------------------------
        $display("[REQ_OUTPUT_GENERATION] Testing output generation and pipeline control");
        // Test that ready is not asserted immediately
        @(posedge clk);
        enable <= 1'b1;
        fpu_op <= 1'b0;
        rmode  <= ROUND_NEAREST;
        opa    <= 64'h3FF0000000000000;
        opb    <= 64'h3FF0000000000000;
        @(posedge clk);
        // ready should be 0 for several cycles while enable is high
        repeat (2) begin
            if (ready !== 1'b0) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready asserted too early");
            @(posedge clk);
        end
        // Wait for ready with timeout (enable stays high)
        begin
            int cycle_count;
            cycle_count = 0;
            while (ready !== 1'b1 && cycle_count < MAX_PIPELINE_CYCLES) begin
                @(posedge clk);
                cycle_count = cycle_count + 1;
            end
            if (cycle_count >= MAX_PIPELINE_CYCLES) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Timeout waiting for ready");
            end
        end
        if (out !== 64'h4000000000000000) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] 1.0 + 1.0 != 2.0");
        // Deassert enable after result
        enable <= 1'b0;
        @(posedge clk);
        // ready should deassert after enable is removed
        if (ready !== 1'b0) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] ready not deasserted after enable removed");

        // Test pipeline with back-to-back operations (enable stays high throughout)
        $display("[REQ_PIPELINE_CONTROL] Testing back-to-back operations");
        // Start first operation
        @(posedge clk);
        enable <= 1'b1;
        fpu_op <= 1'b0;
        rmode  <= ROUND_NEAREST;
        opa    <= 64'h3FF0000000000000; // 1.0
        opb    <= 64'h4000000000000000; // 2.0
        // Wait for first result
        begin
            int cycle_count;
            cycle_count = 0;
            while (ready !== 1'b1 && cycle_count < MAX_PIPELINE_CYCLES) begin
                @(posedge clk);
                cycle_count = cycle_count + 1;
            end
            if (cycle_count >= MAX_PIPELINE_CYCLES) begin
                $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] Timeout waiting for first result in back-to-back");
            end
        end
        if (out !== 64'h4008000000000000) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] first op: 1.0+2.0 != 3.0");
        // Start second operation immediately (enable is still high)
        @(posedge clk);
        fpu_op <= 1'b1;
        rmode  <= ROUND_NEAREST;
        opa    <= 64'h4008000000000000; // 3.0
        opb    <= 64'h3FF0000000000000; // 1.0
        // Wait for second result
        begin
            int cycle_count;
            cycle_count = 0;
            while (ready !== 1'b1 && cycle_count < MAX_PIPELINE_CYCLES) begin
                @(posedge clk);
                cycle_count = cycle_count + 1;
            end
            if (cycle_count >= MAX_PIPELINE_CYCLES) begin
                $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] Timeout waiting for second result in back-to-back");
            end
        end
        if (out !== 64'h4000000000000000) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] second op: 3.0-1.0 != 2.0");
        enable <= 1'b0;
        @(posedge clk);

        // Test enable deassertion during operation (pipeline should still complete)
        $display("[REQ_PIPELINE_CONTROL] Testing enable deassertion");
        @(posedge clk);
        enable <= 1'b1;
        fpu_op <= 1'b0;
        rmode  <= ROUND_NEAREST;
        opa    <= 64'h3FF0000000000000;
        opb    <= 64'h3FF0000000000000;
        @(posedge clk);
        // Deassert enable early, but the operation should have been latched
        enable <= 1'b0;
        // Wait for ready
        begin
            int cycle_count;
            cycle_count = 0;
            while (ready !== 1'b1 && cycle_count < MAX_PIPELINE_CYCLES) begin
                @(posedge clk);
                cycle_count = cycle_count + 1;
            end
            if (cycle_count >= MAX_PIPELINE_CYCLES) begin
                $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] Timeout waiting for ready after enable deassertion");
            end
        end
        if (out !== 64'h4000000000000000) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] enable deasserted, result wrong");

        // --------------------------------------------------
        // Additional corner cases
        // --------------------------------------------------
        $display("Testing additional corner cases");

        // Overflow to infinity: max normal + max normal = infinity
        run_op_and_check(1'b0, ROUND_NEAREST, 64'h7FEFFFFFFFFFFFFF, 64'h7FEFFFFFFFFFFFFF,
                         make_inf(1'b0), "Overflow: max + max -> +inf");

        // Subnormal + subnormal = subnormal
        run_op_and_check(1'b0, ROUND_NEAREST, 64'h0000000000000001, 64'h0000000000000001,
                         64'h0000000000000002, "Subnormal + subnormal = subnormal");

        // Test with different signs and rounding modes
        run_op_and_check(1'b0, ROUND_POSINF, 64'h3FF0000000000000, 64'hBFE0000000000000,
                         64'h3FE0000000000000, "1.0 + (-0.5) = 0.5");

        run_op_and_check(1'b1, ROUND_NEGINF, 64'h3FF0000000000000, 64'h3FE0000000000000,
                         64'h3FE0000000000000, "1.0 - 0.5 = 0.5");

        // Test with zero exponent (subnormal) and non-zero exponent
        run_op_and_check(1'b0, ROUND_NEAREST, 64'h0000000000000001, 64'h3FF0000000000000,
                         64'h3FF0000000000000, "subnormal + 1.0 = 1.0");

        // Test subtraction resulting in negative zero
        run_op_and_check(1'b1, ROUND_NEGINF, 64'h3FF0000000000000, 64'h3FF0000000000000,
                         make_zero(1'b1), "1.0 - 1.0 with round to -inf = -0");

        // Test with signaling NaN (should produce quiet NaN)
        run_op_and_check(1'b0, ROUND_NEAREST, 64'h7FF0000000000001, 64'h3FF0000000000000,
                         make_nan(1'b0), "sNaN + normal -> qNaN");

        // Test infinity arithmetic with subtraction
        run_op_and_check(1'b1, ROUND_NEAREST, make_inf(1'b0), make_normal(1'b0, 11'd1024, 52'd0),
                         make_inf(1'b0), "+inf - normal = +inf");

        run_op_and_check(1'b1, ROUND_NEAREST, make_normal(1'b0, 11'd1024, 52'd0), make_inf(1'b0),
                         make_inf(1'b1), "normal - +inf = -inf");

        // Test all rounding modes with exact result
        run_op_and_check(1'b0, ROUND_ZERO, 64'h3FF0000000000000, 64'h4000000000000000,
                         64'h4008000000000000, "Exact result with round to zero");
        run_op_and_check(1'b0, ROUND_POSINF, 64'h3FF0000000000000, 64'h4000000000000000,
                         64'h4008000000000000, "Exact result with round to +inf");
        run_op_and_check(1'b0, ROUND_NEGINF, 64'h3FF0000000000000, 64'h4000000000000000,
                         64'h4008000000000000, "Exact result with round to -inf");

        // --------------------------------------------------
        // All tests passed
        // --------------------------------------------------
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
