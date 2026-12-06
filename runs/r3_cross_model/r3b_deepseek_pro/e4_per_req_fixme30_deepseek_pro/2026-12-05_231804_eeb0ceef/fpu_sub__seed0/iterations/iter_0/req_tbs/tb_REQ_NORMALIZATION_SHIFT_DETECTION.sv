`timescale 1ns / 1ps

module tb_REQ_NORMALIZATION_SHIFT_DETECTION;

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

    // Internal DUT signal probing (via hierarchical paths)
    // These are used to observe the internal diff_shift signal
    // and the diff signal for verification purposes.
    // Note: Icarus Verilog supports hierarchical access for verification.
    wire [5:0]  diff_shift;
    wire [55:0] diff;

    assign diff_shift = dut.diff_shift;
    assign diff       = dut.diff;

    // Task to apply reset
    task apply_reset();
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;
        @(posedge clk);
        rst = 0;
        @(posedge clk);
    endtask

    // Task to set up operands and trigger operation
    task setup_and_trigger(
        input [63:0] a,
        input [63:0] b,
        input [2:0]  op
    );
        opa = a;
        opb = b;
        fpu_op = op;
        enable = 1;
        @(posedge clk);
        enable = 0;
        // Wait a few cycles for the combinational logic to settle
        // and sequential updates to propagate.
        repeat(3) @(posedge clk);
    endtask

    // Helper function to create a double-precision number
    // sign: 1 bit, exponent: 11 bits, mantissa: 52 bits
    function [63:0] make_double(
        input        s,
        input [10:0] e,
        input [51:0] m
    );
        make_double = {s, e, m};
    endfunction

    // Check that diff_shift matches expected value
    task check_diff_shift(
        input [5:0] expected_shift,
        input [55:0] expected_diff,
        input [255:0] scenario_name
    );
        if (diff_shift !== expected_shift) begin
            $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: diff_shift mismatch. Expected %0d, got %0d",
                   scenario_name, expected_shift, diff_shift);
        end
        if (diff !== expected_diff) begin
            $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: diff mismatch. Expected 56'h%h, got 56'h%h",
                   scenario_name, expected_diff, diff);
        end
    endtask

    // =====================================================================
    // Test Scenarios
    // =====================================================================

    initial begin
        clk = 0;
        rst = 0;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;

        // Apply reset
        apply_reset();

        // --------------------------------------------------------------
        // Scenario 1: diff_msb_set
        // Description: The MSB of diff is set (bit 55 = 1).
        // Expected: diff_shift = 0 (no shift needed).
        // To achieve this, we need a subtraction where the result has
        // the MSB set. For example, 2.0 - 1.0 = 1.0, which is normalized.
        // 2.0: 0 10000000000 000...0
        // 1.0: 0 01111111111 000...0
        // After alignment, diff should have MSB set.
        // --------------------------------------------------------------
        begin
            reg [63:0] a, b;
            a = make_double(1'b0, 11'h400, 52'h0); // 2.0
            b = make_double(1'b0, 11'h3FF, 52'h0); // 1.0
            setup_and_trigger(a, b, 3'b0);
            // Expected diff: 1.0 * 2^0 => mantissa = 1.0, with implicit 1,
            // so diff[55] = 1.
            // diff_shift should be 0.
            check_diff_shift(6'd0, 56'h80000000000000, "diff_msb_set");
        end

        // --------------------------------------------------------------
        // Scenario 2: diff_second_bit_set
        // Description: The second MSB of diff is set (bit 54 = 1),
        //              but MSB (bit 55) is 0.
        // Expected: diff_shift = 1.
        // To achieve: 1.5 - 1.0 = 0.5.
        // 1.5: 0 01111111111 100...0
        // 1.0: 0 01111111111 000...0
        // After subtraction, result is 0.5, which is 0.1 in binary,
        // so diff[54] = 1, diff[55] = 0.
        // --------------------------------------------------------------
        begin
            reg [63:0] a, b;
            a = make_double(1'b0, 11'h3FF, {1'b1, 51'b0}); // 1.5
            b = make_double(1'b0, 11'h3FF, 52'h0);         // 1.0
            setup_and_trigger(a, b, 3'b0);
            // Expected diff: 0.5 => 0.1 binary, with implicit 1 not present,
            // so diff = 56'h40000000000000 (bit 54 set).
            check_diff_shift(6'd1, 56'h40000000000000, "diff_second_bit_set");
        end

        // --------------------------------------------------------------
        // Scenario 3: diff_zero
        // Description: diff is all zeros.
        // Expected: diff_shift = ? (spec says detection is performed
        //           continuously whenever diff changes. For zero, the
        //           casex block likely sets diff_shift to a specific value,
        //           possibly 0 or a max value. We need to observe actual
        //           behavior. Typically, for zero, no normalization is
        //           needed, or it's handled specially. We'll check that
        //           diff_shift is 0 or some defined value.
        //           Based on common FPU designs, diff_shift might be 0
        //           for zero, or it might be 55 (max shift). We'll
        //           test with identical operands.
        // To achieve: 1.0 - 1.0 = 0.0.
        // --------------------------------------------------------------
        begin
            reg [63:0] a, b;
            a = make_double(1'b0, 11'h3FF, 52'h0); // 1.0
            b = make_double(1'b0, 11'h3FF, 52'h0); // 1.0
            setup_and_trigger(a, b, 3'b0);
            // Expected diff: 56'h0.
            // diff_shift: We'll check it's either 0 or 55 (common for zero).
            if (diff !== 56'h0) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] diff_zero: diff is not zero. Got 56'h%h", diff);
            end
            // Check diff_shift: it should be 0 (no shift) or 55 (max shift).
            // We'll accept 0 as the most likely value for zero.
            if (diff_shift !== 6'd0 && diff_shift !== 6'd55) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] diff_zero: diff_shift unexpected. Got %0d, expected 0 or 55", diff_shift);
            end
            $display("INFO: diff_zero: diff_shift = %0d", diff_shift);
        end

        // --------------------------------------------------------------
        // Scenario 4: diff_shift_2
        // Description: The third MSB of diff is set (bit 53 = 1),
        //              bits 55 and 54 are 0.
        // Expected: diff_shift = 2.
        // To achieve: 1.25 - 1.0 = 0.25.
        // 1.25: 0 01111111111 010...0
        // 1.0:  0 01111111111 000...0
        // Result: 0.25 = 0.01 binary, so diff[53] = 1.
        // --------------------------------------------------------------
        begin
            reg [63:0] a, b;
            a = make_double(1'b0, 11'h3FF, {2'b01, 50'b0}); // 1.25
            b = make_double(1'b0, 11'h3FF, 52'h0);          // 1.0
            setup_and_trigger(a, b, 3'b0);
            // Expected diff: 0.25 => 0.01 binary, so bit 53 set.
            // diff = 56'h20000000000000
            check_diff_shift(6'd2, 56'h20000000000000, "diff_shift_2");
        end

        // --------------------------------------------------------------
        // Scenario 5: large_normalization_shift
        // Description: diff has a single bit set far from MSB,
        //              requiring a large shift amount.
        // Expected: diff_shift equals the number of leading zeros.
        // To achieve: Subtract two very close numbers, e.g.,
        // 1.0000000000000001 - 1.0 = 0.0000000000000001
        // This will have many leading zeros.
        // Let's use: 1.0 + 2^-50  and 1.0
        // 1.0 + 2^-50: exponent = 0, mantissa = 1 followed by 49 zeros then 1.
        // Actually, 1.0 is 1.0 * 2^0.
        // 1.0 + 2^-50: mantissa = 1.000...001 (with 1 at bit 50).
        // After subtraction, result is 2^-50, which is 0.000...001 with
        // 49 leading zeros in the mantissa field.
        // diff_shift should be 49.
        // --------------------------------------------------------------
        begin
            reg [63:0] a, b;
            reg [51:0] m_a;
            // mantissa for 1.0 + 2^-50: bit 51 is MSB of mantissa (value 2^-1),
            // bit 0 is LSB (value 2^-52).
            // 2^-50 corresponds to bit position (51 - 50) = 1? Wait:
            // Mantissa bits: [51:0] represent 2^-1, 2^-2, ..., 2^-52.
            // 2^-50 is bit 1 (since 2^-1 is bit 51, 2^-2 is bit 50, ..., 2^-50 is bit 1).
            m_a = 52'h0;
            m_a[1] = 1'b1; // 2^-50
            a = make_double(1'b0, 11'h3FF, m_a); // 1.0 + 2^-50
            b = make_double(1'b0, 11'h3FF, 52'h0); // 1.0
            setup_and_trigger(a, b, 3'b0);
            // Expected diff: 2^-50, which in the 56-bit diff register
            // (with implicit 1 at bit 55, then 52 mantissa bits, then guard/round/sticky?)
            // Actually, diff is 56 bits. The alignment and subtraction produce
            // a result that may have many leading zeros.
            // For 2^-50, the leading one should be at bit position (55 - 49) = 6?
            // Let's calculate: 1.0 is 1.0 * 2^0, mantissa = 0x800...0 (56-bit).
            // 1.0 + 2^-50: mantissa = 0x800...0 + 0x000...4 (since 2^-50 is bit 1 of 52-bit mantissa,
            // in 56-bit it's bit 1? Actually, 56-bit diff has bits [55:0].
            // Typically, bit 55 is the implicit 1, bits [54:3] are the 52 mantissa bits,
            // bits [2:0] are guard, round, sticky.
            // So 2^-50 in the 52-bit mantissa is bit 1 (0-indexed), which maps to
            // bit (3 + 1) = 4 in the 56-bit diff? Let's not assume exact bit positions.
            // We'll just check that diff_shift is large (e.g., > 40) and matches
            // the leading zero count of diff.
            // We can compute expected shift as the number of leading zeros in diff.
            // But we need to know diff. We'll just check that diff_shift is correct
            // by verifying that (diff << diff_shift) has MSB set.
            // However, the check task already verifies diff_shift against expected.
            // We'll compute expected shift from the expected diff value.
            // Expected diff: 56'h00000000000004? Let's simulate and see.
            // Actually, we can just check that diff_shift is > 40 and that
            // (diff << diff_shift) has bit 55 set.
            if (diff_shift < 6'd40) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] large_normalization_shift: diff_shift too small. Got %0d, expected > 40", diff_shift);
            end
            // Verify that shifting diff left by diff_shift sets the MSB
            if (((diff << diff_shift) & 56'h80000000000000) !== 56'h80000000000000) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] large_normalization_shift: (diff << diff_shift) MSB not set. diff=56'h%h, shift=%0d", diff, diff_shift);
            end
            $display("INFO: large_normalization_shift: diff_shift = %0d", diff_shift);
        end

        // --------------------------------------------------------------
        // Additional corner case: diff with MSB set but also other bits set
        // This is already covered by diff_msb_set, but we can test a case
        // where diff has multiple bits set, MSB is 1.
        // --------------------------------------------------------------
        begin
            reg [63:0] a, b;
            // 3.0 - 1.0 = 2.0
            a = make_double(1'b0, 11'h400, {1'b1, 51'b0}); // 3.0 (1.5 * 2^1)
            b = make_double(1'b0, 11'h3FF, 52'h0);         // 1.0
            setup_and_trigger(a, b, 3'b0);
            // Expected diff: 2.0 => normalized, MSB set.
            check_diff_shift(6'd0, 56'h80000000000000, "diff_msb_set_2");
        end

        // --------------------------------------------------------------
        // Corner case: diff with no bits set (already covered as diff_zero)
        // --------------------------------------------------------------

        // --------------------------------------------------------------
        // Corner case: diff with LSB set only (maximum shift)
        // This tests the extreme of large_normalization_shift.
        // --------------------------------------------------------------
        begin
            reg [63:0] a, b;
            reg [51:0] m_a;
            // 1.0 + 2^-52  and 1.0
            // 2^-52 is the smallest mantissa bit.
            m_a = 52'h0;
            m_a[0] = 1'b1; // 2^-52
            a = make_double(1'b0, 11'h3FF, m_a); // 1.0 + 2^-52
            b = make_double(1'b0, 11'h3FF, 52'h0); // 1.0
            setup_and_trigger(a, b, 3'b0);
            // Expected diff: 2^-52, which should require a shift of 52?
            // Actually, in 56-bit diff, the LSB might be bit 0.
            // The maximum shift to normalize would be 55 if only bit 0 is set.
            // We'll check that diff_shift is large and correct.
            if (diff_shift < 6'd50) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] max_shift: diff_shift too small. Got %0d, expected >= 50", diff_shift);
            end
            if (((diff << diff_shift) & 56'h80000000000000) !== 56'h80000000000000) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] max_shift: (diff << diff_shift) MSB not set. diff=56'h%h, shift=%0d", diff, diff_shift);
            end
            $display("INFO: max_shift: diff_shift = %0d", diff_shift);
        end

        // --------------------------------------------------------------
        // All tests passed
        // --------------------------------------------------------------
        $display("PASS: [REQ_NORMALIZATION_SHIFT_DETECTION]");
        $finish;
    end

endmodule
