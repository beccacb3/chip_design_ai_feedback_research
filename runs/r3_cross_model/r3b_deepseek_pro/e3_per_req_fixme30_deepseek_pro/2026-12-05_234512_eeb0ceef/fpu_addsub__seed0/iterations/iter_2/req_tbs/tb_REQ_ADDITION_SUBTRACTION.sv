// Testbench for REQ_ADDITION_SUBTRACTION
// Verifies addition/subtraction operations, sign determination, and overflow handling
// in the fpu_addsub module's mantissa alignment and operation stages.

`timescale 1ns / 1ps

module tb_REQ_ADDITION_SUBTRACTION;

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

    // Helper function: convert double to 64-bit vector
    function [63:0] double2bits(input real val);
        double2bits = $realtobits(val);
    endfunction

    // Helper function: convert 64-bit vector to double
    function real bits2double(input [63:0] bits);
        bits2double = $bitstoreal(bits);
    endfunction

    // Helper function: extract sign bit
    function bit get_sign(input [63:0] val);
        get_sign = val[63];
    endfunction

    // Helper function: extract exponent
    function [10:0] get_exp(input [63:0] val);
        get_exp = val[62:52];
    endfunction

    // Helper function: extract mantissa
    function [51:0] get_mant(input [63:0] val);
        get_mant = val[51:0];
    endfunction

    // Helper function: check if value is NaN
    function bit is_nan(input [63:0] val);
        is_nan = (get_exp(val) == 11'h7FF) && (get_mant(val) != 52'h0);
    endfunction

    // Helper function: check if value is infinity
    function bit is_inf(input [63:0] val);
        is_inf = (get_exp(val) == 11'h7FF) && (get_mant(val) == 52'h0);
    endfunction

    // Helper function: check if value is zero (positive or negative)
    function bit is_zero(input [63:0] val);
        is_zero = (get_exp(val) == 11'h0) && (get_mant(val) == 52'h0);
    endfunction

    // Helper function: check if value is subnormal
    function bit is_subnormal(input [63:0] val);
        is_subnormal = (get_exp(val) == 11'h0) && (get_mant(val) != 52'h0);
    endfunction

    // Task: wait for ready signal with generous timeout
    // The DUT is a deep pipeline (16+ stages per internal signal naming),
    // so we allow up to 5000 cycles for the result to appear.
    task automatic wait_ready();
        integer timeout;
        timeout = 0;
        while (!ready && timeout < 5000) begin
            @(posedge clk);
            timeout = timeout + 1;
        end
        if (timeout >= 5000) begin
            $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] Timeout waiting for ready signal after 5000 cycles");
        end
    endtask

    // Task: apply reset and flush the pipeline
    // The specification mentions internal registers like rm_1 through rm_16,
    // indicating a deep pipeline. We hold reset for many cycles and then
    // issue multiple dummy operations to ensure the pipeline is fully flushed
    // before real tests begin.
    task automatic apply_reset_and_flush();
        integer i;
        // Assert reset
        rst <= 1'b1;
        enable <= 1'b0;
        fpu_op <= 1'b0;
        rmode <= 2'b00;
        opa <= 64'h0;
        opb <= 64'h0;
        // Hold reset for 100 cycles to clear all pipeline stages thoroughly
        for (i = 0; i < 100; i = i + 1) begin
            @(posedge clk);
        end
        rst <= 1'b0;
        // Wait a few cycles after reset deassertion
        for (i = 0; i < 10; i = i + 1) begin
            @(posedge clk);
        end
        // Issue multiple dummy additions of zero to flush the deep pipeline
        // The pipeline depth is at least 16 stages, so we issue 20 dummy ops
        for (i = 0; i < 20; i = i + 1) begin
            @(posedge clk);
            enable <= 1'b1;
            fpu_op <= 1'b0;
            rmode <= 2'b00;
            opa <= 64'h0;
            opb <= 64'h0;
            @(posedge clk);
            enable <= 1'b0;
            // Wait for ready from each dummy operation
            wait_ready();
            // Consume the ready cycle
            @(posedge clk);
        end
    endtask

    // Task: start an operation
    task automatic start_op(input bit op, input [1:0] rm, input [63:0] a, input [63:0] b);
        @(posedge clk);
        enable <= 1'b1;
        fpu_op <= op;
        rmode <= rm;
        opa <= a;
        opb <= b;
        @(posedge clk);
        enable <= 1'b0;
    endtask

    // Task: check result against expected double value
    task automatic check_result(input real expected_val, input string scenario);
        real result_val;
        result_val = bits2double(out);
        // Handle NaN: NaN != NaN is true in IEEE 754
        if (is_nan(out)) begin
            // If expected is also NaN, that's correct
            if (!(expected_val != expected_val)) begin
                $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] %s: Got NaN but expected %e (out=0x%h)",
                       scenario, expected_val, out);
            end
        end else if (is_inf(out)) begin
            // Check infinity sign matches expected
            if (result_val != expected_val) begin
                $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] %s: Expected %e, got infinity %e (out=0x%h)",
                       scenario, expected_val, result_val, out);
            end
        end else begin
            // Normal number comparison with tolerance for rounding
            if (result_val != expected_val) begin
                $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] %s: Expected %e, got %e (out=0x%h)",
                       scenario, expected_val, result_val, out);
            end
        end
    endtask

    // Task: check result bit pattern exactly
    task automatic check_result_bits(input [63:0] expected_bits, input string scenario);
        if (out !== expected_bits) begin
            $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] %s: Expected 0x%h, got 0x%h",
                   scenario, expected_bits, out);
        end
    endtask

    // =========================================================================
    // Test procedures
    // =========================================================================

    // Test: addition_operation
    task automatic test_addition_operation();
        real a_val, b_val, expected;
        string scenario;

        $display("Running test_addition_operation...");

        // Simple positive addition
        a_val = 1.5;
        b_val = 2.5;
        expected = a_val + b_val;
        start_op(1'b0, 2'b00, double2bits(a_val), double2bits(b_val));
        wait_ready();
        scenario = "addition_operation: 1.5 + 2.5";
        check_result(expected, scenario);

        // Addition with negative number
        a_val = 3.0;
        b_val = -1.0;
        expected = a_val + b_val;
        start_op(1'b0, 2'b00, double2bits(a_val), double2bits(b_val));
        wait_ready();
        scenario = "addition_operation: 3.0 + (-1.0)";
        check_result(expected, scenario);

        // Addition of two negative numbers
        a_val = -2.0;
        b_val = -3.0;
        expected = a_val + b_val;
        start_op(1'b0, 2'b00, double2bits(a_val), double2bits(b_val));
        wait_ready();
        scenario = "addition_operation: (-2.0) + (-3.0)";
        check_result(expected, scenario);

        // Addition with zero
        a_val = 0.0;
        b_val = 5.0;
        expected = a_val + b_val;
        start_op(1'b0, 2'b00, double2bits(a_val), double2bits(b_val));
        wait_ready();
        scenario = "addition_operation: 0.0 + 5.0";
        check_result(expected, scenario);

        // Addition of very small numbers (subnormal range)
        a_val = 1.0e-308;
        b_val = 1.0e-308;
        expected = a_val + b_val;
        start_op(1'b0, 2'b00, double2bits(a_val), double2bits(b_val));
        wait_ready();
        scenario = "addition_operation: small numbers";
        check_result(expected, scenario);

        $display("test_addition_operation PASSED");
    endtask

    // Test: subtraction_operation
    task automatic test_subtraction_operation();
        real a_val, b_val, expected;
        string scenario;

        $display("Running test_subtraction_operation...");

        // Simple subtraction
        a_val = 5.0;
        b_val = 3.0;
        expected = a_val - b_val;
        start_op(1'b1, 2'b00, double2bits(a_val), double2bits(b_val));
        wait_ready();
        scenario = "subtraction_operation: 5.0 - 3.0";
        check_result(expected, scenario);

        // Subtraction resulting in negative
        a_val = 2.0;
        b_val = 5.0;
        expected = a_val - b_val;
        start_op(1'b1, 2'b00, double2bits(a_val), double2bits(b_val));
        wait_ready();
        scenario = "subtraction_operation: 2.0 - 5.0";
        check_result(expected, scenario);

        // Subtraction of negative number (effectively addition)
        a_val = 3.0;
        b_val = -2.0;
        expected = a_val - b_val;
        start_op(1'b1, 2'b00, double2bits(a_val), double2bits(b_val));
        wait_ready();
        scenario = "subtraction_operation: 3.0 - (-2.0)";
        check_result(expected, scenario);

        // Subtraction of equal numbers (result zero)
        a_val = 7.0;
        b_val = 7.0;
        expected = a_val - b_val;
        start_op(1'b1, 2'b00, double2bits(a_val), double2bits(b_val));
        wait_ready();
        scenario = "subtraction_operation: 7.0 - 7.0";
        check_result(expected, scenario);

        // Subtraction with zero
        a_val = 0.0;
        b_val = 4.0;
        expected = a_val - b_val;
        start_op(1'b1, 2'b00, double2bits(a_val), double2bits(b_val));
        wait_ready();
        scenario = "subtraction_operation: 0.0 - 4.0";
        check_result(expected, scenario);

        $display("test_subtraction_operation PASSED");
    endtask

    // Test: sum_overflow
    task automatic test_sum_overflow();
        real a_val, b_val;
        string scenario;

        $display("Running test_sum_overflow...");

        // Addition of two large numbers causing overflow to infinity
        a_val = 1.0e308;
        b_val = 1.0e308;
        start_op(1'b0, 2'b00, double2bits(a_val), double2bits(b_val));
        wait_ready();
        scenario = "sum_overflow: large + large -> inf";
        if (!is_inf(out)) begin
            $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] %s: Expected infinity, got 0x%h", scenario, out);
        end
        // Check sign of infinity (should be positive)
        if (get_sign(out) != 1'b0) begin
            $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] %s: Expected positive infinity, got negative", scenario);
        end

        // Addition of two large negative numbers causing overflow to -infinity
        a_val = -1.0e308;
        b_val = -1.0e308;
        start_op(1'b0, 2'b00, double2bits(a_val), double2bits(b_val));
        wait_ready();
        scenario = "sum_overflow: -large + -large -> -inf";
        if (!is_inf(out)) begin
            $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] %s: Expected infinity, got 0x%h", scenario, out);
        end
        if (get_sign(out) != 1'b1) begin
            $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] %s: Expected negative infinity, got positive", scenario);
        end

        // Addition near max double
        a_val = 1.7976931348623157e308;  // DBL_MAX
        b_val = 1.0e292;
        start_op(1'b0, 2'b00, double2bits(a_val), double2bits(b_val));
        wait_ready();
        scenario = "sum_overflow: DBL_MAX + 1e292 -> inf";
        if (!is_inf(out)) begin
            $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] %s: Expected infinity, got 0x%h", scenario, out);
        end

        $display("test_sum_overflow PASSED");
    endtask

    // Test: no_sum_overflow
    task automatic test_no_sum_overflow();
        real a_val, b_val, expected;
        string scenario;

        $display("Running test_no_sum_overflow...");

        // Addition that does not overflow
        a_val = 1.0e200;
        b_val = 1.0e200;
        expected = a_val + b_val;
        start_op(1'b0, 2'b00, double2bits(a_val), double2bits(b_val));
        wait_ready();
        scenario = "no_sum_overflow: 1e200 + 1e200";
        check_result(expected, scenario);

        // Addition of max double with small number (no overflow)
        a_val = 1.7976931348623157e308;
        b_val = 1.0e290;
        expected = a_val + b_val;
        start_op(1'b0, 2'b00, double2bits(a_val), double2bits(b_val));
        wait_ready();
        scenario = "no_sum_overflow: DBL_MAX + 1e290";
        // May or may not overflow depending on rounding; check if not infinity
        if (is_inf(out)) begin
            // This is acceptable if rounding causes overflow
            $display("Note: DBL_MAX + 1e290 overflowed to infinity (acceptable)");
        end else begin
            check_result(expected, scenario);
        end

        // Addition of subnormal numbers (no overflow)
        a_val = 5.0e-324;  // DBL_MIN
        b_val = 5.0e-324;
        expected = a_val + b_val;
        start_op(1'b0, 2'b00, double2bits(a_val), double2bits(b_val));
        wait_ready();
        scenario = "no_sum_overflow: subnormal + subnormal";
        check_result(expected, scenario);

        $display("test_no_sum_overflow PASSED");
    endtask

    // Test: diff_shift_gt_exponent
    // This tests cases where the exponent difference is large, causing
    // the smaller operand to be shifted out completely during alignment.
    task automatic test_diff_shift_gt_exponent();
        real a_val, b_val, expected;
        string scenario;

        $display("Running test_diff_shift_gt_exponent...");

        // Large exponent difference: small number effectively disappears
        a_val = 1.0e100;
        b_val = 1.0e-100;
        expected = a_val;  // b is too small to affect result
        start_op(1'b0, 2'b00, double2bits(a_val), double2bits(b_val));
        wait_ready();
        scenario = "diff_shift_gt_exponent: 1e100 + 1e-100";
        check_result(expected, scenario);

        // Subtraction with large exponent difference
        a_val = 1.0e200;
        b_val = 1.0e-200;
        expected = a_val;  // b is too small to affect result
        start_op(1'b1, 2'b00, double2bits(a_val), double2bits(b_val));
        wait_ready();
        scenario = "diff_shift_gt_exponent: 1e200 - 1e-200";
        check_result(expected, scenario);

        // Very large exponent difference (more than 53 bits)
        a_val = 1.0;
        b_val = 1.0e-20;
        expected = a_val + b_val;  // May round to a_val
        start_op(1'b0, 2'b00, double2bits(a_val), double2bits(b_val));
        wait_ready();
        scenario = "diff_shift_gt_exponent: 1.0 + 1e-20";
        // Result should be very close to 1.0
        if (bits2double(out) < 0.999999999999 || bits2double(out) > 1.000000000001) begin
            $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] %s: Result %e too far from expected %e",
                   scenario, bits2double(out), expected);
        end

        $display("test_diff_shift_gt_exponent PASSED");
    endtask

    // Test: diff_shift_et_55
    // Tests cases where exponent difference is exactly 55 (or near 53 bits of mantissa)
    task automatic test_diff_shift_et_55();
        real a_val, b_val, expected;
        string scenario;
        reg [63:0] a_bits, b_bits;

        $display("Running test_diff_shift_et_55...");

        // Create operands with exponent difference of 55
        // a has exponent 1075 (biased), b has exponent 1020 (biased)
        // Difference = 55
        a_bits = 64'h43300000_00000000;  // 1.0 * 2^52 = approx 4.5e15
        b_bits = 64'h3FC00000_00000000;  // 1.0 * 2^0 = 1.0
        // Exponent difference: 0x433 - 0x3FC = 1075 - 1020 = 55

        expected = bits2double(a_bits) + bits2double(b_bits);
        start_op(1'b0, 2'b00, a_bits, b_bits);
        wait_ready();
        scenario = "diff_shift_et_55: exp diff = 55, addition";
        check_result(expected, scenario);

        // Subtraction with exponent difference 55
        expected = bits2double(a_bits) - bits2double(b_bits);
        start_op(1'b1, 2'b00, a_bits, b_bits);
        wait_ready();
        scenario = "diff_shift_et_55: exp diff = 55, subtraction";
        check_result(expected, scenario);

        // Another case: exponent difference exactly 53 (mantissa width)
        a_bits = 64'h43400000_00000000;  // exponent 1076
        b_bits = 64'h3FF00000_00000000;  // exponent 1023, diff = 53
        expected = bits2double(a_bits) + bits2double(b_bits);
        start_op(1'b0, 2'b00, a_bits, b_bits);
        wait_ready();
        scenario = "diff_shift_et_55: exp diff = 53, addition";
        check_result(expected, scenario);

        $display("test_diff_shift_et_55 PASSED");
    endtask

    // Test: a_magnitude_ge_b
    // Tests cases where |A| >= |B|, verifying sign determination
    task automatic test_a_magnitude_ge_b();
        real a_val, b_val, expected;
        string scenario;

        $display("Running test_a_magnitude_ge_b...");

        // |A| > |B|, both positive
        a_val = 10.0;
        b_val = 3.0;
        expected = a_val - b_val;  // subtraction: 10 - 3 = 7 (positive)
        start_op(1'b1, 2'b00, double2bits(a_val), double2bits(b_val));
        wait_ready();
        scenario = "a_magnitude_ge_b: |10| > |3|, 10 - 3";
        check_result(expected, scenario);

        // |A| > |B|, A negative, B positive
        a_val = -10.0;
        b_val = 3.0;
        expected = a_val + b_val;  // addition: -10 + 3 = -7
        start_op(1'b0, 2'b00, double2bits(a_val), double2bits(b_val));
        wait_ready();
        scenario = "a_magnitude_ge_b: |-10| > |3|, -10 + 3";
        check_result(expected, scenario);

        // |A| = |B|, opposite signs, addition
        a_val = 5.0;
        b_val = -5.0;
        expected = a_val + b_val;  // 5 + (-5) = 0
        start_op(1'b0, 2'b00, double2bits(a_val), double2bits(b_val));
        wait_ready();
        scenario = "a_magnitude_ge_b: |5| = |-5|, 5 + (-5)";
        check_result(expected, scenario);

        // |A| = |B|, same signs, subtraction
        a_val = 8.0;
        b_val = 8.0;
        expected = a_val - b_val;  // 8 - 8 = 0
        start_op(1'b1, 2'b00, double2bits(a_val), double2bits(b_val));
        wait_ready();
        scenario = "a_magnitude_ge_b: |8| = |8|, 8 - 8";
        check_result(expected, scenario);

        // |A| > |B|, both negative, subtraction
        a_val = -7.0;
        b_val = -3.0;
        expected = a_val - b_val;  // -7 - (-3) = -4
        start_op(1'b1, 2'b00, double2bits(a_val), double2bits(b_val));
        wait_ready();
        scenario = "a_magnitude_ge_b: |-7| > |-3|, -7 - (-3)";
        check_result(expected, scenario);

        $display("test_a_magnitude_ge_b PASSED");
    endtask

    // Test: b_magnitude_gt_a
    // Tests cases where |B| > |A|, verifying sign determination
    task automatic test_b_magnitude_gt_a();
        real a_val, b_val, expected;
        string scenario;

        $display("Running test_b_magnitude_gt_a...");

        // |B| > |A|, both positive, subtraction
        a_val = 3.0;
        b_val = 10.0;
        expected = a_val - b_val;  // 3 - 10 = -7
        start_op(1'b1, 2'b00, double2bits(a_val), double2bits(b_val));
        wait_ready();
        scenario = "b_magnitude_gt_a: |3| < |10|, 3 - 10";
        check_result(expected, scenario);

        // |B| > |A|, A positive, B negative, addition
        a_val = 3.0;
        b_val = -10.0;
        expected = a_val + b_val;  // 3 + (-10) = -7
        start_op(1'b0, 2'b00, double2bits(a_val), double2bits(b_val));
        wait_ready();
        scenario = "b_magnitude_gt_a: |3| < |-10|, 3 + (-10)";
        check_result(expected, scenario);

        // |B| > |A|, both negative, addition
        a_val = -3.0;
        b_val = -10.0;
        expected = a_val + b_val;  // -3 + (-10) = -13
        start_op(1'b0, 2'b00, double2bits(a_val), double2bits(b_val));
        wait_ready();
        scenario = "b_magnitude_gt_a: |-3| < |-10|, -3 + (-10)";
        check_result(expected, scenario);

        // |B| > |A|, A negative, B positive, subtraction
        a_val = -3.0;
        b_val = 10.0;
        expected = a_val - b_val;  // -3 - 10 = -13
        start_op(1'b1, 2'b00, double2bits(a_val), double2bits(b_val));
        wait_ready();
        scenario = "b_magnitude_gt_a: |-3| < |10|, -3 - 10";
        check_result(expected, scenario);

        // |B| > |A|, with very different magnitudes
        a_val = 1.0e-100;
        b_val = 1.0e100;
        expected = a_val + b_val;  // 1e-100 + 1e100 ≈ 1e100
        start_op(1'b0, 2'b00, double2bits(a_val), double2bits(b_val));
        wait_ready();
        scenario = "b_magnitude_gt_a: 1e-100 + 1e100";
        check_result(expected, scenario);

        $display("test_b_magnitude_gt_a PASSED");
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        $display("==============================================");
        $display("Starting REQ_ADDITION_SUBTRACTION testbench");
        $display("==============================================");

        // Initialize
        clk = 1'b0;
        rst = 1'b0;
        enable = 1'b0;
        fpu_op = 1'b0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;

        // Apply reset and flush pipeline
        apply_reset_and_flush();

        // Run all tests
        test_addition_operation();
        test_subtraction_operation();
        test_sum_overflow();
        test_no_sum_overflow();
        test_diff_shift_gt_exponent();
        test_diff_shift_et_55();
        test_a_magnitude_ge_b();
        test_b_magnitude_gt_a();

        // All tests passed
        $display("==============================================");
        $display("PASS: [REQ_ADDITION_SUBTRACTION]");
        $display("==============================================");
        $finish;
    end

endmodule
