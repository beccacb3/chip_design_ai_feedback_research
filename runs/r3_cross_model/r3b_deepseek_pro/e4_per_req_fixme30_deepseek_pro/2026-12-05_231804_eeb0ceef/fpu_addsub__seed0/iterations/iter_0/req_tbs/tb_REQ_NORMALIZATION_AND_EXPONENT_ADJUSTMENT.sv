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

    // Helper function: convert double to 64-bit vector
    function [63:0] double2bits(input real val);
        double2bits = $realtobits(val);
    endfunction

    // Helper function: convert 64-bit vector to double
    function real bits2double(input [63:0] bits);
        bits2double = $bitstoreal(bits);
    endfunction

    // Helper function: check if value is NaN
    function automatic is_nan(input [63:0] val);
        logic [10:0] exp;
        logic [51:0] mant;
        exp = val[62:52];
        mant = val[51:0];
        is_nan = (exp == 11'h7FF) && (mant != 52'h0);
    endfunction

    // Helper function: check if value is infinity
    function automatic is_inf(input [63:0] val);
        logic [10:0] exp;
        logic [51:0] mant;
        exp = val[62:52];
        mant = val[51:0];
        is_inf = (exp == 11'h7FF) && (mant == 52'h0);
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

    // Task: wait for ready signal
    task wait_ready();
        int timeout;
        timeout = 0;
        while (!ready && timeout < 100) begin
            @(posedge clk);
            timeout = timeout + 1;
        end
        if (timeout >= 100) begin
            $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Timeout waiting for ready signal");
        end
    endtask

    // Task: perform operation and check result
    task perform_op_and_check(
        input [63:0] a,
        input [63:0] b,
        input        op,
        input [1:0]  rnd,
        input [63:0] expected,
        input string scenario
    );
        real real_a, real_b, real_expected, real_result;
        real tolerance;

        // Apply inputs
        @(posedge clk);
        enable = 1;
        fpu_op = op;
        rmode = rnd;
        opa = a;
        opb = b;
        @(posedge clk);
        enable = 0;

        // Wait for result
        wait_ready();

        // Check result
        if (is_nan(expected)) begin
            if (!is_nan(out)) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Expected NaN, got %h", scenario, out);
            end
        end else if (is_inf(expected)) begin
            if (out !== expected) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Expected %h, got %h", scenario, expected, out);
            end
        end else begin
            // For normal numbers, compare with tolerance
            real_expected = bits2double(expected);
            real_result = bits2double(out);
            tolerance = 1.0e-15;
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
        clk = 0;
        rst = 0;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;

        // Apply reset
        apply_reset();

        $display("=== Testing REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT ===");

        // ---------------------------------------------------------------------
        // Scenario: addition_result - Basic addition with normalization
        // ---------------------------------------------------------------------
        begin
            real a_val, b_val, expected_val;
            a_val = 1.5;  // 1.5 = 1.1b * 2^0
            b_val = 2.5;  // 2.5 = 1.01b * 2^1
            expected_val = a_val + b_val;  // 4.0
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b0,           // addition
                2'b00,          // round to nearest even
                double2bits(expected_val),
                "addition_result: 1.5 + 2.5 = 4.0"
            );
        end

        // ---------------------------------------------------------------------
        // Scenario: subtraction_result - Basic subtraction with normalization
        // ---------------------------------------------------------------------
        begin
            real a_val, b_val, expected_val;
            a_val = 5.0;
            b_val = 3.0;
            expected_val = a_val - b_val;  // 2.0
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b1,           // subtraction
                2'b00,          // round to nearest even
                double2bits(expected_val),
                "subtraction_result: 5.0 - 3.0 = 2.0"
            );
        end

        // ---------------------------------------------------------------------
        // Scenario: sum_round_overflow - Addition causing mantissa overflow
        // requiring exponent adjustment
        // ---------------------------------------------------------------------
        begin
            real a_val, b_val, expected_val;
            // Use values that when added cause mantissa overflow (carry out)
            // 1.5 = 1.1b * 2^0, 1.5 = 1.1b * 2^0
            // Sum = 3.0 = 1.1b * 2^1 (mantissa overflow, exponent adjusted)
            a_val = 1.5;
            b_val = 1.5;
            expected_val = a_val + b_val;  // 3.0
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b0,           // addition
                2'b00,          // round to nearest even
                double2bits(expected_val),
                "sum_round_overflow: 1.5 + 1.5 = 3.0 (mantissa overflow, exponent adjusted)"
            );
        end

        // ---------------------------------------------------------------------
        // Scenario: no_sum_round_overflow - Addition without mantissa overflow
        // ---------------------------------------------------------------------
        begin
            real a_val, b_val, expected_val;
            // 1.0 = 1.0b * 2^0, 0.5 = 1.0b * 2^-1
            // Sum = 1.5 = 1.1b * 2^0 (no overflow)
            a_val = 1.0;
            b_val = 0.5;
            expected_val = a_val + b_val;  // 1.5
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b0,           // addition
                2'b00,          // round to nearest even
                double2bits(expected_val),
                "no_sum_round_overflow: 1.0 + 0.5 = 1.5 (no mantissa overflow)"
            );
        end

        // ---------------------------------------------------------------------
        // Scenario: diff_round_overflow - Subtraction causing mantissa underflow
        // requiring normalization shift and exponent adjustment
        // ---------------------------------------------------------------------
        begin
            real a_val, b_val, expected_val;
            // 1.0 = 1.0b * 2^0, 0.75 = 1.1b * 2^-1
            // Diff = 0.25 = 1.0b * 2^-2 (requires left shift normalization)
            a_val = 1.0;
            b_val = 0.75;
            expected_val = a_val - b_val;  // 0.25
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b1,           // subtraction
                2'b00,          // round to nearest even
                double2bits(expected_val),
                "diff_round_overflow: 1.0 - 0.75 = 0.25 (mantissa underflow, exponent adjusted)"
            );
        end

        // ---------------------------------------------------------------------
        // Scenario: no_diff_round_overflow - Subtraction without requiring
        // significant normalization shift
        // ---------------------------------------------------------------------
        begin
            real a_val, b_val, expected_val;
            // 3.0 = 1.1b * 2^1, 1.0 = 1.0b * 2^0
            // Diff = 2.0 = 1.0b * 2^1 (no significant normalization needed)
            a_val = 3.0;
            b_val = 1.0;
            expected_val = a_val - b_val;  // 2.0
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b1,           // subtraction
                2'b00,          // round to nearest even
                double2bits(expected_val),
                "no_diff_round_overflow: 3.0 - 1.0 = 2.0 (no significant normalization)"
            );
        end

        // ---------------------------------------------------------------------
        // Additional corner cases for normalization
        // ---------------------------------------------------------------------

        // Addition with very different exponents
        begin
            real a_val, b_val, expected_val;
            a_val = 1.0e10;     // Large number
            b_val = 1.0e-10;   // Very small number
            expected_val = a_val + b_val;  // Should be approximately a_val
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b0,           // addition
                2'b00,          // round to nearest even
                double2bits(expected_val),
                "addition_result: large + tiny = large (exponent alignment)"
            );
        end

        // Subtraction resulting in very small number (potential underflow)
        begin
            real a_val, b_val, expected_val;
            a_val = 1.000000000000001;  // Very close numbers
            b_val = 1.000000000000000;
            expected_val = a_val - b_val;  // Very small difference
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b1,           // subtraction
                2'b00,          // round to nearest even
                double2bits(expected_val),
                "diff_round_overflow: very close numbers subtraction (normalization shift)"
            );
        end

        // Addition with negative numbers
        begin
            real a_val, b_val, expected_val;
            a_val = -3.5;
            b_val = 1.5;
            expected_val = a_val + b_val;  // -2.0
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b0,           // addition
                2'b00,          // round to nearest even
                double2bits(expected_val),
                "addition_result: -3.5 + 1.5 = -2.0"
            );
        end

        // Subtraction with negative numbers
        begin
            real a_val, b_val, expected_val;
            a_val = -1.0;
            b_val = -3.0;
            expected_val = a_val - b_val;  // 2.0
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b1,           // subtraction
                2'b00,          // round to nearest even
                double2bits(expected_val),
                "subtraction_result: -1.0 - (-3.0) = 2.0"
            );
        end

        // Sum overflow with rounding causing exponent increment
        begin
            real a_val, b_val, expected_val;
            // Use values close to max double
            a_val = 1.0e308;
            b_val = 1.0e308;
            expected_val = a_val + b_val;  // Should be infinity
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b0,           // addition
                2'b00,          // round to nearest even
                double2bits(expected_val),
                "sum_round_overflow: overflow to infinity"
            );
        end

        // Subtraction causing cancellation and requiring normalization
        begin
            real a_val, b_val, expected_val;
            a_val = 1.000000000000001;
            b_val = 1.000000000000000;
            expected_val = a_val - b_val;
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b1,           // subtraction
                2'b00,          // round to nearest even
                double2bits(expected_val),
                "diff_round_overflow: cancellation requiring left shift"
            );
        end

        // Test with round towards zero mode
        begin
            real a_val, b_val, expected_val;
            a_val = 1.5;
            b_val = 1.5;
            expected_val = 3.0;
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b0,           // addition
                2'b01,          // round towards zero
                double2bits(expected_val),
                "sum_round_overflow with round towards zero"
            );
        end

        // Test with round towards +inf
        begin
            real a_val, b_val, expected_val;
            a_val = 1.0;
            b_val = 0.75;
            expected_val = 0.25;
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b1,           // subtraction
                2'b10,          // round towards +inf
                double2bits(expected_val),
                "diff_round_overflow with round towards +inf"
            );
        end

        // Test with round towards -inf
        begin
            real a_val, b_val, expected_val;
            a_val = 1.0;
            b_val = 0.5;
            expected_val = 1.5;
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b0,           // addition
                2'b11,          // round towards -inf
                double2bits(expected_val),
                "no_sum_round_overflow with round towards -inf"
            );
        end

        // All tests passed
        $display("PASS: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
        $finish;
    end

endmodule
