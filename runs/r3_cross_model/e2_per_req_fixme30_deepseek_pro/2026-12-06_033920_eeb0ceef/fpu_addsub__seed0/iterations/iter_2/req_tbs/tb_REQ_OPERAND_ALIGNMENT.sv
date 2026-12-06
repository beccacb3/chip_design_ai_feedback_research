module tb_REQ_OPERAND_ALIGNMENT;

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

    // Timeout parameter (max cycles to wait for ready)
    localparam integer TIMEOUT_CYCLES = 100;

    // Helper function: extract sign, exponent, mantissa from 64-bit double
    function automatic [10:0] get_exp(input [63:0] val);
        get_exp = val[62:52];
    endfunction

    function automatic [51:0] get_man(input [63:0] val);
        get_man = val[51:0];
    endfunction

    function automatic get_sign(input [63:0] val);
        get_sign = val[63];
    endfunction

    // Build a double from components
    function automatic [63:0] make_double(input sign, input [10:0] exp, input [51:0] man);
        make_double = {sign, exp, man};
    endfunction

    // Task: wait for ready and check result with timeout
    task automatic wait_ready_and_check(
        input [63:0] expected_out,
        input string  test_name
    );
        integer cycle_count;
        cycle_count = 0;
        // Wait for ready to be asserted, with timeout
        while (!ready && cycle_count < TIMEOUT_CYCLES) begin
            @(posedge clk);
            cycle_count = cycle_count + 1;
        end
        if (cycle_count >= TIMEOUT_CYCLES) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] %s: Timeout waiting for ready", test_name);
        end
        @(negedge clk); // sample at negedge to avoid races
        if (out !== expected_out) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] %s: Expected out=0x%h, got 0x%h",
                   test_name, expected_out, out);
        end
        @(posedge clk);
    endtask

    // Task: wait for ready and capture out (no expected check) with timeout
    task automatic wait_ready_and_capture(
        output [63:0] result
    );
        integer cycle_count;
        cycle_count = 0;
        while (!ready && cycle_count < TIMEOUT_CYCLES) begin
            @(posedge clk);
            cycle_count = cycle_count + 1;
        end
        if (cycle_count >= TIMEOUT_CYCLES) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] wait_ready_and_capture: Timeout waiting for ready");
        end
        @(negedge clk);
        result = out;
        @(posedge clk);
    endtask

    // Task: start a new operation
    // Drive inputs at negedge, hold enable for one full cycle
    task automatic start_op(
        input [63:0] a,
        input [63:0] b,
        input        op,
        input [1:0]  rnd
    );
        @(negedge clk);
        opa    <= a;
        opb    <= b;
        fpu_op <= op;
        rmode  <= rnd;
        enable <= 1'b1;
        @(negedge clk); // hold enable for one full cycle
        enable <= 1'b0;
    endtask

    // Task: reset DUT with proper timing
    task automatic do_reset;
        // Assert reset for multiple cycles
        rst    <= 1'b1;
        enable <= 1'b0;
        opa    <= 64'h0;
        opb    <= 64'h0;
        fpu_op <= 1'b0;
        rmode  <= 2'b0;
        repeat (4) @(posedge clk);
        // Release reset at negedge to avoid race
        @(negedge clk);
        rst <= 1'b0;
        // Wait a couple cycles for reset to propagate
        repeat (2) @(posedge clk);
    endtask

    // ============================================================
    // Test scenarios for REQ_OPERAND_ALIGNMENT
    // ============================================================

    // Test 1: no_alignment_shift (equal exponents)
    task automatic test_no_alignment_shift;
        reg [63:0] a, b, expected;
        // Two normalized numbers with same exponent
        // a = 1.0 * 2^0 = 1.0 => exp=1023, man=0
        // b = 1.0 * 2^0 = 1.0 => exp=1023, man=0
        // sum = 2.0 = 1.0 * 2^1 => exp=1024, man=0
        a = make_double(1'b0, 11'd1023, 52'h0000000000000);
        b = make_double(1'b0, 11'd1023, 52'h0000000000000);
        expected = make_double(1'b0, 11'd1024, 52'h0000000000000);

        start_op(a, b, 1'b0, 2'b00); // addition, round nearest
        wait_ready_and_check(expected, "no_alignment_shift");
    endtask

    // Test 2: alignment_shift (different exponents)
    task automatic test_alignment_shift;
        reg [63:0] a, b, expected;
        // a = 1.0 * 2^2 = 4.0 => exp=1025, man=0
        // b = 1.0 * 2^0 = 1.0 => exp=1023, man=0
        // sum = 5.0 = 1.25 * 2^2 => exp=1025, man=0x4000000000000 (0.25)
        a = make_double(1'b0, 11'd1025, 52'h0000000000000);
        b = make_double(1'b0, 11'd1023, 52'h0000000000000);
        expected = make_double(1'b0, 11'd1025, 52'h4000000000000);

        start_op(a, b, 1'b0, 2'b00);
        wait_ready_and_check(expected, "alignment_shift");
    endtask

    // Test 3: bits_shifted_out (shift causes loss of bits, rounding differs)
    task automatic test_bits_shifted_out;
        reg [63:0] a, b;
        // a = 2.0 = 0x4000000000000000
        // b = 1 + 2^-51 + 2^-52 = 0x3FF0000000000003
        // Exponent difference = 1. Align b: shift right 1.
        // b's 53-bit: 1.000...00011 (bits 1 and 0 set).
        // Shift right 1: bit 1 -> bit 0, bit 0 -> guard.
        // Aligned b: 0.1000...0001 with guard=1, sticky=0.
        // Sum: 1.1000...0001. LSB=1, guard=1, sticky=0.
        // Round to nearest even: LSB odd, round up -> 1.1000...0010.
        // Fraction: 0x8000000000002. Expected: 0x4008000000000002.
        // Round to zero: truncate -> 1.1000...0001.
        // Fraction: 0x8000000000001. Expected: 0x4008000000000001.

        a = 64'h4000000000000000; // 2.0
        b = 64'h3FF0000000000003; // 1 + 2^-51 + 2^-52

        // Test round to zero (rmode=01)
        start_op(a, b, 1'b0, 2'b01);
        wait_ready_and_check(64'h4008000000000001, "bits_shifted_out_rz");

        // Test round to nearest (rmode=00)
        start_op(a, b, 1'b0, 2'b00);
        wait_ready_and_check(64'h4008000000000002, "bits_shifted_out_rn");
    endtask

    // Test 4: no_bits_shifted_out (exponent difference but smaller mantissa has zeros in shifted out bits)
    task automatic test_no_bits_shifted_out;
        reg [63:0] a, b;
        reg [63:0] res_rz, res_rn;

        // a = 1024.0 = 0x4090000000000000
        // b = 1.5 = 0x3FF8000000000000 (fraction 0x8, no lower bits set)
        // Align b: shift right 10. b's 53-bit: 1.100...0.
        // Shift right 10: bits 9..0 are 0. No bits shifted out.
        // Round to zero and round to nearest should give same result.
        a = 64'h4090000000000000;
        b = 64'h3FF8000000000000;

        start_op(a, b, 1'b0, 2'b01); // rz
        wait_ready_and_capture(res_rz);

        start_op(a, b, 1'b0, 2'b00); // rn
        wait_ready_and_capture(res_rn);

        if (res_rz !== res_rn) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] no_bits_shifted_out: results differ: rz=0x%h, rn=0x%h", res_rz, res_rn);
        end
        if (res_rz === 64'hx) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] no_bits_shifted_out: result is X");
        end
    endtask

    // Test 5: small_operand_zero_exponent (zero or denormalized)
    task automatic test_small_operand_zero_exponent;
        reg [63:0] a, b, expected;

        // Case 1: b = 0.0
        a = 64'h4090000000000000; // 1024
        b = 64'h0000000000000000; // 0.0
        expected = a;
        start_op(a, b, 1'b0, 2'b00);
        wait_ready_and_check(expected, "small_operand_zero_exponent_zero");

        // Case 2: b = denormalized (exponent=0, mantissa!=0)
        // a = 1.0, b = smallest denormalized: 0.5 * 2^-1022
        // Align b to a: shift right 1022. b's mantissa (hidden=0) is 0.100...0.
        // Shift right 1022: all bits shifted out, sticky=1.
        // Result = a (since tiny < half ULP).
        a = 64'h3FF0000000000000; // 1.0
        b = 64'h0008000000000000; // denormalized: exp=0, man=0x8000000000000
        expected = a;
        start_op(a, b, 1'b0, 2'b00);
        wait_ready_and_check(expected, "small_operand_zero_exponent_denorm");
    endtask

    // Test 6: small_operand_nonzero_exponent (normal case)
    task automatic test_small_operand_nonzero_exponent;
        reg [63:0] a, b, expected;
        // a = 32.0 = 2^5, exp=1028
        // b = 4.0 = 2^2, exp=1025
        // Align b: shift right 3. b's mantissa 1.0 >> 3 = 0.001. No bits shifted out.
        // Sum = 36.0 = 1.125 * 2^5. Fraction = 0.001 = 0x2000000000000.
        a = 64'h4040000000000000; // 32.0
        b = 64'h4000000000000000; // 4.0
        expected = 64'h4042000000000000; // 36.0
        start_op(a, b, 1'b0, 2'b00);
        wait_ready_and_check(expected, "small_operand_nonzero_exponent");
    endtask

    // Main test sequence
    initial begin
        clk = 0;
        rst = 1;
        enable = 0;
        fpu_op = 0;
        rmode = 2'b00;
        opa = 64'h0;
        opb = 64'h0;
        #10;
        rst = 0;
        #10;

        $display("Starting REQ_OPERAND_ALIGNMENT tests...");

        test_no_alignment_shift();
        test_alignment_shift();
        test_bits_shifted_out();
        test_no_bits_shifted_out();
        test_small_operand_zero_exponent();
        test_small_operand_nonzero_exponent();

        $display("PASS: [REQ_OPERAND_ALIGNMENT]");
        $finish;
    end

endmodule
