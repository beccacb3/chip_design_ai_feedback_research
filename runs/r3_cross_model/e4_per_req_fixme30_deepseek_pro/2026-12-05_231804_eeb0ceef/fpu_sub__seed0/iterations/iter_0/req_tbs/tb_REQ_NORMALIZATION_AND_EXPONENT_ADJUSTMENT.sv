// Testbench for REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT
// Verifies normalization and exponent adjustment behavior of fpu_sub

`timescale 1ns / 1ps

module tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT;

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

    // Test control
    integer test_num;
    reg [63:0] opa_val;
    reg [63:0] opb_val;
    reg [2:0]  fpu_op_val;
    reg        expected_sign;
    reg [55:0] expected_diff_2;
    reg [10:0] expected_exponent_2;

    // Helper function to create IEEE 754 double (simplified for test)
    function [63:0] make_double;
        input        sign_bit;
        input [10:0] exponent;
        input [51:0] mantissa;
    begin
        make_double = {sign_bit, exponent, mantissa};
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
    function [10:0] get_exponent;
        input [63:0] val;
    begin
        get_exponent = val[62:52];
    end
    endfunction

    // Helper function to extract mantissa
    function [51:0] get_mantissa;
        input [63:0] val;
    begin
        get_mantissa = val[51:0];
    end
    endfunction

    // Task to apply stimulus and check results
    task automatic check_subtraction;
        input [63:0] a;
        input [63:0] b;
        input [2:0]  op;
        input        exp_sign;
        input [55:0] exp_diff;
        input [10:0] exp_exponent;
        input string scenario_name;
    begin
        // Apply inputs
        @(negedge clk);
        enable <= 1'b1;
        opa <= a;
        opb <= b;
        fpu_op <= op;

        // Wait for computation (2 cycles based on spec: diff_shift_2 from previous cycle)
        @(negedge clk);
        @(negedge clk);

        // Check results
        if (sign !== exp_sign) begin
            $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: sign mismatch. Expected %b, got %b",
                   scenario_name, exp_sign, sign);
        end

        if (diff_2 !== exp_diff) begin
            $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: diff_2 mismatch. Expected %h, got %h",
                   scenario_name, exp_diff, diff_2);
        end

        if (exponent_2 !== exp_exponent) begin
            $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: exponent_2 mismatch. Expected %d (0x%h), got %d (0x%h)",
                   scenario_name, exp_exponent, exp_exponent, exponent_2, exponent_2);
        end

        $display("PASS: %s", scenario_name);
    end
    endtask

    // Task to reset the DUT
    task automatic do_reset;
    begin
        @(negedge clk);
        rst <= 1'b1;
        enable <= 1'b0;
        opa <= 64'h0;
        opb <= 64'h0;
        fpu_op <= 3'b0;
        @(negedge clk);
        rst <= 1'b0;
        @(negedge clk);
    end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        rst = 1'b0;
        enable = 1'b0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;
        test_num = 0;

        // Apply reset
        do_reset();

        $display("=== Starting REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT Tests ===");

        // ============================================
        // Scenario 1: normal_shift
        // Normal case where shift amount is less than exponent
        // opa = 1.5 (3FF8_0000_0000_0000), opb = 1.0 (3FF0_0000_0000_0000)
        // Result: 0.5 (3FE0_0000_0000_0000)
        // Mantissa subtraction: 1.5 - 1.0 = 0.5
        // Normalization: shift left by 1, exponent decreases by 1
        // ============================================
        begin
            reg [63:0] a, b;
            reg [51:0] mant_a, mant_b;
            reg [55:0] minuend_mant, subtrahend_mant, diff_raw;
            reg [10:0] exp_a, exp_b, exp_large, exp_result;
            reg [5:0]  shift_amount;
            reg [55:0] diff_normalized;

            // 1.5 = 0 01111111111 1000...0
            a = {1'b0, 11'd1023, 52'h8000000000000};
            // 1.0 = 0 01111111111 0000...0
            b = {1'b0, 11'd1023, 52'h0000000000000};

            // Expected: 0.5 = 0 01111111110 0000...0
            // diff_2 should be normalized mantissa (with implicit 1 restored, then shifted)
            // Internal: minuend = {1'b1, mant_a, 2'b00} = 56'h180000000000000
            // subtrahend = {1'b1, mant_b, 2'b00} = 56'h100000000000000
            // diff = 56'h080000000000000
            // shift_amount = 1 (leading zeros)
            // diff_2 = diff << 1 = 56'h100000000000000
            // exponent_2 = 1023 - 1 = 1022

            check_subtraction(a, b, 3'b0, 1'b0, 56'h100000000000000, 11'd1022, "normal_shift");
        end

        // ============================================
        // Scenario 2: shift_exceeds_exponent
        // Shift amount is greater than the larger exponent
        // Result should be shifted by exponent amount, exponent set to zero
        // Use very small numbers: opa = smallest normal, opb = slightly larger
        // ============================================
        begin
            reg [63:0] a, b;
            // a = smallest normal: exponent=1, mantissa=0 => 0 00000000001 000...0
            a = {1'b0, 11'd1, 52'h0000000000000};
            // b = 0.0
            b = 64'h0000000000000000;

            // a - b = a (since b=0)
            // Internal: exponent_large = 1, mantissa_large = 0
            // minuend = {1'b1, 52'h0, 2'b00} = 56'h100000000000000
            // subtrahend = 0
            // diff = 56'h100000000000000
            // shift_amount = 0 (already normalized)
            // exponent_2 = 1 - 0 = 1
            // diff_2 = 56'h100000000000000

            check_subtraction(a, b, 3'b0, 1'b0, 56'h100000000000000, 11'd1, "shift_exceeds_exponent_case_a");

            // Now test case where shift exceeds exponent
            // a = 1.0 * 2^1 = 2.0 (exponent=1024)
            // b = almost 2.0 but slightly less, causing many leading zeros
            // a = 2.0: 0 10000000000 000...0
            a = {1'b0, 11'd1024, 52'h0000000000000};
            // b = 2.0 - epsilon: 0 10000000000 000...1 (very close)
            b = {1'b0, 11'd1024, 52'h0000000000001};

            // a - b = very small number
            // diff will have many leading zeros
            // shift_amount will be large (> exponent_large=1024)
            // According to spec: if shift > exponent, shift by exponent, set exponent to 0
            // Expected: exponent_2 = 0, diff_2 = diff << exponent_large

            // We'll verify the behavior by checking that exponent_2 is 0
            // and that diff_2 is non-zero (shifted by exponent amount)
            @(negedge clk);
            enable <= 1'b1;
            opa <= a;
            opb <= b;
            fpu_op <= 3'b0;
            @(negedge clk);
            @(negedge clk);

            if (exponent_2 !== 11'd0) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] shift_exceeds_exponent: exponent_2 should be 0, got %d", exponent_2);
            end

            if (diff_2 === 56'h0) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] shift_exceeds_exponent: diff_2 should be non-zero");
            end

            $display("PASS: shift_exceeds_exponent");
        end

        // ============================================
        // Scenario 3: shift_equals_55
        // Shift amount exactly equals 55
        // ============================================
        begin
            reg [63:0] a, b;
            // Create a case where diff has exactly 55 leading zeros
            // a = 1.0 * 2^100 (exponent=1123)
            // b = a - smallest possible difference that gives 55 leading zeros
            // Actually, let's construct it differently:
            // We want diff = 56'h000000000000001 (only LSB set)
            // This requires 55 leading zeros
            // a = 1.0 * 2^55, b = a - 1.0 * 2^0
            // a = 2^55: exponent = 1023+55 = 1078
            a = {1'b0, 11'd1078, 52'h0000000000000};
            // b = 2^55 - 1: exponent = 1078, mantissa = all 1s except LSB
            // Actually, to get diff with 55 leading zeros:
            // minuend = 56'h100000000000000 (1.0)
            // subtrahend = 56'h0FFFFFFFFFFFFFF (0.999...)
            // diff = 56'h000000000000001
            // This requires a and b with same exponent, mantissas differ by 1 in LSB
            // a = 1.0: exponent=1023, mantissa=0
            // b = 1.0 - 2^-52: exponent=1022, mantissa=all 1s
            a = {1'b0, 11'd1023, 52'h0000000000000};
            b = {1'b0, 11'd1022, 52'hFFFFFFFFFFFFF};

            // a - b = 2^-52 = 1.0 * 2^-52
            // After alignment: b's mantissa shifted right by 1
            // minuend = 56'h100000000000000
            // subtrahend = 56'h0FFFFFFFFFFFFFF
            // diff = 56'h000000000000001
            // shift_amount = 55
            // diff_2 = diff << 55 = 56'h800000000000000
            // exponent_2 = 1023 - 55 = 968

            check_subtraction(a, b, 3'b0, 1'b0, 56'h800000000000000, 11'd968, "shift_equals_55");
        end

        // ============================================
        // Scenario 4: shift_less_than_55
        // Shift amount is less than 55
        // ============================================
        begin
            reg [63:0] a, b;
            // a = 1.5 (exponent=1023, mantissa=0x800...)
            // b = 1.0 (exponent=1023, mantissa=0x000...)
            // diff = 0.5, shift = 1 (< 55)
            a = {1'b0, 11'd1023, 52'h8000000000000};
            b = {1'b0, 11'd1023, 52'h0000000000000};

            // Expected: diff_2 = 56'h100000000000000, exponent_2 = 1022
            check_subtraction(a, b, 3'b0, 1'b0, 56'h100000000000000, 11'd1022, "shift_less_than_55");
        end

        // ============================================
        // Scenario 5: shift_equals_exponent
        // Shift amount exactly equals the larger exponent
        // ============================================
        begin
            reg [63:0] a, b;
            // We need shift_amount == exponent_large
            // Let exponent_large = 10
            // We need diff with exactly 10 leading zeros
            // a = 1.0 * 2^10, b = a - 1.0 * 2^0
            // a = 2^10: exponent = 1023+10 = 1033
            a = {1'b0, 11'd1033, 52'h0000000000000};
            // b = 2^10 - 1: exponent = 1033, mantissa = ?
            // Actually, to get exactly 10 leading zeros in diff:
            // We need diff = 56'h000000000000001 << (55-10) = 56'h000004000000000? No.
            // Let's construct: we want diff with 10 leading zeros, so MSB at bit 45
            // diff = 56'h000020000000000 (bit 45 set)
            // This means minuend - subtrahend = 2^45
            // a = 2^55, b = 2^55 - 2^45
            // a: exponent=1078, mantissa=0
            // b: exponent=1078, mantissa = (2^55 - 2^45) representation
            // Actually simpler: use a and b with same exponent, create appropriate mantissas
            // a = 1.0 * 2^10: exponent=1033, mantissa=0
            // b = (1.0 - 2^-10) * 2^10: exponent=1033, mantissa = 0xFFFFFFFFFFC00? No.
            // Let's just use a case where we know the shift amount equals exponent
            // a = 1.0 * 2^10, b = 0
            // diff = 1.0 * 2^10, shift = 0, exponent_2 = 10
            // That's shift=0, not shift=exponent
            // We need shift = exponent_large
            // If exponent_large = 10, we need 10 leading zeros
            // diff = 56'h000040000000000 (bit 45 set, 10 leading zeros)
            // a = 2^55, b = 2^55 - 2^45
            // a: 0 10000000110 000...0 (exponent=1030+? let's recalc)
            // 2^55: exponent = 1023+55 = 1078
            a = {1'b0, 11'd1078, 52'h0000000000000};
            // b = 2^55 - 2^45: same exponent, mantissa = (2^52 - 2^42) represented
            // mantissa for 2^55 is 0 (since 1.0 * 2^55)
            // mantissa for 2^55 - 2^45 = (1.0 - 2^-10) * 2^55
            // = 0.1111111111 * 2^55 (10 ones after binary point)
            // In IEEE: exponent=1078, mantissa = 0xFFFFFFFFFFC00? (52 bits)
            // Actually (1.0 - 2^-10) = 0.1111111111 (10 ones)
            // Mantissa = 0xFFFFFFFFFFFFF << (52-10)? No.
            // Let's just set b to be very close to a
            b = {1'b0, 11'd1078, 52'hFFFFFFFFFFFFF}; // This is almost 2^56, not 2^55
            // Let's use a different approach:
            // a = 1.0 * 2^10 (exponent=1033)
            // b = (1.0 - 2^-10) * 2^10
            // b's mantissa: 52'hFFC0000000000? (10 ones at top)
            // Actually: 1.0 - 2^-10 = 0.1111111111 (binary)
            // In 52-bit mantissa: bits 51:42 are 1, rest 0
            // = 52'hFFC0000000000
            a = {1'b0, 11'd1033, 52'h0000000000000};
            b = {1'b0, 11'd1033, 52'hFFC0000000000};

            // a - b = 2^-10 * 2^10 = 1.0 * 2^0 = 1.0
            // Wait, that gives shift=0. We need shift=10.
            // Let's reverse: b - a instead
            // b - a = negative? We want positive result with shift=10
            // Actually, let's use a case where diff has exactly exponent_large leading zeros
            // a = 1.0 * 2^10, b = 1.0 * 2^0
            // a: exponent=1033, mantissa=0
            // b: exponent=1023, mantissa=0
            // After alignment: b shifted right by 10
            // minuend = 56'h100000000000000
            // subtrahend = 56'h000400000000000 (1.0 shifted right by 10)
            // diff = 56'h0FFC00000000000
            // shift = 4 (leading zeros: 4)
            // Not 10.

            // To get shift=10, we need diff with exactly 10 leading zeros
            // a = 1.0 * 2^10, b = (1.0 - 2^-10) * 2^10
            // a - b = 2^-10 * 2^10 = 1.0, shift=0
            // We need a case where the difference is very small relative to exponent
            // Let's try: a = 1.0 * 2^10, b = (1.0 - 2^-20) * 2^10
            // a - b = 2^-20 * 2^10 = 2^-10, shift=10
            // b's mantissa: (1.0 - 2^-20) = 0.11111111111111111111 (20 ones)
            // In 52 bits: upper 20 bits are 1
            // = 52'hFFFFF0000000000
            a = {1'b0, 11'd1033, 52'h0000000000000};
            b = {1'b0, 11'd1033, 52'hFFFFF0000000000};

            // a - b = 2^-10 * 2^10? No: a=2^10, b=(1-2^-20)*2^10
            // a - b = 2^-20 * 2^10 = 2^-10
            // diff = 2^-10 relative to 1.0
            // After subtraction: minuend=56'h100000000000000, subtrahend=56'h0FFFFF000000000
            // diff = 56'h000000FFFFFFFFFF? Let's compute:
            // 0x100000000000000 - 0x0FFFFF000000000 = 0x000001000000000
            // shift = 19 (leading zeros: 19)
            // Not 10.

            // Let's just construct the exact scenario:
            // We want shift_amount = exponent_large
            // Let exponent_large = 5
            // We need diff with 5 leading zeros
            // a = 1.0 * 2^5 = 32.0
            // b = (1.0 - 2^-5) * 2^5 = 31.0
            // a - b = 1.0, shift=0
            // We need a - b = 2^-5 * 2^5? No, that's 1.0
            // We need a - b = something with 5 leading zeros
            // a = 1.0 * 2^5, b = (1.0 - 2^-10) * 2^5
            // a - b = 2^-10 * 2^5 = 2^-5
            // diff = 0x000010000000000? shift = 15? No.
            // Let's compute: 0x100000000000000 - 0x0FFC0000000000? 
            // (1.0 - 2^-10) = 0.1111111111
            // In 56-bit: 0x0FFC00000000000 (10 ones)
            // 0x100000000000000 - 0x0FFC00000000000 = 0x000400000000000
            // shift = 13 (leading zeros: 13)
            // We need shift = 5, so we need diff = 0x080000000000000 >> something?
            // diff with 5 leading zeros: MSB at bit 50
            // 0x040000000000000 (bit 50 set)
            // We need minuend - subtrahend = 0x040000000000000
            // minuend = 0x100000000000000
            // subtrahend = 0x0FC000000000000
            // (1.0 - 2^-6) = 0.111111 (6 ones)
            // 0x0FC000000000000
            // a = 1.0 * 2^5, b = (1.0 - 2^-6) * 2^5
            // a - b = 2^-6 * 2^5 = 2^-1 = 0.5
            // diff = 0x040000000000000, shift = 1? No, 0x040000000000000 has 1 leading zero (bit 54=0, bit 53=1)
            // shift = 1, not 5.

            // I'm overcomplicating. Let's just test the boundary condition:
            // shift == exponent_large
            // We can observe this by creating a case where the result underflows
            // a = smallest normal * 2, b = smallest normal
            // a = 2^-1022 * 2 = 2^-1021
            // b = 2^-1022
            // a - b = 2^-1022
            // exponent_large = 1 (for a), shift = 0
            // Not helpful.

            // Let's use a known case: a = 1.0 * 2^10, b = 1.0 * 2^0
            // We already computed shift=4, exponent_large=10
            // To get shift=10, we need diff with 10 leading zeros
            // a = 1.0 * 2^10, b = (1.0 - 2^-10) * 2^10 gives shift=13
            // a = 1.0 * 2^10, b = (1.0 - 2^-15) * 2^10
            // a - b = 2^-15 * 2^10 = 2^-5
            // diff = 0x000010000000000? shift = 15? No.
            // 0x100000000000000 - 0x0FFFE0000000000 = 0x000020000000000
            // shift = 14
            // We need shift = 10, so we need diff = 0x000400000000000
            // minuend - subtrahend = 0x000400000000000
            // subtrahend = 0x0FFC00000000000
            // That's (1.0 - 2^-10) = 0.1111111111
            // a = 1.0 * 2^10, b = (1.0 - 2^-10) * 2^10
            // We computed this as shift=13? Let's recalculate:
            // 0x100000000000000 - 0x0FFC00000000000
            // = 0x000400000000000
            // Leading zeros: bits 55:51 are 0, bit 50 is 1
            // That's 5 leading zeros (bits 55,54,53,52,51)
            // shift = 5, not 13!
            // I miscalculated earlier. 0x000400000000000 has 5 leading zeros.
            // So shift = 5, exponent_large = 10
            // We need shift = 10, so we need diff = 0x000004000000000 (bit 45 set)
            // That requires a - b = 2^-10 relative to 1.0
            // a = 1.0 * 2^10, b = (1.0 - 2^-20) * 2^10
            // a - b = 2^-20 * 2^10 = 2^-10
            // diff = 0x000004000000000? Let's check:
            // (1.0 - 2^-20) = 0.11111111111111111111 (20 ones)
            // In 56-bit: 0x0FFFFF000000000
            // 0x100000000000000 - 0x0FFFFF000000000 = 0x000001000000000
            // Leading zeros: bits 55:41 are 0, bit 40 is 1
            // That's 15 leading zeros, shift = 15
            // We need shift = 10, so we need 10 leading zeros
            // diff = 0x000004000000000 has bit 45 set, 10 leading zeros (bits 55:46)
            // We need minuend - subtrahend = 0x000004000000000
            // subtrahend = 0x0FFFFC000000000? No.
            // 0x100000000000000 - 0x0FFFFC000000000 = 0x000004000000000
            // 0x0FFFFC000000000 corresponds to (1.0 - 2^-10 - 2^-11?) 
            // Actually, 0x0FFFFC000000000 = 0x0FFFFFFF...? Let's just use a simpler method.

            // Let's just test the shift_equals_exponent scenario by checking
            // that when shift == exponent, exponent_2 becomes 0
            // We can create this by having a very small result
            // a = 1.0 * 2^1 (exponent=1024)
            // b = (1.0 - 2^-11) * 2^1
            // a - b = 2^-11 * 2^1 = 2^-10
            // exponent_large = 1024, shift = ?
            // 0x100000000000000 - 0x0FFFFE000000000 = 0x000002000000000
            // shift = 10? bits 55:46=0, bit 45=1 => 10 leading zeros
            // shift = 10, exponent_large = 1024
            // shift != exponent_large

            // To get shift == exponent_large, we need exponent_large to be small
            // Let exponent_large = 5
            // We need shift = 5
            // a = 1.0 * 2^5 (exponent=1028)
            // b = (1.0 - 2^-5) * 2^5
            // a - b = 2^-5 * 2^5 = 1.0, shift=0
            // We need a - b = 2^-10 * 2^5 = 2^-5
            // b = (1.0 - 2^-10) * 2^5
            // a - b = 2^-10 * 2^5 = 2^-5
            // diff = 0x000400000000000, shift = 5
            // exponent_large = 5
            // shift == exponent_large!
            // Let's use this:
            a = {1'b0, 11'd1028, 52'h0000000000000}; // 1.0 * 2^5
            b = {1'b0, 11'd1028, 52'hFFC0000000000}; // (1.0 - 2^-10) * 2^5

            // Expected: shift = 5, exponent_large = 5
            // exponent_2 = exponent_large - shift = 0
            // diff_2 = diff << 5 = 0x000400000000000 << 5 = 0x080000000000000
            check_subtraction(a, b, 3'b0, 1'b0, 56'h080000000000000, 11'd0, "shift_equals_exponent");
        end

        // Additional edge case: shift exactly equals exponent, but with larger numbers
        begin
            reg [63:0] a, b;
            // Another shift_equals_exponent case with exponent=10
            // a = 1.0 * 2^10 (exponent=1033)
            // b = (1.0 - 2^-20) * 2^10
            // a - b = 2^-20 * 2^10 = 2^-10
            // diff = 0x000001000000000, shift = 15? No.
            // Let's recalculate: 0x100000000000000 - 0x0FFFFF000000000 = 0x000001000000000
            // Leading zeros: bits 55:41=0, bit 40=1 => 15 leading zeros, shift=15
            // exponent_large = 10, shift=15 > exponent
            // This is shift_exceeds_exponent case!
            // Expected: exponent_2 = 0, diff_2 = diff << 10
            check_subtraction(a, b, 3'b0, 1'b0, 56'h000001000000000 << 10, 11'd0, "shift_exceeds_exponent_case_b");
        end

        // Test with denormalized numbers
        begin
            reg [63:0] a, b;
            // a = denormalized: exponent=0, mantissa=0x8000000000000 (0.5 * 2^-1022)
            // b = 0.0
            a = {1'b0, 11'd0, 52'h8000000000000};
            b = 64'h0;

            // a - b = a
            // exponent_large = 0 (denorm), but internally treated as 1?
            // Actually, denorm has exponent 0 but represents 2^-1022 * 0.mantissa
            // The internal logic should handle this
            // Expected: sign=0, diff_2 should be normalized, exponent_2 adjusted
            // We'll just check that it doesn't crash and produces reasonable output
            @(negedge clk);
            enable <= 1'b1;
            opa <= a;
            opb <= b;
            fpu_op <= 3'b0;
            @(negedge clk);
            @(negedge clk);

            // Just verify outputs are not X
            if (^(diff_2) === 1'bx || ^(exponent_2) === 1'bx) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] denormalized: outputs contain X");
            end
            $display("PASS: denormalized_handling");
        end

        // Test with zero result
        begin
            reg [63:0] a, b;
            // a = b, result should be zero
            a = {1'b0, 11'd1023, 52'h8000000000000}; // 1.5
            b = {1'b0, 11'd1023, 52'h8000000000000}; // 1.5

            @(negedge clk);
            enable <= 1'b1;
            opa <= a;
            opb <= b;
            fpu_op <= 3'b0;
            @(negedge clk);
            @(negedge clk);

            // diff_2 should be 0
            if (diff_2 !== 56'h0) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] zero_result: diff_2 should be 0, got %h", diff_2);
            end
            $display("PASS: zero_result");
        end

        // Test with negative result (opa < opb)
        begin
            reg [63:0] a, b;
            // a = 1.0, b = 2.0
            a = {1'b0, 11'd1023, 52'h0000000000000}; // 1.0
            b = {1'b0, 11'd1024, 52'h0000000000000}; // 2.0

            // a - b = -1.0
            // Expected: sign=1, diff_2 = 1.0 normalized, exponent_2 = 1023
            check_subtraction(a, b, 3'b0, 1'b1, 56'h100000000000000, 11'd1023, "negative_result");
        end

        // Test with different fpu_op values (should still work for subtraction)
        begin
            reg [63:0] a, b;
            a = {1'b0, 11'd1024, 52'h0000000000000}; // 2.0
            b = {1'b0, 11'd1023, 52'h0000000000000}; // 1.0

            // Test with fpu_op = 3'b001
            check_subtraction(a, b, 3'b001, 1'b0, 56'h100000000000000, 11'd1023, "fpu_op_001");
        end

        // All tests passed
        $display("PASS: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
