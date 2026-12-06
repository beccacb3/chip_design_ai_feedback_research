module tb_REQ_SUBTRACTION;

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

    // Clock generation
    always #5 clk = ~clk;

    // Pipeline depth: the DUT requires multiple cycles to produce a result.
    // We wait a conservative number of cycles after asserting enable.
    localparam int PIPELINE_CYCLES = 20;

    // Helper function: decompose IEEE 754 double precision
    function automatic logic [10:0] get_exp(input logic [63:0] val);
        return val[62:52];
    endfunction

    function automatic logic [51:0] get_mant(input logic [63:0] val);
        return val[51:0];
    endfunction

    function automatic logic get_sign(input logic [63:0] val);
        return val[63];
    endfunction

    // Helper: build a double from sign, exp, mant
    function automatic logic [63:0] make_double(input logic s, input logic [10:0] e, input logic [51:0] m);
        return {s, e, m};
    endfunction

    // Helper: check if a double is denormalized (exp=0, mant!=0)
    function automatic logic is_denorm(input logic [63:0] val);
        return (get_exp(val) == 11'd0) && (get_mant(val) != 52'd0);
    endfunction

    // Helper: check if a double is zero (exp=0, mant=0)
    function automatic logic is_zero(input logic [63:0] val);
        return (get_exp(val) == 11'd0) && (get_mant(val) == 52'd0);
    endfunction

    // Helper: check if a double is infinity (exp=all ones, mant=0)
    function automatic logic is_inf(input logic [63:0] val);
        return (get_exp(val) == 11'h7FF) && (get_mant(val) == 52'd0);
    endfunction

    // Helper: check if a double is NaN (exp=all ones, mant!=0)
    function automatic logic is_nan(input logic [63:0] val);
        return (get_exp(val) == 11'h7FF) && (get_mant(val) != 52'd0);
    endfunction

    // Task: apply reset
    task automatic apply_reset;
        begin
            rst <= 1'b1;
            enable <= 1'b0;
            opa <= 64'd0;
            opb <= 64'd0;
            fpu_op <= 3'd0;
            @(posedge clk);
            rst <= 1'b0;
            @(posedge clk);
        end
    endtask

    // Task: run one operation cycle and wait for pipeline to complete
    task automatic run_op(input logic [63:0] a, input logic [63:0] b, input logic [2:0] op);
        int wait_cnt;
        begin
            opa <= a;
            opb <= b;
            fpu_op <= op;
            enable <= 1'b1;
            @(posedge clk);
            enable <= 1'b0;
            // Wait for pipeline to produce the result
            for (wait_cnt = 0; wait_cnt < PIPELINE_CYCLES; wait_cnt++) begin
                @(posedge clk);
            end
        end
    endtask

    // Task: check result against expected values
    task automatic check_result(
        input string test_name,
        input logic exp_sign,
        input logic [55:0] exp_diff,
        input logic [10:0] exp_exponent
    );
        begin
            if (sign !== exp_sign) begin
                $fatal(1, "FAIL: [REQ_SUBTRACTION] %s: sign mismatch. Expected %b, got %b",
                       test_name, exp_sign, sign);
            end
            if (diff_2 !== exp_diff) begin
                $fatal(1, "FAIL: [REQ_SUBTRACTION] %s: diff_2 mismatch. Expected 0x%h, got 0x%h",
                       test_name, exp_diff, diff_2);
            end
            if (exponent_2 !== exp_exponent) begin
                $fatal(1, "FAIL: [REQ_SUBTRACTION] %s: exponent_2 mismatch. Expected %d (0x%h), got %d (0x%h)",
                       test_name, exp_exponent, exp_exponent, exponent_2, exponent_2);
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Local variables for test stimulus
        logic [63:0] a, b;
        logic [2:0]  op_val;
        int          op_idx;

        // Initialize
        clk = 1'b0;
        rst = 1'b0;
        enable = 1'b0;
        opa = 64'd0;
        opb = 64'd0;
        fpu_op = 3'd0;

        // Apply reset
        apply_reset();

        // ------------------------------------------------------------
        // Scenario: subtraction_performed
        // Test basic subtraction: 3.0 - 1.0 = 2.0
        // 3.0 = 0x4008000000000000
        // 1.0 = 0x3FF0000000000000
        // 2.0 = 0x4000000000000000
        // Expected: sign=0, exponent_2=11'h400, diff_2=56'h10000000000000
        a = 64'h4008000000000000; // 3.0
        b = 64'h3FF0000000000000; // 1.0
        run_op(a, b, 3'd0);
        check_result("subtraction_performed_3minus1", 1'b0, 56'h10000000000000, 11'h400);

        // Another basic subtraction: 10.0 - 3.0 = 7.0
        // 10.0 = 0x4024000000000000
        // 3.0  = 0x4008000000000000
        // 7.0  = 0x401C000000000000
        a = 64'h4024000000000000; // 10.0
        b = 64'h4008000000000000; // 3.0
        run_op(a, b, 3'd0);
        check_result("subtraction_performed_10minus3", 1'b0, 56'h1C000000000000, 11'h401);

        // Test subtraction resulting in negative: 3.0 - 10.0 = -7.0
        a = 64'h4008000000000000; // 3.0
        b = 64'h4024000000000000; // 10.0
        run_op(a, b, 3'd0);
        check_result("subtraction_performed_3minus10", 1'b1, 56'h1C000000000000, 11'h401);

        // ------------------------------------------------------------
        // Scenario: subtraction_with_equal_operands
        // Test: 5.0 - 5.0 = 0.0
        a = 64'h4014000000000000; // 5.0
        b = 64'h4014000000000000; // 5.0
        run_op(a, b, 3'd0);
        check_result("subtraction_equal_5minus5", 1'b0, 56'd0, 11'd0);

        // Test: -3.0 - (-3.0) = 0.0
        a = 64'hC008000000000000; // -3.0
        b = 64'hC008000000000000; // -3.0
        run_op(a, b, 3'd0);
        check_result("subtraction_equal_neg3minusneg3", 1'b0, 56'd0, 11'd0);

        // Test: 0.0 - 0.0 = 0.0
        a = 64'd0; // 0.0
        b = 64'd0; // 0.0
        run_op(a, b, 3'd0);
        check_result("subtraction_equal_0minus0", 1'b0, 56'd0, 11'd0);

        // Test: denormalized equal operands
        a = 64'h0000000000000001;
        b = 64'h0000000000000001;
        run_op(a, b, 3'd0);
        check_result("subtraction_equal_denorm", 1'b0, 56'd0, 11'd0);

        // ------------------------------------------------------------
        // Scenario: subtraction_with_positive_result
        // Test: 3.0 - (-2.0) = 5.0
        // 3.0 = 0x4008000000000000
        // -2.0 = 0xC000000000000000
        // 5.0 = 0x4014000000000000
        a = 64'h4008000000000000; // 3.0
        b = 64'hC000000000000000; // -2.0
        run_op(a, b, 3'd0);
        check_result("subtraction_positive_3minusneg2", 1'b0, 56'h14000000000000, 11'h401);

        // Test: -2.0 - (-5.0) = 3.0
        // -2.0 = 0xC000000000000000
        // -5.0 = 0xC014000000000000
        // 3.0 = 0x4008000000000000
        a = 64'hC000000000000000; // -2.0
        b = 64'hC014000000000000; // -5.0
        run_op(a, b, 3'd0);
        check_result("subtraction_positive_neg2minusneg5", 1'b0, 56'h18000000000000, 11'h400);

        // Test: Large positive result from subtraction of close numbers
        // 1.0 - 0.9999999999999999 = 2^-52
        // 1.0 = 0x3FF0000000000000
        // 0.9999999999999999 = 0x3FEFFFFFFFFFFFFF
        // 2^-52 = 0x3CB0000000000000
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h3FEFFFFFFFFFFFFF; // 1.0 - epsilon
        run_op(a, b, 3'd0);
        check_result("subtraction_positive_1minusNear1", 1'b0, 56'h10000000000000, 11'h3CB);

        // Test: Subtraction with denormalized result
        // 2^-1022 - 2^-1023 = 2^-1023 (denormalized)
        // 2^-1022 = 0x0010000000000000
        // 2^-1023 = 0x0008000000000000
        a = 64'h0010000000000000; // 2^-1022
        b = 64'h0008000000000000; // 2^-1023
        run_op(a, b, 3'd0);
        check_result("subtraction_positive_denorm_result", 1'b0, 56'h08000000000000, 11'd0);

        // Test: Subtraction with exponent difference > 55
        // 2^60 - 1.0 ≈ 2^60
        // 2^60 = 0x43B0000000000000
        // 1.0 = 0x3FF0000000000000
        a = 64'h43B0000000000000; // 2^60
        b = 64'h3FF0000000000000; // 1.0
        run_op(a, b, 3'd0);
        check_result("subtraction_large_exp_diff", 1'b0, 56'h10000000000000, 11'h43B);

        // Test: Subtraction with denormalized operands
        // 0x3 - 0x1 = 0x2
        a = 64'h0000000000000003;
        b = 64'h0000000000000001;
        run_op(a, b, 3'd0);
        check_result("subtraction_denorm_small", 1'b0, 56'h00000000000002, 11'd0);

        // Test: Subtraction with one denormalized, one normalized
        // 2^-1022 - smallest denorm ≈ 2^-1022
        a = 64'h0010000000000000; // 2^-1022
        b = 64'h0000000000000001; // smallest denorm
        run_op(a, b, 3'd0);
        if (sign !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SUBTRACTION] subtraction_norm_minus_tiny_denorm: sign mismatch");
        end
        if (exponent_2 !== 11'd1) begin
            $fatal(1, "FAIL: [REQ_SUBTRACTION] subtraction_norm_minus_tiny_denorm: exponent_2 mismatch. Expected 1, got %d", exponent_2);
        end
        if (diff_2 !== 56'h0FFFFFFFFFFFFF && diff_2 !== 56'h10000000000000) begin
            $fatal(1, "FAIL: [REQ_SUBTRACTION] subtraction_norm_minus_tiny_denorm: diff_2 unexpected value 0x%h", diff_2);
        end

        // Test: Subtraction with zero
        // 5.0 - 0.0 = 5.0
        a = 64'h4014000000000000; // 5.0
        b = 64'd0; // 0.0
        run_op(a, b, 3'd0);
        check_result("subtraction_5minus0", 1'b0, 56'h14000000000000, 11'h401);

        // 0.0 - 5.0 = -5.0
        a = 64'd0;
        b = 64'h4014000000000000; // 5.0
        run_op(a, b, 3'd0);
        check_result("subtraction_0minus5", 1'b1, 56'h14000000000000, 11'h401);

        // Test: Subtraction with infinity
        // Inf - 5.0 = Inf
        a = 64'h7FF0000000000000; // +Inf
        b = 64'h4014000000000000; // 5.0
        run_op(a, b, 3'd0);
        if (sign !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SUBTRACTION] inf_minus_5: sign should be 0");
        end

        // Test: Subtraction with NaN
        a = 64'h7FF8000000000000; // NaN
        b = 64'h4014000000000000; // 5.0
        run_op(a, b, 3'd0);
        // No detailed check, just ensuring no crash

        // Test: Subtraction with negative zero
        // -0.0 - 0.0 = -0.0 or 0.0
        a = 64'h8000000000000000; // -0.0
        b = 64'd0; // 0.0
        run_op(a, b, 3'd0);
        if (diff_2 !== 56'd0 || exponent_2 !== 11'd0) begin
            $fatal(1, "FAIL: [REQ_SUBTRACTION] neg0_minus_0: expected zero result");
        end

        // Test: Subtraction with very close numbers causing massive cancellation
        // 1.0000000000000002 - 1.0 = 2^-52
        // 1.0000000000000002 = 0x3FF0000000000001
        // 1.0 = 0x3FF0000000000000
        a = 64'h3FF0000000000001; // 1.0 + epsilon
        b = 64'h3FF0000000000000; // 1.0
        run_op(a, b, 3'd0);
        check_result("subtraction_cancellation", 1'b0, 56'h10000000000000, 11'h3CB);

        // Test: Subtraction with fpu_op variations
        // Use a pre-declared variable to avoid inline cast issues
        a = 64'h4008000000000000; // 3.0
        b = 64'h3FF0000000000000; // 1.0
        for (op_idx = 0; op_idx < 8; op_idx++) begin
            op_val = op_idx[2:0];
            run_op(a, b, op_val);
            if (sign !== 1'b0 || exponent_2 !== 11'h400 || diff_2 !== 56'h10000000000000) begin
                $fatal(1, "FAIL: [REQ_SUBTRACTION] fpu_op variation %d: unexpected result", op_idx);
            end
        end

        // All tests passed
        $display("PASS: [REQ_SUBTRACTION]");
        $finish;
    end

endmodule
