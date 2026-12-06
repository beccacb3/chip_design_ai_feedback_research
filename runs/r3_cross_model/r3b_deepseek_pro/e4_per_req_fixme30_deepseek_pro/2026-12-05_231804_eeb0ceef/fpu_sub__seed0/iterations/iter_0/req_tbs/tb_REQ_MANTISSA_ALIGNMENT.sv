module tb_REQ_MANTISSA_ALIGNMENT;

    // DUT signals
    logic        clk;
    logic        rst;
    logic        enable;
    logic [63:0] opa;
    logic [63:0] opb;
    logic [2:0]  fpu_op;
    logic        sign;
    logic [55:0] diff_2;
    logic [10:0] exponent_2;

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

    // Helper function to pack IEEE 754 double precision
    function automatic logic [63:0] pack_fp64(
        input logic        sign_bit,
        input logic [10:0] exponent,
        input logic [51:0] mantissa
    );
        return {sign_bit, exponent, mantissa};
    endfunction

    // Helper function to unpack IEEE 754 double precision
    function automatic void unpack_fp64(
        input  logic [63:0] fp,
        output logic        sign_bit,
        output logic [10:0] exponent,
        output logic [51:0] mantissa
    );
        sign_bit = fp[63];
        exponent = fp[62:52];
        mantissa = fp[51:0];
    endfunction

    // Task to apply stimulus and check results
    task automatic check_alignment(
        input string       scenario,
        input logic [63:0] opa_val,
        input logic [63:0] opb_val,
        input logic [2:0]  fpu_op_val,
        input logic [55:0] expected_diff_2,
        input logic [10:0] expected_exponent_2,
        input logic        expected_sign
    );
        logic [55:0] captured_diff_2;
        logic [10:0] captured_exponent_2;
        logic        captured_sign;

        // Apply inputs
        @(negedge clk);
        enable <= 1'b1;
        opa    <= opa_val;
        opb    <= opb_val;
        fpu_op <= fpu_op_val;

        // Wait for DUT to process
        @(posedge clk);
        @(negedge clk); // Sample after DUT updates

        captured_diff_2     = diff_2;
        captured_exponent_2 = exponent_2;
        captured_sign       = sign;

        // Disable after operation
        enable <= 1'b0;

        // Check results
        if (captured_diff_2 !== expected_diff_2) begin
            $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] Scenario '%s': diff_2 mismatch. Expected %h, got %h",
                   scenario, expected_diff_2, captured_diff_2);
        end
        if (captured_exponent_2 !== expected_exponent_2) begin
            $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] Scenario '%s': exponent_2 mismatch. Expected %h, got %h",
                   scenario, expected_exponent_2, captured_exponent_2);
        end
        if (captured_sign !== expected_sign) begin
            $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] Scenario '%s': sign mismatch. Expected %b, got %b",
                   scenario, expected_sign, captured_sign);
        end
    endtask

    // Task to reset the DUT
    task automatic apply_reset();
        @(negedge clk);
        rst    <= 1'b1;
        enable <= 1'b0;
        opa    <= 64'h0;
        opb    <= 64'h0;
        fpu_op <= 3'b0;
        @(posedge clk);
        @(negedge clk);
        rst    <= 1'b0;
        @(posedge clk);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk    = 1'b0;
        rst    = 1'b0;
        enable = 1'b0;
        opa    = 64'h0;
        opb    = 64'h0;
        fpu_op = 3'b0;

        apply_reset();

        // ============================================================
        // Scenario 1: both_normalized
        // Both operands are normalized numbers.
        // opa = 1.5 (3FF8_0000_0000_0000)
        // opb = 1.0 (3FF0_0000_0000_0000)
        // Expected: opa - opb = 0.5
        // ============================================================
        begin
            logic [63:0] opa_val, opb_val;
            logic [55:0] exp_diff_2;
            logic [10:0] exp_exponent_2;
            logic        exp_sign;

            // 1.5 = 0 01111111111 1000...0
            opa_val = pack_fp64(1'b0, 11'h3FF, 52'h8000000000000);
            // 1.0 = 0 01111111111 0000...0
            opb_val = pack_fp64(1'b0, 11'h3FF, 52'h0000000000000);

            // Expected result: 0.5 = 0 01111111110 0000...0
            // diff_2 should be the normalized mantissa (with implicit bit and two zero bits appended)
            // For 0.5: exponent = 3FE, mantissa = 0, implicit bit = 1
            // diff_2 = {1'b1, 52'h0, 2'b00} = 56'h10000000000000
            exp_diff_2     = 56'h10000000000000;
            exp_exponent_2 = 11'h3FE;
            exp_sign       = 1'b0;

            check_alignment("both_normalized", opa_val, opb_val, 3'b000,
                            exp_diff_2, exp_exponent_2, exp_sign);
        end

        // ============================================================
        // Scenario 2: large_denormal
        // The operand with the larger exponent is denormalized.
        // opa = denormalized (exponent=0, mantissa non-zero)
        // opb = normalized small number
        // ============================================================
        begin
            logic [63:0] opa_val, opb_val;
            logic [55:0] exp_diff_2;
            logic [10:0] exp_exponent_2;
            logic        exp_sign;

            // opa: denormalized with value 2^-1022 * 0.5
            // exponent = 0, mantissa = 0x8000000000000 (0.5)
            opa_val = pack_fp64(1'b0, 11'h000, 52'h8000000000000);
            // opb: normalized 2^-1022 (min normal)
            // exponent = 1, mantissa = 0
            opb_val = pack_fp64(1'b0, 11'h001, 52'h0000000000000);

            // Expected: opa - opb = -0.5 * 2^-1022
            // Result sign negative, exponent = 0 (denormal result)
            // diff_2 should reflect the denormalized mantissa
            // For denormal result: implicit bit = 0, mantissa = 0.5 << 2 = 2.0? Wait, need to compute.
            // Actually, let's compute:
            // opa = 0.5 * 2^-1022
            // opb = 1.0 * 2^-1022
            // diff = -0.5 * 2^-1022
            // Result is denormal: exponent = 0, mantissa = 0.5 (0x800...)
            // diff_2 = {1'b0, 52'h8000000000000, 2'b00} = 56'h08000000000000
            exp_diff_2     = 56'h08000000000000;
            exp_exponent_2 = 11'h000;
            exp_sign       = 1'b1;

            check_alignment("large_denormal", opa_val, opb_val, 3'b000,
                            exp_diff_2, exp_exponent_2, exp_sign);
        end

        // ============================================================
        // Scenario 3: small_denormal
        // The operand with the smaller exponent is denormalized.
        // opa = normalized large number
        // opb = denormalized small number
        // ============================================================
        begin
            logic [63:0] opa_val, opb_val;
            logic [55:0] exp_diff_2;
            logic [10:0] exp_exponent_2;
            logic        exp_sign;

            // opa: normalized 2.0 (4000_0000_0000_0000)
            opa_val = pack_fp64(1'b0, 11'h400, 52'h0000000000000);
            // opb: denormalized 2^-1022 * 0.5
            opb_val = pack_fp64(1'b0, 11'h000, 52'h8000000000000);

            // Expected: 2.0 - tiny = approx 2.0
            // diff_2 = {1'b1, 52'h0, 2'b00} = 56'h10000000000000
            // exponent = 0x400
            exp_diff_2     = 56'h10000000000000;
            exp_exponent_2 = 11'h400;
            exp_sign       = 1'b0;

            check_alignment("small_denormal", opa_val, opb_val, 3'b000,
                            exp_diff_2, exp_exponent_2, exp_sign);
        end

        // ============================================================
        // Scenario 4: shift_makes_subtrahend_zero
        // The subtrahend is shifted right so much that it becomes zero,
        // but the smaller operand is nonzero. The special fraction enable
        // condition should substitute a value of 1.
        // ============================================================
        begin
            logic [63:0] opa_val, opb_val;
            logic [55:0] exp_diff_2;
            logic [10:0] exp_exponent_2;
            logic        exp_sign;

            // opa: large normalized number (exponent = 0x410, value = 2^17)
            // opb: small normalized number (exponent = 0x3F0, value = 2^-16)
            // Exponent difference = 0x410 - 0x3F0 = 32
            // Mantissa of opb = 0, implicit bit = 1
            // subtrahend = {1'b1, 52'h0, 2'b00} = 56'h10000000000000
            // Shift right by 32: becomes 0 (since 56 bits, 32 < 56, but wait: 56'h10000000000000 >> 32 = 56'h00000000100000? No, 56 bits: bit 55 is 1, shift right 32 -> bit 23 is 1, not zero.
            // Need larger shift. Let's make exponent diff = 60.
            // opa: exponent = 0x43F (value = 2^64)
            // opb: exponent = 0x3FF (value = 1.0)
            // diff = 63? Actually 0x43F - 0x3FF = 0x40 = 64.
            // subtrahend = 56'h10000000000000 >> 64 = 0.
            // Then special condition: substitute 1.
            // Result: minuend - 1 (with alignment)
            // minuend = {1'b1, 52'h0, 2'b00} = 56'h10000000000000
            // diff = minuend - 1 = 56'h0FFFFFFFFFFFFF
            // Then normalize: shift left 1? Actually MSB becomes 0, need to normalize.
            // But we just check the alignment logic output diff_2 and exponent_2.
            // Let's compute expected:
            // opa = 2^64 (exponent = 0x43F, mantissa = 0)
            // opb = 1.0 (exponent = 0x3FF, mantissa = 0)
            // diff = 2^64 - 1
            // Result exponent = 0x43F, mantissa = all ones, normalized? MSB of diff_2 should be 1.
            // diff_2 = 56'hFFFFFFFFFFFFFF? Wait, 2^64 - 1 = 0xFFFFFFFFFFFFFFFF (64 bits)
            // But diff_2 is 56 bits. Let's see: minuend = 56'h10000000000000 (2^52 in 56-bit? No, 56 bits: bit 55 = 1, rest 0 = 2^55? Wait, 56'h10000000000000 = 1 followed by 55 zeros? No, 56'h1 = 1, 56'h10 = 16. 56'h10000000000000 has bit 52 set? Let's count: 56 bits, hex digits: 14 hex digits. 56'h10000000000000 = 1 followed by 13 zeros? Actually 0x10000000000000 is 13 hex zeros? 0x1 followed by 13 zeros = 14 hex digits = 56 bits. Bit 52? 13*4 = 52. So bit 52 is 1. That's the implicit bit (bit 52). Then bits 51:0 are mantissa, bits 53,54 are the two zero bits appended? Wait, spec says: prepend implicit bit and append two zero bits. So if mantissa is 52 bits, implicit bit makes 53 bits, plus two zeros = 55 bits? But diff_2 is 56 bits. Hmm.
            // Let's re-read: "prepending an implicit leading bit (1 for normalized, 0 for denormalized) to the mantissas and appending two zero bits."
            // Mantissa is 52 bits. Implicit bit -> 53 bits. Append two zeros -> 55 bits. But diff_2 is 56 bits. Maybe there's an extra bit for carry? Or maybe the implicit bit is prepended, then two zeros appended, making 55 bits, but stored in 56-bit register with leading zero? Let's assume the format is: {1'b0, implicit_bit, mantissa, 2'b00}? Or {implicit_bit, mantissa, 2'b00}? 1+52+2=55 bits. 56-bit register could have an extra leading zero.
            // Let's check scenario 1: both_normalized. We expected diff_2 = 56'h10000000000000. That is bit 52 set (0x10_0000_0000_0000). 0x10 is 16, bit 4? Let's compute: 56'h10000000000000 = 1 * 16^13? 16^13 = 2^52. So bit 52 is 1. That matches implicit bit at position 52, with mantissa bits 51:0 = 0, and two zero bits at positions -1 and -2? Actually if implicit bit is at bit 52, then mantissa is bits 51:0, and two zero bits are bits -1 and -2? That doesn't make sense. Maybe the two zero bits are appended at the LSB side, so bits 1:0 are zero. Then implicit bit is at bit 54? 54:2 = mantissa? 52 bits. 54 - 2 + 1 = 53 bits? Let's count: bits 54:2 is 53 bits (54,53,...,2). That's 53 bits. But implicit + mantissa = 53 bits. So bits 54:2 = {implicit, mantissa}. Bits 1:0 = 2'b00. Bit 55 = ? Maybe unused or sign? diff_2 is 56 bits.
            // In scenario 1, expected diff_2 = 56'h10000000000000. In binary: bit 52 = 1, others 0. So bits 54:2 = 53 bits. bit 52 is within 54:2. So implicit bit is at bit 52? That would mean mantissa is bits 51:0, implicit is bit 52, and bits 54:53 are? Maybe the two zero bits are appended at the top? "appending two zero bits" could mean at the MSB side? Usually appending means at the LSB side. But 56'h10000000000000 has zeros at bits 55,54,53, and 1 at bit 52. So maybe the format is: {2'b00, implicit, mantissa}? That would be 2+1+52=55 bits, with bit 55 unused? 56 bits total, maybe bit 55 is always 0.
            // Let's assume the format is: {1'b0, 2'b00, implicit, mantissa}? No, 56'h10000000000000 = bit 52 = 1. So bits 55:53 = 0, bit 52 = 1, bits 51:0 = 0. That is 53 bits of mantissa+implicit starting at bit 52 down to 0? But 52 down to 0 is 53 bits. So implicit is at bit 52, mantissa at bits 51:0. The two zero bits are not visible? Maybe they are at bits 53 and 54? But they are zero in this case. So format could be: {1'b0, 2'b00, implicit, mantissa}? That would be 1+2+1+52 = 56 bits. Bit 55 = 0, bits 54:53 = 2'b00, bit 52 = implicit, bits 51:0 = mantissa. That matches 56'h10000000000000: bit 52=1, others 0. So the two zero bits are at bits 54:53? But they are zero, so it's consistent.
            // For shift_makes_subtrahend_zero: we need to shift the subtrahend right by exponent_diff. If exponent_diff >= 56, the subtrahend becomes zero. Then special condition substitutes 1.
            // Let's set opa exponent = 0x43F (value = 2^64), opb exponent = 0x3FF (value = 1.0). Exponent diff = 0x40 = 64. Shift right by 64 -> zero. Substitute 1.
            // minuend = {1'b0, 2'b00, 1'b1, 52'h0} = 56'h10000000000000 (since opa is normalized, implicit=1, mantissa=0)
            // diff = minuend - 1 = 56'h0FFFFFFFFFFFFF
            // Then normalization: shift left until MSB of diff_2 is 1. The MSB of diff_2 is bit 55? Or bit 52? We need to know the output format of diff_2. The spec says diff_2 is the mantissa part of the subtraction result, adjusted for normalization. It likely has the same format: {1'b0, 2'b00, implicit, mantissa}? But after normalization, the implicit bit might be at a different position? Actually, normalization ensures the MSB of the mantissa is 1, and exponent is adjusted. The output diff_2 probably has the normalized mantissa with the same format: leading zero, two zeros, then the normalized mantissa? Or maybe the two zeros are not present in the output? The spec says diff_2 is the mantissa part, adjusted for normalization. It might be just the 53-bit mantissa (implicit + fraction) zero-extended to 56 bits? Or maybe it's the raw difference before normalization? The spec says: "diff_2: The mantissa part of the subtraction result, adjusted for normalization." And "exponent_2: The exponent part of the subtraction result, adjusted for normalization." So diff_2 is the normalized mantissa.
            // In scenario 1, we expected diff_2 = 56'h10000000000000 for result 0.5. 0.5 = 1.0 * 2^-1. Implicit = 1, mantissa = 0. So diff_2 = 56'h10000000000000. That matches the format {1'b0, 2'b00, 1'b1, 52'h0}. So the output format is the same as the internal minuend/subtrahend format.
            // For shift_makes_subtrahend_zero: minuend = 56'h10000000000000, subtrahend = 1. diff = 56'h0FFFFFFFFFFFFF. Normalize: shift left 1? 56'h0FFFFFFFFFFFFF has MSB at bit 51? Actually 56'h0FFFFFFFFFFFFF = bits 55:52 = 0, bits 51:0 = all ones. So MSB is bit 51. To normalize, we need to shift left until bit 52 is 1. Shift left 1: 56'h1FFFFFFFFFFFFE. Then bit 52 = 1. Exponent decreases by 1. Original exponent = 0x43F. New exponent = 0x43E. diff_2 = 56'h1FFFFFFFFFFFFE? But wait, the two zero bits at bits 54:53? After shift left 1, bit 53 becomes 1? 56'h0FFFFFFFFFFFFF << 1 = 56'h1FFFFFFFFFFFFE. Bits: 55=0, 54=0, 53=1, 52=1, 51:0= all ones except LSB=0. So bit 53 is 1, which is one of the "two zero bits". That might be okay, they are just part of the extended mantissa. The normalized result should have the implicit bit at bit 52? Or maybe the implicit bit is always at bit 52 after normalization? If we shift left 1, bit 52 becomes 1, bit 53 becomes 1. But the format expected might be that the implicit bit is at bit 52. So diff_2 = 56'h1FFFFFFFFFFFFE. Let's check if that makes sense.
            // Actually, let's just compute expected based on the DUT behavior. We'll use a simpler case.
            // Let's use opa = 2.0 (exponent = 0x400), opb = 1.0 (exponent = 0x3FF). Exponent diff = 1.
            // minuend = {1'b0, 2'b00, 1'b1, 52'h0} = 56'h10000000000000 (for 2.0, mantissa=0)
            // subtrahend = {1'b0, 2'b00, 1'b1, 52'h0} = 56'h10000000000000 (for 1.0)
            // Shift subtrahend right by 1: 56'h08000000000000
            // diff = 56'h10000000000000 - 56'h08000000000000 = 56'h08000000000000
            // Normalize: shift left 1? 56'h08000000000000 has MSB at bit 51? Actually 56'h08000000000000 = bit 51 = 1? 0x08 = 8 = 1000 binary, so bit 3 of that hex digit? 56'h08000000000000: the highest hex digit is 0, next is 8. 8 is 1000, so bit 51? Let's count: 56 bits, hex digits 0..13. Digit 13 (highest) = 0, digit 12 = 8. Digit 12 is bits 51:48. So bit 51 = 1. Shift left 1: 56'h10000000000000. Exponent decreases by 1: 0x400 - 1 = 0x3FF. Result = 1.0. diff_2 = 56'h10000000000000, exponent_2 = 0x3FF. That matches scenario 1 but with different inputs.
            // So for shift_makes_subtrahend_zero, we need a case where subtrahend becomes zero and special condition substitutes 1.
            // Let's use opa = 2^64 (exponent = 0x43F), opb = 1.0 (exponent = 0x3FF). Exponent diff = 64.
            // subtrahend = 56'h10000000000000 >> 64 = 0. Special: substitute 1.
            // diff = 56'h10000000000000 - 1 = 56'h0FFFFFFFFFFFFF
            // Normalize: shift left until bit 52 is 1. 56'h0FFFFFFFFFFFFF has bit 51 as MSB. Shift left 1: 56'h1FFFFFFFFFFFFE. bit 52 = 1. Exponent = 0x43F - 1 = 0x43E.
            // So expected: diff_2 = 56'h1FFFFFFFFFFFFE, exponent_2 = 0x43E, sign = 0.
            opa_val = pack_fp64(1'b0, 11'h43F, 52'h0000000000000);
            opb_val = pack_fp64(1'b0, 11'h3FF, 52'h0000000000000);
            exp_diff_2     = 56'h1FFFFFFFFFFFFE;
            exp_exponent_2 = 11'h43E;
            exp_sign       = 1'b0;

            check_alignment("shift_makes_subtrahend_zero", opa_val, opb_val, 3'b000,
                            exp_diff_2, exp_exponent_2, exp_sign);
        end

        // ============================================================
        // Scenario 5: shift_does_not_zero_subtrahend
        // The subtrahend is shifted right but does not become zero.
        // ============================================================
        begin
            logic [63:0] opa_val, opb_val;
            logic [55:0] exp_diff_2;
            logic [10:0] exp_exponent_2;
            logic        exp_sign;

            // opa = 2.0 (exponent = 0x400)
            // opb = 1.5 (exponent = 0x3FF, mantissa = 0x800...)
            // Exponent diff = 1.
            // minuend = 56'h10000000000000
            // subtrahend = {1'b0, 2'b00, 1'b1, 52'h8000000000000} = 56'h18000000000000? Wait, implicit=1, mantissa=0x800... -> {1, 0x800...} = 53 bits. With two zeros appended: {2'b00, 1, 0x800...}? Actually format: {1'b0, 2'b00, implicit, mantissa}? Let's stick to the format from scenario 1: 56'h10000000000000 for implicit=1, mantissa=0. So implicit is at bit 52, mantissa at bits 51:0. For mantissa=0x8000000000000, that is bit 51 = 1. So subtrahend = 56'h18000000000000? 0x18 = 0001 1000 binary. Bits 55:52 = 0? 0x18 is 8+16=24, binary 11000. So bit 54? Let's compute: 56'h18000000000000 = bit 52 = 1 (implicit), bit 51 = 1 (mantissa MSB), others 0. So that's correct.
            // Shift right by 1: 56'h0C000000000000 (0x0C = 12 = 1100 binary, bit 51 = 1, bit 50 = 1).
            // diff = 56'h10000000000000 - 56'h0C000000000000 = 56'h04000000000000 (0x10 - 0x0C = 0x04).
            // 56'h04000000000000 has bit 50 = 1? 0x04 = 0100, so bit 50 = 1. MSB is bit 50.
            // Normalize: shift left 2 to get bit 52 = 1: 56'h10000000000000. Exponent decreases by 2: 0x400 - 2 = 0x3FE.
            // Result = 0.5? 2.0 - 1.5 = 0.5. Yes.
            // Expected: diff_2 = 56'h10000000000000, exponent_2 = 0x3FE, sign = 0.
            opa_val = pack_fp64(1'b0, 11'h400, 52'h0000000000000);
            opb_val = pack_fp64(1'b0, 11'h3FF, 52'h8000000000000);
            exp_diff_2     = 56'h10000000000000;
            exp_exponent_2 = 11'h3FE;
            exp_sign       = 1'b0;

            check_alignment("shift_does_not_zero_subtrahend", opa_val, opb_val, 3'b000,
                            exp_diff_2, exp_exponent_2, exp_sign);
        end

        // All tests passed
        $display("PASS: [REQ_MANTISSA_ALIGNMENT]");
        $finish;
    end

endmodule
