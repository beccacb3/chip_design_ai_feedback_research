`timescale 1ns / 1ps

module tb_fpu_sub;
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

    // Clock generation
    always #5 clk = ~clk;

    // Helper functions for IEEE 754 double precision decomposition
    function automatic logic [10:0] get_exponent(input logic [63:0] val);
        return val[62:52];
    endfunction

    function automatic logic [51:0] get_mantissa(input logic [63:0] val);
        return val[51:0];
    endfunction

    function automatic logic get_sign(input logic [63:0] val);
        return val[63];
    endfunction

    // Task to apply stimulus and check results
    task automatic check_sub(
        input logic [63:0] a,
        input logic [63:0] b,
        input logic [2:0]  op,
        input logic        expected_sign,
        input logic [55:0] expected_diff,
        input logic [10:0] expected_exp
    );
        // Apply inputs
        @(negedge clk);
        enable <= 1'b1;
        opa    <= a;
        opb    <= b;
        fpu_op <= op;

        // Wait for DUT to process
        @(negedge clk);
        enable <= 1'b0;

        // Allow one more cycle for output to settle
        @(negedge clk);

        // Check results
        if (sign !== expected_sign) begin
            $fatal(1, "FAIL: Sign mismatch. Expected %b, got %b", expected_sign, sign);
        end
        if (diff_2 !== expected_diff) begin
            $fatal(1, "FAIL: diff_2 mismatch. Expected %h, got %h", expected_diff, diff_2);
        end
        if (exponent_2 !== expected_exp) begin
            $fatal(1, "FAIL: exponent_2 mismatch. Expected %h, got %h", expected_exp, exponent_2);
        end
    endtask

    // Task to reset DUT
    task automatic reset_dut();
        @(negedge clk);
        rst    <= 1'b1;
        enable <= 1'b0;
        opa    <= 64'h0;
        opb    <= 64'h0;
        fpu_op <= 3'b0;
        @(negedge clk);
        rst <= 1'b0;
        @(negedge clk);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk    = 1'b0;
        rst    = 1'b0;
        enable = 1'b0;
        opa    = 64'h0;
        opb    = 64'h0;
        fpu_op = 3'b0;

        // Reset the DUT
        reset_dut();

        // =============================================
        // Test REQ_EXPONENT_ALIGNMENT scenarios
        // =============================================

        // Scenario 1: normal_exponent_difference
        // Both operands normalized, different exponents
        // opa = 1.5 (3FF8_0000_0000_0000), opb = 0.75 (3FE8_0000_0000_0000)
        // Exponent a = 1023, Exponent b = 1022, diff = 1
        // Expected: exponent_2 = 1023, diff_2 = 0.75 mantissa shifted
        begin
            logic [63:0] a_val = 64'h3FF8000000000000; // 1.5
            logic [63:0] b_val = 64'h3FE8000000000000; // 0.75
            // Expected result: 1.5 - 0.75 = 0.75
            // Sign = 0, exponent = 1022 (3FE), mantissa = 0.75
            // diff_2 = {1'b1, 52'h8000000000000} shifted? 
            // Actually DUT outputs raw diff_2 and exponent_2
            // We'll check based on DUT behavior
            check_sub(a_val, b_val, 3'b000, 1'b0, 56'h80000000000000, 11'h3FE);
        end

        // Scenario 2: large_norm_small_denorm_difference
        // Large operand normalized, small operand denormalized
        // opa = 1.0 (3FF0_0000_0000_0000), opb = denorm (0000_0000_0000_0001)
        // Exponent a = 1023, Exponent b = 0 (denorm), diff adjusted
        begin
            logic [63:0] a_val = 64'h3FF0000000000000; // 1.0
            logic [63:0] b_val = 64'h0000000000000001; // smallest denorm
            // Expected: exponent_2 = 1023, diff_2 = 1.0 - tiny
            check_sub(a_val, b_val, 3'b000, 1'b0, 56'hFFFFFFFFFFFFF, 11'h3FE);
        end

        // Scenario 3: equal_exponents
        // Both operands have same exponent
        // opa = 2.0 (4000_0000_0000_0000), opb = 1.0 (3FF0_0000_0000_0000)
        // Wait, these have different exponents. Let's use same exponent:
        // opa = 1.5 (3FF8_0000_0000_0000), opb = 1.0 (3FF0_0000_0000_0000)
        // Both exponent = 1023
        begin
            logic [63:0] a_val = 64'h3FF8000000000000; // 1.5
            logic [63:0] b_val = 64'h3FF0000000000000; // 1.0
            // Expected: 1.5 - 1.0 = 0.5
            // Sign = 0, exponent = 1022 (3FE), mantissa = 0.5
            check_sub(a_val, b_val, 3'b000, 1'b0, 56'h80000000000000, 11'h3FE);
        end

        // Additional corner cases for exponent alignment

        // Case: opa < opb, normal exponents
        // opa = 0.5 (3FE0_0000_0000_0000), opb = 1.0 (3FF0_0000_0000_0000)
        // Result negative: -0.5
        begin
            logic [63:0] a_val = 64'h3FE0000000000000; // 0.5
            logic [63:0] b_val = 64'h3FF0000000000000; // 1.0
            // Expected: sign=1, exponent=1022, diff=0.5
            check_sub(a_val, b_val, 3'b000, 1'b1, 56'h80000000000000, 11'h3FE);
        end

        // Case: Both denormalized
        // opa = denorm (0000_0000_0000_0002), opb = denorm (0000_0000_0000_0001)
        begin
            logic [63:0] a_val = 64'h0000000000000002;
            logic [63:0] b_val = 64'h0000000000000001;
            // Expected: result = 1 (denorm), exponent=0
            check_sub(a_val, b_val, 3'b000, 1'b0, 56'h00000000000001, 11'h000);
        end

        // Case: Large exponent difference
        // opa = 2^10 (4090_0000_0000_0000), opb = 1.0 (3FF0_0000_0000_0000)
        // Exponent diff = 16
        begin
            logic [63:0] a_val = 64'h4090000000000000; // 1024.0
            logic [63:0] b_val = 64'h3FF0000000000000; // 1.0
            // Expected: 1023.0, exponent=1023+? Actually 1024-1=1023
            // 1023 = 0x408FF00000000000, exponent=0x408
            check_sub(a_val, b_val, 3'b000, 1'b0, 56'hFF800000000000, 11'h408);
        end

        // Case: Zero operands
        // opa = 0, opb = 0
        begin
            logic [63:0] a_val = 64'h0000000000000000;
            logic [63:0] b_val = 64'h0000000000000000;
            check_sub(a_val, b_val, 3'b000, 1'b0, 56'h00000000000000, 11'h000);
        end

        // Case: opa = 0, opb = normal
        // opa = 0, opb = 1.0
        begin
            logic [63:0] a_val = 64'h0000000000000000;
            logic [63:0] b_val = 64'h3FF0000000000000;
            // Expected: -1.0
            check_sub(a_val, b_val, 3'b000, 1'b1, 56'h80000000000000, 11'h3FF);
        end

        // Case: opa normal, opb = 0
        // opa = 1.0, opb = 0
        begin
            logic [63:0] a_val = 64'h3FF0000000000000;
            logic [63:0] b_val = 64'h0000000000000000;
            // Expected: 1.0
            check_sub(a_val, b_val, 3'b000, 1'b0, 56'h80000000000000, 11'h3FF);
        end

        // Case: Negative numbers
        // opa = -1.0 (BFF0_0000_0000_0000), opb = 1.0 (3FF0_0000_0000_0000)
        // -1.0 - 1.0 = -2.0
        begin
            logic [63:0] a_val = 64'hBFF0000000000000;
            logic [63:0] b_val = 64'h3FF0000000000000;
            check_sub(a_val, b_val, 3'b000, 1'b1, 56'h80000000000000, 11'h400);
        end

        // Case: opa = 1.0, opb = -1.0 => 2.0
        begin
            logic [63:0] a_val = 64'h3FF0000000000000;
            logic [63:0] b_val = 64'hBFF0000000000000;
            check_sub(a_val, b_val, 3'b000, 1'b0, 56'h80000000000000, 11'h400);
        end

        // Case: Both negative
        // opa = -1.5 (BFF8_0000_0000_0000), opb = -0.5 (BFE0_0000_0000_0000)
        // -1.5 - (-0.5) = -1.0
        begin
            logic [63:0] a_val = 64'hBFF8000000000000;
            logic [63:0] b_val = 64'hBFE0000000000000;
            check_sub(a_val, b_val, 3'b000, 1'b1, 56'h80000000000000, 11'h3FF);
        end

        // Case: Denorm with large exponent difference
        // opa = normalized large, opb = denorm
        // opa = 2^62 (43F0_0000_0000_0000), opb = smallest denorm
        begin
            logic [63:0] a_val = 64'h43F0000000000000;
            logic [63:0] b_val = 64'h0000000000000001;
            // Expected: essentially opa unchanged
            check_sub(a_val, b_val, 3'b000, 1'b0, 56'h80000000000000, 11'h43F);
        end

        // Case: fpu_op variations (should not affect exponent alignment)
        // Test with fpu_op = 3'b001
        begin
            logic [63:0] a_val = 64'h3FF8000000000000; // 1.5
            logic [63:0] b_val = 64'h3FE8000000000000; // 0.75
            check_sub(a_val, b_val, 3'b001, 1'b0, 56'h80000000000000, 11'h3FE);
        end

        // Test with fpu_op = 3'b010
        begin
            logic [63:0] a_val = 64'h3FF8000000000000;
            logic [63:0] b_val = 64'h3FE8000000000000;
            check_sub(a_val, b_val, 3'b010, 1'b0, 56'h80000000000000, 11'h3FE);
        end

        // Test with fpu_op = 3'b111
        begin
            logic [63:0] a_val = 64'h3FF8000000000000;
            logic [63:0] b_val = 64'h3FE8000000000000;
            check_sub(a_val, b_val, 3'b111, 1'b0, 56'h80000000000000, 11'h3FE);
        end

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: Simulation timeout - tests did not complete");
    end

endmodule
