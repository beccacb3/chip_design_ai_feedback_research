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

    // Internal DUT signal probing via hierarchical paths
    wire [5:0]  diff_shift;
    wire [55:0] diff;

    assign diff_shift = dut.diff_shift;
    assign diff       = dut.diff;

    // Task to apply reset and wait for initialization
    task apply_reset();
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;
        repeat(3) @(posedge clk);
        rst = 0;
        repeat(2) @(posedge clk);
    endtask

    // Task to set up operands, trigger operation, and wait for completion
    task setup_and_trigger(
        input [63:0] a,
        input [63:0] b,
        input [2:0]  op
    );
        // Apply inputs away from clock edge
        @(negedge clk);
        opa = a;
        opb = b;
        fpu_op = op;
        enable = 1;
        @(posedge clk);
        enable = 0;
        // Wait sufficient cycles for the DUT pipeline to produce valid diff_shift
        // The DUT registers inputs, computes diff, then determines diff_shift
        // Allow multiple cycles for all sequential stages to settle
        repeat(5) @(posedge clk);
    endtask

    // Helper function to create a double-precision number
    function [63:0] make_double(
        input        s,
        input [10:0] e,
        input [51:0] m
    );
        make_double = {s, e, m};
    endfunction

    // Function to count leading zeros in a 56-bit value
    function [5:0] count_leading_zeros(input [55:0] val);
        integer i;
        count_leading_zeros = 6'd0;
        for (i = 55; i >= 0; i = i - 1) begin
            if (val[i] == 1'b1) begin
                count_leading_zeros = 6'd55 - i[5:0];
                return;
            end
        end
        // If all bits are zero, return 56 (or 0 depending on convention)
        count_leading_zeros = 6'd56;
    endfunction

    // Check that diff_shift matches the actual leading zero count of diff
    task check_diff_shift_auto(
        input [255:0] scenario_name
    );
        reg [5:0] expected_shift;
        reg [55:0] shifted_diff;
        reg [55:0] shifted_diff_tmp;

        // Compute expected shift from diff
        expected_shift = count_leading_zeros(diff);

        // For all-zero diff, the DUT may set diff_shift to 0 or 55
        // We accept either as valid behavior
        if (diff == 56'h0) begin
            if (diff_shift !== 6'd0 && diff_shift !== 6'd55) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: diff is zero, diff_shift unexpected. Got %0d, expected 0 or 55",
                       scenario_name, diff_shift);
            end
        end else begin
            if (diff_shift !== expected_shift) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: diff_shift mismatch. Expected %0d (leading zeros), got %0d. diff=56'h%h",
                       scenario_name, expected_shift, diff_shift, diff);
            end
        end

        // Verify that shifting diff left by diff_shift sets the MSB (if diff is non-zero)
        if (diff != 56'h0) begin
            shifted_diff_tmp = diff;
            shifted_diff = shifted_diff_tmp << diff_shift;
            if ((shifted_diff & 56'h80000000000000) !== 56'h80000000000000) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] %s: (diff << diff_shift) MSB not set. diff=56'h%h, shift=%0d, shifted=56'h%h",
                       scenario_name, diff, diff_shift, shifted_diff);
            end
        end
    endtask

    // Check that diff_shift matches an explicit expected value
    task check_diff_shift_exact(
        input [5:0]   expected_shift,
        input [55:0]  expected_diff,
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
        // 2.0 - 1.0 = 1.0, normalized result has MSB set.
        // --------------------------------------------------------------
        begin
            reg [63:0] a, b;
            a = make_double(1'b0, 11'h400, 52'h0); // 2.0
            b = make_double(1'b0, 11'h3FF, 52'h0); // 1.0
            setup_and_trigger(a, b, 3'b0);
            check_diff_shift_exact(6'd0, 56'h80000000000000, "diff_msb_set");
        end

        // --------------------------------------------------------------
        // Scenario 2: diff_second_bit_set
        // Description: The second MSB of diff is set (bit 54 = 1),
        //              but MSB (bit 55) is 0.
        // Expected: diff_shift = 1.
        // 1.5 - 1.0 = 0.5, binary 0.1, so bit 54 set.
        // --------------------------------------------------------------
        begin
            reg [63:0] a, b;
            a = make_double(1'b0, 11'h3FF, {1'b1, 51'b0}); // 1.5
            b = make_double(1'b0, 11'h3FF, 52'h0);         // 1.0
            setup_and_trigger(a, b, 3'b0);
            check_diff_shift_exact(6'd1, 56'h40000000000000, "diff_second_bit_set");
        end

        // --------------------------------------------------------------
        // Scenario 3: diff_zero
        // Description: diff is all zeros.
        // Expected: diff_shift = 0 or 55 (both are valid for zero).
        // 1.0 - 1.0 = 0.0.
        // --------------------------------------------------------------
        begin
            reg [63:0] a, b;
            a = make_double(1'b0, 11'h3FF, 52'h0); // 1.0
            b = make_double(1'b0, 11'h3FF, 52'h0); // 1.0
            setup_and_trigger(a, b, 3'b0);
            if (diff !== 56'h0) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] diff_zero: diff is not zero. Got 56'h%h", diff);
            end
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
        // 1.25 - 1.0 = 0.25, binary 0.01, so bit 53 set.
        // --------------------------------------------------------------
        begin
            reg [63:0] a, b;
            a = make_double(1'b0, 11'h3FF, {2'b01, 50'b0}); // 1.25
            b = make_double(1'b0, 11'h3FF, 52'h0);          // 1.0
            setup_and_trigger(a, b, 3'b0);
            check_diff_shift_exact(6'd2, 56'h20000000000000, "diff_shift_2");
        end

        // --------------------------------------------------------------
        // Scenario 5: large_normalization_shift
        // Description: diff has a single bit set far from MSB,
        //              requiring a large shift amount.
        // 1.0 + 2^-50 minus 1.0 = 2^-50.
        // --------------------------------------------------------------
        begin
            reg [63:0] a, b;
            reg [51:0] m_a;
            m_a = 52'h0;
            m_a[1] = 1'b1; // 2^-50
            a = make_double(1'b0, 11'h3FF, m_a); // 1.0 + 2^-50
            b = make_double(1'b0, 11'h3FF, 52'h0); // 1.0
            setup_and_trigger(a, b, 3'b0);
            // Use auto-check: diff_shift must match leading zero count
            check_diff_shift_auto("large_normalization_shift");
            if (diff_shift < 6'd40) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] large_normalization_shift: diff_shift too small. Got %0d, expected > 40", diff_shift);
            end
            $display("INFO: large_normalization_shift: diff_shift = %0d", diff_shift);
        end

        // --------------------------------------------------------------
        // Scenario 6: max_shift (LSB only set)
        // Description: diff has only the LSB set, requiring maximum shift.
        // 1.0 + 2^-52 minus 1.0 = 2^-52.
        // --------------------------------------------------------------
        begin
            reg [63:0] a, b;
            reg [51:0] m_a;
            m_a = 52'h0;
            m_a[0] = 1'b1; // 2^-52
            a = make_double(1'b0, 11'h3FF, m_a); // 1.0 + 2^-52
            b = make_double(1'b0, 11'h3FF, 52'h0); // 1.0
            setup_and_trigger(a, b, 3'b0);
            check_diff_shift_auto("max_shift");
            if (diff_shift < 6'd50) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] max_shift: diff_shift too small. Got %0d, expected >= 50", diff_shift);
            end
            $display("INFO: max_shift: diff_shift = %0d", diff_shift);
        end

        // --------------------------------------------------------------
        // Scenario 7: diff_msb_set with multiple bits set
        // 3.0 - 1.0 = 2.0, normalized, MSB set.
        // --------------------------------------------------------------
        begin
            reg [63:0] a, b;
            a = make_double(1'b0, 11'h400, {1'b1, 51'b0}); // 3.0
            b = make_double(1'b0, 11'h3FF, 52'h0);         // 1.0
            setup_and_trigger(a, b, 3'b0);
            check_diff_shift_exact(6'd0, 56'h80000000000000, "diff_msb_set_2");
        end

        // --------------------------------------------------------------
        // Scenario 8: diff with leading zero count = 3
        // 1.125 - 1.0 = 0.125, binary 0.001, bit 52 set.
        // --------------------------------------------------------------
        begin
            reg [63:0] a, b;
            a = make_double(1'b0, 11'h3FF, {3'b001, 49'b0}); // 1.125
            b = make_double(1'b0, 11'h3FF, 52'h0);           // 1.0
            setup_and_trigger(a, b, 3'b0);
            check_diff_shift_exact(6'd3, 56'h10000000000000, "diff_shift_3");
        end

        // --------------------------------------------------------------
        // Scenario 9: diff with leading zero count = 4
        // 1.0625 - 1.0 = 0.0625, binary 0.0001, bit 51 set.
        // --------------------------------------------------------------
        begin
            reg [63:0] a, b;
            a = make_double(1'b0, 11'h3FF, {4'b0001, 48'b0}); // 1.0625
            b = make_double(1'b0, 11'h3FF, 52'h0);            // 1.0
            setup_and_trigger(a, b, 3'b0);
            check_diff_shift_exact(6'd4, 56'h08000000000000, "diff_shift_4");
        end

        // --------------------------------------------------------------
        // Scenario 10: diff with leading zero count = 5
        // 1.03125 - 1.0 = 0.03125, binary 0.00001, bit 50 set.
        // --------------------------------------------------------------
        begin
            reg [63:0] a, b;
            a = make_double(1'b0, 11'h3FF, {5'b00001, 47'b0}); // 1.03125
            b = make_double(1'b0, 11'h3FF, 52'h0);             // 1.0
            setup_and_trigger(a, b, 3'b0);
            check_diff_shift_exact(6'd5, 56'h04000000000000, "diff_shift_5");
        end

        // --------------------------------------------------------------
        // Scenario 11: Subtraction where opb > opa (negative result)
        // 1.0 - 2.0 = -1.0, normalized, MSB set.
        // --------------------------------------------------------------
        begin
            reg [63:0] a, b;
            a = make_double(1'b0, 11'h3FF, 52'h0); // 1.0
            b = make_double(1'b0, 11'h400, 52'h0); // 2.0
            setup_and_trigger(a, b, 3'b0);
            check_diff_shift_exact(6'd0, 56'h80000000000000, "diff_msb_set_negative_result");
        end

        // --------------------------------------------------------------
        // Scenario 12: Denormalized operands
        // Use very small numbers to test denormalized handling.
        // Denormalized: exponent = 0, mantissa != 0.
        // 2^-1022 * 0.5 minus 2^-1022 * 0.25 = 2^-1022 * 0.25
        // --------------------------------------------------------------
        begin
            reg [63:0] a, b;
            a = make_double(1'b0, 11'h000, {2'b10, 50'b0});  // denorm: 0.5 * 2^-1022
            b = make_double(1'b0, 11'h000, {2'b01, 50'b0});  // denorm: 0.25 * 2^-1022
            setup_and_trigger(a, b, 3'b0);
            // Result should be 0.25 * 2^-1022, normalized? Or denorm?
            // Just check that diff_shift is valid (auto-check)
            check_diff_shift_auto("denormalized_subtraction");
            $display("INFO: denormalized_subtraction: diff_shift = %0d, diff=56'h%h", diff_shift, diff);
        end

        // --------------------------------------------------------------
        // Scenario 13: Same exponent, different mantissas, result needs shift
        // 1.5 - 1.25 = 0.25, shift = 2
        // --------------------------------------------------------------
        begin
            reg [63:0] a, b;
            a = make_double(1'b0, 11'h3FF, {1'b1, 51'b0});   // 1.5
            b = make_double(1'b0, 11'h3FF, {2'b01, 50'b0});  // 1.25
            setup_and_trigger(a, b, 3'b0);
            check_diff_shift_exact(6'd2, 56'h20000000000000, "same_exp_diff_shift_2");
        end

        // --------------------------------------------------------------
        // Scenario 14: Large exponent difference
        // 2^10 - 1.0 = large number, result should have MSB set.
        // --------------------------------------------------------------
        begin
            reg [63:0] a, b;
            a = make_double(1'b0, 11'h409, 52'h0); // 2^10 = 1024.0
            b = make_double(1'b0, 11'h3FF, 52'h0); // 1.0
            setup_and_trigger(a, b, 3'b0);
            // Result is 1023.0, which is normalized, MSB set
            check_diff_shift_auto("large_exponent_diff");
            if (diff_shift !== 6'd0) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] large_exponent_diff: expected diff_shift=0, got %0d", diff_shift);
            end
            $display("INFO: large_exponent_diff: diff_shift = %0d", diff_shift);
        end

        // --------------------------------------------------------------
        // Scenario 15: Very close numbers with many leading zeros
        // 1.0 + 2^-20 minus 1.0 = 2^-20, shift should be 20.
        // --------------------------------------------------------------
        begin
            reg [63:0] a, b;
            reg [51:0] m_a;
            m_a = 52'h0;
            m_a[31] = 1'b1; // 2^-20 (bit 31 in mantissa: 51-20=31)
            a = make_double(1'b0, 11'h3FF, m_a); // 1.0 + 2^-20
            b = make_double(1'b0, 11'h3FF, 52'h0); // 1.0
            setup_and_trigger(a, b, 3'b0);
            check_diff_shift_auto("shift_20");
            $display("INFO: shift_20: diff_shift = %0d", diff_shift);
        end

        // --------------------------------------------------------------
        // All tests passed
        // --------------------------------------------------------------
        $display("PASS: [REQ_NORMALIZATION_SHIFT_DETECTION]");
        $finish;
    end

endmodule
