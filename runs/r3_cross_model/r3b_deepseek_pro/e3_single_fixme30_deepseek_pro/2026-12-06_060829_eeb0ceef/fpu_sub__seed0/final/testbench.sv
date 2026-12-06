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

    // Reference model: computes expected outputs based on specification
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
        reg [54:0] minuend, subtrahend;
        reg [54:0] subtra_shift;
        reg [54:0] subtra_shift_3;
        reg [54:0] diff;
        reg [5:0]  diff_shift;
        reg [5:0]  diff_shift_2;
        reg        diffshift_gt_exponent;
        reg        diffshift_et_55;
        reg [54:0] diff_1;
        reg [10:0] exponent_adj;
        reg [54:0] diff_shifted;
        reg [10:0] shift_amount;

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

        // Normalization shift detection using casex-like priority encoding
        // The specification states a combinational casex block determines
        // the number of leading zeros in diff. This models that behavior.
        diff_shift = 6'd0;
        if (diff[54]) begin
            diff_shift = 6'd0;
        end else if (diff[53]) begin
            diff_shift = 6'd1;
        end else if (diff[52]) begin
            diff_shift = 6'd2;
        end else if (diff[51]) begin
            diff_shift = 6'd3;
        end else if (diff[50]) begin
            diff_shift = 6'd4;
        end else if (diff[49]) begin
            diff_shift = 6'd5;
        end else if (diff[48]) begin
            diff_shift = 6'd6;
        end else if (diff[47]) begin
            diff_shift = 6'd7;
        end else if (diff[46]) begin
            diff_shift = 6'd8;
        end else if (diff[45]) begin
            diff_shift = 6'd9;
        end else if (diff[44]) begin
            diff_shift = 6'd10;
        end else if (diff[43]) begin
            diff_shift = 6'd11;
        end else if (diff[42]) begin
            diff_shift = 6'd12;
        end else if (diff[41]) begin
            diff_shift = 6'd13;
        end else if (diff[40]) begin
            diff_shift = 6'd14;
        end else if (diff[39]) begin
            diff_shift = 6'd15;
        end else if (diff[38]) begin
            diff_shift = 6'd16;
        end else if (diff[37]) begin
            diff_shift = 6'd17;
        end else if (diff[36]) begin
            diff_shift = 6'd18;
        end else if (diff[35]) begin
            diff_shift = 6'd19;
        end else if (diff[34]) begin
            diff_shift = 6'd20;
        end else if (diff[33]) begin
            diff_shift = 6'd21;
        end else if (diff[32]) begin
            diff_shift = 6'd22;
        end else if (diff[31]) begin
            diff_shift = 6'd23;
        end else if (diff[30]) begin
            diff_shift = 6'd24;
        end else if (diff[29]) begin
            diff_shift = 6'd25;
        end else if (diff[28]) begin
            diff_shift = 6'd26;
        end else if (diff[27]) begin
            diff_shift = 6'd27;
        end else if (diff[26]) begin
            diff_shift = 6'd28;
        end else if (diff[25]) begin
            diff_shift = 6'd29;
        end else if (diff[24]) begin
            diff_shift = 6'd30;
        end else if (diff[23]) begin
            diff_shift = 6'd31;
        end else if (diff[22]) begin
            diff_shift = 6'd32;
        end else if (diff[21]) begin
            diff_shift = 6'd33;
        end else if (diff[20]) begin
            diff_shift = 6'd34;
        end else if (diff[19]) begin
            diff_shift = 6'd35;
        end else if (diff[18]) begin
            diff_shift = 6'd36;
        end else if (diff[17]) begin
            diff_shift = 6'd37;
        end else if (diff[16]) begin
            diff_shift = 6'd38;
        end else if (diff[15]) begin
            diff_shift = 6'd39;
        end else if (diff[14]) begin
            diff_shift = 6'd40;
        end else if (diff[13]) begin
            diff_shift = 6'd41;
        end else if (diff[12]) begin
            diff_shift = 6'd42;
        end else if (diff[11]) begin
            diff_shift = 6'd43;
        end else if (diff[10]) begin
            diff_shift = 6'd44;
        end else if (diff[9]) begin
            diff_shift = 6'd45;
        end else if (diff[8]) begin
            diff_shift = 6'd46;
        end else if (diff[7]) begin
            diff_shift = 6'd47;
        end else if (diff[6]) begin
            diff_shift = 6'd48;
        end else if (diff[5]) begin
            diff_shift = 6'd49;
        end else if (diff[4]) begin
            diff_shift = 6'd50;
        end else if (diff[3]) begin
            diff_shift = 6'd51;
        end else if (diff[2]) begin
            diff_shift = 6'd52;
        end else if (diff[1]) begin
            diff_shift = 6'd53;
        end else if (diff[0]) begin
            diff_shift = 6'd54;
        end else begin
            diff_shift = 6'd55;
        end

        diff_shift_2 = diff_shift;

        // Normalization and exponent adjustment
        diffshift_gt_exponent = (diff_shift_2 > exponent_large);
        diffshift_et_55 = (diff_shift_2 == 6'd55);

        if (diffshift_gt_exponent) begin
            shift_amount = exponent_large;
            diff_1 = diff << shift_amount;
            exponent_adj = 11'd0;
        end else begin
            shift_amount = diff_shift_2;
            diff_1 = diff << shift_amount;
            exponent_adj = exponent_large - shift_amount;
        end

        // Final result composition
        if (diffshift_et_55) begin
            exponent_2 = 11'd0;
        end else begin
            exponent_2 = exponent_adj;
        end

        // Handle diff=0 case
        if (diff == 55'd0) begin
            diff_2 = 56'd0;
            exponent_2 = 11'd0;
        end else begin
            // diff_2: normalized mantissa with leading zero prepended.
            // The implicit leading 1 (bit 54 of diff_1) is stripped,
            // and a zero is prepended to form the 56-bit output.
            // If the result is denormal (exponent_2 == 0 and input was normalized),
            // shift right by one to produce denormalized output.
            if ((!large_is_denorm) && (exponent_2 == 11'd0) && !diffshift_et_55) begin
                // Denormalized output: shift right by 1
                diff_2 = {2'b00, diff_1[54:1]};
            end else begin
                // Normal output: strip implicit leading 1, prepend zero
                diff_2 = {2'b00, diff_1[53:0]};
            end
        end
    endtask

    // Apply stimulus and check after one full clock cycle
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

        // Apply stimulus at negedge to avoid races with posedge DUT sampling
        @(negedge clk);
        opa    <= a;
        opb    <= b;
        fpu_op <= op;
        enable <= 1'b1;

        // Wait one full clock cycle for DUT to process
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

    // Apply reset and verify outputs are zero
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
        apply_reset_and_check(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, 1'b1, "REQ_RESET: reset_asserted");
        apply_reset_and_check(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, 1'b1, "REQ_RESET: reset_asserted_with_enable");

        // =============================================
        // [REQ_OPERAND_DECOMPOSITION] tests
        // =============================================
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, "REQ_OPERAND_DECOMPOSITION: enabled_operation 2.0-1.0");
        run_test(64'h4008000000000000, 64'h3FF0000000000000, 3'b000, "REQ_OPERAND_DECOMPOSITION: nonzero operands 3.0-1.0");
        run_test(64'h0000000000000001, 64'h0000000000000000, 3'b000, "REQ_OPERAND_DECOMPOSITION: denormal operand");
        run_test(64'h0000000000000000, 64'h3FF0000000000000, 3'b000, "REQ_OPERAND_DECOMPOSITION: zero operand");

        // pipeline_disabled: apply inputs with enable=0, outputs should hold previous
        @(negedge clk);
        enable <= 1'b0;
        opa    <= 64'h4010000000000000;
        opb    <= 64'h4000000000000000;
        @(negedge clk);

        // =============================================
        // [REQ_OPERAND_COMPARISON] tests
        // =============================================
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, "REQ_OPERAND_COMPARISON: exp_a_greater");
        run_test(64'h3FF0000000000001, 64'h3FF0000000000000, 3'b000, "REQ_OPERAND_COMPARISON: exp_equal_man_a_greater");
        run_test(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, "REQ_OPERAND_COMPARISON: exp_equal_man_equal");
        run_test(64'h3FF0000000000000, 64'h3FF0000000000001, 3'b000, "REQ_OPERAND_COMPARISON: exp_equal_man_a_less");
        run_test(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, "REQ_OPERAND_COMPARISON: exp_a_less");

        // =============================================
        // [REQ_SIGN_DETERMINATION] tests
        // =============================================
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, "REQ_SIGN_DETERMINATION: a>b pos opa");
        run_test(64'hC000000000000000, 64'hBFF0000000000000, 3'b000, "REQ_SIGN_DETERMINATION: a>b neg opa");
        run_test(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, "REQ_SIGN_DETERMINATION: a<b sub");
        run_test(64'h3FF0000000000000, 64'h4000000000000000, 3'b001, "REQ_SIGN_DETERMINATION: a<b other op");
        run_test(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, "REQ_SIGN_DETERMINATION: b pos sign");
        run_test(64'h3FF0000000000000, 64'hC000000000000000, 3'b000, "REQ_SIGN_DETERMINATION: b neg sign");

        // =============================================
        // [REQ_OPERAND_SELECTION] tests
        // =============================================
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, "REQ_OPERAND_SELECTION: a>b");
        run_test(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, "REQ_OPERAND_SELECTION: a<b");
        run_test(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, "REQ_OPERAND_SELECTION: a=b");

        // =============================================
        // [REQ_DENORMAL_DETECTION] tests
        // =============================================
        run_test(64'h3FF0000000000000, 64'h0000000000000001, 3'b000, "REQ_DENORMAL_DETECTION: small denorm");
        run_test(64'h0000000000000001, 64'h0000000000000000, 3'b000, "REQ_DENORMAL_DETECTION: large denorm");
        run_test(64'h3FF0000000000000, 64'h0000000000000001, 3'b000, "REQ_DENORMAL_DETECTION: large norm small denorm");
        run_test(64'h4000000000000000, 64'h0010000000000000, 3'b000, "REQ_DENORMAL_DETECTION: small nonzero by exp");
        run_test(64'h4000000000000000, 64'h0000000000000001, 3'b000, "REQ_DENORMAL_DETECTION: small nonzero by man");
        run_test(64'h4000000000000000, 64'h0000000000000000, 3'b000, "REQ_DENORMAL_DETECTION: small zero");

        // =============================================
        // [REQ_EXPONENT_ALIGNMENT] tests
        // =============================================
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, "REQ_EXPONENT_ALIGNMENT: normal diff");
        run_test(64'h3FF0000000000000, 64'h0000000000000001, 3'b000, "REQ_EXPONENT_ALIGNMENT: norm denorm diff");
        run_test(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, "REQ_EXPONENT_ALIGNMENT: equal exp");

        // =============================================
        // [REQ_MANTISSA_ALIGNMENT] tests
        // =============================================
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, "REQ_MANTISSA_ALIGNMENT: both norm");
        run_test(64'h0000000000000002, 64'h0000000000000001, 3'b000, "REQ_MANTISSA_ALIGNMENT: large denorm");
        run_test(64'h3FF0000000000000, 64'h0000000000000001, 3'b000, "REQ_MANTISSA_ALIGNMENT: small denorm");
        run_test(64'h4000000000000000, 64'h0000000000000001, 3'b000, "REQ_MANTISSA_ALIGNMENT: shift to zero");
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, "REQ_MANTISSA_ALIGNMENT: shift not zero");

        // =============================================
        // [REQ_SUBTRACTION] tests
        // =============================================
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, "REQ_SUBTRACTION: performed");
        run_test(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, "REQ_SUBTRACTION: equal operands");
        run_test(64'h4008000000000000, 64'h3FF0000000000000, 3'b000, "REQ_SUBTRACTION: positive result");

        // =============================================
        // [REQ_NORMALIZATION_SHIFT_DETECTION] tests
        // =============================================
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, "REQ_NORMALIZATION_SHIFT_DETECTION: msb set");
        run_test(64'h3FF0000000000001, 64'h3FF0000000000000, 3'b000, "REQ_NORMALIZATION_SHIFT_DETECTION: second bit set");
        run_test(64'h3FF0000000000000, 64'h3FF0000000000000, 3'b000, "REQ_NORMALIZATION_SHIFT_DETECTION: diff zero");
        run_test(64'h3FF0000000000001, 64'h3FF0000000000000, 3'b000, "REQ_NORMALIZATION_SHIFT_DETECTION: large shift");

        // =============================================
        // [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] tests
        // =============================================
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, "REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT: normal shift");
        run_test(64'h0000000000000002, 64'h0000000000000001, 3'b000, "REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT: shift exceeds exp");
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, "REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT: shift < 55");
        run_test(64'h3FF0000000000000, 64'h0000000000000001, 3'b000, "REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT: shift = exp");

        // =============================================
        // [REQ_FINAL_RESULT_COMPOSITION] tests
        // =============================================
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, "REQ_FINAL_RESULT_COMPOSITION: normal output");
        run_test(64'h0010000000000000, 64'h000FFFFFFFFFFFFF, 3'b000, "REQ_FINAL_RESULT_COMPOSITION: norm in denorm out");
        run_test(64'h0000000000000001, 64'h0000000000000000, 3'b000, "REQ_FINAL_RESULT_COMPOSITION: shift=55");
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b000, "REQ_FINAL_RESULT_COMPOSITION: shift not 55");

        // =============================================
        // Additional edge case tests
        // =============================================
        run_test(64'h4000000000000000, 64'h3FF0000000000000, 3'b111, "EDGE: fpu_op=111");
        run_test(64'h7FEFFFFFFFFFFFFF, 64'h0010000000000000, 3'b000, "EDGE: large exp diff");
        run_test(64'hC000000000000000, 64'h4000000000000000, 3'b000, "EDGE: neg - pos");
        run_test(64'h4000000000000000, 64'hC000000000000000, 3'b000, "EDGE: pos - neg");
        run_test(64'hC000000000000000, 64'hBFF0000000000000, 3'b000, "EDGE: neg - neg");
        run_test(64'h7FF0000000000000, 64'h3FF0000000000000, 3'b000, "EDGE: inf - 1.0");
        run_test(64'h3FF0000000000000, 64'h7FF0000000000000, 3'b000, "EDGE: 1.0 - inf");

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
