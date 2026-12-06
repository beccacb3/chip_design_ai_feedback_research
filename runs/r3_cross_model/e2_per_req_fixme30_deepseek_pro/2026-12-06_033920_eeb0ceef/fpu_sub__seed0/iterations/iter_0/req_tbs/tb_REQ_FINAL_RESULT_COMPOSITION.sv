module tb_REQ_FINAL_RESULT_COMPOSITION;

    // DUT interface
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

    // Helper function to build a 64-bit IEEE 754 double from components
    function [63:0] make_double;
        input        s;
        input [10:0] e;
        input [51:0] m;
        make_double = {s, e, m};
    endfunction

    // Helper function to extract sign
    function get_sign;
        input [63:0] val;
        get_sign = val[63];
    endfunction

    // Helper function to extract exponent
    function [10:0] get_exp;
        input [63:0] val;
        get_exp = val[62:52];
    endfunction

    // Helper function to extract mantissa
    function [51:0] get_man;
        input [63:0] val;
        get_man = val[51:0];
    endfunction

    // Task to apply a test vector and check outputs
    task automatic check_output;
        input [63:0] a;
        input [63:0] b;
        input [2:0]  op;
        input        expected_sign;
        input [55:0] expected_diff_2;
        input [10:0] expected_exponent_2;
        reg [55:0]   actual_diff_2;
        reg [10:0]   actual_exponent_2;
        reg          actual_sign;
    begin
        // Apply stimulus
        @(negedge clk);
        opa    <= a;
        opb    <= b;
        fpu_op <= op;
        enable <= 1'b1;

        // Wait for DUT to process
        @(negedge clk);
        enable <= 1'b0;

        // Sample outputs after processing
        @(posedge clk);
        #1; // small delay to avoid race
        actual_sign       = sign;
        actual_diff_2     = diff_2;
        actual_exponent_2 = exponent_2;

        // Check sign
        if (actual_sign !== expected_sign) begin
            $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Sign mismatch. Expected %b, got %b", expected_sign, actual_sign);
        end

        // Check diff_2
        if (actual_diff_2 !== expected_diff_2) begin
            $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] diff_2 mismatch. Expected %h, got %h", expected_diff_2, actual_diff_2);
        end

        // Check exponent_2
        if (actual_exponent_2 !== expected_exponent_2) begin
            $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] exponent_2 mismatch. Expected %h, got %h", expected_exponent_2, actual_exponent_2);
        end
    end
    endtask

    // Task to reset the DUT
    task automatic do_reset;
    begin
        @(negedge clk);
        rst    <= 1'b1;
        enable <= 1'b0;
        opa    <= 64'h0;
        opb    <= 64'h0;
        fpu_op <= 3'b0;
        @(negedge clk);
        rst    <= 1'b0;
    end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 0;
        rst = 1;
        enable = 0;
        opa = 0;
        opb = 0;
        fpu_op = 0;

        // Apply reset
        do_reset();

        // ------------------------------------------------------------
        // Scenario 1: normal_output
        // Description: Normalized inputs produce a normalized output.
        // Here we subtract two numbers where the result is normalized.
        // opa = 1.5 (sign=0, exp=1023, man=0x8000000000000)
        // opb = 1.0 (sign=0, exp=1023, man=0x0000000000000)
        // Expected: 0.5 (sign=0, exp=1022, man=0x0000000000000)
        // diff_2 should be {1'b0, 1'b1, 52'b0} = 56'h80000000000000
        // exponent_2 = 1022
        // ------------------------------------------------------------
        check_output(
            .a(make_double(1'b0, 11'd1023, 52'h8000000000000)), // 1.5
            .b(make_double(1'b0, 11'd1023, 52'h0000000000000)), // 1.0
            .op(3'b000),
            .expected_sign(1'b0),
            .expected_diff_2(56'h80000000000000),
            .expected_exponent_2(11'd1022)
        );

        // ------------------------------------------------------------
        // Scenario 2: normalized_input_denormal_output
        // Description: Normalized inputs produce a denormalized output.
        // This happens when the result exponent would be <= 0.
        // We subtract two very close small numbers.
        // opa = 1.0 * 2^-1022 (min normal) = sign=0, exp=1, man=0
        // opb = 0.75 * 2^-1022 = sign=0, exp=1, man=0x4000000000000
        // Result = 0.25 * 2^-1022, which is denormal.
        // Expected: sign=0, exponent_2=0, diff_2 = shifted right by 1.
        // Let's compute expected diff_2:
        // Normalized mantissa of result: 0.25 = 0b0.01 = 1.0 * 2^-2
        // So normalized mantissa = 1.0 (leading 1), exponent = -2.
        // Since exponent is <=0, we shift right by 1 to get denormal.
        // diff_2 = {1'b0, 1'b0, 1'b1, 51'b0}? Wait, need to understand internal format.
        // From spec: diff_2 is normalized mantissa with leading zero bit prepended.
        // If normalized input but output exponent zero, result is shifted right by one.
        // So internal normalized mantissa (with implicit 1) is shifted right by 1.
        // For 0.25, normalized mantissa = 1.0 (52 bits of zero). With leading zero prepended: {1'b0, 1'b1, 52'b0} = 56'h80000000000000.
        // Shift right by 1: 56'h40000000000000.
        // ------------------------------------------------------------
        check_output(
            .a(make_double(1'b0, 11'd1, 52'h0000000000000)), // 1.0 * 2^-1022
            .b(make_double(1'b0, 11'd1, 52'h4000000000000)), // 0.75 * 2^-1022
            .op(3'b000),
            .expected_sign(1'b0),
            .expected_diff_2(56'h40000000000000),
            .expected_exponent_2(11'd0)
        );

        // ------------------------------------------------------------
        // Scenario 3: shift_equals_55_output
        // Description: When shift amount equals 55, exponent_2 is set to zero.
        // This occurs when the difference is zero or very small.
        // We subtract identical numbers: opa = opb.
        // Result should be zero. Internal diff becomes zero, shift amount = 55.
        // Expected: sign=0, exponent_2=0, diff_2=0.
        // ------------------------------------------------------------
        check_output(
            .a(make_double(1'b0, 11'd1023, 52'h123456789ABCD)), // some random number
            .b(make_double(1'b0, 11'd1023, 52'h123456789ABCD)), // same number
            .op(3'b000),
            .expected_sign(1'b0),
            .expected_diff_2(56'h00000000000000),
            .expected_exponent_2(11'd0)
        );

        // ------------------------------------------------------------
        // Scenario 4: shift_not_55_output
        // Description: When shift amount is not 55, exponent_2 takes the adjusted exponent value.
        // This is the normal case already covered in Scenario 1, but we can add another test
        // with different numbers to ensure the adjusted exponent is correctly output.
        // opa = 2.0 (exp=1024, man=0)
        // opb = 1.0 (exp=1023, man=0)
        // Result = 1.0 (exp=1023, man=0)
        // diff_2 = {1'b0, 1'b1, 52'b0} = 56'h80000000000000
        // exponent_2 = 1023
        // ------------------------------------------------------------
        check_output(
            .a(make_double(1'b0, 11'd1024, 52'h0000000000000)), // 2.0
            .b(make_double(1'b0, 11'd1023, 52'h0000000000000)), // 1.0
            .op(3'b000),
            .expected_sign(1'b0),
            .expected_diff_2(56'h80000000000000),
            .expected_exponent_2(11'd1023)
        );

        // Additional edge case: negative result sign check
        // opa = 1.0, opb = 2.0 => result = -1.0
        // Expected sign = 1, diff_2 = 56'h80000000000000, exponent_2 = 1023
        check_output(
            .a(make_double(1'b0, 11'd1023, 52'h0000000000000)), // 1.0
            .b(make_double(1'b0, 11'd1024, 52'h0000000000000)), // 2.0
            .op(3'b000),
            .expected_sign(1'b1),
            .expected_diff_2(56'h80000000000000),
            .expected_exponent_2(11'd1023)
        );

        // All tests passed
        $display("PASS: [REQ_FINAL_RESULT_COMPOSITION]");
        $finish;
    end

endmodule
