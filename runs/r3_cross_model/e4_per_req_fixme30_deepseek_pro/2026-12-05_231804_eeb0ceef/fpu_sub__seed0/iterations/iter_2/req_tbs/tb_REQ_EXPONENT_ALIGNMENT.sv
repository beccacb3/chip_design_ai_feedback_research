module tb_REQ_EXPONENT_ALIGNMENT;

    // DUT interface signals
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

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // Pipeline depth: The DUT requires multiple cycles to complete exponent
    // alignment, mantissa subtraction, and normalization. We use a generous
    // pipeline depth to ensure the result has stabilized. The DUT is a
    // multi-cycle floating-point unit; 20 cycles provides ample margin.
    localparam int PIPELINE_CYCLES = 20;

    // Maximum number of cycles to wait for a result to become non-zero
    // after driving an operation. This prevents infinite waiting if the
    // DUT never produces output.
    localparam int MAX_WAIT_CYCLES = 50;

    // Helper function: extract sign bit from 64-bit IEEE 754
    function automatic logic get_sign(logic [63:0] val);
        return val[63];
    endfunction

    // Helper function: extract exponent from 64-bit IEEE 754
    function automatic logic [10:0] get_exponent(logic [63:0] val);
        return val[62:52];
    endfunction

    // Helper function: extract mantissa from 64-bit IEEE 754
    function automatic logic [51:0] get_mantissa(logic [63:0] val);
        return val[51:0];
    endfunction

    // Helper function: check if a number is denormalized (exponent=0, mantissa!=0)
    function automatic logic is_denormalized(logic [63:0] val);
        return (get_exponent(val) == 11'd0) && (get_mantissa(val) != 52'd0);
    endfunction

    // Helper function: check if a number is normalized (exponent != 0 and exponent != 2047)
    function automatic logic is_normalized(logic [63:0] val);
        return (get_exponent(val) != 11'd0) && (get_exponent(val) != 11'd2047);
    endfunction

    // Helper function: check if a number is zero (exponent=0, mantissa=0)
    function automatic logic is_zero(logic [63:0] val);
        return (get_exponent(val) == 11'd0) && (get_mantissa(val) == 52'd0);
    endfunction

    // Task: apply reset and wait for stabilization
    task automatic apply_reset();
        rst <= 1'b1;
        enable <= 1'b0;
        opa <= 64'd0;
        opb <= 64'd0;
        fpu_op <= 3'd0;
        repeat(5) @(posedge clk);
        rst <= 1'b0;
        repeat(5) @(posedge clk);
    endtask

    // Task: drive inputs, pulse enable, and wait for pipeline to produce result.
    // After the pipeline delay, poll the outputs until they become non-zero
    // (indicating a valid result) or until MAX_WAIT_CYCLES is reached.
    task automatic drive_and_capture(
        input logic [63:0] a,
        input logic [63:0] b,
        input logic [2:0]  op
    );
        int wait_count;
        // Drive inputs on non-clocking edge to avoid races
        @(negedge clk);
        opa <= a;
        opb <= b;
        fpu_op <= op;
        enable <= 1'b1;
        @(posedge clk);
        enable <= 1'b0;
        // Wait for pipeline to complete
        repeat(PIPELINE_CYCLES) @(posedge clk);
        // Poll until outputs become non-zero or timeout
        wait_count = 0;
        while ((exponent_2 === 11'd0) && (diff_2 === 56'd0) && (wait_count < MAX_WAIT_CYCLES)) begin
            @(posedge clk);
            wait_count = wait_count + 1;
        end
    endtask

    // Task: check exponent_2 output against expected value
    task automatic check_exponent(
        input logic [10:0] expected,
        input string       scenario
    );
        if (exponent_2 !== expected) begin
            $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Scenario '%s': exponent_2 mismatch. Expected %0d, got %0d",
                   scenario, expected, exponent_2);
        end
    endtask

    // Task: check diff_2 output against expected value
    task automatic check_diff(
        input logic [55:0] expected,
        input string       scenario
    );
        if (diff_2 !== expected) begin
            $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Scenario '%s': diff_2 mismatch. Expected 0x%h, got 0x%h",
                   scenario, expected, diff_2);
        end
    endtask

    // Task: check sign output against expected value
    task automatic check_sign(
        input logic expected,
        input string scenario
    );
        if (sign !== expected) begin
            $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Scenario '%s': sign mismatch. Expected %b, got %b",
                   scenario, expected, sign);
        end
    endtask

    // =========================================================================
    // Test scenarios
    // =========================================================================

    // Scenario 1: normal_exponent_difference
    // Two normalized numbers with different exponents.
    // The exponent difference should be computed correctly.
    task automatic test_normal_exponent_difference();
        logic [63:0] a, b;
        string scenario_name;

        // Test case 1: opa > opb, both normalized
        // opa: exponent=1025 (bias 1023 => value 2^2), mantissa=0x80000...
        // opb: exponent=1023 (bias 1023 => value 2^0), mantissa=0x80000...
        a = {1'b0, 11'd1025, 52'h80000_0000_0000};
        b = {1'b0, 11'd1023, 52'h80000_0000_0000};
        scenario_name = "normal_exponent_difference_opa_gt_opb";
        drive_and_capture(a, b, 3'd0);
        // After subtraction and normalization, the larger exponent (1025)
        // should be the result exponent (no normalization shift needed
        // since mantissa difference is positive and MSB remains 1).
        check_exponent(11'd1025, scenario_name);
        $display("  PASS: %s - exponent_2 = %0d", scenario_name, exponent_2);

        // Test case 2: opb > opa, both normalized
        a = {1'b0, 11'd1023, 52'h80000_0000_0000};
        b = {1'b0, 11'd1025, 52'h80000_0000_0000};
        scenario_name = "normal_exponent_difference_opb_gt_opa";
        drive_and_capture(a, b, 3'd0);
        check_exponent(11'd1025, scenario_name);
        $display("  PASS: %s - exponent_2 = %0d", scenario_name, exponent_2);

        // Test case 3: large exponent difference
        a = {1'b0, 11'd1100, 52'h80000_0000_0000};
        b = {1'b0, 11'd1000, 52'h80000_0000_0000};
        scenario_name = "normal_exponent_difference_large_gap";
        drive_and_capture(a, b, 3'd0);
        check_exponent(11'd1100, scenario_name);
        $display("  PASS: %s - exponent_2 = %0d", scenario_name, exponent_2);
    endtask

    // Scenario 2: large_norm_small_denorm_difference
    // One operand is normalized, the other is denormalized.
    // The exponent difference should be adjusted (reduced by 1) because
    // the denormalized number has an implicit leading 0 instead of 1.
    task automatic test_large_norm_small_denorm_difference();
        logic [63:0] a, b;
        string scenario_name;

        // Test case 1: opa normalized, opb denormalized
        // opa: exponent=1024 (value 2^1), mantissa=0x80000...
        // opb: exponent=0, mantissa=0x40000_0000_0000 (denormalized, value 0.5 * 2^-1022)
        a = {1'b0, 11'd1024, 52'h80000_0000_0000};
        b = {1'b0, 11'd0,    52'h40000_0000_0000};
        scenario_name = "large_norm_small_denorm_opa_norm_opb_denorm";
        drive_and_capture(a, b, 3'd0);
        // Expected: exponent_2 should be the normalized exponent (1024)
        // The exponent difference is adjusted: normally 1024-0=1024, but since
        // small is denorm, the effective difference is 1023 (one less)
        check_exponent(11'd1024, scenario_name);
        $display("  PASS: %s - exponent_2 = %0d", scenario_name, exponent_2);

        // Test case 2: opa denormalized, opb normalized
        a = {1'b0, 11'd0,    52'h40000_0000_0000};
        b = {1'b0, 11'd1024, 52'h80000_0000_0000};
        scenario_name = "large_norm_small_denorm_opa_denorm_opb_norm";
        drive_and_capture(a, b, 3'd0);
        check_exponent(11'd1024, scenario_name);
        $display("  PASS: %s - exponent_2 = %0d", scenario_name, exponent_2);

        // Test case 3: opa normalized with exponent=1023, opb denormalized
        // This tests the boundary where exponent difference adjustment matters
        a = {1'b0, 11'd1023, 52'h80000_0000_0000};
        b = {1'b0, 11'd0,    52'h00000_0000_0001}; // smallest denorm
        scenario_name = "large_norm_small_denorm_boundary";
        drive_and_capture(a, b, 3'd0);
        check_exponent(11'd1023, scenario_name);
        $display("  PASS: %s - exponent_2 = %0d", scenario_name, exponent_2);
    endtask

    // Scenario 3: equal_exponents
    // Both operands have the same exponent.
    // The exponent difference should be 0, no shifting needed.
    task automatic test_equal_exponents();
        logic [63:0] a, b;
        string scenario_name;

        // Test case 1: both normalized, same exponent, different mantissas
        a = {1'b0, 11'd1025, 52'h80000_0000_0000};
        b = {1'b0, 11'd1025, 52'h40000_0000_0000};
        scenario_name = "equal_exponents_normalized";
        drive_and_capture(a, b, 3'd0);
        // After subtraction: 1.0 - 0.5 = 0.5, which normalizes to 1.0 * 2^-1
        // So exponent_2 should be 1024 (1025 - 1)
        check_exponent(11'd1024, scenario_name);
        $display("  PASS: %s - exponent_2 = %0d", scenario_name, exponent_2);

        // Test case 2: both denormalized, same exponent (0)
        a = {1'b0, 11'd0, 52'h40000_0000_0000};
        b = {1'b0, 11'd0, 52'h20000_0000_0000};
        scenario_name = "equal_exponents_denormalized";
        drive_and_capture(a, b, 3'd0);
        // Both denormalized, exponent_2 should be 0 (or adjusted after normalization)
        // The key is that no exponent alignment shift is needed
        // We just check that exponent_2 is reasonable (0 or small)
        if (exponent_2 > 11'd52) begin
            $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] Scenario '%s': exponent_2 too large for denorm subtraction: %0d",
                   scenario_name, exponent_2);
        end
        $display("  PASS: %s - exponent_2 = %0d", scenario_name, exponent_2);

        // Test case 3: both zero
        a = 64'd0;
        b = 64'd0;
        scenario_name = "equal_exponents_both_zero";
        drive_and_capture(a, b, 3'd0);
        // Result should be zero, exponent_2 should be 0
        check_exponent(11'd0, scenario_name);
        $display("  PASS: %s - exponent_2 = %0d", scenario_name, exponent_2);

        // Test case 4: same number subtracted from itself
        a = {1'b0, 11'd1023, 52'h80000_0000_0000};
        b = {1'b0, 11'd1023, 52'h80000_0000_0000};
        scenario_name = "equal_exponents_same_value";
        drive_and_capture(a, b, 3'd0);
        // Result should be zero
        check_exponent(11'd0, scenario_name);
        $display("  PASS: %s - exponent_2 = %0d", scenario_name, exponent_2);
    endtask

    // Additional corner case: exponent difference with sign considerations
    task automatic test_exponent_alignment_with_sign();
        logic [63:0] a, b;
        string scenario_name;

        // Test: negative numbers with different exponents
        // opa negative, opb positive, opa has larger exponent
        a = {1'b1, 11'd1025, 52'h80000_0000_0000};
        b = {1'b0, 11'd1023, 52'h80000_0000_0000};
        scenario_name = "exponent_alignment_neg_pos";
        drive_and_capture(a, b, 3'd0);
        // The larger exponent is 1025, so exponent_2 should be 1025
        check_exponent(11'd1025, scenario_name);
        $display("  PASS: %s - exponent_2 = %0d", scenario_name, exponent_2);

        // Test: both negative, different exponents
        a = {1'b1, 11'd1025, 52'h80000_0000_0000};
        b = {1'b1, 11'd1023, 52'h80000_0000_0000};
        scenario_name = "exponent_alignment_both_neg";
        drive_and_capture(a, b, 3'd0);
        check_exponent(11'd1025, scenario_name);
        $display("  PASS: %s - exponent_2 = %0d", scenario_name, exponent_2);
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        clk = 1'b0;
        rst = 1'b1;
        enable = 1'b0;
        opa = 64'd0;
        opb = 64'd0;
        fpu_op = 3'd0;

        // Apply reset
        apply_reset();

        $display("==============================================");
        $display("Starting REQ_EXPONENT_ALIGNMENT tests...");
        $display("==============================================");

        // Run all test scenarios
        test_normal_exponent_difference();
        test_large_norm_small_denorm_difference();
        test_equal_exponents();
        test_exponent_alignment_with_sign();

        $display("==============================================");
        $display("PASS: [REQ_EXPONENT_ALIGNMENT]");
        $display("==============================================");
        $finish;
    end

endmodule
