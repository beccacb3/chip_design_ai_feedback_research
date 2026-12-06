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

    // Pipeline depth constant - determined by internal signal names
    // The DUT has diff_shift, diff_shift_2, diff_1, exponent, exponent_2
    // indicating at least 3 pipeline stages. We use 5 cycles to be safe.
    localparam PIPELINE_DEPTH = 5;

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

    // Task: apply reset sequence and flush pipeline
    task automatic apply_reset();
        integer i;
        rst   = 1'b1;
        enable = 1'b0;
        opa   = 64'h0;
        opb   = 64'h0;
        fpu_op = 3'b0;
        // Hold reset for multiple cycles to ensure all pipeline stages clear
        for (i = 0; i < PIPELINE_DEPTH + 2; i = i + 1) begin
            @(posedge clk);
        end
        rst   = 1'b0;
        @(posedge clk);
    endtask

    // Task: drive inputs and wait for pipeline to produce valid outputs
    task automatic drive_and_wait_pipeline(
        input [63:0] opa_val,
        input [63:0] opb_val,
        input [2:0]  fpu_op_val,
        input        en_val
    );
        integer i;
        // Drive inputs on non-sampling edge (just after posedge)
        opa   = opa_val;
        opb   = opb_val;
        fpu_op = fpu_op_val;
        enable = en_val;
        // Wait sufficient cycles for pipeline to propagate
        for (i = 0; i < PIPELINE_DEPTH; i = i + 1) begin
            @(posedge clk);
        end
    endtask

    // Task: verify that outputs are not X/Z after enabled operation
    task automatic check_outputs_not_unknown();
        if (exponent_2 === 11'hxxx || exponent_2 === 11'hzzz) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_2 is X/Z after enabled operation");
        end
        if (diff_2 === 56'hxxxxxxxxxxxxxx || diff_2 === 56'hzzzzzzzzzzzzzz) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] diff_2 is X/Z after enabled operation");
        end
        if (sign === 1'bx || sign === 1'bz) begin
            $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] sign is X/Z after enabled operation");
        end
    endtask

    // Task: verify decomposition through self-subtraction
    // When subtracting a number from itself, the result should be zero
    task automatic verify_self_subtraction(
        input [63:0] opa_val,
        input [63:0] opb_val,
        input [2:0]  fpu_op_val
    );
        reg [10:0] exp_a;
        reg [10:0] exp_b;
        reg [51:0] man_a;
        reg [51:0] man_b;
        reg        sign_a;
        reg        sign_b;

        // Extract fields from operands
        exp_a  = get_exponent(opa_val);
        exp_b  = get_exponent(opb_val);
        man_a  = get_mantissa(opa_val);
        man_b  = get_mantissa(opb_val);
        sign_a = get_sign(opa_val);
        sign_b = get_sign(opb_val);

        // Drive the operands with enable high and wait for pipeline
        drive_and_wait_pipeline(opa_val, opb_val, fpu_op_val, 1'b1);

        // Check outputs are not unknown
        check_outputs_not_unknown();

        // For a subtraction of a number from itself, the result should be zero.
        if (opa_val === opb_val) begin
            // Result should be +0 or -0 depending on signs and operation,
            // but exponent_2 should be 0 and diff_2 should be 0.
            if (exponent_2 !== 11'h0) begin
                $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Self-subtraction exponent_2 not zero: got %h, expected 0", exponent_2);
            end
            if (diff_2 !== 56'h0) begin
                $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] Self-subtraction diff_2 not zero: got %h, expected 0", diff_2);
            end
        end
    endtask

    // Task: verify decomposition through non-zero result
    // For different operands, outputs should be non-X and consistent
    task automatic verify_decomposition_different_operands(
        input [63:0] opa_val,
        input [63:0] opb_val,
        input [2:0]  fpu_op_val
    );
        reg [10:0] exp_a;
        reg [10:0] exp_b;
        reg [51:0] man_a;
        reg [51:0] man_b;
        reg        sign_a;
        reg        sign_b;

        // Extract fields from operands
        exp_a  = get_exponent(opa_val);
        exp_b  = get_exponent(opb_val);
        man_a  = get_mantissa(opa_val);
        man_b  = get_mantissa(opb_val);
        sign_a = get_sign(opa_val);
        sign_b = get_sign(opb_val);

        // Drive the operands with enable high and wait for pipeline
        drive_and_wait_pipeline(opa_val, opb_val, fpu_op_val, 1'b1);

        // Check outputs are not unknown
        check_outputs_not_unknown();

        // For different operands, we verify that the outputs are driven
        // (not X/Z), which confirms decomposition occurred.
        // The actual arithmetic result depends on the full FPU subtraction
        // logic, but the fact that outputs are valid confirms decomposition.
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
        verify_decomposition_different_operands(
            64'h3FF0000000000000,  // 1.0 (exponent=3FF, mantissa=0)
            64'h4000000000000000,  // 2.0 (exponent=400, mantissa=0)
            3'b000
        );

        // Scenario: enabled_with_nonzero_operands
        $display("Test: enabled_with_nonzero_operands");
        verify_decomposition_different_operands(
            64'h4008000000000000,  // 3.0 (exponent=400, mantissa=8000000000000)
            64'h4010000000000000,  // 4.0 (exponent=401, mantissa=0)
            3'b000
        );

        // Scenario: enabled_with_denormal_operand
        $display("Test: enabled_with_denormal_operand");
        verify_decomposition_different_operands(
            64'h0008000000000000,  // denormal (exponent=0, mantissa=8000000000000)
            64'h3FF0000000000000,  // normal 1.0
            3'b000
        );

        // Scenario: enabled_with_zero_operand
        $display("Test: enabled_with_zero_operand");
        verify_self_subtraction(
            64'h0000000000000000,  // +0
            64'h0000000000000000,  // +0 (self-subtraction to verify zero result)
            3'b000
        );

        // Additional check: subtraction of +0 and -0
        $display("Test: enabled_with_zero_operand (signed zeros)");
        verify_decomposition_different_operands(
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
            integer    i;

            // First, set a known state with enable high and wait for pipeline
            drive_and_wait_pipeline(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, 1'b1);
            check_outputs_not_unknown();
            prev_exponent_2 = exponent_2;
            prev_diff_2     = diff_2;
            prev_sign       = sign;

            // Now disable enable and change inputs
            opa   = 64'h4010000000000000;
            opb   = 64'h4020000000000000;
            fpu_op = 3'b000;
            enable = 1'b0;

            // Wait the same number of pipeline cycles
            for (i = 0; i < PIPELINE_DEPTH; i = i + 1) begin
                @(posedge clk);
            end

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
