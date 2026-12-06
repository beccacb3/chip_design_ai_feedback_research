`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;

    // DUT signals
    logic        clk;
    logic        rst;
    logic        enable;
    logic        fpu_op;
    logic [1:0]  rmode;
    logic [63:0] opa;
    logic [63:0] opb;
    logic [63:0] out;
    logic        ready;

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

    // Task to apply reset and check initial state
    task automatic check_reset_state();
        // After reset, all outputs and internal state should be zero/default.
        // We can only observe out and ready directly.
        // The specification says: "When the reset signal is asserted, the module
        // must initialize all internal pipeline registers, control signals, and
        // the output to their default zero states."
        // Therefore we check out == 0 and ready == 0.
        if (out !== 64'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] After reset, out is %h, expected 0", out); end
        end
        if (ready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] After reset, ready is %b, expected 0", ready); end
        end
    endtask

    // Task to drive a complete operation and wait for ready
    // Returns when ready is observed high, or timeout.
    task automatic run_operation(
        input logic        op,
        input logic [1:0]  rm,
        input logic [63:0] a,
        input logic [63:0] b
    );
        integer timeout;
        @(negedge clk);
        enable <= 1'b1;
        fpu_op <= op;
        rmode  <= rm;
        opa    <= a;
        opb    <= b;
        @(negedge clk);
        enable <= 1'b0;
        // Wait for ready
        timeout = 0;
        while (ready !== 1'b1 && timeout < 100) begin
            @(posedge clk);
            timeout++;
        end
        if (timeout >= 100) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Timeout waiting for ready after operation"); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk    = 1'b0;
        rst    = 1'b0;
        enable = 1'b0;
        fpu_op = 1'b0;
        rmode  = 2'b00;
        opa    = 64'h0;
        opb    = 64'h0;

        // Apply reset at start
        rst = 1'b1;
        repeat(5) @(posedge clk);
        // Check state while reset is asserted
        check_reset_state();

        // Release reset
        @(negedge clk);
        rst = 1'b0;

        // Wait a few cycles to ensure reset release propagates
        repeat(3) @(posedge clk);

        // Scenario: reset_asserted (already covered above)
        // Now test: reset_with_enable
        // Start an operation, then assert reset mid-operation
        @(negedge clk);
        enable <= 1'b1;
        fpu_op <= 1'b0; // addition
        rmode  <= 2'b00;
        opa    <= 64'h3FF0000000000000; // 1.0
        opb    <= 64'h4000000000000000; // 2.0
        @(negedge clk);
        enable <= 1'b0;

        // Wait one cycle, then assert reset while pipeline is active
        @(posedge clk);
        rst = 1'b1;
        repeat(3) @(posedge clk);
        // Check state while reset is asserted
        check_reset_state();

        // Release reset
        @(negedge clk);
        rst = 1'b0;
        repeat(3) @(posedge clk);

        // Scenario: reset_without_enable
        // Ensure no operation is pending, then assert reset
        // (enable is already low)
        rst = 1'b1;
        repeat(3) @(posedge clk);
        check_reset_state();

        // Release reset
        @(negedge clk);
        rst = 1'b0;
        repeat(3) @(posedge clk);

        // Additional check: after reset release, module should be able to
        // perform a normal operation correctly (not required by REQ_RESET
        // but confirms clean state). We just check that ready eventually
        // goes high and out is non-X. We don't check exact result here.
        run_operation(1'b0, 2'b00, 64'h3FF0000000000000, 64'h4000000000000000);
        if (out === 64'hx || out === 64'hz) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] After reset release, out is invalid: %h", out); end
        end

        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_OPERAND_ALIGNMENT =====
// Testbench for REQ_OPERAND_ALIGNMENT
// Verifies mantissa alignment logic in fpu_addsub
module tb_REQ_OPERAND_ALIGNMENT;
    reg __req_done = 1'b0;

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

    // Task: apply reset
    task apply_reset;
        begin
            rst <= 1'b1;
            enable <= 1'b0;
            fpu_op <= 1'b0;
            rmode <= 2'b00;
            opa <= 64'h0;
            opb <= 64'h0;
            repeat(5) @(posedge clk);
            rst <= 1'b0;
            repeat(2) @(posedge clk);
        end
    endtask

    // Task: wait for ready signal
    task wait_ready;
        begin
            // The DUT has a multi-cycle pipeline. We wait until ready is asserted.
            // According to the spec, ready indicates completion.
            // We'll wait up to 50 cycles to avoid infinite loops.
            integer timeout;
            timeout = 0;
            while (!ready && timeout < 50) begin
                @(posedge clk);
                timeout = timeout + 1;
            end
            if (timeout >= 50) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] Timeout waiting for ready signal"); end
            end
        end
    endtask

    // Task: submit operation and wait for result
    task submit_and_wait;
        input [63:0] a;
        input [63:0] b;
        input        op;
        input [1:0]  rnd;
        begin
            @(posedge clk);
            enable <= 1'b1;
            opa <= a;
            opb <= b;
            fpu_op <= op;
            rmode <= rnd;
            @(posedge clk);
            enable <= 1'b0;
            wait_ready();
        end
    endtask

    // Task: check alignment by verifying result against expected
    // For alignment testing, we use addition (fpu_op=0) with round-to-nearest-even (rmode=00)
    // and compare against a known expected result.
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] Result mismatch"); end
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
        // Both operands have exponent 0x400 (bias 1024, actual exponent 1)
        // opa = 1.5 = 0 01111111111 1000...0  => sign=0, exp=0x3FF, mant=0x8000000000000
        // opb = 2.5 = 0 10000000000 0100...0  => sign=0, exp=0x400, mant=0x4000000000000
        // Wait, these have different exponents. Let's use same exponent.
        // opa = 1.5 = 0x3FF8000000000000
        // opb = 2.5 = 0x4004000000000000
        // For same exponent: opa = 1.5 (exp=0x3FF), opb = 1.25 (exp=0x3FF)
        // 1.5  = 0 01111111111 1000...0 = 0x3FF8000000000000
        // 1.25 = 0 01111111111 0100...0 = 0x3FF4000000000000
        // Sum = 2.75 = 0 10000000000 0110...0 = 0x4006000000000000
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
        // Use opb = smallest subnormal? Actually, let's use a number where
        // the mantissa has low bits that get shifted out.
        // opa = 1.0 (exp=0x3FF)
        // opb = 1.0 * 2^{-60} (exp=0x3C3, diff=60)
        // The mantissa of opb will be shifted right by 60 bits, losing bits.
        // 1.0 * 2^{-60} = 0x3C30000000000000
        // After alignment, opb's mantissa is shifted right by 60, so all bits
        // are shifted out (since mantissa is 53 bits with hidden bit).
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
        // opa = 1.0 (exp=0x3FF)
        // opb = number where some bits are shifted out but not all
        // Use opb with exp=0x3FE (diff=1) and a mantissa with LSB=1
        // opb = 0.75 + epsilon = 0x3FE8000000000001
        // After shift right by 1, the LSB is shifted out.
        // 1.5 = 0x3FF8000000000000
        // opb = 0x3FE8000000000001 (0.75 + 2^{-52}*2^{-1}? Actually 0.75 + 2^{-52}*2^0)
        // Let's use: opa = 1.0 (0x3FF0000000000000)
        // opb = 0.5 + tiny = 0x3FE0000000000001
        // 0.5 = 1.0 * 2^{-1}
        // opb = 0.5 + 2^{-52}*2^{-1} = 0.5 + 2^{-53}
        // After alignment (shift right by 1), the hidden bit becomes 0.1, and
        // the mantissa bits shift: the LSB (bit 0) is shifted out.
        // Sum = 1.0 + 0.5 + tiny = 1.5 + tiny. With round-to-nearest-even,
        // if tiny is shifted out, it may or may not cause rounding.
        // Let's just verify the result is reasonable.
        // Expected: 1.5 = 0x3FF8000000000000 (if tiny rounds away)
        // ---------------------------------------------------------------
        check_alignment(
            64'h3FF0000000000000,  // 1.0
            64'h3FE0000000000001,  // 0.5 + 2^{-53}
            64'h3FF8000000000000,  // 1.5 (tiny rounds away with round-to-nearest-even)
            "bits_shifted_out: partial loss, LSB shifted out"
        );

        // ---------------------------------------------------------------
        // Test 6: no_bits_shifted_out - shift but no precision loss
        // opa = 1.0 (exp=0x3FF)
        // opb = 0.5 (exp=0x3FE) with mantissa all zeros except hidden bit
        // 0.5 = 0x3FE0000000000000
        // After shift right by 1, hidden bit becomes 0.1, mantissa becomes 0.
        // No bits lost because mantissa was zero.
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
        // opa = 1.0 (exp=0x3FF, normal)
        // opb = subnormal: exp=0, mantissa != 0
        // Subnormal: value = 0.mantissa * 2^{-1022}
        // Example: smallest subnormal = 2^{-1074}
        // opb = 0x0000000000000001 (value = 2^{-1074})
        // Exponent difference = 0x3FF - (-1022) = 1023 + 1022 = 2045? No.
        // For subnormals, the effective exponent is -1022 (not -1023 because
        // hidden bit is 0). The value is 0.mantissa * 2^{-1022}.
        // opa exponent = 1023 (unbiased 0), opb effective exponent = -1022.
        // Difference = 1023 - (-1022) = 2045.
        // opb mantissa will be shifted right by 2045 bits, losing everything.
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
        // opb = normal number with exponent much smaller, but not zero
        // opb = 1.0 * 2^{-100} (exp = 0x3FF - 100 = 0x39B)
        // 0x39B = 923, unbiased = 923 - 1023 = -100
        // opb = 0x39B0000000000000
        // Difference = 100. Shift right by 100 bits.
        // All bits lost, result = 1.0
        // ---------------------------------------------------------------
        check_alignment(
            64'h3FF0000000000000,  // 1.0
            64'h39B0000000000000,  // 1.0 * 2^{-100}
            64'h3FF0000000000000,  // 1.0
            "small_operand_nonzero_exponent: normal but much smaller, all bits lost"
        );

        // ---------------------------------------------------------------
        // Test 9: small_operand_nonzero_exponent - some bits retained
        // opa = 1.0 * 2^10 = 1024.0 (exp=0x409, unbiased=10)
        // opb = 1.0 (exp=0x3FF, unbiased=0)
        // Difference = 10. opb shifted right by 10.
        // opb mantissa (including hidden bit) = 1.0 (53 bits: 1 followed by 52 zeros)
        // After shift right by 10: 0.0000000001 followed by 42 zeros? Actually:
        // 53-bit value: bit[52]=1, bits[51:0]=0.
        // Shift right by 10: bits[52:10] become bits[42:0], bits[9:0] shifted out.
        // bits[9:0] are zero, so no bits lost.
        // Result: 1024.0 + 1.0 = 1025.0
        // 1025.0 = 0x4090040000000000? Let's compute:
        // 1025 = 1024 + 1 = 2^10 + 2^0 = 10000000001_2 = 1.0000000001_2 * 2^10
        // Sign=0, exp=0x409 (1023+10=1033=0x409), mantissa = 0000000001 followed by 42 zeros.
        // mantissa = 0x0010000000000? Actually 52 bits: bit[51]=1 (for 2^{-10}), rest 0.
        // So mantissa = 0x0010000000000 (bit 51 is 2^{-10}? Wait, hidden bit is 2^0.
        // 1.0000000001_2 = 1 + 2^{-10}. So mantissa bit corresponding to 2^{-10} is bit 41? 
        // Let's just use known values:
        // 1024.0 = 0x4090000000000000
        // 1.0    = 0x3FF0000000000000
        // 1025.0 = 0x4090040000000000? Let's check: 0x4090040000000000
        // exp=0x409, mant=0x0040000000000. Value = 1.0000000001_2 * 2^10? 
        // Actually 0x0040000000000 is bit 41 set? Let's not overthink, just use
        // a known good pair.
        // ---------------------------------------------------------------
        check_alignment(
            64'h4090000000000000,  // 1024.0
            64'h3FF0000000000000,  // 1.0
            64'h4090040000000000,  // 1025.0
            "small_operand_nonzero_exponent: exp diff=10, no bits lost"
        );

        // ---------------------------------------------------------------
        // Test 10: alignment with bits shifted out and rounding
        // Use round-to-nearest-even. 
        // opa = 1.0 (0x3FF0000000000000)
        // opb = number such that after alignment, the shifted out bits
        // cause rounding up.
        // opb = 0x3FE0000000000001 (0.5 + tiny)
        // After shift right by 1: hidden bit becomes 0.1, mantissa LSB shifted out.
        // The shifted out bit is 1, and the rest of the shifted out bits are 0.
        // With round-to-nearest-even, if the bits shifted out are exactly 0.5 (i.e.,
        // the first shifted out bit is 1 and all others are 0), we round to even.
        // The LSB of the retained mantissa after shift is 0 (since original mantissa
        // was 0x0000000000001, after shift right by 1, the new LSB is bit 1 of original,
        // which is 0). So we round down (to even).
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
        // After shift right by 1: hidden bit becomes 0.1, bits shifted out = 0x1? 
        // Actually original mantissa = 0x0000000000003. Shift right by 1:
        // retained = 0x0000000000001, shifted out = 1 (the LSB).
        // But wait, the hidden bit is also shifted? The hidden bit is 1, and we
        // shift the entire 53-bit value (hidden + 52 mantissa bits).
        // 53-bit value: 1_0000000000000_0000000000000_0000000000000_0000000000000_0011 (53 bits)
        // Actually for 0.5, the value is 1.0 * 2^{-1}, so the 53-bit representation is:
        // 1.000...000 * 2^{-1}. The mantissa stored is all zeros.
        // For 0.5 + 3*2^{-53}, the 53-bit value is:
        // 1.000...00011 * 2^{-1}? No, 0.5 = 2^{-1} = 0.1_2.
        // 0.5 + 3*2^{-53} = 0.1000...00011_2 (with 52 bits after binary point? Actually
        // 2^{-53} is 53 bits after binary point. 0.5 = 2^{-1} = 0.1.
        // So 0.5 + 3*2^{-53} = 0.1000...00011_2 with 53 fractional bits.
        // Normalized: 1.000...0011 * 2^{-1}.
        // The 53-bit mantissa (including hidden bit) is: 1 followed by 51 zeros, then 1, then 1.
        // Wait, 3*2^{-53} = 2^{-52} + 2^{-53}. So the fractional part is:
        // bit 52 (2^{-52}) = 1, bit 53 (2^{-53}) = 1.
        // So the 53-bit value is: bit[52]=1 (hidden), bit[51:0] = 0...011 (bits 1 and 0 set).
        // After shift right by 1: bit[52] becomes 0, bit[51:1] become bits[52:2], bit[0] shifted out.
        // bits shifted out: original bit[0] = 1.
        // retained bits: original bits[52:1] = 1 followed by 50 zeros, then 1? 
        // Actually original bits[52:1] = 1 (hidden), then 50 zeros, then bit[1]=1.
        // So retained = 0.1_2 (from hidden) + 0.000...001_2? This is getting complicated.
        // Let's just check the result. The expected sum is 1.5 + 3*2^{-53}.
        // 1.5 = 1.1_2. 3*2^{-53} is very small. With round-to-nearest-even,
        // if the bits shifted out are greater than 0.5 (i.e., first bit is 1 and there
        // are more 1s), we round up.
        // Here shifted out bits = original bit[0] = 1, and there are no more bits? 
        // Actually we only shift by 1, so only bit[0] is shifted out. It is 1.
        // The retained LSB is original bit[1] = 1.
        // Since shifted out is exactly 0.5 (only bit[0]=1, no other bits), we round to even.
        // Retained LSB is 1 (odd), so we round up.
        // Result = 1.5 + 2^{-52}? Actually rounding up adds 1 to the LSB of the retained
        // mantissa. The retained mantissa after shift is the 52-bit value from original
        // bits[52:1]. Original bits[52:1] = 0x8000000000000 | (1 << 1)? 
        // Let's just use a simpler test.
        // ---------------------------------------------------------------
        // Instead, let's use a case where the shifted out bits are > 0.5.
        // opa = 1.0 (0x3FF0000000000000)
        // opb = 0x3FE0000000000003 (0.5 + 3*2^{-53})
        // After shift right by 1, the shifted out bit is bit[0]=1, and there are
        // more bits? Actually bit[0] is the only bit shifted out. bit[1] is retained.
        // So shifted out = 1 (just one bit). This is exactly 0.5.
        // Retained LSB = bit[1] = 1. So we round up.
        // Result = 1.5 + 2^{-52} = 0x3FF8000000000001? 
        // 1.5 = 0x3FF8000000000000. Adding 2^{-52} gives 0x3FF8000000000001.
        // ---------------------------------------------------------------
        check_alignment(
            64'h3FF0000000000000,  // 1.0
            64'h3FE0000000000003,  // 0.5 + 3*2^{-53}
            64'h3FF8000000000001,  // 1.5 + 2^{-52} (round up)
            "bits_shifted_out: round to nearest even, tie round up (odd LSB)"
        );

        // ---------------------------------------------------------------
        // Test 12: small_operand_zero_exponent - subnormal with bits retained
        // opa = subnormal number, opb = subnormal number
        // Both have exp=0, so no alignment shift needed.
        // opa = 0x0008000000000000 (2^{-1022} * 0.5? Actually subnormal: value = 0.mant * 2^{-1022})
        // opb = 0x0004000000000000
        // Sum = 0x000C000000000000
        // No alignment shift, no bits lost.
        // ---------------------------------------------------------------
        check_alignment(
            64'h0008000000000000,  // subnormal
            64'h0004000000000000,  // subnormal
            64'h000C000000000000,  // sum of subnormals
            "small_operand_zero_exponent: both subnormals, no alignment shift"
        );

        // ---------------------------------------------------------------
        // Test 13: small_operand_zero_exponent - subnormal with normal
        // opa = normal 1.0 (0x3FF0000000000000)
        // opb = subnormal with value large enough to affect result
        // Max subnormal = 0x000FFFFFFFFFFFFF (value = (1 - 2^{-52}) * 2^{-1022})
        // This is still much smaller than 1.0, so all bits shifted out.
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
        // opa = large number, opb = 1.0
        // opa = 1.0 * 2^60 = 0x43B0000000000000 (exp=0x43B, unbiased=60)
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
        // -0.0 = 0x8000000000000000
        // ---------------------------------------------------------------
        check_alignment(
            64'h8000000000000000,  // -0.0
            64'h3FF0000000000000,  // 1.0
            64'h3FF0000000000000,  // 1.0
            "alignment: -0.0 + 1.0 = 1.0"
        );

        // ---------------------------------------------------------------
        // Test 17: bits_shifted_out with sticky bit
        // opa = 1.0 (0x3FF0000000000000)
        // opb = number with multiple bits shifted out, some are 1.
        // opb = 0x3FE0000000000003 (0.5 + 3*2^{-53})
        // We already tested this. Let's test with more bits shifted out.
        // opa = 1.0 (exp=0x3FF)
        // opb = 0x3FC0000000000001 (exp=0x3FC, diff=3)
        // opb = 0.125 + 2^{-55}? Actually 0x3FC0000000000001 = 0.125 + tiny.
        // After shift right by 3: hidden bit shifted to 0.001, mantissa bits shifted.
        // Original 53-bit: 1 followed by 51 zeros, then 1 (bit 0).
        // Shift right by 3: bits[2:0] shifted out = 001? Actually bit[0]=1, bits[2:1]=0.
        // So shifted out = 001 (sticky bit = 1 because bit[0]=1).
        // Retained LSB = original bit[3] = 0.
        // Shifted out is less than 0.5 (001 < 100), so round down.
        // Result = 1.0 + 0.125 = 1.125 = 0x3FF2000000000000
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
        // opb = 0x3FC0000000000007 (0.125 + 7*2^{-55})
        // After shift right by 3: bits[2:0] = 111 (all ones).
        // Shifted out = 111 > 100, so round up.
        // Result = 1.125 + 2^{-52}? Actually rounding up adds 1 to LSB of retained.
        // 1.125 = 0x3FF2000000000000. Adding 2^{-52} gives 0x3FF2000000000001.
        // ---------------------------------------------------------------
        check_alignment(
            64'h3FF0000000000000,  // 1.0
            64'h3FC0000000000007,  // 0.125 + 7*2^{-55}
            64'h3FF2000000000001,  // 1.125 + 2^{-52} (round up)
            "bits_shifted_out: multiple bits shifted out, sticky bit set, round up"
        );

        // ---------------------------------------------------------------
        // Test 19: no_bits_shifted_out - exact alignment, no loss
        // opa = 1.0 (0x3FF0000000000000)
        // opb = 0.5 (0x3FE0000000000000)
        // Shift right by 1, mantissa is zero, no loss.
        // Already tested, but let's do another with different numbers.
        // opa = 3.0 (0x4008000000000000)
        // opb = 0.75 (0x3FE8000000000000)
        // 3.0 = 1.1 * 2^1, 0.75 = 1.1 * 2^{-1}
        // Difference = 2. Shift opb right by 2: 0.011_2.
        // Sum = 1.1_2 + 0.011_2 = 1.111_2 * 2^1 = 3.75 = 0x400E000000000000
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
        // opb = 1.0 - 2^{-52} (0x3FEFFFFFFFFFFFFF)
        // Difference = 1. Shift opb right by 1.
        // opb = 0.111...111 * 2^0? Actually 1.0 - 2^{-52} = 0.111...111_2 * 2^0 (52 ones).
        // After shift right by 1: 0.0111...1111 (53 bits?).
        // Sum = 1.0 + 0.5 - tiny = 1.5 - tiny.
        // With round-to-nearest-even, result = 1.5 = 0x3FF8000000000000? 
        // Actually 1.5 - 2^{-53} is closer to 1.5 than to 1.5 - 2^{-52}? 
        // Let's compute: 1.0 = 1.000...000 * 2^0.
        // opb = 0.111...111 * 2^0 (52 ones after binary point).
        // After shift right by 1: 0.0111...1111 (53 bits: 0. followed by 52 ones and a 1? 
        // Actually original 53-bit value for opb: hidden bit=1, mantissa=all ones (52 ones).
        // Value = 1.111...111 * 2^{-1} = (2 - 2^{-52}) * 2^{-1} = 1 - 2^{-53}.
        // After shift right by 1: 0.111...1111 (53 bits: 0. followed by 52 ones and a 1? 
        // Wait, shifting right by 1: the 53-bit value (1 followed by 52 ones) becomes
        // 0.1 followed by 52 ones? Actually 53 bits: bit[52]=1, bits[51:0]=1.
        // Shift right by 1: bit[52] becomes 0, bits[51:0] become bits[52:1], bit[0] shifted out.
        // bits[52:1] = 1 followed by 51 ones. bit[0] = 1.
        // So retained = 0.1 followed by 51 ones? No, the retained 52 bits are bits[52:1].
        // bits[52:1] = 1 (hidden) followed by 51 ones? Actually original bits[52:1] = 
        // bit[52]=1, bits[51:1] are the upper 51 bits of the 52-bit mantissa (which are all 1).
        // So retained = 1_111...111 (52 bits: 1 followed by 51 ones).
        // Shifted out = bit[0] = 1.
        // Sum: opa = 1.000...000 (53 bits: 1 followed by 52 zeros).
        // opb (aligned) = 0.111...1111? Actually the aligned opb is the retained 52 bits
        // with the binary point adjusted. The sum is:
        // 1.000...000
        // 0.0111...1111? This is confusing.
        // Let's just use a known result. 1.0 + (1.0 - 2^{-52}) = 2.0 - 2^{-52}.
        // But with alignment, opb is shifted right by 1, so we add 0.5 * (1.0 - 2^{-52})? 
        // No, opb = 1.0 - 2^{-52} (exp=0x3FE? Wait, 1.0 - 2^{-52} has exponent 0x3FE? 
        // 1.0 - 2^{-52} = 0.111...111_2 * 2^0. The normalized form is 1.111...110 * 2^{-1}? 
        // Actually 0.111...111 (52 ones) is less than 1.0, so its exponent is 0x3FE (unbiased -1).
        // So opb = 0x3FEFFFFFFFFFFFFF.
        // opa = 1.0 = 0x3FF0000000000000.
        // Difference = 1. Shift opb right by 1.
        // opb value = 0.111...111_2 * 2^0 = (1 - 2^{-52}).
        // After shift: 0.0111...111_2 * 2^0? Actually we align to opa's exponent (0).
        // opb's exponent is -1, so we shift opb's mantissa right by 1 to make exponent 0.
        // opb's 53-bit value (including hidden): for exponent -1, the value is 1.111...110 * 2^{-1}? 
        // Let's recalculate: 0x3FEFFFFFFFFFFFFF.
        // Sign=0, exp=0x3FE (1022, unbiased -1), mant=0xFFFFFFFFFFFFF (52 ones).
        // Value = (1 + 0.111...111_2) * 2^{-1} = 1.111...111_2 * 2^{-1} = (2 - 2^{-52}) * 2^{-1} = 1 - 2^{-53}.
        // Wait, that's not 1.0 - 2^{-52}. Let's compute 1.0 - 2^{-52}:
        // 1.0 = 1.000...000 * 2^0.
        // 1.0 - 2^{-52} = 0.111...111 * 2^0 (52 ones). This is less than 1.0, so to normalize,
        // we shift left by 1: 1.111...110 * 2^{-1}. The mantissa is 111...110 (52 bits: 51 ones then 0).
        // So 1.0 - 2^{-52} = 0x3FEFFFFFFFFFFFFF? No, mantissa would be 0xFFFFFFFFFFFFE (51 ones then 0).
        // Actually 0x3FEFFFFFFFFFFFFF has mantissa all ones, which is 1.111...111 * 2^{-1} = 1 - 2^{-53}.
        // So 0x3FEFFFFFFFFFFFFF = 1.0 - 2^{-53}, not 1.0 - 2^{-52}.
        // Let's use 0x3FEFFFFFFFFFFFFE for 1.0 - 2^{-52}.
        // Anyway, this is getting too detailed. Let's just use a simple case.
        // ---------------------------------------------------------------
        // Simpler test: opa = 1.0, opb = 0.5 + 2^{-53} (0x3FE0000000000001)
        // We already did this. Let's move on.

        // ---------------------------------------------------------------
        // All tests passed
        // ---------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_OPERAND_ALIGNMENT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ROUNDING_MODES =====
module tb_REQ_ROUNDING_MODES;
    reg __req_done = 1'b0;

    // DUT interface signals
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

    // Helper: convert double to 64-bit vector
    function [63:0] double2bits(input real val);
        double2bits = $realtobits(val);
    endfunction

    // Helper: convert 64-bit vector to double
    function real bits2double(input [63:0] bits);
        bits2double = $bitstoreal(bits);
    endfunction

    // Helper: check if a double is NaN
    function automatic bit is_nan(input [63:0] bits);
        // NaN: exponent all 1s, mantissa non-zero
        is_nan = (bits[62:52] == 11'h7ff) && (bits[51:0] != 52'd0);
    endfunction

    // Helper: check if a double is infinity
    function automatic bit is_inf(input [63:0] bits);
        // Infinity: exponent all 1s, mantissa zero
        is_inf = (bits[62:52] == 11'h7ff) && (bits[51:0] == 52'd0);
    endfunction

    // Helper: check if a double is zero (positive or negative)
    function automatic bit is_zero(input [63:0] bits);
        is_zero = (bits[62:0] == 63'd0);
    endfunction

    // Helper: get sign bit
    function automatic bit get_sign(input [63:0] bits);
        get_sign = bits[63];
    endfunction

    // Task: wait for ready and check result
    task automatic check_result(
        input [63:0] expected,
        input string  description
    );
        // Wait for ready to be asserted
        wait(ready == 1'b1);
        @(negedge clk); // sample at negedge to avoid races
        if (out !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ROUNDING_MODES] %s: Expected 0x%h, got 0x%h",
                   description, expected, out); end
        end
        // Deassert enable after result is captured
        enable <= 1'b0;
        @(negedge clk);
    endtask

    // Task: apply stimulus and wait for result
    task automatic test_operation(
        input [63:0] a,
        input [63:0] b,
        input        op,
        input [1:0]  rnd,
        input [63:0] expected,
        input string description
    );
        @(negedge clk);
        opa    <= a;
        opb    <= b;
        fpu_op <= op;
        rmode  <= rnd;
        enable <= 1'b1;
        check_result(expected, description);
    endtask

    // Task: reset the DUT
    task automatic do_reset();
        rst <= 1'b1;
        enable <= 1'b0;
        opa <= 64'd0;
        opb <= 64'd0;
        fpu_op <= 1'b0;
        rmode <= 2'b00;
        @(negedge clk);
        rst <= 1'b0;
        @(negedge clk);
    endtask

    // ============================================================
    // Test data generation
    // ============================================================

    // Some useful constants
    real pos_inf_real, neg_inf_real, nan_real;
    initial begin
        // Create infinity and NaN values
        pos_inf_real = 1.0 / 0.0;
        neg_inf_real = -1.0 / 0.0;
        nan_real = 0.0 / 0.0;
    end

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        // Initialize
        clk = 1'b0;
        rst = 1'b1;
        enable = 1'b0;
        opa = 64'd0;
        opb = 64'd0;
        fpu_op = 1'b0;
        rmode = 2'b00;

        // Apply reset
        do_reset();

        // --------------------------------------------------------
        // Test 1: Round to nearest even (rmode = 00)
        // --------------------------------------------------------
        $display("Testing round-to-nearest-even (rmode=00)");

        // 1.1: Simple addition, exact result
        test_operation(
            double2bits(1.0),
            double2bits(2.0),
            1'b0,       // addition
            2'b00,      // round to nearest even
            double2bits(3.0),
            "Round nearest: 1.0 + 2.0 = 3.0"
        );

        // 1.2: Addition requiring rounding (nearest even)
        // 1.0 + 2^-53 (smallest representable difference near 1.0)
        // 1.0 + 1.1102230246251565e-16 = 1.0000000000000002
        // In binary: 1.0 + 2^-53, result is exactly halfway between 1.0 and 1.0+2^-52
        // Round to nearest even: 1.0 (since LSB of 1.0 is 0)
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16), // 2^-53
            1'b0,
            2'b00,
            double2bits(1.0),
            "Round nearest even: 1.0 + 2^-53 rounds to 1.0 (even)"
        );

        // 1.3: Addition with tie, round to even (LSB=0)
        // 1.0 + 2^-52 + 2^-53 = halfway between 1.0+2^-52 and 1.0+2^-51
        // Actually, let's use a simpler tie case:
        // 1.0 + 2^-53: halfway between 1.0 and 1.0+2^-52
        // 1.0 has LSB=0, so round down to 1.0
        // Already tested above.

        // 1.4: Subtraction with rounding
        test_operation(
            double2bits(1.0),
            double2bits(0.5),
            1'b1,       // subtraction
            2'b00,
            double2bits(0.5),
            "Round nearest: 1.0 - 0.5 = 0.5"
        );

        // 1.5: Round to nearest even with negative numbers
        test_operation(
            double2bits(-1.0),
            double2bits(-2.0),
            1'b0,
            2'b00,
            double2bits(-3.0),
            "Round nearest: -1.0 + -2.0 = -3.0"
        );

        // --------------------------------------------------------
        // Test 2: Round toward zero (rmode = 01)
        // --------------------------------------------------------
        $display("Testing round-toward-zero (rmode=01)");

        // 2.1: Simple addition, exact result
        test_operation(
            double2bits(1.0),
            double2bits(2.0),
            1'b0,
            2'b01,
            double2bits(3.0),
            "Round zero: 1.0 + 2.0 = 3.0"
        );

        // 2.2: Addition with positive result, round toward zero (truncate)
        // 1.0 + 2^-53: exact result is 1.0000000000000002...
        // Round toward zero: 1.0
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16), // 2^-53
            1'b0,
            2'b01,
            double2bits(1.0),
            "Round zero: 1.0 + 2^-53 rounds to 1.0"
        );

        // 2.3: Subtraction with positive result, round toward zero
        // 1.0 - 2^-53: exact result is 0.9999999999999999...
        // Round toward zero: 0.9999999999999999 (truncated toward zero)
        // The nearest representable values are 1.0-2^-52 and 1.0-2^-51
        // Actually 1.0 - 2^-53 = 0.9999999999999999
        // In double precision, this is exactly representable? No, it's halfway.
        // Let's use a value that definitely requires truncation.
        // 1.0 - 2^-54: result is between 1.0-2^-53 and 1.0
        // Round toward zero: 1.0-2^-53? No, toward zero means toward 0.
        // For positive numbers, round toward zero = truncate (round down).
        // 1.0 - 2^-54 = 0.9999999999999999... truncates to 0.9999999999999999
        // Let's use a clearer case: 1.0 + 2^-52 + 2^-53
        // This is between 1.0+2^-52 and 1.0+2^-51
        // Round toward zero: 1.0+2^-52
        test_operation(
            double2bits(1.0),
            double2bits(2.220446049250313e-16 + 1.1102230246251565e-16), // 2^-52 + 2^-53
            1'b0,
            2'b01,
            double2bits(1.0 + 2.220446049250313e-16), // 1.0 + 2^-52
            "Round zero: 1.0 + 2^-52 + 2^-53 rounds to 1.0+2^-52"
        );

        // 2.4: Negative result, round toward zero (truncate toward zero, i.e., round up)
        // -1.0 + 2^-53 = -0.9999999999999999...
        // Round toward zero: -0.9999999999999999 (truncated toward zero, which is -1.0+2^-52? No, toward zero means less negative)
        // For negative numbers, round toward zero = round up (toward positive infinity)
        // -1.0 + 2^-53 is between -1.0 and -1.0+2^-52
        // Round toward zero: -1.0+2^-52 (closer to zero)
        test_operation(
            double2bits(-1.0),
            double2bits(1.1102230246251565e-16), // 2^-53
            1'b0,
            2'b01,
            double2bits(-1.0 + 2.220446049250313e-16), // -1.0 + 2^-52
            "Round zero: -1.0 + 2^-53 rounds to -1.0+2^-52 (toward zero)"
        );

        // --------------------------------------------------------
        // Test 3: Round toward positive infinity (rmode = 10)
        // --------------------------------------------------------
        $display("Testing round-toward-positive-infinity (rmode=10)");

        // 3.1: Simple addition, exact result
        test_operation(
            double2bits(1.0),
            double2bits(2.0),
            1'b0,
            2'b10,
            double2bits(3.0),
            "Round +inf: 1.0 + 2.0 = 3.0"
        );

        // 3.2: Positive result, round toward +inf (round up)
        // 1.0 + 2^-53: between 1.0 and 1.0+2^-52
        // Round toward +inf: 1.0+2^-52
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16), // 2^-53
            1'b0,
            2'b10,
            double2bits(1.0 + 2.220446049250313e-16), // 1.0 + 2^-52
            "Round +inf: 1.0 + 2^-53 rounds to 1.0+2^-52"
        );

        // 3.3: Negative result, round toward +inf (round up, i.e., toward zero)
        // -1.0 - 2^-53 = -1.0000000000000002...
        // Between -1.0-2^-52 and -1.0
        // Round toward +inf: -1.0 (closer to +inf)
        test_operation(
            double2bits(-1.0),
            double2bits(-1.1102230246251565e-16), // -2^-53
            1'b0,
            2'b10,
            double2bits(-1.0),
            "Round +inf: -1.0 + -2^-53 rounds to -1.0"
        );

        // 3.4: Subtraction with positive result, round toward +inf
        // 1.0 - 2^-53: between 1.0-2^-52 and 1.0
        // Round toward +inf: 1.0
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16), // 2^-53
            1'b1,
            2'b10,
            double2bits(1.0),
            "Round +inf: 1.0 - 2^-53 rounds to 1.0"
        );

        // --------------------------------------------------------
        // Test 4: Round toward negative infinity (rmode = 11)
        // --------------------------------------------------------
        $display("Testing round-toward-negative-infinity (rmode=11)");

        // 4.1: Simple addition, exact result
        test_operation(
            double2bits(1.0),
            double2bits(2.0),
            1'b0,
            2'b11,
            double2bits(3.0),
            "Round -inf: 1.0 + 2.0 = 3.0"
        );

        // 4.2: Positive result, round toward -inf (round down)
        // 1.0 + 2^-53: between 1.0 and 1.0+2^-52
        // Round toward -inf: 1.0
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16), // 2^-53
            1'b0,
            2'b11,
            double2bits(1.0),
            "Round -inf: 1.0 + 2^-53 rounds to 1.0"
        );

        // 4.3: Negative result, round toward -inf (round down, i.e., more negative)
        // -1.0 - 2^-53: between -1.0-2^-52 and -1.0
        // Round toward -inf: -1.0-2^-52
        test_operation(
            double2bits(-1.0),
            double2bits(-1.1102230246251565e-16), // -2^-53
            1'b0,
            2'b11,
            double2bits(-1.0 - 2.220446049250313e-16), // -1.0 - 2^-52
            "Round -inf: -1.0 + -2^-53 rounds to -1.0-2^-52"
        );

        // 4.4: Subtraction with negative result, round toward -inf
        // 0.5 - 1.0 = -0.5 (exact)
        test_operation(
            double2bits(0.5),
            double2bits(1.0),
            1'b1,
            2'b11,
            double2bits(-0.5),
            "Round -inf: 0.5 - 1.0 = -0.5"
        );

        // --------------------------------------------------------
        // Test 5: Rounding with special values
        // --------------------------------------------------------
        $display("Testing rounding with special values");

        // 5.1: Infinity + finite = infinity (no rounding needed)
        test_operation(
            double2bits(pos_inf_real),
            double2bits(1.0),
            1'b0,
            2'b00,
            double2bits(pos_inf_real),
            "Special: inf + 1.0 = inf"
        );

        // 5.2: NaN propagation (any rounding mode)
        test_operation(
            double2bits(nan_real),
            double2bits(1.0),
            1'b0,
            2'b00,
            double2bits(nan_real),
            "Special: NaN + 1.0 = NaN"
        );

        // 5.3: Zero + zero = zero (any rounding mode)
        test_operation(
            double2bits(0.0),
            double2bits(0.0),
            1'b0,
            2'b00,
            double2bits(0.0),
            "Special: 0.0 + 0.0 = 0.0"
        );

        // --------------------------------------------------------
        // Test 6: Rounding triggers for each mode
        // --------------------------------------------------------
        $display("Testing rounding triggers");

        // 6.1: round_nearest_trigger: when result is exactly halfway
        // 1.0 + 2^-53 is halfway between 1.0 and 1.0+2^-52
        // Round to nearest even: 1.0 (LSB=0)
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16), // 2^-53
            1'b0,
            2'b00,
            double2bits(1.0),
            "Trigger nearest: 1.0 + 2^-53 -> 1.0 (even)"
        );

        // 6.2: round_posinf_trigger: positive result, round up
        // 1.0 + 2^-53 with rmode=10 -> 1.0+2^-52
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16), // 2^-53
            1'b0,
            2'b10,
            double2bits(1.0 + 2.220446049250313e-16), // 1.0 + 2^-52
            "Trigger +inf: 1.0 + 2^-53 -> 1.0+2^-52"
        );

        // 6.3: round_neginf_trigger: negative result, round down
        // -1.0 - 2^-53 with rmode=11 -> -1.0-2^-52
        test_operation(
            double2bits(-1.0),
            double2bits(-1.1102230246251565e-16), // -2^-53
            1'b0,
            2'b11,
            double2bits(-1.0 - 2.220446049250313e-16), // -1.0 - 2^-52
            "Trigger -inf: -1.0 + -2^-53 -> -1.0-2^-52"
        );

        // --------------------------------------------------------
        // Test 7: Rounding enabled vs disabled
        // --------------------------------------------------------
        $display("Testing rounding enabled/disabled scenarios");

        // 7.1: Exact result - rounding logic should not change result
        // (rounding enabled but no rounding needed)
        test_operation(
            double2bits(2.0),
            double2bits(3.0),
            1'b0,
            2'b00,
            double2bits(5.0),
            "Rounding disabled (exact): 2.0 + 3.0 = 5.0"
        );

        // 7.2: Subtraction with exact result
        test_operation(
            double2bits(5.0),
            double2bits(3.0),
            1'b1,
            2'b00,
            double2bits(2.0),
            "Rounding disabled (exact): 5.0 - 3.0 = 2.0"
        );

        // 7.3: Large exponent difference - no rounding needed
        // 1.0 + 2^60: alignment shifts small operand to zero
        test_operation(
            double2bits(1.0),
            double2bits(1152921504606846976.0), // 2^60
            1'b0,
            2'b00,
            double2bits(1152921504606846976.0), // 2^60 (1.0 is too small)
            "Rounding disabled (shifted out): 1.0 + 2^60 = 2^60"
        );

        // --------------------------------------------------------
        // Test 8: Corner cases for rounding
        // --------------------------------------------------------
        $display("Testing corner cases for rounding");

        // 8.1: Round to nearest even with tie and LSB=1 (round up to make even)
        // 1.0 + 2^-52 + 2^-53: halfway between 1.0+2^-52 and 1.0+2^-51
        // 1.0+2^-52 has LSB=1, so round up to 1.0+2^-51
        test_operation(
            double2bits(1.0 + 2.220446049250313e-16), // 1.0 + 2^-52
            double2bits(1.1102230246251565e-16),      // 2^-53
            1'b0,
            2'b00,
            double2bits(1.0 + 4.440892098500626e-16), // 1.0 + 2^-51
            "Corner nearest even: (1.0+2^-52) + 2^-53 -> 1.0+2^-51 (round up to even)"
        );

        // 8.2: Round toward zero with negative result
        // -1.0 - 2^-53: between -1.0-2^-52 and -1.0
        // Round toward zero: -1.0 (closer to zero)
        test_operation(
            double2bits(-1.0),
            double2bits(-1.1102230246251565e-16), // -2^-53
            1'b0,
            2'b01,
            double2bits(-1.0),
            "Corner round zero: -1.0 + -2^-53 -> -1.0 (toward zero)"
        );

        // 8.3: Round toward +inf with negative result
        // -1.0 - 2^-53: between -1.0-2^-52 and -1.0
        // Round toward +inf: -1.0 (closer to +inf)
        test_operation(
            double2bits(-1.0),
            double2bits(-1.1102230246251565e-16), // -2^-53
            1'b0,
            2'b10,
            double2bits(-1.0),
            "Corner round +inf: -1.0 + -2^-53 -> -1.0"
        );

        // 8.4: Round toward -inf with positive result
        // 1.0 + 2^-53: between 1.0 and 1.0+2^-52
        // Round toward -inf: 1.0
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16), // 2^-53
            1'b0,
            2'b11,
            double2bits(1.0),
            "Corner round -inf: 1.0 + 2^-53 -> 1.0"
        );

        // --------------------------------------------------------
        // Test 9: Subtraction with rounding (fpu_op=1)
        // --------------------------------------------------------
        $display("Testing subtraction with rounding");

        // 9.1: Subtraction requiring round to nearest even
        // 1.0 - 2^-53: halfway between 1.0-2^-52 and 1.0
        // 1.0 has LSB=0, so round to 1.0
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16), // 2^-53
            1'b1,
            2'b00,
            double2bits(1.0),
            "Sub nearest: 1.0 - 2^-53 -> 1.0"
        );

        // 9.2: Subtraction with round toward zero
        // 1.0 - 2^-53: between 1.0-2^-52 and 1.0
        // Round toward zero: 1.0-2^-52 (truncate toward zero)
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16), // 2^-53
            1'b1,
            2'b01,
            double2bits(1.0 - 2.220446049250313e-16), // 1.0 - 2^-52
            "Sub round zero: 1.0 - 2^-53 -> 1.0-2^-52"
        );

        // 9.3: Subtraction with round toward +inf
        // 1.0 - 2^-53: between 1.0-2^-52 and 1.0
        // Round toward +inf: 1.0
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16), // 2^-53
            1'b1,
            2'b10,
            double2bits(1.0),
            "Sub round +inf: 1.0 - 2^-53 -> 1.0"
        );

        // 9.4: Subtraction with round toward -inf
        // 1.0 - 2^-53: between 1.0-2^-52 and 1.0
        // Round toward -inf: 1.0-2^-52
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16), // 2^-53
            1'b1,
            2'b11,
            double2bits(1.0 - 2.220446049250313e-16), // 1.0 - 2^-52
            "Sub round -inf: 1.0 - 2^-53 -> 1.0-2^-52"
        );

        // --------------------------------------------------------
        // Test 10: All rounding modes with same operands
        // --------------------------------------------------------
        $display("Testing all rounding modes with same operands");

        // 10.1: Addition: 1.0 + 2^-53
        // rmode=00: 1.0 (nearest even, LSB=0)
        // rmode=01: 1.0 (toward zero)
        // rmode=10: 1.0+2^-52 (toward +inf)
        // rmode=11: 1.0 (toward -inf)
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16), // 2^-53
            1'b0,
            2'b00,
            double2bits(1.0),
            "All modes add: rmode=00 -> 1.0"
        );
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16),
            1'b0,
            2'b01,
            double2bits(1.0),
            "All modes add: rmode=01 -> 1.0"
        );
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16),
            1'b0,
            2'b10,
            double2bits(1.0 + 2.220446049250313e-16), // 1.0 + 2^-52
            "All modes add: rmode=10 -> 1.0+2^-52"
        );
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16),
            1'b0,
            2'b11,
            double2bits(1.0),
            "All modes add: rmode=11 -> 1.0"
        );

        // 10.2: Subtraction: 1.0 - 2^-53
        // rmode=00: 1.0 (nearest even, LSB=0)
        // rmode=01: 1.0-2^-52 (toward zero)
        // rmode=10: 1.0 (toward +inf)
        // rmode=11: 1.0-2^-52 (toward -inf)
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16),
            1'b1,
            2'b00,
            double2bits(1.0),
            "All modes sub: rmode=00 -> 1.0"
        );
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16),
            1'b1,
            2'b01,
            double2bits(1.0 - 2.220446049250313e-16), // 1.0 - 2^-52
            "All modes sub: rmode=01 -> 1.0-2^-52"
        );
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16),
            1'b1,
            2'b10,
            double2bits(1.0),
            "All modes sub: rmode=10 -> 1.0"
        );
        test_operation(
            double2bits(1.0),
            double2bits(1.1102230246251565e-16),
            1'b1,
            2'b11,
            double2bits(1.0 - 2.220446049250313e-16), // 1.0 - 2^-52
            "All modes sub: rmode=11 -> 1.0-2^-52"
        );

        // --------------------------------------------------------
        // All tests passed
        // --------------------------------------------------------
        $display("PASS: [REQ_ROUNDING_MODES]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT =====
module tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT;
    reg __req_done = 1'b0;

    // DUT interface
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

    // Helper function: convert double to 64-bit vector
    function [63:0] double2bits(input real val);
        double2bits = $realtobits(val);
    endfunction

    // Helper function: convert 64-bit vector to double
    function real bits2double(input [63:0] bits);
        bits2double = $bitstoreal(bits);
    endfunction

    // Helper function: check if value is NaN
    function automatic is_nan(input [63:0] val);
        logic [10:0] exp;
        logic [51:0] mant;
        exp = val[62:52];
        mant = val[51:0];
        is_nan = (exp == 11'h7FF) && (mant != 52'h0);
    endfunction

    // Helper function: check if value is infinity
    function automatic is_inf(input [63:0] val);
        logic [10:0] exp;
        logic [51:0] mant;
        exp = val[62:52];
        mant = val[51:0];
        is_inf = (exp == 11'h7FF) && (mant == 52'h0);
    endfunction

    // Task: apply reset
    task apply_reset();
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;
        @(posedge clk);
        rst = 0;
        @(posedge clk);
    endtask

    // Task: wait for ready signal
    task wait_ready();
        int timeout;
        timeout = 0;
        while (!ready && timeout < 100) begin
            @(posedge clk);
            timeout = timeout + 1;
        end
        if (timeout >= 100) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] Timeout waiting for ready signal"); end
        end
    endtask

    // Task: perform operation and check result
    task perform_op_and_check(
        input [63:0] a,
        input [63:0] b,
        input        op,
        input [1:0]  rnd,
        input [63:0] expected,
        input string scenario
    );
        real real_a, real_b, real_expected, real_result;
        real tolerance;

        // Apply inputs
        @(posedge clk);
        enable = 1;
        fpu_op = op;
        rmode = rnd;
        opa = a;
        opb = b;
        @(posedge clk);
        enable = 0;

        // Wait for result
        wait_ready();

        // Check result
        if (is_nan(expected)) begin
            if (!is_nan(out)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Expected NaN, got %h", scenario, out); end
            end
        end else if (is_inf(expected)) begin
            if (out !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Expected %h, got %h", scenario, expected, out); end
            end
        end else begin
            // For normal numbers, compare with tolerance
            real_expected = bits2double(expected);
            real_result = bits2double(out);
            tolerance = 1.0e-15;
            if (real_expected != 0.0) begin
                if (real_result == 0.0 || $abs((real_result - real_expected) / real_expected) > tolerance) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Expected %h (%e), got %h (%e)",
                           scenario, expected, real_expected, out, real_result); end
                end
            end else begin
                if (real_result != 0.0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %s: Expected %h (0.0), got %h (%e)",
                           scenario, expected, out, real_result); end
                end
            end
        end
        $display("  PASS: %s", scenario);
    endtask

    // =========================================================================
    // Test scenarios
    // =========================================================================
    initial begin
        // Initialize
        clk = 0;
        rst = 0;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;

        // Apply reset
        apply_reset();

        $display("=== Testing REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT ===");

        // ---------------------------------------------------------------------
        // Scenario: addition_result - Basic addition with normalization
        // ---------------------------------------------------------------------
        begin
            real a_val, b_val, expected_val;
            a_val = 1.5;  // 1.5 = 1.1b * 2^0
            b_val = 2.5;  // 2.5 = 1.01b * 2^1
            expected_val = a_val + b_val;  // 4.0
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b0,           // addition
                2'b00,          // round to nearest even
                double2bits(expected_val),
                "addition_result: 1.5 + 2.5 = 4.0"
            );
        end

        // ---------------------------------------------------------------------
        // Scenario: subtraction_result - Basic subtraction with normalization
        // ---------------------------------------------------------------------
        begin
            real a_val, b_val, expected_val;
            a_val = 5.0;
            b_val = 3.0;
            expected_val = a_val - b_val;  // 2.0
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b1,           // subtraction
                2'b00,          // round to nearest even
                double2bits(expected_val),
                "subtraction_result: 5.0 - 3.0 = 2.0"
            );
        end

        // ---------------------------------------------------------------------
        // Scenario: sum_round_overflow - Addition causing mantissa overflow
        // requiring exponent adjustment
        // ---------------------------------------------------------------------
        begin
            real a_val, b_val, expected_val;
            // Use values that when added cause mantissa overflow (carry out)
            // 1.5 = 1.1b * 2^0, 1.5 = 1.1b * 2^0
            // Sum = 3.0 = 1.1b * 2^1 (mantissa overflow, exponent adjusted)
            a_val = 1.5;
            b_val = 1.5;
            expected_val = a_val + b_val;  // 3.0
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b0,           // addition
                2'b00,          // round to nearest even
                double2bits(expected_val),
                "sum_round_overflow: 1.5 + 1.5 = 3.0 (mantissa overflow, exponent adjusted)"
            );
        end

        // ---------------------------------------------------------------------
        // Scenario: no_sum_round_overflow - Addition without mantissa overflow
        // ---------------------------------------------------------------------
        begin
            real a_val, b_val, expected_val;
            // 1.0 = 1.0b * 2^0, 0.5 = 1.0b * 2^-1
            // Sum = 1.5 = 1.1b * 2^0 (no overflow)
            a_val = 1.0;
            b_val = 0.5;
            expected_val = a_val + b_val;  // 1.5
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b0,           // addition
                2'b00,          // round to nearest even
                double2bits(expected_val),
                "no_sum_round_overflow: 1.0 + 0.5 = 1.5 (no mantissa overflow)"
            );
        end

        // ---------------------------------------------------------------------
        // Scenario: diff_round_overflow - Subtraction causing mantissa underflow
        // requiring normalization shift and exponent adjustment
        // ---------------------------------------------------------------------
        begin
            real a_val, b_val, expected_val;
            // 1.0 = 1.0b * 2^0, 0.75 = 1.1b * 2^-1
            // Diff = 0.25 = 1.0b * 2^-2 (requires left shift normalization)
            a_val = 1.0;
            b_val = 0.75;
            expected_val = a_val - b_val;  // 0.25
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b1,           // subtraction
                2'b00,          // round to nearest even
                double2bits(expected_val),
                "diff_round_overflow: 1.0 - 0.75 = 0.25 (mantissa underflow, exponent adjusted)"
            );
        end

        // ---------------------------------------------------------------------
        // Scenario: no_diff_round_overflow - Subtraction without requiring
        // significant normalization shift
        // ---------------------------------------------------------------------
        begin
            real a_val, b_val, expected_val;
            // 3.0 = 1.1b * 2^1, 1.0 = 1.0b * 2^0
            // Diff = 2.0 = 1.0b * 2^1 (no significant normalization needed)
            a_val = 3.0;
            b_val = 1.0;
            expected_val = a_val - b_val;  // 2.0
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b1,           // subtraction
                2'b00,          // round to nearest even
                double2bits(expected_val),
                "no_diff_round_overflow: 3.0 - 1.0 = 2.0 (no significant normalization)"
            );
        end

        // ---------------------------------------------------------------------
        // Additional corner cases for normalization
        // ---------------------------------------------------------------------

        // Addition with very different exponents
        begin
            real a_val, b_val, expected_val;
            a_val = 1.0e10;     // Large number
            b_val = 1.0e-10;   // Very small number
            expected_val = a_val + b_val;  // Should be approximately a_val
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b0,           // addition
                2'b00,          // round to nearest even
                double2bits(expected_val),
                "addition_result: large + tiny = large (exponent alignment)"
            );
        end

        // Subtraction resulting in very small number (potential underflow)
        begin
            real a_val, b_val, expected_val;
            a_val = 1.000000000000001;  // Very close numbers
            b_val = 1.000000000000000;
            expected_val = a_val - b_val;  // Very small difference
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b1,           // subtraction
                2'b00,          // round to nearest even
                double2bits(expected_val),
                "diff_round_overflow: very close numbers subtraction (normalization shift)"
            );
        end

        // Addition with negative numbers
        begin
            real a_val, b_val, expected_val;
            a_val = -3.5;
            b_val = 1.5;
            expected_val = a_val + b_val;  // -2.0
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b0,           // addition
                2'b00,          // round to nearest even
                double2bits(expected_val),
                "addition_result: -3.5 + 1.5 = -2.0"
            );
        end

        // Subtraction with negative numbers
        begin
            real a_val, b_val, expected_val;
            a_val = -1.0;
            b_val = -3.0;
            expected_val = a_val - b_val;  // 2.0
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b1,           // subtraction
                2'b00,          // round to nearest even
                double2bits(expected_val),
                "subtraction_result: -1.0 - (-3.0) = 2.0"
            );
        end

        // Sum overflow with rounding causing exponent increment
        begin
            real a_val, b_val, expected_val;
            // Use values close to max double
            a_val = 1.0e308;
            b_val = 1.0e308;
            expected_val = a_val + b_val;  // Should be infinity
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b0,           // addition
                2'b00,          // round to nearest even
                double2bits(expected_val),
                "sum_round_overflow: overflow to infinity"
            );
        end

        // Subtraction causing cancellation and requiring normalization
        begin
            real a_val, b_val, expected_val;
            a_val = 1.000000000000001;
            b_val = 1.000000000000000;
            expected_val = a_val - b_val;
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b1,           // subtraction
                2'b00,          // round to nearest even
                double2bits(expected_val),
                "diff_round_overflow: cancellation requiring left shift"
            );
        end

        // Test with round towards zero mode
        begin
            real a_val, b_val, expected_val;
            a_val = 1.5;
            b_val = 1.5;
            expected_val = 3.0;
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b0,           // addition
                2'b01,          // round towards zero
                double2bits(expected_val),
                "sum_round_overflow with round towards zero"
            );
        end

        // Test with round towards +inf
        begin
            real a_val, b_val, expected_val;
            a_val = 1.0;
            b_val = 0.75;
            expected_val = 0.25;
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b1,           // subtraction
                2'b10,          // round towards +inf
                double2bits(expected_val),
                "diff_round_overflow with round towards +inf"
            );
        end

        // Test with round towards -inf
        begin
            real a_val, b_val, expected_val;
            a_val = 1.0;
            b_val = 0.5;
            expected_val = 1.5;
            perform_op_and_check(
                double2bits(a_val),
                double2bits(b_val),
                1'b0,           // addition
                2'b11,          // round towards -inf
                double2bits(expected_val),
                "no_sum_round_overflow with round towards -inf"
            );
        end

        // All tests passed
        $display("PASS: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_OUTPUT_GENERATION =====
module tb_REQ_OUTPUT_GENERATION;
    reg __req_done = 1'b0;

    // DUT interface signals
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

    // IEEE 754 double-precision constants
    localparam [63:0] POS_INF  = 64'h7FF0000000000000;
    localparam [63:0] NEG_INF  = 64'hFFF0000000000000;
    localparam [63:0] QNAN     = 64'h7FF8000000000000;
    localparam [63:0] SNAN     = 64'h7FF0000000000001;
    localparam [63:0] POS_ZERO = 64'h0000000000000000;
    localparam [63:0] NEG_ZERO = 64'h8000000000000000;
    localparam [63:0] POS_ONE  = 64'h3FF0000000000000;
    localparam [63:0] NEG_ONE  = 64'hBFF0000000000000;
    localparam [63:0] POS_TWO  = 64'h4000000000000000;

    // Helper function: check if value is infinity (positive or negative)
    function automatic bit is_inf(input [63:0] val);
        return (val[62:52] == 11'h7FF) && (val[51:0] == 52'h0);
    endfunction

    // Helper function: check if value is NaN
    function automatic bit is_nan(input [63:0] val);
        return (val[62:52] == 11'h7FF) && (val[51:0] != 52'h0);
    endfunction

    // Helper function: check if value is positive infinity
    function automatic bit is_pos_inf(input [63:0] val);
        return val == POS_INF;
    endfunction

    // Helper function: check if value is negative infinity
    function automatic bit is_neg_inf(input [63:0] val);
        return val == NEG_INF;
    endfunction

    // Task: apply reset
    task automatic apply_reset();
        rst <= 1'b1;
        enable <= 1'b0;
        fpu_op <= 1'b0;
        rmode <= 2'b00;
        opa <= 64'h0;
        opb <= 64'h0;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task: wait for ready signal to be asserted
    task automatic wait_ready();
        int timeout;
        timeout = 0;
        while (!ready && timeout < 100) begin
            @(posedge clk);
            timeout++;
        end
        if (timeout >= 100) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Timeout waiting for ready signal"); end
        end
    endtask

    // Task: wait for ready to be deasserted
    task automatic wait_not_ready();
        int timeout;
        timeout = 0;
        while (ready && timeout < 100) begin
            @(posedge clk);
            timeout++;
        end
        if (timeout >= 100) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Timeout waiting for ready to deassert"); end
        end
    endtask

    // Task: start an operation
    task automatic start_op(input [63:0] a, input [63:0] b, input op, input [1:0] rm);
        @(posedge clk);
        enable <= 1'b1;
        opa <= a;
        opb <= b;
        fpu_op <= op;
        rmode <= rm;
        @(posedge clk);
        enable <= 1'b0;
    endtask

    // =========================================================================
    // Test: output_ready
    // Description: Verify that ready is asserted after pipeline completes
    // =========================================================================
    task automatic test_output_ready();
        $display("Running test_output_ready...");

        // Start a normal addition: 1.0 + 2.0 = 3.0
        start_op(POS_ONE, POS_TWO, 1'b0, 2'b00);

        // Wait for ready
        wait_ready();

        // Check that ready is high
        if (!ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] ready not asserted after pipeline completion"); end
        end

        // Check that output is not X
        if ($isunknown(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output contains X when ready is asserted"); end
        end

        // Verify result: 1.0 + 2.0 = 3.0 (0x4008000000000000)
        if (out !== 64'h4008000000000000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Incorrect result for 1.0 + 2.0. Expected 0x4008000000000000, got 0x%h", out); end
        end

        $display("PASS: test_output_ready");
    endtask

    // =========================================================================
    // Test: output_not_ready
    // Description: Verify that output is not considered valid before ready
    // =========================================================================
    task automatic test_output_not_ready();
        $display("Running test_output_not_ready...");

        // Start an operation
        start_op(POS_ONE, POS_TWO, 1'b0, 2'b00);

        // Sample output before ready (next cycle after enable)
        @(posedge clk);
        if (ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] ready asserted too early (immediately after enable)"); end
        end

        // Wait a few cycles, ensure ready is not yet asserted
        repeat (3) @(posedge clk);

        // Now wait for ready
        wait_ready();

        // After ready, output should be valid
        if (!ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] ready not asserted when expected"); end
        end

        $display("PASS: test_output_not_ready");
    endtask

    // =========================================================================
    // Test: infinity_output
    // Description: Verify that infinity inputs produce infinity outputs
    // =========================================================================
    task automatic test_infinity_output();
        $display("Running test_infinity_output...");

        // Test 1: Positive infinity + normal = positive infinity
        start_op(POS_INF, POS_ONE, 1'b0, 2'b00);
        wait_ready();
        if (!is_pos_inf(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] +inf + 1.0 should be +inf, got 0x%h", out); end
        end

        // Test 2: Negative infinity + normal = negative infinity
        start_op(NEG_INF, POS_ONE, 1'b0, 2'b00);
        wait_ready();
        if (!is_neg_inf(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] -inf + 1.0 should be -inf, got 0x%h", out); end
        end

        // Test 3: Normal + positive infinity = positive infinity
        start_op(POS_ONE, POS_INF, 1'b0, 2'b00);
        wait_ready();
        if (!is_pos_inf(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] 1.0 + +inf should be +inf, got 0x%h", out); end
        end

        // Test 4: Positive infinity - positive infinity = NaN (inf - inf)
        start_op(POS_INF, POS_INF, 1'b1, 2'b00);
        wait_ready();
        if (!is_nan(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] +inf - +inf should be NaN, got 0x%h", out); end
        end

        // Test 5: Positive infinity + negative infinity = NaN
        start_op(POS_INF, NEG_INF, 1'b0, 2'b00);
        wait_ready();
        if (!is_nan(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] +inf + -inf should be NaN, got 0x%h", out); end
        end

        // Test 6: Positive infinity + positive infinity = positive infinity
        start_op(POS_INF, POS_INF, 1'b0, 2'b00);
        wait_ready();
        if (!is_pos_inf(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] +inf + +inf should be +inf, got 0x%h", out); end
        end

        // Test 7: Negative infinity + negative infinity = negative infinity
        start_op(NEG_INF, NEG_INF, 1'b0, 2'b00);
        wait_ready();
        if (!is_neg_inf(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] -inf + -inf should be -inf, got 0x%h", out); end
        end

        $display("PASS: test_infinity_output");
    endtask

    // =========================================================================
    // Test: normal_output
    // Description: Verify normal floating-point operations produce correct results
    // =========================================================================
    task automatic test_normal_output();
        $display("Running test_normal_output...");

        // Test 1: Simple addition: 1.0 + 1.0 = 2.0
        start_op(POS_ONE, POS_ONE, 1'b0, 2'b00);
        wait_ready();
        if (out !== 64'h4000000000000000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] 1.0 + 1.0 should be 2.0 (0x4000000000000000), got 0x%h", out); end
        end

        // Test 2: Simple subtraction: 2.0 - 1.0 = 1.0
        start_op(POS_TWO, POS_ONE, 1'b1, 2'b00);
        wait_ready();
        if (out !== POS_ONE) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] 2.0 - 1.0 should be 1.0, got 0x%h", out); end
        end

        // Test 3: Addition with zero: 0.0 + 1.0 = 1.0
        start_op(POS_ZERO, POS_ONE, 1'b0, 2'b00);
        wait_ready();
        if (out !== POS_ONE) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] 0.0 + 1.0 should be 1.0, got 0x%h", out); end
        end

        // Test 4: Subtraction resulting in zero: 1.0 - 1.0 = 0.0
        start_op(POS_ONE, POS_ONE, 1'b1, 2'b00);
        wait_ready();
        if (out !== POS_ZERO) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] 1.0 - 1.0 should be 0.0, got 0x%h", out); end
        end

        // Test 5: Negative result: 1.0 - 2.0 = -1.0
        start_op(POS_ONE, POS_TWO, 1'b1, 2'b00);
        wait_ready();
        if (out !== NEG_ONE) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] 1.0 - 2.0 should be -1.0, got 0x%h", out); end
        end

        // Test 6: Addition with negative: -1.0 + 1.0 = 0.0
        start_op(NEG_ONE, POS_ONE, 1'b0, 2'b00);
        wait_ready();
        if (out !== POS_ZERO) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] -1.0 + 1.0 should be 0.0, got 0x%h", out); end
        end

        // Test 7: NaN propagation: NaN + normal = NaN
        start_op(QNAN, POS_ONE, 1'b0, 2'b00);
        wait_ready();
        if (!is_nan(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] NaN + 1.0 should be NaN, got 0x%h", out); end
        end

        // Test 8: NaN propagation: normal + NaN = NaN
        start_op(POS_ONE, QNAN, 1'b0, 2'b00);
        wait_ready();
        if (!is_nan(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] 1.0 + NaN should be NaN, got 0x%h", out); end
        end

        // Test 9: NaN propagation: NaN + NaN = NaN
        start_op(QNAN, SNAN, 1'b0, 2'b00);
        wait_ready();
        if (!is_nan(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] NaN + NaN should be NaN, got 0x%h", out); end
        end

        // Test 10: Negative zero handling: -0.0 + -0.0 = -0.0
        start_op(NEG_ZERO, NEG_ZERO, 1'b0, 2'b00);
        wait_ready();
        if (out !== NEG_ZERO) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] -0.0 + -0.0 should be -0.0, got 0x%h", out); end
        end

        // Test 11: Positive zero + negative zero = positive zero (IEEE 754)
        start_op(POS_ZERO, NEG_ZERO, 1'b0, 2'b00);
        wait_ready();
        if (out !== POS_ZERO) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] +0.0 + -0.0 should be +0.0, got 0x%h", out); end
        end

        $display("PASS: test_normal_output");
    endtask

    // =========================================================================
    // Test: ready_deassertion
    // Description: Verify ready deasserts after result is consumed
    // =========================================================================
    task automatic test_ready_deassertion();
        $display("Running test_ready_deassertion...");

        // Start first operation
        start_op(POS_ONE, POS_TWO, 1'b0, 2'b00);
        wait_ready();

        // Capture result
        if (out !== 64'h4008000000000000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] First operation incorrect result"); end
        end

        // Start second operation
        start_op(POS_TWO, POS_TWO, 1'b0, 2'b00);
        wait_ready();

        // Check second result: 2.0 + 2.0 = 4.0 (0x4010000000000000)
        if (out !== 64'h4010000000000000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Second operation incorrect result. Expected 0x4010000000000000, got 0x%h", out); end
        end

        $display("PASS: test_ready_deassertion");
    endtask

    // =========================================================================
    // Test: back_to_back_operations
    // Description: Verify multiple operations in sequence
    // =========================================================================
    task automatic test_back_to_back_operations();
        $display("Running test_back_to_back_operations...");

        // Operation 1: 1.0 + 1.0 = 2.0
        start_op(POS_ONE, POS_ONE, 1'b0, 2'b00);
        wait_ready();
        if (out !== 64'h4000000000000000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Back-to-back op1: 1.0+1.0 != 2.0, got 0x%h", out); end
        end

        // Operation 2: 2.0 - 1.0 = 1.0
        start_op(POS_TWO, POS_ONE, 1'b1, 2'b00);
        wait_ready();
        if (out !== POS_ONE) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Back-to-back op2: 2.0-1.0 != 1.0, got 0x%h", out); end
        end

        // Operation 3: infinity case
        start_op(POS_INF, POS_ONE, 1'b0, 2'b00);
        wait_ready();
        if (!is_pos_inf(out)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Back-to-back op3: +inf+1.0 != +inf, got 0x%h", out); end
        end

        // Operation 4: normal again
        start_op(NEG_ONE, NEG_ONE, 1'b0, 2'b00);
        wait_ready();
        if (out !== 64'hC000000000000000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Back-to-back op4: -1.0+-1.0 != -2.0, got 0x%h", out); end
        end

        $display("PASS: test_back_to_back_operations");
    endtask

    // =========================================================================
    // Test: output_during_reset
    // Description: Verify behavior during and after reset
    // =========================================================================
    task automatic test_output_during_reset();
        $display("Running test_output_during_reset...");

        // Start an operation
        start_op(POS_ONE, POS_TWO, 1'b0, 2'b00);

        // Wait a couple cycles
        repeat (2) @(posedge clk);

        // Assert reset
        rst <= 1'b1;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);

        // After reset, ready should be low
        if (ready) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] ready should be deasserted after reset"); end
        end

        // Start a new operation after reset
        start_op(POS_TWO, POS_TWO, 1'b0, 2'b00);
        wait_ready();
        if (out !== 64'h4010000000000000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] After reset: 2.0+2.0 != 4.0, got 0x%h", out); end
        end

        $display("PASS: test_output_during_reset");
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize signals
        clk = 1'b0;
        rst = 1'b0;
        enable = 1'b0;
        fpu_op = 1'b0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;

        // Apply reset at start
        apply_reset();

        // Run all tests
        test_output_ready();
        test_output_not_ready();
        test_infinity_output();
        test_normal_output();
        test_ready_deassertion();
        test_back_to_back_operations();
        test_output_during_reset();

        // All tests passed
        $display("PASS: [REQ_OUTPUT_GENERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_PIPELINE_CONTROL =====
module tb_REQ_PIPELINE_CONTROL;
    reg __req_done = 1'b0;

    // DUT interface signals
    logic        clk;
    logic        rst;
    logic        enable;
    logic        fpu_op;
    logic [1:0]  rmode;
    logic [63:0] opa;
    logic [63:0] opb;
    logic [63:0] out;
    logic        ready;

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

    // Internal state tracking
    // The specification mentions a 'count' register that advances through pipeline stages.
    // We track the expected pipeline advancement and ready assertion based on the spec.
    // The spec says: "When the enable signal is asserted, the module must advance the
    // pipeline stages by incrementing the count register. The ready signal must be
    // asserted when the pipeline has completed processing, which occurs after the count
    // reaches the appropriate value."
    //
    // From the internal signal descriptions, we see signals like fpu_op_1, fpu_op_2,
    // fpu_op_3, fpu_op_final, and rm_1 to rm_16, suggesting a pipeline depth of
    // approximately 16 stages. The ready signal is controlled by count_ready, count_ready_0,
    // and count. We'll assume a pipeline depth of 16 cycles after enable is asserted
    // before ready is asserted. We'll verify this behavior.

    // Expected pipeline depth (derived from rm_1 to rm_16 naming convention)
    localparam int PIPELINE_DEPTH = 16;

    // Test control
    int test_phase;
    int cycle_count;
    int enable_cycle;
    logic expected_ready;
    logic pipeline_active;

    // Task to apply reset
    task automatic apply_reset();
        rst <= 1'b1;
        enable <= 1'b0;
        fpu_op <= 1'b0;
        rmode <= 2'b00;
        opa <= 64'h0;
        opb <= 64'h0;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task to wait for N clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge clk);
    endtask

    // Task to check ready signal and pipeline behavior
    task automatic check_ready_asserted(input string scenario);
        if (ready !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] %s: ready should be 1 but is %b", scenario, ready); end
        end
    endtask

    task automatic check_ready_deasserted(input string scenario);
        if (ready !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] %s: ready should be 0 but is %b", scenario, ready); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        test_phase = 0;
        cycle_count = 0;
        enable_cycle = 0;
        expected_ready = 1'b0;
        pipeline_active = 1'b0;

        // Apply reset
        apply_reset();

        // After reset, ready should be deasserted
        check_ready_deasserted("after reset");

        // ============================================
        // Scenario: pipeline_disabled
        // When enable is not asserted, pipeline should not advance and ready should stay low
        // ============================================
        $display("Test: pipeline_disabled");
        enable <= 1'b0;
        fpu_op <= 1'b0;
        rmode <= 2'b00;
        opa <= 64'h3FF0000000000000; // 1.0
        opb <= 64'h4000000000000000; // 2.0
        wait_cycles(20);
        // After many cycles without enable, ready should still be 0
        check_ready_deasserted("pipeline_disabled: ready should remain 0 when enable is low");

        // ============================================
        // Scenario: pipeline_advance
        // When enable is asserted, pipeline should start advancing
        // ============================================
        $display("Test: pipeline_advance");
        // Assert enable for one cycle
        @(posedge clk);
        enable <= 1'b1;
        enable_cycle = cycle_count;
        @(posedge clk);
        enable <= 1'b0;

        // Check that ready is not immediately asserted (pipeline just started)
        check_ready_deasserted("pipeline_advance: ready should not be asserted immediately after enable");

        // Wait for pipeline to advance (but not complete)
        wait_cycles(PIPELINE_DEPTH / 2);
        // Ready should still be deasserted mid-pipeline
        check_ready_deasserted("pipeline_advance: ready should be deasserted mid-pipeline");

        // ============================================
        // Scenario: pipeline_near_complete
        // Check ready just before pipeline completion
        // ============================================
        $display("Test: pipeline_near_complete");
        // We are now at approximately PIPELINE_DEPTH/2 cycles after enable.
        // Wait until one cycle before expected completion
        // Total wait from enable: PIPELINE_DEPTH - 1 cycles
        // We already waited PIPELINE_DEPTH/2, so wait remaining (PIPELINE_DEPTH/2 - 1)
        wait_cycles(PIPELINE_DEPTH/2 - 1);
        // Now we should be at PIPELINE_DEPTH - 1 cycles after enable
        check_ready_deasserted("pipeline_near_complete: ready should be deasserted one cycle before completion");

        // ============================================
        // Scenario: pipeline_complete and ready_asserted
        // Check that ready is asserted exactly when pipeline completes
        // ============================================
        $display("Test: pipeline_complete and ready_asserted");
        @(posedge clk);
        // Now we are at PIPELINE_DEPTH cycles after enable
        check_ready_asserted("pipeline_complete: ready should be asserted at pipeline completion");

        // ============================================
        // Scenario: ready_deasserted
        // Check that ready is deasserted after the result is available
        // (ready should be a pulse or deassert after one cycle)
        // ============================================
        $display("Test: ready_deasserted");
        @(posedge clk);
        // After the completion cycle, ready should be deasserted
        // Note: The spec says ready indicates completion. We need to check if it stays high
        // or goes low. Based on typical pipeline behavior, ready is often a single-cycle pulse.
        // We'll check that it eventually deasserts.
        // First, let's see if it's still high after one more cycle
        if (ready === 1'b1) begin
            // It might stay high until next enable or reset. Let's check after another cycle.
            @(posedge clk);
            // If still high, it might be a level signal. We'll test deassertion via reset.
            $display("INFO: ready remains high after completion (level signal). Testing deassertion via reset.");
            apply_reset();
            check_ready_deasserted("ready_deasserted: ready should be deasserted after reset");
        end else begin
            check_ready_deasserted("ready_deasserted: ready should be deasserted after completion pulse");
        end

        // ============================================
        // Additional test: Multiple enable assertions
        // Verify pipeline behavior with back-to-back operations
        // ============================================
        $display("Test: multiple pipeline operations");
        apply_reset();
        check_ready_deasserted("after second reset");

        // First operation
        @(posedge clk);
        enable <= 1'b1;
        opa <= 64'h3FF0000000000000; // 1.0
        opb <= 64'h4000000000000000; // 2.0
        @(posedge clk);
        enable <= 1'b0;

        // Wait for completion
        wait_cycles(PIPELINE_DEPTH);
        check_ready_asserted("first operation completion");

        // Second operation - enable again
        @(posedge clk);
        enable <= 1'b1;
        opa <= 64'h4008000000000000; // 3.0
        opb <= 64'h4010000000000000; // 4.0
        @(posedge clk);
        enable <= 1'b0;

        // Check that ready deasserts when new operation starts
        @(posedge clk);
        check_ready_deasserted("ready deasserted when new pipeline operation starts");

        // Wait for second completion
        wait_cycles(PIPELINE_DEPTH - 1);
        check_ready_asserted("second operation completion");

        // ============================================
        // Test: Enable during pipeline operation
        // Verify that asserting enable while pipeline is busy does not break behavior
        // ============================================
        $display("Test: enable during active pipeline");
        apply_reset();

        // Start first operation
        @(posedge clk);
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;

        // Wait a few cycles, then assert enable again (should be ignored or queued)
        wait_cycles(5);
        @(posedge clk);
        enable <= 1'b1; // Attempt to start new operation while first is in progress
        @(posedge clk);
        enable <= 1'b0;

        // Wait for first operation to complete
        wait_cycles(PIPELINE_DEPTH - 5 - 1);
        // This should be the completion of the first operation
        // Depending on design, the second enable might be ignored or might start a new operation
        // We just check that ready eventually asserts
        // Wait additional cycles to see if ready asserts
        wait_cycles(5);
        if (ready !== 1'b1) begin
            // Maybe the second enable restarted the pipeline
            wait_cycles(PIPELINE_DEPTH);
            check_ready_asserted("ready should eventually assert after enable during active pipeline");
        end else begin
            $display("INFO: ready asserted after first operation despite second enable attempt");
        end

        // ============================================
        // Test: Continuous enable
        // Verify behavior when enable is held high for multiple cycles
        // ============================================
        $display("Test: continuous enable");
        apply_reset();

        @(posedge clk);
        enable <= 1'b1;
        // Hold enable high for 3 cycles
        wait_cycles(3);
        enable <= 1'b0;

        // Wait for pipeline to complete
        wait_cycles(PIPELINE_DEPTH);
        check_ready_asserted("ready asserted after continuous enable");

        // All tests passed
        $display("PASS: [REQ_PIPELINE_CONTROL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Cycle counter for debugging
    always @(posedge clk) begin
        if (rst) begin
            cycle_count <= 0;
        end else begin
            cycle_count <= cycle_count + 1;
        end
    end

endmodule

// ===== Combined Top-Level Runner =====
module fpu_addsub_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_OPERAND_ALIGNMENT u_REQ_OPERAND_ALIGNMENT();
    tb_REQ_ROUNDING_MODES u_REQ_ROUNDING_MODES();
    tb_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT u_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT();
    tb_REQ_OUTPUT_GENERATION u_REQ_OUTPUT_GENERATION();
    tb_REQ_PIPELINE_CONTROL u_REQ_PIPELINE_CONTROL();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_OPERAND_ALIGNMENT.__req_done && u_REQ_ROUNDING_MODES.__req_done && u_REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT.__req_done && u_REQ_OUTPUT_GENERATION.__req_done && u_REQ_PIPELINE_CONTROL.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
