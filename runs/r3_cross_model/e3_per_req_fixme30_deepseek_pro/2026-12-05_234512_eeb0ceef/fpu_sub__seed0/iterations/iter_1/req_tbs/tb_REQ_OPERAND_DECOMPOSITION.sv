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

    // Helper functions to extract IEEE 754 double fields
    function automatic [10:0] get_exponent(input [63:0] val);
        return val[62:52];
    endfunction

    function automatic [51:0] get_mantissa(input [63:0] val);
        return val[51:0];
    endfunction

    function automatic get_sign(input [63:0] val);
        return val[63];
    endfunction

    // Task: apply reset sequence
    task automatic apply_reset();
        rst   = 1'b1;
        enable = 1'b0;
        opa   = 64'h0;
        opb   = 64'h0;
        fpu_op = 3'b0;
        @(posedge clk);
        rst   = 1'b0;
        @(posedge clk);
    endtask

    // Task: drive inputs and wait one cycle for DUT to sample
    task automatic drive_and_wait(
        input [63:0] opa_val,
        input [63:0] opb_val,
        input [2:0]  fpu_op_val,
        input        en_val
    );
        opa   = opa_val;
        opb   = opb_val;
        fpu_op = fpu_op_val;
        enable = en_val;
        @(posedge clk);
    endtask

    // Task: verify that outputs reflect correct decomposition of operands
    // We check that the DUT produces outputs consistent with the operands
    // having been decomposed. Since internal signals are not accessible,
    // we verify decomposition indirectly by checking that the output
    // exponent_2 and diff_2 are consistent with the operands' fields.
    // For a subtraction of identical numbers, the result should be zero
    // with appropriate sign and exponent.
    task automatic verify_decomposition_through_subtraction(
        input [63:0] opa_val,
        input [63:0] opb_val,
        input [2:0]  fpu_op_val
    );
        reg [10:0] exp_a, exp_b;
        reg [51:0] man_a, man_b;
        reg        sign_a, sign_b;
        reg [10:0] expected_exponent;
        reg [55:0] expected_diff;
        reg        expected_sign;

        // Extract fields from operands
        exp_a  = get_exponent(opa_val);
        exp_b  = get_exponent(opb_val);
        man_a  = get_mantissa(opa_val);
        man_b  = get_mantissa(opb_val);
        sign_a = get_sign(opa_val);
        sign_b = get_sign(opb_val);

        // Drive the operands with enable high
        drive_and_wait(opa_val, opb_val, fpu_op_val, 1'b1);

        // After one cycle, the DUT should have decomposed the operands
        // and produced outputs. We verify that the outputs are not
        // stuck at X or Z, indicating that decomposition occurred.
        if (exponent_2 === 11'hxxx || exponent_2 === 11'hzzz) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_2 is X/Z after enabled operation");
        end
        if (diff_2 === 56'hxxxxxxxxxxxxxx || diff_2 === 56'hzzzzzzzzzzzzzz) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] diff_2 is X/Z after enabled operation");
        end
        if (sign === 1'bx || sign === 1'bz) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] sign is X/Z after enabled operation");
        end

        // For a subtraction of a number from itself, the result should be zero.
        // This confirms that both operands were correctly decomposed and compared.
        if (opa_val === opb_val) begin
            // Result should be +0 or -0 depending on rounding mode and signs,
            // but exponent_2 should be 0 and diff_2 should be 0.
            if (exponent_2 !== 11'h0) begin
                $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Self-subtraction exponent_2 not zero: got %h", exponent_2);
            end
            if (diff_2 !== 56'h0) begin
                $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Self-subtraction diff_2 not zero: got %h", diff_2);
            end
        end
    endtask

    // Test scenarios
    initial begin
        // Initialize clock
        clk = 0;

        // Apply reset
        apply_reset();

        // Scenario: enabled_operation
        // Enable is asserted, reset deasserted. Provide two normal numbers.
        $display("Test: enabled_operation");
        verify_decomposition_through_subtraction(
            64'h3FF0000000000000,  // 1.0 (exponent=3FF, mantissa=0)
            64'h4000000000000000,  // 2.0 (exponent=400, mantissa=0)
            3'b000
        );

        // Scenario: enabled_with_nonzero_operands
        $display("Test: enabled_with_nonzero_operands");
        verify_decomposition_through_subtraction(
            64'h4008000000000000,  // 3.0 (exponent=400, mantissa=8000000000000)
            64'h4010000000000000,  // 4.0 (exponent=401, mantissa=0)
            3'b000
        );

        // Scenario: enabled_with_denormal_operand
        $display("Test: enabled_with_denormal_operand");
        verify_decomposition_through_subtraction(
            64'h0008000000000000,  // denormal (exponent=0, mantissa=8000000000000)
            64'h3FF0000000000000,  // normal 1.0
            3'b000
        );

        // Scenario: enabled_with_zero_operand
        $display("Test: enabled_with_zero_operand");
        verify_decomposition_through_subtraction(
            64'h0000000000000000,  // +0
            64'h8000000000000000,  // -0 (sign=1, exponent=0, mantissa=0)
            3'b000
        );

        // Scenario: pipeline_disabled
        // When enable is low, the outputs should not update with new inputs.
        $display("Test: pipeline_disabled");
        begin
            reg [10:0] prev_exponent_2;
            reg [55:0] prev_diff_2;
            reg        prev_sign;

            // First, set a known state with enable high
            drive_and_wait(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, 1'b1);
            prev_exponent_2 = exponent_2;
            prev_diff_2     = diff_2;
            prev_sign       = sign;

            // Now disable enable and change inputs
            drive_and_wait(64'h4010000000000000, 64'h4020000000000000, 3'b000, 1'b0);

            // Outputs should remain unchanged from previous cycle
            if (exponent_2 !== prev_exponent_2) begin
                $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] pipeline_disabled: exponent_2 changed when enable low. Expected %h, got %h",
                       prev_exponent_2, exponent_2);
            end
            if (diff_2 !== prev_diff_2) begin
                $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] pipeline_disabled: diff_2 changed when enable low. Expected %h, got %h",
                       prev_diff_2, diff_2);
            end
            if (sign !== prev_sign) begin
                $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] pipeline_disabled: sign changed when enable low. Expected %b, got %b",
                       prev_sign, sign);
            end
        end

        // All checks passed
        $display("PASS: [REQ_OPERAND_DECOMPOSITION]");
        $finish;
    end

endmodule
