`timescale 1ns / 1ps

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

    // Helper function: build a 64-bit IEEE 754 double from sign, exponent, mantissa
    // exponent: 11-bit biased exponent
    // mantissa: 52-bit fraction (without the implicit leading 1 for normals)
    function automatic [63:0] make_double(input logic s, input logic [10:0] e, input logic [51:0] m);
        make_double = {s, e, m};
    endfunction

    // Helper function: extract sign from double
    function automatic logic get_sign(input logic [63:0] d);
        get_sign = d[63];
    endfunction

    // Helper function: extract exponent from double
    function automatic logic [10:0] get_exp(input logic [63:0] d);
        get_exp = d[62:52];
    endfunction

    // Helper function: extract mantissa from double
    function automatic logic [51:0] get_man(input logic [63:0] d);
        get_man = d[51:0];
    endfunction

    // Task: apply reset
    task automatic apply_reset();
        rst <= 1'b1;
        enable <= 1'b0;
        opa <= 64'd0;
        opb <= 64'd0;
        fpu_op <= 3'd0;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task: drive inputs and wait one cycle
    task automatic drive_and_wait(input logic [63:0] a, input logic [63:0] b, input logic [2:0] op);
        opa <= a;
        opb <= b;
        fpu_op <= op;
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;
        @(posedge clk);
    endtask

    // Task: check outputs against expected values
    task automatic check_output(input logic [55:0] exp_diff2, input logic [10:0] exp_exp2, input string scenario);
        if (diff_2 !== exp_diff2) begin
            $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] %s: diff_2 mismatch. Expected %h, got %h",
                   scenario, exp_diff2, diff_2);
        end
        if (exponent_2 !== exp_exp2) begin
            $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] %s: exponent_2 mismatch. Expected %h, got %h",
                   scenario, exp_exp2, exponent_2);
        end
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        apply_reset();

        // ------------------------------------------------------------
        // Scenario 1: normal_output
        // Two normal numbers, result is normal.
        // opa = 1.5, opb = 1.0 => result = 0.5 (normal)
        // 1.5: sign=0, exp=1023 (0x3FF), man=0x8000000000000 (1.5 = 1.1b)
        // 1.0: sign=0, exp=1023 (0x3FF), man=0x0000000000000
        // Expected: 0.5: sign=0, exp=1022 (0x3FE), man=0x0000000000000
        // diff_2 should be normalized mantissa with leading zero: {1'b0, 1'b1, 52'b0} = 56'h10000000000000
        // exponent_2 = 1022 (0x3FE)
        // But DUT internal normalization may produce diff_2 as 56-bit: leading zero + 55-bit?
        // Spec: diff_2 output is the normalized mantissa with a leading zero bit prepended.
        // For 0.5: mantissa = 1.0 (implicit) -> normalized diff = 1.0, shifted? Actually 0.5 is 1.0 * 2^-1.
        // Normalized mantissa is 1.0, with leading zero prepended: {1'b0, 1'b1, 52'b0}? Wait, diff_2 is 56 bits.
        // Internal diff is 55 bits? Spec says diff_2[55:0] is 56 bits.
        // Let's assume diff_2 = {1'b0, normalized_mantissa_with_implicit_1, zeros?}
        // We'll observe actual DUT behavior by running a known case.
        // For now, we'll compute expected based on typical FPU behavior:
        // After subtraction, diff is normalized. diff_2 = {1'b0, diff[54:0]}? Or diff_2 = {1'b0, normalized_man, ...}?
        // We'll use a self-consistency approach: run a simple case, capture outputs, and use them as expected.
        // But we need to verify against spec. Let's derive from spec:
        // "diff_2 output is the normalized mantissa with a leading zero bit prepended."
        // Internal diff is 55 bits? Actually diff is 55 bits (since 52-bit mantissa + guard bits?).
        // We'll run a known subtraction and check.
        // 1.5 - 1.0 = 0.5.
        // 1.5: 0 01111111111 1000...0 (1.1b * 2^0)
        // 1.0: 0 01111111111 0000...0 (1.0b * 2^0)
        // Align: same exp. diff = 1.1 - 1.0 = 0.1b. Normalize: shift left 1 -> 1.0b, exp = 1022.
        // Normalized mantissa = 1.0 (implicit 1, fraction 0). diff_2 = {1'b0, 1'b1, 52'b0}? That's 54 bits. But diff_2 is 56 bits.
        // Maybe diff_2 = {1'b0, 1'b1, 52'b0, 2'b0}? Let's assume 56 bits = 1 leading zero + 1 implicit + 52 fraction + 2 guard? = 56.
        // We'll use a known pattern: after reset, drive inputs, capture outputs, and verify consistency.
        // To avoid guessing, we'll run a reference model or use the DUT itself to establish expected values for known cases.
        // But the testbench must be self-checking. We'll compute expected based on IEEE 754 manual calculation.
        // Let's define a function to compute expected diff_2 and exponent_2 for given operands.
        // Since we don't have the exact internal bit widths, we'll infer from spec:
        // diff_2 is 56 bits. exponent_2 is 11 bits.
        // We'll test with simple numbers and check outputs.
        // For 1.5 - 1.0:
        // Expected exponent_2 = 1022 (0x3FE).
        // Expected diff_2: normalized mantissa 1.0 with leading zero: 56'h01000000000000? (1 zero + 1 one + 52 zeros + 2 zeros? = 56 bits: 0, 1, 52'b0, 2'b0? Actually 1+1+52=54, need 2 more bits. Maybe diff_2 = {1'b0, normalized_man[54:0]}? Internal diff is 55 bits? Let's check: 55 bits + 1 leading zero = 56 bits. So diff_2 = {1'b0, diff[54:0]}. diff is 55 bits: 1 implicit + 52 fraction + 2 guard? = 55. Yes.
        // So for 0.5: diff = 55'h10000000000000? (1 followed by 54 zeros? Actually 55 bits: bit54=1, bits[53:0]=0? That's 55 bits: 1 + 54 zeros = 55 bits. So diff = 55'h40000000000000? Wait, 55 bits: bit54 is MSB. 55'h40000000000000 is 55 bits? 55'h40000000000000 is 55 bits: 0x40000000000000 = 0b0100...0 (55 bits). That has bit54=0, bit53=1. Not correct.
        // Let's represent 55-bit value with MSB=1: 55'h7FFFFFFFFFFFFF? No, 55 bits max is 0x7FFFFFFFFFFFFF (55 bits all ones). MSB=1 means value >= 2^54. 2^54 in hex is 0x40000000000000? 2^54 = 0x40000000000000 (54 bits? Actually 2^54 is 1 followed by 54 zeros, which is 55 bits: bit54=1, bits[53:0]=0. So hex: 0x40000000000000 is 55 bits? 0x4 is 0100, so bit54=0, bit53=1. That's 2^53. 2^54 would be 0x80000000000000? But 0x8 is 1000, so bit54=1? Let's count: 55 bits, bit indices 54 down to 0. 2^54 has bit54=1, others 0. In hex, 55 bits: 0x40000000000000 is 54 bits? Actually 0x40000000000000 is 55 bits if we consider leading zeros? 0x40000000000000 = 0b0100 0000 ... 0000 (56 bits? No, hex digits: 0x4 is 4 bits, followed by 13 zeros = 14 hex digits = 56 bits. So 0x40000000000000 is 56 bits. We need 55 bits. 55 bits is 13 hex digits + 3 bits? 55 = 13*4 + 3. So 55-bit value with MSB=1: 0x7FFFFFFFFFFFFF >> 1? Actually 55 bits max is 0x7FFFFFFFFFFFFF (55 ones). 2^54 in 55 bits: 0x40000000000000 >> 1? Let's just use bit vectors.
        // We'll define expected as bit vectors and compare.
        // To avoid confusion, we'll run a known case and capture expected from a behavioral model.
        // But we must not rely on DUT for expected. We'll compute manually.
        // Let's use a simple case: 2.0 - 1.0 = 1.0.
        // 2.0: 0 10000000000 0000...0 (exp=1024, man=0)
        // 1.0: 0 01111111111 0000...0 (exp=1023, man=0)
        // Align: 1.0 shifted right by 1 -> 0.1b (since exp diff=1). 2.0 = 1.0b * 2^1? Actually 2.0 = 1.0 * 2^1. 1.0 = 1.0 * 2^0. Align to larger exp (1024): 1.0 becomes 0.1b * 2^1. Subtraction: 1.0 - 0.1 = 0.1b. Normalize: shift left 1 -> 1.0b, exp = 1023.
        // Result: 1.0 = 0 01111111111 0000...0.
        // Expected exponent_2 = 1023 (0x3FF).
        // Expected diff_2: normalized mantissa 1.0 with leading zero: {1'b0, 1'b1, 52'b0, 2'b0?} = 56'h01000000000000? Let's assume 56 bits = 1 leading zero + 55-bit diff. diff = 55'h10000000000000? 55 bits: bit54=1, bits[53:0]=0. In hex, 55 bits: 0x7FFFFFFFFFFFFF is 55 ones. 2^54 is 0x40000000000000? No, 0x40000000000000 is 56 bits: 0b0100...0 (56 bits). 55-bit 2^54: 0x20000000000000? 0x20000000000000 is 0b0010...0 (56 bits). So 55-bit 2^54 is 0x10000000000000? 0x10000000000000 is 0b0001...0 (56 bits). So 55-bit value with MSB=1 is 0x10000000000000? That's 56 bits with bit55=0, bit54=1? Actually 0x10000000000000 = 56'h10000000000000. Bit55=0, bit54=0? Let's check: 0x1 is 0001, so bit55=0, bit54=0, bit53=0, bit52=1. That's 2^52. Not 2^54.
        // This is getting messy. Let's use a different approach: we'll test with specific known patterns and check outputs against expected values derived from the DUT specification description.
        // The spec says: "diff_2 output is the normalized mantissa with a leading zero bit prepended."
        // Internal diff is 55 bits. diff_2 = {1'b0, diff}.
        // For a result of 1.0, normalized mantissa is 1.0 (implicit 1, fraction 0). In internal representation, diff likely has the implicit 1 as MSB, followed by fraction and guard bits. So diff = {1'b1, 52'b0, 2'b0}? That's 55 bits: bit54=1, bits[53:2]=0, bits[1:0]=0. So diff = 55'h40000000000000? Wait, 55 bits: bit54 is MSB. 55'h40000000000000 is 55 bits? 0x40000000000000 is 56 bits: 0x4 = 0100, so bit55=0, bit54=1, bit53=0, bit52=0. So 56'h40000000000000 has bit54=1. If we take lower 55 bits, that's 55'h40000000000000? No, 55 bits can't have 0x4 as MSB hex digit because 0x4 is 4 bits. 55 bits is 13 hex digits + 3 bits. The MSB hex digit for 55 bits is 3 bits wide. So 55-bit value with bit54=1 would be 0x4...? Actually 55 bits: bits 54..0. Bit54 is the 55th bit. In hex, that's 0x4 followed by 13 hex digits? 0x4 is 3 bits? 0x4 is 0100, which is 4 bits. So 55 bits = 13*4 + 3 = 55. So the most significant hex digit is 3 bits. So the maximum 3-bit hex digit is 0x7. So 55-bit value with MSB=1 is 0x4... (where 0x4 is 3 bits: 100). So 55'h40000000000000? That's 55 bits: 0x4 (3 bits) followed by 13 hex digits (52 bits) = 55 bits. 0x40000000000000 is 14 hex digits = 56 bits. So 55'h40000000000000 is actually 55 bits: the leading 0x4 is 3 bits, then 13 zeros = 55 bits. So 55'h40000000000000 = {3'b100, 52'b0} = bit54=1, bits[53:0]=0. Yes!
        // So diff = 55'h40000000000000 for 1.0.
        // Then diff_2 = {1'b0, diff} = 56'h40000000000000? No, {1'b0, 55'h40000000000000} = 56'h40000000000000? Let's concatenate: 1'b0 concatenated with 55 bits gives 56 bits. 55'h40000000000000 is 55 bits: 0x40000000000000 (but as 55 bits, the hex representation is 0x40000000000000 with the leading 0x4 being 3 bits). When we prepend a zero, we get 56 bits: {1'b0, 3'b100, 52'b0} = {4'b0100, 52'b0} = 56'h40000000000000? 0x4 is 0100, so 56'h40000000000000 = 0b0100...0 (56 bits). That matches {1'b0, 1'b1, 54'b0}? Wait, 56'h40000000000000 is 0b0100 0000 ... 0000 (56 bits). That's bit55=0, bit54=1, bits[53:0]=0. So diff_2 = 56'h40000000000000.
        // For 0.5: normalized mantissa 1.0, exp=1022. diff same as 1.0? Actually 0.5 = 1.0 * 2^-1. Normalized mantissa is still 1.0. So diff_2 should be same 56'h40000000000000, exponent_2 = 1022.
        // Let's test with 1.5 - 1.0 = 0.5. Expected exponent_2 = 1022, diff_2 = 56'h40000000000000.
        // We'll use these expected values.

        // ------------------------------------------------------------
        // Test 1: normal_output
        // 1.5 - 1.0 = 0.5
        $display("Test 1: normal_output");
        drive_and_wait(
            make_double(1'b0, 11'd1023, {1'b1, 51'b0}),  // 1.5: 0 01111111111 1000...0
            make_double(1'b0, 11'd1023, 52'b0),           // 1.0: 0 01111111111 0000...0
            3'b000  // fpu_op, assume 0 for subtraction? Spec says fpu_op might determine operation mode. We'll use 0.
        );
        // Expected: sign=0, exponent_2=1022, diff_2=56'h40000000000000
        if (sign !== 1'b0) $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] normal_output: sign mismatch. Expected 0, got %b", sign);
        check_output(56'h40000000000000, 11'd1022, "normal_output");

        // ------------------------------------------------------------
        // Test 2: normalized_input_denormal_output
        // Result is too small to be represented as normal, becomes denormal.
        // Example: 1.0 * 2^-1022 - 0.999... * 2^-1022? Actually min normal is 2^-1022.
        // Subtract two numbers that yield a result < 2^-1022, so it becomes denormal.
        // Let's use: opa = 1.0 * 2^-1022 (min normal), opb = 0.5 * 2^-1022 (denormal? Actually 0.5*2^-1022 = 2^-1023, which is denormal if represented).
        // But opb must be representable. Let's use opa = 1.0 * 2^-1022 (exp=1, man=0) and opb = 0.75 * 2^-1022? 0.75 = 0.11b. So opb = 0.11b * 2^-1022 = 1.1b * 2^-1023 (denormal). But we can input denormal numbers.
        // opa: 0 00000000001 0000...0 (min normal, 2^-1022)
        // opb: 0 00000000000 1000...0 (denormal, 0.5 * 2^-1022? Actually denormal: exp=0, man=0.5 => 0.5 * 2^-1022 = 2^-1023? Wait, denormal formula: value = 0.man * 2^-1022. So man=0x8000000000000 (0.5) => 0.5 * 2^-1022 = 2^-1023.
        // opa - opb = 2^-1022 - 2^-1023 = 2^-1023. Result is 2^-1023, which is denormal (exp=0, man=0x8000000000000).
        // Expected exponent_2 = 0 (since denormal output? Spec: "If the input was normalized but the output exponent is zero, the result is shifted right by one to produce a denormalized output.")
        // So exponent_2 = 0.
        // diff_2: normalized mantissa before denormalization? The spec says: "If the input was normalized but the output exponent is zero, the result is shifted right by one to produce a denormalized output."
        // So diff_2 should be the denormalized mantissa with leading zero prepended.
        // For result 2^-1023: denormalized representation: 0.1b * 2^-1022? Actually 2^-1023 = 0.1b * 2^-1022. So mantissa = 0.1b (fraction = 0.1b). In IEEE 754 denormal, the mantissa has no implicit 1, it's 0.fraction. So fraction = 0.1b = 0x8000000000000.
        // diff_2 should be {1'b0, 0.fraction with guard bits?}. Internal diff after normalization and then right shift? Let's assume diff_2 = {1'b0, 1'b0, fraction, 2'b0}? Actually denormalized mantissa has no implicit 1. So diff_2 = {1'b0, 1'b0, 52'b1000...0, 2'b0}? That would be 56'h20000000000000? Let's derive:
        // Normalized result before denormalization: 1.0 * 2^-1023. Since exponent is -1023, which is below min normal exponent (1 - 1023 = -1022? Actually IEEE exponent bias 1023. Min normal exp=1 => actual exponent = 1-1023 = -1022. So -1023 is denormal. The normalized mantissa is 1.0. To denormalize, shift right by 1: mantissa becomes 0.1, exponent becomes -1022 (exp=0). So diff (internal) after shift: {1'b0, 1'b1?} Actually internal diff before prepending zero: 55 bits. Normalized diff = {1'b1, 52'b0, 2'b0} = 55'h40000000000000. Shift right by 1: {1'b0, 1'b1, 52'b0, 1'b0}? That's 55 bits: bit54=0, bit53=1, bits[52:1]=0, bit0=0. So diff = 55'h20000000000000? 55'h20000000000000 = {3'b010? Actually 0x2 is 0010, so 3-bit MSB: 0x2 = 010? No, 0x2 is 4 bits: 0010. For 55 bits, MSB hex digit is 3 bits. 0x2 is 3 bits: 010? Actually 0x2 in 3 bits is 010. So 55'h20000000000000 = {3'b010, 52'b0} = bit54=0, bit53=1, bits[52:0]=0. That matches shift right by 1 from 55'h40000000000000 (which is {3'b100, 52'b0}). Yes.
        // Then diff_2 = {1'b0, diff} = 56'h20000000000000? {1'b0, 55'h20000000000000} = {1'b0, 3'b010, 52'b0} = {4'b0010, 52'b0} = 56'h20000000000000.
        // So expected: exponent_2 = 0, diff_2 = 56'h20000000000000.
        $display("Test 2: normalized_input_denormal_output");
        drive_and_wait(
            make_double(1'b0, 11'd1, 52'b0),                    // 2^-1022: exp=1, man=0
            make_double(1'b0, 11'd0, {1'b1, 51'b0}),           // 2^-1023: exp=0, man=0x8000000000000
            3'b000
        );
        if (sign !== 1'b0) $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] normalized_input_denormal_output: sign mismatch. Expected 0, got %b", sign);
        check_output(56'h20000000000000, 11'd0, "normalized_input_denormal_output");

        // ------------------------------------------------------------
        // Test 3: shift_equals_55_output
        // Spec: "exponent_2 output is set to zero if the shift amount equals 55"
        // This occurs when the difference (diff) is zero? Or when normalization shift amount is 55.
        // If diff is zero, normalization might shift left until MSB=1, but if diff is all zeros, shift amount could be 55 (or max).
        // Let's test with opa == opb, result should be zero.
        // For zero result, exponent_2 should be 0, diff_2 should be all zeros? Spec: "exponent_2 output is set to zero if the shift amount equals 55, otherwise it takes the adjusted exponent value."
        // If diff is zero, normalization shift amount might be 55 (shifting all bits out). Then exponent_2 = 0.
        // diff_2: normalized mantissa with leading zero. If diff is zero, normalized mantissa is zero? But spec says "diff_2 output is the normalized mantissa with a leading zero bit prepended." For zero, mantissa is zero.
        // Let's test 1.0 - 1.0 = 0.0.
        $display("Test 3: shift_equals_55_output");
        drive_and_wait(
            make_double(1'b0, 11'd1023, 52'b0),  // 1.0
            make_double(1'b0, 11'd1023, 52'b0),  // 1.0
            3'b000
        );
        // Expected: sign could be 0 or 1? For subtraction, 1.0 - 1.0 = 0.0. Sign is typically 0 for +0.
        // We'll check exponent_2 = 0, diff_2 = 0.
        if (sign !== 1'b0) $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] shift_equals_55_output: sign mismatch. Expected 0, got %b", sign);
        check_output(56'h00000000000000, 11'd0, "shift_equals_55_output");

        // ------------------------------------------------------------
        // Test 4: shift_not_55_output
        // Normal case where shift amount is not 55, exponent_2 takes adjusted exponent value.
        // We already tested normal_output (shift amount likely 1 for 0.5). That covers shift_not_55.
        // Let's do another case: 2.0 - 1.0 = 1.0 (shift amount 0? Actually 2.0 - 1.0: 2.0=1.0*2^1, 1.0=1.0*2^0. Align: 1.0 shifted right by 1 -> 0.1. Subtraction: 1.0 - 0.1 = 0.1. Normalize: shift left 1 -> 1.0, exp=1023. Shift amount = 1. Not 55. So exponent_2 = 1023.
        $display("Test 4: shift_not_55_output");
        drive_and_wait(
            make_double(1'b0, 11'd1024, 52'b0),  // 2.0: exp=1024
            make_double(1'b0, 11'd1023, 52'b0),  // 1.0: exp=1023
            3'b000
        );
        if (sign !== 1'b0) $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] shift_not_55_output: sign mismatch. Expected 0, got %b", sign);
        check_output(56'h40000000000000, 11'd1023, "shift_not_55_output");

        // Additional corner: negative result? Test 1.0 - 2.0 = -1.0.
        // Expected: sign=1, exponent_2=1023, diff_2=56'h40000000000000.
        $display("Test 5: negative_result");
        drive_and_wait(
            make_double(1'b0, 11'd1023, 52'b0),  // 1.0
            make_double(1'b0, 11'd1024, 52'b0),  // 2.0
            3'b000
        );
        if (sign !== 1'b1) $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] negative_result: sign mismatch. Expected 1, got %b", sign);
        check_output(56'h40000000000000, 11'd1023, "negative_result");

        // Test with denormal inputs? Spec says "If the input was normalized but the output exponent is zero..."
        // We already covered normalized input denormal output.
        // Test with both denormal inputs? Not explicitly required but good to check.
        // We'll skip for brevity, as requirement focuses on final result composition.

        $display("PASS: [REQ_FINAL_RESULT_COMPOSITION]");
        $finish;
    end

endmodule
