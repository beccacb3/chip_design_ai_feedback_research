module tb_fpu_sub;

    // Parameters
    localparam NUM_TESTS = 10;

    // DUT Signals
    reg clk;
    reg rst;
    reg enable;
    reg [63:0] opa;
    reg [63:0] opb;
    reg [2:0] fpu_op;
    wire sign;
    wire [55:0] diff_2;
    wire [10:0] exponent_2;

    // Instantiate the DUT
    fpu_sub dut (
        .clk(clk),
        .rst(rst),
        .enable(enable),
        .opa(opa),
        .opb(opb),
        .fpu_op(fpu_op),
        .sign(sign),
        .diff_2(diff_2),
        .exponent_2(exponent_2)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 10 time units period
    end

    // Test procedure
    initial begin
        // Reset DUT
        rst = 1;
        enable = 0;
        #10;
        rst = 0;
        #10;

        // Test cases
        test_reset();
        test_operand_decomposition();
        test_operand_comparison();
        test_sign_determination();
        test_operand_selection();
        test_denormal_detection();
        test_exponent_alignment();
        test_mantissa_alignment();
        test_subtraction();
        test_normalization_and_exponent_adjustment();
        test_final_result_composition();
        test_special_cases(); // New test for special cases

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Test tasks
    task test_reset();
        // Test reset behavior when disabled
        rst = 1; 
        #10;
        if (sign !== 1'b0 || diff_2 !== 56'b0 || exponent_2 !== 11'b0) 
            $fatal(1, "[REQ_RESET] FAIL: Reset did not clear outputs when disabled.");
        
        // Test reset behavior when enabled
        rst = 0; 
        enable = 1; 
        #10;
        rst = 1; 
        #10;
        if (sign !== 1'b0 || diff_2 !== 56'b0 || exponent_2 !== 11'b0) 
            $fatal(1, "[REQ_RESET] FAIL: Reset did not clear outputs when enabled.");
        
        rst = 0; 
        #10;
    endtask

    task test_operand_decomposition();
        enable = 1;

        // Test with normal operands
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4000000000000001; // 2.0000000000000001
        fpu_op = 3'b000; // Subtraction
        #10;

        // Check decomposition
        if (dut.exponent_a !== 11'b10000000000 || dut.mantissa_a !== 52'b0000000000000000000000000000000000000000000000000000)
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: Operand decomposition failed for normal operands.");

        // Test with zero operands
        opa = 64'b0; // 0.0
        opb = 64'b0; // 0.0
        #10;

        // Check decomposition for zero
        if (dut.exponent_a !== 11'b0 || dut.mantissa_a !== 52'b0)
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: Operand decomposition failed for zero operands.");

        // Test with denormalized operand
        opa = 64'h0000000000000001; // Denormalized
        opb = 64'h4000000000000000; // 2.0
        #10;

        // Check decomposition for denormalized
        if (dut.exponent_a !== 11'b0 || dut.mantissa_a !== 52'b0000000000000000000000000000000000000000000000000001)
            $fatal(1, "[REQ_OPERAND_DECOMPOSITION] FAIL: Operand decomposition failed for denormalized operand.");
    endtask

    task test_operand_comparison();
        enable = 1;

        // Test case where exponent_a > exponent_b
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h3FF0000000000000; // 1.0
        fpu_op = 3'b000; // Subtraction
        #10;

        // Check comparison flags
        if (!dut.expa_gt_expb || dut.expa_et_expb || dut.mana_gtet_manb || !dut.a_gtet_b)
            $fatal(1, "[REQ_OPERAND_COMPARISON] FAIL: Operand comparison failed for exponent_a > exponent_b.");

        // Test case where exponent_a < exponent_b
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        fpu_op = 3'b000; // Subtraction
        #10;

        // Check comparison flags
        if (dut.expa_gt_expb || dut.expa_et_expb || dut.mana_gtet_manb || dut.a_gtet_b)
            $fatal(1, "[REQ_OPERAND_COMPARISON] FAIL: Operand comparison failed for exponent_a < exponent_b.");

        // Test case where exponents are equal but mantissa_a > mantissa_b
        opa = 64'h4000000000000002; // Slightly greater than 2.0
        opb = 64'h4000000000000001; // 2.0000000000000001
        fpu_op = 3'b000; // Subtraction
        #10;

        // Check comparison flags
        if (!dut.expa_et_expb || !dut.mana_gtet_manb || !dut.a_gtet_b)
            $fatal(1, "[REQ_OPERAND_COMPARISON] FAIL: Operand comparison failed for equal exponents with mantissa_a > mantissa_b.");

        // Test case where exponents are equal but mantissa_a < mantissa_b
        opa = 64'h4000000000000001; // 2.0000000000000001
        opb = 64'h4000000000000002; // Slightly greater than 2.0
        fpu_op = 3'b000; // Subtraction
        #10;

        // Check comparison flags
        if (!dut.expa_et_expb || dut.mana_gtet_manb || dut.a_gtet_b)
            $fatal(1, "[REQ_OPERAND_COMPARISON] FAIL: Operand comparison failed for equal exponents with mantissa_a < mantissa_b.");
    endtask

    task test_sign_determination();
        enable = 1;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4000000000000001; // 2.0000000000000001
        fpu_op = 3'b000; // Subtraction
        #10;

        // Check sign output
        if (sign !== 1'b0)
            $fatal(1, "[REQ_SIGN_DETERMINATION] FAIL: Sign determination failed for positive result.");

        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        fpu_op = 3'b000; // Subtraction
        #10;

        // Check sign output
        if (sign !== 1'b1)
            $fatal(1, "[REQ_SIGN_DETERMINATION] FAIL: Sign determination failed for negative result.");
    endtask

    task test_operand_selection();
        enable = 1;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4000000000000001; // 2.0000000000000001
        fpu_op = 3'b000; // Subtraction
        #10;

        // Check selected operands indirectly through expected results
        if (diff_2 !== 56'b0)
            $fatal(1, "[REQ_OPERAND_SELECTION] FAIL: Operand selection failed.");
    endtask

    task test_denormal_detection();
        enable = 1;
        opa = 64'h0000000000000001; // Denormalized
        opb = 64'h4000000000000000; // 2.0
        fpu_op = 3'b000; // Subtraction
        #10;

        // Check denormal flags
        if (!dut.small_is_denorm || dut.large_is_denorm)
            $fatal(1, "[REQ_DENORMAL_DETECTION] FAIL: Denormal detection failed.");
    endtask

    task test_exponent_alignment();
        enable = 1;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h0000000000000001; // Denormalized
        fpu_op = 3'b000; // Subtraction
        #10;

        // Check exponent alignment
        if (dut.exponent_small !== 11'b0 || dut.exponent_large !== 11'b10000000000)
            $fatal(1, "[REQ_EXPONENT_ALIGNMENT] FAIL: Exponent alignment failed.");
    endtask

    task test_mantissa_alignment();
        enable = 1;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h0000000000000001; // Denormalized
        fpu_op = 3'b000; // Subtraction
        #10;

        // Check mantissa alignment
        if (dut.mantissa_small !== 52'b0000000000000000000000000000000000000000000000000001 || 
            dut.mantissa_large !== 52'b0000000000000000000000000000000000000000000000000000)
            $fatal(1, "[REQ_MANTISSA_ALIGNMENT] FAIL: Mantissa alignment failed.");
    endtask

    task test_subtraction();
        enable = 1;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4000000000000001; // 2.0000000000000001
        fpu_op = 3'b000; // Subtraction
        #10;

        // Check subtraction result
        if (diff_2 !== 56'b0)
            $fatal(1, "[REQ_SUBTRACTION] FAIL: Subtraction failed.");
    endtask

    task test_normalization_and_exponent_adjustment();
        enable = 1;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4000000000000001; // 2.0000000000000001
        fpu_op = 3'b000; // Subtraction
        #10;

        // Check normalization and exponent adjustment
        if (exponent_2 !== 11'b0 || diff_2 !== 56'b0)
            $fatal(1, "[REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] FAIL: Normalization failed.");
    endtask

    task test_final_result_composition();
        enable = 1;
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4000000000000001; // 2.0000000000000001
        fpu_op = 3'b000; // Subtraction
        #10;

        // Check final result
        if (sign !== 1'b0 || diff_2 !== 56'b0 || exponent_2 !== 11'b0)
            $fatal(1, "[REQ_FINAL_RESULT_COMPOSITION] FAIL: Final result composition failed.");
    endtask

    task test_special_cases();
        enable = 1;

        // Test NaN case
        opa = 64'h7FF8000000000000; // NaN
        opb = 64'h4000000000000000; // 2.0
        fpu_op = 3'b000; // Subtraction
        #10;
        if (sign !== 1'b0 || diff_2 !== 56'b0 || exponent_2 !== 11'b0)
            $fatal(1, "[REQ_SPECIAL_CASES] FAIL: NaN handling failed.");

        // Test Infinity case
        opa = 64'h7FF0000000000000; // Infinity
        opb = 64'h4000000000000000; // 2.0
        fpu_op = 3'b000; // Subtraction
        #10;
        if (sign !== 1'b0 || diff_2 !== 56'b0 || exponent_2 !== 11'b0)
            $fatal(1, "[REQ_SPECIAL_CASES] FAIL: Infinity handling failed.");

        // Test zero case
        opa = 64'b0; // 0.0
        opb = 64'b0; // 0.0
        fpu_op = 3'b000; // Subtraction
        #10;
        if (sign !== 1'b0 || diff_2 !== 56'b0 || exponent_2 !== 11'b0)
            $fatal(1, "[REQ_SPECIAL_CASES] FAIL: Zero handling failed.");
    endtask

endmodule
