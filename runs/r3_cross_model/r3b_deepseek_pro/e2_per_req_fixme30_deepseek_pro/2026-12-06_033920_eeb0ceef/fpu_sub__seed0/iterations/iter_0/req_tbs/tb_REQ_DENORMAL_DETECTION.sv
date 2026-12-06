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
    // sign: 1 bit, exponent: 11 bits, mantissa: 52 bits
    function [63:0] make_double(input logic s, input logic [10:0] e, input logic [51:0] m);
        make_double = {s, e, m};
    endfunction

    // Task to apply stimulus and wait one clock cycle
    task apply_stimulus(input logic [63:0] a, input logic [63:0] b, input logic [2:0] op);
        opa <= a;
        opb <= b;
        fpu_op <= op;
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;
        @(posedge clk); // Allow DUT to process
    endtask

    // Task to reset the DUT
    task reset_dut();
        rst <= 1'b1;
        enable <= 1'b0;
        opa <= 64'd0;
        opb <= 64'd0;
        fpu_op <= 3'd0;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Internal DUT signal probing via hierarchical paths
    // These are used for self-checking the internal flags
    wire small_is_denorm_dut;
    wire large_is_denorm_dut;
    wire large_norm_small_denorm_dut;
    wire small_is_nonzero_dut;

    // Hierarchical paths - adjust if DUT instance name differs
    // Assuming DUT instance is 'dut' and internal signals are as specified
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
        @(negedge clk); // Sample after DUT updates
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
        // Smaller exponent operand is denormal (exponent = 0, mantissa != 0)
        // Larger exponent operand is normalized (exponent > 0)
        // ------------------------------------------------------------
        begin
            // opa: normalized, larger exponent (e.g., exponent=1, mantissa=0)
            // opb: denormal, smaller exponent (exponent=0, mantissa=1)
            // opa > opb in exponent
            opa = make_double(1'b0, 11'd1, 52'd0);   // 1.0 * 2^(1-1023) = small normalized
            opb = make_double(1'b0, 11'd0, 52'd1);   // denormal, mantissa=1
            apply_stimulus(opa, opb, 3'd0);
            // Expected: small_is_denorm=1, large_is_denorm=0, large_norm_small_denorm=1, small_is_nonzero=1
            check_denorm_flags("small_operand_denormal", 1'b1, 1'b0, 1'b1, 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario 2: large_operand_denormal
        // Larger exponent operand is denormal (exponent = 0, mantissa != 0)
        // Smaller exponent operand is also denormal or zero
        // ------------------------------------------------------------
        begin
            // opa: denormal, larger exponent? Actually both exponent=0, but opa mantissa > opb mantissa
            // So opa is "larger" in value, but both are denormal
            opa = make_double(1'b0, 11'd0, 52'd2);   // denormal, larger mantissa
            opb = make_double(1'b0, 11'd0, 52'd1);   // denormal, smaller mantissa
            apply_stimulus(opa, opb, 3'd0);
            // Expected: small_is_denorm=1 (opb is smaller), large_is_denorm=1 (opa is larger but denormal),
            // large_norm_small_denorm=0, small_is_nonzero=1
            check_denorm_flags("large_operand_denormal", 1'b1, 1'b1, 1'b0, 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario 3: both_operands_normalized
        // Both operands have exponent > 0
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd5, 52'd100);
            opb = make_double(1'b0, 11'd3, 52'd200);
            apply_stimulus(opa, opb, 3'd0);
            // Expected: small_is_denorm=0, large_is_denorm=0, large_norm_small_denorm=0, small_is_nonzero=1
            check_denorm_flags("both_operands_normalized", 1'b0, 1'b0, 1'b0, 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario 4: small_operand_zero
        // Smaller operand is zero (exponent=0, mantissa=0)
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd5, 52'd100);  // normalized, larger
            opb = make_double(1'b0, 11'd0, 52'd0);    // zero
            apply_stimulus(opa, opb, 3'd0);
            // Expected: small_is_denorm=0? Actually zero has exponent=0, but is it considered denorm?
            // Specification: denorm detection checks zero exponent field. Zero has exponent=0.
            // But small_is_nonzero should be 0 because exponent=0 and mantissa=0.
            // Let's assume small_is_denorm might be 1 for zero? Typically zero is not denormal.
            // The spec says: "detects whether the operands with smaller and larger exponents are denormalized (i.e., have a zero exponent field)"
            // Zero has zero exponent field, so it might be flagged as denorm? But usually zero is separate.
            // We'll check based on typical implementation: denorm = (exponent==0 && mantissa!=0).
            // So zero: exponent=0, mantissa=0 -> not denorm.
            // Expected: small_is_denorm=0, large_is_denorm=0, large_norm_small_denorm=0, small_is_nonzero=0
            check_denorm_flags("small_operand_zero", 1'b0, 1'b0, 1'b0, 1'b0);
        end

        // ------------------------------------------------------------
        // Scenario 5: small_operand_nonzero_by_exponent
        // Smaller operand has exponent > 0 (normalized), so it's nonzero
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd10, 52'd0);  // larger exponent
            opb = make_double(1'b0, 11'd5, 52'd0);   // smaller exponent, but >0
            apply_stimulus(opa, opb, 3'd0);
            // Expected: small_is_denorm=0, large_is_denorm=0, large_norm_small_denorm=0, small_is_nonzero=1
            check_denorm_flags("small_operand_nonzero_by_exponent", 1'b0, 1'b0, 1'b0, 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario 6: small_operand_nonzero_by_mantissa
        // Smaller operand has exponent=0 but mantissa != 0 (denormal), so it's nonzero
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd5, 52'd0);   // normalized, larger exponent
            opb = make_double(1'b0, 11'd0, 52'd10);  // denormal, smaller exponent, nonzero mantissa
            apply_stimulus(opa, opb, 3'd0);
            // Expected: small_is_denorm=1, large_is_denorm=0, large_norm_small_denorm=1, small_is_nonzero=1
            check_denorm_flags("small_operand_nonzero_by_mantissa", 1'b1, 1'b0, 1'b1, 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario 7: large_norm_small_denorm flag specifically
        // Already covered in scenario 1 and 6, but let's do a explicit check
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd2, 52'd0);   // normalized, larger
            opb = make_double(1'b0, 11'd0, 52'd5);   // denormal, smaller
            apply_stimulus(opa, opb, 3'd0);
            check_denorm_flags("large_norm_small_denorm_explicit", 1'b1, 1'b0, 1'b1, 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario 8: Both denormal, but one is zero? Actually zero is not denorm.
        // Let's test: larger is denormal, smaller is zero
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd0, 52'd5);   // denormal, larger
            opb = make_double(1'b0, 11'd0, 52'd0);   // zero, smaller
            apply_stimulus(opa, opb, 3'd0);
            // Expected: small_is_denorm=0 (zero), large_is_denorm=1, large_norm_small_denorm=0, small_is_nonzero=0
            check_denorm_flags("larger_denorm_smaller_zero", 1'b0, 1'b1, 1'b0, 1'b0);
        end

        // ------------------------------------------------------------
        // Scenario 9: Both operands have same exponent, both normalized
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd3, 52'd100);
            opb = make_double(1'b0, 11'd3, 52'd50);
            apply_stimulus(opa, opb, 3'd0);
            // opa > opb in mantissa, so opa is larger, opb is smaller
            check_denorm_flags("same_exponent_normalized", 1'b0, 1'b0, 1'b0, 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario 10: Both operands have same exponent, both denormal
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd0, 52'd200);
            opb = make_double(1'b0, 11'd0, 52'd100);
            apply_stimulus(opa, opb, 3'd0);
            // opa > opb, so opa larger, opb smaller. Both denormal.
            check_denorm_flags("same_exponent_denormal", 1'b1, 1'b1, 1'b0, 1'b1);
        end

        // ------------------------------------------------------------
        // Scenario 11: small_operand_nonzero when exponent=0 and mantissa=0 (zero)
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd5, 52'd0);
            opb = make_double(1'b0, 11'd0, 52'd0);
            apply_stimulus(opa, opb, 3'd0);
            check_denorm_flags("small_zero_nonzero_check", 1'b0, 1'b0, 1'b0, 1'b0);
        end

        // ------------------------------------------------------------
        // Scenario 12: Swapped operands to test sign and detection when opb > opa
        // ------------------------------------------------------------
        begin
            opa = make_double(1'b0, 11'd0, 52'd1);   // denormal, smaller
            opb = make_double(1'b0, 11'd5, 52'd0);   // normalized, larger
            apply_stimulus(opa, opb, 3'd0);
            // Now opb is larger, opa is smaller
            // Expected: small_is_denorm=1 (opa), large_is_denorm=0 (opb), large_norm_small_denorm=1, small_is_nonzero=1
            check_denorm_flags("swapped_operands", 1'b1, 1'b0, 1'b1, 1'b1);
        end

        // All tests passed
        $display("PASS: [REQ_DENORMAL_DETECTION]");
        $finish;
    end

endmodule
