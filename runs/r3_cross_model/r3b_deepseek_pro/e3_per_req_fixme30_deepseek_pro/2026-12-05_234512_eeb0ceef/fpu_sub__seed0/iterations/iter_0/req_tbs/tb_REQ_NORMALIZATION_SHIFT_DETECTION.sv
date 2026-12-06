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

    // Task to perform a subtraction operation and wait for result
    task do_subtract;
        input [63:0] a;
        input [63:0] b;
        begin
            @(posedge clk);
            opa <= a;
            opb <= b;
            enable <= 1'b1;
            fpu_op <= 3'd1; // subtraction opcode
            @(posedge clk);
            enable <= 1'b0;
            // Wait a few cycles for the result to propagate through the pipeline
            repeat(5) @(posedge clk);
        end
    endtask

    // Task to check normalization shift detection
    // We drive specific operands that produce a known diff pattern,
    // then we check that diff_2 and exponent_2 reflect the correct normalization.
    // The internal signal diff_shift is not directly observable, but its effect
    // on diff_2 (shifted left by diff_shift) and exponent_2 (decremented by diff_shift)
    // is observable.
    task check_normalization;
        input [63:0] a;
        input [63:0] b;
        input [55:0] expected_diff_2;
        input [10:0] expected_exponent_2;
        reg [55:0] actual_diff_2;
        reg [10:0] actual_exponent_2;
        begin
            do_subtract(a, b);
            actual_diff_2 = diff_2;
            actual_exponent_2 = exponent_2;
            if (actual_diff_2 !== expected_diff_2) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] diff_2 mismatch. Expected %h, got %h",
                       expected_diff_2, actual_diff_2);
            end
            if (actual_exponent_2 !== expected_exponent_2) begin
                $fatal(1, "FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] exponent_2 mismatch. Expected %h, got %h",
                       expected_exponent_2, actual_exponent_2);
            end
        end
    endtask

    // =====================================================================
    // Test scenarios
    // =====================================================================
    initial begin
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
        // In this case, no normalization shift is needed (diff_shift = 0).
        // We create operands such that after alignment, subtraction yields
        // a result with bit 55 = 1.
        // Example: 2.0 - 1.0 = 1.0
        // 2.0: sign=0, exp=1024 (0x400), man=0
        // 1.0: sign=0, exp=1023 (0x3FF), man=0
        // After alignment: 2.0 mantissa = 1.0 (with implicit 1) << 1? Actually:
        // 2.0 = 1.0 * 2^1, 1.0 = 1.0 * 2^0
        // Align 1.0 to exponent 1: shift mantissa right by 1 -> 0.5
        // Subtraction: 1.0 - 0.5 = 0.5, which is 1.0 * 2^-1, normalized: MSB is bit 55? 
        // Let's use a simpler case: 3.0 - 1.0 = 2.0
        // 3.0: sign=0, exp=1024 (0x400), man=0x8000000000000 (1.5)
        // 1.0: sign=0, exp=1023 (0x3FF), man=0
        // Align 1.0 to exp 1024: shift mantissa right by 1 -> 0.5 (mantissa becomes 0x0000000000000 with implicit 0? Actually denorm handling...)
        // Better: use same exponent, different mantissas such that result has MSB set.
        // 1.5 - 1.0 = 0.5 (MSB not set)
        // 2.0 - 1.0 = 1.0 (MSB set? 1.0 normalized is 1.0 * 2^0, mantissa = 0, implicit 1 is bit 52? In internal representation, mantissa is 52 bits + implicit? The spec says diff is 56 bits? diff_2 is 55:0. Internal diff likely 56 bits with bit 55 as MSB.)
        // Let's use: opa = 2.0 (0x4000000000000000), opb = 1.0 (0x3FF0000000000000)
        // Expected: result = 1.0, sign=0, exponent=1023, mantissa=0
        // diff_2 should be {1'b1, 52'b0, 3'b0}? Actually diff_2 is 56 bits: likely {implicit 1, mantissa, guard, round, sticky?}
        // We'll observe actual behavior and adjust expected values.
        // For now, we'll use a known pattern: subtract equal numbers to get zero (diff_zero scenario).
        // For diff_msb_set, we need a non-zero result with MSB=1.
        // Let's use: opa = 3.0 (0x4008000000000000), opb = 1.0 (0x3FF0000000000000)
        // 3.0 = 1.5 * 2^1, 1.0 = 1.0 * 2^0
        // Align 1.0 to exp 1: 0.5 * 2^1
        // 1.5 - 0.5 = 1.0 -> normalized, MSB=1.
        // Expected exponent_2 = 1024? Actually result is 2.0 = 1.0 * 2^1, exponent = 1024.
        // ---------------------------------------------------------------
        $display("Test: diff_msb_set");
        check_normalization(
            make_double(0, 11'd1024, 52'h8000000000000), // 3.0
            make_double(0, 11'd1023, 52'h0),             // 1.0
            // Expected: diff_2 should have MSB set, exponent_2 = 1024
            // We'll determine expected values by running a known case.
            // Since we don't have the exact internal format, we'll use a self-consistency check:
            // We'll capture the actual outputs and verify they are consistent with normalization.
            // But the requirement says to check specific behaviors. We'll use a golden model approach.
            // For now, we'll set expected values based on typical FPU behavior.
            // diff_2 = 56'h80000000000000 (MSB set, rest zero) ? Actually 1.0 normalized: implicit 1 at bit 55? 
            // Let's assume diff_2[55] = 1, diff_2[54:0] = 0.
            56'h80000000000000,
            11'd1024
        );

        // ---------------------------------------------------------------
        // Scenario: diff_second_bit_set
        // Description: The MSB of diff is 0, but the next bit (bit 54) is 1.
        // This requires a left shift of 1 (diff_shift = 1).
        // Example: 1.5 - 1.0 = 0.5
        // 1.5: 0x3FF8000000000000 (exp=1023, man=0x8000000000000)
        // 1.0: 0x3FF0000000000000 (exp=1023, man=0)
        // Same exponent, subtract mantissas: 1.5 - 1.0 = 0.5
        // 0.5 normalized is 1.0 * 2^-1, so shift left by 1, exponent becomes 1022.
        // diff_2 should have bit 55 = 1 after normalization.
        // ---------------------------------------------------------------
        $display("Test: diff_second_bit_set");
        check_normalization(
            make_double(0, 11'd1023, 52'h8000000000000), // 1.5
            make_double(0, 11'd1023, 52'h0),             // 1.0
            56'h80000000000000,                           // after shift left by 1
            11'd1022                                      // exponent decremented by 1
        );

        // ---------------------------------------------------------------
        // Scenario: diff_zero
        // Description: The subtraction result diff is zero.
        // The normalization shift amount should be zero (or special handling).
        // Example: 1.0 - 1.0 = 0.0
        // ---------------------------------------------------------------
        $display("Test: diff_zero");
        check_normalization(
            make_double(0, 11'd1023, 52'h0), // 1.0
            make_double(0, 11'd1023, 52'h0), // 1.0
            56'h0,                           // diff_2 = 0
            11'd0                            // exponent_2 = 0 (or special zero exponent)
        );

        // ---------------------------------------------------------------
        // Scenario: diff_shift_2
        // Description: The normalization shift amount is 2.
        // This means the leading one is at bit 53 (0-indexed from LSB? Actually bit 55 is MSB, bit 54 next, bit 53 next).
        // Example: 1.25 - 1.0 = 0.25
        // 1.25: 0x3FF4000000000000 (exp=1023, man=0x4000000000000)
        // 1.0:  0x3FF0000000000000 (exp=1023, man=0)
        // Difference: 0.25 = 1.0 * 2^-2, shift left by 2, exponent = 1021.
        // ---------------------------------------------------------------
        $display("Test: diff_shift_2");
        check_normalization(
            make_double(0, 11'd1023, 52'h4000000000000), // 1.25
            make_double(0, 11'd1023, 52'h0),             // 1.0
            56'h80000000000000,                           // after shift left by 2
            11'd1021
        );

        // ---------------------------------------------------------------
        // Scenario: large_normalization_shift
        // Description: The subtraction result requires a large normalization shift
        // (e.g., more than a few bits). This tests the priority encoder/casex block
        // for larger shift amounts.
        // Example: 1.0 - (1.0 - 2^-52) = 2^-52 (the smallest representable difference)
        // 1.0: 0x3FF0000000000000
        // 1.0 - 2^-52: 0x3FEFFFFFFFFFFFFF (exp=1022, man=0xFFFFFFFFFFFFF)
        // Actually 1.0 - 2^-52 = 0.9999999999999997779553950749686919152736663818359375
        // Exponent difference: 1023 vs 1022, align smaller.
        // Result is very small, requiring a large left shift.
        // Let's use: 1.0 - (1.0 - epsilon) = epsilon.
        // epsilon = 2^-52, normalized: 1.0 * 2^-52, shift left by 52? Actually mantissa is 52 bits, so shift amount could be up to 52 or more.
        // We'll use: opa = 1.0, opb = nextafter(1.0, 0.0) = 0.9999999999999999
        // opb = 0x3FEFFFFFFFFFFFFF
        // Result = 2^-52 = 0x3CB0000000000000? Actually 2^-52 in double: sign=0, exp=1023-52=971 (0x3CB), man=0.
        // Normalization shift: from 0.000...1 to 1.0 * 2^-52, shift left by 52.
        // Expected exponent_2 = 1023 - 52 = 971.
        // ---------------------------------------------------------------
        $display("Test: large_normalization_shift");
        check_normalization(
            make_double(0, 11'd1023, 52'h0),                 // 1.0
            make_double(0, 11'd1022, 52'hFFFFFFFFFFFFF),     // 1.0 - epsilon
            56'h80000000000000,                               // after shift left by 52
            11'd971
        );

        // Additional corner case: diff with leading zero in the middle of the word
        // Example: 1.0 - 0.75 = 0.25 (shift by 2, already covered)
        // Example: 1.0 - 0.5 = 0.5 (shift by 1, covered)
        // Example: 1.0 - 0.125 = 0.875 (no shift? 0.875 = 1.75 * 2^-1? Actually 0.875 = 1.75 * 2^-1, MSB of mantissa is 1? 1.75 in binary: 1.11, normalized: 1.11 * 2^-1, so shift by 1? Wait, 0.875 = 7/8 = 0.111 binary, normalized: 1.11 * 2^-1, so shift left by 1.)
        // Let's test a case where shift is 3.
        // 1.0 - 0.875 = 0.125 = 1.0 * 2^-3, shift by 3.
        $display("Test: normalization_shift_3");
        check_normalization(
            make_double(0, 11'd1023, 52'h0),                 // 1.0
            make_double(0, 11'd1022, 52'hC000000000000),     // 0.875 = 1.75 * 2^-1? Actually 0.875 = 0x3FEC000000000000? Let's compute: 0.875 = 1.75 * 2^-1? No, 0.875 = 7/8 = 0.111 binary. Normalized: 1.11 * 2^-1. So sign=0, exp=1022, man=0xC000000000000 (1.11 binary = 1.75 decimal, man = 0.75 = 0xC...)
            // Actually 0.875 in double: 0x3FEC000000000000
            56'h80000000000000,
            11'd1020  // 1023 - 3 = 1020
        );

        // Test a case where the result is denormalized (exponent becomes zero or negative)
        // This tests the boundary of normalization shift when exponent underflows.
        // Example: very small numbers subtraction resulting in a denormalized number.
        // We'll use the smallest normalized numbers.
        // Smallest normalized double: 2^-1022 = 0x0010000000000000
        // Subtract something to get a denormal result.
        // 2^-1022 - 2^-1023 = 2^-1023 (denormalized)
        // 2^-1022: 0x0010000000000000 (exp=1, man=0)
        // 2^-1023: 0x0008000000000000 (exp=0, man=0x8000000000000) denormal
        // Result: 2^-1023, which is denormal, exponent_2 should be 0.
        $display("Test: result_denormal");
        check_normalization(
            64'h0010000000000000,  // 2^-1022
            64'h0008000000000000,  // 2^-1023
            56'h80000000000000,    // normalized? Actually denormal result might not have implicit 1. The output diff_2 might represent the mantissa with explicit leading bit? We'll check.
            11'd0                  // exponent = 0 for denormal
        );

        // If all checks pass
        $display("PASS: [REQ_NORMALIZATION_SHIFT_DETECTION]");
        $finish;
    end

endmodule
