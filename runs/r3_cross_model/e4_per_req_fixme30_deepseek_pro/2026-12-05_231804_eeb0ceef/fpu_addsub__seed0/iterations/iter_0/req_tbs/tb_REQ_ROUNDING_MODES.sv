module tb_REQ_ROUNDING_MODES;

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

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // Helper: convert double to 64-bit vector
    function [63:0] double2bits(input real val);
        double2bits = $realtobits(val);
    endfunction

    // Helper: convert 64-bit vector to double
    function real bits2double(input [63:0] bits);
        bits2double = $bitstoreal(bits);
    endfunction

    // Helper: check if a double is NaN
    function automatic bit is_nan(input [63:0] bits);
        // NaN: exponent all 1s, mantissa non-zero
        is_nan = (bits[62:52] == 11'h7ff) && (bits[51:0] != 52'd0);
    endfunction

    // Helper: check if a double is infinity
    function automatic bit is_inf(input [63:0] bits);
        // Infinity: exponent all 1s, mantissa zero
        is_inf = (bits[62:52] == 11'h7ff) && (bits[51:0] == 52'd0);
    endfunction

    // Helper: check if a double is zero (positive or negative)
    function automatic bit is_zero(input [63:0] bits);
        is_zero = (bits[62:0] == 63'd0);
    endfunction

    // Helper: get sign bit
    function automatic bit get_sign(input [63:0] bits);
        get_sign = bits[63];
    endfunction

    // Task: wait for ready and check result
    task automatic check_result(
        input [63:0] expected,
        input string  description
    );
        // Wait for ready to be asserted
        wait(ready == 1'b1);
        @(negedge clk); // sample at negedge to avoid races
        if (out !== expected) begin
            $fatal(1, "FAIL: [REQ_ROUNDING_MODES] %s: Expected 0x%h, got 0x%h",
                   description, expected, out);
        end
        // Deassert enable after result is captured
        enable <= 1'b0;
        @(negedge clk);
    endtask

    // Task: apply stimulus and wait for result
    task automatic test_operation(
        input [63:0] a,
        input [63:0] b,
        input        op,
        input [1:0]  rnd,
        input [63:0] expected,
        input string description
    );
        @(negedge clk);
        opa    <= a;
        opb    <= b;
        fpu_op <= op;
        rmode  <= rnd;
        enable <= 1'b1;
        check_result(expected, description);
    endtask

    // Task: reset the DUT
    task automatic do_reset();
        rst <= 1'b1;
        enable <= 1'b0;
        opa <= 64'd0;
        opb <= 64'd0;
        fpu_op <= 1'b0;
        rmode <= 2'b00;
        @(negedge clk);
        rst <= 1'b0;
        @(negedge clk);
    endtask

    // ============================================================
    // Test data generation
    // ============================================================

    // Some useful constants
    real pos_inf_real, neg_inf_real, nan_real;
    initial begin
        // Create infinity and NaN values
        pos_inf_real = 1.0 / 0.0;
        neg_inf_real = -1.0 / 0.0;
        nan_real = 0.0 / 0.0;
    end

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        // Initialize
        clk = 1'b0;
        rst = 1'b1;
        enable = 1'b0;
        opa = 64'd0;
        opb = 64'd0;
        fpu_op = 1'b0;
        rmode = 2'b00;

        // Apply reset
        do_reset();

        // --------------------------------------------------------
        // Test 1: Round to nearest even (rmode = 00)
        // --------------------------------------------------------
        $display("Testing round-to-nearest-even (rmode=00)");

        // 1.1: Simple addition, exact result
        test_operation(
            double2bits(1.0),
            double2bits(2.0),
            1'b0,       // addition
            2'b00,      // round to nearest even
            double2bits(3.0),
            "Round nearest: 1.0 + 2.0 = 3.0"
        );

        // 1.2: Addition requiring rounding (nearest even)
        // 1.0 + 2^-53 (smallest representable difference near 1.0)
        // 1.0 + 1.1102230246251565e-16 = 1.0000000000000002
        // In binary: 1.0 + 2^-53, result is exactly halfway between 1.0 and 1.0+2^-52
        // Round to nearest even: 1.0 (since LSB of 1.0 is 0)
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16), // 2^-53
            1'b0,
            2'b00,
            double2bits(1.0),
            "Round nearest even: 1.0 + 2^-53 rounds to 1.0 (even)"
        );

        // 1.3: Addition with tie, round to even (LSB=0)
        // 1.0 + 2^-52 + 2^-53 = halfway between 1.0+2^-52 and 1.0+2^-51
        // Actually, let's use a simpler tie case:
        // 1.0 + 2^-53: halfway between 1.0 and 1.0+2^-52
        // 1.0 has LSB=0, so round down to 1.0
        // Already tested above.

        // 1.4: Subtraction with rounding
        test_operation(
            double2bits(1.0),
            double2bits(0.5),
            1'b1,       // subtraction
            2'b00,
            double2bits(0.5),
            "Round nearest: 1.0 - 0.5 = 0.5"
        );

        // 1.5: Round to nearest even with negative numbers
        test_operation(
            double2bits(-1.0),
            double2bits(-2.0),
            1'b0,
            2'b00,
            double2bits(-3.0),
            "Round nearest: -1.0 + -2.0 = -3.0"
        );

        // --------------------------------------------------------
        // Test 2: Round toward zero (rmode = 01)
        // --------------------------------------------------------
        $display("Testing round-toward-zero (rmode=01)");

        // 2.1: Simple addition, exact result
        test_operation(
            double2bits(1.0),
            double2bits(2.0),
            1'b0,
            2'b01,
            double2bits(3.0),
            "Round zero: 1.0 + 2.0 = 3.0"
        );

        // 2.2: Addition with positive result, round toward zero (truncate)
        // 1.0 + 2^-53: exact result is 1.0000000000000002...
        // Round toward zero: 1.0
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16), // 2^-53
            1'b0,
            2'b01,
            double2bits(1.0),
            "Round zero: 1.0 + 2^-53 rounds to 1.0"
        );

        // 2.3: Subtraction with positive result, round toward zero
        // 1.0 - 2^-53: exact result is 0.9999999999999999...
        // Round toward zero: 0.9999999999999999 (truncated toward zero)
        // The nearest representable values are 1.0-2^-52 and 1.0-2^-51
        // Actually 1.0 - 2^-53 = 0.9999999999999999
        // In double precision, this is exactly representable? No, it's halfway.
        // Let's use a value that definitely requires truncation.
        // 1.0 - 2^-54: result is between 1.0-2^-53 and 1.0
        // Round toward zero: 1.0-2^-53? No, toward zero means toward 0.
        // For positive numbers, round toward zero = truncate (round down).
        // 1.0 - 2^-54 = 0.9999999999999999... truncates to 0.9999999999999999
        // Let's use a clearer case: 1.0 + 2^-52 + 2^-53
        // This is between 1.0+2^-52 and 1.0+2^-51
        // Round toward zero: 1.0+2^-52
        test_operation(
            double2bits(1.0),
            double2bits(2.220446049250313e-16 + 1.1102230246251565e-16), // 2^-52 + 2^-53
            1'b0,
            2'b01,
            double2bits(1.0 + 2.220446049250313e-16), // 1.0 + 2^-52
            "Round zero: 1.0 + 2^-52 + 2^-53 rounds to 1.0+2^-52"
        );

        // 2.4: Negative result, round toward zero (truncate toward zero, i.e., round up)
        // -1.0 + 2^-53 = -0.9999999999999999...
        // Round toward zero: -0.9999999999999999 (truncated toward zero, which is -1.0+2^-52? No, toward zero means less negative)
        // For negative numbers, round toward zero = round up (toward positive infinity)
        // -1.0 + 2^-53 is between -1.0 and -1.0+2^-52
        // Round toward zero: -1.0+2^-52 (closer to zero)
        test_operation(
            double2bits(-1.0),
            double2bits(1.1102230246251565e-16), // 2^-53
            1'b0,
            2'b01,
            double2bits(-1.0 + 2.220446049250313e-16), // -1.0 + 2^-52
            "Round zero: -1.0 + 2^-53 rounds to -1.0+2^-52 (toward zero)"
        );

        // --------------------------------------------------------
        // Test 3: Round toward positive infinity (rmode = 10)
        // --------------------------------------------------------
        $display("Testing round-toward-positive-infinity (rmode=10)");

        // 3.1: Simple addition, exact result
        test_operation(
            double2bits(1.0),
            double2bits(2.0),
            1'b0,
            2'b10,
            double2bits(3.0),
            "Round +inf: 1.0 + 2.0 = 3.0"
        );

        // 3.2: Positive result, round toward +inf (round up)
        // 1.0 + 2^-53: between 1.0 and 1.0+2^-52
        // Round toward +inf: 1.0+2^-52
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16), // 2^-53
            1'b0,
            2'b10,
            double2bits(1.0 + 2.220446049250313e-16), // 1.0 + 2^-52
            "Round +inf: 1.0 + 2^-53 rounds to 1.0+2^-52"
        );

        // 3.3: Negative result, round toward +inf (round up, i.e., toward zero)
        // -1.0 - 2^-53 = -1.0000000000000002...
        // Between -1.0-2^-52 and -1.0
        // Round toward +inf: -1.0 (closer to +inf)
        test_operation(
            double2bits(-1.0),
            double2bits(-1.1102230246251565e-16), // -2^-53
            1'b0,
            2'b10,
            double2bits(-1.0),
            "Round +inf: -1.0 + -2^-53 rounds to -1.0"
        );

        // 3.4: Subtraction with positive result, round toward +inf
        // 1.0 - 2^-53: between 1.0-2^-52 and 1.0
        // Round toward +inf: 1.0
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16), // 2^-53
            1'b1,
            2'b10,
            double2bits(1.0),
            "Round +inf: 1.0 - 2^-53 rounds to 1.0"
        );

        // --------------------------------------------------------
        // Test 4: Round toward negative infinity (rmode = 11)
        // --------------------------------------------------------
        $display("Testing round-toward-negative-infinity (rmode=11)");

        // 4.1: Simple addition, exact result
        test_operation(
            double2bits(1.0),
            double2bits(2.0),
            1'b0,
            2'b11,
            double2bits(3.0),
            "Round -inf: 1.0 + 2.0 = 3.0"
        );

        // 4.2: Positive result, round toward -inf (round down)
        // 1.0 + 2^-53: between 1.0 and 1.0+2^-52
        // Round toward -inf: 1.0
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16), // 2^-53
            1'b0,
            2'b11,
            double2bits(1.0),
            "Round -inf: 1.0 + 2^-53 rounds to 1.0"
        );

        // 4.3: Negative result, round toward -inf (round down, i.e., more negative)
        // -1.0 - 2^-53: between -1.0-2^-52 and -1.0
        // Round toward -inf: -1.0-2^-52
        test_operation(
            double2bits(-1.0),
            double2bits(-1.1102230246251565e-16), // -2^-53
            1'b0,
            2'b11,
            double2bits(-1.0 - 2.220446049250313e-16), // -1.0 - 2^-52
            "Round -inf: -1.0 + -2^-53 rounds to -1.0-2^-52"
        );

        // 4.4: Subtraction with negative result, round toward -inf
        // 0.5 - 1.0 = -0.5 (exact)
        test_operation(
            double2bits(0.5),
            double2bits(1.0),
            1'b1,
            2'b11,
            double2bits(-0.5),
            "Round -inf: 0.5 - 1.0 = -0.5"
        );

        // --------------------------------------------------------
        // Test 5: Rounding with special values
        // --------------------------------------------------------
        $display("Testing rounding with special values");

        // 5.1: Infinity + finite = infinity (no rounding needed)
        test_operation(
            double2bits(pos_inf_real),
            double2bits(1.0),
            1'b0,
            2'b00,
            double2bits(pos_inf_real),
            "Special: inf + 1.0 = inf"
        );

        // 5.2: NaN propagation (any rounding mode)
        test_operation(
            double2bits(nan_real),
            double2bits(1.0),
            1'b0,
            2'b00,
            double2bits(nan_real),
            "Special: NaN + 1.0 = NaN"
        );

        // 5.3: Zero + zero = zero (any rounding mode)
        test_operation(
            double2bits(0.0),
            double2bits(0.0),
            1'b0,
            2'b00,
            double2bits(0.0),
            "Special: 0.0 + 0.0 = 0.0"
        );

        // --------------------------------------------------------
        // Test 6: Rounding triggers for each mode
        // --------------------------------------------------------
        $display("Testing rounding triggers");

        // 6.1: round_nearest_trigger: when result is exactly halfway
        // 1.0 + 2^-53 is halfway between 1.0 and 1.0+2^-52
        // Round to nearest even: 1.0 (LSB=0)
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16), // 2^-53
            1'b0,
            2'b00,
            double2bits(1.0),
            "Trigger nearest: 1.0 + 2^-53 -> 1.0 (even)"
        );

        // 6.2: round_posinf_trigger: positive result, round up
        // 1.0 + 2^-53 with rmode=10 -> 1.0+2^-52
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16), // 2^-53
            1'b0,
            2'b10,
            double2bits(1.0 + 2.220446049250313e-16), // 1.0 + 2^-52
            "Trigger +inf: 1.0 + 2^-53 -> 1.0+2^-52"
        );

        // 6.3: round_neginf_trigger: negative result, round down
        // -1.0 - 2^-53 with rmode=11 -> -1.0-2^-52
        test_operation(
            double2bits(-1.0),
            double2bits(-1.1102230246251565e-16), // -2^-53
            1'b0,
            2'b11,
            double2bits(-1.0 - 2.220446049250313e-16), // -1.0 - 2^-52
            "Trigger -inf: -1.0 + -2^-53 -> -1.0-2^-52"
        );

        // --------------------------------------------------------
        // Test 7: Rounding enabled vs disabled
        // --------------------------------------------------------
        $display("Testing rounding enabled/disabled scenarios");

        // 7.1: Exact result - rounding logic should not change result
        // (rounding enabled but no rounding needed)
        test_operation(
            double2bits(2.0),
            double2bits(3.0),
            1'b0,
            2'b00,
            double2bits(5.0),
            "Rounding disabled (exact): 2.0 + 3.0 = 5.0"
        );

        // 7.2: Subtraction with exact result
        test_operation(
            double2bits(5.0),
            double2bits(3.0),
            1'b1,
            2'b00,
            double2bits(2.0),
            "Rounding disabled (exact): 5.0 - 3.0 = 2.0"
        );

        // 7.3: Large exponent difference - no rounding needed
        // 1.0 + 2^60: alignment shifts small operand to zero
        test_operation(
            double2bits(1.0),
            double2bits(1152921504606846976.0), // 2^60
            1'b0,
            2'b00,
            double2bits(1152921504606846976.0), // 2^60 (1.0 is too small)
            "Rounding disabled (shifted out): 1.0 + 2^60 = 2^60"
        );

        // --------------------------------------------------------
        // Test 8: Corner cases for rounding
        // --------------------------------------------------------
        $display("Testing corner cases for rounding");

        // 8.1: Round to nearest even with tie and LSB=1 (round up to make even)
        // 1.0 + 2^-52 + 2^-53: halfway between 1.0+2^-52 and 1.0+2^-51
        // 1.0+2^-52 has LSB=1, so round up to 1.0+2^-51
        test_operation(
            double2bits(1.0 + 2.220446049250313e-16), // 1.0 + 2^-52
            double2bits(1.1102230246251565e-16),      // 2^-53
            1'b0,
            2'b00,
            double2bits(1.0 + 4.440892098500626e-16), // 1.0 + 2^-51
            "Corner nearest even: (1.0+2^-52) + 2^-53 -> 1.0+2^-51 (round up to even)"
        );

        // 8.2: Round toward zero with negative result
        // -1.0 - 2^-53: between -1.0-2^-52 and -1.0
        // Round toward zero: -1.0 (closer to zero)
        test_operation(
            double2bits(-1.0),
            double2bits(-1.1102230246251565e-16), // -2^-53
            1'b0,
            2'b01,
            double2bits(-1.0),
            "Corner round zero: -1.0 + -2^-53 -> -1.0 (toward zero)"
        );

        // 8.3: Round toward +inf with negative result
        // -1.0 - 2^-53: between -1.0-2^-52 and -1.0
        // Round toward +inf: -1.0 (closer to +inf)
        test_operation(
            double2bits(-1.0),
            double2bits(-1.1102230246251565e-16), // -2^-53
            1'b0,
            2'b10,
            double2bits(-1.0),
            "Corner round +inf: -1.0 + -2^-53 -> -1.0"
        );

        // 8.4: Round toward -inf with positive result
        // 1.0 + 2^-53: between 1.0 and 1.0+2^-52
        // Round toward -inf: 1.0
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16), // 2^-53
            1'b0,
            2'b11,
            double2bits(1.0),
            "Corner round -inf: 1.0 + 2^-53 -> 1.0"
        );

        // --------------------------------------------------------
        // Test 9: Subtraction with rounding (fpu_op=1)
        // --------------------------------------------------------
        $display("Testing subtraction with rounding");

        // 9.1: Subtraction requiring round to nearest even
        // 1.0 - 2^-53: halfway between 1.0-2^-52 and 1.0
        // 1.0 has LSB=0, so round to 1.0
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16), // 2^-53
            1'b1,
            2'b00,
            double2bits(1.0),
            "Sub nearest: 1.0 - 2^-53 -> 1.0"
        );

        // 9.2: Subtraction with round toward zero
        // 1.0 - 2^-53: between 1.0-2^-52 and 1.0
        // Round toward zero: 1.0-2^-52 (truncate toward zero)
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16), // 2^-53
            1'b1,
            2'b01,
            double2bits(1.0 - 2.220446049250313e-16), // 1.0 - 2^-52
            "Sub round zero: 1.0 - 2^-53 -> 1.0-2^-52"
        );

        // 9.3: Subtraction with round toward +inf
        // 1.0 - 2^-53: between 1.0-2^-52 and 1.0
        // Round toward +inf: 1.0
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16), // 2^-53
            1'b1,
            2'b10,
            double2bits(1.0),
            "Sub round +inf: 1.0 - 2^-53 -> 1.0"
        );

        // 9.4: Subtraction with round toward -inf
        // 1.0 - 2^-53: between 1.0-2^-52 and 1.0
        // Round toward -inf: 1.0-2^-52
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16), // 2^-53
            1'b1,
            2'b11,
            double2bits(1.0 - 2.220446049250313e-16), // 1.0 - 2^-52
            "Sub round -inf: 1.0 - 2^-53 -> 1.0-2^-52"
        );

        // --------------------------------------------------------
        // Test 10: All rounding modes with same operands
        // --------------------------------------------------------
        $display("Testing all rounding modes with same operands");

        // 10.1: Addition: 1.0 + 2^-53
        // rmode=00: 1.0 (nearest even, LSB=0)
        // rmode=01: 1.0 (toward zero)
        // rmode=10: 1.0+2^-52 (toward +inf)
        // rmode=11: 1.0 (toward -inf)
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16), // 2^-53
            1'b0,
            2'b00,
            double2bits(1.0),
            "All modes add: rmode=00 -> 1.0"
        );
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16),
            1'b0,
            2'b01,
            double2bits(1.0),
            "All modes add: rmode=01 -> 1.0"
        );
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16),
            1'b0,
            2'b10,
            double2bits(1.0 + 2.220446049250313e-16), // 1.0 + 2^-52
            "All modes add: rmode=10 -> 1.0+2^-52"
        );
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16),
            1'b0,
            2'b11,
            double2bits(1.0),
            "All modes add: rmode=11 -> 1.0"
        );

        // 10.2: Subtraction: 1.0 - 2^-53
        // rmode=00: 1.0 (nearest even, LSB=0)
        // rmode=01: 1.0-2^-52 (toward zero)
        // rmode=10: 1.0 (toward +inf)
        // rmode=11: 1.0-2^-52 (toward -inf)
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16),
            1'b1,
            2'b00,
            double2bits(1.0),
            "All modes sub: rmode=00 -> 1.0"
        );
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16),
            1'b1,
            2'b01,
            double2bits(1.0 - 2.220446049250313e-16), // 1.0 - 2^-52
            "All modes sub: rmode=01 -> 1.0-2^-52"
        );
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16),
            1'b1,
            2'b10,
            double2bits(1.0),
            "All modes sub: rmode=10 -> 1.0"
        );
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16),
            1'b1,
            2'b11,
            double2bits(1.0 - 2.220446049250313e-16), // 1.0 - 2^-52
            "All modes sub: rmode=11 -> 1.0-2^-52"
        );

        // --------------------------------------------------------
        // All tests passed
        // --------------------------------------------------------
        $display("PASS: [REQ_ROUNDING_MODES]");
        $finish;
    end

endmodule
