module tb_REQ_DENORMAL_DETECTION;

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

    // Clock generation: 10 time units period
    always #5 clk = ~clk;

    // Helper function to build a 64-bit IEEE 754 double from components
    function [63:0] make_double(input logic s, input logic [10:0] e, input logic [51:0] m);
        make_double = {s, e, m};
    endfunction

    // Task to apply a single subtraction operation and wait for result.
    // Keeps enable asserted for the full pipeline duration.
    task automatic run_subtraction(
        input [63:0] a,
        input [63:0] b,
        input [2:0]  op
    );
        begin
            // Set operands and operation code
            opa    = a;
            opb    = b;
            fpu_op = op;

            // Assert enable and hold for enough cycles for the pipeline to complete.
            // The DUT is sequential; we keep enable high for 4 cycles to be safe.
            enable = 1'b1;
            repeat(4) @(posedge clk);
            enable = 1'b0;

            // Wait one additional cycle for output to settle after enable deassertion
            @(posedge clk);
        end
    endtask

    // Test scenario: small_operand_denormal
    // When the operand with smaller exponent is denormal (exponent=0, mantissa!=0)
    // and the larger is normalized, the module should set large_norm_small_denorm flag.
    // We infer correct handling by checking that the subtraction result is non-zero
    // and has a normalized exponent.
    task automatic test_small_operand_denormal();
        reg [63:0] a, b;
        begin
            $display("Running test_small_operand_denormal...");
            // a = 1.0 (normalized: exponent=1023, mantissa=0)
            // b = smallest denormal positive (exponent=0, mantissa=1)
            a = make_double(1'b0, 11'd1023, 52'd0);
            b = make_double(1'b0, 11'd0,    52'd1);

            run_subtraction(a, b, 3'b000);

            // Result should be 1.0 - denormal_min, which is slightly less than 1.0.
            // The exponent should be normalized (non-zero) and diff_2 should be non-zero.
            if (exponent_2 == 11'd0 && diff_2 == 56'd0) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_denormal: result is zero, denormal operand may have been treated as zero.");
            end
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_denormal: sign is incorrect, expected 0.");
            end
            $display("  small_operand_denormal passed.");
        end
    endtask

    // Test scenario: large_operand_denormal
    // When the operand with larger exponent is denormal (exponent=0, mantissa!=0)
    // and the smaller is zero, the result should be the denormal value itself.
    task automatic test_large_operand_denormal();
        reg [63:0] a, b;
        begin
            $display("Running test_large_operand_denormal...");
            // a = denormal value (exponent=0, mantissa=0x80000_00000000)
            // b = zero (exponent=0, mantissa=0)
            a = make_double(1'b0, 11'd0, 52'h80000_00000000);
            b = make_double(1'b0, 11'd0, 52'd0);

            run_subtraction(a, b, 3'b000);

            // Result should be a - 0 = a, so exponent_2 should be 0 (denormal result)
            // and diff_2 should be non-zero.
            if (exponent_2 != 11'd0) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_operand_denormal: exponent_2 is not zero for denormal result.");
            end
            if (diff_2 == 56'd0) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_operand_denormal: diff_2 is zero, expected non-zero denormal.");
            end
            $display("  large_operand_denormal passed.");
        end
    endtask

    // Test scenario: large_norm_small_denorm_case
    // Explicitly test the case where larger exponent is normalized and smaller is denormal.
    task automatic test_large_norm_small_denorm_case();
        reg [63:0] a, b;
        begin
            $display("Running test_large_norm_small_denorm_case...");
            // a = 2.0 (normalized: exponent=1024, mantissa=0)
            // b = denormal (exponent=0, mantissa=0x40000_00000000)
            a = make_double(1'b0, 11'd1024, 52'd0);
            b = make_double(1'b0, 11'd0,    52'h40000_00000000);

            run_subtraction(a, b, 3'b000);

            // Result should be 2.0 - small_denormal, which is slightly less than 2.0.
            // The exponent should remain normalized (non-zero) and diff_2 non-zero.
            if (diff_2 == 56'd0) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_norm_small_denorm_case: diff_2 is zero.");
            end
            if (exponent_2 == 11'd0) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_norm_small_denorm_case: exponent_2 is zero, expected normalized result.");
            end
            $display("  large_norm_small_denorm_case passed.");
        end
    endtask

    // Test scenario: small_operand_nonzero_by_exponent
    // Small operand has exponent > 0, so it is nonzero.
    task automatic test_small_operand_nonzero_by_exponent();
        reg [63:0] a, b;
        begin
            $display("Running test_small_operand_nonzero_by_exponent...");
            // a = 10.0 (exponent=1026)
            // b = 1.0  (exponent=1023) -> smaller exponent, but >0, so nonzero
            a = make_double(1'b0, 11'd1026, 52'd0);
            b = make_double(1'b0, 11'd1023, 52'd0);

            run_subtraction(a, b, 3'b000);

            // Result should be 9.0, non-zero with normalized exponent.
            if (diff_2 == 56'd0) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_nonzero_by_exponent: diff_2 is zero.");
            end
            if (exponent_2 == 11'd0) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_nonzero_by_exponent: exponent_2 is zero, unexpected denormal result.");
            end
            $display("  small_operand_nonzero_by_exponent passed.");
        end
    endtask

    // Test scenario: small_operand_nonzero_by_mantissa
    // Small operand has exponent = 0 but mantissa != 0, so it is nonzero (denormal).
    task automatic test_small_operand_nonzero_by_mantissa();
        reg [63:0] a, b;
        begin
            $display("Running test_small_operand_nonzero_by_mantissa...");
            // a = 1.0 (normalized)
            // b = denormal with exponent=0, mantissa=0x10_0000000000 (nonzero)
            a = make_double(1'b0, 11'd1023, 52'd0);
            b = make_double(1'b0, 11'd0,    52'h10_0000000000);

            run_subtraction(a, b, 3'b000);

            // Result should be non-zero, and exponent should be normalized (not zero)
            if (diff_2 == 56'd0) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_nonzero_by_mantissa: diff_2 is zero, denormal operand may have been treated as zero.");
            end
            if (exponent_2 == 11'd0) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_nonzero_by_mantissa: exponent_2 is zero, expected normalized result.");
            end
            $display("  small_operand_nonzero_by_mantissa passed.");
        end
    endtask

    // Test scenario: small_operand_zero
    // Small operand is exactly zero (exponent=0, mantissa=0).
    task automatic test_small_operand_zero();
        reg [63:0] a, b;
        begin
            $display("Running test_small_operand_zero...");
            // a = 5.0 (normalized)
            // b = 0.0
            a = make_double(1'b0, 11'd1025, 52'd0);
            b = make_double(1'b0, 11'd0,    52'd0);

            run_subtraction(a, b, 3'b000);

            // Result should be 5.0
            if (diff_2 == 56'd0) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_zero: diff_2 is zero, expected 5.0.");
            end
            if (exponent_2 == 11'd0) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_zero: exponent_2 is zero, unexpected denormal result.");
            end
            if (sign !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_zero: sign is incorrect, expected 0.");
            end
            $display("  small_operand_zero passed.");
        end
    endtask

    // Additional corner case: both operands denormal
    task automatic test_both_denormal();
        reg [63:0] a, b;
        begin
            $display("Running test_both_denormal...");
            a = make_double(1'b0, 11'd0, 52'h80000_00000000);
            b = make_double(1'b0, 11'd0, 52'h40000_00000000);

            run_subtraction(a, b, 3'b000);

            // Result should be denormal (exponent=0) and non-zero
            if (exponent_2 != 11'd0) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] both_denormal: exponent_2 is not zero for denormal result.");
            end
            if (diff_2 == 56'd0) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] both_denormal: diff_2 is zero, expected non-zero denormal.");
            end
            $display("  both_denormal passed.");
        end
    endtask

    // Test denormal with negative sign
    task automatic test_denormal_negative();
        reg [63:0] a, b;
        begin
            $display("Running test_denormal_negative...");
            // a = -1.0 (normalized)
            // b = denormal positive
            a = make_double(1'b1, 11'd1023, 52'd0);
            b = make_double(1'b0, 11'd0,    52'd1);

            run_subtraction(a, b, 3'b000);

            // Result should be negative (sign=1) and non-zero
            if (sign !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] denormal_negative: sign is not negative, expected 1.");
            end
            if (diff_2 == 56'd0) begin
                $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] denormal_negative: diff_2 is zero.");
            end
            $display("  denormal_negative passed.");
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize all regs
        clk    = 1'b0;
        rst    = 1'b1;
        enable = 1'b0;
        opa    = 64'd0;
        opb    = 64'd0;
        fpu_op = 3'b000;

        // Apply reset for a few cycles
        repeat(3) @(posedge clk);
        rst = 1'b0;
        @(posedge clk);

        // Run all test scenarios
        test_small_operand_denormal();
        test_large_operand_denormal();
        test_large_norm_small_denorm_case();
        test_small_operand_nonzero_by_exponent();
        test_small_operand_nonzero_by_mantissa();
        test_small_operand_zero();
        test_both_denormal();
        test_denormal_negative();

        $display("PASS: [REQ_DENORMAL_DETECTION]");
        $finish;
    end

endmodule
