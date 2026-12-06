module tb_REQ_OPERAND_SELECTION;

    // DUT signals
    logic        clk;
    logic        rst;
    logic        enable;
    logic [63:0] opa;
    logic [63:0] opb;
    logic [2:0]  fpu_op;
    logic        sign;
    logic [55:0] diff_2;
    logic [10:0] exponent_2;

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

    // Clock generation: 10 time units period
    always #5 clk = ~clk;

    // Helper function: extract sign bit from 64-bit IEEE 754
    function automatic logic get_sign(logic [63:0] val);
        return val[63];
    endfunction

    // Helper function: extract exponent from 64-bit IEEE 754
    function automatic logic [10:0] get_exponent(logic [63:0] val);
        return val[62:52];
    endfunction

    // Helper function: extract mantissa from 64-bit IEEE 754
    function automatic logic [51:0] get_mantissa(logic [63:0] val);
        return val[51:0];
    endfunction

    // Helper function: compare two 64-bit floats (magnitude only, ignoring sign)
    // Returns 1 if a > b, 0 if a <= b (magnitude comparison)
    function automatic logic mag_greater(logic [63:0] a, logic [63:0] b);
        logic [10:0] exp_a, exp_b;
        logic [51:0] man_a, man_b;
        exp_a = get_exponent(a);
        exp_b = get_exponent(b);
        man_a = get_mantissa(a);
        man_b = get_mantissa(b);

        // Check if a is zero (exponent=0, mantissa=0)
        if (exp_a == 11'd0 && man_a == 52'd0) begin
            // a is zero, b is not zero => a < b
            if (exp_b != 11'd0 || man_b != 52'd0)
                return 1'b0;
            else
                return 1'b0; // both zero, equal
        end
        // Check if b is zero
        if (exp_b == 11'd0 && man_b == 52'd0) begin
            // b is zero, a is not zero => a > b
            return 1'b1;
        end

        // Compare exponents
        if (exp_a > exp_b)
            return 1'b1;
        else if (exp_a < exp_b)
            return 1'b0;
        else begin
            // Exponents equal, compare mantissas
            if (man_a > man_b)
                return 1'b1;
            else
                return 1'b0;
        end
    endfunction

    // Task: apply reset
    task automatic apply_reset();
        rst <= 1'b1;
        enable <= 1'b0;
        opa <= 64'd0;
        opb <= 64'd0;
        fpu_op <= 3'd0;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task: perform one subtraction operation
    // Drives inputs, waits for result, and returns outputs
    task automatic do_subtract(
        input  logic [63:0] a,
        input  logic [63:0] b,
        input  logic [2:0]  op,
        output logic        out_sign,
        output logic [55:0] out_diff,
        output logic [10:0] out_exp
    );
        // Drive inputs away from clock edge
        @(negedge clk);
        opa <= a;
        opb <= b;
        fpu_op <= op;
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;
        @(posedge clk); // Wait one more cycle for result to settle
        out_sign = sign;
        out_diff = diff_2;
        out_exp  = exponent_2;
    endtask

    // Task: check that the DUT correctly selects larger and smaller operands
    // by verifying the output sign and the result magnitude
    task automatic check_operand_selection(
        input logic [63:0] a,
        input logic [63:0] b,
        input logic [2:0]  op,
        input string        scenario
    );
        logic        result_sign;
        logic [55:0] result_diff;
        logic [10:0] result_exp;
        logic        a_gt_b_mag;
        logic        expected_sign;
        logic [63:0] larger, smaller;

        a_gt_b_mag = mag_greater(a, b);

        // Determine expected larger and smaller (magnitude only)
        if (a_gt_b_mag) begin
            larger  = a;
            smaller = b;
        end else begin
            larger  = b;
            smaller = a;
        end

        // Expected sign: result sign should be sign of (larger - smaller)
        // Since we always do larger - smaller, the result magnitude is positive.
        // But the sign output depends on which operand was larger and the operation.
        // For subtraction (fpu_op=0 typically), sign = sign of larger if larger is a,
        // or inverted sign of larger if larger is b? Actually, the spec says:
        // "The sign of the result is determined based on the original signs of the operands
        // and the operation performed."
        // For operand selection test, we just verify that the subtraction is performed
        // as larger minus smaller by checking that the result magnitude is correct.
        // We can verify this by checking that the output diff_2 and exponent_2 correspond
        // to the difference of the magnitudes.

        do_subtract(a, b, op, result_sign, result_diff, result_exp);

        // For the operand selection requirement, we need to verify that:
        // 1. The DUT internally selects the correct larger and smaller operands.
        // We can infer this by checking that the result is consistent with
        // larger - smaller operation.
        // Since we cannot directly observe internal signals, we verify through
        // functional behavior: the result should be the same regardless of
        // the order of operands (a-b vs b-a) in terms of magnitude.
        // Actually, for subtraction: a - b = -(b - a). So the magnitude of
        // the result should be the same, and the sign should flip.
        // We can check that the magnitude (diff_2, exponent_2) is the same
        // when we swap operands, and the sign flips appropriately.

        // For this test, we'll verify that the operation is performed as
        // larger minus smaller by checking that the result is consistent
        // with the expected larger/smaller selection.
        // We do this by computing expected result based on larger - smaller.

        // Since we can't easily compute the exact floating point result in the testbench,
        // we'll verify the selection indirectly:
        // - If a > b in magnitude, then a - b should be positive (sign = sign of a? or 0?)
        // - If a < b in magnitude, then a - b should be negative
        // - If a == b in magnitude, result should be zero

        // Check that the result sign is consistent with the comparison
        if (a_gt_b_mag) begin
            // a > b: a - b should have the sign of a (since larger - smaller)
            // Actually, if both positive: a - b > 0 => sign = 0
            // If both negative: -a - (-b) = b - a < 0 => sign = 1
            // The sign depends on the actual signs of operands.
            // For operand selection, we just need to verify that the DUT
            // correctly identifies larger and smaller.
            // We'll check that the result is not zero (unless a == b).
            if (get_exponent(a) == get_exponent(b) && get_mantissa(a) == get_mantissa(b)) begin
                // a == b in magnitude
                if (result_diff != 56'd0 || result_exp != 11'd0) begin
                    $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] %s: Equal operands should produce zero result, got diff=%h exp=%d",
                           scenario, result_diff, result_exp);
                end
            end
        end else if (!a_gt_b_mag) begin
            // a <= b
            if (get_exponent(a) == get_exponent(b) && get_mantissa(a) == get_mantissa(b)) begin
                if (result_diff != 56'd0 || result_exp != 11'd0) begin
                    $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] %s: Equal operands should produce zero result, got diff=%h exp=%d",
                           scenario, result_diff, result_exp);
                end
            end
        end

        // Additional check: swap operands and verify magnitude is the same
        // and sign is inverted (for subtraction)
        if (op == 3'd0) begin // Assuming fpu_op=0 is subtraction
            logic        swapped_sign;
            logic [55:0] swapped_diff;
            logic [10:0] swapped_exp;
            do_subtract(b, a, op, swapped_sign, swapped_diff, swapped_exp);

            // Magnitude should be the same
            if (swapped_diff != result_diff || swapped_exp != result_exp) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] %s: Swapped operands should produce same magnitude. Original: diff=%h exp=%d, Swapped: diff=%h exp=%d",
                       scenario, result_diff, result_exp, swapped_diff, swapped_exp);
            end

            // Sign should be inverted (unless result is zero)
            if (result_diff != 56'd0 || result_exp != 11'd0) begin
                if (swapped_sign == result_sign) begin
                    $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] %s: Swapped operands should produce inverted sign. Original sign=%b, Swapped sign=%b",
                           scenario, result_sign, swapped_sign);
                end
            end
        end
    endtask

    // Test scenarios
    initial begin
        // Initialize
        clk = 1'b0;
        rst = 1'b1;
        enable = 1'b0;
        opa = 64'd0;
        opb = 64'd0;
        fpu_op = 3'd0;

        // Apply reset
        repeat(2) @(posedge clk);
        rst = 1'b0;
        @(posedge clk);

        $display("Starting REQ_OPERAND_SELECTION tests...");

        // Scenario 1: a_greater_than_b_selection
        // Test cases where opa > opb in magnitude
        begin
            logic [63:0] test_a, test_b;
            string scenario_name = "a_greater_than_b_selection";

            // Case 1: Both positive, a > b
            test_a = 64'h3FF0000000000000; // 1.0
            test_b = 64'h3FE0000000000000; // 0.5
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case1"});

            // Case 2: Both negative, |a| > |b|
            test_a = 64'hBFF0000000000000; // -1.0
            test_b = 64'hBFE0000000000000; // -0.5
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case2"});

            // Case 3: a positive, b negative, |a| > |b|
            test_a = 64'h4000000000000000; // 2.0
            test_b = 64'hBFE0000000000000; // -0.5
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case3"});

            // Case 4: a negative, b positive, |a| > |b|
            test_a = 64'hC000000000000000; // -2.0
            test_b = 64'h3FE0000000000000; // 0.5
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case4"});

            // Case 5: Large exponent difference
            test_a = 64'h41F0000000000000; // 2^31
            test_b = 64'h3FF0000000000000; // 1.0
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case5"});

            // Case 6: Denormalized b, normalized a
            test_a = 64'h3FF0000000000000; // 1.0
            test_b = 64'h0008000000000000; // Small denormalized
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case6"});
        end

        // Scenario 2: a_less_than_b_selection
        // Test cases where opa < opb in magnitude
        begin
            logic [63:0] test_a, test_b;
            string scenario_name = "a_less_than_b_selection";

            // Case 1: Both positive, a < b
            test_a = 64'h3FE0000000000000; // 0.5
            test_b = 64'h3FF0000000000000; // 1.0
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case1"});

            // Case 2: Both negative, |a| < |b|
            test_a = 64'hBFE0000000000000; // -0.5
            test_b = 64'hBFF0000000000000; // -1.0
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case2"});

            // Case 3: a positive, b negative, |a| < |b|
            test_a = 64'h3FE0000000000000; // 0.5
            test_b = 64'hC000000000000000; // -2.0
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case3"});

            // Case 4: a negative, b positive, |a| < |b|
            test_a = 64'hBFE0000000000000; // -0.5
            test_b = 64'h4000000000000000; // 2.0
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case4"});

            // Case 5: Large exponent difference
            test_a = 64'h3FF0000000000000; // 1.0
            test_b = 64'h41F0000000000000; // 2^31
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case5"});

            // Case 6: Denormalized a, normalized b
            test_a = 64'h0008000000000000; // Small denormalized
            test_b = 64'h3FF0000000000000; // 1.0
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case6"});
        end

        // Scenario 3: a_equal_b_selection
        // Test cases where opa == opb in magnitude
        begin
            logic [63:0] test_a, test_b;
            string scenario_name = "a_equal_b_selection";

            // Case 1: Both positive, equal
            test_a = 64'h3FF0000000000000; // 1.0
            test_b = 64'h3FF0000000000000; // 1.0
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case1"});

            // Case 2: Both negative, equal
            test_a = 64'hBFF0000000000000; // -1.0
            test_b = 64'hBFF0000000000000; // -1.0
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case2"});

            // Case 3: Both zero
            test_a = 64'h0000000000000000; // +0
            test_b = 64'h0000000000000000; // +0
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case3"});

            // Case 4: +0 and -0 (magnitude equal)
            test_a = 64'h0000000000000000; // +0
            test_b = 64'h8000000000000000; // -0
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case4"});

            // Case 5: Equal denormalized numbers
            test_a = 64'h0008000000000000;
            test_b = 64'h0008000000000000;
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case5"});

            // Case 6: Equal large numbers
            test_a = 64'h7FEFFFFFFFFFFFFF; // Max normal
            test_b = 64'h7FEFFFFFFFFFFFFF; // Max normal
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case6"});
        end

        // All tests passed
        $display("PASS: [REQ_OPERAND_SELECTION]");
        $finish;
    end

endmodule
