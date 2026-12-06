module tb_REQ_DENORMAL_DETECTION;

    // DUT interface signals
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

    // Helper function to construct a 64-bit IEEE 754 double-precision number
    function [63:0] make_double(input logic s, input logic [10:0] e, input logic [51:0] m);
        make_double = {s, e, m};
    endfunction

    // Task to apply stimulus and wait for DUT to process
    task apply_stimulus(input logic [63:0] a, input logic [63:0] b, input logic [2:0] op);
        @(negedge clk);
        opa <= a;
        opb <= b;
        fpu_op <= op;
        enable <= 1'b1;
        @(negedge clk);
        enable <= 1'b0;
        @(negedge clk);
    endtask

    // Task to reset the DUT
    task reset_dut();
        @(negedge clk);
        rst <= 1'b1;
        enable <= 1'b0;
        opa <= 64'd0;
        opb <= 64'd0;
        fpu_op <= 3'd0;
        @(negedge clk);
        rst <= 1'b0;
        @(negedge clk);
    endtask

    // Internal DUT signal probing via hierarchical paths
    wire small_is_denorm_dut;
    wire large_is_denorm_dut;
    wire large_norm_small_denorm_dut;
    wire small_is_nonzero_dut;

    assign small_is_denorm_dut        = dut.small_is_denorm;
    assign large_is_denorm_dut        = dut.large_is_denorm;
    assign large_norm_small_denorm_dut = dut.large_norm_small_denorm;
    assign small_is_nonzero_dut       = dut.small_is_nonzero;

    // Task to check internal flags against expected values
    task check_denorm_flags(
        input string scenario,
        input logic exp_small_denorm,
        input logic exp_large_denorm,
        input logic exp_large_norm_small_denorm,
        input logic exp_small_nonzero
    );
        @(negedge clk);
        if (small_is_denorm_dut !== exp_small_denorm) begin
            $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %s: small_is_denorm mismatch. Expected %b, got %b",
                   scenario, exp_small_denorm, small_is_denorm_dut);
        end
        if (large_is_denorm_dut !== exp_large_denorm) begin
            $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %s: large_is_denorm mismatch. Expected %b, got %b",
                   scenario, exp_large_denorm, large_is_denorm_dut);
        end
        if (large_norm_small_denorm_dut !== exp_large_norm_small_denorm) begin
            $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %s: large_norm_small_denorm mismatch. Expected %b, got %b",
                   scenario, exp_large_norm_small_denorm, large_norm_small_denorm_dut);
        end
        if (small_is_nonzero_dut !== exp_small_nonzero) begin
            $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] %s: small_is_nonzero mismatch. Expected %b, got %b",
                   scenario, exp_small_nonzero, small_is_nonzero_dut);
        end
    endtask

    // Test scenarios
    initial begin
        // Initialize
        clk = 0;
        rst = 0;
        enable = 0;
        opa = 64'd0;
        opb = 64'd0;
        fpu_op = 3'd0;

        // Apply reset
        reset_dut();

        // ------------------------------------------------------------
        // Scenario 1: small_operand_denormal
        // Smaller operand is denormal (exponent=0, mantissa!=0)
        // Larger operand is normalized (exponent>0) and unambiguously larger
        // opa: normalized, larger exponent AND larger mantissa
        // opb: denormal, smaller exponent
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd1, 52'd1);
            opb = make_double(1'b0, 11'd0, 52'd1);
            apply_stimulus(opa, opb, 3'd0);
            check_denorm_flags("small_operand_denormal", 1'b1, 1'b0, 1'b1, 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario 2: large_operand_denormal
        // Larger operand is denormal, smaller operand is also denormal
        // Both have exponent=0, distinguished by mantissa
        // opa has larger mantissa -> large operand
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd0, 52'd2);
            opb = make_double(1'b0, 11'd0, 52'd1);
            apply_stimulus(opa, opb, 3'd0);
            check_denorm_flags("large_operand_denormal", 1'b1, 1'b1, 1'b0, 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario 3: both_operands_normalized
        // Both operands have exponent > 0
        // opa larger exponent and larger mantissa
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd5, 52'd100);
            opb = make_double(1'b0, 11'd3, 52'd200);
            apply_stimulus(opa, opb, 3'd0);
            check_denorm_flags("both_operands_normalized", 1'b0, 1'b0, 1'b0, 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario 4: small_operand_zero
        // Smaller operand is zero (exponent=0, mantissa=0)
        // Zero is not denormal; small_is_nonzero should be 0
        // opa: normalized, larger
        // opb: zero
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd5, 52'd100);
            opb = make_double(1'b0, 11'd0, 52'd0);
            apply_stimulus(opa, opb, 3'd0);
            check_denorm_flags("small_operand_zero", 1'b0, 1'b0, 1'b0, 1'b0);
        end

        // ------------------------------------------------------------
        // Scenario 5: small_operand_nonzero_by_exponent
        // Smaller operand has exponent > 0, so it is nonzero
        // opa: larger exponent and larger mantissa
        // opb: smaller exponent but > 0
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd10, 52'd1);
            opb = make_double(1'b0, 11'd5, 52'd0);
            apply_stimulus(opa, opb, 3'd0);
            check_denorm_flags("small_operand_nonzero_by_exponent", 1'b0, 1'b0, 1'b0, 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario 6: small_operand_nonzero_by_mantissa
        // Smaller operand has exponent=0 but mantissa!=0 (denormal), so nonzero
        // opa: normalized, larger exponent and larger mantissa
        // opb: denormal, smaller
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd5, 52'd1);
            opb = make_double(1'b0, 11'd0, 52'd10);
            apply_stimulus(opa, opb, 3'd0);
            check_denorm_flags("small_operand_nonzero_by_mantissa", 1'b1, 1'b0, 1'b1, 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario 7: large_norm_small_denorm explicit check
        // opa: normalized, larger exponent and larger mantissa
        // opb: denormal, smaller
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd2, 52'd1);
            opb = make_double(1'b0, 11'd0, 52'd5);
            apply_stimulus(opa, opb, 3'd0);
            check_denorm_flags("large_norm_small_denorm_explicit", 1'b1, 1'b0, 1'b1, 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario 8: larger_denorm_smaller_zero
        // Larger operand is denormal, smaller operand is zero
        // opa: denormal with nonzero mantissa -> large
        // opb: zero -> small
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd0, 52'd5);
            opb = make_double(1'b0, 11'd0, 52'd0);
            apply_stimulus(opa, opb, 3'd0);
            check_denorm_flags("larger_denorm_smaller_zero", 1'b0, 1'b1, 1'b0, 1'b0);
        end

        // ------------------------------------------------------------
        // Scenario 9: same_exponent_normalized
        // Both operands have same exponent > 0, distinguished by mantissa
        // opa has larger mantissa -> large operand
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd3, 52'd100);
            opb = make_double(1'b0, 11'd3, 52'd50);
            apply_stimulus(opa, opb, 3'd0);
            check_denorm_flags("same_exponent_normalized", 1'b0, 1'b0, 1'b0, 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario 10: same_exponent_denormal
        // Both operands have exponent=0, distinguished by mantissa
        // opa has larger mantissa -> large operand
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd0, 52'd200);
            opb = make_double(1'b0, 11'd0, 52'd100);
            apply_stimulus(opa, opb, 3'd0);
            check_denorm_flags("same_exponent_denormal", 1'b1, 1'b1, 1'b0, 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario 11: small_zero_nonzero_check
        // Smaller operand is zero, confirm small_is_nonzero=0
        // opa: normalized, larger
        // opb: zero
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd5, 52'd1);
            opb = make_double(1'b0, 11'd0, 52'd0);
            apply_stimulus(opa, opb, 3'd0);
            check_denorm_flags("small_zero_nonzero_check", 1'b0, 1'b0, 1'b0, 1'b0);
        end

        // ------------------------------------------------------------
        // Scenario 12: swapped_operands
        // opa is denormal (smaller), opb is normalized (larger)
        // opb has larger exponent and larger mantissa -> large operand
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd0, 52'd1);
            opb = make_double(1'b0, 11'd5, 52'd1);
            apply_stimulus(opa, opb, 3'd0);
            check_denorm_flags("swapped_operands", 1'b1, 1'b0, 1'b1, 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario 13: both_operands_zero
        // Both operands are zero
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd0, 52'd0);
            opb = make_double(1'b0, 11'd0, 52'd0);
            apply_stimulus(opa, opb, 3'd0);
            check_denorm_flags("both_operands_zero", 1'b0, 1'b0, 1'b0, 1'b0);
        end

        // ------------------------------------------------------------
        // Scenario 14: large_operand_zero_small_denormal
        // Larger operand is zero, smaller is denormal (nonzero)
        // opa: zero -> large? No, zero is smaller than denormal nonzero.
        // opb: denormal nonzero -> large operand
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd0, 52'd0);
            opb = make_double(1'b0, 11'd0, 52'd3);
            apply_stimulus(opa, opb, 3'd0);
            check_denorm_flags("large_zero_small_denormal", 1'b0, 1'b1, 1'b0, 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario 15: large_operand_normalized_small_operand_denormal_with_different_signs
        // Test with negative sign on denormal operand
        // opa: normalized, larger exponent and larger mantissa
        // opb: denormal, smaller
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd4, 52'd1);
            opb = make_double(1'b1, 11'd0, 52'd7);
            apply_stimulus(opa, opb, 3'd0);
            check_denorm_flags("diff_signs_norm_denorm", 1'b1, 1'b0, 1'b1, 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario 16: large_operand_denormalized_small_operand_normalized
        // Larger operand is denormal, smaller is normalized (exponent>0)
        // opa: denormal with large mantissa -> large operand
        // opb: normalized with small exponent -> small operand
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd0, 52'd100);
            opb = make_double(1'b0, 11'd2, 52'd0);
            apply_stimulus(opa, opb, 3'd0);
            check_denorm_flags("large_denorm_small_norm", 1'b0, 1'b1, 1'b0, 1'b1);
        end

        // All tests passed
        $display("PASS: [REQ_DENORMAL_DETECTION]");
        $finish;
    end

endmodule
