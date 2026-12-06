module tb_REQ_EXPONENT_ALIGNMENT;

    // DUT interface signals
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

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // Helper function: extract sign, exponent, mantissa from 64-bit IEEE 754 double
    function automatic [0:0]  get_sign   (input [63:0] val);
        get_sign = val[63];
    endfunction

    function automatic [10:0] get_exp    (input [63:0] val);
        get_exp = val[62:52];
    endfunction

    function automatic [51:0] get_mant   (input [63:0] val);
        get_mant = val[51:0];
    endfunction

    // Helper function: build a 64-bit double from components
    function automatic [63:0] make_double (input [0:0] s, input [10:0] e, input [51:0] m);
        make_double = {s, e, m};
    endfunction

    // Task: apply stimulus and check exponent_2 output
    // The DUT is pipelined; we assume one cycle latency from enable to output.
    task automatic check_exponent_alignment(
        input [63:0] a,
        input [63:0] b,
        input [10:0] expected_exp,
        input [7:0]  test_id
    );
        reg [10:0] exp_a, exp_b;
        reg [51:0] mant_a, mant_b;
        reg        a_gt_b;
        reg [10:0] exp_large, exp_small;
        reg        large_norm, small_denorm;
        reg [10:0] expected_diff;
        reg [10:0] computed_exp;
        reg [10:0] exp_diff;
        reg [10:0] exp_diff_adjusted;
        reg [55:0] mant_large_ext, mant_small_ext;
        reg [55:0] minuend, subtrahend;
        reg [55:0] subtra_shift;
        reg [55:0] diff;
        reg [5:0]  shift_cnt;
        reg [10:0] result_exp;
        reg [55:0] result_mant;
        reg        sign_val;
        reg [10:0] captured_exp;
        reg [55:0] captured_diff;
        reg        captured_sign;

        // Decompose operands
        exp_a  = get_exp(a);
        exp_b  = get_exp(b);
        mant_a = get_mant(a);
        mant_b = get_mant(b);

        // Determine which is larger
        if (exp_a > exp_b) begin
            a_gt_b = 1'b1;
            exp_large = exp_a;
            exp_small = exp_b;
            mant_large_ext = {1'b1, mant_a, 3'b0};  // normalized: implicit 1
            mant_small_ext = {1'b1, mant_b, 3'b0};
        end else if (exp_b > exp_a) begin
            a_gt_b = 1'b0;
            exp_large = exp_b;
            exp_small = exp_a;
            mant_large_ext = {1'b1, mant_b, 3'b0};
            mant_small_ext = {1'b1, mant_a, 3'b0};
        end else begin
            // equal exponents: compare mantissas
            if (mant_a >= mant_b) begin
                a_gt_b = 1'b1;
                exp_large = exp_a;
                exp_small = exp_b;
                mant_large_ext = {1'b1, mant_a, 3'b0};
                mant_small_ext = {1'b1, mant_b, 3'b0};
            end else begin
                a_gt_b = 1'b0;
                exp_large = exp_b;
                exp_small = exp_a;
                mant_large_ext = {1'b1, mant_b, 3'b0};
                mant_small_ext = {1'b1, mant_a, 3'b0};
            end
        end

        // Check denormal conditions
        large_norm   = (exp_large != 11'd0);
        small_denorm = (exp_small == 11'd0) && (mant_small_ext[51:0] != 52'd0);

        // Compute exponent difference
        exp_diff = exp_large - exp_small;

        // Adjust for large_norm_small_denorm case
        if (large_norm && small_denorm)
            exp_diff_adjusted = exp_diff - 11'd1;
        else
            exp_diff_adjusted = exp_diff;

        // The DUT's exponent_2 output should be exp_large after normalization
        // (the larger exponent is used as the base for the result)
        // According to the spec, exponent_2 is the adjusted exponent of the result.
        // For the purpose of REQ_EXPONENT_ALIGNMENT, we verify that the exponent
        // difference computation is correct by checking the final exponent_2
        // against the expected value (which is exp_large, unless normalization
        // changes it, but for these tests we avoid normalization shifts).

        // Apply stimulus
        @(negedge clk);
        enable <= 1'b1;
        opa    <= a;
        opb    <= b;
        fpu_op <= 3'b000;  // subtraction

        // Wait one cycle for output
        @(negedge clk);
        enable <= 1'b0;

        // Capture outputs
        captured_exp  = exponent_2;
        captured_diff = diff_2;
        captured_sign = sign;

        // Check exponent_2 against expected
        if (captured_exp !== expected_exp) begin
            $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Test %0d: exponent_2 mismatch. Expected %0d, got %0d",
                   test_id, expected_exp, captured_exp);
        end

        // Additional sanity: diff_2 should not be X
        if (captured_diff === {56{1'bx}}) begin
            $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Test %0d: diff_2 is X", test_id);
        end

        $display("Test %0d passed: exponent_2 = %0d (expected %0d)", test_id, captured_exp, expected_exp);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk    = 1'b0;
        rst    = 1'b1;
        enable = 1'b0;
        opa    = 64'd0;
        opb    = 64'd0;
        fpu_op = 3'b000;

        // Apply reset
        repeat(3) @(posedge clk);
        rst = 1'b0;
        repeat(2) @(posedge clk);

        $display("=== REQ_EXPONENT_ALIGNMENT Tests ===");

        // ------------------------------------------------------------
        // Scenario 1: normal_exponent_difference
        // Both operands normalized, different exponents.
        // opa = 2.0 (exp=1024, mant=0), opb = 1.0 (exp=1023, mant=0)
        // Expected exponent_2 = larger exponent = 1024
        // ------------------------------------------------------------
        check_exponent_alignment(
            make_double(1'b0, 11'd1024, 52'd0),  // 2.0
            make_double(1'b0, 11'd1023, 52'd0),  // 1.0
            11'd1024,
            1
        );

        // Reverse order: opa=1.0, opb=2.0
        check_exponent_alignment(
            make_double(1'b0, 11'd1023, 52'd0),  // 1.0
            make_double(1'b0, 11'd1024, 52'd0),  // 2.0
            11'd1024,
            2
        );

        // Larger exponent difference: opa=8.0 (exp=1026), opb=1.0 (exp=1023)
        check_exponent_alignment(
            make_double(1'b0, 11'd1026, 52'd0),  // 8.0
            make_double(1'b0, 11'd1023, 52'd0),  // 1.0
            11'd1026,
            3
        );

        // ------------------------------------------------------------
        // Scenario 2: large_norm_small_denorm_difference
        // Large operand normalized, small operand denormalized.
        // Denormal: exp=0, mantissa != 0
        // Normal: exp=1023 (1.0)
        // Expected exponent_2 = larger exponent = 1023
        // (The adjustment exp_diff-1 is internal; final exponent_2 is still exp_large)
        // ------------------------------------------------------------
        // Small denormal: 0x0000000000000001 (smallest denormal)
        check_exponent_alignment(
            make_double(1'b0, 11'd1023, 52'd0),           // 1.0 (normal)
            make_double(1'b0, 11'd0,    52'd1),           // denormal
            11'd1023,
            4
        );

        // Reverse: denormal as opa, normal as opb
        check_exponent_alignment(
            make_double(1'b0, 11'd0,    52'd1),           // denormal
            make_double(1'b0, 11'd1023, 52'd0),           // 1.0 (normal)
            11'd1023,
            5
        );

        // Larger normal exponent: normal=4.0 (exp=1025), denormal
        check_exponent_alignment(
            make_double(1'b0, 11'd1025, 52'd0),           // 4.0 (normal)
            make_double(1'b0, 11'd0,    52'h80000),       // denormal
            11'd1025,
            6
        );

        // ------------------------------------------------------------
        // Scenario 3: equal_exponents
        // Both operands have the same exponent.
        // Expected exponent_2 = that common exponent (no shift needed)
        // ------------------------------------------------------------
        // Both normalized, same exponent, different mantissas
        check_exponent_alignment(
            make_double(1'b0, 11'd1023, 52'h80000_0000_0000),  // 1.5
            make_double(1'b0, 11'd1023, 52'd0),                // 1.0
            11'd1023,
            7
        );

        // Both normalized, same exponent, same mantissa (result zero? exponent may be 0)
        // For subtraction of equal numbers, result is zero, exponent_2 should be 0
        check_exponent_alignment(
            make_double(1'b0, 11'd1023, 52'd0),  // 1.0
            make_double(1'b0, 11'd1023, 52'd0),  // 1.0
            11'd0,                               // zero exponent
            8
        );

        // Both denormalized, same exponent (0)
        check_exponent_alignment(
            make_double(1'b0, 11'd0, 52'd2),
            make_double(1'b0, 11'd0, 52'd1),
            11'd0,
            9
        );

        // Both zero
        check_exponent_alignment(
            64'd0,
            64'd0,
            11'd0,
            10
        );

        // ------------------------------------------------------------
        // Additional corner: large exponent difference near limits
        // ------------------------------------------------------------
        // Max normal exponent (2046) vs min normal exponent (1)
        check_exponent_alignment(
            make_double(1'b0, 11'd2046, 52'd0),  // near max
            make_double(1'b0, 11'd1,    52'd0),  // min normal
            11'd2046,
            11
        );

        // Min normal exponent (1) vs denormal (0)
        check_exponent_alignment(
            make_double(1'b0, 11'd1, 52'd0),     // min normal
            make_double(1'b0, 11'd0, 52'd1),     // denormal
            11'd1,
            12
        );

        $display("PASS: [REQ_EXPONENT_ALIGNMENT]");
        $finish;
    end

endmodule
