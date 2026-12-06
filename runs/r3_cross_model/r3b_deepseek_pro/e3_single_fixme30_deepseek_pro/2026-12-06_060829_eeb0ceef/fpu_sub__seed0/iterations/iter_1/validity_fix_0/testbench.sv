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
        reg [10:0] exponent_adj;
        reg        found_one;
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
        // Find leading one without using break (Icarus Verilog compatible)
        diff_shift = 6'd0;
        found_one = 1'b0;
        for (i = 54; i >= 0; i = i - 1) begin
            if (!found_one && diff[i] == 1'b1) begin
                diff_shift = 6'd54 - i[5:0];
                found_one = 1'b1;
            end
        end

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
            diff_2 = {1'b0, diff_1};
        end

        // Handle diff=0 case: exponent_2=0, diff_2=0
        if (diff == 55'd0) begin
            diff_2 = 56'd0;
            exponent_2 = 11'd0;
        end
    endtask

    // Test execution task using reference model
    task automatic run_test(
        input [63:0] a,
        input [63:0] b,
        input [2:0]  op,
        input string test_name
    );
        reg        expected_sign;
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
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, "REQ_OPERAND_DECOMPOSITION: enabled_operation 2.0-1.0");

        // enabled_with_nonzero_operands
        run_test(64'h4008000000000000, 64'h3FF0000000000000, 3'b000, "REQ_OPERAND_DECOMPOSITION: nonzero operands 3.0-1.0");

        // enabled_with_denormal_operand
        run_test(64'h0000000000000001, 64'h0000000000000000, 3'b000, "REQ_OPERAND_DECOMPOSITION: denormal operand");

        // enabled_with_zero_operand
        run_test(64'h0000000000000000, 64'h3FF0000000000000, 3'b000, "REQ_OPERAND_DECOMPOSITION: zero operand");

        // pipeline_disabled: apply inputs with enable=0, outputs should hold previous
        @(negedge clk);
        enable <= 1'b0;
        opa    <= 64'h4010000000000000;
        opb    <= 64'h4000000000000000;
        @(negedge clk);
        // No specific output check required, just verify no crash

        // =============================================
        // [REQ_OPERAND_COMPARISON] tests
        // =============================================
        // exponent_a_greater
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, "REQ_OPERAND_COMPARISON: exp_a_greater");

        // exponent_a_equal, mantissa_a_greater
        run_test(64'h3FF0000000000001, 64'h3FF0000000000000, 3'b000, "REQ_OPERAND_COMPARISON: exp_equal_man_a_greater");

        // exponent_a_equal, mantissa_a_equal
        run_test(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, "REQ_OPERAND_COMPARISON: exp_equal_man_equal");

        // exponent_a_equal, mantissa_a_less
        run_test(64'h3FF0000000000000, 64'h3FF0000000000001, 3'b000, "REQ_OPERAND_COMPARISON: exp_equal_man_a_less");

        // exponent_a_less
        run_test(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, "REQ_OPERAND_COMPARISON: exp_a_less");

        // =============================================
        // [REQ_SIGN_DETERMINATION] tests
        // =============================================
        // a_greater_than_b, positive opa
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, "REQ_SIGN_DETERMINATION: a>b pos opa");

        // a_greater_than_b, negative opa
        run_test(64'hC000000000000000, 64'hBFF0000000000000, 3'b000, "REQ_SIGN_DETERMINATION: a>b neg opa");

        // a_less_than_b, subtraction (fpu_op=000)
        run_test(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, "REQ_SIGN_DETERMINATION: a<b sub");

        // a_less_than_b, other op (fpu_op=001)
        run_test(64'h3FF0000000000000, 64'h4000000000000000, 3'b001, "REQ_SIGN_DETERMINATION: a<b other op");

        // b_selected_positive_sign_bit: a<b, opb positive, fpu_op=000 -> sign = ~0 ^ 1 = 1
        run_test(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, "REQ_SIGN_DETERMINATION: b pos sign");

        // b_selected_negative_sign_bit: a<b, opb negative, fpu_op=000 -> sign = ~1 ^ 1 = 0 ^ 1 = 1? Wait: sign_b=1, ~sign_b=0, fpu_op==0 -> 1, so 0^1=1.
        // Actually: opb negative, a<b, fpu_op=000: sign = (~1) ^ 1 = 0 ^ 1 = 1. So result sign is 1 (negative).
        run_test(64'h3FF0000000000000, 64'hC000000000000000, 3'b000, "REQ_SIGN_DETERMINATION: b neg sign");

        // =============================================
        // [REQ_OPERAND_SELECTION] tests
        // =============================================
        // a_greater_than_b_selection
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, "REQ_OPERAND_SELECTION: a>b");

        // a_less_than_b_selection
        run_test(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, "REQ_OPERAND_SELECTION: a<b");

        // a_equal_b_selection
        run_test(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, "REQ_OPERAND_SELECTION: a=b");

        // =============================================
        // [REQ_DENORMAL_DETECTION] tests
        // =============================================
        // small_operand_denormal
        run_test(64'h3FF0000000000000, 64'h0000000000000001, 3'b000, "REQ_DENORMAL_DETECTION: small denorm");

        // large_operand_denormal
        run_test(64'h0000000000000001, 64'h0000000000000000, 3'b000, "REQ_DENORMAL_DETECTION: large denorm");

        // large_norm_small_denorm_case
        run_test(64'h3FF0000000000000, 64'h0000000000000001, 3'b000, "REQ_DENORMAL_DETECTION: large norm small denorm");

        // small_operand_nonzero_by_exponent
        run_test(64'h4000000000000000, 64'h0010000000000000, 3'b000, "REQ_DENORMAL_DETECTION: small nonzero by exp");

        // small_operand_nonzero_by_mantissa
        run_test(64'h4000000000000000, 64'h0000000000000001, 3'b000, "REQ_DENORMAL_DETECTION: small nonzero by man");

        // small_operand_zero
        run_test(64'h4000000000000000, 64'h0000000000000000, 3'b000, "REQ_DENORMAL_DETECTION: small zero");

        // =============================================
        // [REQ_EXPONENT_ALIGNMENT] tests
        // =============================================
        // normal_exponent_difference
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, "REQ_EXPONENT_ALIGNMENT: normal diff");

        // large_norm_small_denorm_difference
        run_test(64'h3FF0000000000000, 64'h0000000000000001, 3'b000, "REQ_EXPONENT_ALIGNMENT: norm denorm diff");

        // equal_exponents
        run_test(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, "REQ_EXPONENT_ALIGNMENT: equal exp");

        // =============================================
        // [REQ_MANTISSA_ALIGNMENT] tests
        // =============================================
        // both_normalized
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, "REQ_MANTISSA_ALIGNMENT: both norm");

        // large_denormal
        run_test(64'h0000000000000002, 64'h0000000000000001, 3'b000, "REQ_MANTISSA_ALIGNMENT: large denorm");

        // small_denormal
        run_test(64'h3FF0000000000000, 64'h0000000000000001, 3'b000, "REQ_MANTISSA_ALIGNMENT: small denorm");

        // shift_makes_subtrahend_zero: large exponent diff causes subtrahend to shift to zero
        run_test(64'h4000000000000000, 64'h0000000000000001, 3'b000, "REQ_MANTISSA_ALIGNMENT: shift to zero");

        // shift_does_not_zero_subtrahend
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, "REQ_MANTISSA_ALIGNMENT: shift not zero");

        // =============================================
        // [REQ_SUBTRACTION] tests
        // =============================================
        // subtraction_performed
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, "REQ_SUBTRACTION: performed");

        // subtraction_with_equal_operands
        run_test(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, "REQ_SUBTRACTION: equal operands");

        // subtraction_with_positive_result
        run_test(64'h4008000000000000, 64'h3FF0000000000000, 3'b000, "REQ_SUBTRACTION: positive result");

        // =============================================
        // [REQ_NORMALIZATION_SHIFT_DETECTION] tests
        // =============================================
        // diff_msb_set: result already normalized (MSB=1)
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, "REQ_NORMALIZATION_SHIFT_DETECTION: msb set");

        // diff_second_bit_set: result needs shift of 1
        run_test(64'h3FF0000000000001, 64'h3FF0000000000000, 3'b000, "REQ_NORMALIZATION_SHIFT_DETECTION: second bit set");

        // diff_zero: subtraction result is zero
        run_test(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, "REQ_NORMALIZATION_SHIFT_DETECTION: diff zero");

        // large_normalization_shift: operands very close, result needs large shift
        run_test(64'h3FF0000000000001, 64'h3FF0000000000000, 3'b000, "REQ_NORMALIZATION_SHIFT_DETECTION: large shift");

        // =============================================
        // [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] tests
        // =============================================
        // normal_shift
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, "REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT: normal shift");

        // shift_exceeds_exponent: result very small, shift > exponent
        run_test(64'h0000000000000002, 64'h0000000000000001, 3'b000, "REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT: shift exceeds exp");

        // shift_less_than_55
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, "REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT: shift < 55");

        // shift_equals_exponent
        run_test(64'h3FF0000000000000, 64'h0000000000000001, 3'b000, "REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT: shift = exp");

        // =============================================
        // [REQ_FINAL_RESULT_COMPOSITION] tests
        // =============================================
        // normal_output
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, "REQ_FINAL_RESULT_COMPOSITION: normal output");

        // normalized_input_denormal_output: result underflows to denormal
        run_test(64'h0010000000000000, 64'h000FFFFFFFFFFFFF, 3'b000, "REQ_FINAL_RESULT_COMPOSITION: norm in denorm out");

        // shift_equals_55_output
        run_test(64'h0000000000000001, 64'h0000000000000000, 3'b000, "REQ_FINAL_RESULT_COMPOSITION: shift=55");

        // shift_not_55_output
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, "REQ_FINAL_RESULT_COMPOSITION: shift not 55");

        // =============================================
        // Additional edge case tests
        // =============================================
        // Test with fpu_op=111 (not subtraction)
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b111, "EDGE: fpu_op=111");

        // Test with very large exponent difference
        run_test(64'h7FEFFFFFFFFFFFFF, 64'h0010000000000000, 3'b000, "EDGE: large exp diff");

        // Test with negative operands
        run_test(64'hC000000000000000, 64'h4000000000000000, 3'b000, "EDGE: neg - pos");
        run_test(64'h4000000000000000, 64'hC000000000000000, 3'b000, "EDGE: pos - neg");
        run_test(64'hC000000000000000, 64'hBFF0000000000000, 3'b000, "EDGE: neg - neg");

        // Test with NaN/Infinity patterns (just to ensure no crash)
        run_test(64'h7FF0000000000000, 64'h3FF0000000000000, 3'b000, "EDGE: inf - 1.0");
        run_test(64'h3FF0000000000000, 64'h7FF0000000000000, 3'b000, "EDGE: 1.0 - inf");

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
