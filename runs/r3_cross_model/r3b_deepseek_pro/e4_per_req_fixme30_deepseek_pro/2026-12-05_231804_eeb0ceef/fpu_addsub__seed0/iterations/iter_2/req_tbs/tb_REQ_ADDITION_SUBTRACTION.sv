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

    // Maximum pipeline latency in cycles (generous upper bound)
    localparam integer MAX_LATENCY = 50;

    // Helper function: convert double-precision bits to real
    function real bits_to_real(input [63:0] bits);
        reg [10:0] exp;
        reg [51:0] frac;
        reg        sign;
        real       val;
        integer    i;
        begin
            sign = bits[63];
            exp  = bits[62:52];
            frac = bits[51:0];
            if (exp == 11'h7FF) begin
                if (frac != 0) begin
                    bits_to_real = 0.0 / 0.0;  // NaN
                end else begin
                    bits_to_real = sign ? -1.0/0.0 : 1.0/0.0;  // Infinity
                end
            end else if (exp == 0) begin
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
                val = val * 2.0**((exp - 1023));
                bits_to_real = sign ? -val : val;
            end
        end
    endfunction

    // Helper function: convert real to double-precision bits
    function [63:0] real_to_bits(input real r);
        reg [63:0] result;
        reg        sign;
        reg [10:0] exp;
        reg [51:0] frac;
        real       abs_r, mant;
        integer    e;
        begin
            if (r == 0.0) begin
                sign = (r == -0.0) ? 1'b1 : 1'b0;
                result = {sign, 11'd0, 52'd0};
            end else if (r != r) begin
                result = 64'h7FF8000000000000;  // quiet NaN
            end else if (r == 1.0/0.0) begin
                result = 64'h7FF0000000000000;
            end else if (r == -1.0/0.0) begin
                result = 64'hFFF0000000000000;
            end else begin
                sign = (r < 0.0) ? 1'b1 : 1'b0;
                abs_r = sign ? -r : r;
                e = 0;
                if (abs_r >= 1.0) begin
                    while (abs_r >= 2.0) begin
                        abs_r = abs_r / 2.0;
                        e = e + 1;
                    end
                end else begin
                    while (abs_r < 1.0) begin
                        abs_r = abs_r * 2.0;
                        e = e - 1;
                    end
                end
                exp = e + 1023;
                mant = abs_r - 1.0;
                frac = 0;
                for (e = 0; e < 52; e = e + 1) begin
                    mant = mant * 2.0;
                    if (mant >= 1.0) begin
                        frac[51-e] = 1'b1;
                        mant = mant - 1.0;
                    end else begin
                        frac[51-e] = 1'b0;
                    end
                end
                result = {sign, exp, frac};
            end
            real_to_bits = result;
        end
    endfunction

    // Task: apply reset
    task apply_reset;
        begin
            rst   = 1;
            enable = 0;
            fpu_op = 0;
            rmode  = 2'b00;
            opa    = 64'd0;
            opb    = 64'd0;
            @(posedge clk);
            rst   = 0;
            @(posedge clk);
        end
    endtask

    // Task: wait for ready with timeout, then check result
    task check_result(input [63:0] expected, input string scenario);
        integer cycle_count;
        begin
            cycle_count = 0;
            // Wait for ready or timeout
            while (ready !== 1'b1 && cycle_count < MAX_LATENCY) begin
                @(posedge clk);
                cycle_count = cycle_count + 1;
            end
            if (ready !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] %s: Timeout waiting for ready after %0d cycles", scenario, MAX_LATENCY);
            end
            // Check result
            if (out !== expected) begin
                $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] %s: Expected %h, got %h", scenario, expected, out);
            end
            // Consume the ready cycle and ensure enable is deasserted
            enable = 0;
            @(posedge clk);
        end
    endtask

    // Task: initiate operation (pulse enable for one cycle)
    task start_op(input bit op, input [1:0] rm, input [63:0] a, input [63:0] b);
        begin
            @(posedge clk);
            enable = 1;
            fpu_op = op;
            rmode  = rm;
            opa    = a;
            opb    = b;
            @(posedge clk);
            enable = 0;
        end
    endtask

    // Test scenarios
    initial begin
        real       real_a, real_b, real_expected;
        reg [63:0] expected_bits;
        string     scenario;

        clk = 0;
        apply_reset;

        // ------------------------------------------------------------
        // Scenario: addition_operation
        // ------------------------------------------------------------
        scenario = "addition_operation";
        real_a = 1.0;
        real_b = 2.0;
        real_expected = real_a + real_b;
        expected_bits = real_to_bits(real_expected);
        start_op(1'b0, 2'b00, real_to_bits(real_a), real_to_bits(real_b));
        check_result(expected_bits, scenario);

        // ------------------------------------------------------------
        // Scenario: subtraction_operation
        // ------------------------------------------------------------
        scenario = "subtraction_operation";
        real_a = 5.0;
        real_b = 3.0;
        real_expected = real_a - real_b;
        expected_bits = real_to_bits(real_expected);
        start_op(1'b1, 2'b00, real_to_bits(real_a), real_to_bits(real_b));
        check_result(expected_bits, scenario);

        // ------------------------------------------------------------
        // Scenario: sum_overflow (mantissa sum overflow during addition)
        // ------------------------------------------------------------
        scenario = "sum_overflow";
        real_a = 1.5;
        real_b = 1.5;
        real_expected = real_a + real_b;
        expected_bits = real_to_bits(real_expected);
        start_op(1'b0, 2'b00, real_to_bits(real_a), real_to_bits(real_b));
        check_result(expected_bits, scenario);

        // ------------------------------------------------------------
        // Scenario: no_sum_overflow (addition without mantissa overflow)
        // ------------------------------------------------------------
        scenario = "no_sum_overflow";
        real_a = 1.0;
        real_b = 0.5;
        real_expected = real_a + real_b;
        expected_bits = real_to_bits(real_expected);
        start_op(1'b0, 2'b00, real_to_bits(real_a), real_to_bits(real_b));
        check_result(expected_bits, scenario);

        // ------------------------------------------------------------
        // Scenario: diff_shift_gt_exponent
        // ------------------------------------------------------------
        scenario = "diff_shift_gt_exponent";
        real_a = bits_to_real(64'h3FF0000000000001);  // 1.0 + 2^-52
        real_b = 1.0;
        real_expected = real_a - real_b;
        expected_bits = real_to_bits(real_expected);
        start_op(1'b1, 2'b00, 64'h3FF0000000000001, 64'h3FF0000000000000);
        check_result(expected_bits, scenario);

        // ------------------------------------------------------------
        // Scenario: diff_shift_et_55
        // ------------------------------------------------------------
        scenario = "diff_shift_et_55";
        real_a = 1.0;
        real_b = bits_to_real(64'h3FEFFFFFFFFFFFFF);  // 1.0 - 2^-53
        real_expected = real_a - real_b;
        expected_bits = real_to_bits(real_expected);
        start_op(1'b1, 2'b00, real_to_bits(real_a), 64'h3FEFFFFFFFFFFFFF);
        check_result(expected_bits, scenario);

        // ------------------------------------------------------------
        // Scenario: a_magnitude_ge_b (|A| >= |B|)
        // ------------------------------------------------------------
        scenario = "a_magnitude_ge_b";
        real_a = -5.0;
        real_b = 3.0;
        real_expected = real_a - real_b;  // -8.0
        expected_bits = real_to_bits(real_expected);
        start_op(1'b1, 2'b00, real_to_bits(real_a), real_to_bits(real_b));
        check_result(expected_bits, scenario);

        // Another case: A = 5.0, B = -3.0, addition: 5 + (-3) = 2, |A| >= |B|
        real_a = 5.0;
        real_b = -3.0;
        real_expected = real_a + real_b;
        expected_bits = real_to_bits(real_expected);
        start_op(1'b0, 2'b00, real_to_bits(real_a), real_to_bits(real_b));
        check_result(expected_bits, {scenario, "_add"});

        // ------------------------------------------------------------
        // Scenario: b_magnitude_gt_a (|B| > |A|)
        // ------------------------------------------------------------
        scenario = "b_magnitude_gt_a";
        real_a = 3.0;
        real_b = -5.0;
        real_expected = real_a - real_b;  // 8.0
        expected_bits = real_to_bits(real_expected);
        start_op(1'b1, 2'b00, real_to_bits(real_a), real_to_bits(real_b));
        check_result(expected_bits, scenario);

        // Another case: A = -3.0, B = 5.0, addition: -3 + 5 = 2, |B| > |A|
        real_a = -3.0;
        real_b = 5.0;
        real_expected = real_a + real_b;
        expected_bits = real_to_bits(real_expected);
        start_op(1'b0, 2'b00, real_to_bits(real_a), real_to_bits(real_b));
        check_result(expected_bits, {scenario, "_add"});

        // ------------------------------------------------------------
        // Additional corner: subtraction with equal magnitudes
        // ------------------------------------------------------------
        scenario = "equal_magnitude_sub";
        real_a = 5.0;
        real_b = 5.0;
        real_expected = 0.0;
        expected_bits = real_to_bits(real_expected);
        start_op(1'b1, 2'b00, real_to_bits(real_a), real_to_bits(real_b));
        check_result(expected_bits, scenario);

        // ------------------------------------------------------------
        // Additional corner: addition with zero
        // ------------------------------------------------------------
        scenario = "add_zero";
        real_a = 0.0;
        real_b = 3.5;
        real_expected = real_a + real_b;
        expected_bits = real_to_bits(real_expected);
        start_op(1'b0, 2'b00, real_to_bits(real_a), real_to_bits(real_b));
        check_result(expected_bits, scenario);

        $display("PASS: [REQ_ADDITION_SUBTRACTION]");
        $finish;
    end

endmodule
