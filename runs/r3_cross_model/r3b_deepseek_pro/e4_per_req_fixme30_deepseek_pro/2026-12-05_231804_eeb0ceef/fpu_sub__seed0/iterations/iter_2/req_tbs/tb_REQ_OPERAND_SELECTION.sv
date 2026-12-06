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

    // Pipeline depth: The DUT requires multiple cycles to compute the result.
    // Based on the specification (decomposition, alignment, subtraction,
    // normalization), we conservatively wait 5 cycles after enable deassertion.
    localparam int PIPELINE_DELAY = 5;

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

    // Helper function: check if a 64-bit float is zero (exponent=0, mantissa=0)
    function automatic logic is_zero(logic [63:0] val);
        return (get_exponent(val) == 11'd0) && (get_mantissa(val) == 52'd0);
    endfunction

    // Helper function: compare two 64-bit floats by magnitude only (ignoring sign)
    // Returns 1 if |a| > |b|, 0 if |a| <= |b|
    function automatic logic mag_greater(logic [63:0] a, logic [63:0] b);
        logic [10:0] exp_a, exp_b;
        logic [51:0] man_a, man_b;
        logic        a_zero, b_zero;

        exp_a = get_exponent(a);
        exp_b = get_exponent(b);
        man_a = get_mantissa(a);
        man_b = get_mantissa(b);
        a_zero = is_zero(a);
        b_zero = is_zero(b);

        // Both zero: equal
        if (a_zero && b_zero)
            return 1'b0;
        // a zero, b non-zero: |a| < |b|
        if (a_zero)
            return 1'b0;
        // b zero, a non-zero: |a| > |b|
        if (b_zero)
            return 1'b1;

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

    // Helper function: check if two floats have equal magnitude
    function automatic logic mag_equal(logic [63:0] a, logic [63:0] b);
        return (get_exponent(a) == get_exponent(b)) &&
               (get_mantissa(a) == get_mantissa(b));
    endfunction

    // Task: apply reset and wait for DUT to stabilize
    task automatic apply_reset();
        rst <= 1'b1;
        enable <= 1'b0;
        opa <= 64'd0;
        opb <= 64'd0;
        fpu_op <= 3'd0;
        repeat(3) @(posedge clk);
        rst <= 1'b0;
        repeat(2) @(posedge clk);
    endtask

    // Task: perform one operation and capture outputs after pipeline delay
    task automatic do_operation(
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
        // Wait for pipeline to produce result
        repeat(PIPELINE_DELAY) @(posedge clk);
        out_sign = sign;
        out_diff = diff_2;
        out_exp  = exponent_2;
    endtask

    // Task: verify operand selection by checking that the DUT correctly
    // identifies larger and smaller operands. We verify this indirectly:
    // - The result should be zero when operands have equal magnitude.
    // - The result should be non-zero when operands have unequal magnitude.
    // - Swapping operands should produce the same magnitude result.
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
        logic        a_eq_b_mag;

        a_gt_b_mag = mag_greater(a, b);
        a_eq_b_mag = mag_equal(a, b);

        do_operation(a, b, op, result_sign, result_diff, result_exp);

        // Check 1: If operands have equal magnitude, result should be zero
        // (diff_2=0, exponent_2=0). This verifies the DUT correctly identifies
        // equal operands and produces zero difference.
        if (a_eq_b_mag) begin
            if (result_diff != 56'd0 || result_exp != 11'd0) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] %s: Equal magnitude operands should produce zero result. Got diff=%h exp=%d",
                       scenario, result_diff, result_exp);
            end
        end

        // Check 2: For operands with unequal magnitude, verify the result is
        // non-zero (the DUT should produce a meaningful difference).
        // This confirms the DUT is actually performing the operation and not
        // stuck at zero.
        if (!a_eq_b_mag) begin
            if (result_diff == 56'd0 && result_exp == 11'd0) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] %s: Unequal magnitude operands should produce non-zero result. Got diff=%h exp=%d",
                       scenario, result_diff, result_exp);
            end
        end

        // Check 3: Self-consistency check — swapping operands and applying
        // the same fpu_op should produce the same magnitude result.
        // This verifies that the DUT always performs "larger minus smaller"
        // regardless of operand order. The sign may differ, but the magnitude
        // (diff_2, exponent_2) must be identical.
        // Note: This check is valid for any fpu_op value because the operand
        // selection logic should be independent of the operation type.
        begin
            logic        swapped_sign;
            logic [55:0] swapped_diff;
            logic [10:0] swapped_exp;

            do_operation(b, a, op, swapped_sign, swapped_diff, swapped_exp);

            if (swapped_diff != result_diff || swapped_exp != result_exp) begin
                $fatal(1, "FAIL: [REQ_OPERAND_SELECTION] %s: Swapped operands should produce same magnitude. Original: diff=%h exp=%d, Swapped: diff=%h exp=%d",
                       scenario, result_diff, result_exp, swapped_diff, swapped_exp);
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
        apply_reset();

        $display("Starting REQ_OPERAND_SELECTION tests...");

        // Scenario 1: a_greater_than_b_selection
        // Test cases where |opa| > |opb|
        begin
            logic [63:0] test_a, test_b;
            string scenario_name = "a_greater_than_b_selection";

            // Case 1: Both positive, |a| > |b|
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
        // Test cases where |opa| < |opb|
        begin
            logic [63:0] test_a, test_b;
            string scenario_name = "a_less_than_b_selection";

            // Case 1: Both positive, |a| < |b|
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
        // Test cases where |opa| == |opb|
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

            // Case 3: Both zero (+0)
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

            // Case 6: Equal large numbers (max normal)
            test_a = 64'h7FEFFFFFFFFFFFFF; // Max normal
            test_b = 64'h7FEFFFFFFFFFFFFF; // Max normal
            check_operand_selection(test_a, test_b, 3'd0, {scenario_name, "_case6"});
        end

        // All tests passed
        $display("PASS: [REQ_OPERAND_SELECTION]");
        $finish;
    end

endmodule
