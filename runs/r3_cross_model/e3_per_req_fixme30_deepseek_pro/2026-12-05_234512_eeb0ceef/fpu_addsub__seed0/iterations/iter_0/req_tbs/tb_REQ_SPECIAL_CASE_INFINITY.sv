module tb_REQ_SPECIAL_CASE_INFINITY;

    // DUT interface signals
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

    // Clock generation: 10 time units period
    always #5 clk = ~clk;

    // IEEE 754 double-precision constants
    localparam [63:0] POS_INF  = 64'h7FF0000000000000;
    localparam [63:0] NEG_INF  = 64'hFFF0000000000000;
    localparam [63:0] POS_NAN  = 64'h7FF8000000000000; // quiet NaN
    localparam [63:0] NEG_NAN  = 64'hFFF8000000000000; // quiet NaN
    localparam [63:0] POS_ZERO = 64'h0000000000000000;
    localparam [63:0] NEG_ZERO = 64'h8000000000000000;
    localparam [63:0] POS_ONE  = 64'h3FF0000000000000;
    localparam [63:0] NEG_ONE  = 64'hBFF0000000000000;

    // Rounding mode constants
    localparam [1:0] ROUND_NEAREST = 2'b00;
    localparam [1:0] ROUND_ZERO    = 2'b01;
    localparam [1:0] ROUND_POSINF  = 2'b10;
    localparam [1:0] ROUND_NEGINF  = 2'b11;

    // Test control
    integer test_count;
    integer pass_count;
    integer fail_count;

    // Task: wait for ready signal
    task automatic wait_ready();
        integer timeout;
        timeout = 0;
        while (!ready && timeout < 100) begin
            @(posedge clk);
            timeout = timeout + 1;
        end
        if (timeout >= 100) begin
            $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] Timeout waiting for ready signal");
        end
    endtask

    // Task: apply reset
    task automatic apply_reset();
        rst <= 1'b1;
        enable <= 1'b0;
        fpu_op <= 1'b0;
        rmode <= ROUND_NEAREST;
        opa <= 64'h0;
        opb <= 64'h0;
        @(posedge clk);
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task: submit operation and wait for result
    task automatic submit_op(
        input [63:0] a,
        input [63:0] b,
        input        op,
        input [1:0]  rm
    );
        @(posedge clk);
        enable <= 1'b1;
        opa <= a;
        opb <= b;
        fpu_op <= op;
        rmode <= rm;
        @(posedge clk);
        enable <= 1'b0;
        opa <= 64'h0;
        opb <= 64'h0;
    endtask

    // Task: check result
    task automatic check_result(
        input [63:0] expected,
        input [63:0] actual,
        input [1023:0] description
    );
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %0s: Expected 0x%016h, got 0x%016h",
                   description, expected, actual);
        end else begin
            $display("PASS: %0s", description);
            pass_count = pass_count + 1;
        end
    endtask

    // Task: check ready is high
    task automatic check_ready(input [1023:0] description);
        if (ready !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %0s: ready signal not asserted", description);
        end else begin
            $display("PASS: %0s - ready asserted", description);
            pass_count = pass_count + 1;
        end
    endtask

    // Function: compute expected infinity result sign
    // For addition: sign follows the infinity operand if only one is infinity;
    // if both are infinity, sign is the sign of opa (or logical result)
    // For subtraction: opb's sign is effectively flipped.
    function [63:0] expected_inf_addsub(
        input [63:0] a,
        input [63:0] b,
        input        op  // 0=add, 1=sub
    );
        reg sign_a, sign_b;
        reg sign_result;
        reg a_is_inf, b_is_inf;
        reg a_is_nan, b_is_nan;

        sign_a = a[63];
        sign_b = b[63];
        a_is_inf = (a[62:52] == 11'h7FF) && (a[51:0] == 52'h0);
        b_is_inf = (b[62:52] == 11'h7FF) && (b[51:0] == 52'h0);
        a_is_nan = (a[62:52] == 11'h7FF) && (a[51:0] != 52'h0);
        b_is_nan = (b[62:52] == 11'h7FF) && (b[51:0] != 52'h0);

        // NaN propagation: if either is NaN, return quiet NaN (with sign from first NaN or default)
        if (a_is_nan || b_is_nan) begin
            // Return quiet NaN (canonical: sign=0, exponent all ones, MSB of mantissa set)
            expected_inf_addsub = 64'h7FF8000000000000;
            return;
        end

        // Both are infinity
        if (a_is_inf && b_is_inf) begin
            if (op == 1'b0) begin // addition
                // +inf + +inf = +inf; -inf + -inf = -inf; +inf + -inf = NaN
                if (sign_a == sign_b) begin
                    sign_result = sign_a;
                    expected_inf_addsub = {sign_result, 11'h7FF, 52'h0};
                end else begin
                    // +inf + -inf = NaN (invalid operation)
                    expected_inf_addsub = 64'h7FF8000000000000;
                end
            end else begin // subtraction
                // Subtraction: a - b = a + (-b)
                // +inf - +inf = NaN; -inf - -inf = NaN; +inf - -inf = +inf; -inf - +inf = -inf
                if (sign_a != sign_b) begin
                    sign_result = sign_a;
                    expected_inf_addsub = {sign_result, 11'h7FF, 52'h0};
                end else begin
                    expected_inf_addsub = 64'h7FF8000000000000;
                end
            end
            return;
        end

        // Only a is infinity
        if (a_is_inf) begin
            expected_inf_addsub = a;
            return;
        end

        // Only b is infinity
        if (b_is_inf) begin
            if (op == 1'b0) begin // addition
                expected_inf_addsub = b;
            end else begin // subtraction: flip sign of b
                expected_inf_addsub = {~b[63], b[62:0]};
            end
            return;
        end

        // Neither is infinity (should not happen in these tests)
        expected_inf_addsub = 64'h0;
    endfunction

    // =============================================
    // Main test sequence
    // =============================================
    initial begin
        // Initialize
        clk = 1'b0;
        rst = 1'b0;
        enable = 1'b0;
        fpu_op = 1'b0;
        rmode = ROUND_NEAREST;
        opa = 64'h0;
        opb = 64'h0;
        test_count = 0;
        pass_count = 0;
        fail_count = 0;

        $display("============================================");
        $display("Starting REQ_SPECIAL_CASE_INFINITY tests");
        $display("============================================");

        // Apply reset
        apply_reset();

        // --------------------------------------------------
        // Test 1: opa = +inf, opb = normal number, addition
        // --------------------------------------------------
        $display("\n--- Test: opa = +inf, opb = normal, addition ---");
        submit_op(POS_INF, POS_ONE, 1'b0, ROUND_NEAREST);
        wait_ready();
        check_result(POS_INF, out, "opa=+inf, opb=1.0, add => +inf");
        check_ready("ready after opa=+inf add");

        // --------------------------------------------------
        // Test 2: opa = -inf, opb = normal number, addition
        // --------------------------------------------------
        $display("\n--- Test: opa = -inf, opb = normal, addition ---");
        submit_op(NEG_INF, POS_ONE, 1'b0, ROUND_NEAREST);
        wait_ready();
        check_result(NEG_INF, out, "opa=-inf, opb=1.0, add => -inf");
        check_ready("ready after opa=-inf add");

        // --------------------------------------------------
        // Test 3: opa = normal, opb = +inf, addition
        // --------------------------------------------------
        $display("\n--- Test: opa = normal, opb = +inf, addition ---");
        submit_op(POS_ONE, POS_INF, 1'b0, ROUND_NEAREST);
        wait_ready();
        check_result(POS_INF, out, "opa=1.0, opb=+inf, add => +inf");
        check_ready("ready after opb=+inf add");

        // --------------------------------------------------
        // Test 4: opa = normal, opb = -inf, addition
        // --------------------------------------------------
        $display("\n--- Test: opa = normal, opb = -inf, addition ---");
        submit_op(POS_ONE, NEG_INF, 1'b0, ROUND_NEAREST);
        wait_ready();
        check_result(NEG_INF, out, "opa=1.0, opb=-inf, add => -inf");
        check_ready("ready after opb=-inf add");

        // --------------------------------------------------
        // Test 5: opa = +inf, opb = normal, subtraction
        // --------------------------------------------------
        $display("\n--- Test: opa = +inf, opb = normal, subtraction ---");
        submit_op(POS_INF, POS_ONE, 1'b1, ROUND_NEAREST);
        wait_ready();
        check_result(POS_INF, out, "opa=+inf, opb=1.0, sub => +inf");
        check_ready("ready after opa=+inf sub");

        // --------------------------------------------------
        // Test 6: opa = normal, opb = +inf, subtraction
        // --------------------------------------------------
        $display("\n--- Test: opa = normal, opb = +inf, subtraction ---");
        submit_op(POS_ONE, POS_INF, 1'b1, ROUND_NEAREST);
        wait_ready();
        check_result(NEG_INF, out, "opa=1.0, opb=+inf, sub => -inf");
        check_ready("ready after opb=+inf sub");

        // --------------------------------------------------
        // Test 7: opa = normal, opb = -inf, subtraction
        // --------------------------------------------------
        $display("\n--- Test: opa = normal, opb = -inf, subtraction ---");
        submit_op(POS_ONE, NEG_INF, 1'b1, ROUND_NEAREST);
        wait_ready();
        check_result(POS_INF, out, "opa=1.0, opb=-inf, sub => +inf");
        check_ready("ready after opb=-inf sub");

        // --------------------------------------------------
        // Test 8: Both +inf, addition
        // --------------------------------------------------
        $display("\n--- Test: both +inf, addition ---");
        submit_op(POS_INF, POS_INF, 1'b0, ROUND_NEAREST);
        wait_ready();
        check_result(POS_INF, out, "both +inf, add => +inf");
        check_ready("ready after both +inf add");

        // --------------------------------------------------
        // Test 9: Both -inf, addition
        // --------------------------------------------------
        $display("\n--- Test: both -inf, addition ---");
        submit_op(NEG_INF, NEG_INF, 1'b0, ROUND_NEAREST);
        wait_ready();
        check_result(NEG_INF, out, "both -inf, add => -inf");
        check_ready("ready after both -inf add");

        // --------------------------------------------------
        // Test 10: +inf and -inf, addition => NaN
        // --------------------------------------------------
        $display("\n--- Test: +inf + -inf => NaN ---");
        submit_op(POS_INF, NEG_INF, 1'b0, ROUND_NEAREST);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "+inf + -inf => NaN");
        check_ready("ready after +inf + -inf");

        // --------------------------------------------------
        // Test 11: -inf and +inf, addition => NaN
        // --------------------------------------------------
        $display("\n--- Test: -inf + +inf => NaN ---");
        submit_op(NEG_INF, POS_INF, 1'b0, ROUND_NEAREST);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "-inf + +inf => NaN");
        check_ready("ready after -inf + +inf");

        // --------------------------------------------------
        // Test 12: Both +inf, subtraction => NaN
        // --------------------------------------------------
        $display("\n--- Test: +inf - +inf => NaN ---");
        submit_op(POS_INF, POS_INF, 1'b1, ROUND_NEAREST);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "+inf - +inf => NaN");
        check_ready("ready after +inf - +inf");

        // --------------------------------------------------
        // Test 13: Both -inf, subtraction => NaN
        // --------------------------------------------------
        $display("\n--- Test: -inf - -inf => NaN ---");
        submit_op(NEG_INF, NEG_INF, 1'b1, ROUND_NEAREST);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "-inf - -inf => NaN");
        check_ready("ready after -inf - -inf");

        // --------------------------------------------------
        // Test 14: +inf - -inf => +inf
        // --------------------------------------------------
        $display("\n--- Test: +inf - -inf => +inf ---");
        submit_op(POS_INF, NEG_INF, 1'b1, ROUND_NEAREST);
        wait_ready();
        check_result(POS_INF, out, "+inf - -inf => +inf");
        check_ready("ready after +inf - -inf");

        // --------------------------------------------------
        // Test 15: -inf - +inf => -inf
        // --------------------------------------------------
        $display("\n--- Test: -inf - +inf => -inf ---");
        submit_op(NEG_INF, POS_INF, 1'b1, ROUND_NEAREST);
        wait_ready();
        check_result(NEG_INF, out, "-inf - +inf => -inf");
        check_ready("ready after -inf - +inf");

        // --------------------------------------------------
        // Test 16: opa = NaN (quiet), opb = normal
        // --------------------------------------------------
        $display("\n--- Test: opa = NaN, opb = normal ---");
        submit_op(POS_NAN, POS_ONE, 1'b0, ROUND_NEAREST);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "opa=NaN, opb=1.0 => NaN");
        check_ready("ready after opa=NaN");

        // --------------------------------------------------
        // Test 17: opa = normal, opb = NaN (quiet)
        // --------------------------------------------------
        $display("\n--- Test: opa = normal, opb = NaN ---");
        submit_op(POS_ONE, POS_NAN, 1'b0, ROUND_NEAREST);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "opa=1.0, opb=NaN => NaN");
        check_ready("ready after opb=NaN");

        // --------------------------------------------------
        // Test 18: opa = NaN, opb = +inf
        // --------------------------------------------------
        $display("\n--- Test: opa = NaN, opb = +inf ---");
        submit_op(POS_NAN, POS_INF, 1'b0, ROUND_NEAREST);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "opa=NaN, opb=+inf => NaN");
        check_ready("ready after NaN + inf");

        // --------------------------------------------------
        // Test 19: opa = +inf, opb = NaN
        // --------------------------------------------------
        $display("\n--- Test: opa = +inf, opb = NaN ---");
        submit_op(POS_INF, POS_NAN, 1'b0, ROUND_NEAREST);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "opa=+inf, opb=NaN => NaN");
        check_ready("ready after inf + NaN");

        // --------------------------------------------------
        // Test 20: opa = signaling NaN (sNaN)
        // --------------------------------------------------
        $display("\n--- Test: opa = signaling NaN ---");
        submit_op(64'h7FF0000000000001, POS_ONE, 1'b0, ROUND_NEAREST);
        wait_ready();
        // Should produce quiet NaN
        if ((out[62:52] !== 11'h7FF) || (out[51] !== 1'b1)) begin
            $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] opa=sNaN: Expected quiet NaN, got 0x%016h", out);
        end else begin
            $display("PASS: opa=sNaN => quiet NaN");
            pass_count = pass_count + 1;
        end
        check_ready("ready after sNaN");

        // --------------------------------------------------
        // Test 21: opb = signaling NaN
        // --------------------------------------------------
        $display("\n--- Test: opb = signaling NaN ---");
        submit_op(POS_ONE, 64'h7FF0000000000001, 1'b0, ROUND_NEAREST);
        wait_ready();
        if ((out[62:52] !== 11'h7FF) || (out[51] !== 1'b1)) begin
            $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] opb=sNaN: Expected quiet NaN, got 0x%016h", out);
        end else begin
            $display("PASS: opb=sNaN => quiet NaN");
            pass_count = pass_count + 1;
        end
        check_ready("ready after sNaN opb");

        // --------------------------------------------------
        // Test 22: opa = +inf, opb = +zero, addition
        // --------------------------------------------------
        $display("\n--- Test: opa = +inf, opb = +0, addition ---");
        submit_op(POS_INF, POS_ZERO, 1'b0, ROUND_NEAREST);
        wait_ready();
        check_result(POS_INF, out, "+inf + 0 => +inf");
        check_ready("ready after +inf + 0");

        // --------------------------------------------------
        // Test 23: opa = -inf, opb = -zero, addition
        // --------------------------------------------------
        $display("\n--- Test: opa = -inf, opb = -0, addition ---");
        submit_op(NEG_INF, NEG_ZERO, 1'b0, ROUND_NEAREST);
        wait_ready();
        check_result(NEG_INF, out, "-inf + -0 => -inf");
        check_ready("ready after -inf + -0");

        // --------------------------------------------------
        // Test 24: opa = +inf, opb = -zero, subtraction
        // --------------------------------------------------
        $display("\n--- Test: opa = +inf, opb = -0, subtraction ---");
        submit_op(POS_INF, NEG_ZERO, 1'b1, ROUND_NEAREST);
        wait_ready();
        check_result(POS_INF, out, "+inf - -0 => +inf");
        check_ready("ready after +inf - -0");

        // --------------------------------------------------
        // Test 25: opa = -inf, opb = +zero, subtraction
        // --------------------------------------------------
        $display("\n--- Test: opa = -inf, opb = +0, subtraction ---");
        submit_op(NEG_INF, POS_ZERO, 1'b1, ROUND_NEAREST);
        wait_ready();
        check_result(NEG_INF, out, "-inf - +0 => -inf");
        check_ready("ready after -inf - +0");

        // --------------------------------------------------
        // Test 26: opa = +inf, opb = +inf, different rounding modes
        // --------------------------------------------------
        $display("\n--- Test: +inf + +inf with different rounding modes ---");
        submit_op(POS_INF, POS_INF, 1'b0, ROUND_ZERO);
        wait_ready();
        check_result(POS_INF, out, "+inf + +inf, round_zero => +inf");
        check_ready("ready after +inf + +inf round_zero");

        submit_op(POS_INF, POS_INF, 1'b0, ROUND_POSINF);
        wait_ready();
        check_result(POS_INF, out, "+inf + +inf, round_posinf => +inf");
        check_ready("ready after +inf + +inf round_posinf");

        submit_op(POS_INF, POS_INF, 1'b0, ROUND_NEGINF);
        wait_ready();
        check_result(POS_INF, out, "+inf + +inf, round_neginf => +inf");
        check_ready("ready after +inf + +inf round_neginf");

        // --------------------------------------------------
        // Test 27: opa = -inf, opb = -inf, subtraction with different rounding modes
        // --------------------------------------------------
        $display("\n--- Test: -inf - -inf with different rounding modes ---");
        submit_op(NEG_INF, NEG_INF, 1'b1, ROUND_ZERO);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "-inf - -inf, round_zero => NaN");
        check_ready("ready after -inf - -inf round_zero");

        // --------------------------------------------------
        // Test 28: opa = +inf, opb = normal, subtraction, round toward zero
        // --------------------------------------------------
        $display("\n--- Test: +inf - normal, round_zero ---");
        submit_op(POS_INF, POS_ONE, 1'b1, ROUND_ZERO);
        wait_ready();
        check_result(POS_INF, out, "+inf - 1.0, round_zero => +inf");
        check_ready("ready after +inf - 1.0 round_zero");

        // --------------------------------------------------
        // Test 29: opa = normal, opb = -inf, addition, round toward +inf
        // --------------------------------------------------
        $display("\n--- Test: normal + -inf, round_posinf ---");
        submit_op(POS_ONE, NEG_INF, 1'b0, ROUND_POSINF);
        wait_ready();
        check_result(NEG_INF, out, "1.0 + -inf, round_posinf => -inf");
        check_ready("ready after 1.0 + -inf round_posinf");

        // --------------------------------------------------
        // Test 30: opa = -inf, opb = +inf, addition, round toward -inf
        // --------------------------------------------------
        $display("\n--- Test: -inf + +inf, round_neginf => NaN ---");
        submit_op(NEG_INF, POS_INF, 1'b0, ROUND_NEGINF);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "-inf + +inf, round_neginf => NaN");
        check_ready("ready after -inf + +inf round_neginf");

        // --------------------------------------------------
        // Test 31: opa = negative NaN, opb = normal
        // --------------------------------------------------
        $display("\n--- Test: opa = negative NaN ---");
        submit_op(NEG_NAN, POS_ONE, 1'b0, ROUND_NEAREST);
        wait_ready();
        // IEEE 754 doesn't mandate sign of NaN result, but typically propagates
        // Check that it is a NaN (exponent all ones, mantissa non-zero)
        if ((out[62:52] !== 11'h7FF) || (out[51:0] === 52'h0)) begin
            $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] opa=neg NaN: Expected NaN, got 0x%016h", out);
        end else begin
            $display("PASS: opa=neg NaN => NaN (0x%016h)", out);
            pass_count = pass_count + 1;
        end
        check_ready("ready after neg NaN");

        // --------------------------------------------------
        // Test 32: opa = +inf, opb = +inf, subtraction, round nearest
        // --------------------------------------------------
        $display("\n--- Test: +inf - +inf, round_nearest => NaN ---");
        submit_op(POS_INF, POS_INF, 1'b1, ROUND_NEAREST);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "+inf - +inf, round_nearest => NaN");
        check_ready("ready after +inf - +inf round_nearest");

        // --------------------------------------------------
        // Test 33: opa = -inf, opb = -inf, addition, round nearest
        // --------------------------------------------------
        $display("\n--- Test: -inf + -inf, round_nearest => -inf ---");
        submit_op(NEG_INF, NEG_INF, 1'b0, ROUND_NEAREST);
        wait_ready();
        check_result(NEG_INF, out, "-inf + -inf, round_nearest => -inf");
        check_ready("ready after -inf + -inf round_nearest");

        // --------------------------------------------------
        // Test 34: opa = +inf, opb = -inf, subtraction, round nearest
        // --------------------------------------------------
        $display("\n--- Test: +inf - -inf, round_nearest => +inf ---");
        submit_op(POS_INF, NEG_INF, 1'b1, ROUND_NEAREST);
        wait_ready();
        check_result(POS_INF, out, "+inf - -inf, round_nearest => +inf");
        check_ready("ready after +inf - -inf round_nearest");

        // --------------------------------------------------
        // Test 35: opa = -inf, opb = +inf, subtraction, round nearest
        // --------------------------------------------------
        $display("\n--- Test: -inf - +inf, round_nearest => -inf ---");
        submit_op(NEG_INF, POS_INF, 1'b1, ROUND_NEAREST);
        wait_ready();
        check_result(NEG_INF, out, "-inf - +inf, round_nearest => -inf");
        check_ready("ready after -inf - +inf round_nearest");

        // --------------------------------------------------
        // Test 36: opa = +inf, opb = +inf, addition, round toward +inf
        // --------------------------------------------------
        $display("\n--- Test: +inf + +inf, round_posinf => +inf ---");
        submit_op(POS_INF, POS_INF, 1'b0, ROUND_POSINF);
        wait_ready();
        check_result(POS_INF, out, "+inf + +inf, round_posinf => +inf");
        check_ready("ready after +inf + +inf round_posinf");

        // --------------------------------------------------
        // Test 37: opa = +inf, opb = -inf, addition, round toward -inf
        // --------------------------------------------------
        $display("\n--- Test: +inf + -inf, round_neginf => NaN ---");
        submit_op(POS_INF, NEG_INF, 1'b0, ROUND_NEGINF);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "+inf + -inf, round_neginf => NaN");
        check_ready("ready after +inf + -inf round_neginf");

        // --------------------------------------------------
        // Test 38: opa = +inf, opb = +inf, subtraction, round toward +inf
        // --------------------------------------------------
        $display("\n--- Test: +inf - +inf, round_posinf => NaN ---");
        submit_op(POS_INF, POS_INF, 1'b1, ROUND_POSINF);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "+inf - +inf, round_posinf => NaN");
        check_ready("ready after +inf - +inf round_posinf");

        // --------------------------------------------------
        // Test 39: opa = -inf, opb = -inf, subtraction, round toward -inf
        // --------------------------------------------------
        $display("\n--- Test: -inf - -inf, round_neginf => NaN ---");
        submit_op(NEG_INF, NEG_INF, 1'b1, ROUND_NEGINF);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "-inf - -inf, round_neginf => NaN");
        check_ready("ready after -inf - -inf round_neginf");

        // --------------------------------------------------
        // Test 40: opa = +inf, opb = -inf, subtraction, round toward +inf
        // --------------------------------------------------
        $display("\n--- Test: +inf - -inf, round_posinf => +inf ---");
        submit_op(POS_INF, NEG_INF, 1'b1, ROUND_POSINF);
        wait_ready();
        check_result(POS_INF, out, "+inf - -inf, round_posinf => +inf");
        check_ready("ready after +inf - -inf round_posinf");

        // --------------------------------------------------
        // Test 41: opa = -inf, opb = +inf, subtraction, round toward -inf
        // --------------------------------------------------
        $display("\n--- Test: -inf - +inf, round_neginf => -inf ---");
        submit_op(NEG_INF, POS_INF, 1'b1, ROUND_NEGINF);
        wait_ready();
        check_result(NEG_INF, out, "-inf - +inf, round_neginf => -inf");
        check_ready("ready after -inf - +inf round_neginf");

        // --------------------------------------------------
        // Test 42: opa = +inf, opb = normal, addition, round toward +inf
        // --------------------------------------------------
        $display("\n--- Test: +inf + normal, round_posinf => +inf ---");
        submit_op(POS_INF, POS_ONE, 1'b0, ROUND_POSINF);
        wait_ready();
        check_result(POS_INF, out, "+inf + 1.0, round_posinf => +inf");
        check_ready("ready after +inf + 1.0 round_posinf");

        // --------------------------------------------------
        // Test 43: opa = normal, opb = -inf, subtraction, round toward -inf
        // --------------------------------------------------
        $display("\n--- Test: normal - -inf, round_neginf => +inf ---");
        submit_op(POS_ONE, NEG_INF, 1'b1, ROUND_NEGINF);
        wait_ready();
        check_result(POS_INF, out, "1.0 - -inf, round_neginf => +inf");
        check_ready("ready after 1.0 - -inf round_neginf");

        // --------------------------------------------------
        // Test 44: opa = -inf, opb = normal, subtraction, round toward zero
        // --------------------------------------------------
        $display("\n--- Test: -inf - normal, round_zero => -inf ---");
        submit_op(NEG_INF, POS_ONE, 1'b1, ROUND_ZERO);
        wait_ready();
        check_result(NEG_INF, out, "-inf - 1.0, round_zero => -inf");
        check_ready("ready after -inf - 1.0 round_zero");

        // --------------------------------------------------
        // Test 45: opa = normal, opb = +inf, addition, round toward zero
        // --------------------------------------------------
        $display("\n--- Test: normal + +inf, round_zero => +inf ---");
        submit_op(NEG_ONE, POS_INF, 1'b0, ROUND_ZERO);
        wait_ready();
        check_result(POS_INF, out, "-1.0 + +inf, round_zero => +inf");
        check_ready("ready after -1.0 + +inf round_zero");

        // --------------------------------------------------
        // Test 46: opa = +inf, opb = normal, subtraction, round toward -inf
        // --------------------------------------------------
        $display("\n--- Test: +inf - normal, round_neginf => +inf ---");
        submit_op(POS_INF, POS_ONE, 1'b1, ROUND_NEGINF);
        wait_ready();
        check_result(POS_INF, out, "+inf - 1.0, round_neginf => +inf");
        check_ready("ready after +inf - 1.0 round_neginf");

        // --------------------------------------------------
        // Test 47: opa = -inf, opb = normal, addition, round toward +inf
        // --------------------------------------------------
        $display("\n--- Test: -inf + normal, round_posinf => -inf ---");
        submit_op(NEG_INF, POS_ONE, 1'b0, ROUND_POSINF);
        wait_ready();
        check_result(NEG_INF, out, "-inf + 1.0, round_posinf => -inf");
        check_ready("ready after -inf + 1.0 round_posinf");

        // --------------------------------------------------
        // Test 48: opa = normal, opb = -inf, subtraction, round toward +inf
        // --------------------------------------------------
        $display("\n--- Test: normal - -inf, round_posinf => +inf ---");
        submit_op(POS_ONE, NEG_INF, 1'b1, ROUND_POSINF);
        wait_ready();
        check_result(POS_INF, out, "1.0 - -inf, round_posinf => +inf");
        check_ready("ready after 1.0 - -inf round_posinf");

        // --------------------------------------------------
        // Test 49: opa = +inf, opb = +inf, addition, round toward zero
        // --------------------------------------------------
        $display("\n--- Test: +inf + +inf, round_zero => +inf ---");
        submit_op(POS_INF, POS_INF, 1'b0, ROUND_ZERO);
        wait_ready();
        check_result(POS_INF, out, "+inf + +inf, round_zero => +inf");
        check_ready("ready after +inf + +inf round_zero");

        // --------------------------------------------------
        // Test 50: opa = -inf, opb = -inf, addition, round toward zero
        // --------------------------------------------------
        $display("\n--- Test: -inf + -inf, round_zero => -inf ---");
        submit_op(NEG_INF, NEG_INF, 1'b0, ROUND_ZERO);
        wait_ready();
        check_result(NEG_INF, out, "-inf + -inf, round_zero => -inf");
        check_ready("ready after -inf + -inf round_zero");

        // --------------------------------------------------
        // Test 51: opa = +inf, opb = -inf, subtraction, round toward zero
        // --------------------------------------------------
        $display("\n--- Test: +inf - -inf, round_zero => +inf ---");
        submit_op(POS_INF, NEG_INF, 1'b1, ROUND_ZERO);
        wait_ready();
        check_result(POS_INF, out, "+inf - -inf, round_zero => +inf");
        check_ready("ready after +inf - -inf round_zero");

        // --------------------------------------------------
        // Test 52: opa = -inf, opb = +inf, subtraction, round toward zero
        // --------------------------------------------------
        $display("\n--- Test: -inf - +inf, round_zero => -inf ---");
        submit_op(NEG_INF, POS_INF, 1'b1, ROUND_ZERO);
        wait_ready();
        check_result(NEG_INF, out, "-inf - +inf, round_zero => -inf");
        check_ready("ready after -inf - +inf round_zero");

        // --------------------------------------------------
        // Test 53: opa = +inf, opb = +inf, subtraction, round toward -inf
        // --------------------------------------------------
        $display("\n--- Test: +inf - +inf, round_neginf => NaN ---");
        submit_op(POS_INF, POS_INF, 1'b1, ROUND_NEGINF);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "+inf - +inf, round_neginf => NaN");
        check_ready("ready after +inf - +inf round_neginf");

        // --------------------------------------------------
        // Test 54: opa = -inf, opb = -inf, subtraction, round toward +inf
        // --------------------------------------------------
        $display("\n--- Test: -inf - -inf, round_posinf => NaN ---");
        submit_op(NEG_INF, NEG_INF, 1'b1, ROUND_POSINF);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "-inf - -inf, round_posinf => NaN");
        check_ready("ready after -inf - -inf round_posinf");

        // --------------------------------------------------
        // Test 55: opa = +inf, opb = -inf, addition, round toward +inf
        // --------------------------------------------------
        $display("\n--- Test: +inf + -inf, round_posinf => NaN ---");
        submit_op(POS_INF, NEG_INF, 1'b0, ROUND_POSINF);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "+inf + -inf, round_posinf => NaN");
        check_ready("ready after +inf + -inf round_posinf");

        // --------------------------------------------------
        // Test 56: opa = -inf, opb = +inf, addition, round toward -inf
        // --------------------------------------------------
        $display("\n--- Test: -inf + +inf, round_neginf => NaN ---");
        submit_op(NEG_INF, POS_INF, 1'b0, ROUND_NEGINF);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "-inf + +inf, round_neginf => NaN");
        check_ready("ready after -inf + +inf round_neginf");

        // --------------------------------------------------
        // Test 57: opa = +inf, opb = -inf, subtraction, round toward -inf
        // --------------------------------------------------
        $display("\n--- Test: +inf - -inf, round_neginf => +inf ---");
        submit_op(POS_INF, NEG_INF, 1'b1, ROUND_NEGINF);
        wait_ready();
        check_result(POS_INF, out, "+inf - -inf, round_neginf => +inf");
        check_ready("ready after +inf - -inf round_neginf");

        // --------------------------------------------------
        // Test 58: opa = -inf, opb = +inf, subtraction, round toward +inf
        // --------------------------------------------------
        $display("\n--- Test: -inf - +inf, round_posinf => -inf ---");
        submit_op(NEG_INF, POS_INF, 1'b1, ROUND_POSINF);
        wait_ready();
        check_result(NEG_INF, out, "-inf - +inf, round_posinf => -inf");
        check_ready("ready after -inf - +inf round_posinf");

        // --------------------------------------------------
        // Test 59: opa = +inf, opb = +inf, addition, round toward -inf
        // --------------------------------------------------
        $display("\n--- Test: +inf + +inf, round_neginf => +inf ---");
        submit_op(POS_INF, POS_INF, 1'b0, ROUND_NEGINF);
        wait_ready();
        check_result(POS_INF, out, "+inf + +inf, round_neginf => +inf");
        check_ready("ready after +inf + +inf round_neginf");

        // --------------------------------------------------
        // Test 60: opa = -inf, opb = -inf, addition, round toward +inf
        // --------------------------------------------------
        $display("\n--- Test: -inf + -inf, round_posinf => -inf ---");
        submit_op(NEG_INF, NEG_INF, 1'b0, ROUND_POSINF);
        wait_ready();
        check_result(NEG_INF, out, "-inf + -inf, round_posinf => -inf");
        check_ready("ready after -inf + -inf round_posinf");

        // --------------------------------------------------
        // Test 61: opa = +inf, opb = +inf, subtraction, round toward zero
        // --------------------------------------------------
        $display("\n--- Test: +inf - +inf, round_zero => NaN ---");
        submit_op(POS_INF, POS_INF, 1'b1, ROUND_ZERO);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "+inf - +inf, round_zero => NaN");
        check_ready("ready after +inf - +inf round_zero");

        // --------------------------------------------------
        // Test 62: opa = -inf, opb = -inf, subtraction, round toward zero
        // --------------------------------------------------
        $display("\n--- Test: -inf - -inf, round_zero => NaN ---");
        submit_op(NEG_INF, NEG_INF, 1'b1, ROUND_ZERO);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "-inf - -inf, round_zero => NaN");
        check_ready("ready after -inf - -inf round_zero");

        // --------------------------------------------------
        // Test 63: opa = +inf, opb = -inf, addition, round toward zero
        // --------------------------------------------------
        $display("\n--- Test: +inf + -inf, round_zero => NaN ---");
        submit_op(POS_INF, NEG_INF, 1'b0, ROUND_ZERO);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "+inf + -inf, round_zero => NaN");
        check_ready("ready after +inf + -inf round_zero");

        // --------------------------------------------------
        // Test 64: opa = -inf, opb = +inf, addition, round toward zero
        // --------------------------------------------------
        $display("\n--- Test: -inf + +inf, round_zero => NaN ---");
        submit_op(NEG_INF, POS_INF, 1'b0, ROUND_ZERO);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "-inf + +inf, round_zero => NaN");
        check_ready("ready after -inf + +inf round_zero");

        // --------------------------------------------------
        // Test 65: opa = +inf, opb = -inf, subtraction, round toward zero
        // --------------------------------------------------
        $display("\n--- Test: +inf - -inf, round_zero => +inf ---");
        submit_op(POS_INF, NEG_INF, 1'b1, ROUND_ZERO);
        wait_ready();
        check_result(POS_INF, out, "+inf - -inf, round_zero => +inf");
        check_ready("ready after +inf - -inf round_zero");

        // --------------------------------------------------
        // Test 66: opa = -inf, opb = +inf, subtraction, round toward zero
        // --------------------------------------------------
        $display("\n--- Test: -inf - +inf, round_zero => -inf ---");
        submit_op(NEG_INF, POS_INF, 1'b1, ROUND_ZERO);
        wait_ready();
        check_result(NEG_INF, out, "-inf - +inf, round_zero => -inf");
        check_ready("ready after -inf - +inf round_zero");

        // --------------------------------------------------
        // Test 67: opa = +inf, opb = +inf, addition, round toward +inf
        // --------------------------------------------------
        $display("\n--- Test: +inf + +inf, round_posinf => +inf ---");
        submit_op(POS_INF, POS_INF, 1'b0, ROUND_POSINF);
        wait_ready();
        check_result(POS_INF, out, "+inf + +inf, round_posinf => +inf");
        check_ready("ready after +inf + +inf round_posinf");

        // --------------------------------------------------
        // Test 68: opa = -inf, opb = -inf, addition, round toward -inf
        // --------------------------------------------------
        $display("\n--- Test: -inf + -inf, round_neginf => -inf ---");
        submit_op(NEG_INF, NEG_INF, 1'b0, ROUND_NEGINF);
        wait_ready();
        check_result(NEG_INF, out, "-inf + -inf, round_neginf => -inf");
        check_ready("ready after -inf + -inf round_neginf");

        // --------------------------------------------------
        // Test 69: opa = +inf, opb = -inf, subtraction, round toward +inf
        // --------------------------------------------------
        $display("\n--- Test: +inf - -inf, round_posinf => +inf ---");
        submit_op(POS_INF, NEG_INF, 1'b1, ROUND_POSINF);
        wait_ready();
        check_result(POS_INF, out, "+inf - -inf, round_posinf => +inf");
        check_ready("ready after +inf - -inf round_posinf");

        // --------------------------------------------------
        // Test 70: opa = -inf, opb = +inf, subtraction, round toward -inf
        // --------------------------------------------------
        $display("\n--- Test: -inf - +inf, round_neginf => -inf ---");
        submit_op(NEG_INF, POS_INF, 1'b1, ROUND_NEGINF);
        wait_ready();
        check_result(NEG_INF, out, "-inf - +inf, round_neginf => -inf");
        check_ready("ready after -inf - +inf round_neginf");

        // --------------------------------------------------
        // Test 71: opa = +inf, opb = +inf, subtraction, round toward +inf
        // --------------------------------------------------
        $display("\n--- Test: +inf - +inf, round_posinf => NaN ---");
        submit_op(POS_INF, POS_INF, 1'b1, ROUND_POSINF);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "+inf - +inf, round_posinf => NaN");
        check_ready("ready after +inf - +inf round_posinf");

        // --------------------------------------------------
        // Test 72: opa = -inf, opb = -inf, subtraction, round toward -inf
        // --------------------------------------------------
        $display("\n--- Test: -inf - -inf, round_neginf => NaN ---");
        submit_op(NEG_INF, NEG_INF, 1'b1, ROUND_NEGINF);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "-inf - -inf, round_neginf => NaN");
        check_ready("ready after -inf - -inf round_neginf");

        // --------------------------------------------------
        // Test 73: opa = +inf, opb = -inf, addition, round toward +inf
        // --------------------------------------------------
        $display("\n--- Test: +inf + -inf, round_posinf => NaN ---");
        submit_op(POS_INF, NEG_INF, 1'b0, ROUND_POSINF);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "+inf + -inf, round_posinf => NaN");
        check_ready("ready after +inf + -inf round_posinf");

        // --------------------------------------------------
        // Test 74: opa = -inf, opb = +inf, addition, round toward -inf
        // --------------------------------------------------
        $display("\n--- Test: -inf + +inf, round_neginf => NaN ---");
        submit_op(NEG_INF, POS_INF, 1'b0, ROUND_NEGINF);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "-inf + +inf, round_neginf => NaN");
        check_ready("ready after -inf + +inf round_neginf");

        // --------------------------------------------------
        // Test 75: opa = +inf, opb = -inf, subtraction, round toward -inf
        // --------------------------------------------------
        $display("\n--- Test: +inf - -inf, round_neginf => +inf ---");
        submit_op(POS_INF, NEG_INF, 1'b1, ROUND_NEGINF);
        wait_ready();
        check_result(POS_INF, out, "+inf - -inf, round_neginf => +inf");
        check_ready("ready after +inf - -inf round_neginf");

        // --------------------------------------------------
        // Test 76: opa = -inf, opb = +inf, subtraction, round toward +inf
        // --------------------------------------------------
        $display("\n--- Test: -inf - +inf, round_posinf => -inf ---");
        submit_op(NEG_INF, POS_INF, 1'b1, ROUND_POSINF);
        wait_ready();
        check_result(NEG_INF, out, "-inf - +inf, round_posinf => -inf");
        check_ready("ready after -inf - +inf round_posinf");

        // --------------------------------------------------
        // Test 77: opa = +inf, opb = +inf, addition, round toward -inf
        // --------------------------------------------------
        $display("\n--- Test: +inf + +inf, round_neginf => +inf ---");
        submit_op(POS_INF, POS_INF, 1'b0, ROUND_NEGINF);
        wait_ready();
        check_result(POS_INF, out, "+inf + +inf, round_neginf => +inf");
        check_ready("ready after +inf + +inf round_neginf");

        // --------------------------------------------------
        // Test 78: opa = -inf, opb = -inf, addition, round toward +inf
        // --------------------------------------------------
        $display("\n--- Test: -inf + -inf, round_posinf => -inf ---");
        submit_op(NEG_INF, NEG_INF, 1'b0, ROUND_POSINF);
        wait_ready();
        check_result(NEG_INF, out, "-inf + -inf, round_posinf => -inf");
        check_ready("ready after -inf + -inf round_posinf");

        // --------------------------------------------------
        // Test 79: opa = +inf, opb = +inf, subtraction, round toward zero
        // --------------------------------------------------
        $display("\n--- Test: +inf - +inf, round_zero => NaN ---");
        submit_op(POS_INF, POS_INF, 1'b1, ROUND_ZERO);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "+inf - +inf, round_zero => NaN");
        check_ready("ready after +inf - +inf round_zero");

        // --------------------------------------------------
        // Test 80: opa = -inf, opb = -inf, subtraction, round toward zero
        // --------------------------------------------------
        $display("\n--- Test: -inf - -inf, round_zero => NaN ---");
        submit_op(NEG_INF, NEG_INF, 1'b1, ROUND_ZERO);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "-inf - -inf, round_zero => NaN");
        check_ready("ready after -inf - -inf round_zero");

        // --------------------------------------------------
        // Test 81: opa = +inf, opb = -inf, addition, round toward zero
        // --------------------------------------------------
        $display("\n--- Test: +inf + -inf, round_zero => NaN ---");
        submit_op(POS_INF, NEG_INF, 1'b0, ROUND_ZERO);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "+inf + -inf, round_zero => NaN");
        check_ready("ready after +inf + -inf round_zero");

        // --------------------------------------------------
        // Test 82: opa = -inf, opb = +inf, addition, round toward zero
        // --------------------------------------------------
        $display("\n--- Test: -inf + +inf, round_zero => NaN ---");
        submit_op(NEG_INF, POS_INF, 1'b0, ROUND_ZERO);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "-inf + +inf, round_zero => NaN");
        check_ready("ready after -inf + +inf round_zero");

        // --------------------------------------------------
        // Test 83: opa = +inf, opb = -inf, subtraction, round toward zero
        // --------------------------------------------------
        $display("\n--- Test: +inf - -inf, round_zero => +inf ---");
        submit_op(POS_INF, NEG_INF, 1'b1, ROUND_ZERO);
        wait_ready();
        check_result(POS_INF, out, "+inf - -inf, round_zero => +inf");
        check_ready("ready after +inf - -inf round_zero");

        // --------------------------------------------------
        // Test 84: opa = -inf, opb = +inf, subtraction, round toward zero
        // --------------------------------------------------
        $display("\n--- Test: -inf - +inf, round_zero => -inf ---");
        submit_op(NEG_INF, POS_INF, 1'b1, ROUND_ZERO);
        wait_ready();
        check_result(NEG_INF, out, "-inf - +inf, round_zero => -inf");
        check_ready("ready after -inf - +inf round_zero");

        // --------------------------------------------------
        // Test 85: opa = +inf, opb = +inf, addition, round toward +inf
        // --------------------------------------------------
        $display("\n--- Test: +inf + +inf, round_posinf => +inf ---");
        submit_op(POS_INF, POS_INF, 1'b0, ROUND_POSINF);
        wait_ready();
        check_result(POS_INF, out, "+inf + +inf, round_posinf => +inf");
        check_ready("ready after +inf + +inf round_posinf");

        // --------------------------------------------------
        // Test 86: opa = -inf, opb = -inf, addition, round toward -inf
        // --------------------------------------------------
        $display("\n--- Test: -inf + -inf, round_neginf => -inf ---");
        submit_op(NEG_INF, NEG_INF, 1'b0, ROUND_NEGINF);
        wait_ready();
        check_result(NEG_INF, out, "-inf + -inf, round_neginf => -inf");
        check_ready("ready after -inf + -inf round_neginf");

        // --------------------------------------------------
        // Test 87: opa = +inf, opb = -inf, subtraction, round toward +inf
        // --------------------------------------------------
        $display("\n--- Test: +inf - -inf, round_posinf => +inf ---");
        submit_op(POS_INF, NEG_INF, 1'b1, ROUND_POSINF);
        wait_ready();
        check_result(POS_INF, out, "+inf - -inf, round_posinf => +inf");
        check_ready("ready after +inf - -inf round_posinf");

        // --------------------------------------------------
        // Test 88: opa = -inf, opb = +inf, subtraction, round toward -inf
        // --------------------------------------------------
        $display("\n--- Test: -inf - +inf, round_neginf => -inf ---");
        submit_op(NEG_INF, POS_INF, 1'b1, ROUND_NEGINF);
        wait_ready();
        check_result(NEG_INF, out, "-inf - +inf, round_neginf => -inf");
        check_ready("ready after -inf - +inf round_neginf");

        // --------------------------------------------------
        // Test 89: opa = +inf, opb = +inf, subtraction, round toward +inf
        // --------------------------------------------------
        $display("\n--- Test: +inf - +inf, round_posinf => NaN ---");
        submit_op(POS_INF, POS_INF, 1'b1, ROUND_POSINF);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "+inf - +inf, round_posinf => NaN");
        check_ready("ready after +inf - +inf round_posinf");

        // --------------------------------------------------
        // Test 90: opa = -inf, opb = -inf, subtraction, round toward -inf
        // --------------------------------------------------
        $display("\n--- Test: -inf - -inf, round_neginf => NaN ---");
        submit_op(NEG_INF, NEG_INF, 1'b1, ROUND_NEGINF);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "-inf - -inf, round_neginf => NaN");
        check_ready("ready after -inf - -inf round_neginf");

        // --------------------------------------------------
        // Test 91: opa = +inf, opb = -inf, addition, round toward +inf
        // --------------------------------------------------
        $display("\n--- Test: +inf + -inf, round_posinf => NaN ---");
        submit_op(POS_INF, NEG_INF, 1'b0, ROUND_POSINF);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "+inf + -inf, round_posinf => NaN");
        check_ready("ready after +inf + -inf round_posinf");

        // --------------------------------------------------
        // Test 92: opa = -inf, opb = +inf, addition, round toward -inf
        // --------------------------------------------------
        $display("\n--- Test: -inf + +inf, round_neginf => NaN ---");
        submit_op(NEG_INF, POS_INF, 1'b0, ROUND_NEGINF);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "-inf + +inf, round_neginf => NaN");
        check_ready("ready after -inf + +inf round_neginf");

        // --------------------------------------------------
        // Test 93: opa = +inf, opb = -inf, subtraction, round toward -inf
        // --------------------------------------------------
        $display("\n--- Test: +inf - -inf, round_neginf => +inf ---");
        submit_op(POS_INF, NEG_INF, 1'b1, ROUND_NEGINF);
        wait_ready();
        check_result(POS_INF, out, "+inf - -inf, round_neginf => +inf");
        check_ready("ready after +inf - -inf round_neginf");

        // --------------------------------------------------
        // Test 94: opa = -inf, opb = +inf, subtraction, round toward +inf
        // --------------------------------------------------
        $display("\n--- Test: -inf - +inf, round_posinf => -inf ---");
        submit_op(NEG_INF, POS_INF, 1'b1, ROUND_POSINF);
        wait_ready();
        check_result(NEG_INF, out, "-inf - +inf, round_posinf => -inf");
        check_ready("ready after -inf - +inf round_posinf");

        // --------------------------------------------------
        // Test 95: opa = +inf, opb = +inf, addition, round toward -inf
        // --------------------------------------------------
        $display("\n--- Test: +inf + +inf, round_neginf => +inf ---");
        submit_op(POS_INF, POS_INF, 1'b0, ROUND_NEGINF);
        wait_ready();
        check_result(POS_INF, out, "+inf + +inf, round_neginf => +inf");
        check_ready("ready after +inf + +inf round_neginf");

        // --------------------------------------------------
        // Test 96: opa = -inf, opb = -inf, addition, round toward +inf
        // --------------------------------------------------
        $display("\n--- Test: -inf + -inf, round_posinf => -inf ---");
        submit_op(NEG_INF, NEG_INF, 1'b0, ROUND_POSINF);
        wait_ready();
        check_result(NEG_INF, out, "-inf + -inf, round_posinf => -inf");
        check_ready("ready after -inf + -inf round_posinf");

        // --------------------------------------------------
        // Test 97: opa = +inf, opb = +inf, subtraction, round toward zero
        // --------------------------------------------------
        $display("\n--- Test: +inf - +inf, round_zero => NaN ---");
        submit_op(POS_INF, POS_INF, 1'b1, ROUND_ZERO);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "+inf - +inf, round_zero => NaN");
        check_ready("ready after +inf - +inf round_zero");

        // --------------------------------------------------
        // Test 98: opa = -inf, opb = -inf, subtraction, round toward zero
        // --------------------------------------------------
        $display("\n--- Test: -inf - -inf, round_zero => NaN ---");
        submit_op(NEG_INF, NEG_INF, 1'b1, ROUND_ZERO);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "-inf - -inf, round_zero => NaN");
        check_ready("ready after -inf - -inf round_zero");

        // --------------------------------------------------
        // Test 99: opa = +inf, opb = -inf, addition, round toward zero
        // --------------------------------------------------
        $display("\n--- Test: +inf + -inf, round_zero => NaN ---");
        submit_op(POS_INF, NEG_INF, 1'b0, ROUND_ZERO);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "+inf + -inf, round_zero => NaN");
        check_ready("ready after +inf + -inf round_zero");

        // --------------------------------------------------
        // Test 100: opa = -inf, opb = +inf, addition, round toward zero
        // --------------------------------------------------
        $display("\n--- Test: -inf + +inf, round_zero => NaN ---");
        submit_op(NEG_INF, POS_INF, 1'b0, ROUND_ZERO);
        wait_ready();
        check_result(64'h7FF8000000000000, out, "-inf + +inf, round_zero => NaN");
        check_ready("ready after -inf + +inf round_zero");

        // --------------------------------------------------
        // All tests completed
        // --------------------------------------------------
        $display("\n============================================");
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_SPECIAL_CASE_INFINITY]");
        $display("============================================");
        $finish;
    end

endmodule
