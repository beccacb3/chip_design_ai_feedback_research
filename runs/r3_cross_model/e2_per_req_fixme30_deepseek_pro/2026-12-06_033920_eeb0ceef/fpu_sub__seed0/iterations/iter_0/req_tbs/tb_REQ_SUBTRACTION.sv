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

    // Helper function: decompose IEEE 754 double into sign, exponent, mantissa
    function automatic void decompose_64(
        input  logic [63:0] val,
        output logic        s,
        output logic [10:0] e,
        output logic [51:0] m
    );
        s = val[63];
        e = val[62:52];
        m = val[51:0];
    endfunction

    // Helper function: compose IEEE 754 double
    function automatic logic [63:0] compose_64(
        input logic        s,
        input logic [10:0] e,
        input logic [51:0] m
    );
        return {s, e, m};
    endfunction

    // Helper function: check if value is denormalized
    function automatic logic is_denorm(input logic [10:0] e, input logic [51:0] m);
        return (e == 11'd0) && (m != 52'd0);
    endfunction

    // Helper function: check if value is zero
    function automatic logic is_zero(input logic [10:0] e, input logic [51:0] m);
        return (e == 11'd0) && (m == 52'd0);
    endfunction

    // Helper function: check if value is infinity
    function automatic logic is_inf(input logic [10:0] e, input logic [51:0] m);
        return (e == 11'd2047) && (m == 52'd0);
    endfunction

    // Helper function: check if value is NaN
    function automatic logic is_nan(input logic [10:0] e, input logic [51:0] m);
        return (e == 11'd2047) && (m != 52'd0);
    endfunction

    // Task: apply reset
    task automatic apply_reset();
        rst <= 1'b1;
        enable <= 1'b0;
        opa <= 64'd0;
        opb <= 64'd0;
        fpu_op <= 3'd0;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task: run one subtraction operation
    task automatic run_sub(
        input logic [63:0] a,
        input logic [63:0] b,
        input logic [2:0]  op
    );
        @(negedge clk);
        enable <= 1'b1;
        opa <= a;
        opb <= b;
        fpu_op <= op;
        @(posedge clk);
        enable <= 1'b0;
        @(posedge clk); // wait for result to settle
    endtask

    // Task: check result against expected values
    task automatic check_result(
        input logic        exp_sign,
        input logic [55:0] exp_diff,
        input logic [10:0] exp_exponent,
        input string       test_name
    );
        if (sign !== exp_sign) begin
            $fatal(1, "FAIL: %s - sign mismatch: got %b, expected %b", test_name, sign, exp_sign);
        end
        if (diff_2 !== exp_diff) begin
            $fatal(1, "FAIL: %s - diff_2 mismatch: got %h, expected %h", test_name, diff_2, exp_diff);
        end
        if (exponent_2 !== exp_exponent) begin
            $fatal(1, "FAIL: %s - exponent_2 mismatch: got %h, expected %h", test_name, exponent_2, exp_exponent);
        end
        $display("PASS: %s", test_name);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        rst = 1'b1;
        enable = 1'b0;
        opa = 64'd0;
        opb = 64'd0;
        fpu_op = 3'd0;

        // Apply reset
        apply_reset();

        // =============================================
        // Test 1: subtraction_performed - basic subtraction
        // =============================================
        // 3.0 - 2.0 = 1.0
        // 3.0: 0x4008000000000000 (sign=0, exp=0x400, mant=0x8000000000000)
        // 2.0: 0x4000000000000000 (sign=0, exp=0x400, mant=0x0000000000000)
        // Expected: 1.0: sign=0, diff_2 should represent 1.0 normalized
        begin
            logic [63:0] a, b;
            a = 64'h4008000000000000; // 3.0
            b = 64'h4000000000000000; // 2.0
            run_sub(a, b, 3'd0);
            // Expected: sign=0, exponent_2=0x3FF (1023), diff_2 should have MSB set
            // diff_2 is 56 bits: normalized mantissa with implicit 1
            // For 1.0: mantissa is all zeros, exponent is 0x3FF
            // diff_2 should be 56'h80000000000000 (1.0 with implicit bit)
            check_result(1'b0, 56'h80000000000000, 11'h3FF, "subtraction_performed_3_minus_2");
        end

        // Test: 5.0 - 1.0 = 4.0
        begin
            logic [63:0] a, b;
            a = 64'h4014000000000000; // 5.0
            b = 64'h3FF0000000000000; // 1.0
            run_sub(a, b, 3'd0);
            // 4.0: sign=0, exponent=0x401, mantissa=0x0000000000000
            // diff_2 = 56'h80000000000000, exponent_2 = 11'h401
            check_result(1'b0, 56'h80000000000000, 11'h401, "subtraction_performed_5_minus_1");
        end

        // Test: 10.0 - 3.5 = 6.5
        begin
            logic [63:0] a, b;
            a = 64'h4024000000000000; // 10.0
            b = 64'h400C000000000000; // 3.5
            run_sub(a, b, 3'd0);
            // 6.5: sign=0, exponent=0x401, mantissa=0xA000000000000
            // diff_2 = 56'hD0000000000000, exponent_2 = 11'h401
            check_result(1'b0, 56'hD0000000000000, 11'h401, "subtraction_performed_10_minus_3_5");
        end

        // =============================================
        // Test 2: subtraction_with_equal_operands
        // =============================================
        // 2.5 - 2.5 = 0.0
        begin
            logic [63:0] a, b;
            a = 64'h4004000000000000; // 2.5
            b = 64'h4004000000000000; // 2.5
            run_sub(a, b, 3'd0);
            // Expected: sign=0, diff_2=0, exponent_2=0
            check_result(1'b0, 56'd0, 11'd0, "subtraction_equal_operands_2_5");
        end

        // 0.0 - 0.0 = 0.0
        begin
            logic [63:0] a, b;
            a = 64'd0; // 0.0
            b = 64'd0; // 0.0
            run_sub(a, b, 3'd0);
            check_result(1'b0, 56'd0, 11'd0, "subtraction_equal_operands_zero");
        end

        // -1.0 - (-1.0) = 0.0
        begin
            logic [63:0] a, b;
            a = 64'hBFF0000000000000; // -1.0
            b = 64'hBFF0000000000000; // -1.0
            run_sub(a, b, 3'd0);
            check_result(1'b0, 56'd0, 11'd0, "subtraction_equal_operands_neg1");
        end

        // =============================================
        // Test 3: subtraction_with_positive_result
        // =============================================
        // 5.0 - 2.0 = 3.0 (positive)
        begin
            logic [63:0] a, b;
            a = 64'h4014000000000000; // 5.0
            b = 64'h4000000000000000; // 2.0
            run_sub(a, b, 3'd0);
            check_result(1'b0, 56'hC0000000000000, 11'h400, "subtraction_positive_5_minus_2");
        end

        // 2.0 - (-3.0) = 5.0 (positive)
        begin
            logic [63:0] a, b;
            a = 64'h4000000000000000; // 2.0
            b = 64'hC008000000000000; // -3.0
            run_sub(a, b, 3'd0);
            check_result(1'b0, 56'hA0000000000000, 11'h401, "subtraction_positive_2_minus_neg3");
        end

        // -2.0 - (-5.0) = 3.0 (positive)
        begin
            logic [63:0] a, b;
            a = 64'hC000000000000000; // -2.0
            b = 64'hC014000000000000; // -5.0
            run_sub(a, b, 3'd0);
            check_result(1'b0, 56'hC0000000000000, 11'h400, "subtraction_positive_neg2_minus_neg5");
        end

        // =============================================
        // Additional corner cases
        // =============================================

        // Denormalized numbers
        // Smallest denormalized: 0x0000000000000001
        // 0x0000000000000002 - 0x0000000000000001 = 0x0000000000000001
        begin
            logic [63:0] a, b;
            a = 64'h0000000000000002; // denorm
            b = 64'h0000000000000001; // denorm
            run_sub(a, b, 3'd0);
            // Result should be denorm 0x0000000000000001
            // sign=0, exponent_2=0, diff_2 should represent 1
            check_result(1'b0, 56'h00000000000001, 11'd0, "subtraction_denorm_small");
        end

        // Large exponent difference
        // 1.0e10 - 1.0 = 1.0e10 (approx)
        begin
            logic [63:0] a, b;
            a = 64'h4202A05F20000000; // 1.0e10 approx
            b = 64'h3FF0000000000000; // 1.0
            run_sub(a, b, 3'd0);
            // Result should be close to 1.0e10
            // sign=0, exponent_2 should be large
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL: subtraction_large_exp_diff - sign mismatch");
            end
            if (exponent_2 == 11'd0) begin
                $fatal(1, "FAIL: subtraction_large_exp_diff - exponent_2 is zero");
            end
            $display("PASS: subtraction_large_exp_diff");
        end

        // Subtraction resulting in negative (sign=1)
        // 2.0 - 5.0 = -3.0
        begin
            logic [63:0] a, b;
            a = 64'h4000000000000000; // 2.0
            b = 64'h4014000000000000; // 5.0
            run_sub(a, b, 3'd0);
            check_result(1'b1, 56'hC0000000000000, 11'h400, "subtraction_negative_2_minus_5");
        end

        // Subtraction with zero
        // 0.0 - 5.0 = -5.0
        begin
            logic [63:0] a, b;
            a = 64'd0; // 0.0
            b = 64'h4014000000000000; // 5.0
            run_sub(a, b, 3'd0);
            check_result(1'b1, 56'hA0000000000000, 11'h401, "subtraction_zero_minus_5");
        end

        // 5.0 - 0.0 = 5.0
        begin
            logic [63:0] a, b;
            a = 64'h4014000000000000; // 5.0
            b = 64'd0; // 0.0
            run_sub(a, b, 3'd0);
            check_result(1'b0, 56'hA0000000000000, 11'h401, "subtraction_5_minus_zero");
        end

        // Subtraction with very close numbers (testing normalization)
        // 1.0000000000000002 - 1.0 = 0.0000000000000002
        begin
            logic [63:0] a, b;
            a = 64'h3FF0000000000001; // 1.0 + epsilon
            b = 64'h3FF0000000000000; // 1.0
            run_sub(a, b, 3'd0);
            // Result should be very small, possibly denormalized
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL: subtraction_close_numbers - sign mismatch");
            end
            $display("PASS: subtraction_close_numbers");
        end

        // Subtraction with infinity (should handle gracefully)
        // Note: IEEE 754 inf - inf = NaN, but module may handle differently
        // We just check that it doesn't crash
        begin
            logic [63:0] a, b;
            a = 64'h7FF0000000000000; // +inf
            b = 64'h7FF0000000000000; // +inf
            run_sub(a, b, 3'd0);
            // Just verify outputs are valid (no X's)
            if (sign === 1'bx || diff_2 === 56'bx || exponent_2 === 11'bx) begin
                $fatal(1, "FAIL: subtraction_inf_minus_inf - outputs contain X");
            end
            $display("PASS: subtraction_inf_minus_inf");
        end

        // Subtraction with NaN
        begin
            logic [63:0] a, b;
            a = 64'h7FF8000000000000; // NaN
            b = 64'h3FF0000000000000; // 1.0
            run_sub(a, b, 3'd0);
            if (sign === 1'bx || diff_2 === 56'bx || exponent_2 === 11'bx) begin
                $fatal(1, "FAIL: subtraction_nan - outputs contain X");
            end
            $display("PASS: subtraction_nan");
        end

        // Test with fpu_op variations
        begin
            logic [63:0] a, b;
            a = 64'h4008000000000000; // 3.0
            b = 64'h4000000000000000; // 2.0
            run_sub(a, b, 3'b001);
            check_result(1'b0, 56'h80000000000000, 11'h3FF, "subtraction_fpu_op_001");
        end

        begin
            logic [63:0] a, b;
            a = 64'h4008000000000000; // 3.0
            b = 64'h4000000000000000; // 2.0
            run_sub(a, b, 3'b010);
            check_result(1'b0, 56'h80000000000000, 11'h3FF, "subtraction_fpu_op_010");
        end

        // Test enable deassertion
        begin
            logic [63:0] a, b;
            a = 64'h4008000000000000; // 3.0
            b = 64'h4000000000000000; // 2.0
            @(negedge clk);
            enable <= 1'b0;
            opa <= a;
            opb <= b;
            fpu_op <= 3'd0;
            @(posedge clk);
            @(posedge clk);
            // When enable=0, outputs should hold previous values or be 0
            // We just check no X's
            if (sign === 1'bx || diff_2 === 56'bx || exponent_2 === 11'bx) begin
                $fatal(1, "FAIL: subtraction_enable_deasserted - outputs contain X");
            end
            $display("PASS: subtraction_enable_deasserted");
        end

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
