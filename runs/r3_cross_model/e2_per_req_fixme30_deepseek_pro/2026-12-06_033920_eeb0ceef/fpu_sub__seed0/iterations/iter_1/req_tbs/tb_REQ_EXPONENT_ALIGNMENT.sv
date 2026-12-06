`timescale 1ns / 1ps

module tb_REQ_EXPONENT_ALIGNMENT;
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

    // Helper functions for IEEE 754 double precision decomposition
    function automatic logic [10:0] get_exponent(input logic [63:0] val);
        return val[62:52];
    endfunction

    function automatic logic [51:0] get_mantissa(input logic [63:0] val);
        return val[51:0];
    endfunction

    function automatic logic get_sign(input logic [63:0] val);
        return val[63];
    endfunction

    // Behavioral model to compute expected exponent_2 and diff_2
    // This mirrors the specification's description of exponent alignment
    function automatic void compute_expected(
        input  logic [63:0] a,
        input  logic [63:0] b,
        output logic        exp_sign,
        output logic [55:0] exp_diff_2,
        output logic [10:0] exp_exponent_2
    );
        logic        sign_a, sign_b;
        logic [10:0] exp_a, exp_b;
        logic [51:0] mant_a, mant_b;
        logic        a_denorm, b_denorm;
        logic [10:0] exp_large, exp_small;
        logic [52:0] mant_large, mant_small;  // 53 bits: implicit leading bit + 52 fraction
        logic        large_denorm, small_denorm;
        logic        large_norm_small_denorm;
        logic [10:0] exponent_diff;
        logic [55:0] minuend, subtrahend;
        logic [55:0] subtra_shifted;
        logic [55:0] diff_raw;
        logic [10:0] result_exp;
        logic        result_sign;
        logic        a_gtet_b;
        logic [5:0]  shift_count;
        integer      i;

        // Decompose operands
        sign_a = a[63];
        sign_b = b[63];
        exp_a  = a[62:52];
        exp_b  = b[62:52];
        mant_a = a[51:0];
        mant_b = b[51:0];

        // Determine if denormalized
        a_denorm = (exp_a == 11'd0);
        b_denorm = (exp_b == 11'd0);

        // Build 53-bit mantissas with implicit leading bit
        if (a_denorm)
            mant_large = {1'b0, mant_a};
        else
            mant_large = {1'b1, mant_a};

        if (b_denorm)
            mant_small = {1'b0, mant_b};
        else
            mant_small = {1'b1, mant_b};

        // Compare operands to determine which is larger
        // First compare exponents, then mantissas
        if (exp_a > exp_b) begin
            a_gtet_b = 1'b1;
        end else if (exp_a < exp_b) begin
            a_gtet_b = 1'b0;
        end else begin
            // Equal exponents, compare mantissas
            if (mant_large >= mant_small)
                a_gtet_b = 1'b1;
            else
                a_gtet_b = 1'b0;
        end

        // Assign large and small based on comparison
        if (a_gtet_b) begin
            exp_large   = exp_a;
            exp_small   = exp_b;
            mant_large  = mant_large;
            mant_small  = mant_small;
            large_denorm = a_denorm;
            small_denorm = b_denorm;
            // Result sign: if a >= b, sign depends on signs
            // For subtraction: a - b. If a >= b, result sign = sign_a
            // But if signs differ, subtraction becomes addition of magnitudes
            // We need to handle sign logic properly
            if (sign_a == sign_b) begin
                // Same sign: subtract magnitudes, result sign = sign_a (since a >= b)
                result_sign = sign_a;
            end else begin
                // Different signs: a - (-b) = a + b, result sign = sign_a
                result_sign = sign_a;
            end
        end else begin
            exp_large   = exp_b;
            exp_small   = exp_a;
            mant_large  = mant_small;
            mant_small  = mant_large;
            large_denorm = b_denorm;
            small_denorm = a_denorm;
            // b > a, so result sign is opposite of sign_a for subtraction
            if (sign_a == sign_b) begin
                // Same sign: b - a, result sign = ~sign_a (since b > a)
                result_sign = ~sign_a;
            end else begin
                // Different signs: b - (-a) = b + a, but b > a, sign = sign_b
                result_sign = sign_b;
            end
        end

        // Determine large_norm_small_denorm flag
        large_norm_small_denorm = (!large_denorm) && small_denorm;

        // Compute exponent difference
        if (large_norm_small_denorm) begin
            // When large is normalized and small is denormalized,
            // the effective exponent difference is reduced by 1
            // because the denormalized number has an implicit exponent of -1022
            // while the normalized number's exponent already includes the bias
            exponent_diff = exp_large - exp_small - 11'd1;
        end else begin
            exponent_diff = exp_large - exp_small;
        end

        // Build 56-bit minuend and subtrahend
        // minuend: {3'b0, mant_large}  (53 bits + 3 guard bits = 56 bits)
        minuend = {3'b0, mant_large};

        // subtrahend: {3'b0, mant_small} shifted right by exponent_diff
        subtrahend = {3'b0, mant_small};
        if (exponent_diff >= 56) begin
            subtra_shifted = 56'd0;
        end else begin
            subtra_shifted = subtrahend >> exponent_diff;
        end

        // Perform subtraction
        diff_raw = minuend - subtra_shifted;

        // Normalize the result
        result_exp = exp_large;
        if (diff_raw == 56'd0) begin
            // Result is zero
            exp_diff_2    = 56'd0;
            exp_exponent_2 = 11'd0;
            exp_sign      = 1'b0;
            return;
        end

        // Count leading zeros to normalize
        shift_count = 6'd0;
        for (i = 55; i >= 0; i = i - 1) begin
            if (diff_raw[i] == 1'b1) begin
                shift_count = 6'd55 - i;
                break;
            end
        end

        // Shift left to normalize (MSB at bit 55 or 54 depending on format)
        // The DUT output diff_2 is 56 bits. We need to match its format.
        // Based on the specification, diff_2 holds the normalized mantissa.
        // We'll shift so that the leading 1 is at bit 55 (or 54 if implicit)
        if (shift_count > 0) begin
            diff_raw = diff_raw << shift_count;
            if (result_exp >= shift_count)
                result_exp = result_exp - shift_count;
            else
                result_exp = 11'd0;
        end

        exp_diff_2    = diff_raw;
        exp_exponent_2 = result_exp;
        exp_sign      = result_sign;
    endfunction

    // Task to apply stimulus and check results
    task automatic check_sub(
        input logic [63:0] a,
        input logic [63:0] b,
        input logic [2:0]  op
    );
        logic        expected_sign;
        logic [55:0] expected_diff;
        logic [10:0] expected_exp;

        // Compute expected values using behavioral model
        compute_expected(a, b, expected_sign, expected_diff, expected_exp);

        // Apply inputs at negedge to avoid races with posedge DUT sampling
        @(negedge clk);
        enable <= 1'b1;
        opa    <= a;
        opb    <= b;
        fpu_op <= op;

        // Wait one full clock cycle for DUT to process
        @(negedge clk);
        enable <= 1'b0;

        // Wait additional cycles for pipeline to produce output
        // The DUT may have multiple pipeline stages; wait 3 cycles total
        repeat (3) @(negedge clk);

        // Check results
        if (sign !== expected_sign) begin
            $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Sign mismatch. opa=%h, opb=%h, Expected %b, got %b",
                   a, b, expected_sign, sign);
        end
        if (diff_2 !== expected_diff) begin
            $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] diff_2 mismatch. opa=%h, opb=%h, Expected %h, got %h",
                   a, b, expected_diff, diff_2);
        end
        if (exponent_2 !== expected_exp) begin
            $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] exponent_2 mismatch. opa=%h, opb=%h, Expected %h, got %h",
                   a, b, expected_exp, exponent_2);
        end
    endtask

    // Task to reset DUT
    task automatic reset_dut();
        @(negedge clk);
        rst    <= 1'b1;
        enable <= 1'b0;
        opa    <= 64'h0;
        opb    <= 64'h0;
        fpu_op <= 3'b0;
        @(negedge clk);
        rst <= 1'b0;
        @(negedge clk);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk    = 1'b0;
        rst    = 1'b0;
        enable = 1'b0;
        opa    = 64'h0;
        opb    = 64'h0;
        fpu_op = 3'b0;

        // Reset the DUT
        reset_dut();

        // =============================================
        // Test REQ_EXPONENT_ALIGNMENT scenarios
        // =============================================

        // Scenario 1: normal_exponent_difference
        // Both operands normalized, different exponents
        // opa = 1.5 (3FF8_0000_0000_0000), opb = 0.75 (3FE8_0000_0000_0000)
        // Exponent a = 1023, Exponent b = 1022, diff = 1
        $display("Test: normal_exponent_difference (1.5 - 0.75)");
        check_sub(64'h3FF8000000000000, 64'h3FE8000000000000, 3'b000);

        // Scenario 2: large_norm_small_denorm_difference
        // Large operand normalized, small operand denormalized
        // opa = 1.0 (3FF0_0000_0000_0000), opb = denorm (0000_0000_0000_0001)
        $display("Test: large_norm_small_denorm_difference (1.0 - smallest denorm)");
        check_sub(64'h3FF0000000000000, 64'h0000000000000001, 3'b000);

        // Scenario 3: equal_exponents
        // Both operands have same exponent
        // opa = 1.5 (3FF8_0000_0000_0000), opb = 1.0 (3FF0_0000_0000_0000)
        $display("Test: equal_exponents (1.5 - 1.0)");
        check_sub(64'h3FF8000000000000, 64'h3FF0000000000000, 3'b000);

        // Additional corner cases for exponent alignment

        // Case: opa < opb, normal exponents
        // opa = 0.5 (3FE0_0000_0000_0000), opb = 1.0 (3FF0_0000_0000_0000)
        $display("Test: opa < opb (0.5 - 1.0 = -0.5)");
        check_sub(64'h3FE0000000000000, 64'h3FF0000000000000, 3'b000);

        // Case: Both denormalized
        // opa = denorm (0000_0000_0000_0002), opb = denorm (0000_0000_0000_0001)
        $display("Test: both denormalized (2*2^-1074 - 1*2^-1074)");
        check_sub(64'h0000000000000002, 64'h0000000000000001, 3'b000);

        // Case: Large exponent difference
        // opa = 1024.0 (4090_0000_0000_0000), opb = 1.0 (3FF0_0000_0000_0000)
        $display("Test: large exponent difference (1024.0 - 1.0)");
        check_sub(64'h4090000000000000, 64'h3FF0000000000000, 3'b000);

        // Case: Zero operands
        // opa = 0, opb = 0
        $display("Test: zero minus zero");
        check_sub(64'h0000000000000000, 64'h0000000000000000, 3'b000);

        // Case: opa = 0, opb = normal
        // opa = 0, opb = 1.0
        $display("Test: 0 - 1.0 = -1.0");
        check_sub(64'h0000000000000000, 64'h3FF0000000000000, 3'b000);

        // Case: opa normal, opb = 0
        // opa = 1.0, opb = 0
        $display("Test: 1.0 - 0 = 1.0");
        check_sub(64'h3FF0000000000000, 64'h0000000000000000, 3'b000);

        // Case: Negative numbers
        // opa = -1.0 (BFF0_0000_0000_0000), opb = 1.0 (3FF0_0000_0000_0000)
        $display("Test: -1.0 - 1.0 = -2.0");
        check_sub(64'hBFF0000000000000, 64'h3FF0000000000000, 3'b000);

        // Case: opa = 1.0, opb = -1.0 => 2.0
        $display("Test: 1.0 - (-1.0) = 2.0");
        check_sub(64'h3FF0000000000000, 64'hBFF0000000000000, 3'b000);

        // Case: Both negative
        // opa = -1.5 (BFF8_0000_0000_0000), opb = -0.5 (BFE0_0000_0000_0000)
        $display("Test: -1.5 - (-0.5) = -1.0");
        check_sub(64'hBFF8000000000000, 64'hBFE0000000000000, 3'b000);

        // Case: Denorm with large exponent difference
        // opa = normalized large, opb = denorm
        $display("Test: large normalized minus tiny denorm");
        check_sub(64'h43F0000000000000, 64'h0000000000000001, 3'b000);

        // Case: fpu_op variations (should not affect exponent alignment)
        $display("Test: fpu_op=001 (1.5 - 0.75)");
        check_sub(64'h3FF8000000000000, 64'h3FE8000000000000, 3'b001);

        $display("Test: fpu_op=010 (1.5 - 0.75)");
        check_sub(64'h3FF8000000000000, 64'h3FE8000000000000, 3'b010);

        $display("Test: fpu_op=111 (1.5 - 0.75)");
        check_sub(64'h3FF8000000000000, 64'h3FE8000000000000, 3'b111);

        // Additional edge case: large_norm_small_denorm with different exponent values
        // opa = 2.0 (4000_0000_0000_0000), opb = denorm (0000_0000_0000_0002)
        $display("Test: large_norm_small_denorm (2.0 - denorm)");
        check_sub(64'h4000000000000000, 64'h0000000000000002, 3'b000);

        // Edge case: exponent difference exactly 1 with denorm
        // opa = smallest normal (0010_0000_0000_0000), opb = largest denorm (000F_FFFF_FFFF_FFFF)
        $display("Test: smallest normal minus largest denorm");
        check_sub(64'h0010000000000000, 64'h000FFFFFFFFFFFFF, 3'b000);

        // All tests passed
        $display("PASS: [REQ_EXPONENT_ALIGNMENT]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #5000;
        $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Simulation timeout - tests did not complete");
    end

endmodule
