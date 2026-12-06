`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;

    // DUT interface signals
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

    // Task to check all outputs are zero after reset
    task automatic check_reset_outputs();
        if (sign !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] sign is not 0 after reset, got %b", sign); end
        end
        if (diff_2 !== 56'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] diff_2 is not 0 after reset, got %h", diff_2); end
        end
        if (exponent_2 !== 11'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] exponent_2 is not 0 after reset, got %h", exponent_2); end
        end
    endtask

    // Task to apply non-zero stimulus to load internal registers
    task automatic apply_stimulus();
        opa     = 64'h3FF0000000000000; // 1.0 in double precision
        opb     = 64'h4000000000000000; // 2.0 in double precision
        fpu_op  = 3'b001;
        enable  = 1'b1;
    endtask

    // Task to wait for a specified number of clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge clk);
    endtask

    // Task to assert reset and verify outputs are cleared
    // Waits for reset to be synchronously sampled before checking
    task automatic assert_reset_and_check();
        // Assert reset away from clock edge to avoid races
        @(negedge clk);
        rst = 1'b1;
        // Wait for two posedge cycles: first samples reset, second propagates to outputs
        @(posedge clk);
        @(posedge clk);
        // Now check outputs after reset has taken effect
        check_reset_outputs();
    endtask

    // Initial block for test sequence
    initial begin
        // Initialize signals
        clk     = 1'b0;
        rst     = 1'b0;
        enable  = 1'b0;
        opa     = 64'd0;
        opb     = 64'd0;
        fpu_op  = 3'd0;

        // Wait for a few clock cycles to stabilize and exit any initial unknown state
        wait_cycles(5);

        // ------------------------------------------------------------
        // Scenario 1: reset_asserted
        // Description: Assert reset and verify all outputs are cleared.
        // ------------------------------------------------------------
        $display("Running scenario: reset_asserted");

        // Apply non-zero stimulus to set internal state
        apply_stimulus();
        wait_cycles(3);

        // Assert reset and verify outputs are zero
        assert_reset_and_check();

        // De-assert reset away from clock edge
        @(negedge clk);
        rst = 1'b0;
        wait_cycles(2);

        // ------------------------------------------------------------
        // Scenario 2: reset_asserted_with_enable
        // Description: Assert reset while enable is high and verify
        //              all outputs are cleared.
        // ------------------------------------------------------------
        $display("Running scenario: reset_asserted_with_enable");

        // Apply non-zero stimulus with enable high
        apply_stimulus();
        wait_cycles(3);

        // Assert reset while enable is still high
        assert_reset_and_check();

        // De-assert reset away from clock edge
        @(negedge clk);
        rst = 1'b0;
        wait_cycles(2);

        // ------------------------------------------------------------
        // Additional check: Verify that after reset de-assertion,
        // the module can accept new inputs (not stuck in reset).
        // ------------------------------------------------------------
        $display("Running additional check: post-reset operation");

        // Apply stimulus after reset
        apply_stimulus();
        wait_cycles(3);

        // Verify outputs are not all zero (module is operational)
        // This is a sanity check that the module is not permanently stuck
        if (sign === 1'b0 && diff_2 === 56'd0 && exponent_2 === 11'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Module appears stuck after reset de-assertion"); end
        end

        // All checks passed
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_OPERAND_DECOMPOSITION =====
module tb_REQ_OPERAND_DECOMPOSITION;
    reg __req_done = 1'b0;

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

    // Helper function to extract exponent field from a 64-bit IEEE 754 value
    function automatic [10:0] get_exponent(input [63:0] val);
        get_exponent = val[62:52];
    endfunction

    // Helper function to extract mantissa field from a 64-bit IEEE 754 value
    function automatic [51:0] get_mantissa(input [63:0] val);
        get_mantissa = val[51:0];
    endfunction

    // Helper function to extract sign bit from a 64-bit IEEE 754 value
    function automatic get_sign(input [63:0] val);
        get_sign = val[63];
    endfunction

    // Task to apply stimulus and check decomposition using positional arguments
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
        reg [10:0] exp_a_actual;
        reg [10:0] exp_b_actual;
        reg [51:0] man_a_actual;
        reg [51:0] man_b_actual;
    begin
        // Apply inputs
        opa <= a;
        opb <= b;
        fpu_op <= op;
        enable <= expect_enable;

        // Wait for combinational logic to settle and capture
        @(negedge clk);

        // Read internal signals via hierarchical paths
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_a mismatch: got %h, expected %h (opa=%h)",
                   exp_a_actual, exp_a_expected, a); end
        end

        // Check exponent_b
        if (exp_b_actual !== exp_b_expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_b mismatch: got %h, expected %h (opb=%h)",
                   exp_b_actual, exp_b_expected, b); end
        end

        // Check mantissa_a
        if (man_a_actual !== man_a_expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_a mismatch: got %h, expected %h (opa=%h)",
                   man_a_actual, man_a_expected, a); end
        end

        // Check mantissa_b
        if (man_b_actual !== man_b_expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_b mismatch: got %h, expected %h (opb=%h)",
                   man_b_actual, man_b_expected, b); end
        end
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
        check_decomposition(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, 1'b1);

        // ============================================
        // Scenario: enabled_with_nonzero_operands
        // Description: Test with various non-zero operands including different signs
        // ============================================
        $display("Running enabled_with_nonzero_operands test...");

        // Test 1: Positive numbers with different exponents and mantissas
        check_decomposition(64'h3FF8000000000000, 64'h4008000000000000, 3'b000, 1'b1);

        // Test 2: Negative numbers
        check_decomposition(64'hBFF0000000000000, 64'hC000000000000000, 3'b000, 1'b1);

        // Test 3: Mixed signs
        check_decomposition(64'h3FF0000000000000, 64'hBFF0000000000000, 3'b000, 1'b1);

        // Test 4: Large exponents
        check_decomposition(64'h7FEFFFFFFFFFFFFF, 64'h0010000000000000, 3'b000, 1'b1);

        // Test 5: Random pattern
        check_decomposition(64'h408F400000000000, 64'hC092C00000000000, 3'b001, 1'b1);

        // ============================================
        // Scenario: enabled_with_denormal_operand
        // Description: Test decomposition of denormalized numbers
        // ============================================
        $display("Running enabled_with_denormal_operand test...");

        // Denormal: exponent=0, mantissa != 0
        check_decomposition(64'h0008000000000000, 64'h3FF0000000000000, 3'b000, 1'b1);

        // Both denormal
        check_decomposition(64'h0000000000000001, 64'h000FFFFFFFFFFFFF, 3'b000, 1'b1);

        // Negative denormal
        check_decomposition(64'h8000000000000001, 64'h0000000000000000, 3'b000, 1'b1);

        // ============================================
        // Scenario: enabled_with_zero_operand
        // Description: Test decomposition of zero operands
        // ============================================
        $display("Running enabled_with_zero_operand test...");

        // Positive zero
        check_decomposition(64'h0000000000000000, 64'h3FF0000000000000, 3'b000, 1'b1);

        // Negative zero
        check_decomposition(64'h8000000000000000, 64'h0000000000000000, 3'b000, 1'b1);

        // Both zero
        check_decomposition(64'h0000000000000000, 64'h0000000000000000, 3'b000, 1'b1);

        // Zero with different fpu_op
        check_decomposition(64'h0000000000000000, 64'h0000000000000000, 3'b111, 1'b1);

        // ============================================
        // Scenario: pipeline_disabled
        // Description: Verify that when enable is low, decomposition does not occur
        // ============================================
        $display("Running pipeline_disabled test...");

        // First, set known state with enable high
        check_decomposition(64'h3FF0000000000000, 64'h4000000000000000, 3'b000, 1'b1);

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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] pipeline_disabled: exponent_a changed when enable=0. Got %h, expected 1023",
                   dut.exponent_a); end
        end
        if (dut.exponent_b !== 11'd1024) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] pipeline_disabled: exponent_b changed when enable=0. Got %h, expected 1024",
                   dut.exponent_b); end
        end
        if (dut.mantissa_a !== 52'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] pipeline_disabled: mantissa_a changed when enable=0. Got %h, expected 0",
                   dut.mantissa_a); end
        end
        if (dut.mantissa_b !== 52'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] pipeline_disabled: mantissa_b changed when enable=0. Got %h, expected 0",
                   dut.mantissa_b); end
        end

        // Re-enable and verify new values are loaded
        @(negedge clk);
        enable <= 1'b1;
        @(negedge clk);

        if (dut.exponent_a !== 11'd1025) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] pipeline_disabled: exponent_a not updated after re-enable. Got %h, expected 1025",
                   dut.exponent_a); end
        end
        if (dut.exponent_b !== 11'd1026) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] pipeline_disabled: exponent_b not updated after re-enable. Got %h, expected 1026",
                   dut.exponent_b); end
        end
        if (dut.mantissa_a !== 52'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] pipeline_disabled: mantissa_a not updated after re-enable. Got %h, expected 0",
                   dut.mantissa_a); end
        end
        if (dut.mantissa_b !== 52'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] pipeline_disabled: mantissa_b not updated after re-enable. Got %h, expected 0",
                   dut.mantissa_b); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_a not cleared after reset. Got %h",
                   dut.exponent_a); end
        end
        if (dut.exponent_b !== 11'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_b not cleared after reset. Got %h",
                   dut.exponent_b); end
        end
        if (dut.mantissa_a !== 52'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_a not cleared after reset. Got %h",
                   dut.mantissa_a); end
        end
        if (dut.mantissa_b !== 52'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] mantissa_b not cleared after reset. Got %h",
                   dut.mantissa_b); end
        end

        // Release reset and verify decomposition resumes
        @(negedge clk);
        rst <= 1'b0;
        @(negedge clk);

        if (dut.exponent_a !== 11'd1023) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_a not updated after reset release. Got %h, expected 1023",
                   dut.exponent_a); end
        end
        if (dut.exponent_b !== 11'd1024) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_DECOMPOSITION] exponent_b not updated after reset release. Got %h, expected 1024",
                   dut.exponent_b); end
        end

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_OPERAND_DECOMPOSITION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_DENORMAL_DETECTION =====
module tb_REQ_DENORMAL_DETECTION;
    reg __req_done = 1'b0;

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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_denormal: result is zero, denormal operand may have been treated as zero."); end
            end
            if (sign !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_denormal: sign is incorrect, expected 0."); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_operand_denormal: exponent_2 is not zero for denormal result."); end
            end
            if (diff_2 == 56'd0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_operand_denormal: diff_2 is zero, expected non-zero denormal."); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_norm_small_denorm_case: diff_2 is zero."); end
            end
            if (exponent_2 == 11'd0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] large_norm_small_denorm_case: exponent_2 is zero, expected normalized result."); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_nonzero_by_exponent: diff_2 is zero."); end
            end
            if (exponent_2 == 11'd0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_nonzero_by_exponent: exponent_2 is zero, unexpected denormal result."); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_nonzero_by_mantissa: diff_2 is zero, denormal operand may have been treated as zero."); end
            end
            if (exponent_2 == 11'd0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_nonzero_by_mantissa: exponent_2 is zero, expected normalized result."); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_zero: diff_2 is zero, expected 5.0."); end
            end
            if (exponent_2 == 11'd0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_zero: exponent_2 is zero, unexpected denormal result."); end
            end
            if (sign !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] small_operand_zero: sign is incorrect, expected 0."); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] both_denormal: exponent_2 is not zero for denormal result."); end
            end
            if (diff_2 == 56'd0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] both_denormal: diff_2 is zero, expected non-zero denormal."); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] denormal_negative: sign is not negative, expected 1."); end
            end
            if (diff_2 == 56'd0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DENORMAL_DETECTION] denormal_negative: diff_2 is zero."); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module fpu_sub_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_OPERAND_DECOMPOSITION u_REQ_OPERAND_DECOMPOSITION();
    tb_REQ_DENORMAL_DETECTION u_REQ_DENORMAL_DETECTION();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_OPERAND_DECOMPOSITION.__req_done && u_REQ_DENORMAL_DETECTION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
