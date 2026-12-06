module tb_REQ_FINAL_RESULT_COMPOSITION;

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

    // Pipeline depth: the DUT takes multiple cycles to produce a result.
    // We wait a conservative number of cycles after enable is deasserted
    // to ensure the result has propagated through the pipeline.
    localparam integer PIPELINE_WAIT_CYCLES = 8;

    // Task to apply reset
    task apply_reset;
        begin
            rst <= 1;
            enable <= 0;
            opa <= 64'd0;
            opb <= 64'd0;
            fpu_op <= 3'd0;
            @(posedge clk);
            @(posedge clk);
            rst <= 0;
            @(posedge clk);
        end
    endtask

    // Task to run a single operation and check results
    // Arguments: a, b, op, exp_sign, exp_diff_2, exp_exponent_2
    task run_test;
        input [63:0] a;
        input [63:0] b;
        input [2:0]  op;
        input        exp_sign;
        input [55:0] exp_diff_2;
        input [10:0] exp_exponent_2;
        integer i;
        begin
            // Drive inputs
            opa <= a;
            opb <= b;
            fpu_op <= op;
            enable <= 1;
            @(posedge clk);
            enable <= 0;

            // Wait for pipeline to produce result
            for (i = 0; i < PIPELINE_WAIT_CYCLES; i = i + 1) begin
                @(posedge clk);
            end

            // Check sign
            if (sign !== exp_sign) begin
                $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] Sign mismatch. Expected %b, got %b", exp_sign, sign);
            end

            // Check diff_2
            if (diff_2 !== exp_diff_2) begin
                $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] diff_2 mismatch. Expected %h, got %h", exp_diff_2, diff_2);
            end

            // Check exponent_2
            if (exponent_2 !== exp_exponent_2) begin
                $fatal(1, "FAIL: [REQ_FINAL_RESULT_COMPOSITION] exponent_2 mismatch. Expected %h, got %h", exp_exponent_2, exponent_2);
            end
        end
    endtask

    // =========================================================================
    // Test scenarios
    // =========================================================================
    initial begin
        clk = 0;
        apply_reset();

        // ---------------------------------------------------------------
        // Scenario 1: normal_output
        // Two normalized numbers, result is normalized.
        // opa = 1.5 (3ff8_0000_0000_0000), opb = 1.0 (3ff0_0000_0000_0000)
        // 1.5 - 1.0 = 0.5 = 3FE0_0000_0000_0000
        // Mantissa of 0.5 is 1.0 * 2^-1, exponent = 3FE, mantissa = all zeros (implicit 1)
        // diff_2 should be {1'b0, 1'b1, 51'b0} = 56'h800000000000000
        // exponent_2 = 11'h3FE
        // ---------------------------------------------------------------
        run_test(
            64'h3FF8000000000000, // a = 1.5
            64'h3FF0000000000000, // b = 1.0
            3'b000,               // op
            1'b0,                 // exp_sign
            56'h800000000000000,  // exp_diff_2
            11'h3FE               // exp_exponent_2
        );

        // ---------------------------------------------------------------
        // Scenario 2: normalized_input_denormal_output
        // Result is too small to be represented as normalized, becomes denormal.
        // Smallest normalized double: 0010_0000_0000_0000 (2^-1022)
        // opa = 1.0 * 2^-1022 = 0x0010000000000000
        // opb = 0.75 * 2^-1022 = 0x000C000000000000
        // Result: 0.25 * 2^-1022 = 0x0004000000000000
        // Expected: sign=0, exponent_2=0 (denormal)
        // diff_2 = {1'b0, denormalized mantissa} = 56'h400000000000000
        // ---------------------------------------------------------------
        run_test(
            64'h0010000000000000, // a = 1.0 * 2^-1022
            64'h000C000000000000, // b = 0.75 * 2^-1022
            3'b000,
            1'b0,
            56'h400000000000000,  // exp_diff_2
            11'h000               // exp_exponent_2
        );

        // ---------------------------------------------------------------
        // Scenario 3: shift_equals_55_output
        // When shift amount equals 55, exponent_2 is set to zero.
        // Test with opa == opb, diff = 0, normalization shift = 55.
        // Expected: sign=0, diff_2 = 0, exponent_2 = 0.
        // ---------------------------------------------------------------
        run_test(
            64'h3FF0000000000000, // a = 1.0
            64'h3FF0000000000000, // b = 1.0
            3'b000,
            1'b0,
            56'h000000000000000,  // exp_diff_2
            11'h000               // exp_exponent_2
        );

        // ---------------------------------------------------------------
        // Scenario 4: shift_not_55_output
        // Normal case where shift amount is not 55, exponent_2 takes adjusted value.
        // opa = 2.0 (4000000000000000), opb = 1.0 (3FF0000000000000)
        // Result = 1.0 (3FF0000000000000)
        // Expected: sign=0, exponent_2 = 3FF, diff_2 = 56'h800000000000000
        // ---------------------------------------------------------------
        run_test(
            64'h4000000000000000, // a = 2.0
            64'h3FF0000000000000, // b = 1.0
            3'b000,
            1'b0,
            56'h800000000000000,  // exp_diff_2
            11'h3FF               // exp_exponent_2
        );

        // Additional edge: negative result
        // opa = 1.0, opb = 2.0 => -1.0
        // Expected: sign=1, exponent_2 = 3FF, diff_2 = 56'h800000000000000
        run_test(
            64'h3FF0000000000000, // a = 1.0
            64'h4000000000000000, // b = 2.0
            3'b000,
            1'b1,
            56'h800000000000000,  // exp_diff_2
            11'h3FF               // exp_exponent_2
        );

        // Test with denormal inputs
        // opa = denormal (0x0008000000000000), opb = 0.0
        // Result = denormal value
        // Expected: sign=0, exponent_2=0, diff_2 = 56'h800000000000000
        run_test(
            64'h0008000000000000, // a = denormal
            64'h0000000000000000, // b = 0.0
            3'b000,
            1'b0,
            56'h800000000000000,  // exp_diff_2
            11'h000               // exp_exponent_2
        );

        // Test subtraction resulting in zero
        // opa = opb = 0.0
        run_test(
            64'h0000000000000000, // a = 0.0
            64'h0000000000000000, // b = 0.0
            3'b000,
            1'b0,
            56'h000000000000000,  // exp_diff_2
            11'h000               // exp_exponent_2
        );

        $display("PASS: [REQ_FINAL_RESULT_COMPOSITION]");
        $finish;
    end

endmodule
