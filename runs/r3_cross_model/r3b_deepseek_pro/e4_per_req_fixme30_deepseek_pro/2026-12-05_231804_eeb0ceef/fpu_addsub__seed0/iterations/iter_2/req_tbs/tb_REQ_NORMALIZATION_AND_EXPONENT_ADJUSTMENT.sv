module tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT;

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

    // IEEE 754 double-precision constants
    localparam [63:0] POS_INF      = 64'h7FF0000000000000;
    localparam [63:0] NEG_INF      = 64'hFFF0000000000000;
    localparam [63:0] POS_ZERO     = 64'h0000000000000000;
    localparam [63:0] NEG_ZERO     = 64'h8000000000000000;
    localparam [63:0] MAX_FINITE   = 64'h7FEFFFFFFFFFFFFF;
    localparam [63:0] NEG_MAX_FIN  = 64'hFFEFFFFFFFFFFFFF;

    // Helper function: extract sign bit
    function automatic get_sign(input [63:0] val);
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

    // Helper function: check if value is NaN
    function automatic is_nan(input [63:0] val);
        logic [10:0] exp;
        logic [51:0] mant;
        exp = get_exp(val);
        mant = get_mant(val);
        is_nan = (exp == 11'h7FF) && (mant != 52'h0);
    endfunction

    // Helper function: check if value is infinity
    function automatic is_inf(input [63:0] val);
        logic [10:0] exp;
        logic [51:0] mant;
        exp = get_exp(val);
        mant = get_mant(val);
        is_inf = (exp == 11'h7FF) && (mant == 52'h0);
    endfunction

    // Helper function: check if value is zero
    function automatic is_zero(input [63:0] val);
        logic [10:0] exp;
        logic [51:0] mant;
        exp = get_exp(val);
        mant = get_mant(val);
        is_zero = (exp == 11'h000) && (mant == 52'h0);
    endfunction

    // Helper function: convert real to 64-bit vector
    function [63:0] double2bits(input real val);
        double2bits = $realtobits(val);
    endfunction

    // Helper function: convert 64-bit vector to real
    function real bits2double(input [63:0] bits);
        bits2double = $bitstoreal(bits);
    endfunction

    // Task: apply reset
    task apply_reset();
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;
        @(posedge clk);
        rst = 0;
        @(posedge clk);
    endtask

    // Task: wait for ready signal with timeout
    task wait_ready();
        int timeout;
        timeout = 0;
        while (!ready && timeout < 200) begin
            @(posedge clk);
            timeout = timeout + 1;
        end
        if (timeout >= 200) begin
            $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Timeout waiting for ready signal");
        end
    endtask

    // Task: perform operation and check result (exact bit match)
    // Keeps enable asserted for multiple cycles to allow pipeline to latch inputs
    task perform_op_and_check_exact(
        input [63:0] a,
        input [63:0] b,
        input        op,
        input [1:0]  rnd,
        input [63:0] expected,
        input string scenario
    );
        int cycle_count;
        @(posedge clk);
        enable   = 1;
        fpu_op   = op;
        rmode    = rnd;
        opa      = a;
        opb      = b;

        // Keep enable asserted for at least 3 cycles to ensure pipeline latches inputs
        for (cycle_count = 0; cycle_count < 3; cycle_count = cycle_count + 1) begin
            @(posedge clk);
        end
        enable = 0;

        // Wait for result
        wait_ready();

        // Check for unknown output
        if ($isunknown(out)) begin
            $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Output is unknown (x)", scenario);
        end

        if (is_nan(expected)) begin
            if (!is_nan(out)) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Expected NaN, got %h", scenario, out);
            end
        end else if (is_inf(expected)) begin
            if (out !== expected) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Expected %h, got %h", scenario, expected, out);
            end
        end else if (is_zero(expected)) begin
            if (!is_zero(out)) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Expected zero, got %h", scenario, out);
            end
        end else begin
            if (out !== expected) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Expected %h, got %h", scenario, expected, out);
            end
        end
        $display("  PASS: %s", scenario);
    endtask

    // Task: perform operation and check result with real tolerance
    // Keeps enable asserted for multiple cycles to allow pipeline to latch inputs
    task perform_op_and_check_real(
        input [63:0] a,
        input [63:0] b,
        input        op,
        input [1:0]  rnd,
        input [63:0] expected,
        input string scenario
    );
        real real_expected, real_result;
        real tolerance;
        int cycle_count;

        @(posedge clk);
        enable   = 1;
        fpu_op   = op;
        rmode    = rnd;
        opa      = a;
        opb      = b;

        // Keep enable asserted for at least 3 cycles
        for (cycle_count = 0; cycle_count < 3; cycle_count = cycle_count + 1) begin
            @(posedge clk);
        end
        enable = 0;

        // Wait for result
        wait_ready();

        // Check for unknown output
        if ($isunknown(out)) begin
            $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Output is unknown (x)", scenario);
        end

        if (is_nan(expected)) begin
            if (!is_nan(out)) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Expected NaN, got %h", scenario, out);
            end
        end else if (is_inf(expected)) begin
            if (out !== expected) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Expected %h, got %h", scenario, expected, out);
            end
        end else begin
            real_expected = bits2double(expected);
            real_result   = bits2double(out);
            tolerance     = 1.0e-15;
            if (real_expected != 0.0) begin
                if (real_result == 0.0 || $abs((real_result - real_expected) / real_expected) > tolerance) begin
                    $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Expected %h (%e), got %h (%e)",
                           scenario, expected, real_expected, out, real_result);
                end
            end else begin
                if (real_result != 0.0) begin
                    $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Expected %h (0.0), got %h (%e)",
                           scenario, expected, out, real_result);
                end
            end
        end
        $display("  PASS: %s", scenario);
    endtask

    // =========================================================================
    // Test scenarios
    // =========================================================================
    initial begin
        // Initialize
        clk    = 0;
        rst    = 0;
        enable = 0;
        fpu_op = 0;
        rmode  = 2'b00;
        opa    = 64'h0;
        opb    = 64'h0;

        // Apply reset
        apply_reset();

        $display("=== Testing REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT ===");

        // ---------------------------------------------------------------------
        // Scenario: addition_result - Basic addition with normalization
        // 1.5 + 2.5 = 4.0
        // ---------------------------------------------------------------------
        perform_op_and_check_exact(
            double2bits(1.5),
            double2bits(2.5),
            1'b0,           // addition
            2'b00,          // round to nearest even
            double2bits(4.0),
            "addition_result: 1.5 + 2.5 = 4.0"
        );

        // ---------------------------------------------------------------------
        // Scenario: subtraction_result - Basic subtraction with normalization
        // 5.0 - 3.0 = 2.0
        // ---------------------------------------------------------------------
        perform_op_and_check_exact(
            double2bits(5.0),
            double2bits(3.0),
            1'b1,           // subtraction
            2'b00,          // round to nearest even
            double2bits(2.0),
            "subtraction_result: 5.0 - 3.0 = 2.0"
        );

        // ---------------------------------------------------------------------
        // Scenario: sum_round_overflow - Addition causing mantissa overflow
        // requiring exponent adjustment
        // 1.5 + 1.5 = 3.0 (mantissa overflow, exponent adjusted from 0 to 1)
        // ---------------------------------------------------------------------
        perform_op_and_check_exact(
            double2bits(1.5),
            double2bits(1.5),
            1'b0,           // addition
            2'b00,          // round to nearest even
            double2bits(3.0),
            "sum_round_overflow: 1.5 + 1.5 = 3.0 (mantissa overflow, exponent adjusted)"
        );

        // ---------------------------------------------------------------------
        // Scenario: no_sum_round_overflow - Addition without mantissa overflow
        // 1.0 + 0.5 = 1.5 (no mantissa overflow)
        // ---------------------------------------------------------------------
        perform_op_and_check_exact(
            double2bits(1.0),
            double2bits(0.5),
            1'b0,           // addition
            2'b00,          // round to nearest even
            double2bits(1.5),
            "no_sum_round_overflow: 1.0 + 0.5 = 1.5 (no mantissa overflow)"
        );

        // ---------------------------------------------------------------------
        // Scenario: diff_round_overflow - Subtraction causing mantissa underflow
        // requiring normalization shift and exponent adjustment
        // 1.0 - 0.75 = 0.25 (requires left shift normalization)
        // ---------------------------------------------------------------------
        perform_op_and_check_exact(
            double2bits(1.0),
            double2bits(0.75),
            1'b1,           // subtraction
            2'b00,          // round to nearest even
            double2bits(0.25),
            "diff_round_overflow: 1.0 - 0.75 = 0.25 (mantissa underflow, exponent adjusted)"
        );

        // ---------------------------------------------------------------------
        // Scenario: no_diff_round_overflow - Subtraction without requiring
        // significant normalization shift
        // 3.0 - 1.0 = 2.0 (no significant normalization needed)
        // ---------------------------------------------------------------------
        perform_op_and_check_exact(
            double2bits(3.0),
            double2bits(1.0),
            1'b1,           // subtraction
            2'b00,          // round to nearest even
            double2bits(2.0),
            "no_diff_round_overflow: 3.0 - 1.0 = 2.0 (no significant normalization)"
        );

        // ---------------------------------------------------------------------
        // Scenario: addition with very different exponents
        // large + tiny = large (exponent alignment)
        // ---------------------------------------------------------------------
        perform_op_and_check_real(
            double2bits(1.0e10),
            double2bits(1.0e-10),
            1'b0,           // addition
            2'b00,          // round to nearest even
            double2bits(1.0e10 + 1.0e-10),
            "addition_result: large + tiny = large (exponent alignment)"
        );

        // ---------------------------------------------------------------------
        // Scenario: subtraction resulting in very small number
        // Very close numbers subtraction (normalization shift)
        // ---------------------------------------------------------------------
        perform_op_and_check_real(
            double2bits(1.000000000000001),
            double2bits(1.000000000000000),
            1'b1,           // subtraction
            2'b00,          // round to nearest even
            double2bits(1.000000000000001 - 1.000000000000000),
            "diff_round_overflow: very close numbers subtraction (normalization shift)"
        );

        // ---------------------------------------------------------------------
        // Scenario: addition with negative numbers
        // -3.5 + 1.5 = -2.0
        // ---------------------------------------------------------------------
        perform_op_and_check_exact(
            double2bits(-3.5),
            double2bits(1.5),
            1'b0,           // addition
            2'b00,          // round to nearest even
            double2bits(-2.0),
            "addition_result: -3.5 + 1.5 = -2.0"
        );

        // ---------------------------------------------------------------------
        // Scenario: subtraction with negative numbers
        // -1.0 - (-3.0) = 2.0
        // ---------------------------------------------------------------------
        perform_op_and_check_exact(
            double2bits(-1.0),
            double2bits(-3.0),
            1'b1,           // subtraction
            2'b00,          // round to nearest even
            double2bits(2.0),
            "subtraction_result: -1.0 - (-3.0) = 2.0"
        );

        // ---------------------------------------------------------------------
        // Scenario: sum overflow to infinity
        // Max finite + Max finite = +Infinity
        // ---------------------------------------------------------------------
        perform_op_and_check_exact(
            MAX_FINITE,
            MAX_FINITE,
            1'b0,           // addition
            2'b00,          // round to nearest even
            POS_INF,
            "sum_round_overflow: overflow to infinity"
        );

        // ---------------------------------------------------------------------
        // Scenario: subtraction causing cancellation and requiring normalization
        // 1.000000000000001 - 1.000000000000000 = very small positive
        // ---------------------------------------------------------------------
        perform_op_and_check_real(
            double2bits(1.000000000000001),
            double2bits(1.000000000000000),
            1'b1,           // subtraction
            2'b00,          // round to nearest even
            double2bits(1.000000000000001 - 1.000000000000000),
            "diff_round_overflow: cancellation requiring left shift"
        );

        // ---------------------------------------------------------------------
        // Scenario: sum_round_overflow with round towards zero
        // 1.5 + 1.5 = 3.0
        // ---------------------------------------------------------------------
        perform_op_and_check_exact(
            double2bits(1.5),
            double2bits(1.5),
            1'b0,           // addition
            2'b01,          // round towards zero
            double2bits(3.0),
            "sum_round_overflow with round towards zero"
        );

        // ---------------------------------------------------------------------
        // Scenario: diff_round_overflow with round towards +inf
        // 1.0 - 0.75 = 0.25
        // ---------------------------------------------------------------------
        perform_op_and_check_exact(
            double2bits(1.0),
            double2bits(0.75),
            1'b1,           // subtraction
            2'b10,          // round towards +inf
            double2bits(0.25),
            "diff_round_overflow with round towards +inf"
        );

        // ---------------------------------------------------------------------
        // Scenario: no_sum_round_overflow with round towards -inf
        // 1.0 + 0.5 = 1.5
        // ---------------------------------------------------------------------
        perform_op_and_check_exact(
            double2bits(1.0),
            double2bits(0.5),
            1'b0,           // addition
            2'b11,          // round towards -inf
            double2bits(1.5),
            "no_sum_round_overflow with round towards -inf"
        );

        // ---------------------------------------------------------------------
        // Scenario: negative overflow to -infinity
        // -Max finite + (-Max finite) = -Infinity
        // ---------------------------------------------------------------------
        perform_op_and_check_exact(
            NEG_MAX_FIN,
            NEG_MAX_FIN,
            1'b0,           // addition
            2'b00,          // round to nearest even
            NEG_INF,
            "sum_round_overflow: negative overflow to -infinity"
        );

        // ---------------------------------------------------------------------
        // Scenario: subtraction causing exponent adjustment
        // 1.0 - 0.5 = 0.5 (no mantissa overflow, but exponent may change)
        // ---------------------------------------------------------------------
        perform_op_and_check_exact(
            double2bits(1.0),
            double2bits(0.5),
            1'b1,           // subtraction
            2'b00,          // round to nearest even
            double2bits(0.5),
            "subtraction_result: 1.0 - 0.5 = 0.5"
        );

        // ---------------------------------------------------------------------
        // Scenario: addition with zero
        // 3.0 + 0.0 = 3.0
        // ---------------------------------------------------------------------
        perform_op_and_check_exact(
            double2bits(3.0),
            POS_ZERO,
            1'b0,           // addition
            2'b00,          // round to nearest even
            double2bits(3.0),
            "addition_result: 3.0 + 0.0 = 3.0"
        );

        // ---------------------------------------------------------------------
        // Scenario: subtraction resulting in zero
        // 5.0 - 5.0 = 0.0
        // ---------------------------------------------------------------------
        perform_op_and_check_exact(
            double2bits(5.0),
            double2bits(5.0),
            1'b1,           // subtraction
            2'b00,          // round to nearest even
            POS_ZERO,
            "subtraction_result: 5.0 - 5.0 = 0.0"
        );

        // All tests passed
        $display("PASS: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
        $finish;
    end

endmodule
