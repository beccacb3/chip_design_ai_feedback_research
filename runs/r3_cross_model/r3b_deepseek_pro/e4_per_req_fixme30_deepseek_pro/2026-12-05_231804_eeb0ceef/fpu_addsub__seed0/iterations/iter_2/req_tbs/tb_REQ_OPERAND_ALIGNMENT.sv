// Testbench for REQ_OPERAND_ALIGNMENT
// Verifies mantissa alignment logic in fpu_addsub
module tb_REQ_OPERAND_ALIGNMENT;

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

    // Clock generation
    always #5 clk = ~clk;

    // Helper function: build a double-precision number
    function [63:0] make_double;
        input        sign;
        input [10:0] exponent;
        input [51:0] mantissa;
        begin
            make_double = {sign, exponent, mantissa};
        end
    endfunction

    // Helper function: extract sign
    function get_sign;
        input [63:0] val;
        begin
            get_sign = val[63];
        end
    endfunction

    // Helper function: extract exponent
    function [10:0] get_exponent;
        input [63:0] val;
        begin
            get_exponent = val[62:52];
        end
    endfunction

    // Helper function: extract mantissa
    function [51:0] get_mantissa;
        input [63:0] val;
        begin
            get_mantissa = val[51:0];
        end
    endfunction

    // Helper function: check if value is NaN
    function is_nan;
        input [63:0] val;
        begin
            is_nan = (get_exponent(val) == 11'h7FF) && (get_mantissa(val) != 52'h0);
        end
    endfunction

    // Helper function: check if value is infinity
    function is_inf;
        input [63:0] val;
        begin
            is_inf = (get_exponent(val) == 11'h7FF) && (get_mantissa(val) == 52'h0);
        end
    endfunction

    // Helper function: check if value is zero (positive or negative)
    function is_zero;
        input [63:0] val;
        begin
            is_zero = (get_exponent(val) == 11'h0) && (get_mantissa(val) == 52'h0);
        end
    endfunction

    // Helper function: check if value is subnormal
    function is_subnormal;
        input [63:0] val;
        begin
            is_subnormal = (get_exponent(val) == 11'h0) && (get_mantissa(val) != 52'h0);
        end
    endfunction

    // Task: apply reset and wait for pipeline to clear
    task apply_reset;
        integer i;
        begin
            rst <= 1'b1;
            enable <= 1'b0;
            fpu_op <= 1'b0;
            rmode <= 2'b00;
            opa <= 64'h0;
            opb <= 64'h0;
            // Hold reset for 20 cycles to ensure all pipeline stages clear
            for (i = 0; i < 20; i = i + 1) begin
                @(posedge clk);
            end
            rst <= 1'b0;
            // Wait additional cycles for internal state to settle
            for (i = 0; i < 10; i = i + 1) begin
                @(posedge clk);
            end
            // Verify ready is low after reset
            if (ready !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] ready not low after reset");
            end
        end
    endtask

    // Task: wait for ready signal with generous timeout
    task wait_ready;
        integer timeout;
        begin
            timeout = 0;
            // Wait up to 1000 cycles for the pipeline to complete
            while (!ready && timeout < 1000) begin
                @(posedge clk);
                timeout = timeout + 1;
            end
            if (timeout >= 1000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] Timeout waiting for ready signal after %0d cycles", timeout);
            end
        end
    endtask

    // Task: submit operation and wait for result
    // Keeps enable asserted until ready is observed to allow pipeline to advance
    task submit_and_wait;
        input [63:0] a;
        input [63:0] b;
        input        op;
        input [1:0]  rnd;
        integer timeout;
        begin
            // Drive inputs and assert enable at the same time
            @(posedge clk);
            opa <= a;
            opb <= b;
            fpu_op <= op;
            rmode <= rnd;
            enable <= 1'b1;
            @(posedge clk);
            // Now wait for ready, keeping enable asserted
            timeout = 0;
            while (!ready && timeout < 1000) begin
                @(posedge clk);
                timeout = timeout + 1;
            end
            // Deassert enable after ready is seen
            enable <= 1'b0;
            if (timeout >= 1000) begin
                $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] Timeout waiting for ready signal after %0d cycles", timeout);
            end
        end
    endtask

    // Task: check alignment by verifying result against expected
    task check_alignment;
        input [63:0] a;
        input [63:0] b;
        input [63:0] expected;
        input [8*50:1] description;
        begin
            submit_and_wait(a, b, 1'b0, 2'b00);
            if (out !== expected) begin
                $display("FAIL: [REQ_OPERAND_ALIGNMENT] %s", description);
                $display("  opa      = %h", a);
                $display("  opb      = %h", b);
                $display("  expected = %h", expected);
                $display("  got      = %h", out);
                $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] Result mismatch");
            end else begin
                $display("OK: %s", description);
            end
        end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize
        clk = 1'b0;
        rst = 1'b1;
        enable = 1'b0;
        fpu_op = 1'b0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;

        // Apply reset
        apply_reset();

        // ---------------------------------------------------------------
        // Test 1: no_alignment_shift - same exponents
        // Both operands have same exponent 0x3FF
        // opa = 1.5 = 0x3FF8000000000000
        // opb = 1.25 = 0x3FF4000000000000
        // Sum = 2.75 = 0x4006000000000000
        // No alignment shift needed.
        // ---------------------------------------------------------------
        check_alignment(
            64'h3FF8000000000000,  // 1.5
            64'h3FF4000000000000,  // 1.25
            64'h4006000000000000,  // 2.75
            "no_alignment_shift: same exponent (1.5 + 1.25 = 2.75)"
        );

        // ---------------------------------------------------------------
        // Test 2: alignment_shift - different exponents
        // opa = 1.5 = 0x3FF8000000000000 (exp=0x3FF)
        // opb = 0.75 = 0x3FE8000000000000 (exp=0x3FE)
        // Exponent difference = 1, so opb mantissa shifted right by 1.
        // 1.5  = 1.1_2 * 2^0
        // 0.75 = 1.1_2 * 2^{-1} = 0.11_2 * 2^0
        // Sum = 1.1_2 + 0.11_2 = 10.01_2 = 1.001_2 * 2^1 = 2.25
        // 2.25 = 0 10000000000 0010...0 = 0x4002000000000000
        // ---------------------------------------------------------------
        check_alignment(
            64'h3FF8000000000000,  // 1.5
            64'h3FE8000000000000,  // 0.75
            64'h4002000000000000,  // 2.25
            "alignment_shift: exp diff=1 (1.5 + 0.75 = 2.25)"
        );

        // ---------------------------------------------------------------
        // Test 3: alignment_shift - larger exponent difference
        // opa = 1.0 = 0x3FF0000000000000 (exp=0x3FF)
        // opb = 0.125 = 0x3FC0000000000000 (exp=0x3FC, diff=3)
        // 1.0   = 1.0_2 * 2^0
        // 0.125 = 1.0_2 * 2^{-3} = 0.001_2 * 2^0
        // Sum = 1.0_2 + 0.001_2 = 1.001_2 * 2^0 = 1.125
        // 1.125 = 0 01111111111 0010...0 = 0x3FF2000000000000
        // ---------------------------------------------------------------
        check_alignment(
            64'h3FF0000000000000,  // 1.0
            64'h3FC0000000000000,  // 0.125
            64'h3FF2000000000000,  // 1.125
            "alignment_shift: exp diff=3 (1.0 + 0.125 = 1.125)"
        );

        // ---------------------------------------------------------------
        // Test 4: bits_shifted_out - shift causes loss of precision
        // opa = 1.0 = 0x3FF0000000000000 (exp=0x3FF)
        // opb = very small number with bits that will be shifted out
        // opb = 1.0 * 2^{-60} (exp=0x3C3, diff=60)
        // The mantissa of opb will be shifted right by 60 bits, losing bits.
        // Sum should be 1.0 (since opb is too small to affect result with
        // round-to-nearest-even).
        // ---------------------------------------------------------------
        check_alignment(
            64'h3FF0000000000000,  // 1.0
            64'h3C30000000000000,  // 1.0 * 2^{-60}
            64'h3FF0000000000000,  // 1.0 (opb too small, rounds away)
            "bits_shifted_out: exp diff=60, small operand lost"
        );

        // ---------------------------------------------------------------
        // Test 5: bits_shifted_out - partial loss
        // opa = 1.0 (0x3FF0000000000000)
        // opb = 0.5 + 2^{-53} = 0x3FE0000000000001
        // After shift right by 1, the LSB is shifted out.
        // With round-to-nearest-even, the shifted out bit is 1 and rest are 0,
        // retained LSB is 0, so round down (to even).
        // Result = 1.5 = 0x3FF8000000000000
        // ---------------------------------------------------------------
        check_alignment(
            64'h3FF0000000000000,  // 1.0
            64'h3FE0000000000001,  // 0.5 + 2^{-53}
            64'h3FF8000000000000,  // 1.5 (tiny rounds away with round-to-nearest-even)
            "bits_shifted_out: partial loss, LSB shifted out"
        );

        // ---------------------------------------------------------------
        // Test 6: no_bits_shifted_out - shift but no precision loss
        // opa = 1.0 (0x3FF0000000000000)
        // opb = 0.5 (0x3FE0000000000000) with mantissa all zeros
        // After shift right by 1, no bits lost because mantissa was zero.
        // Sum = 1.5 = 0x3FF8000000000000
        // ---------------------------------------------------------------
        check_alignment(
            64'h3FF0000000000000,  // 1.0
            64'h3FE0000000000000,  // 0.5
            64'h3FF8000000000000,  // 1.5
            "no_bits_shifted_out: shift but mantissa zero, no loss"
        );

        // ---------------------------------------------------------------
        // Test 7: small_operand_zero_exponent - subnormal number
        // opa = 1.0 (0x3FF0000000000000, normal)
        // opb = smallest subnormal = 0x0000000000000001 (value = 2^{-1074})
        // Exponent difference = 0x3FF - (-1022) = 2045.
        // opb mantissa shifted right by 2045 bits, losing everything.
        // Result = 1.0
        // ---------------------------------------------------------------
        check_alignment(
            64'h3FF0000000000000,  // 1.0
            64'h0000000000000001,  // smallest subnormal
            64'h3FF0000000000000,  // 1.0 (subnormal too small)
            "small_operand_zero_exponent: subnormal shifted out completely"
        );

        // ---------------------------------------------------------------
        // Test 8: small_operand_nonzero_exponent - normal but much smaller
        // opa = 1.0 (exp=0x3FF)
        // opb = 1.0 * 2^{-100} (exp = 0x39B)
        // Difference = 100. Shift right by 100 bits, all bits lost.
        // Result = 1.0
        // ---------------------------------------------------------------
        check_alignment(
            64'h3FF0000000000000,  // 1.0
            64'h39B0000000000000,  // 1.0 * 2^{-100}
            64'h3FF0000000000000,  // 1.0
            "small_operand_nonzero_exponent: normal but much smaller, all bits lost"
        );

        // ---------------------------------------------------------------
        // Test 9: small_operand_nonzero_exponent - some bits retained
        // opa = 1024.0 (exp=0x409, unbiased=10)
        // opb = 1.0 (exp=0x3FF, unbiased=0)
        // Difference = 10. opb shifted right by 10.
        // opb mantissa is all zeros, so no bits lost.
        // Result: 1024.0 + 1.0 = 1025.0 = 0x4090040000000000
        // ---------------------------------------------------------------
        check_alignment(
            64'h4090000000000000,  // 1024.0
            64'h3FF0000000000000,  // 1.0
            64'h4090040000000000,  // 1025.0
            "small_operand_nonzero_exponent: exp diff=10, no bits lost"
        );

        // ---------------------------------------------------------------
        // Test 10: alignment with bits shifted out and rounding (tie to even)
        // opa = 1.0 (0x3FF0000000000000)
        // opb = 0x3FE0000000000001 (0.5 + 2^{-53})
        // After shift right by 1: shifted out bit = 1, rest = 0 (exact tie).
        // Retained LSB = 0, so round down (to even).
        // Result = 1.5 = 0x3FF8000000000000
        // ---------------------------------------------------------------
        check_alignment(
            64'h3FF0000000000000,  // 1.0
            64'h3FE0000000000001,  // 0.5 + 2^{-53}
            64'h3FF8000000000000,  // 1.5 (round down to even)
            "bits_shifted_out: round to nearest even, tie rounds to even"
        );

        // ---------------------------------------------------------------
        // Test 11: alignment with bits shifted out causing round up
        // opa = 1.0 (0x3FF0000000000000)
        // opb = 0x3FE0000000000003 (0.5 + 3*2^{-53})
        // After shift right by 1: shifted out bit = 1, retained LSB = 1.
        // Tie case with odd LSB, so round up.
        // Result = 1.5 + 2^{-52} = 0x3FF8000000000001
        // ---------------------------------------------------------------
        check_alignment(
            64'h3FF0000000000000,  // 1.0
            64'h3FE0000000000003,  // 0.5 + 3*2^{-53}
            64'h3FF8000000000001,  // 1.5 + 2^{-52} (round up)
            "bits_shifted_out: round to nearest even, tie round up (odd LSB)"
        );

        // ---------------------------------------------------------------
        // Test 12: small_operand_zero_exponent - both subnormals
        // opa = 0x0008000000000000, opb = 0x0004000000000000
        // Both have exp=0, no alignment shift needed.
        // Sum = 0x000C000000000000
        // ---------------------------------------------------------------
        check_alignment(
            64'h0008000000000000,  // subnormal
            64'h0004000000000000,  // subnormal
            64'h000C000000000000,  // sum of subnormals
            "small_operand_zero_exponent: both subnormals, no alignment shift"
        );

        // ---------------------------------------------------------------
        // Test 13: small_operand_zero_exponent - max subnormal vs normal
        // opa = 1.0 (0x3FF0000000000000)
        // opb = max subnormal = 0x000FFFFFFFFFFFFF
        // Still much smaller than 1.0, all bits shifted out.
        // Result = 1.0
        // ---------------------------------------------------------------
        check_alignment(
            64'h3FF0000000000000,  // 1.0
            64'h000FFFFFFFFFFFFF,  // max subnormal
            64'h3FF0000000000000,  // 1.0 (subnormal too small)
            "small_operand_zero_exponent: max subnormal vs 1.0, all bits lost"
        );

        // ---------------------------------------------------------------
        // Test 14: alignment with very large exponent difference
        // opa = 2^60 = 0x43B0000000000000
        // opb = 1.0 = 0x3FF0000000000000
        // Difference = 60. opb shifted right by 60, all bits lost.
        // Result = opa = 0x43B0000000000000
        // ---------------------------------------------------------------
        check_alignment(
            64'h43B0000000000000,  // 2^60
            64'h3FF0000000000000,  // 1.0
            64'h43B0000000000000,  // 2^60 (1.0 too small)
            "alignment_shift: very large exp diff, small operand lost"
        );

        // ---------------------------------------------------------------
        // Test 15: no_alignment_shift - both operands zero
        // 0.0 + 0.0 = 0.0
        // ---------------------------------------------------------------
        check_alignment(
            64'h0000000000000000,  // +0.0
            64'h0000000000000000,  // +0.0
            64'h0000000000000000,  // +0.0
            "no_alignment_shift: both zero"
        );

        // ---------------------------------------------------------------
        // Test 16: alignment with negative zero
        // -0.0 + 1.0 = 1.0
        // ---------------------------------------------------------------
        check_alignment(
            64'h8000000000000000,  // -0.0
            64'h3FF0000000000000,  // 1.0
            64'h3FF0000000000000,  // 1.0
            "alignment: -0.0 + 1.0 = 1.0"
        );

        // ---------------------------------------------------------------
        // Test 17: bits_shifted_out with sticky bit (round down)
        // opa = 1.0 (0x3FF0000000000000)
        // opb = 0x3FC0000000000001 (0.125 + tiny, exp diff=3)
        // After shift right by 3: shifted out = 001 (< 0.5), round down.
        // Result = 1.125 = 0x3FF2000000000000
        // ---------------------------------------------------------------
        check_alignment(
            64'h3FF0000000000000,  // 1.0
            64'h3FC0000000000001,  // 0.125 + tiny
            64'h3FF2000000000000,  // 1.125 (round down)
            "bits_shifted_out: multiple bits shifted out, sticky bit set, round down"
        );

        // ---------------------------------------------------------------
        // Test 18: bits_shifted_out with sticky bit causing round up
        // opa = 1.0 (0x3FF0000000000000)
        // opb = 0x3FC0000000000007 (0.125 + 7*2^{-55}, exp diff=3)
        // After shift right by 3: shifted out = 111 (> 0.5), round up.
        // Result = 1.125 + 2^{-52} = 0x3FF2000000000001
        // ---------------------------------------------------------------
        check_alignment(
            64'h3FF0000000000000,  // 1.0
            64'h3FC0000000000007,  // 0.125 + 7*2^{-55}
            64'h3FF2000000000001,  // 1.125 + 2^{-52} (round up)
            "bits_shifted_out: multiple bits shifted out, sticky bit set, round up"
        );

        // ---------------------------------------------------------------
        // Test 19: no_bits_shifted_out - exact alignment, no loss
        // opa = 3.0 (0x4008000000000000)
        // opb = 0.75 (0x3FE8000000000000)
        // Difference = 2. Shift opb right by 2: 0.011_2.
        // Sum = 3.75 = 0x400E000000000000
        // ---------------------------------------------------------------
        check_alignment(
            64'h4008000000000000,  // 3.0
            64'h3FE8000000000000,  // 0.75
            64'h400E000000000000,  // 3.75
            "no_bits_shifted_out: 3.0 + 0.75 = 3.75, no loss"
        );

        // ---------------------------------------------------------------
        // Test 20: small_operand_nonzero_exponent - very close exponents
        // opa = 1.0 (0x3FF0000000000000)
        // opb = 1.0 - 2^{-52} = 0x3FEFFFFFFFFFFFFF (exp=0x3FE)
        // Difference = 1. Shift opb right by 1.
        // opb value = 1.0 - 2^{-52} = 0.111...111_2 * 2^0
        // After shift: 0.0111...111_2 * 2^0
        // Sum = 1.0 + 0.5 - tiny = 1.5 - tiny.
        // With round-to-nearest-even, result = 1.5 = 0x3FF8000000000000
        // ---------------------------------------------------------------
        check_alignment(
            64'h3FF0000000000000,  // 1.0
            64'h3FEFFFFFFFFFFFFF,  // 1.0 - 2^{-52}
            64'h3FF8000000000000,  // 1.5
            "small_operand_nonzero_exponent: very close exponents, round to 1.5"
        );

        // ---------------------------------------------------------------
        // All tests passed
        // ---------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_OPERAND_ALIGNMENT]");
        $finish;
    end

endmodule
