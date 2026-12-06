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

    // Maximum pipeline latency (generous bound to avoid false timeouts)
    localparam integer MAX_WAIT_CYCLES = 200;

    // ============================================================
    // Helper: convert double-precision bits to real
    // ============================================================
    function real bits_to_real;
        input [63:0] bits;
        reg [10:0] exp;
        reg [51:0] mant;
        reg        sign;
        real       val;
        integer    i;
        begin
            sign = bits[63];
            exp  = bits[62:52];
            mant = bits[51:0];
            if (exp == 11'h7FF) begin
                if (mant == 52'h0)
                    bits_to_real = sign ? -1.0/0.0 : 1.0/0.0;
                else
                    bits_to_real = 0.0/0.0;
            end else if (exp == 11'h000) begin
                val = 0.0;
                for (i = 0; i < 52; i = i + 1) begin
                    if (mant[51-i])
                        val = val + 2.0**(-i-1);
                end
                val = val * 2.0**(-1022);
                bits_to_real = sign ? -val : val;
            end else begin
                val = 1.0;
                for (i = 0; i < 52; i = i + 1) begin
                    if (mant[51-i])
                        val = val + 2.0**(-i-1);
                end
                val = val * 2.0**(exp - 1023);
                bits_to_real = sign ? -val : val;
            end
        end
    endfunction

    // ============================================================
    // Helper: convert real to double-precision bits (approximate)
    // ============================================================
    function [63:0] real_to_bits;
        input real r;
        reg [63:0] result;
        reg [10:0] exp;
        reg [51:0] mant;
        reg        sign;
        real       abs_r, frac;
        integer    e;
        begin
            if (r == 0.0) begin
                real_to_bits = 64'h0;
            end else if (r != r) begin
                real_to_bits = 64'h7FF8000000000000;
            end else if (r == 1.0/0.0) begin
                real_to_bits = 64'h7FF0000000000000;
            end else if (r == -1.0/0.0) begin
                real_to_bits = 64'hFFF0000000000000;
            end else begin
                sign = (r < 0.0) ? 1'b1 : 1'b0;
                abs_r = sign ? -r : r;
                e = 0;
                if (abs_r >= 1.0) begin
                    while (abs_r >= 2.0) begin
                        abs_r = abs_r / 2.0;
                        e = e + 1;
                    end
                end else begin
                    while (abs_r < 1.0) begin
                        abs_r = abs_r * 2.0;
                        e = e - 1;
                    end
                end
                exp = e + 1023;
                if (exp >= 11'h7FF) begin
                    real_to_bits = sign ? 64'hFFF0000000000000 : 64'h7FF0000000000000;
                end else if (exp <= 0) begin
                    real_to_bits = sign ? 64'h8000000000000000 : 64'h0;
                end else begin
                    frac = abs_r - 1.0;
                    mant = 52'h0;
                    for (e = 0; e < 52; e = e + 1) begin
                        frac = frac * 2.0;
                        if (frac >= 1.0) begin
                            mant[51-e] = 1'b1;
                            frac = frac - 1.0;
                        end
                    end
                    result = {sign, exp, mant};
                    real_to_bits = result;
                end
            end
        end
    endfunction

    // ============================================================
    // Task: wait for ready with timeout
    // ============================================================
    task automatic wait_ready;
        input string description;
        integer cycle_count;
        begin
            cycle_count = 0;
            while (ready !== 1'b1 && cycle_count < MAX_WAIT_CYCLES) begin
                @(negedge clk);
                cycle_count = cycle_count + 1;
            end
            if (cycle_count >= MAX_WAIT_CYCLES) begin
                $fatal(1, "FAIL: [REQ_ROUNDING_MODES] Timeout waiting for ready: %s", description);
            end
        end
    endtask

    // ============================================================
    // Task: apply stimulus and check result
    // Drives inputs on negedge, holds enable for 3 cycles,
    // then deasserts enable and waits for ready.
    // ============================================================
    task automatic apply_and_check;
        input [63:0] a;
        input [63:0] b;
        input        op;
        input [1:0]  rnd_mode;
        input [63:0] expected;
        input string description;
        integer hold_count;
        begin
            // Drive stimulus on negedge to avoid races with DUT posedge sampling
            @(negedge clk);
            enable <= 1'b1;
            fpu_op <= op;
            rmode  <= rnd_mode;
            opa    <= a;
            opb    <= b;

            // Hold enable high for 3 cycles to ensure DUT captures it
            for (hold_count = 0; hold_count < 3; hold_count = hold_count + 1) begin
                @(negedge clk);
            end

            // Deassert enable and clear inputs
            enable <= 1'b0;
            fpu_op <= 1'b0;
            rmode  <= 2'b00;
            opa    <= 64'h0;
            opb    <= 64'h0;

            // Wait for ready with timeout
            wait_ready(description);

            // Sample result one more negedge after ready to ensure stability
            @(negedge clk);
            if (out !== expected) begin
                $fatal(1, "FAIL: [REQ_ROUNDING_MODES] %s: opa=%h opb=%h op=%0d rmode=%2b expected=%h got=%h",
                       description, a, b, op, rnd_mode, expected, out);
            end
            // Wait a cycle before next test
            @(negedge clk);
        end
    endtask

    // ============================================================
    // Task: reset DUT
    // ============================================================
    task automatic do_reset;
        integer i;
        begin
            @(negedge clk);
            rst    <= 1'b1;
            enable <= 1'b0;
            fpu_op <= 1'b0;
            rmode  <= 2'b00;
            opa    <= 64'h0;
            opb    <= 64'h0;
            // Hold reset for several cycles to clear pipeline
            for (i = 0; i < 10; i = i + 1) begin
                @(negedge clk);
            end
            rst    <= 1'b0;
            // Wait additional cycles for pipeline to stabilize
            for (i = 0; i < 10; i = i + 1) begin
                @(negedge clk);
            end
        end
    endtask

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        // Initialize
        clk = 0;
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;

        // Apply reset
        do_reset();

        // --------------------------------------------------------
        // Test 1: Round to Nearest Even (rmode = 00)
        // --------------------------------------------------------
        $display("Testing round-to-nearest-even (rmode=00)");

        // Case 1.1: Exact result, no rounding needed
        apply_and_check(
            64'h3FF0000000000000, // 1.0
            64'h4000000000000000, // 2.0
            1'b0,                 // add
            2'b00,                // round nearest even
            64'h4008000000000000, // 3.0
            "rne: 1.0 + 2.0 = 3.0"
        );

        // Case 1.2: Subtraction with exact result
        apply_and_check(
            64'h4000000000000000, // 2.0
            64'h3FF0000000000000, // 1.0
            1'b1,                 // sub
            2'b00,
            64'h3FF0000000000000, // 1.0
            "rne: 2.0 - 1.0 = 1.0"
        );

        // Case 1.3: Result requiring round-to-nearest-even (round down)
        // 1.0 + 2^-54: less than half ULP, should round down to 1.0
        apply_and_check(
            64'h3FF0000000000000, // 1.0
            64'h3C90000000000000, // 2^-54
            1'b0,
            2'b00,
            64'h3FF0000000000000, // 1.0 (round down)
            "rne: 1.0 + 2^-54 rounds to 1.0"
        );

        // Case 1.4: Tie case: 1.0 + 2^-53 (exactly half ULP of 1.0)
        // 1.0 has LSB 0, so round to nearest even rounds down to 1.0.
        apply_and_check(
            64'h3FF0000000000000, // 1.0
            64'h3CA0000000000000, // 2^-53
            1'b0,
            2'b00,
            64'h3FF0000000000000, // 1.0 (round to even, down)
            "rne: 1.0 + 2^-53 (tie) rounds to 1.0 (even)"
        );

        // Case 1.5: Tie case where rounding up makes even
        // 1.0 + 2^-52 + 2^-53 = 1.0 + 1.5 ULP
        // This is exactly halfway between 1.0+2^-52 and 1.0+2^-51.
        // 1.0+2^-52 has LSB 1, 1.0+2^-51 has LSB 0.
        // Round to nearest even: round up to 1.0+2^-51.
        apply_and_check(
            64'h3FF0000000000000, // 1.0
            64'h3CB0000000000000, // 2^-52 + 2^-53 = 1.5 * 2^-52
            1'b0,
            2'b00,
            64'h3FF0000000000002, // 1.0 + 2^-51 (0x3FF0000000000002)
            "rne: 1.0 + 1.5*ULP rounds up to 1.0+2*ULP (even)"
        );

        // --------------------------------------------------------
        // Test 2: Round toward Zero (rmode = 01)
        // --------------------------------------------------------
        $display("Testing round-toward-zero (rmode=01)");

        // Case 2.1: Positive result, round down toward zero
        apply_and_check(
            64'h3FF0000000000000, // 1.0
            64'h3CA0000000000000, // 2^-53
            1'b0,
            2'b01,                // round toward zero
            64'h3FF0000000000000, // 1.0
            "rz: 1.0 + 2^-53 rounds to 1.0"
        );

        // Case 2.2: Negative result, round up toward zero (less negative)
        apply_and_check(
            64'hBFF0000000000000, // -1.0
            64'h3CA0000000000000, // 2^-53
            1'b0,                 // add: -1.0 + 2^-53
            2'b01,
            64'hBFF0000000000000, // -1.0 (round toward zero)
            "rz: -1.0 + 2^-53 rounds to -1.0"
        );

        // Case 2.3: Subtraction resulting in positive, round toward zero
        apply_and_check(
            64'h4000000000000000, // 2.0
            64'h3FEFFFFFFFFFFFFF, // 1.0 - 2^-53 (approx)
            1'b1,                 // sub
            2'b01,
            64'h3FF0000000000000, // 1.0 (round toward zero)
            "rz: 2.0 - (1.0 - epsilon) rounds to 1.0"
        );

        // --------------------------------------------------------
        // Test 3: Round toward +Infinity (rmode = 10)
        // --------------------------------------------------------
        $display("Testing round-toward-positive-infinity (rmode=10)");

        // Case 3.1: Positive result, round up
        apply_and_check(
            64'h3FF0000000000000, // 1.0
            64'h3CA0000000000000, // 2^-53
            1'b0,
            2'b10,                // round toward +inf
            64'h3FF0000000000001, // 1.0 + 2^-52
            "rpi: 1.0 + 2^-53 rounds up to 1.0+ULP"
        );

        // Case 3.2: Negative result, round up (less negative)
        apply_and_check(
            64'hBFF0000000000000, // -1.0
            64'h3CA0000000000000, // 2^-53
            1'b1,                 // sub: -1.0 - 2^-53
            2'b10,
            64'hBFF0000000000000, // -1.0
            "rpi: -1.0 - 2^-53 rounds up to -1.0"
        );

        // Case 3.3: Exact result, no rounding needed
        apply_and_check(
            64'h3FF0000000000000, // 1.0
            64'h4000000000000000, // 2.0
            1'b0,
            2'b10,
            64'h4008000000000000, // 3.0
            "rpi: 1.0 + 2.0 = 3.0 exact"
        );

        // --------------------------------------------------------
        // Test 4: Round toward -Infinity (rmode = 11)
        // --------------------------------------------------------
        $display("Testing round-toward-negative-infinity (rmode=11)");

        // Case 4.1: Positive result, round down
        apply_and_check(
            64'h3FF0000000000000, // 1.0
            64'h3CA0000000000000, // 2^-53
            1'b0,
            2'b11,                // round toward -inf
            64'h3FF0000000000000, // 1.0
            "rni: 1.0 + 2^-53 rounds down to 1.0"
        );

        // Case 4.2: Negative result, round down (more negative)
        apply_and_check(
            64'hBFF0000000000000, // -1.0
            64'h3CA0000000000000, // 2^-53
            1'b1,                 // sub: -1.0 - 2^-53
            2'b11,
            64'hBFF0000000000001, // -1.0 - 2^-52
            "rni: -1.0 - 2^-53 rounds down to -1.0-ULP"
        );

        // Case 4.3: Exact result
        apply_and_check(
            64'h4000000000000000, // 2.0
            64'h3FF0000000000000, // 1.0
            1'b1,                 // sub: 2.0 - 1.0 = 1.0
            2'b11,
            64'h3FF0000000000000, // 1.0
            "rni: 2.0 - 1.0 = 1.0 exact"
        );

        // --------------------------------------------------------
        // Test 5: Rounding triggers - overflow
        // --------------------------------------------------------
        $display("Testing rounding triggers - overflow");

        // rmode=00 (nearest even): overflow to +inf
        apply_and_check(
            64'h7FEFFFFFFFFFFFFF, // near max
            64'h7FEFFFFFFFFFFFFF, // near max
            1'b0,
            2'b00,
            64'h7FF0000000000000, // +inf
            "rne: overflow to +inf"
        );

        // rmode=01 (toward zero): overflow to max finite
        apply_and_check(
            64'h7FEFFFFFFFFFFFFF,
            64'h7FEFFFFFFFFFFFFF,
            1'b0,
            2'b01,
            64'h7FEFFFFFFFFFFFFF, // max finite
            "rz: overflow to max finite"
        );

        // rmode=10 (toward +inf): overflow to +inf
        apply_and_check(
            64'h7FEFFFFFFFFFFFFF,
            64'h7FEFFFFFFFFFFFFF,
            1'b0,
            2'b10,
            64'h7FF0000000000000, // +inf
            "rpi: overflow to +inf"
        );

        // rmode=11 (toward -inf): overflow to max finite
        apply_and_check(
            64'h7FEFFFFFFFFFFFFF,
            64'h7FEFFFFFFFFFFFFF,
            1'b0,
            2'b11,
            64'h7FEFFFFFFFFFFFFF, // max finite
            "rni: overflow to max finite"
        );

        // --------------------------------------------------------
        // Test 6: Rounding triggers - underflow
        // --------------------------------------------------------
        $display("Testing rounding triggers - underflow");

        // rmode=00 (nearest even): underflow to min denormal
        apply_and_check(
            64'h0010000000000000, // min normal (2^-1022)
            64'h000FFFFFFFFFFFFF, // max denormal (2^-1022 - 2^-1074)
            1'b1,                 // sub: min normal - max denormal = 2^-1074
            2'b00,
            64'h0000000000000001, // min denormal (2^-1074)
            "rne: underflow to min denormal"
        );

        // rmode=01 (toward zero): underflow to +0
        apply_and_check(
            64'h0010000000000000,
            64'h000FFFFFFFFFFFFF,
            1'b1,
            2'b01,
            64'h0000000000000000, // +0
            "rz: underflow to +0"
        );

        // rmode=10 (toward +inf): underflow to min denormal
        apply_and_check(
            64'h0010000000000000,
            64'h000FFFFFFFFFFFFF,
            1'b1,
            2'b10,
            64'h0000000000000001, // min denormal
            "rpi: underflow to min denormal"
        );

        // rmode=11 (toward -inf): underflow to +0
        apply_and_check(
            64'h0010000000000000,
            64'h000FFFFFFFFFFFFF,
            1'b1,
            2'b11,
            64'h0000000000000000, // +0
            "rni: underflow to +0"
        );

        // --------------------------------------------------------
        // Test 7: Negative underflow
        // --------------------------------------------------------
        $display("Testing negative underflow");

        // rmode=00: negative underflow to -min denormal
        apply_and_check(
            64'h8010000000000000, // -min normal
            64'h800FFFFFFFFFFFFF, // -max denormal
            1'b0,                 // add: -min + (-max) = -(min+max)
            2'b00,
            64'h8000000000000001, // -min denormal
            "rne: negative underflow to -min denormal"
        );

        // rmode=01 (toward zero): negative underflow to -0
        apply_and_check(
            64'h8010000000000000,
            64'h800FFFFFFFFFFFFF,
            1'b0,
            2'b01,
            64'h8000000000000000, // -0
            "rz: negative underflow to -0"
        );

        // rmode=10 (toward +inf): negative underflow to -0
        apply_and_check(
            64'h8010000000000000,
            64'h800FFFFFFFFFFFFF,
            1'b0,
            2'b10,
            64'h8000000000000000, // -0
            "rpi: negative underflow to -0"
        );

        // rmode=11 (toward -inf): negative underflow to -min denormal
        apply_and_check(
            64'h8010000000000000,
            64'h800FFFFFFFFFFFFF,
            1'b0,
            2'b11,
            64'h8000000000000001, // -min denormal
            "rni: negative underflow to -min denormal"
        );

        // --------------------------------------------------------
        // Test 8: Rounding with sign change
        // --------------------------------------------------------
        $display("Testing rounding with sign change");

        // 1.0 - (1.0 + ULP) = -ULP
        apply_and_check(
            64'h3FF0000000000000, // 1.0
            64'h3FF0000000000001, // 1.0 + 2^-52
            1'b1,                 // sub
            2'b00,                // rne
            64'hBCB0000000000000, // -2^-52
            "rne: 1.0 - (1.0+ULP) = -ULP"
        );

        // rmode=01 (toward zero): -ULP rounds to -0
        apply_and_check(
            64'h3FF0000000000000,
            64'h3FF0000000000001,
            1'b1,
            2'b01,
            64'h8000000000000000, // -0
            "rz: 1.0 - (1.0+ULP) rounds to -0"
        );

        // rmode=10 (toward +inf): -ULP rounds to -0
        apply_and_check(
            64'h3FF0000000000000,
            64'h3FF0000000000001,
            1'b1,
            2'b10,
            64'h8000000000000000, // -0
            "rpi: 1.0 - (1.0+ULP) rounds to -0"
        );

        // rmode=11 (toward -inf): -ULP rounds to -ULP
        apply_and_check(
            64'h3FF0000000000000,
            64'h3FF0000000000001,
            1'b1,
            2'b11,
            64'hBCB0000000000000, // -2^-52
            "rni: 1.0 - (1.0+ULP) rounds to -ULP"
        );

        // --------------------------------------------------------
        // Test 9: Rounding with zero result
        // --------------------------------------------------------
        $display("Testing rounding with zero result");

        // 1.0 - 1.0 = +0 (rne)
        apply_and_check(
            64'h3FF0000000000000,
            64'h3FF0000000000000,
            1'b1,
            2'b00,
            64'h0000000000000000, // +0
            "rne: 1.0 - 1.0 = +0"
        );

        // -1.0 + 1.0 = +0 (rne)
        apply_and_check(
            64'hBFF0000000000000,
            64'h3FF0000000000000,
            1'b0,
            2'b00,
            64'h0000000000000000, // +0
            "rne: -1.0 + 1.0 = +0"
        );

        // rmode=11 (toward -inf): -1.0 + 1.0 = -0
        apply_and_check(
            64'hBFF0000000000000,
            64'h3FF0000000000000,
            1'b0,
            2'b11,
            64'h8000000000000000, // -0
            "rni: -1.0 + 1.0 = -0"
        );

        // rmode=11: 1.0 - 1.0 = -0
        apply_and_check(
            64'h3FF0000000000000,
            64'h3FF0000000000000,
            1'b1,
            2'b11,
            64'h8000000000000000, // -0
            "rni: 1.0 - 1.0 = -0"
        );

        // --------------------------------------------------------
        // Test 10: Rounding with denormalized operands
        // --------------------------------------------------------
        $display("Testing rounding with denormals");

        // Denormal + denormal (exact)
        apply_and_check(
            64'h0000000000000001, // min denormal
            64'h0000000000000001, // min denormal
            1'b0,
            2'b00,
            64'h0000000000000002, // 2 * min denormal
            "rne: min denormal + min denormal"
        );

        // Normal + denormal: 1.0 + min denormal (rne rounds down)
        apply_and_check(
            64'h3FF0000000000000, // 1.0
            64'h0000000000000001, // min denormal
            1'b0,
            2'b00,
            64'h3FF0000000000000, // 1.0
            "rne: 1.0 + min denormal rounds to 1.0"
        );

        // rmode=10 (toward +inf): should round up to 1.0 + ULP
        apply_and_check(
            64'h3FF0000000000000,
            64'h0000000000000001,
            1'b0,
            2'b10,
            64'h3FF0000000000001, // 1.0 + ULP
            "rpi: 1.0 + min denormal rounds up"
        );

        // rmode=11 (toward -inf): should round down to 1.0
        apply_and_check(
            64'h3FF0000000000000,
            64'h0000000000000001,
            1'b0,
            2'b11,
            64'h3FF0000000000000, // 1.0
            "rni: 1.0 + min denormal rounds down"
        );

        // rmode=01 (toward zero): should round down to 1.0
        apply_and_check(
            64'h3FF0000000000000,
            64'h0000000000000001,
            1'b0,
            2'b01,
            64'h3FF0000000000000, // 1.0
            "rz: 1.0 + min denormal rounds down"
        );

        // --------------------------------------------------------
        // Test 11: Rounding with NaN operands
        // --------------------------------------------------------
        $display("Testing rounding with NaN");

        apply_and_check(
            64'h7FF8000000000000, // NaN
            64'h3FF0000000000000, // 1.0
            1'b0,
            2'b00,
            64'h7FF8000000000000, // NaN
            "rne: NaN + 1.0 = NaN"
        );

        apply_and_check(
            64'h7FF8000000000000,
            64'h3FF0000000000000,
            1'b0,
            2'b01,
            64'h7FF8000000000000,
            "rz: NaN + 1.0 = NaN"
        );

        apply_and_check(
            64'h7FF8000000000000,
            64'h3FF0000000000000,
            1'b0,
            2'b10,
            64'h7FF8000000000000,
            "rpi: NaN + 1.0 = NaN"
        );

        apply_and_check(
            64'h7FF8000000000000,
            64'h3FF0000000000000,
            1'b0,
            2'b11,
            64'h7FF8000000000000,
            "rni: NaN + 1.0 = NaN"
        );

        // --------------------------------------------------------
        // Test 12: Rounding with infinity operands
        // --------------------------------------------------------
        $display("Testing rounding with infinity");

        // inf + inf = inf
        apply_and_check(
            64'h7FF0000000000000, // +inf
            64'h7FF0000000000000, // +inf
            1'b0,
            2'b00,
            64'h7FF0000000000000, // +inf
            "rne: inf + inf = inf"
        );

        // inf - inf = NaN
        apply_and_check(
            64'h7FF0000000000000,
            64'h7FF0000000000000,
            1'b1,
            2'b00,
            64'h7FF8000000000000, // NaN
            "rne: inf - inf = NaN"
        );

        // inf + finite = inf, regardless of rounding mode
        apply_and_check(
            64'h7FF0000000000000,
            64'h3FF0000000000000,
            1'b0,
            2'b01,
            64'h7FF0000000000000,
            "rz: inf + 1.0 = inf"
        );

        apply_and_check(
            64'h7FF0000000000000,
            64'h3FF0000000000000,
            1'b0,
            2'b10,
            64'h7FF0000000000000,
            "rpi: inf + 1.0 = inf"
        );

        apply_and_check(
            64'h7FF0000000000000,
            64'h3FF0000000000000,
            1'b0,
            2'b11,
            64'h7FF0000000000000,
            "rni: inf + 1.0 = inf"
        );

        // --------------------------------------------------------
        // Test 13: Rounding with signed zero
        // --------------------------------------------------------
        $display("Testing rounding with signed zero");

        // +0 + +0 = +0
        apply_and_check(
            64'h0000000000000000,
            64'h0000000000000000,
            1'b0,
            2'b00,
            64'h0000000000000000,
            "rne: +0 + +0 = +0"
        );

        // -0 + -0 = -0
        apply_and_check(
            64'h8000000000000000,
            64'h8000000000000000,
            1'b0,
            2'b00,
            64'h8000000000000000,
            "rne: -0 + -0 = -0"
        );

        // +0 + -0 = +0 (rne)
        apply_and_check(
            64'h0000000000000000,
            64'h8000000000000000,
            1'b0,
            2'b00,
            64'h0000000000000000,
            "rne: +0 + -0 = +0"
        );

        // rmode=11 (toward -inf): +0 + -0 = -0
        apply_and_check(
            64'h0000000000000000,
            64'h8000000000000000,
            1'b0,
            2'b11,
            64'h8000000000000000,
            "rni: +0 + -0 = -0"
        );

        // --------------------------------------------------------
        // Test 14: Rounding with large exponent difference
        // --------------------------------------------------------
        $display("Testing rounding with large exponent difference");

        // 2^100 + 2^-52: small operand shifted out, rne rounds down
        apply_and_check(
            64'h4630000000000000, // 2^100
            64'h3CB0000000000000, // 2^-52
            1'b0,
            2'b00,
            64'h4630000000000000, // 2^100
            "rne: 2^100 + 2^-52 rounds to 2^100"
        );

        // rmode=10: should round up to 2^100 + ULP(2^100)
        apply_and_check(
            64'h4630000000000000,
            64'h3CB0000000000000,
            1'b0,
            2'b10,
            64'h4630000000000001, // 2^100 + 2^48
            "rpi: 2^100 + 2^-52 rounds up"
        );

        // rmode=11: should round down to 2^100
        apply_and_check(
            64'h4630000000000000,
            64'h3CB0000000000000,
            1'b0,
            2'b11,
            64'h4630000000000000,
            "rni: 2^100 + 2^-52 rounds down"
        );

        // rmode=01: should round down to 2^100
        apply_and_check(
            64'h4630000000000000,
            64'h3CB0000000000000,
            1'b0,
            2'b01,
            64'h4630000000000000,
            "rz: 2^100 + 2^-52 rounds down"
        );

        // --------------------------------------------------------
        // Test 15: Rounding with massive cancellation
        // --------------------------------------------------------
        $display("Testing rounding with massive cancellation");

        // (1.0 + ULP) - 1.0 = ULP (exact)
        apply_and_check(
            64'h3FF0000000000001, // 1.0 + 2^-52
            64'h3FF0000000000000, // 1.0
            1'b1,
            2'b00,
            64'h3CB0000000000000, // 2^-52
            "rne: (1.0+ULP) - 1.0 = ULP"
        );

        apply_and_check(
            64'h3FF0000000000001,
            64'h3FF0000000000000,
            1'b1,
            2'b01,
            64'h3CB0000000000000,
            "rz: (1.0+ULP) - 1.0 = ULP"
        );

        // --------------------------------------------------------
        // Test 16: Rounding with overflow in subtraction
        // --------------------------------------------------------
        $display("Testing rounding with overflow in subtraction");

        // -max - max = -inf (rne)
        apply_and_check(
            64'hFFEFFFFFFFFFFFFF, // -max
            64'h7FEFFFFFFFFFFFFF, // +max
            1'b1,                 // sub: -max - max
            2'b00,
            64'hFFF0000000000000, // -inf
            "rne: -max - max = -inf"
        );

        // rmode=01 (toward zero): overflow to -max finite
        apply_and_check(
            64'hFFEFFFFFFFFFFFFF,
            64'h7FEFFFFFFFFFFFFF,
            1'b1,
            2'b01,
            64'hFFEFFFFFFFFFFFFF, // -max finite
            "rz: -max - max = -max finite"
        );

        // rmode=10 (toward +inf): overflow to -max finite
        apply_and_check(
            64'hFFEFFFFFFFFFFFFF,
            64'h7FEFFFFFFFFFFFFF,
            1'b1,
            2'b10,
            64'hFFEFFFFFFFFFFFFF, // -max finite
            "rpi: -max - max = -max finite"
        );

        // rmode=11 (toward -inf): overflow to -inf
        apply_and_check(
            64'hFFEFFFFFFFFFFFFF,
            64'h7FEFFFFFFFFFFFFF,
            1'b1,
            2'b11,
            64'hFFF0000000000000, // -inf
            "rni: -max - max = -inf"
        );

        // --------------------------------------------------------
        // All tests passed
        // --------------------------------------------------------
        $display("PASS: [REQ_ROUNDING_MODES]");
        $finish;
    end

endmodule
