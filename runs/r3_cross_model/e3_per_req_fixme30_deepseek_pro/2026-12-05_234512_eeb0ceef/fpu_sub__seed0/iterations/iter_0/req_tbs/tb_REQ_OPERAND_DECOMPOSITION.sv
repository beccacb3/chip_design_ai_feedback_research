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

    // Helper function to extract fields from a 64-bit IEEE 754 double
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
    // We drive inputs, wait one cycle, then check internal signals via hierarchical access.
    // Since internal signals are not directly accessible in a standard testbench without
    // modifying the DUT, we rely on the specification's description of the decomposition
    // and verify that the DUT behaves correctly for subsequent operations.
    // However, the requirement is to verify decomposition into exponent_a, exponent_b,
    // mantissa_a, mantissa_b. To do this without modifying the DUT, we use hierarchical
    // references to the internal registers. This is allowed in Icarus Verilog with -g2012
    // if the signals are not optimized away. We assume they are accessible.
    // If hierarchical access is not possible, we would need to infer decomposition
    // from outputs, but the spec explicitly asks to check these internal signals.
    // We will use hierarchical paths: dut.exponent_a, dut.exponent_b, etc.
    // Note: The internal signal names are given in the specification.

    task automatic check_decomposition(
        input [63:0] opa_val,
        input [63:0] opb_val,
        input [2:0]  fpu_op_val,
        input        expect_enabled
    );
        reg [10:0] expected_exponent_a;
        reg [10:0] expected_exponent_b;
        reg [51:0] expected_mantissa_a;
        reg [51:0] expected_mantissa_b;
        reg        expected_sign_a;
        reg        expected_sign_b;
        reg [10:0] actual_exponent_a;
        reg [10:0] actual_exponent_b;
        reg [51:0] actual_mantissa_a;
        reg [51:0] actual_mantissa_b;
        reg        actual_sign_a;
        reg        actual_sign_b;

        // Set inputs
        opa = opa_val;
        opb = opb_val;
        fpu_op = fpu_op_val;
        enable = 1'b1;
        @(negedge clk); // Apply before posedge
        @(posedge clk); // Sample after posedge where DUT updates
        // After posedge, internal registers should be updated if enable was high and rst low.
        // We check at the end of the cycle.

        // Expected values
        expected_exponent_a = get_exponent(opa_val);
        expected_exponent_b = get_exponent(opb_val);
        expected_mantissa_a = get_mantissa(opa_val);
        expected_mantissa_b = get_mantissa(opb_val);

        // Read actual values via hierarchical paths
        // Note: The specification says "stored in exponent_a and exponent_b" etc.
        // We assume these are register names inside the DUT.
        actual_exponent_a = dut.exponent_a;
        actual_exponent_b = dut.exponent_b;
        actual_mantissa_a = dut.mantissa_a;
        actual_mantissa_b = dut.mantissa_b;

        if (expect_enabled) begin
            if (actual_exponent_a !== expected_exponent_a) begin
                $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_a mismatch: expected %h, got %h",
                       expected_exponent_a, actual_exponent_a);
            end
            if (actual_exponent_b !== expected_exponent_b) begin
                $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_b mismatch: expected %h, got %h",
                       expected_exponent_b, actual_exponent_b);
            end
            if (actual_mantissa_a !== expected_mantissa_a) begin
                $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_a mismatch: expected %h, got %h",
                       expected_mantissa_a, actual_mantissa_a);
            end
            if (actual_mantissa_b !== expected_mantissa_b) begin
                $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_b mismatch: expected %h, got %h",
                       expected_mantissa_b, actual_mantissa_b);
            end
        end else begin
            // When not enabled, the registers should retain previous values or be cleared?
            // The spec says "When enabled, the module decomposes...". It doesn't specify
            // behavior when not enabled. We assume they hold their state or are not updated.
            // For pipeline_disabled scenario, we check that they do NOT update.
            // We can check by setting different inputs and seeing if they remain unchanged.
            // We'll handle that in the specific test.
        end
    endtask

    // Task to apply reset and check that internal registers are cleared
    task automatic check_reset();
        reg [10:0] actual_exponent_a;
        reg [10:0] actual_exponent_b;
        reg [51:0] actual_mantissa_a;
        reg [51:0] actual_mantissa_b;

        rst = 1'b1;
        enable = 1'b0;
        opa = 64'h0;
        opb = 64'h0;
        fpu_op = 3'b0;
        @(posedge clk);
        // After reset, internal registers should be cleared (0)
        actual_exponent_a = dut.exponent_a;
        actual_exponent_b = dut.exponent_b;
        actual_mantissa_a = dut.mantissa_a;
        actual_mantissa_b = dut.mantissa_b;

        if (actual_exponent_a !== 11'h0) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_a not cleared after reset: got %h", actual_exponent_a);
        end
        if (actual_exponent_b !== 11'h0) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_b not cleared after reset: got %h", actual_exponent_b);
        end
        if (actual_mantissa_a !== 52'h0) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_a not cleared after reset: got %h", actual_mantissa_a);
        end
        if (actual_mantissa_b !== 52'h0) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_b not cleared after reset: got %h", actual_mantissa_b);
        end
        rst = 1'b0;
        @(posedge clk);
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

        // Apply reset and check clearing
        check_reset();

        // Scenario: enabled_operation
        // Enable is asserted, reset deasserted. Provide two normal numbers.
        $display("Test: enabled_operation");
        opa = 64'h3FF0000000000000; // 1.0 (exponent=3FF, mantissa=0)
        opb = 64'h4000000000000000; // 2.0 (exponent=400, mantissa=0)
        fpu_op = 3'b000;
        check_decomposition(opa, opb, fpu_op, 1'b1);

        // Scenario: enabled_with_nonzero_operands
        $display("Test: enabled_with_nonzero_operands");
        opa = 64'h4008000000000000; // 3.0 (exponent=400, mantissa=8000000000000)
        opb = 64'h4010000000000000; // 4.0 (exponent=401, mantissa=0)
        check_decomposition(opa, opb, fpu_op, 1'b1);

        // Scenario: enabled_with_denormal_operand
        $display("Test: enabled_with_denormal_operand");
        // Denormal number: exponent=0, mantissa non-zero
        opa = 64'h0008000000000000; // denormal (exponent=0, mantissa=8000000000000)
        opb = 64'h3FF0000000000000; // normal 1.0
        check_decomposition(opa, opb, fpu_op, 1'b1);

        // Scenario: enabled_with_zero_operand
        $display("Test: enabled_with_zero_operand");
        opa = 64'h0000000000000000; // +0
        opb = 64'h8000000000000000; // -0 (sign=1, exponent=0, mantissa=0)
        check_decomposition(opa, opb, fpu_op, 1'b1);

        // Scenario: pipeline_disabled
        // When enable is low, the decomposition should not update.
        $display("Test: pipeline_disabled");
        // First, set a known state with enable high
        opa = 64'h3FF0000000000000; // 1.0
        opb = 64'h4000000000000000; // 2.0
        enable = 1'b1;
        @(negedge clk);
        @(posedge clk);
        // Now disable enable and change inputs
        enable = 1'b0;
        opa = 64'h4010000000000000; // 4.0
        opb = 64'h4020000000000000; // 8.0
        @(negedge clk);
        @(posedge clk);
        // Check that internal registers still hold the previous values (1.0 and 2.0)
        if (dut.exponent_a !== 11'h3FF) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] pipeline_disabled: exponent_a changed when enable low. Expected 3FF, got %h", dut.exponent_a);
        end
        if (dut.exponent_b !== 11'h400) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] pipeline_disabled: exponent_b changed when enable low. Expected 400, got %h", dut.exponent_b);
        end
        if (dut.mantissa_a !== 52'h0) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] pipeline_disabled: mantissa_a changed when enable low. Expected 0, got %h", dut.mantissa_a);
        end
        if (dut.mantissa_b !== 52'h0) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] pipeline_disabled: mantissa_b changed when enable low. Expected 0, got %h", dut.mantissa_b);
        end

        // All checks passed
        $display("PASS: [REQ_OPERAND_DECOMPOSITION]");
        $finish;
    end

endmodule
