module tb_REQ_FINAL_RESULT_COMPOSITION;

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

    // Helper function to build a 64-bit IEEE 754 double from components
    function [63:0] make_double;
        input        s;
        input [10:0] e;
        input [51:0] m;
        begin
            make_double = {s, e, m};
        end
    endfunction

    // Helper function to extract sign
    function get_sign;
        input [63:0] val;
        begin
            get_sign = val[63];
        end
    endfunction

    // Helper function to extract exponent
    function [10:0] get_exp;
        input [63:0] val;
        begin
            get_exp = val[62:52];
        end
    endfunction

    // Helper function to extract mantissa
    function [51:0] get_man;
        input [63:0] val;
        begin
            get_man = val[51:0];
        end
    endfunction

    // Task to apply reset
    task apply_reset;
        begin
            rst <= 1;
            enable <= 0;
            opa <= 64'd0;
            opb <= 64'd0;
            fpu_op <= 3'd0;
            @(posedge clk);
            @(posedge clk);
            rst <= 0;
            @(posedge clk);
        end
    endtask

    // Task to run a single operation and check results
    task run_test;
        input [63:0] a;
        input [63:0] b;
        input [2:0]  op;
        input        exp_sign;
        input [55:0] exp_diff_2;
        input [10:0] exp_exponent_2;
        begin
            // Drive inputs
            opa <= a;
            opb <= b;
            fpu_op <= op;
            enable <= 1;
            @(posedge clk);
            enable <= 0;
            @(posedge clk);
            // Wait for result to propagate (one more cycle for registered outputs)
            @(posedge clk);

            // Check sign
            if (sign !== exp_sign) begin
                $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Sign mismatch. Expected %b, got %b", exp_sign, sign);
            end

            // Check diff_2
            if (diff_2 !== exp_diff_2) begin
                $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] diff_2 mismatch. Expected %h, got %h", exp_diff_2, diff_2);
            end

            // Check exponent_2
            if (exponent_2 !== exp_exponent_2) begin
                $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] exponent_2 mismatch. Expected %h, got %h", exp_exponent_2, exponent_2);
            end
        end
    endtask

    // =========================================================================
    // Test scenarios
    // =========================================================================
    initial begin
        clk = 0;
        apply_reset();

        // ---------------------------------------------------------------
        // Scenario 1: normal_output
        // Two normalized numbers, result is normalized.
        // opa = 1.5 (3ff8_0000_0000_0000), opb = 1.0 (3ff0_0000_0000_0000)
        // Expected: sign=0, exponent_2 = exponent of result (0x3FE for 0.5)
        // diff_2 = normalized mantissa with leading zero: {1'b0, 1'b1, 51'b0} shifted?
        // Actually 1.5 - 1.0 = 0.5 = 3FE0_0000_0000_0000
        // Mantissa of 0.5 is 1.0 * 2^-1, exponent = 3FE, mantissa = all zeros (implicit 1)
        // diff_2 should be {1'b0, 1'b1, 51'b0} = 56'h08_0000_0000_0000
        // exponent_2 = 11'h3FE
        // ---------------------------------------------------------------
        run_test(
            .a(64'h3FF8000000000000), // 1.5
            .b(64'h3FF0000000000000), // 1.0
            .op(3'b000),              // fpu_op (don't care for subtraction)
            .exp_sign(1'b0),
            .exp_diff_2(56'h0800000000000000),
            .exp_exponent_2(11'h3FE)
        );

        // ---------------------------------------------------------------
        // Scenario 2: normalized_input_denormal_output
        // Result is too small to be represented as normalized, becomes denormal.
        // Smallest normalized double: 0010_0000_0000_0000 (2^-1022)
        // Subtract something to get below that.
        // opa = smallest normalized: 0010000000000000
        // opb = slightly larger? Actually we need result < min_normal.
        // Let's use opa = 1.0 * 2^-1022, opb = 0.75 * 2^-1022 => result = 0.25 * 2^-1022 (denormal)
        // 1.0 * 2^-1022 = 0x0010000000000000
        // 0.75 * 2^-1022 = 0x000C000000000000 (mantissa 0xC0000...)
        // Result: 0.25 * 2^-1022 = 0x0004000000000000
        // Expected: sign=0, exponent_2=0 (denormal), diff_2 = {1'b0, mantissa shifted?}
        // The spec says: "If the input was normalized but the output exponent is zero,
        // the result is shifted right by one to produce a denormalized output."
        // So diff_2 should have a leading zero, then the denormalized mantissa.
        // For 0.25 * 2^-1022, mantissa = 0.25 = 0x4000000000000 (52 bits)
        // diff_2 = {1'b0, 1'b0, 51'b?} Actually denorm mantissa is 0.01 binary = 0x4000000000000
        // With leading zero: 56'h0400000000000000
        // ---------------------------------------------------------------
        run_test(
            .a(64'h0010000000000000), // 1.0 * 2^-1022
            .b(64'h000C000000000000), // 0.75 * 2^-1022
            .op(3'b000),
            .exp_sign(1'b0),
            .exp_diff_2(56'h0400000000000000),
            .exp_exponent_2(11'h000)
        );

        // ---------------------------------------------------------------
        // Scenario 3: shift_equals_55_output
        // When shift amount equals 55, exponent_2 is set to zero.
        // This happens when the difference is zero or very small?
        // We need to create a case where diffshift == 55.
        // If opa == opb, diff = 0, normalization shift could be 55 (or more).
        // Let's test opa = opb.
        // Expected: sign=0, diff_2 = 0, exponent_2 = 0.
        // ---------------------------------------------------------------
        run_test(
            .a(64'h3FF0000000000000), // 1.0
            .b(64'h3FF0000000000000), // 1.0
            .op(3'b000),
            .exp_sign(1'b0),
            .exp_diff_2(56'h0000000000000000),
            .exp_exponent_2(11'h000)
        );

        // Another case: very close numbers causing large cancellation.
        // opa = 1.000...001, opb = 1.000...000
        // Difference is 1 ULP, which after alignment might need shift of 55?
        // Let's use opa = 1.0 + 1 ULP (3FF0000000000001), opb = 1.0 (3FF0000000000000)
        // Difference = 2^-52 * 2^0 = 2^-52. Normalized: exponent = 3FF - 52 = 3CB? Actually 2^-52 exponent is 3CB.
        // Not shift 55.
        // To get shift 55, we need diff to be 0 or have leading zeros count = 55.
        // diff is 56 bits? Actually diff is 56 bits wide? The spec says diff_2 is 55:0.
        // If diff is all zeros, shift amount could be 55 (or more, but capped?).
        // We'll rely on equal operands for shift=55 case.
        // Also test with different signs? Subtraction of same magnitude opposite signs?
        // opa = 1.0, opb = -1.0 => 1.0 - (-1.0) = 2.0. Not shift 55.
        // So equal operands is the straightforward case.

        // ---------------------------------------------------------------
        // Scenario 4: shift_not_55_output
        // Normal case where shift amount is not 55, exponent_2 takes adjusted value.
        // Already covered in Scenario 1 (shift < 55).
        // Let's do another: opa = 2.0 (4000000000000000), opb = 1.0 (3FF0000000000000)
        // Result = 1.0 (3FF0000000000000)
        // Expected: sign=0, exponent_2 = 3FF, diff_2 = {1'b0, 1'b1, 51'b0} = 56'h0800000000000000
        // ---------------------------------------------------------------
        run_test(
            .a(64'h4000000000000000), // 2.0
            .b(64'h3FF0000000000000), // 1.0
            .op(3'b000),
            .exp_sign(1'b0),
            .exp_diff_2(56'h0800000000000000),
            .exp_exponent_2(11'h3FF)
        );

        // Additional edge: negative result
        // opa = 1.0, opb = 2.0 => -1.0
        // Expected: sign=1, exponent_2 = 3FF, diff_2 = 56'h0800000000000000
        run_test(
            .a(64'h3FF0000000000000), // 1.0
            .b(64'h4000000000000000), // 2.0
            .op(3'b000),
            .exp_sign(1'b1),
            .exp_diff_2(56'h0800000000000000),
            .exp_exponent_2(11'h3FF)
        );

        // Test with denormal inputs
        // opa = denormal (0x0008000000000000), opb = 0.0
        // Result = denormal value
        // Expected: sign=0, exponent_2=0, diff_2 = {1'b0, mantissa}
        // 0x0008000000000000 has exponent 0, mantissa 0x8000000000000
        // diff_2 = {1'b0, 1'b1, 51'b0}? Actually mantissa is 0x8000000000000 (bit 51 is 1)
        // So diff_2 = 56'h0800000000000000
        run_test(
            .a(64'h0008000000000000),
            .b(64'h0000000000000000),
            .op(3'b000),
            .exp_sign(1'b0),
            .exp_diff_2(56'h0800000000000000),
            .exp_exponent_2(11'h000)
        );

        // Test subtraction resulting in zero
        // opa = opb = 0.0
        run_test(
            .a(64'h0000000000000000),
            .b(64'h0000000000000000),
            .op(3'b000),
            .exp_sign(1'b0),
            .exp_diff_2(56'h0000000000000000),
            .exp_exponent_2(11'h000)
        );

        $display("PASS: [REQ_FINAL_RESULT_COMPOSITION]");
        $finish;
    end

endmodule
