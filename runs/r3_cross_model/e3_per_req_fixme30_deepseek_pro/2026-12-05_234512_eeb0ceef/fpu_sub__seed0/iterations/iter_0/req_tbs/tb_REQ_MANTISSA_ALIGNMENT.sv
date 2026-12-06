`timescale 1ns / 1ps

module tb_REQ_MANTISSA_ALIGNMENT;

    // DUT signals
    reg         clk;
    reg         rst;
    reg         enable;
    reg  [63:0] opa;
    reg  [63:0] opb;
    reg  [2:0]  fpu_op;
    wire        sign;
    wire [55:0] diff_2;
    wire [10:0] exponent_2;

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

    // Helper function: pack IEEE 754 double precision
    function automatic [63:0] pack_fp64;
        input        sign_bit;
        input [10:0] exponent;
        input [51:0] mantissa;
        pack_fp64 = {sign_bit, exponent, mantissa};
    endfunction

    // Helper function: unpack IEEE 754 double precision
    function automatic void unpack_fp64;
        input  [63:0] fp;
        output        sign_bit;
        output [10:0] exponent;
        output [51:0] mantissa;
        sign_bit = fp[63];
        exponent = fp[62:52];
        mantissa = fp[51:0];
    endfunction

    // Task: apply stimulus and check results
    task automatic check_sub;
        input [63:0] a;
        input [63:0] b;
        input [2:0]  op;
        input        expected_sign;
        input [55:0] expected_diff;
        input [10:0] expected_exp;
        reg          a_sign, b_sign;
        reg [10:0]   a_exp, b_exp;
        reg [51:0]   a_man, b_man;
        reg [10:0]   exp_a, exp_b;
        reg [52:0]   man_a, man_b;  // with implicit bit
        reg [10:0]   exp_large, exp_small;
        reg [52:0]   man_large, man_small;
        reg          large_norm, small_norm;
        reg          large_denorm, small_denorm;
        reg [10:0]   exp_diff;
        reg [52:0]   minuend, subtrahend;
        reg [52:0]   subtra_shifted;
        reg          small_nonzero;
        reg [55:0]   expected_diff_calc;
        reg [10:0]   expected_exp_calc;
        reg          expected_sign_calc;
        integer      i;
    begin
        // Drive inputs
        @(negedge clk);
        opa    <= a;
        opb    <= b;
        fpu_op <= op;
        enable <= 1'b1;
        @(negedge clk);
        enable <= 1'b0;

        // Wait for DUT to process (one cycle latency assumed)
        @(negedge clk);

        // Unpack operands
        unpack_fp64(a, a_sign, a_exp, a_man);
        unpack_fp64(b, b_sign, b_exp, b_man);

        // Determine normalized/denormalized
        if (a_exp == 11'd0) begin
            man_a = {1'b0, a_man};
            exp_a = 11'd1;  // effective exponent for denorm
        end else begin
            man_a = {1'b1, a_man};
            exp_a = a_exp;
        end

        if (b_exp == 11'd0) begin
            man_b = {1'b0, b_man};
            exp_b = 11'd1;
        end else begin
            man_b = {1'b1, b_man};
            exp_b = b_exp;
        end

        // Compare exponents and mantissas to determine larger/smaller
        if (exp_a > exp_b || (exp_a == exp_b && man_a >= man_b)) begin
            exp_large = exp_a;
            exp_small = exp_b;
            man_large = man_a;
            man_small = man_b;
            large_norm = (a_exp != 11'd0);
            small_norm = (b_exp != 11'd0);
            large_denorm = (a_exp == 11'd0);
            small_denorm = (b_exp == 11'd0);
            expected_sign_calc = a_sign;
        end else begin
            exp_large = exp_b;
            exp_small = exp_a;
            man_large = man_b;
            man_small = man_a;
            large_norm = (b_exp != 11'd0);
            small_norm = (a_exp != 11'd0);
            large_denorm = (b_exp == 11'd0);
            small_denorm = (a_exp == 11'd0);
            expected_sign_calc = b_sign;
        end

        // Exponent difference
        exp_diff = exp_large - exp_small;

        // Construct minuend and subtrahend with appended zeros
        minuend   = {man_large, 2'b00};
        subtrahend = {man_small, 2'b00};

        // Shift subtrahend right by exp_diff
        if (exp_diff >= 56) begin
            subtra_shifted = 56'd0;
        end else begin
            subtra_shifted = subtrahend >> exp_diff;
        end

        // Check if small operand is nonzero
        small_nonzero = (man_small != 53'd0);

        // Special fraction enable condition: if shifted subtrahend is zero and small is nonzero
        if (subtra_shifted == 56'd0 && small_nonzero) begin
            subtra_shifted = 56'd1;
        end

        // Expected difference (minuend - subtrahend)
        expected_diff_calc = minuend - subtra_shifted;

        // Expected exponent is the large exponent
        expected_exp_calc = exp_large;

        // Check outputs
        if (sign !== expected_sign_calc) begin
            $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] Sign mismatch: got %b, expected %b", sign, expected_sign_calc);
        end
        if (diff_2 !== expected_diff_calc) begin
            $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] diff_2 mismatch: got %h, expected %h", diff_2, expected_diff_calc);
        end
        if (exponent_2 !== expected_exp_calc) begin
            $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] exponent_2 mismatch: got %d, expected %d", exponent_2, expected_exp_calc);
        end
    end
    endtask

    // Test scenarios
    initial begin
        // Initialize
        clk    = 0;
        rst    = 1;
        enable = 0;
        opa    = 64'd0;
        opb    = 64'd0;
        fpu_op = 3'd0;

        // Reset
        repeat(2) @(posedge clk);
        rst = 0;
        repeat(2) @(posedge clk);

        // ------------------------------------------------------------
        // Scenario 1: both_normalized
        // opa = 1.5 (3ff8_0000_0000_0000), opb = 1.0 (3ff0_0000_0000_0000)
        // ------------------------------------------------------------
        check_sub(
            .a(64'h3FF8000000000000),  // 1.5
            .b(64'h3FF0000000000000),  // 1.0
            .op(3'd0),
            .expected_sign(1'b0),
            .expected_diff(56'h40000000000000),  // 0.5 with implicit bit and zeros
            .expected_exp(11'd1023)
        );

        // ------------------------------------------------------------
        // Scenario 2: large_denormal
        // opa = denormalized (small), opb = normalized (large)
        // opa = 0.5 * 2^-1022 (denorm: 0_00000000000_100...0)
        // opb = 1.0 (3ff0_0000_0000_0000)
        // ------------------------------------------------------------
        check_sub(
            .a(64'h0008000000000000),  // denorm with MSB of mantissa set
            .b(64'h3FF0000000000000),  // 1.0
            .op(3'd0),
            .expected_sign(1'b1),      // b > a, result negative
            .expected_diff(56'h20000000000000),  // 1.0 - small denorm
            .expected_exp(11'd1023)
        );

        // ------------------------------------------------------------
        // Scenario 3: small_denormal
        // opa = normalized (large), opb = denormalized (small)
        // opa = 1.0 (3ff0_0000_0000_0000)
        // opb = denorm (0x0008000000000000)
        // ------------------------------------------------------------
        check_sub(
            .a(64'h3FF0000000000000),  // 1.0
            .b(64'h0008000000000000),  // denorm
            .op(3'd0),
            .expected_sign(1'b0),
            .expected_diff(56'h20000000000000),  // 1.0 - small denorm
            .expected_exp(11'd1023)
        );

        // ------------------------------------------------------------
        // Scenario 4: shift_makes_subtrahend_zero
        // Large exponent difference such that subtrahend shifts to zero
        // opa = 1.0 * 2^10 (4020_0000_0000_0000)
        // opb = 1.0 * 2^0  (3ff0_0000_0000_0000)
        // exp_diff = 10, but mantissa is 53 bits + 2 zeros = 55 bits
        // We need exp_diff >= 56 to shift to zero.
        // Use opa with exponent 1023+56 = 1079, opb with exponent 1023
        // opa = 1.0 * 2^56 (4070_0000_0000_0000)
        // opb = 1.0 * 2^0  (3ff0_0000_0000_0000)
        // ------------------------------------------------------------
        check_sub(
            .a(64'h4370000000000000),  // 1.0 * 2^56
            .b(64'h3FF0000000000000),  // 1.0
            .op(3'd0),
            .expected_sign(1'b0),
            .expected_diff(56'h40000000000000),  // minuend unchanged, but subtrahend becomes 1 due to special condition
            .expected_exp(11'd1079)
        );

        // ------------------------------------------------------------
        // Scenario 5: shift_does_not_zero_subtrahend
        // Small exponent difference, subtrahend remains nonzero
        // opa = 1.5 (3ff8_0000_0000_0000), opb = 1.0 (3ff0_0000_0000_0000)
        // Already covered in both_normalized, but we can do another with different values
        // opa = 2.0 (4000_0000_0000_0000), opb = 1.5 (3ff8_0000_0000_0000)
        // ------------------------------------------------------------
        check_sub(
            .a(64'h4000000000000000),  // 2.0
            .b(64'h3FF8000000000000),  // 1.5
            .op(3'd0),
            .expected_sign(1'b0),
            .expected_diff(56'h20000000000000),  // 0.5
            .expected_exp(11'd1024)
        );

        // Additional corner: both denormalized
        check_sub(
            .a(64'h0008000000000000),  // denorm
            .b(64'h0004000000000000),  // smaller denorm
            .op(3'd0),
            .expected_sign(1'b0),
            .expected_diff(56'h10000000000000),  // difference
            .expected_exp(11'd1)  // effective exponent for denorm
        );

        // Additional corner: equal operands
        check_sub(
            .a(64'h3FF0000000000000),  // 1.0
            .b(64'h3FF0000000000000),  // 1.0
            .op(3'd0),
            .expected_sign(1'b0),
            .expected_diff(56'd0),
            .expected_exp(11'd1023)
        );

        $display("PASS: [REQ_MANTISSA_ALIGNMENT]");
        $finish;
    end

endmodule
