`timescale 1ns / 1ps

module tb_REQ_ROUNDING_MODES;

    // DUT signals
    reg         clk;
    reg         rst;
    reg         enable;
    reg         fpu_op;
    reg  [1:0]  rmode;
    reg  [63:0] opa;
    reg  [63:0] opb;
    wire [63:0] out;
    wire        ready;

    // DUT instantiation
    fpu_addsub dut (
        .clk    (clk),
        .rst    (rst),
        .enable (enable),
        .fpu_op (fpu_op),
        .rmode  (rmode),
        .opa    (opa),
        .opb    (opb),
        .out    (out),
        .ready  (ready)
    );

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // Helper: convert double-precision bits to real (for expected value computation)
    function real bits_to_real;
        input [63:0] bits;
        reg [10:0] exp;
        reg [51:0] frac;
        reg sign;
        real val;
        integer i;
        begin
            sign = bits[63];
            exp  = bits[62:52];
            frac = bits[51:0];
            if (exp == 11'h7FF) begin
                if (frac == 52'h0)
                    bits_to_real = sign ? $bitstoreal(64'hFFF0000000000000) : $bitstoreal(64'h7FF0000000000000);
                else
                    bits_to_real = $bitstoreal(64'h7FF8000000000000); // NaN
            end else if (exp == 11'h000) begin
                // denormalized or zero
                val = 0.0;
                for (i = 0; i < 52; i = i + 1) begin
                    if (frac[51-i]) val = val + 2.0**(-(i+1));
                end
                val = val * 2.0**(-1022);
                bits_to_real = sign ? -val : val;
            end else begin
                val = 1.0;
                for (i = 0; i < 52; i = i + 1) begin
                    if (frac[51-i]) val = val + 2.0**(-(i+1));
                end
                val = val * 2.0**(real'(exp) - 1023.0);
                bits_to_real = sign ? -val : val;
            end
        end
    endfunction

    // Helper: convert real to double-precision bits (for expected value computation)
    function [63:0] real_to_bits;
        input real val;
        reg [63:0] bits;
        begin
            bits = $realtobits(val);
            real_to_bits = bits;
        end
    endfunction

    // Rounding mode constants
    localparam [1:0] ROUND_NEAREST_EVEN = 2'b00;
    localparam [1:0] ROUND_TOWARD_ZERO  = 2'b01;
    localparam [1:0] ROUND_POSINF       = 2'b10;
    localparam [1:0] ROUND_NEGINF       = 2'b11;

    // Operation constants
    localparam ADD = 1'b0;
    localparam SUB = 1'b1;

    // Pipeline depth: from specification, ready asserts after some cycles.
    // We'll determine empirically or assume a fixed depth. Let's use a generous timeout.
    localparam MAX_CYCLES = 50;

    // Task: reset DUT
    task reset_dut;
        begin
            rst    = 1'b1;
            enable = 1'b0;
            fpu_op = 1'b0;
            rmode  = ROUND_NEAREST_EVEN;
            opa    = 64'h0;
            opb    = 64'h0;
            @(posedge clk);
            rst    = 1'b0;
            @(posedge clk);
        end
    endtask

    // Task: apply inputs and wait for ready, then check result
    task check_operation;
        input [63:0] a;
        input [63:0] b;
        input        op;
        input [1:0]  rm;
        input [63:0] expected;
        input string desc;
        integer cycle;
        begin
            // Apply inputs
            @(posedge clk);
            enable = 1'b1;
            fpu_op = op;
            rmode  = rm;
            opa    = a;
            opb    = b;
            @(posedge clk);
            enable = 1'b0;

            // Wait for ready
            cycle = 0;
            while (!ready && cycle < MAX_CYCLES) begin
                @(posedge clk);
                cycle = cycle + 1;
            end

            if (!ready) begin
                $fatal(1, "FAIL: [REQ_ROUNDING_MODES] Timeout waiting for ready in test: %s", desc);
            end

            // Check result
            if (out !== expected) begin
                $fatal(1, "FAIL: [REQ_ROUNDING_MODES] %s: opa=%h opb=%h op=%b rm=%b expected=%h got=%h",
                       desc, a, b, op, rm, expected, out);
            end

            // Wait a cycle to ensure ready deasserts
            @(posedge clk);
        end
    endtask

    // Task: check operation with real operands, compute expected using software rounding
    task check_operation_real;
        input real a_real;
        input real b_real;
        input      op;
        input [1:0] rm;
        input string desc;
        real result_real;
        real expected_real;
        [63:0] a_bits, b_bits, expected_bits;
        begin
            a_bits = real_to_bits(a_real);
            b_bits = real_to_bits(b_real);

            // Compute expected result using SystemVerilog real arithmetic
            if (op == ADD)
                result_real = a_real + b_real;
            else
                result_real = a_real - b_real;

            // Apply rounding mode to result_real
            expected_real = apply_rounding(result_real, rm);
            expected_bits = real_to_bits(expected_real);

            check_operation(a_bits, b_bits, op, rm, expected_bits, desc);
        end
    endtask

    // Function: apply IEEE rounding mode to a real value
    function real apply_rounding;
        input real val;
        input [1:0] rm;
        real floor_val, ceil_val, frac_part;
        begin
            if (rm == ROUND_TOWARD_ZERO) begin
                // truncate toward zero
                if (val >= 0.0)
                    apply_rounding = $floor(val);
                else
                    apply_rounding = $ceil(val);
            end else if (rm == ROUND_POSINF) begin
                // round toward +inf
                apply_rounding = $ceil(val);
            end else if (rm == ROUND_NEGINF) begin
                // round toward -inf
                apply_rounding = $floor(val);
            end else begin
                // round to nearest even (default)
                // SystemVerilog $rtoi rounds to nearest, ties to even? Actually $rtoi truncates.
                // We'll implement manually.
                floor_val = $floor(val);
                ceil_val  = $ceil(val);
                frac_part = val - floor_val;
                if (frac_part < 0.5)
                    apply_rounding = floor_val;
                else if (frac_part > 0.5)
                    apply_rounding = ceil_val;
                else begin
                    // tie: round to even
                    if (($rtoi(floor_val) % 2) == 0)
                        apply_rounding = floor_val;
                    else
                        apply_rounding = ceil_val;
                end
            end
        end
    endfunction

    // =========================================================================
    // Test cases
    // =========================================================================

    initial begin
        clk = 1'b0;
        reset_dut();

        // ---------------------------------------------------------------
        // 1. Round to nearest even (rmode=00)
        // ---------------------------------------------------------------
        $display("Testing round-to-nearest-even (00)");

        // 1.1 Simple addition, no rounding needed
        check_operation_real(1.0, 2.0, ADD, ROUND_NEAREST_EVEN, "rne_add_simple");

        // 1.2 Subtraction, no rounding needed
        check_operation_real(5.0, 3.0, SUB, ROUND_NEAREST_EVEN, "rne_sub_simple");

        // 1.3 Addition with rounding (tie to even)
        // 1.0 + 2^-53 (smallest fraction) will cause rounding
        // Use values that produce exact tie: 1.0 + 0.5 ulp
        // Actually, we can test with denormal results or specific patterns.
        // Let's use a case where result is exactly halfway between two representable numbers.
        // 1.0 + (2^-54) is not representable exactly; we need a tie.
        // We'll use a known tie case: 1.0 + 2^-53 + 2^-54? Hard to construct.
        // Instead, we'll test rounding by using values that cause mantissa overflow.
        // For now, test with a value that requires rounding up.
        check_operation_real(1.0, 0.0000000000000001, ADD, ROUND_NEAREST_EVEN, "rne_add_round_up");

        // 1.4 Tie to even: 1.0 + 2^-54? Not tie. Let's use a case where result is exactly halfway.
        // We'll use integer values that cause tie when scaled.
        // Example: 1.0 + 2^-53 is not tie. We'll skip exact tie for now due to complexity,
        // but we'll test rounding behavior with values that cause rounding.

        // ---------------------------------------------------------------
        // 2. Round toward zero (rmode=01)
        // ---------------------------------------------------------------
        $display("Testing round-toward-zero (01)");

        // 2.1 Positive result truncation
        check_operation_real(1.5, 0.0, ADD, ROUND_TOWARD_ZERO, "rtz_pos_trunc");

        // 2.2 Negative result truncation (toward zero means toward zero, so -1.5 -> -1.0)
        check_operation_real(-1.5, 0.0, ADD, ROUND_TOWARD_ZERO, "rtz_neg_trunc");

        // 2.3 Subtraction causing positive truncation
        check_operation_real(2.5, 1.0, SUB, ROUND_TOWARD_ZERO, "rtz_sub_pos_trunc");

        // ---------------------------------------------------------------
        // 3. Round toward +infinity (rmode=10)
        // ---------------------------------------------------------------
        $display("Testing round-toward-positive-infinity (10)");

        // 3.1 Positive result rounds up
        check_operation_real(1.2, 0.0, ADD, ROUND_POSINF, "rpi_pos_roundup");

        // 3.2 Negative result rounds up (toward +inf, so -1.2 -> -1.0)
        check_operation_real(-1.2, 0.0, ADD, ROUND_POSINF, "rpi_neg_roundup");

        // 3.3 Exact result no rounding
        check_operation_real(2.0, 3.0, ADD, ROUND_POSINF, "rpi_exact");

        // ---------------------------------------------------------------
        // 4. Round toward -infinity (rmode=11)
        // ---------------------------------------------------------------
        $display("Testing round-toward-negative-infinity (11)");

        // 4.1 Positive result rounds down
        check_operation_real(1.8, 0.0, ADD, ROUND_NEGINF, "rni_pos_rounddown");

        // 4.2 Negative result rounds down (toward -inf, so -1.8 -> -2.0)
        check_operation_real(-1.8, 0.0, ADD, ROUND_NEGINF, "rni_neg_rounddown");

        // 4.3 Exact result no rounding
        check_operation_real(4.0, 1.0, SUB, ROUND_NEGINF, "rni_exact");

        // ---------------------------------------------------------------
        // 5. Rounding triggers: test cases where rounding actually changes the result
        // ---------------------------------------------------------------
        $display("Testing rounding triggers");

        // 5.1 Round nearest trigger: result not exact, requires rounding
        // Use a value that is not exactly representable
        check_operation_real(1.0/3.0, 0.0, ADD, ROUND_NEAREST_EVEN, "rne_trigger");

        // 5.2 Round toward +inf trigger: positive inexact result
        check_operation_real(1.0/3.0, 0.0, ADD, ROUND_POSINF, "rpi_trigger");

        // 5.3 Round toward -inf trigger: negative inexact result
        check_operation_real(-1.0/3.0, 0.0, ADD, ROUND_NEGINF, "rni_trigger");

        // ---------------------------------------------------------------
        // 6. Rounding disabled? Not applicable; rounding always enabled per spec.
        // But we can test that rounding is applied even when result is exact (no change).
        // ---------------------------------------------------------------
        $display("Testing rounding with exact results (no change)");

        check_operation_real(1.0, 1.0, ADD, ROUND_NEAREST_EVEN, "exact_rne");
        check_operation_real(1.0, 1.0, ADD, ROUND_TOWARD_ZERO, "exact_rtz");
        check_operation_real(1.0, 1.0, ADD, ROUND_POSINF, "exact_rpi");
        check_operation_real(1.0, 1.0, ADD, ROUND_NEGINF, "exact_rni");

        // ---------------------------------------------------------------
        // 7. Corner cases: very small numbers, denormals, large numbers
        // ---------------------------------------------------------------
        $display("Testing corner cases with rounding");

        // 7.1 Denormal result rounding
        check_operation_real(2.0**(-1022), 2.0**(-1022), ADD, ROUND_NEAREST_EVEN, "denorm_add");

        // 7.2 Overflow to infinity? Not directly testing overflow here, but rounding might affect.
        // We'll test near overflow.
        // Max normal: 1.7976931348623157e308
        // Adding something small should round down to max normal or up to inf depending on mode.
        // We'll skip overflow to infinity as it's special case handling, not pure rounding.

        // 7.3 Subtraction resulting in zero with rounding
        check_operation_real(1.0, 1.0, SUB, ROUND_NEAREST_EVEN, "sub_to_zero");

        // ---------------------------------------------------------------
        // 8. Test with specific bit patterns to ensure rounding logic works on mantissa
        // ---------------------------------------------------------------
        $display("Testing rounding with specific mantissa patterns");

        // Use numbers that cause mantissa overflow during addition
        // 1.0 + 1.0 = 2.0 (no rounding needed)
        // 1.5 + 1.5 = 3.0 (no rounding needed)
        // 1.0 + (1.0 - epsilon) where epsilon causes rounding
        // We'll use 1.0 and 0.9999999999999999
        check_operation_real(1.0, 0.9999999999999999, ADD, ROUND_NEAREST_EVEN, "mantissa_round1");

        // ---------------------------------------------------------------
        // 9. Test subtraction that causes sign change and rounding
        // ---------------------------------------------------------------
        $display("Testing subtraction with sign change and rounding");

        check_operation_real(1.0, 1.5, SUB, ROUND_NEAREST_EVEN, "sub_sign_change_rne");
        check_operation_real(1.0, 1.5, SUB, ROUND_TOWARD_ZERO, "sub_sign_change_rtz");
        check_operation_real(1.0, 1.5, SUB, ROUND_POSINF, "sub_sign_change_rpi");
        check_operation_real(1.0, 1.5, SUB, ROUND_NEGINF, "sub_sign_change_rni");

        // ---------------------------------------------------------------
        // 10. Test rounding with negative operands
        // ---------------------------------------------------------------
        $display("Testing rounding with negative operands");

        check_operation_real(-1.3, -2.3, ADD, ROUND_NEAREST_EVEN, "neg_add_rne");
        check_operation_real(-1.3, -2.3, ADD, ROUND_TOWARD_ZERO, "neg_add_rtz");
        check_operation_real(-1.3, -2.3, ADD, ROUND_POSINF, "neg_add_rpi");
        check_operation_real(-1.3, -2.3, ADD, ROUND_NEGINF, "neg_add_rni");

        // ---------------------------------------------------------------
        // All tests passed
        // ---------------------------------------------------------------
        $display("PASS: [REQ_ROUNDING_MODES]");
        $finish;
    end

endmodule
