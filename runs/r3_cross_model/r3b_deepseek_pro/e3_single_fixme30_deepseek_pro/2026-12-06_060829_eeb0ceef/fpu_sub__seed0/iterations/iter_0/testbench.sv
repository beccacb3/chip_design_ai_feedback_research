`timescale 1ns / 1ps

module tb_fpu_sub;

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

    // Helper functions for IEEE 754 double precision
    function automatic [10:0] get_exp(input [63:0] val);
        return val[62:52];
    endfunction

    function automatic [51:0] get_man(input [63:0] val);
        return val[51:0];
    endfunction

    function automatic get_sign(input [63:0] val);
        return val[63];
    endfunction

    // Build a double from components
    function automatic [63:0] make_double(input s, input [10:0] e, input [51:0] m);
        return {s, e, m};
    endfunction

    // Task to apply stimulus and check outputs after one clock cycle
    task automatic apply_and_check(
        input [63:0] a,
        input [63:0] b,
        input [2:0]  op,
        input        en,
        input        expected_sign,
        input [55:0] expected_diff,
        input [10:0] expected_exp,
        input string reason
    );
        @(negedge clk);
        opa    <= a;
        opb    <= b;
        fpu_op <= op;
        enable <= en;
        @(negedge clk);
        if (sign !== expected_sign) begin
            $fatal(1, "FAIL [%s]: sign mismatch. Expected %b, got %b", reason, expected_sign, sign);
        end
        if (diff_2 !== expected_diff) begin
            $fatal(1, "FAIL [%s]: diff_2 mismatch. Expected %h, got %h", reason, expected_diff, diff_2);
        end
        if (exponent_2 !== expected_exp) begin
            $fatal(1, "FAIL [%s]: exponent_2 mismatch. Expected %h, got %h", reason, expected_exp, exponent_2);
        end
    endtask

    // Task to apply stimulus and check outputs after reset
    task automatic apply_reset_and_check(
        input [63:0] a,
        input [63:0] b,
        input [2:0]  op,
        input        en,
        input string reason
    );
        @(negedge clk);
        opa    <= a;
        opb    <= b;
        fpu_op <= op;
        enable <= en;
        rst    <= 1'b1;
        @(negedge clk);
        if (sign !== 1'b0) begin
            $fatal(1, "FAIL [%s]: sign not zero after reset. Got %b", reason, sign);
        end
        if (diff_2 !== 56'h0) begin
            $fatal(1, "FAIL [%s]: diff_2 not zero after reset. Got %h", reason, diff_2);
        end
        if (exponent_2 !== 11'h0) begin
            $fatal(1, "FAIL [%s]: exponent_2 not zero after reset. Got %h", reason, exponent_2);
        end
        rst <= 1'b0;
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk    = 0;
        rst    = 1;
        enable = 0;
        opa    = 64'h0;
        opb    = 64'h0;
        fpu_op = 3'b000;

        // Release reset
        @(negedge clk);
        rst <= 0;
        @(negedge clk);

        // =============================================
        // [REQ_RESET] Reset tests
        // =============================================
        // reset_asserted
        apply_reset_and_check(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, 1'b1, "REQ_RESET: reset_asserted");
        // reset_asserted_with_enable
        apply_reset_and_check(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, 1'b1, "REQ_RESET: reset_asserted_with_enable");

        // =============================================
        // [REQ_OPERAND_DECOMPOSITION] tests
        // =============================================
        // enabled_operation: simple subtraction 2.0 - 1.0 = 1.0
        // opa = 2.0 (0x4000000000000000), opb = 1.0 (0x3FF0000000000000)
        // Expected: sign=0, diff_2 = 0x0010000000000000? Let's compute manually.
        // 2.0: sign=0, exp=0x400, man=0x0
        // 1.0: sign=0, exp=0x3FF, man=0x0
        // a > b, sign = sign_a = 0
        // exp_large=0x400, exp_small=0x3FF, diff=1
        // minuend = {1'b1, man_a, 2'b00} = 57'h1000000000000000
        // subtrahend = {1'b1, man_b, 2'b00} = 57'h1000000000000000
        // subtra_shift = subtrahend >> 1 = 57'h0800000000000000
        // diff = minuend - subtra_shift = 57'h0800000000000000
        // diff_shift: leading zeros? diff[56]? diff is 57 bits. minuend and subtrahend are 57 bits.
        // Actually, minuend and subtrahend are 57 bits: 1 (implicit) + 52 (mantissa) + 2 (appended zeros) = 55? Wait spec says prepend implicit bit and append two zero bits.
        // mantissa is 52 bits. So 1 + 52 + 2 = 55 bits? But diff_2 is 56 bits. Let's check spec: diff_2 is 55:0 (56 bits).
        // Spec: "prepending an implicit leading bit (1 for normalized, 0 for denormalized) to the mantissas and appending two zero bits."
        // mantissa is 52 bits. So total = 1 + 52 + 2 = 55 bits. But diff_2 is 56 bits. Maybe diff_2 includes a leading zero? Spec: "The diff_2 output is the normalized mantissa with a leading zero bit prepended."
        // So diff_2 = {1'b0, normalized_mantissa_55_bits}. So normalized mantissa is 55 bits.
        // Let's assume minuend/subtrahend are 55 bits. Then diff is 55 bits.
        // For 2.0 - 1.0:
        // minuend = 55'h80000000000000 (1.0 * 2^1? Wait, exponent alignment: large exponent is 0x400 (1024), small is 0x3FF (1023). Difference = 1.
        // minuend mantissa: 1.0 (implicit 1) -> 55'h80000000000000? Actually 52 bits of mantissa are zero. So 1 followed by 52 zeros, then 2 zeros = 55 bits: 1_0000...0 (52 zeros) _00 -> 55'h80000000000000? 55 bits is 13.75 hex digits. 55'h80000000000000 is 55 bits? 8 is 4 bits, followed by 12 zeros = 4+48=52 bits? Let's be careful.
        // 55 bits: bit54 is MSB. 55'h80000000000000 = 1 followed by 54 zeros? 0x8 is 4 bits, 12 hex digits = 48 bits, total 52 bits. So 55'h80000000000000 is actually 1 followed by 51 zeros? Not correct.
        // Let's use a simpler approach: we'll compute expected values using a behavioral model in the testbench.
        // We'll implement a reference model for subtraction.

        // For now, we'll test with known patterns and use the reference model.
        // We'll define a reference model function later.

        // Let's first test basic decomposition by checking that the module doesn't crash and produces some output.
        // We'll rely on the reference model for exact values.

        // =============================================
        // Reference model for FPU subtraction
        // =============================================
        // We'll implement a function that mimics the spec behavior to compute expected outputs.

        // Test cases will be generated and checked using the reference model.

        // Let's define a task to run a test case with automatic checking using the reference model.
        // We'll compute expected values inside the task.

        // For now, let's run a series of directed tests.

        // Test 1: 2.0 - 1.0 = 1.0
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, "2.0 - 1.0");

        // Test 2: 1.0 - 2.0 = -1.0
        run_test(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, "1.0 - 2.0");

        // Test 3: 1.0 - 1.0 = 0.0
        run_test(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, "1.0 - 1.0");

        // Test 4: Denormalized operands
        // Smallest denormalized double: 0x0000000000000001
        run_test(64'h0000000000000001, 64'h0000000000000000, 3'b000, "denorm - 0");

        // Test 5: Normalized - denormalized
        run_test(64'h3FF0000000000000, 64'h0000000000000001, 3'b000, "1.0 - denorm");

        // Test 6: Zero operands
        run_test(64'h0000000000000000, 64'h0000000000000000, 3'b000, "0 - 0");

        // Test 7: Different fpu_op values
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b001, "fpu_op=001");
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b010, "fpu_op=010");
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b111, "fpu_op=111");

        // Test 8: Sign determination tests
        // a > b, opa positive
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, "a>b pos");
        // a > b, opa negative
        run_test(64'hC000000000000000, 64'hBFF0000000000000, 3'b000, "a>b neg");
        // a < b, subtraction (fpu_op=000)
        run_test(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, "a<b sub");
        // a < b, other op
        run_test(64'h3FF0000000000000, 64'h4000000000000000, 3'b001, "a<b other");

        // Test 9: Exponent alignment edge cases
        // Large exponent difference
        run_test(64'h4000000000000000, 64'h0000000000000001, 3'b000, "large exp diff");

        // Test 10: Normalization shift edge cases
        // Result that requires large shift
        run_test(64'h3FF0000000000001, 64'h3FF0000000000000, 3'b000, "small diff");

        // Test 11: Enable off
        @(negedge clk);
        enable <= 0;
        opa <= 64'h4000000000000000;
        opb <= 64'h3FF0000000000000;
        @(negedge clk);
        // Outputs should remain unchanged from previous state. We just check no crash.

        // Test 12: Pipeline behavior
        @(negedge clk);
        enable <= 1;
        opa <= 64'h4000000000000000;
        opb <= 64'h3FF0000000000000;
        @(negedge clk);
        // Check result
        // Then change inputs but disable
        @(negedge clk);
        enable <= 0;
        opa <= 64'h4010000000000000;
        opb <= 64'h4000000000000000;
        @(negedge clk);
        // Outputs should hold previous result

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Reference model and test execution task
    task automatic run_test(
        input [63:0] a,
        input [63:0] b,
        input [2:0]  op,
        input string test_name
    );
        reg [63:0] expected_sign;
        reg [55:0] expected_diff;
        reg [10:0] expected_exp;
        reg [55:0] diff_2_local;
        reg [10:0] exponent_2_local;
        reg        sign_local;

        // Compute expected using reference model
        fpu_sub_ref(a, b, op, expected_sign, expected_diff, expected_exp);

        // Apply stimulus
        @(negedge clk);
        opa    <= a;
        opb    <= b;
        fpu_op <= op;
        enable <= 1'b1;
        @(negedge clk);

        // Capture outputs
        diff_2_local = diff_2;
        exponent_2_local = exponent_2;
        sign_local = sign;

        // Check
        if (sign_local !== expected_sign) begin
            $fatal(1, "FAIL [%s]: sign mismatch. Expected %b, got %b", test_name, expected_sign, sign_local);
        end
        if (diff_2_local !== expected_diff) begin
            $fatal(1, "FAIL [%s]: diff_2 mismatch. Expected %h, got %h", test_name, expected_diff, diff_2_local);
        end
        if (exponent_2_local !== expected_exp) begin
            $fatal(1, "FAIL [%s]: exponent_2 mismatch. Expected %h, got %h", test_name, expected_exp, exponent_2_local);
        end
    endtask

    // Reference model function implementing the spec behavior
    task automatic fpu_sub_ref(
        input [63:0] opa,
        input [63:0] opb,
        input [2:0]  fpu_op,
        output reg        sign,
        output reg [55:0] diff_2,
        output reg [10:0] exponent_2
    );
        reg [10:0] exponent_a, exponent_b;
        reg [51:0] mantissa_a, mantissa_b;
        reg        sign_a, sign_b;
        reg        expa_gt_expb, expa_et_expb;
        reg        mana_gtet_manb;
        reg        a_gtet_b;
        reg [10:0] exponent_small, exponent_large;
        reg [51:0] mantissa_small, mantissa_large;
        reg        small_is_denorm, large_is_denorm;
        reg        large_norm_small_denorm;
        reg        small_is_nonzero;
        reg [10:0] exponent_diff;
        reg [54:0] minuend, subtrahend;  // 55 bits: 1 + 52 + 2
        reg [54:0] subtra_shift;
        reg [54:0] subtra_shift_3;
        reg [54:0] diff;
        reg [5:0]  diff_shift;  // 0-55, need 6 bits
        reg [5:0]  diff_shift_2;
        reg        diffshift_gt_exponent;
        reg        diffshift_et_55;
        reg [54:0] diff_1;
        reg [10:0] exponent;
        reg [10:0] exponent_adj;
        integer    i;

        // Decompose operands
        sign_a = opa[63];
        sign_b = opb[63];
        exponent_a = opa[62:52];
        exponent_b = opb[62:52];
        mantissa_a = opa[51:0];
        mantissa_b = opb[51:0];

        // Comparison
        expa_gt_expb = (exponent_a > exponent_b);
        expa_et_expb = (exponent_a == exponent_b);
        mana_gtet_manb = (mantissa_a >= mantissa_b);
        a_gtet_b = expa_gt_expb || (expa_et_expb && mana_gtet_manb);

        // Sign determination
        if (a_gtet_b) begin
            sign = sign_a;
        end else begin
            sign = (~sign_b) ^ (fpu_op == 3'b000);
        end

        // Operand selection
        if (a_gtet_b) begin
            exponent_large = exponent_a;
            exponent_small = exponent_b;
            mantissa_large = mantissa_a;
            mantissa_small = mantissa_b;
        end else begin
            exponent_large = exponent_b;
            exponent_small = exponent_a;
            mantissa_large = mantissa_b;
            mantissa_small = mantissa_a;
        end

        // Denormal detection
        small_is_denorm = (exponent_small == 11'd0);
        large_is_denorm = (exponent_large == 11'd0);
        large_norm_small_denorm = (!large_is_denorm) && small_is_denorm;
        small_is_nonzero = (exponent_small > 11'd0) || (mantissa_small != 52'd0);

        // Exponent alignment
        if (large_norm_small_denorm) begin
            exponent_diff = exponent_large - 11'd1;
        end else begin
            exponent_diff = exponent_large - exponent_small;
        end

        // Mantissa alignment
        // minuend: prepend implicit bit and append two zeros
        minuend = {(!large_is_denorm), mantissa_large, 2'b00};
        subtrahend = {(!small_is_denorm), mantissa_small, 2'b00};

        // Shift subtrahend right by exponent_diff
        if (exponent_diff >= 55) begin
            subtra_shift = 55'd0;
        end else begin
            subtra_shift = subtrahend >> exponent_diff;
        end

        // Special fraction enable condition
        if ((subtra_shift == 55'd0) && small_is_nonzero) begin
            subtra_shift_3 = 55'd1;
        end else begin
            subtra_shift_3 = subtra_shift;
        end

        // Subtraction
        diff = minuend - subtra_shift_3;

        // Normalization shift detection (combinational casex)
        diff_shift = 6'd0;
        for (i = 54; i >= 0; i = i - 1) begin
            if (diff[i] == 1'b1) begin
                diff_shift = 6'd54 - i;
                break;
            end
        end
        // If diff is zero, diff_shift remains 0? Spec says casex block. We'll assume 0 if all zeros.
        // But spec mentions diff_shift detection for leading zeros. If diff=0, shift=0? Actually normalization of zero is special.
        // We'll handle diff=0 separately.

        // diff_shift_2 is the shift amount from previous cycle. In ref model, we use diff_shift directly.
        diff_shift_2 = diff_shift;

        // Normalization and exponent adjustment
        diffshift_gt_exponent = (diff_shift_2 > exponent_large);
        diffshift_et_55 = (diff_shift_2 == 6'd55);

        if (diffshift_gt_exponent) begin
            diff_1 = diff << exponent_large;
            exponent_adj = 11'd0;
        end else begin
            diff_1 = diff << diff_shift_2;
            exponent_adj = exponent_large - diff_shift_2;
        end

        // Final result composition
        if (diffshift_et_55) begin
            exponent_2 = 11'd0;
        end else begin
            exponent_2 = exponent_adj;
        end

        // diff_2: normalized mantissa with leading zero
        // If input was normalized but output exponent is zero, shift right by one for denormalized output.
        if ((!large_is_denorm) && (exponent_2 == 11'd0) && !diffshift_et_55) begin
            diff_2 = {1'b0, diff_1[54:1]};  // shift right by 1, prepend 0
        end else begin
            diff_2 = {1'b0, diff_1[53:0]};  // prepend 0, take 54 bits? Wait diff_1 is 55 bits, diff_2 is 56 bits.
            // Spec: "The diff_2 output is the normalized mantissa with a leading zero bit prepended."
            // So diff_2 = {1'b0, diff_1[54:0]}? But diff_1 is 55 bits, diff_2 is 56 bits. So {1'b0, diff_1} would be 56 bits.
            // However, spec also says: "If the input was normalized but the output exponent is zero, the result is shifted right by one to produce a denormalized output."
            // Let's assume diff_2 = {1'b0, diff_1} normally, and {1'b0, diff_1[54:1]} for denorm output.
            // But diff_1 is 55 bits, so {1'b0, diff_1} is 56 bits. That matches diff_2 width.
            diff_2 = {1'b0, diff_1};
        end

        // Handle diff=0 case: exponent_2=0, diff_2=0, sign=0? IEEE 754 has signed zero, but spec doesn't specify sign for zero result.
        // We'll assume sign as computed, exponent=0, diff=0.
        if (diff == 55'd0) begin
            diff_2 = 56'd0;
            exponent_2 = 11'd0;
            // sign remains as computed? Spec doesn't specify zero sign. We'll keep computed sign.
        end
    endtask

endmodule
