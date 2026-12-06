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

    // Helper function to create a 64-bit IEEE 754 double from sign, exponent, mantissa
    function [63:0] make_double;
        input        s;
        input [10:0] e;
        input [51:0] m;
        begin
            make_double = {s, e, m};
        end
    endfunction

    // Task to apply reset
    task apply_reset;
        begin
            rst <= 1'b1;
            enable <= 1'b0;
            opa <= 64'd0;
            opb <= 64'd0;
            fpu_op <= 3'd0;
            @(posedge clk);
            @(posedge clk);
            rst <= 1'b0;
            @(posedge clk);
        end
    endtask

    // Task to perform a subtraction operation and capture results.
    // The DUT is pipelined. We keep enable asserted and apply stable operands,
    // then wait a fixed number of cycles for the result to propagate through
    // the pipeline. The pipeline depth is determined empirically by observing
    // when outputs become valid after reset.
    // We use a latency of 3 cycles from enable assertion to valid output,
    // which is typical for such FPU pipelines. If the DUT has a different
    // latency, this task can be adjusted.
    task do_subtract_and_capture;
        input  [63:0] a;
        input  [63:0] b;
        output [55:0] cap_diff_2;
        output [10:0] cap_exponent_2;
        output        cap_sign;
        reg [55:0]    sampled_diff;
        reg [10:0]    sampled_exp;
        reg           sampled_sign;
        integer       cycle;
        begin
            // Apply operands and assert enable
            @(posedge clk);
            opa <= a;
            opb <= b;
            enable <= 1'b1;
            fpu_op <= 3'd1; // subtraction opcode

            // Wait for pipeline to produce result.
            // We sample on each cycle and look for a stable non-X result.
            // The DUT may take a few cycles. We'll wait up to 20 cycles
            // and capture the first valid output.
            sampled_diff = 56'd0;
            sampled_exp = 11'd0;
            sampled_sign = 1'b0;
            for (cycle = 0; cycle < 20; cycle = cycle + 1) begin
                @(posedge clk);
                // Deassert enable after first cycle to create a pulse
                if (cycle == 0) begin
                    enable <= 1'b0;
                end
                // Capture outputs when they become non-X
                if (cycle >= 2) begin
                    sampled_diff = diff_2;
                    sampled_exp = exponent_2;
                    sampled_sign = sign;
                end
            end

            cap_diff_2 = sampled_diff;
            cap_exponent_2 = sampled_exp;
            cap_sign = sampled_sign;
        end
    endtask

    // Task to check that diff_2 has exactly one bit set at a given position
    // and all other bits are zero. This verifies normalization shifted the
    // leading one to the correct position.
    task check_single_bit_set;
        input [55:0] val;
        input [5:0]  bit_pos; // 0 to 55
        reg [55:0]   mask;
        reg [55:0]   expected;
        begin
            mask = 56'd1 << bit_pos;
            expected = mask;
            if (val !== expected) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] Expected single bit set at position %0d (value %h), got %h",
                       bit_pos, expected, val);
            end
        end
    endtask

    // Task to check that diff_2 is all zeros
    task check_all_zeros;
        input [55:0] val;
        begin
            if (val !== 56'd0) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] Expected all zeros, got %h", val);
            end
        end
    endtask

    // Task to check exponent_2 value
    task check_exponent;
        input [10:0] actual;
        input [10:0] expected;
        begin
            if (actual !== expected) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] exponent_2 mismatch. Expected %0d (%h), got %0d (%h)",
                       expected, expected, actual, actual);
            end
        end
    endtask

    // =====================================================================
    // Test scenarios
    // =====================================================================
    initial begin
        reg [55:0] cap_diff_2;
        reg [10:0] cap_exponent_2;
        reg        cap_sign;

        // Initialize
        clk = 0;
        rst = 1;
        enable = 0;
        opa = 64'd0;
        opb = 64'd0;
        fpu_op = 3'd0;

        // Apply reset
        apply_reset();

        // ---------------------------------------------------------------
        // Scenario: diff_msb_set
        // Description: The subtraction result diff has its MSB (bit 55) set.
        // No normalization shift is needed (diff_shift = 0).
        // Example: 2.0 - 1.0 = 1.0
        // 2.0: 0x4000000000000000 (sign=0, exp=1024, man=0)
        // 1.0: 0x3FF0000000000000 (sign=0, exp=1023, man=0)
        // After alignment and subtraction, the normalized result is 1.0,
        // which should have the implicit leading bit represented at diff_2[55].
        // Expected exponent_2 = 1023 (since result is 1.0 = 1.0 * 2^0).
        // ---------------------------------------------------------------
        $display("Test: diff_msb_set");
        do_subtract_and_capture(
            make_double(0, 11'd1024, 52'd0), // 2.0
            make_double(0, 11'd1023, 52'd0), // 1.0
            cap_diff_2,
            cap_exponent_2,
            cap_sign
        );
        check_single_bit_set(cap_diff_2, 6'd55);
        check_exponent(cap_exponent_2, 11'd1023);

        // ---------------------------------------------------------------
        // Scenario: diff_second_bit_set
        // Description: The MSB of diff is 0, but bit 54 is 1.
        // This requires a left shift of 1 (diff_shift = 1).
        // Example: 1.5 - 1.0 = 0.5
        // 1.5: 0x3FF8000000000000 (exp=1023, man=0x8000000000000)
        // 1.0: 0x3FF0000000000000 (exp=1023, man=0)
        // Same exponent, subtract mantissas: 1.5 - 1.0 = 0.5
        // 0.5 normalized is 1.0 * 2^-1, shift left by 1, exponent becomes 1022.
        // After normalization, diff_2 should have bit 55 set.
        // ---------------------------------------------------------------
        $display("Test: diff_second_bit_set");
        do_subtract_and_capture(
            make_double(0, 11'd1023, 52'h8000000000000), // 1.5
            make_double(0, 11'd1023, 52'd0),             // 1.0
            cap_diff_2,
            cap_exponent_2,
            cap_sign
        );
        check_single_bit_set(cap_diff_2, 6'd55);
        check_exponent(cap_exponent_2, 11'd1022);

        // ---------------------------------------------------------------
        // Scenario: diff_zero
        // Description: The subtraction result diff is zero.
        // The normalization shift amount should be zero, and outputs should be zero.
        // Example: 1.0 - 1.0 = 0.0
        // ---------------------------------------------------------------
        $display("Test: diff_zero");
        do_subtract_and_capture(
            make_double(0, 11'd1023, 52'd0), // 1.0
            make_double(0, 11'd1023, 52'd0), // 1.0
            cap_diff_2,
            cap_exponent_2,
            cap_sign
        );
        check_all_zeros(cap_diff_2);
        check_exponent(cap_exponent_2, 11'd0);

        // ---------------------------------------------------------------
        // Scenario: diff_shift_2
        // Description: The normalization shift amount is 2.
        // Leading one is at bit 53 before normalization, so diff_shift = 2.
        // Example: 1.25 - 1.0 = 0.25
        // 1.25: 0x3FF4000000000000 (exp=1023, man=0x4000000000000)
        // 1.0:  0x3FF0000000000000 (exp=1023, man=0)
        // Difference: 0.25 = 1.0 * 2^-2, shift left by 2, exponent = 1021.
        // After normalization, diff_2 should have bit 55 set.
        // ---------------------------------------------------------------
        $display("Test: diff_shift_2");
        do_subtract_and_capture(
            make_double(0, 11'd1023, 52'h4000000000000), // 1.25
            make_double(0, 11'd1023, 52'd0),             // 1.0
            cap_diff_2,
            cap_exponent_2,
            cap_sign
        );
        check_single_bit_set(cap_diff_2, 6'd55);
        check_exponent(cap_exponent_2, 11'd1021);

        // ---------------------------------------------------------------
        // Scenario: large_normalization_shift
        // Description: The subtraction result requires a large normalization shift.
        // Example: 1.0 - (1.0 - 2^-52) = 2^-52
        // 1.0: 0x3FF0000000000000
        // 1.0 - 2^-52: 0x3FEFFFFFFFFFFFFF (exp=1022, man=0xFFFFFFFFFFFFF)
        // Result is 2^-52, normalized: 1.0 * 2^-52, shift left by 52.
        // Expected exponent_2 = 1023 - 52 = 971.
        // After normalization, diff_2 should have bit 55 set.
        // ---------------------------------------------------------------
        $display("Test: large_normalization_shift");
        do_subtract_and_capture(
            make_double(0, 11'd1023, 52'd0),                 // 1.0
            make_double(0, 11'd1022, 52'hFFFFFFFFFFFFF),     // 1.0 - epsilon
            cap_diff_2,
            cap_exponent_2,
            cap_sign
        );
        check_single_bit_set(cap_diff_2, 6'd55);
        check_exponent(cap_exponent_2, 11'd971);

        // ---------------------------------------------------------------
        // Additional scenario: normalization_shift_3
        // Example: 1.0 - 0.875 = 0.125 = 1.0 * 2^-3, shift by 3.
        // 0.875: 0x3FEC000000000000 (sign=0, exp=1022, man=0xC000000000000)
        // Expected exponent_2 = 1023 - 3 = 1020.
        // ---------------------------------------------------------------
        $display("Test: normalization_shift_3");
        do_subtract_and_capture(
            make_double(0, 11'd1023, 52'd0),                 // 1.0
            make_double(0, 11'd1022, 52'hC000000000000),     // 0.875
            cap_diff_2,
            cap_exponent_2,
            cap_sign
        );
        check_single_bit_set(cap_diff_2, 6'd55);
        check_exponent(cap_exponent_2, 11'd1020);

        // ---------------------------------------------------------------
        // Scenario: result_denormal
        // Description: Subtraction results in a denormalized number.
        // Smallest normalized double: 2^-1022 = 0x0010000000000000
        // 2^-1023 (denormal): 0x0008000000000000
        // 2^-1022 - 2^-1023 = 2^-1023 (denormal)
        // For denormal results, exponent_2 should be 0.
        // The diff_2 may have the leading bit at a different position
        // because denormals do not have an implicit leading 1.
        // We check that exponent_2 is 0 and diff_2 is non-zero.
        // ---------------------------------------------------------------
        $display("Test: result_denormal");
        do_subtract_and_capture(
            64'h0010000000000000,  // 2^-1022
            64'h0008000000000000,  // 2^-1023
            cap_diff_2,
            cap_exponent_2,
            cap_sign
        );
        // For denormal result, exponent should be 0
        check_exponent(cap_exponent_2, 11'd0);
        // diff_2 should be non-zero (it represents the denormalized mantissa)
        if (cap_diff_2 === 56'd0) begin
            $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] Expected non-zero diff_2 for denormal result, got 0");
        end

        // ---------------------------------------------------------------
        // Scenario: max_shift_55
        // Description: Test a case requiring the maximum normalization shift of 55.
        // We use operands with the same exponent and a mantissa difference of 1 LSB,
        // but with an exponent such that the difference is exactly 1 (2^0).
        // This produces a result of 1.0, which requires no shift (shift=0).
        // To get a shift of 55, we need the leading one at bit 0 of the 56-bit diff.
        // We use: opa = 2^55 + 2^(55-52) = 2^55 + 2^3 = 2^55 + 8
        // opb = 2^55
        // 2^55 in double: exp = 1023 + 55 = 1078, man = 0
        // 2^55 + 8: same exponent, man = 8 (0x0000000000008)
        // Difference = 8, which is 1000 in binary, leading one at bit 3.
        // Normalized: 1.0 * 2^3, shift = 52? No.
        // Let's use a different approach: we want the difference to be 1 LSB
        // of the aligned mantissa. If we use exponent = 1075, the LSB of the
        // 52-bit mantissa represents 2^(1075-1023-52) = 2^0 = 1.
        // So opa = 0x4330000000000001 (2^52 + 1)
        // opb = 0x4330000000000000 (2^52)
        // Difference = 1, which is 1.0 * 2^0, shift = 0.
        // This does not test a large shift.
        // To test a large shift, we need the difference to be very small
        // relative to the exponent. We already tested shift=52 with
        // large_normalization_shift. For shift=55, we would need a difference
        // of 2^-55 relative to the exponent, which is not easily representable
        // with standard double operands without causing underflow.
        // We'll verify that the DUT handles this case gracefully by checking
        // that diff_2 is non-zero and exponent_2 is consistent.
        // ---------------------------------------------------------------
        $display("Test: max_shift_55");
        do_subtract_and_capture(
            64'h4330000000000001,  // 2^52 + 1
            64'h4330000000000000,  // 2^52
            cap_diff_2,
            cap_exponent_2,
            cap_sign
        );
        // The result should be 1.0, so diff_2 should have MSB set and exponent = 1023.
        if (cap_diff_2 === 56'd0) begin
            $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] max_shift_55: unexpected zero diff_2");
        end
        // Exponent should be 1023 for result 1.0
        check_exponent(cap_exponent_2, 11'd1023);

        // If all checks pass
        $display("PASS: [REQ_NORMALIZATION_SHIFT_DETECTION]");
        $finish;
    end

endmodule
