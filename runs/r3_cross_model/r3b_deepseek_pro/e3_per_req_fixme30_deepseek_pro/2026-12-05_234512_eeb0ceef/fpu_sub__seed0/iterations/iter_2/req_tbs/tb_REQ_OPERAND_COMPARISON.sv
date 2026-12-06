`timescale 1ns / 1ps

module tb_REQ_OPERAND_COMPARISON;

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

    // Pipeline latency: DUT requires multiple cycles after enable
    // Based on specification, the module has sequential state updates.
    // We use a conservative latency of 3 cycles after enable deassertion.
    localparam PIPELINE_LATENCY = 3;

    // Helper function to find the position of the leading one in a 56-bit value
    function automatic [5:0] find_leading_one(input [55:0] val);
        reg [5:0] pos;
        integer   i;
        pos = 6'd0;
        for (i = 55; i >= 0; i = i - 1) begin
            if (val[i] == 1'b1) begin
                pos = i[5:0];
                i = -1;
            end
        end
        find_leading_one = pos;
    endfunction

    // Task to apply stimulus and check comparison flags
    task automatic test_case(
        input string    desc,
        input [63:0]    a,
        input [63:0]    b,
        input           expected_sign,
        input [63:0]    expected_result
    );
        reg [10:0] res_exp;
        reg [55:0] res_mant;
        reg        res_sign;
        reg [51:0] mant_a, mant_b;
        reg [10:0] exp_a, exp_b;
        reg        sign_a, sign_b;
        reg [10:0] exp_diff;
        reg [55:0] aligned_mant_a, aligned_mant_b;
        reg [55:0] diff_mant;
        reg [10:0] result_exp;
        reg        result_sign;
        reg [55:0] result_mant_norm;
        reg [5:0]  lead_one;
        reg [10:0] shift_amt;
        integer    wait_cnt;

        // Apply inputs at negedge to avoid races
        @(negedge clk);
        opa <= a;
        opb <= b;
        fpu_op <= 3'b000;
        enable <= 1'b1;
        rst <= 1'b0;

        // Deassert enable after one cycle
        @(negedge clk);
        enable <= 1'b0;

        // Wait for pipeline to produce result
        for (wait_cnt = 0; wait_cnt < PIPELINE_LATENCY; wait_cnt = wait_cnt + 1) begin
            @(negedge clk);
        end

        // Capture outputs
        res_sign = sign;
        res_exp = exponent_2;
        res_mant = diff_2;

        // Check sign
        if (res_sign !== expected_sign) begin
            $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] %s - Sign mismatch. Expected %b, got %b", desc, expected_sign, res_sign);
        end

        // Decompose operands for behavioral model
        sign_a = a[63];
        sign_b = b[63];
        exp_a = a[62:52];
        exp_b = b[62:52];
        mant_a = a[51:0];
        mant_b = b[51:0];

        // Convert to 56-bit mantissa with explicit leading bit
        if (exp_a == 11'd0) begin
            aligned_mant_a = {1'b0, mant_a, 3'b0};
        end else begin
            aligned_mant_a = {1'b1, mant_a, 3'b0};
        end

        if (exp_b == 11'd0) begin
            aligned_mant_b = {1'b0, mant_b, 3'b0};
        end else begin
            aligned_mant_b = {1'b1, mant_b, 3'b0};
        end

        // Align exponents and perform subtraction
        if (exp_a >= exp_b) begin
            exp_diff = exp_a - exp_b;
            if (exp_diff > 11'd55) begin
                aligned_mant_b = 56'b0;
            end else begin
                aligned_mant_b = aligned_mant_b >> exp_diff[5:0];
            end
            result_exp = exp_a;
            if (sign_a == sign_b) begin
                if (aligned_mant_a >= aligned_mant_b) begin
                    diff_mant = aligned_mant_a - aligned_mant_b;
                    result_sign = sign_a;
                end else begin
                    diff_mant = aligned_mant_b - aligned_mant_a;
                    result_sign = ~sign_a;
                end
            end else begin
                diff_mant = aligned_mant_a + aligned_mant_b;
                result_sign = sign_a;
            end
        end else begin
            exp_diff = exp_b - exp_a;
            if (exp_diff > 11'd55) begin
                aligned_mant_a = 56'b0;
            end else begin
                aligned_mant_a = aligned_mant_a >> exp_diff[5:0];
            end
            result_exp = exp_b;
            if (sign_a == sign_b) begin
                if (aligned_mant_a >= aligned_mant_b) begin
                    diff_mant = aligned_mant_a - aligned_mant_b;
                    result_sign = sign_a;
                end else begin
                    diff_mant = aligned_mant_b - aligned_mant_a;
                    result_sign = ~sign_a;
                end
            end else begin
                diff_mant = aligned_mant_a + aligned_mant_b;
                result_sign = sign_a;
            end
        end

        // Normalize result
        if (diff_mant == 56'b0) begin
            result_exp = 11'd0;
            result_mant_norm = 56'b0;
            result_sign = 1'b0;
        end else begin
            lead_one = find_leading_one(diff_mant);
            shift_amt = 11'd55 - {5'b0, lead_one};
            if (shift_amt > 11'd0) begin
                diff_mant = diff_mant << shift_amt[5:0];
                if (result_exp >= shift_amt) begin
                    result_exp = result_exp - shift_amt;
                end else begin
                    result_exp = 11'd0;
                    diff_mant = 56'b0;
                end
            end
            result_mant_norm = diff_mant;
        end

        // Check exponent
        if (result_exp !== res_exp) begin
            $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] %s - Exponent mismatch. Expected %d, got %d", desc, result_exp, res_exp);
        end

        // Check mantissa (diff_2)
        if (result_mant_norm !== res_mant) begin
            $fatal(1, "FAIL: [REQ_OPERAND_COMPARISON] %s - Mantissa mismatch. Expected %h, got %h", desc, result_mant_norm, res_mant);
        end

        $display("Test %s passed. Sign: %b, Exp: %d, Mant: %h", desc, res_sign, res_exp, res_mant);
    endtask

    // Test scenarios
    initial begin
        // Initialize
        clk = 0;
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;

        // Reset
        repeat(2) @(posedge clk);
        rst = 0;
        repeat(2) @(posedge clk);

        $display("Starting REQ_OPERAND_COMPARISON tests...");

        // Test 1: exponent_a > exponent_b, mantissa_a > mantissa_b, A > B
        // A = 2.0 (0x4000000000000000), B = 1.0 (0x3FF0000000000000)
        test_case("exp_a_gt_exp_b_man_a_gt_man_b",
                  64'h4000000000000000, 64'h3FF0000000000000,
                  1'b0, 64'h3FF0000000000000);

        // Test 2: exponent_a > exponent_b, mantissa_a < mantissa_b, but A > B due to exponent
        // A = 2.0 (0x4000000000000000), B = 1.5 (0x3FF8000000000000)
        test_case("exp_a_gt_exp_b_man_a_lt_man_b_A_gt_B",
                  64'h4000000000000000, 64'h3FF8000000000000,
                  1'b0, 64'h3FE0000000000000);

        // Test 3: exponent_a == exponent_b, mantissa_a > mantissa_b, A > B
        // A = 1.5 (0x3FF8000000000000), B = 1.0 (0x3FF0000000000000)
        test_case("exp_a_eq_exp_b_man_a_gt_man_b",
                  64'h3FF8000000000000, 64'h3FF0000000000000,
                  1'b0, 64'h3FE0000000000000);

        // Test 4: exponent_a == exponent_b, mantissa_a == mantissa_b, A == B
        // A = 1.0, B = 1.0
        test_case("exp_a_eq_exp_b_man_a_eq_man_b",
                  64'h3FF0000000000000, 64'h3FF0000000000000,
                  1'b0, 64'h0000000000000000);

        // Test 5: exponent_a == exponent_b, mantissa_a < mantissa_b, A < B
        // A = 1.0, B = 1.5
        test_case("exp_a_eq_exp_b_man_a_lt_man_b",
                  64'h3FF0000000000000, 64'h3FF8000000000000,
                  1'b1, 64'h3FE0000000000000);

        // Test 6: exponent_a < exponent_b, mantissa_a > mantissa_b, but A < B due to exponent
        // A = 1.0 (0x3FF0000000000000), B = 2.0 (0x4000000000000000)
        test_case("exp_a_lt_exp_b_man_a_gt_man_b_A_lt_B",
                  64'h3FF0000000000000, 64'h4000000000000000,
                  1'b1, 64'h3FF0000000000000);

        // Test 7: exponent_a < exponent_b, mantissa_a < mantissa_b, A < B
        // A = 1.0, B = 3.0 (0x4008000000000000)
        test_case("exp_a_lt_exp_b_man_a_lt_man_b",
                  64'h3FF0000000000000, 64'h4008000000000000,
                  1'b1, 64'h4000000000000000);

        // Test 8: Negative numbers
        // A = -1.0 (0xBFF0000000000000), B = -2.0 (0xC000000000000000)
        test_case("neg_A_neg_B_A_gt_B",
                  64'hBFF0000000000000, 64'hC000000000000000,
                  1'b0, 64'h3FF0000000000000);

        // Test 9: A = -2.0, B = -1.0 => A - B = -1.0, negative
        test_case("neg_A_neg_B_A_lt_B",
                  64'hC000000000000000, 64'hBFF0000000000000,
                  1'b1, 64'h3FF0000000000000);

        // Test 10: Mixed signs
        // A = 1.0, B = -1.0 => 1.0 - (-1.0) = 2.0, positive
        test_case("pos_A_neg_B",
                  64'h3FF0000000000000, 64'hBFF0000000000000,
                  1'b0, 64'h4000000000000000);

        // Test 11: A = -1.0, B = 1.0 => -1.0 - 1.0 = -2.0, negative
        test_case("neg_A_pos_B",
                  64'hBFF0000000000000, 64'h3FF0000000000000,
                  1'b1, 64'h4000000000000000);

        // Test 12: Denormalized numbers
        // A = smallest positive normal (0x0010000000000000), B = 0
        test_case("normal_minus_zero",
                  64'h0010000000000000, 64'h0000000000000000,
                  1'b0, 64'h0010000000000000);

        // Test 13: Zero minus normal
        // A = 0, B = 1.0 => -1.0, negative
        test_case("zero_minus_normal",
                  64'h0000000000000000, 64'h3FF0000000000000,
                  1'b1, 64'h3FF0000000000000);

        // Test 14: Both zero
        test_case("zero_minus_zero",
                  64'h0000000000000000, 64'h0000000000000000,
                  1'b0, 64'h0000000000000000);

        // Test 15: Large exponent difference
        // A = 2^10 (0x4090000000000000), B = 1.0
        test_case("large_exp_diff",
                  64'h4090000000000000, 64'h3FF0000000000000,
                  1'b0, 64'h4080000000000000);

        // Test 16: A and B with same exponent, but A mantissa slightly larger
        test_case("same_exp_man_slightly_larger",
                  64'h3FF0000000000001, 64'h3FF0000000000000,
                  1'b0, 64'h3E80000000000000);

        // Test 17: A and B with same exponent, A mantissa slightly smaller
        test_case("same_exp_man_slightly_smaller",
                  64'h3FF0000000000000, 64'h3FF0000000000001,
                  1'b1, 64'h3E80000000000000);

        $display("PASS: [REQ_OPERAND_COMPARISON]");
        $finish;
    end

endmodule
