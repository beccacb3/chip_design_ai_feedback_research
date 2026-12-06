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

    // Clock generation
    always #5 clk = ~clk;

    // Helper function: construct a 64-bit double
    function automatic [63:0] make_double;
        input sign;
        input [10:0] exp;
        input [51:0] mant;
    begin
        make_double = {sign, exp, mant};
    end
    endfunction

    // Reference model: IEEE 754 double-precision add/sub with round-to-nearest-even
    function automatic [63:0] double_add;
        input [63:0] a;
        input [63:0] b;
        input        sub;  // 0 = add, 1 = sub
        input [1:0]  rnd;
        reg          sign_a, sign_b;
        reg [10:0]   exp_a, exp_b;
        reg [51:0]   mant_a, mant_b;
        reg [52:0]   mant_a_ext, mant_b_ext;
        reg [10:0]   exp_large, exp_small;
        reg [52:0]   mant_large, mant_small;
        reg [10:0]   exp_diff;
        reg [55:0]   mant_small_shifted;
        reg [55:0]   sum_mant;
        reg [10:0]   exp_result;
        reg          result_sign;
        reg [51:0]   mant_result;
        reg          sticky;
        reg          guard;
        reg          round_bit;
        reg [63:0]   result;
        reg [55:0]   tmp_shift;
        reg [10:0]   shift_amt;
    begin
        // Decompose operands
        sign_a = a[63];
        exp_a  = a[62:52];
        mant_a = a[51:0];
        sign_b = b[63];
        exp_b  = b[62:52];
        mant_b = b[51:0];

        // Handle sub operation: flip sign of b
        if (sub) sign_b = ~sign_b;

        // Extend mantissas with hidden bit
        if (exp_a == 0) mant_a_ext = {1'b0, mant_a};
        else            mant_a_ext = {1'b1, mant_a};
        if (exp_b == 0) mant_b_ext = {1'b0, mant_b};
        else            mant_b_ext = {1'b1, mant_b};

        // Align exponents
        if (exp_a >= exp_b) begin
            exp_large = exp_a;
            exp_small = exp_b;
            mant_large = mant_a_ext;
            mant_small = mant_b_ext;
            result_sign = sign_a;
        end else begin
            exp_large = exp_b;
            exp_small = exp_a;
            mant_large = mant_b_ext;
            mant_small = mant_a_ext;
            result_sign = sign_b;
        end

        exp_diff = exp_large - exp_small;

        // Shift smaller mantissa
        mant_small_shifted = {mant_small, 3'b000};
        sticky = 1'b0;
        if (exp_diff > 55) begin
            mant_small_shifted = 56'h0;
            sticky = 1'b1;
        end else if (exp_diff > 0) begin
            mant_small_shifted = mant_small_shifted >> exp_diff;
            // Compute sticky bit from bits shifted out
            shift_amt = 56 - exp_diff;
            tmp_shift = {mant_small, 3'b000} << shift_amt;
            sticky = |tmp_shift;
        end

        // Add or subtract mantissas
        if (sign_a == sign_b) begin
            // Effective addition
            sum_mant = {1'b0, mant_large, 3'b000} + mant_small_shifted;
            exp_result = exp_large;
            result_sign = sign_a;
        end else begin
            // Effective subtraction
            if ({1'b0, mant_large, 3'b000} >= mant_small_shifted) begin
                sum_mant = {1'b0, mant_large, 3'b000} - mant_small_shifted;
                exp_result = exp_large;
                result_sign = sign_a;
            end else begin
                sum_mant = mant_small_shifted - {1'b0, mant_large, 3'b000};
                exp_result = exp_large;
                result_sign = sign_b;
            end
        end

        // Normalize
        if (sum_mant[55]) begin
            sum_mant = sum_mant >> 1;
            exp_result = exp_result + 1;
        end else if (sum_mant[54] == 0 && exp_result > 0) begin
            while (sum_mant[54] == 0 && exp_result > 0) begin
                sum_mant = sum_mant << 1;
                exp_result = exp_result - 1;
            end
        end

        // Round to nearest even (rmode = 00)
        guard = sum_mant[2];
        round_bit = sum_mant[1];
        sticky = sum_mant[0] | sticky;
        if (guard && (round_bit | sticky | sum_mant[3])) begin
            sum_mant = sum_mant + 4;
            if (sum_mant[55]) begin
                sum_mant = sum_mant >> 1;
                exp_result = exp_result + 1;
            end
        end

        // Assemble result
        mant_result = sum_mant[54:3];
        if (exp_result >= 2047) begin
            // Overflow to infinity
            result = {result_sign, 11'h7FF, 52'h0};
        end else if (exp_result == 0) begin
            // Underflow to zero
            result = {result_sign, 11'h0, 52'h0};
        end else begin
            result = {result_sign, exp_result[10:0], mant_result[51:0]};
        end

        double_add = result;
    end
    endfunction

    // Task to wait for ready with timeout
    task automatic wait_ready;
        input integer timeout_cycles;
        input string  context;
        integer i;
    begin
        i = 0;
        while (!ready && i < timeout_cycles) begin
            @(posedge clk);
            i = i + 1;
        end
        if (!ready) begin
            $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] Timeout waiting for ready in %s after %0d cycles",
                   context, timeout_cycles);
        end
    end
    endtask

    // Task to apply reset
    task automatic apply_reset;
        integer i;
    begin
        rst <= 1;
        enable <= 0;
        fpu_op <= 0;
        rmode <= 2'b00;
        opa <= 64'h0;
        opb <= 64'h0;
        repeat(5) @(posedge clk);
        rst <= 0;
        // Wait for pipeline to fully initialize after reset
        repeat(20) @(posedge clk);
    end
    endtask

    // Task to run a single operation and check result
    task automatic check_op;
        input [63:0] a;
        input [63:0] b;
        input        op;      // 0=add, 1=sub
        input [1:0]  rnd;
        input [63:0] expected;
        input string desc;
        reg [63:0]   result;
    begin
        @(posedge clk);
        enable <= 1;
        fpu_op <= op;
        rmode <= rnd;
        opa   <= a;
        opb   <= b;
        @(posedge clk);
        enable <= 0;
        fpu_op <= 0;
        rmode <= 2'b00;
        opa   <= 64'h0;
        opb   <= 64'h0;
        wait_ready(100, desc);
        result = out;
        if (result !== expected) begin
            $fatal(1, "FAIL: [REQ_ADDITION_SUBTRACTION] %s: opa=%h opb=%h fpu_op=%d rmode=%d expected=%h got=%h",
                   desc, a, b, op, rnd, expected, result);
        end
    end
    endtask

    // Main test sequence
    initial begin
        clk = 0;
        apply_reset();

        // Test 1: Simple addition of positive numbers
        check_op(
            make_double(1'b0, 11'd1024, 52'h0),  // 2.0
            make_double(1'b0, 11'd1025, 52'h0),  // 4.0
            1'b0, 2'b00,
            make_double(1'b0, 11'd1026, 52'h8000000000000), // 6.0
            "Simple addition 2+4"
        );

        // Test 2: Simple subtraction
        check_op(
            make_double(1'b0, 11'd1025, 52'h0),  // 4.0
            make_double(1'b0, 11'd1024, 52'h0),  // 2.0
            1'b1, 2'b00,
            make_double(1'b0, 11'd1024, 52'h0),  // 2.0
            "Simple subtraction 4-2"
        );

        // Test 3: Addition with different signs (effective subtraction)
        check_op(
            make_double(1'b0, 11'd1025, 52'h0),  // 4.0
            make_double(1'b1, 11'd1024, 52'h0),  // -2.0
            1'b0, 2'b00,
            make_double(1'b0, 11'd1024, 52'h0),  // 2.0
            "Addition 4+(-2)"
        );

        // Test 4: Subtraction with different signs (effective addition)
        check_op(
            make_double(1'b0, 11'd1025, 52'h0),  // 4.0
            make_double(1'b1, 11'd1024, 52'h0),  // -2.0
            1'b1, 2'b00,
            make_double(1'b0, 11'd1026, 52'h8000000000000), // 6.0
            "Subtraction 4-(-2)"
        );

        // Test 5: Sum overflow (mantissa overflow)
        check_op(
            make_double(1'b0, 11'd1023, {52{1'b1}}),  // ~1.999...
            make_double(1'b0, 11'd1023, {52{1'b1}}),  // ~1.999...
            1'b0, 2'b00,
            make_double(1'b0, 11'd1024, 52'hFFFFFFFFFFFFF), // ~3.999...
            "Sum overflow mantissa"
        );

        // Test 6: No sum overflow
        check_op(
            make_double(1'b0, 11'd1023, 52'h0),  // 1.0
            make_double(1'b0, 11'd1023, 52'h0),  // 1.0
            1'b0, 2'b00,
            make_double(1'b0, 11'd1024, 52'h0),  // 2.0
            "No sum overflow 1+1"
        );

        // Test 7: Diff shift greater than exponent (large exponent difference)
        check_op(
            make_double(1'b0, 11'd1100, 52'h0),  // 2^76
            make_double(1'b0, 11'd1024, 52'h0),  // 2.0
            1'b0, 2'b00,
            make_double(1'b0, 11'd1100, 52'h0),  // 2^76 (small operand shifted out)
            "Diff shift > exponent"
        );

        // Test 8: Diff shift equal to 55 (boundary case)
        check_op(
            make_double(1'b0, 11'd1079, 52'h0),  // 2^55
            make_double(1'b0, 11'd1024, 52'h0),  // 2.0
            1'b0, 2'b00,
            make_double(1'b0, 11'd1079, 52'h0000000000001), // 2^55 + 1
            "Diff shift = 55"
        );

        // Test 9: A magnitude >= B (effective subtraction, A larger)
        check_op(
            make_double(1'b0, 11'd1026, 52'h0),  // 8.0
            make_double(1'b0, 11'd1024, 52'h0),  // 2.0
            1'b1, 2'b00,
            make_double(1'b0, 11'd1025, 52'h8000000000000), // 6.0
            "A magnitude >= B: 8-2"
        );

        // Test 10: B magnitude > A (effective subtraction, B larger)
        check_op(
            make_double(1'b0, 11'd1024, 52'h0),  // 2.0
            make_double(1'b0, 11'd1026, 52'h0),  // 8.0
            1'b1, 2'b00,
            make_double(1'b1, 11'd1025, 52'h8000000000000), // -6.0
            "B magnitude > A: 2-8"
        );

        // Test 11: Addition with zero
        check_op(
            make_double(1'b0, 11'd0, 52'h0),  // 0.0
            make_double(1'b0, 11'd1024, 52'h0),  // 2.0
            1'b0, 2'b00,
            make_double(1'b0, 11'd1024, 52'h0),  // 2.0
            "Addition with zero"
        );

        // Test 12: Subtraction resulting in zero
        check_op(
            make_double(1'b0, 11'd1024, 52'h0),  // 2.0
            make_double(1'b0, 11'd1024, 52'h0),  // 2.0
            1'b1, 2'b00,
            make_double(1'b0, 11'd0, 52'h0),  // 0.0
            "Subtraction resulting in zero"
        );

        // Test 13: Addition of negative numbers
        check_op(
            make_double(1'b1, 11'd1024, 52'h0),  // -2.0
            make_double(1'b1, 11'd1025, 52'h0),  // -4.0
            1'b0, 2'b00,
            make_double(1'b1, 11'd1026, 52'h8000000000000), // -6.0
            "Addition of negatives -2+(-4)"
        );

        // Test 14: Subtraction of negative numbers
        check_op(
            make_double(1'b1, 11'd1025, 52'h0),  // -4.0
            make_double(1'b1, 11'd1024, 52'h0),  // -2.0
            1'b1, 2'b00,
            make_double(1'b1, 11'd1024, 52'h0),  // -2.0
            "Subtraction of negatives -4-(-2)"
        );

        // Test 15: Round to nearest even (tie case)
        check_op(
            make_double(1'b0, 11'd1023, 52'h0000000000001),  // 1.000...1
            make_double(1'b0, 11'd1023, 52'h0000000000001),  // 1.000...1
            1'b0, 2'b00,
            make_double(1'b0, 11'd1024, 52'h0000000000002),  // 2.000...2
            "Round to nearest even tie"
        );

        $display("PASS: [REQ_ADDITION_SUBTRACTION]");
        $finish;
    end

endmodule
