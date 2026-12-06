`timescale 1ns / 1ps

module tb_REQ_SPECIAL_CASE_INFINITY;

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
    localparam [63:0] POS_NAN  = 64'h7FF8000000000000;  // quiet NaN
    localparam [63:0] NEG_NAN  = 64'hFFF8000000000000;  // quiet NaN with sign bit set
    localparam [63:0] POS_ZERO = 64'h0000000000000000;
    localparam [63:0] NEG_ZERO = 64'h8000000000000000;
    localparam [63:0] POS_ONE  = 64'h3FF0000000000000;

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

    // Task: wait for ready signal with timeout
    task automatic wait_ready(input int timeout_cycles);
        int cnt;
        cnt = 0;
        while (!ready && cnt < timeout_cycles) begin
            @(posedge clk);
            cnt = cnt + 1;
        end
        if (cnt >= timeout_cycles) begin
            $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] Timeout waiting for ready signal after %0d cycles", timeout_cycles);
        end
    endtask

    // Task: submit operation and wait for result
    // Drives inputs on negedge to avoid races, holds them stable through the
    // posedge where enable is sampled, then deasserts enable and waits for ready.
    task automatic submit_and_wait(
        input [63:0] a,
        input [63:0] b,
        input        op,
        input [1:0]  rm
    );
        @(negedge clk);
        enable = 1'b1;
        opa    = a;
        opb    = b;
        fpu_op = op;
        rmode  = rm;
        @(negedge clk);
        enable = 1'b0;
        // Hold inputs stable for one more cycle to ensure DUT latches correctly
        @(negedge clk);
        opa    = 64'h0;
        opb    = 64'h0;
        fpu_op = 1'b0;
        rmode  = 2'b00;
        wait_ready(200);
    endtask

    // Function: check if value is positive infinity
    function automatic bit is_pos_inf(input [63:0] val);
        return (val == POS_INF);
    endfunction

    // Function: check if value is negative infinity
    function automatic bit is_neg_inf(input [63:0] val);
        return (val == NEG_INF);
    endfunction

    // Function: check if value is NaN (any NaN encoding)
    function automatic bit is_nan(input [63:0] val);
        // NaN: exponent all ones, mantissa non-zero
        return ((val[62:52] == 11'h7FF) && (val[51:0] != 52'h0));
    endfunction

    // Function: check if value is infinity (any sign)
    function automatic bit is_inf(input [63:0] val);
        // Infinity: exponent all ones, mantissa zero
        return ((val[62:52] == 11'h7FF) && (val[51:0] == 52'h0));
    endfunction

    // Task: verify output is positive infinity
    task automatic check_pos_inf(input [63:0] result, input string scenario);
        if (!is_pos_inf(result)) begin
            $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: Expected positive infinity (0x7FF0000000000000), got 0x%016h",
                   scenario, result);
        end
    endtask

    // Task: verify output is negative infinity
    task automatic check_neg_inf(input [63:0] result, input string scenario);
        if (!is_neg_inf(result)) begin
            $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: Expected negative infinity (0xFFF0000000000000), got 0x%016h",
                   scenario, result);
        end
    endtask

    // Task: verify output is NaN
    task automatic check_nan(input [63:0] result, input string scenario);
        if (!is_nan(result)) begin
            $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: Expected NaN, got 0x%016h",
                   scenario, result);
        end
    endtask

    // Task: verify output is infinity (any sign)
    task automatic check_inf(input [63:0] result, input string scenario);
        if (!is_inf(result)) begin
            $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: Expected infinity, got 0x%016h",
                   scenario, result);
        end
    endtask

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
        repeat(5) @(posedge clk);
        rst = 1'b0;
        repeat(2) @(posedge clk);

        $display("============================================================");
        $display("TEST: [REQ_SPECIAL_CASE_INFINITY] Starting tests...");
        $display("============================================================");

        // ---------------------------------------------------------------
        // Scenario: opa_infinity (positive infinity + normal number)
        // ---------------------------------------------------------------
        $display("  Test: opa_infinity (pos inf + pos one, addition)");
        submit_and_wait(POS_INF, POS_ONE, 1'b0, 2'b00);
        check_pos_inf(out, "opa_infinity: pos inf + pos one");

        $display("  Test: opa_infinity (neg inf + pos one, addition)");
        submit_and_wait(NEG_INF, POS_ONE, 1'b0, 2'b00);
        check_neg_inf(out, "opa_infinity: neg inf + pos one");

        // ---------------------------------------------------------------
        // Scenario: opb_infinity (normal number + positive infinity)
        // ---------------------------------------------------------------
        $display("  Test: opb_infinity (pos one + pos inf, addition)");
        submit_and_wait(POS_ONE, POS_INF, 1'b0, 2'b00);
        check_pos_inf(out, "opb_infinity: pos one + pos inf");

        $display("  Test: opb_infinity (pos one + neg inf, addition)");
        submit_and_wait(POS_ONE, NEG_INF, 1'b0, 2'b00);
        check_neg_inf(out, "opb_infinity: pos one + neg inf");

        // ---------------------------------------------------------------
        // Scenario: both_infinity
        // ---------------------------------------------------------------
        // Both positive infinity: +inf + +inf = +inf
        $display("  Test: both_infinity (pos inf + pos inf, addition)");
        submit_and_wait(POS_INF, POS_INF, 1'b0, 2'b00);
        check_pos_inf(out, "both_infinity: pos inf + pos inf");

        // Both negative infinity: -inf + -inf = -inf
        $display("  Test: both_infinity (neg inf + neg inf, addition)");
        submit_and_wait(NEG_INF, NEG_INF, 1'b0, 2'b00);
        check_neg_inf(out, "both_infinity: neg inf + neg inf");

        // Positive infinity + negative infinity = NaN (invalid operation)
        $display("  Test: both_infinity (pos inf + neg inf, addition)");
        submit_and_wait(POS_INF, NEG_INF, 1'b0, 2'b00);
        check_nan(out, "both_infinity: pos inf + neg inf");

        // Negative infinity + positive infinity = NaN
        $display("  Test: both_infinity (neg inf + pos inf, addition)");
        submit_and_wait(NEG_INF, POS_INF, 1'b0, 2'b00);
        check_nan(out, "both_infinity: neg inf + pos inf");

        // Subtraction: pos inf - pos inf = NaN
        $display("  Test: both_infinity (pos inf - pos inf, subtraction)");
        submit_and_wait(POS_INF, POS_INF, 1'b1, 2'b00);
        check_nan(out, "both_infinity: pos inf - pos inf");

        // Subtraction: neg inf - neg inf = NaN
        $display("  Test: both_infinity (neg inf - neg inf, subtraction)");
        submit_and_wait(NEG_INF, NEG_INF, 1'b1, 2'b00);
        check_nan(out, "both_infinity: neg inf - neg inf");

        // Subtraction: pos inf - neg inf = pos inf
        $display("  Test: both_infinity (pos inf - neg inf, subtraction)");
        submit_and_wait(POS_INF, NEG_INF, 1'b1, 2'b00);
        check_pos_inf(out, "both_infinity: pos inf - neg inf");

        // Subtraction: neg inf - pos inf = neg inf
        $display("  Test: both_infinity (neg inf - pos inf, subtraction)");
        submit_and_wait(NEG_INF, POS_INF, 1'b1, 2'b00);
        check_neg_inf(out, "both_infinity: neg inf - pos inf");

        // ---------------------------------------------------------------
        // Scenario: infinity_result_ready
        // Verify that ready is asserted when infinity result is produced
        // ---------------------------------------------------------------
        $display("  Test: infinity_result_ready");
        @(negedge clk);
        enable = 1'b1;
        opa    = POS_INF;
        opb    = POS_ONE;
        fpu_op = 1'b0;
        rmode  = 2'b00;
        @(negedge clk);
        enable = 1'b0;
        @(negedge clk);
        opa    = 64'h0;
        opb    = 64'h0;
        fpu_op = 1'b0;
        rmode  = 2'b00;

        // Wait for ready
        wait_ready(200);

        if (!ready) begin
            $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] infinity_result_ready: ready was not asserted");
        end
        // Also verify the result is correct
        check_pos_inf(out, "infinity_result_ready: result check");

        // ---------------------------------------------------------------
        // Scenario: opa_nan_encoding
        // NaN + normal = NaN (should propagate NaN)
        // ---------------------------------------------------------------
        $display("  Test: opa_nan_encoding (quiet NaN + pos one)");
        submit_and_wait(POS_NAN, POS_ONE, 1'b0, 2'b00);
        check_nan(out, "opa_nan_encoding: quiet NaN + pos one");

        $display("  Test: opa_nan_encoding (neg quiet NaN + pos one)");
        submit_and_wait(NEG_NAN, POS_ONE, 1'b0, 2'b00);
        check_nan(out, "opa_nan_encoding: neg quiet NaN + pos one");

        // ---------------------------------------------------------------
        // Scenario: opb_nan_encoding
        // normal + NaN = NaN
        // ---------------------------------------------------------------
        $display("  Test: opb_nan_encoding (pos one + quiet NaN)");
        submit_and_wait(POS_ONE, POS_NAN, 1'b0, 2'b00);
        check_nan(out, "opb_nan_encoding: pos one + quiet NaN");

        $display("  Test: opb_nan_encoding (pos one + neg quiet NaN)");
        submit_and_wait(POS_ONE, NEG_NAN, 1'b0, 2'b00);
        check_nan(out, "opb_nan_encoding: pos one + neg quiet NaN");

        // NaN + NaN = NaN
        $display("  Test: opa_nan_encoding + opb_nan_encoding (NaN + NaN)");
        submit_and_wait(POS_NAN, NEG_NAN, 1'b0, 2'b00);
        check_nan(out, "both_nan: NaN + NaN");

        // Infinity + NaN = NaN
        $display("  Test: infinity + NaN = NaN");
        submit_and_wait(POS_INF, POS_NAN, 1'b0, 2'b00);
        check_nan(out, "infinity_plus_nan: pos inf + NaN");

        // NaN + Infinity = NaN
        $display("  Test: NaN + infinity = NaN");
        submit_and_wait(POS_NAN, POS_INF, 1'b0, 2'b00);
        check_nan(out, "nan_plus_infinity: NaN + pos inf");

        // ---------------------------------------------------------------
        // Additional corner: infinity with subtraction
        // normal - infinity = -infinity (if normal is finite)
        // ---------------------------------------------------------------
        $display("  Test: normal - pos infinity = neg infinity");
        submit_and_wait(POS_ONE, POS_INF, 1'b1, 2'b00);
        check_neg_inf(out, "normal_minus_pos_inf: pos one - pos inf");

        $display("  Test: normal - neg infinity = pos infinity");
        submit_and_wait(POS_ONE, NEG_INF, 1'b1, 2'b00);
        check_pos_inf(out, "normal_minus_neg_inf: pos one - neg inf");

        // infinity - normal = infinity
        $display("  Test: pos infinity - normal = pos infinity");
        submit_and_wait(POS_INF, POS_ONE, 1'b1, 2'b00);
        check_pos_inf(out, "pos_inf_minus_normal: pos inf - pos one");

        $display("  Test: neg infinity - normal = neg infinity");
        submit_and_wait(NEG_INF, POS_ONE, 1'b1, 2'b00);
        check_neg_inf(out, "neg_inf_minus_normal: neg inf - pos one");

        // ---------------------------------------------------------------
        // Test with different rounding modes (should not affect infinity results)
        // ---------------------------------------------------------------
        $display("  Test: infinity with round toward zero");
        submit_and_wait(POS_INF, POS_ONE, 1'b0, 2'b01);
        check_pos_inf(out, "round_toward_zero: pos inf + pos one");

        $display("  Test: infinity with round toward +inf");
        submit_and_wait(POS_INF, POS_ONE, 1'b0, 2'b10);
        check_pos_inf(out, "round_toward_posinf: pos inf + pos one");

        $display("  Test: infinity with round toward -inf");
        submit_and_wait(NEG_INF, POS_ONE, 1'b0, 2'b11);
        check_neg_inf(out, "round_toward_neginf: neg inf + pos one");

        // ---------------------------------------------------------------
        // All tests passed
        // ---------------------------------------------------------------
        $display("============================================================");
        $display("PASS: [REQ_SPECIAL_CASE_INFINITY]");
        $display("============================================================");
        $finish;
    end

endmodule
