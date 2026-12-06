module tb_REQ_OPERAND_ALIGNMENT;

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

    // Helper function: extract sign, exponent, mantissa from 64-bit double
    function automatic [0:0] get_sign(input [63:0] val);
        get_sign = val[63];
    endfunction

    function automatic [10:0] get_exp(input [63:0] val);
        get_exp = val[62:52];
    endfunction

    function automatic [51:0] get_man(input [63:0] val);
        get_man = val[51:0];
    endfunction

    // Helper function: build 64-bit double from components
    function automatic [63:0] make_double(input [0:0] s, input [10:0] e, input [51:0] m);
        make_double = {s, e, m};
    endfunction

    // Helper function: check if value is denormalized (exp=0, mant!=0)
    function automatic is_denormal(input [63:0] val);
        is_denormal = (get_exp(val) == 11'd0) && (get_man(val) != 52'd0);
    endfunction

    // Helper function: check if value is zero (exp=0, mant=0)
    function automatic is_zero(input [63:0] val);
        is_zero = (get_exp(val) == 11'd0) && (get_man(val) == 52'd0);
    endfunction

    // Helper function: check if value is infinity
    function automatic is_inf(input [63:0] val);
        is_inf = (get_exp(val) == 11'd2047) && (get_man(val) == 52'd0);
    endfunction

    // Helper function: check if value is NaN
    function automatic is_nan(input [63:0] val);
        is_nan = (get_exp(val) == 11'd2047) && (get_man(val) != 52'd0);
    endfunction

    // Task: apply reset and wait for stabilization
    task automatic apply_reset();
        rst <= 1'b1;
        enable <= 1'b0;
        fpu_op <= 1'b0;
        rmode <= 2'b00;
        opa <= 64'd0;
        opb <= 64'd0;
        repeat(4) @(posedge clk);
        rst <= 1'b0;
        repeat(4) @(posedge clk);
    endtask

    // Task: wait for ready signal with generous timeout
    task automatic wait_ready();
        int timeout;
        timeout = 0;
        while (!ready && timeout < 500) begin
            @(posedge clk);
            timeout = timeout + 1;
        end
        if (timeout >= 500) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] Timeout waiting for ready signal");
        end
    endtask

    // Task: submit operation and wait for result
    // Holds enable and operands stable for 2 cycles to ensure DUT capture
    task automatic do_op(
        input [63:0] a,
        input [63:0] b,
        input        op,
        input [1:0]  rm,
        output [63:0] result
    );
        @(posedge clk);
        enable <= 1'b1;
        opa <= a;
        opb <= b;
        fpu_op <= op;
        rmode <= rm;
        @(posedge clk);
        // Hold for one more cycle to ensure capture
        @(posedge clk);
        enable <= 1'b0;
        opa <= 64'd0;
        opb <= 64'd0;
        wait_ready();
        result = out;
    endtask

    // ============================================================
    // Test: no_alignment_shift
    // Description: Two operands with equal exponents should not
    // require any mantissa alignment shift.
    // ============================================================
    task automatic test_no_alignment_shift();
        reg [63:0] a, b, res;
        reg [10:0] exp_res;

        $display("Running test_no_alignment_shift...");

        // Case 1: Both positive, same exponent, different mantissas
        // a = 1.5 * 2^4 = 24.0
        // b = 2.5 * 2^4 = 40.0
        // Expected: 4.0 * 2^4 = 64.0 = 1.0 * 2^6 => exp = 1023+6 = 1029
        a = make_double(1'b0, 11'd1027, 52'h8000000000000); // 1.5 * 2^4
        b = make_double(1'b0, 11'd1027, 52'h4000000000000); // 2.5 * 2^4
        do_op(a, b, 1'b0, 2'b00, res);
        if (is_nan(res) || is_inf(res)) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_no_alignment_shift: unexpected special result");
        end
        // Check exponent: 1.5+2.5=4.0, 4.0=1.0*2^2, with 2^4 factor => 1.0*2^6 => exp=1029
        exp_res = get_exp(res);
        if (exp_res != 11'd1029) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_no_alignment_shift: unexpected exponent. Expected 1029, got %0d", exp_res);
        end

        // Case 2: Same exponent, subtraction
        // a = 2.5 * 2^4 = 40.0, b = 1.5 * 2^4 = 24.0
        // Expected: 1.0 * 2^4 = 16.0 = 1.0 * 2^4 => exp = 1023+4 = 1027
        a = make_double(1'b0, 11'd1027, 52'h4000000000000); // 2.5 * 2^4
        b = make_double(1'b0, 11'd1027, 52'h8000000000000); // 1.5 * 2^4
        do_op(a, b, 1'b1, 2'b00, res);
        if (is_nan(res)) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_no_alignment_shift: unexpected NaN in subtraction");
        end
        exp_res = get_exp(res);
        if (exp_res != 11'd1027) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_no_alignment_shift: unexpected exponent in subtraction. Expected 1027, got %0d", exp_res);
        end

        $display("PASS: test_no_alignment_shift");
    endtask

    // ============================================================
    // Test: alignment_shift
    // Description: Operands with different exponents require
    // mantissa alignment by shifting the smaller operand right.
    // ============================================================
    task automatic test_alignment_shift();
        reg [63:0] a, b, res;
        reg [10:0] exp_res;

        $display("Running test_alignment_shift...");

        // Case 1: a has larger exponent, b has smaller
        // a = 1.0 * 2^10 = 1024.0
        // b = 1.0 * 2^0  = 1.0
        // Expected: 1025.0 = 1.0000000001 * 2^10 => exp = 1033
        a = make_double(1'b0, 11'd1033, 52'd0); // 1.0 * 2^10
        b = make_double(1'b0, 11'd1023, 52'd0); // 1.0 * 2^0
        do_op(a, b, 1'b0, 2'b00, res);
        if (is_nan(res) || is_inf(res)) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_alignment_shift: unexpected special result");
        end
        exp_res = get_exp(res);
        if (exp_res != 11'd1033) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_alignment_shift: unexpected exponent. Expected 1033, got %0d", exp_res);
        end

        // Case 2: b has larger exponent, a has smaller
        a = make_double(1'b0, 11'd1023, 52'd0); // 1.0 * 2^0
        b = make_double(1'b0, 11'd1033, 52'd0); // 1.0 * 2^10
        do_op(a, b, 1'b0, 2'b00, res);
        if (is_nan(res) || is_inf(res)) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_alignment_shift: unexpected special result (case 2)");
        end
        exp_res = get_exp(res);
        if (exp_res != 11'd1033) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_alignment_shift: unexpected exponent (case 2). Expected 1033, got %0d", exp_res);
        end

        // Case 3: Large exponent difference (e.g., 50)
        // a = 1.0 * 2^50, b = 1.0 * 2^0
        // Expected: ~1.0 * 2^50 (b is negligible) => exp = 1073
        a = make_double(1'b0, 11'd1073, 52'd0); // 1.0 * 2^50
        b = make_double(1'b0, 11'd1023, 52'd0); // 1.0 * 2^0
        do_op(a, b, 1'b0, 2'b00, res);
        if (is_nan(res)) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_alignment_shift: unexpected NaN (case 3)");
        end
        exp_res = get_exp(res);
        if (exp_res != 11'd1073) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_alignment_shift: unexpected exponent (case 3). Expected 1073, got %0d", exp_res);
        end

        $display("PASS: test_alignment_shift");
    endtask

    // ============================================================
    // Test: no_bits_shifted_out
    // Description: When exponent difference is small (<=52),
    // no bits are shifted out during alignment.
    // ============================================================
    task automatic test_no_bits_shifted_out();
        reg [63:0] a, b, res;
        reg [10:0] exp_res;

        $display("Running test_no_bits_shifted_out...");

        // Exponent difference = 10, both mantissas have room
        // a = 1.5 * 2^10, b = 2.5 * 2^0
        // b aligned: 0.0000000000101 * 2^10 (no bits lost)
        a = make_double(1'b0, 11'd1033, 52'h8000000000000); // 1.5 * 2^10
        b = make_double(1'b0, 11'd1023, 52'h4000000000000); // 2.5 * 2^0
        do_op(a, b, 1'b0, 2'b00, res);
        if (is_nan(res) || is_inf(res)) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_no_bits_shifted_out: unexpected special result");
        end
        // Result should be exactly representable: 1.5*2^10 + 0.00244140625*2^10 = 1.50244140625*2^10
        // Exponent should remain 1033
        exp_res = get_exp(res);
        if (exp_res != 11'd1033) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_no_bits_shifted_out: unexpected exponent. Expected 1033, got %0d", exp_res);
        end

        // Exponent difference = 52 (maximum without shifting out all bits)
        // a = ~2.0 * 2^52, b = 1.000...1 * 2^0
        // b aligned: shifted right by 52, LSB becomes sticky? Actually 52 bits of mantissa + hidden bit = 53 bits.
        // With diff=52, b's mantissa (53 bits) shifted right by 52 leaves 1 bit in the result position.
        a = make_double(1'b0, 11'd1075, 52'hFFFFFFFFFFFFF); // ~2.0 * 2^52
        b = make_double(1'b0, 11'd1023, 52'h0000000000001); // 1.000...1 * 2^0
        do_op(a, b, 1'b0, 2'b00, res);
        if (is_nan(res)) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_no_bits_shifted_out: unexpected NaN");
        end
        // Result should be valid (not NaN, not inf)
        if (is_inf(res)) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_no_bits_shifted_out: unexpected infinity");
        end

        $display("PASS: test_no_bits_shifted_out");
    endtask

    // ============================================================
    // Test: bits_shifted_out
    // Description: When exponent difference > 52, bits are shifted
    // out during alignment and must be tracked for rounding.
    // ============================================================
    task automatic test_bits_shifted_out();
        reg [63:0] a, b, res;
        reg [10:0] exp_res;

        $display("Running test_bits_shifted_out...");

        // Exponent difference = 60 (>52), so smaller operand's mantissa
        // will be shifted out completely (sticky bit set)
        // a = 1.5 * 2^60, b = ~2.0 * 2^0
        // b shifted right by 60: all bits shifted out, sticky=1
        // Result should be approximately a (b is tiny relative to a)
        a = make_double(1'b0, 11'd1083, 52'h8000000000000); // 1.5 * 2^60
        b = make_double(1'b0, 11'd1023, 52'hFFFFFFFFFFFFF); // ~2.0 * 2^0
        do_op(a, b, 1'b0, 2'b00, res);
        if (is_nan(res)) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_bits_shifted_out: unexpected NaN");
        end
        // Result exponent should be close to a's exponent (1083)
        exp_res = get_exp(res);
        if (exp_res < 11'd1082 || exp_res > 11'd1084) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_bits_shifted_out: result exponent out of range. Expected near 1083, got %0d", exp_res);
        end

        // Case 2: Subtraction where bits shifted out affect rounding
        // a = 1.5 * 2^60, b = 1.0 * 2^0 (with LSB set)
        // b shifted right by 60: all bits shifted out, sticky=1
        // Subtraction: 1.5*2^60 - tiny = slightly less than 1.5*2^60
        // With round-to-nearest, should round back to 1.5*2^60
        a = make_double(1'b0, 11'd1083, 52'h8000000000000); // 1.5 * 2^60
        b = make_double(1'b0, 11'd1023, 52'h0000000000001); // 1.0 * 2^0 (with LSB set)
        do_op(a, b, 1'b1, 2'b00, res);
        if (is_nan(res)) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_bits_shifted_out: unexpected NaN in subtraction");
        end
        exp_res = get_exp(res);
        if (exp_res != 11'd1083) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_bits_shifted_out: unexpected exponent in subtraction. Expected 1083, got %0d", exp_res);
        end

        $display("PASS: test_bits_shifted_out");
    endtask

    // ============================================================
    // Test: small_operand_zero_exponent
    // Description: When the smaller operand has exponent = 0
    // (denormalized or zero), alignment must still work correctly.
    // ============================================================
    task automatic test_small_operand_zero_exponent();
        reg [63:0] a, b, res;
        reg [10:0] exp_res;

        $display("Running test_small_operand_zero_exponent...");

        // Case 1: a is normal, b is denormalized (exp=0, mant!=0)
        // Denormalized numbers have effective exponent = -1022 (bias-1)
        // a = 1.0 * 2^0 = 1.0
        // b = 0.5 * 2^(-1022) = very small number
        // Result should be approximately 1.0 (b is negligible)
        a = make_double(1'b0, 11'd1023, 52'd0); // 1.0 * 2^0 = 1.0
        b = make_double(1'b0, 11'd0, 52'h8000000000000); // 0.5 * 2^(-1022)
        do_op(a, b, 1'b0, 2'b00, res);
        if (is_nan(res)) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_small_operand_zero_exponent: unexpected NaN (case 1)");
        end
        // Result should be approximately 1.0
        exp_res = get_exp(res);
        if (exp_res != 11'd1023) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_small_operand_zero_exponent: unexpected exponent (case 1). Expected 1023, got %0d", exp_res);
        end

        // Case 2: a is normal, b is zero (exp=0, mant=0)
        // Result should equal a
        a = make_double(1'b0, 11'd1030, 52'h4000000000000); // 2.5 * 2^7
        b = 64'd0; // zero
        do_op(a, b, 1'b0, 2'b00, res);
        if (is_nan(res)) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_small_operand_zero_exponent: unexpected NaN (case 2)");
        end
        if (res != a) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_small_operand_zero_exponent: result should equal a when adding zero");
        end

        // Case 3: Both operands denormalized
        // a = 0.25 * 2^(-1022), b = 0.125 * 2^(-1022)
        // Expected: 0.375 * 2^(-1022) (still denormalized)
        a = make_double(1'b0, 11'd0, 52'h4000000000000); // 0.25 * 2^(-1022)
        b = make_double(1'b0, 11'd0, 52'h2000000000000); // 0.125 * 2^(-1022)
        do_op(a, b, 1'b0, 2'b00, res);
        if (is_nan(res)) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_small_operand_zero_exponent: unexpected NaN (case 3)");
        end
        // Result should be denormalized or zero
        if (is_inf(res)) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_small_operand_zero_exponent: unexpected infinity (case 3)");
        end

        $display("PASS: test_small_operand_zero_exponent");
    endtask

    // =============================================================
    // Test: small_operand_nonzero_exponent
    // Description: When the smaller operand has a non-zero exponent
    // (normal number), alignment must shift it right correctly.
    // =============================================================
    task automatic test_small_operand_nonzero_exponent();
        reg [63:0] a, b, res;
        reg [10:0] exp_res;
        reg [0:0]  sign_res;

        $display("Running test_small_operand_nonzero_exponent...");

        // Case 1: a has larger exponent, b has smaller but non-zero
        // a = 1.5 * 2^27, b = 2.5 * 2^7
        // b aligned: 2.5 * 2^7 = 0.0000000000000000000025 * 2^27 (shifted right by 20)
        a = make_double(1'b0, 11'd1050, 52'h8000000000000); // 1.5 * 2^27
        b = make_double(1'b0, 11'd1030, 52'h4000000000000); // 2.5 * 2^7
        do_op(a, b, 1'b0, 2'b00, res);
        if (is_nan(res) || is_inf(res)) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_small_operand_nonzero_exponent: unexpected special result (case 1)");
        end
        // Result exponent should be 1050 (a's exponent dominates)
        exp_res = get_exp(res);
        if (exp_res != 11'd1050) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_small_operand_nonzero_exponent: unexpected exponent (case 1). Expected 1050, got %0d", exp_res);
        end

        // Case 2: Subtraction with different signs (a + (-b) = a - b)
        // a = +1.5 * 2^27, b = -2.5 * 2^7
        // Addition of positive and negative: 1.5*2^27 - 2.5*2^7
        a = make_double(1'b0, 11'd1050, 52'h8000000000000); // +1.5 * 2^27
        b = make_double(1'b1, 11'd1030, 52'h4000000000000); // -2.5 * 2^7
        do_op(a, b, 1'b0, 2'b00, res); // addition of positive and negative
        if (is_nan(res)) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_small_operand_nonzero_exponent: unexpected NaN (case 2)");
        end
        // Result should be positive (1.5*2^27 dominates)
        sign_res = get_sign(res);
        if (sign_res != 1'b0) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_small_operand_nonzero_exponent: result sign should be positive (case 2)");
        end

        // Case 3: Both negative, different exponents
        // a = -1.5 * 2^27, b = -2.5 * 2^7
        // Addition of two negatives: -(1.5*2^27 + 2.5*2^7)
        a = make_double(1'b1, 11'd1050, 52'h8000000000000); // -1.5 * 2^27
        b = make_double(1'b1, 11'd1030, 52'h4000000000000); // -2.5 * 2^7
        do_op(a, b, 1'b0, 2'b00, res); // addition of two negatives
        if (is_nan(res)) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_small_operand_nonzero_exponent: unexpected NaN (case 3)");
        end
        // Result should be negative
        sign_res = get_sign(res);
        if (sign_res != 1'b1) begin
            $fatal(1, "FAIL: [REQ_OPERAND_ALIGNMENT] test_small_operand_nonzero_exponent: result sign should be negative (case 3)");
        end

        $display("PASS: test_small_operand_nonzero_exponent");
    endtask

    // =============================================================
    // Main test sequence
    // =============================================================
    initial begin
        clk = 1'b0;
        rst = 1'b0;
        enable = 1'b0;
        fpu_op = 1'b0;
        rmode = 2'b00;
        opa = 64'd0;
        opb = 64'd0;

        // Apply reset
        apply_reset();

        // Run all tests
        test_no_alignment_shift();
        test_alignment_shift();
        test_no_bits_shifted_out();
        test_bits_shifted_out();
        test_small_operand_zero_exponent();
        test_small_operand_nonzero_exponent();

        // All tests passed
        $display("PASS: [REQ_OPERAND_ALIGNMENT]");
        $finish;
    end

endmodule
