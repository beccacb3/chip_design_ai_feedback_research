module tb_REQ_MANTISSA_ALIGNMENT;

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

    // Pipeline depth: The DUT has multiple internal pipeline stages.
    // Based on the specification, the module uses registers for
    // exponent comparison, alignment, subtraction, and normalization.
    // We wait a conservative number of cycles for the result to propagate.
    localparam int PIPELINE_CYCLES = 5;

    // Helper function to pack IEEE 754 double precision
    function automatic logic [63:0] pack_fp64(
        input logic        sign_bit,
        input logic [10:0] exponent,
        input logic [51:0] mantissa
    );
        return {sign_bit, exponent, mantissa};
    endfunction

    // Task to apply stimulus and check results after pipeline delay
    task automatic check_alignment(
        input string       scenario,
        input logic [63:0] opa_val,
        input logic [63:0] opb_val,
        input logic [2:0]  fpu_op_val,
        input logic [55:0] expected_diff_2,
        input logic [10:0] expected_exponent_2,
        input logic        expected_sign
    );
        logic [55:0] captured_diff_2;
        logic [10:0] captured_exponent_2;
        logic        captured_sign;
        int          cycle;

        // Apply inputs at negedge to avoid races
        @(negedge clk);
        enable <= 1'b1;
        opa    <= opa_val;
        opb    <= opb_val;
        fpu_op <= fpu_op_val;

        // Wait for pipeline to process
        for (cycle = 0; cycle < PIPELINE_CYCLES; cycle++) begin
            @(posedge clk);
            @(negedge clk);
        end

        // Capture outputs
        captured_diff_2     = diff_2;
        captured_exponent_2 = exponent_2;
        captured_sign       = sign;

        // Disable after operation
        enable <= 1'b0;

        // Check results
        if (captured_diff_2 !== expected_diff_2) begin
            $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] Scenario '%s': diff_2 mismatch. Expected %h, got %h",
                   scenario, expected_diff_2, captured_diff_2);
        end
        if (captured_exponent_2 !== expected_exponent_2) begin
            $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] Scenario '%s': exponent_2 mismatch. Expected %h, got %h",
                   scenario, expected_exponent_2, captured_exponent_2);
        end
        if (captured_sign !== expected_sign) begin
            $fatal(1, "FAIL: [REQ_MANTISSA_ALIGNMENT] Scenario '%s': sign mismatch. Expected %b, got %b",
                   scenario, expected_sign, captured_sign);
        end
    endtask

    // Task to reset the DUT
    task automatic apply_reset;
        @(negedge clk);
        rst    <= 1'b1;
        enable <= 1'b0;
        opa    <= 64'h0;
        opb    <= 64'h0;
        fpu_op <= 3'b0;
        @(posedge clk);
        @(negedge clk);
        rst    <= 1'b0;
        @(posedge clk);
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

        apply_reset;

        // ============================================================
        // Scenario 1: both_normalized
        // Both operands are normalized numbers.
        // opa = 1.5 (3FF8_0000_0000_0000)
        // opb = 1.0 (3FF0_0000_0000_0000)
        // Expected: opa - opb = 0.5
        // ============================================================
        begin
            logic [63:0] opa_val, opb_val;
            logic [55:0] exp_diff_2;
            logic [10:0] exp_exponent_2;
            logic        exp_sign;

            // 1.5 = 0 01111111111 1000...0
            opa_val = pack_fp64(1'b0, 11'h3FF, 52'h8000000000000);
            // 1.0 = 0 01111111111 0000...0
            opb_val = pack_fp64(1'b0, 11'h3FF, 52'h0000000000000);

            // Expected result: 0.5 = 0 01111111110 0000...0
            // diff_2 format: {1'b0, 2'b00, implicit_bit, mantissa[51:0]}
            // For 0.5: implicit=1, mantissa=0 -> 56'h10000000000000
            exp_diff_2     = 56'h10000000000000;
            exp_exponent_2 = 11'h3FE;
            exp_sign       = 1'b0;

            check_alignment("both_normalized", opa_val, opb_val, 3'b000,
                            exp_diff_2, exp_exponent_2, exp_sign);
        end

        // ============================================================
        // Scenario 2: large_denormal
        // The operand with the larger exponent is denormalized.
        // opa = denormalized (exponent=0, mantissa non-zero)
        // opb = normalized small number
        // ============================================================
        begin
            logic [63:0] opa_val, opb_val;
            logic [55:0] exp_diff_2;
            logic [10:0] exp_exponent_2;
            logic        exp_sign;

            // opa: denormalized with value 2^-1022 * 0.5
            // exponent = 0, mantissa = 0x8000000000000 (0.5)
            opa_val = pack_fp64(1'b0, 11'h000, 52'h8000000000000);
            // opb: normalized 2^-1022 (min normal)
            // exponent = 1, mantissa = 0
            opb_val = pack_fp64(1'b0, 11'h001, 52'h0000000000000);

            // Expected: opa - opb = -0.5 * 2^-1022
            // Result is denormal: exponent = 0, implicit=0, mantissa=0.5
            // diff_2 = {1'b0, 2'b00, 1'b0, 52'h8000000000000} = 56'h08000000000000
            exp_diff_2     = 56'h08000000000000;
            exp_exponent_2 = 11'h000;
            exp_sign       = 1'b1;

            check_alignment("large_denormal", opa_val, opb_val, 3'b000,
                            exp_diff_2, exp_exponent_2, exp_sign);
        end

        // ============================================================
        // Scenario 3: small_denormal
        // The operand with the smaller exponent is denormalized.
        // opa = normalized large number
        // opb = denormalized small number
        // ============================================================
        begin
            logic [63:0] opa_val, opb_val;
            logic [55:0] exp_diff_2;
            logic [10:0] exp_exponent_2;
            logic        exp_sign;

            // opa: normalized 2.0 (4000_0000_0000_0000)
            opa_val = pack_fp64(1'b0, 11'h400, 52'h0000000000000);
            // opb: denormalized 2^-1022 * 0.5
            opb_val = pack_fp64(1'b0, 11'h000, 52'h8000000000000);

            // Expected: 2.0 - tiny = approx 2.0
            // diff_2 = {1'b0, 2'b00, 1'b1, 52'h0} = 56'h10000000000000
            // exponent = 0x400
            exp_diff_2     = 56'h10000000000000;
            exp_exponent_2 = 11'h400;
            exp_sign       = 1'b0;

            check_alignment("small_denormal", opa_val, opb_val, 3'b000,
                            exp_diff_2, exp_exponent_2, exp_sign);
        end

        // ============================================================
        // Scenario 4: shift_makes_subtrahend_zero
        // The subtrahend is shifted right so much that it becomes zero,
        // but the smaller operand is nonzero. The special fraction enable
        // condition should substitute a value of 1.
        // ============================================================
        begin
            logic [63:0] opa_val, opb_val;
            logic [55:0] exp_diff_2;
            logic [10:0] exp_exponent_2;
            logic        exp_sign;

            // opa: large normalized number (exponent = 0x43F, value = 2^64)
            // opb: small normalized number (exponent = 0x3FF, value = 1.0)
            // Exponent difference = 0x43F - 0x3FF = 64
            // subtrahend = {1'b0, 2'b00, 1'b1, 52'h0} = 56'h10000000000000
            // Shift right by 64 -> becomes 0
            // Special condition: substitute 1
            // diff = minuend - 1 = 56'h10000000000000 - 1 = 56'h0FFFFFFFFFFFFF
            // Normalize: shift left 1 -> 56'h1FFFFFFFFFFFFE, exponent = 0x43E
            opa_val = pack_fp64(1'b0, 11'h43F, 52'h0000000000000);
            opb_val = pack_fp64(1'b0, 11'h3FF, 52'h0000000000000);
            exp_diff_2     = 56'h1FFFFFFFFFFFFE;
            exp_exponent_2 = 11'h43E;
            exp_sign       = 1'b0;

            check_alignment("shift_makes_subtrahend_zero", opa_val, opb_val, 3'b000,
                            exp_diff_2, exp_exponent_2, exp_sign);
        end

        // ============================================================
        // Scenario 5: shift_does_not_zero_subtrahend
        // The subtrahend is shifted right but does not become zero.
        // ============================================================
        begin
            logic [63:0] opa_val, opb_val;
            logic [55:0] exp_diff_2;
            logic [10:0] exp_exponent_2;
            logic        exp_sign;

            // opa = 2.0 (exponent = 0x400)
            // opb = 1.5 (exponent = 0x3FF, mantissa = 0x800...)
            // Exponent diff = 1.
            // minuend = 56'h10000000000000
            // subtrahend = {1'b0, 2'b00, 1'b1, 52'h8000000000000} = 56'h18000000000000
            // Shift right by 1: 56'h0C000000000000
            // diff = 56'h10000000000000 - 56'h0C000000000000 = 56'h04000000000000
            // Normalize: shift left 2 -> 56'h10000000000000, exponent = 0x3FE
            opa_val = pack_fp64(1'b0, 11'h400, 52'h0000000000000);
            opb_val = pack_fp64(1'b0, 11'h3FF, 52'h8000000000000);
            exp_diff_2     = 56'h10000000000000;
            exp_exponent_2 = 11'h3FE;
            exp_sign       = 1'b0;

            check_alignment("shift_does_not_zero_subtrahend", opa_val, opb_val, 3'b000,
                            exp_diff_2, exp_exponent_2, exp_sign);
        end

        // All tests passed
        $display("PASS: [REQ_MANTISSA_ALIGNMENT]");
        $finish;
    end

endmodule
