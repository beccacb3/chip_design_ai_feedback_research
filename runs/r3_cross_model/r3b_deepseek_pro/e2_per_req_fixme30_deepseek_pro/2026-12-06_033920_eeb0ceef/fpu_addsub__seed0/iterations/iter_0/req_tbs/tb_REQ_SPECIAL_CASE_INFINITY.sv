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
                $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: Timeout waiting for ready", test_name);
            end

            // Check result
            if (out !== exp) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: Output mismatch. Expected %h, got %h",
                       test_name, exp, out);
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
                $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: Timeout waiting for ready", test_name);
            end

            // Check that output is NaN: exponent all 1s, mantissa non-zero
            out_exp  = out[62:52];
            out_mant = out[51:0];
            if (out_exp !== 11'h7FF) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: Expected NaN (exponent=7FF), got exponent=%h",
                       test_name, out_exp);
            end
            if (out_mant === 52'h0) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] %s: Expected NaN with non-zero mantissa, got mantissa=0",
                       test_name);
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
                $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] infinity_result_ready: Timeout waiting for ready");
            end

            if (out !== POS_INF) begin
                $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] infinity_result_ready: Output mismatch. Expected %h, got %h",
                       POS_INF, out);
            end

            // Check that ready deasserts after result is consumed
            @(posedge clk);
            if (ready !== 1'b0) begin
                // Note: ready might stay high for one cycle or deassert immediately.
                // We'll just check that it eventually deasserts.
                // Wait a few cycles and check
                repeat(5) @(posedge clk);
                if (ready !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_SPECIAL_CASE_INFINITY] infinity_result_ready: ready did not deassert");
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
        $finish;
    end

endmodule
