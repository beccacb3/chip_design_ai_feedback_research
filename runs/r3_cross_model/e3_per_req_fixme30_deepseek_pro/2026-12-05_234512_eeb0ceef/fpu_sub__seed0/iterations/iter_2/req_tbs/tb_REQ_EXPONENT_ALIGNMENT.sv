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

    // Compute expected exponent_2 for subtraction result
    // This function models the expected normalized result exponent
    // after a - b is computed, handling special cases
    function automatic [10:0] expected_result_exp (
        input [63:0] a,
        input [63:0] b
    );
        reg [0:0]  sign_a, sign_b;
        reg [10:0] exp_a, exp_b;
        reg [51:0] mant_a, mant_b;
        reg [10:0] exp_large, exp_small;
        reg [55:0] mant_large_ext, mant_small_ext;
        reg [55:0] diff_mant;
        reg [10:0] result_exp;
        reg        a_gt_b;
        reg        exp_a_gt_exp_b;
        reg        exp_a_eq_exp_b;
        reg        mant_a_ge_mant_b;
        reg        large_is_norm, small_is_denorm;
        reg [5:0]  shift_count;
        integer    i;

        sign_a = get_sign(a);
        sign_b = get_sign(b);
        exp_a  = get_exp(a);
        exp_b  = get_exp(b);
        mant_a = get_mant(a);
        mant_b = get_mant(b);

        // Determine which operand is larger in magnitude
        exp_a_gt_exp_b = (exp_a > exp_b);
        exp_a_eq_exp_b = (exp_a == exp_b);
        mant_a_ge_mant_b = (mant_a >= mant_b);

        if (exp_a_gt_exp_b)
            a_gt_b = 1'b1;
        else if (exp_a_eq_exp_b && mant_a_ge_mant_b)
            a_gt_b = 1'b1;
        else
            a_gt_b = 1'b0;

        // Set large and small exponents
        if (a_gt_b) begin
            exp_large = exp_a;
            exp_small = exp_b;
            mant_large_ext = {1'b1, mant_a, 3'b0};  // implicit 1 for normalized
            mant_small_ext = {1'b1, mant_b, 3'b0};
            large_is_norm = (exp_a != 0);
            small_is_denorm = (exp_b == 0);
        end else begin
            exp_large = exp_b;
            exp_small = exp_a;
            mant_large_ext = {1'b1, mant_b, 3'b0};
            mant_small_ext = {1'b1, mant_a, 3'b0};
            large_is_norm = (exp_b != 0);
            small_is_denorm = (exp_a == 0);
        end

        // Handle denormalized numbers: if exponent is 0, implicit bit is 0
        if (exp_a == 0)
            mant_large_ext = (a_gt_b) ? {1'b0, mant_a, 3'b0} : mant_large_ext;
        if (exp_b == 0)
            mant_small_ext = (a_gt_b) ? mant_small_ext : {1'b0, mant_b, 3'b0};
        if (!a_gt_b) begin
            if (exp_b == 0)
                mant_large_ext = {1'b0, mant_b, 3'b0};
            if (exp_a == 0)
                mant_small_ext = {1'b0, mant_a, 3'b0};
        end

        // Compute exponent difference for alignment
        if (large_is_norm && small_is_denorm) begin
            // Adjustment: shift one less position
            if (exp_large > 1)
                shift_count = (exp_large - exp_small - 1) & 6'h3F;
            else
                shift_count = 0;
        end else begin
            shift_count = (exp_large - exp_small) & 6'h3F;
        end

        // Align smaller mantissa
        if (shift_count < 56)
            mant_small_ext = mant_small_ext >> shift_count;
        else
            mant_small_ext = 56'd0;

        // Perform subtraction
        diff_mant = mant_large_ext - mant_small_ext;

        // If result is zero, exponent is 0
        if (diff_mant == 56'd0) begin
            expected_result_exp = 11'd0;
        end else begin
            // Normalize: count leading zeros and adjust exponent
            result_exp = exp_large;
            // Find leading 1 in diff_mant[55:0]
            for (i = 55; i >= 0; i = i - 1) begin
                if (diff_mant[i] == 1'b1) begin
                    // Normalized position: bit 55 is the integer part
                    if (i < 55) begin
                        // Need to shift left, decreasing exponent
                        if (result_exp >= (55 - i))
                            result_exp = result_exp - (55 - i);
                        else
                            result_exp = 11'd0;  // underflow to zero
                    end else if (i > 55) begin
                        // Need to shift right, increasing exponent
                        result_exp = result_exp + (i - 55);
                    end
                    // Stop at first 1
                    i = -1;
                end
            end
            expected_result_exp = result_exp;
        end
    endfunction

    // Task: apply stimulus and check outputs
    task automatic check_exponent_alignment(
        input [63:0] a,
        input [63:0] b,
        input [10:0] expected_exp,
        input [7:0]  test_id
    );
        reg [10:0] captured_exp;
        reg [55:0] captured_diff;
        reg        captured_sign;
        integer    wait_cycle;

        // Apply stimulus on negedge to avoid races with DUT sampling
        @(negedge clk);
        enable <= 1'b1;
        opa    <= a;
        opb    <= b;
        fpu_op <= 3'b000;  // subtraction

        // Deassert enable after one cycle
        @(negedge clk);
        enable <= 1'b0;

        // Wait for pipeline to complete (3 additional cycles)
        for (wait_cycle = 0; wait_cycle < 3; wait_cycle = wait_cycle + 1) begin
            @(negedge clk);
        end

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
        // Result: 2.0 - 1.0 = 1.0, normalized exponent = 1023
        // ------------------------------------------------------------
        check_exponent_alignment(
            make_double(1'b0, 11'd1024, 52'd0),  // 2.0
            make_double(1'b0, 11'd1023, 52'd0),  // 1.0
            expected_result_exp(
                make_double(1'b0, 11'd1024, 52'd0),
                make_double(1'b0, 11'd1023, 52'd0)
            ),
            1
        );

        // Reverse order: opa=1.0, opb=2.0
        // Result: 1.0 - 2.0 = -1.0, normalized exponent = 1023
        check_exponent_alignment(
            make_double(1'b0, 11'd1023, 52'd0),  // 1.0
            make_double(1'b0, 11'd1024, 52'd0),  // 2.0
            expected_result_exp(
                make_double(1'b0, 11'd1023, 52'd0),
                make_double(1'b0, 11'd1024, 52'd0)
            ),
            2
        );

        // Larger exponent difference: opa=8.0 (exp=1026), opb=1.0 (exp=1023)
        // Result: 8.0 - 1.0 = 7.0, normalized exponent = 1025
        check_exponent_alignment(
            make_double(1'b0, 11'd1026, 52'd0),  // 8.0
            make_double(1'b0, 11'd1023, 52'd0),  // 1.0
            expected_result_exp(
                make_double(1'b0, 11'd1026, 52'd0),
                make_double(1'b0, 11'd1023, 52'd0)
            ),
            3
        );

        // ------------------------------------------------------------
        // Scenario 2: large_norm_small_denorm_difference
        // Large operand normalized, small operand denormalized.
        // Denormal: exp=0, mantissa != 0
        // Normal: exp=1023 (1.0)
        // ------------------------------------------------------------
        // Small denormal: 0x0000000000000001 (smallest denormal)
        check_exponent_alignment(
            make_double(1'b0, 11'd1023, 52'd0),           // 1.0 (normal)
            make_double(1'b0, 11'd0,    52'd1),           // denormal
            expected_result_exp(
                make_double(1'b0, 11'd1023, 52'd0),
                make_double(1'b0, 11'd0,    52'd1)
            ),
            4
        );

        // Reverse: denormal as opa, normal as opb
        check_exponent_alignment(
            make_double(1'b0, 11'd0,    52'd1),           // denormal
            make_double(1'b0, 11'd1023, 52'd0),           // 1.0 (normal)
            expected_result_exp(
                make_double(1'b0, 11'd0,    52'd1),
                make_double(1'b0, 11'd1023, 52'd0)
            ),
            5
        );

        // Larger normal exponent: normal=4.0 (exp=1025), denormal
        check_exponent_alignment(
            make_double(1'b0, 11'd1025, 52'd0),           // 4.0 (normal)
            make_double(1'b0, 11'd0,    52'h80000),       // denormal
            expected_result_exp(
                make_double(1'b0, 11'd1025, 52'd0),
                make_double(1'b0, 11'd0,    52'h80000)
            ),
            6
        );

        // ------------------------------------------------------------
        // Scenario 3: equal_exponents
        // Both operands have the same exponent.
        // ------------------------------------------------------------
        // Both normalized, same exponent, different mantissas
        check_exponent_alignment(
            make_double(1'b0, 11'd1023, 52'h80000_0000_0000),  // 1.5
            make_double(1'b0, 11'd1023, 52'd0),                // 1.0
            expected_result_exp(
                make_double(1'b0, 11'd1023, 52'h80000_0000_0000),
                make_double(1'b0, 11'd1023, 52'd0)
            ),
            7
        );

        // Both normalized, same exponent, same mantissa (result zero)
        check_exponent_alignment(
            make_double(1'b0, 11'd1023, 52'd0),  // 1.0
            make_double(1'b0, 11'd1023, 52'd0),  // 1.0
            expected_result_exp(
                make_double(1'b0, 11'd1023, 52'd0),
                make_double(1'b0, 11'd1023, 52'd0)
            ),
            8
        );

        // Both denormalized, same exponent (0)
        check_exponent_alignment(
            make_double(1'b0, 11'd0, 52'd2),
            make_double(1'b0, 11'd0, 52'd1),
            expected_result_exp(
                make_double(1'b0, 11'd0, 52'd2),
                make_double(1'b0, 11'd0, 52'd1)
            ),
            9
        );

        // Both zero
        check_exponent_alignment(
            64'd0,
            64'd0,
            expected_result_exp(64'd0, 64'd0),
            10
        );

        // ------------------------------------------------------------
        // Additional corner: large exponent difference near limits
        // ------------------------------------------------------------
        // Max normal exponent (2046) vs min normal exponent (1)
        check_exponent_alignment(
            make_double(1'b0, 11'd2046, 52'd0),  // near max
            make_double(1'b0, 11'd1,    52'd0),  // min normal
            expected_result_exp(
                make_double(1'b0, 11'd2046, 52'd0),
                make_double(1'b0, 11'd1,    52'd0)
            ),
            11
        );

        // Min normal exponent (1) vs denormal (0)
        check_exponent_alignment(
            make_double(1'b0, 11'd1, 52'd0),     // min normal
            make_double(1'b0, 11'd0, 52'd1),     // denormal
            expected_result_exp(
                make_double(1'b0, 11'd1, 52'd0),
                make_double(1'b0, 11'd0, 52'd1)
            ),
            12
        );

        $display("PASS: [REQ_EXPONENT_ALIGNMENT]");
        $finish;
    end

endmodule
