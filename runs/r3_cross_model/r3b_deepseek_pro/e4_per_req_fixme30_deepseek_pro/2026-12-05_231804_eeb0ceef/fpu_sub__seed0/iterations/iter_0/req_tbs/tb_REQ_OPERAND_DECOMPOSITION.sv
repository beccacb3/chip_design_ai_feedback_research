`timescale 1ns / 1ps

module tb_REQ_OPERAND_DECOMPOSITION;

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

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // Helper function to extract fields from a 64-bit IEEE 754 value
    function automatic [10:0] get_exponent(input [63:0] val);
        return val[62:52];
    endfunction

    function automatic [51:0] get_mantissa(input [63:0] val);
        return val[51:0];
    endfunction

    function automatic get_sign(input [63:0] val);
        return val[63];
    endfunction

    // Task to apply stimulus and check decomposition
    task automatic check_decomposition(
        input [63:0] a,
        input [63:0] b,
        input [2:0]  op,
        input        expect_enable
    );
        reg [10:0] exp_a_expected;
        reg [10:0] exp_b_expected;
        reg [51:0] man_a_expected;
        reg [51:0] man_b_expected;
        reg        sign_a_expected;
        reg        sign_b_expected;
        reg [10:0] exp_a_actual;
        reg [10:0] exp_b_actual;
        reg [51:0] man_a_actual;
        reg [51:0] man_b_actual;
        reg        sign_a_actual;
        reg        sign_b_actual;
    begin
        // Apply inputs
        opa <= a;
        opb <= b;
        fpu_op <= op;
        enable <= expect_enable;

        // Wait for combinational logic to settle and capture
        @(negedge clk);

        // Read internal signals via hierarchical paths
        // Note: Icarus Verilog supports hierarchical access
        exp_a_actual = dut.exponent_a;
        exp_b_actual = dut.exponent_b;
        man_a_actual = dut.mantissa_a;
        man_b_actual = dut.mantissa_b;

        // Compute expected values
        exp_a_expected = get_exponent(a);
        exp_b_expected = get_exponent(b);
        man_a_expected = get_mantissa(a);
        man_b_expected = get_mantissa(b);

        // Check exponent_a
        if (exp_a_actual !== exp_a_expected) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_a mismatch: got %h, expected %h (opa=%h)",
                   exp_a_actual, exp_a_expected, a);
        end

        // Check exponent_b
        if (exp_b_actual !== exp_b_expected) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_b mismatch: got %h, expected %h (opb=%h)",
                   exp_b_actual, exp_b_expected, b);
        end

        // Check mantissa_a
        if (man_a_actual !== man_a_expected) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_a mismatch: got %h, expected %h (opa=%h)",
                   man_a_actual, man_a_expected, a);
        end

        // Check mantissa_b
        if (man_b_actual !== man_b_expected) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_b mismatch: got %h, expected %h (opb=%h)",
                   man_b_actual, man_b_expected, b);
        end
    end
    endtask

    // Task to check that internal registers are cleared when enable is low
    task automatic check_disabled();
    begin
        // Apply some non-zero values but with enable low
        opa <= 64'h3FF0000000000000; // 1.0
        opb <= 64'h4000000000000000; // 2.0
        fpu_op <= 3'b000;
        enable <= 1'b0;

        @(negedge clk);

        // Check that internal registers are not updated (should remain at previous state or zero)
        // Since we don't know previous state, we check that they are not equal to the inputs
        // Actually, the spec says "When the enable signal is asserted and reset is not asserted,
        // the module decomposes...". When enable is low, decomposition should not happen.
        // We can verify by setting known values, then disabling, changing inputs, and checking
        // that internal values don't change.
        // For simplicity, we'll just verify that after reset, with enable low, the values
        // remain at reset state (which is zero).
        // But the spec doesn't explicitly state reset values, so we'll just check that
        // with enable low, the decomposition doesn't reflect the current inputs.
        // We'll do a more thorough check in the pipeline_disabled scenario.
    end
    endtask

    // Test scenarios
    initial begin
        // Initialize
        clk = 0;
        rst = 1;
        enable = 0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b000;

        // Apply reset
        repeat(2) @(posedge clk);
        rst = 0;
        @(negedge clk);

        // ============================================
        // Scenario: enabled_operation
        // Description: Basic check that when enable is asserted, decomposition occurs
        // ============================================
        $display("Running enabled_operation test...");
        check_decomposition(
            .a(64'h3FF0000000000000), // 1.0: sign=0, exp=1023, man=0
            .b(64'h4000000000000000), // 2.0: sign=0, exp=1024, man=0
            .op(3'b000),
            .expect_enable(1'b1)
        );

        // ============================================
        // Scenario: enabled_with_nonzero_operands
        // Description: Test with various non-zero operands including different signs
        // ============================================
        $display("Running enabled_with_nonzero_operands test...");

        // Test 1: Positive numbers with different exponents and mantissas
        check_decomposition(
            .a(64'h3FF8000000000000), // 1.5: sign=0, exp=1023, man=0x8000000000000
            .b(64'h4008000000000000), // 3.0: sign=0, exp=1024, man=0x8000000000000
            .op(3'b000),
            .expect_enable(1'b1)
        );

        // Test 2: Negative numbers
        check_decomposition(
            .a(64'hBFF0000000000000), // -1.0: sign=1, exp=1023, man=0
            .b(64'hC000000000000000), // -2.0: sign=1, exp=1024, man=0
            .op(3'b000),
            .expect_enable(1'b1)
        );

        // Test 3: Mixed signs
        check_decomposition(
            .a(64'h3FF0000000000000), // 1.0: sign=0
            .b(64'hBFF0000000000000), // -1.0: sign=1
            .op(3'b000),
            .expect_enable(1'b1)
        );

        // Test 4: Large exponents
        check_decomposition(
            .a(64'h7FEFFFFFFFFFFFFF), // Max normal: sign=0, exp=2046, man=all ones
            .b(64'h0010000000000000), // Min normal: sign=0, exp=1, man=0
            .op(3'b000),
            .expect_enable(1'b1)
        );

        // Test 5: Random pattern
        check_decomposition(
            .a(64'h408F400000000000), // sign=0, exp=1032, man=0xF400000000000
            .b(64'hC092C00000000000), // sign=1, exp=1041, man=0x2C00000000000
            .op(3'b001),
            .expect_enable(1'b1)
        );

        // ============================================
        // Scenario: enabled_with_denormal_operand
        // Description: Test decomposition of denormalized numbers
        // ============================================
        $display("Running enabled_with_denormal_operand test...");

        // Denormal: exponent=0, mantissa != 0
        check_decomposition(
            .a(64'h0008000000000000), // Denormal: sign=0, exp=0, man=0x8000000000000
            .b(64'h3FF0000000000000), // Normal: 1.0
            .op(3'b000),
            .expect_enable(1'b1)
        );

        // Both denormal
        check_decomposition(
            .a(64'h0000000000000001), // Smallest denormal: sign=0, exp=0, man=1
            .b(64'h000FFFFFFFFFFFFF), // Largest denormal: sign=0, exp=0, man=all ones
            .op(3'b000),
            .expect_enable(1'b1)
        );

        // Negative denormal
        check_decomposition(
            .a(64'h8000000000000001), // Negative denormal: sign=1, exp=0, man=1
            .b(64'h0000000000000000), // Zero
            .op(3'b000),
            .expect_enable(1'b1)
        );

        // ============================================
        // Scenario: enabled_with_zero_operand
        // Description: Test decomposition of zero operands
        // ============================================
        $display("Running enabled_with_zero_operand test...");

        // Positive zero
        check_decomposition(
            .a(64'h0000000000000000), // +0
            .b(64'h3FF0000000000000), // 1.0
            .op(3'b000),
            .expect_enable(1'b1)
        );

        // Negative zero
        check_decomposition(
            .a(64'h8000000000000000), // -0
            .b(64'h0000000000000000), // +0
            .op(3'b000),
            .expect_enable(1'b1)
        );

        // Both zero
        check_decomposition(
            .a(64'h0000000000000000), // +0
            .b(64'h0000000000000000), // +0
            .op(3'b000),
            .expect_enable(1'b1)
        );

        // Zero with different fpu_op
        check_decomposition(
            .a(64'h0000000000000000), // +0
            .b(64'h0000000000000000), // +0
            .op(3'b111),
            .expect_enable(1'b1)
        );

        // ============================================
        // Scenario: pipeline_disabled
        // Description: Verify that when enable is low, decomposition does not occur
        // ============================================
        $display("Running pipeline_disabled test...");

        // First, set known state with enable high
        check_decomposition(
            .a(64'h3FF0000000000000), // 1.0
            .b(64'h4000000000000000), // 2.0
            .op(3'b000),
            .expect_enable(1'b1)
        );

        // Now disable enable and change inputs
        // The internal registers should retain previous values
        @(negedge clk);
        enable <= 1'b0;
        opa <= 64'h4010000000000000; // 4.0
        opb <= 64'h4020000000000000; // 8.0
        fpu_op <= 3'b001;

        @(negedge clk);

        // Check that internal registers still hold the old values (from 1.0 and 2.0)
        if (dut.exponent_a !== 11'd1023) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] pipeline_disabled: exponent_a changed when enable=0. Got %h, expected 1023",
                   dut.exponent_a);
        end
        if (dut.exponent_b !== 11'd1024) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] pipeline_disabled: exponent_b changed when enable=0. Got %h, expected 1024",
                   dut.exponent_b);
        end
        if (dut.mantissa_a !== 52'h0) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] pipeline_disabled: mantissa_a changed when enable=0. Got %h, expected 0",
                   dut.mantissa_a);
        end
        if (dut.mantissa_b !== 52'h0) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] pipeline_disabled: mantissa_b changed when enable=0. Got %h, expected 0",
                   dut.mantissa_b);
        end

        // Re-enable and verify new values are loaded
        @(negedge clk);
        enable <= 1'b1;
        @(negedge clk);

        if (dut.exponent_a !== 11'd1025) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] pipeline_disabled: exponent_a not updated after re-enable. Got %h, expected 1025",
                   dut.exponent_a);
        end
        if (dut.exponent_b !== 11'd1026) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] pipeline_disabled: exponent_b not updated after re-enable. Got %h, expected 1026",
                   dut.exponent_b);
        end
        if (dut.mantissa_a !== 52'h0) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] pipeline_disabled: mantissa_a not updated after re-enable. Got %h, expected 0",
                   dut.mantissa_a);
        end
        if (dut.mantissa_b !== 52'h0) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] pipeline_disabled: mantissa_b not updated after re-enable. Got %h, expected 0",
                   dut.mantissa_b);
        end

        // ============================================
        // Additional corner case: Reset behavior
        // ============================================
        $display("Running reset behavior test...");

        // Apply reset while enabled
        @(negedge clk);
        rst <= 1'b1;
        enable <= 1'b1;
        opa <= 64'h3FF0000000000000;
        opb <= 64'h4000000000000000;

        @(negedge clk);

        // After reset, internal registers should be cleared
        if (dut.exponent_a !== 11'h0) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_a not cleared after reset. Got %h",
                   dut.exponent_a);
        end
        if (dut.exponent_b !== 11'h0) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_b not cleared after reset. Got %h",
                   dut.exponent_b);
        end
        if (dut.mantissa_a !== 52'h0) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_a not cleared after reset. Got %h",
                   dut.mantissa_a);
        end
        if (dut.mantissa_b !== 52'h0) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_b not cleared after reset. Got %h",
                   dut.mantissa_b);
        end

        // Release reset and verify decomposition resumes
        @(negedge clk);
        rst <= 1'b0;
        @(negedge clk);

        if (dut.exponent_a !== 11'd1023) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_a not updated after reset release. Got %h, expected 1023",
                   dut.exponent_a);
        end
        if (dut.exponent_b !== 11'd1024) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_b not updated after reset release. Got %h, expected 1024",
                   dut.exponent_b);
        end

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_OPERAND_DECOMPOSITION]");
        $finish;
    end

endmodule
