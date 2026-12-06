`timescale 1ns/1ps

// ===== Requirement Group: REQ_ASYNC_RESET =====
module tb_REQ_ASYNC_RESET;
    reg __req_done = 1'b0;

    // Testbench parameters
    localparam SIZE = 4;
    localparam CLK_PERIOD = 10;
    localparam SETUP_TIME = 2;
    localparam HOLD_TIME  = 2;

    // DUT signals
    logic [SIZE-1:0] din;
    logic            clk;
    logic            rst;
    wire  [SIZE-1:0] q;
    logic            se;
    logic [SIZE-1:0] si;
    wire  [SIZE-1:0] so;

    // Expected value tracking
    logic [SIZE-1:0] expected_q;

    // Clock generation
    always #(CLK_PERIOD/2) clk = ~clk;

    // DUT instantiation
    dffr_async #(.SIZE(SIZE)) dut (
        .din(din),
        .clk(clk),
        .rst(rst),
        .q(q),
        .se(se),
        .si(si),
        .so(so)
    );

    // Check that so always equals q
    always @(q) begin
        if (so !== q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] so output does not match q. Expected: %0h, Got: %0h", q, so); end
        end
    end

    // Task to apply reset and verify
    task automatic apply_reset_and_check();
        // Apply reset
        rst = 1'b1;
        #(SETUP_TIME);
        // Check that q and so are immediately 0
        if (q !== {SIZE{1'b0}}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] q not reset to 0 immediately after rst assertion. Got: %0h", q); end
        end
        if (so !== {SIZE{1'b0}}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] so not reset to 0 immediately after rst assertion. Got: %0h", so); end
        end
        expected_q = {SIZE{1'b0}};
        // De-assert reset
        rst = 1'b0;
        #(HOLD_TIME);
    endtask

    // Task to apply a normal clock cycle and check
    task automatic apply_clock_normal(input logic [SIZE-1:0] data);
        din = data;
        se = 1'b0;
        si = {SIZE{1'b0}};
        @(posedge clk);
        #(HOLD_TIME);
        expected_q = data;
        if (q !== expected_q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] q mismatch after normal clock cycle. Expected: %0h, Got: %0h", expected_q, q); end
        end
        if (so !== expected_q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] so mismatch after normal clock cycle. Expected: %0h, Got: %0h", expected_q, so); end
        end
    endtask

    // Task to apply a scan clock cycle and check
    task automatic apply_clock_scan(input logic [SIZE-1:0] scan_data);
        din = {SIZE{1'b0}};
        se = 1'b1;
        si = scan_data;
        @(posedge clk);
        #(HOLD_TIME);
        expected_q = scan_data;
        if (q !== expected_q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] q mismatch after scan clock cycle. Expected: %0h, Got: %0h", expected_q, q); end
        end
        if (so !== expected_q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] so mismatch after scan clock cycle. Expected: %0h, Got: %0h", expected_q, so); end
        end
    endtask

    // Task to check reset while clock is low
    task automatic test_reset_clock_low();
        $display("Test: Reset while clock is low");
        // Setup: load a known value
        apply_clock_normal(4'hA);
        // Wait for clock to go low
        @(negedge clk);
        #(SETUP_TIME);
        // Assert reset while clock is low
        rst = 1'b1;
        #(SETUP_TIME);
        if (q !== {SIZE{1'b0}}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_clock_low: q not reset to 0. Got: %0h", q); end
        end
        if (so !== {SIZE{1'b0}}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_clock_low: so not reset to 0. Got: %0h", so); end
        end
        expected_q = {SIZE{1'b0}};
        // De-assert reset
        rst = 1'b0;
        #(HOLD_TIME);
        // Verify that after reset de-assertion, normal operation resumes
        apply_clock_normal(4'h5);
    endtask

    // Task to check reset while clock is high
    task automatic test_reset_clock_high();
        $display("Test: Reset while clock is high");
        // Setup: load a known value
        apply_clock_normal(4'hB);
        // Wait for clock to go high
        @(posedge clk);
        #(SETUP_TIME);
        // Assert reset while clock is high
        rst = 1'b1;
        #(SETUP_TIME);
        if (q !== {SIZE{1'b0}}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_clock_high: q not reset to 0. Got: %0h", q); end
        end
        if (so !== {SIZE{1'b0}}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_clock_high: so not reset to 0. Got: %0h", so); end
        end
        expected_q = {SIZE{1'b0}};
        // De-assert reset
        rst = 1'b0;
        #(HOLD_TIME);
        // Verify that after reset de-assertion, normal operation resumes
        apply_clock_normal(4'h6);
    endtask

    // Task to check reset in normal mode
    task automatic test_reset_normal_mode();
        $display("Test: Reset in normal mode");
        // Setup: load a known value in normal mode
        apply_clock_normal(4'hC);
        // Assert reset
        apply_reset_and_check();
        // Verify normal mode operation after reset
        apply_clock_normal(4'h3);
        apply_clock_normal(4'h7);
    endtask

    // Task to check reset in scan mode
    task automatic test_reset_scan_mode();
        $display("Test: Reset in scan mode");
        // Setup: load a known value in scan mode
        apply_clock_scan(4'hD);
        // Assert reset
        apply_reset_and_check();
        // Verify scan mode operation after reset
        apply_clock_scan(4'hE);
        apply_clock_scan(4'hF);
    endtask

    // Task to check that reset overrides scan enable
    task automatic test_reset_overrides_scan();
        $display("Test: Reset overrides scan enable");
        // Setup: load a known value
        apply_clock_normal(4'h1);
        // Set up for scan mode but assert reset
        se = 1'b1;
        si = 4'hF;
        din = 4'h0;
        rst = 1'b1;
        #(SETUP_TIME);
        if (q !== {SIZE{1'b0}}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_scan_mode: q not reset to 0 when reset asserted during scan mode. Got: %0h", q); end
        end
        if (so !== {SIZE{1'b0}}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_scan_mode: so not reset to 0 when reset asserted during scan mode. Got: %0h", so); end
        end
        expected_q = {SIZE{1'b0}};
        rst = 1'b0;
        #(HOLD_TIME);
        // Verify scan mode still works after reset
        apply_clock_scan(4'h9);
    endtask

    // Task to check that reset is level-sensitive (not edge-triggered)
    task automatic test_reset_level_sensitive();
        $display("Test: Reset is level-sensitive");
        // Setup: load a known value
        apply_clock_normal(4'h2);
        // Assert reset and hold it
        rst = 1'b1;
        #(SETUP_TIME);
        if (q !== {SIZE{1'b0}}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset level-sensitive: q not 0 when rst held high. Got: %0h", q); end
        end
        // Try to clock in new data while reset is held
        din = 4'hA;
        se = 1'b0;
        @(posedge clk);
        #(HOLD_TIME);
        if (q !== {SIZE{1'b0}}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset level-sensitive: q changed while rst held high. Got: %0h", q); end
        end
        // Try scan mode while reset is held
        se = 1'b1;
        si = 4'hB;
        @(posedge clk);
        #(HOLD_TIME);
        if (q !== {SIZE{1'b0}}) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset level-sensitive: q changed in scan mode while rst held high. Got: %0h", q); end
        end
        expected_q = {SIZE{1'b0}};
        // De-assert reset
        rst = 1'b0;
        #(HOLD_TIME);
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk = 1'b0;
        rst = 1'b0;
        din = {SIZE{1'b0}};
        se  = 1'b0;
        si  = {SIZE{1'b0}};
        expected_q = {SIZE{1'b0}};

        // Wait for initial stabilization
        #(CLK_PERIOD);

        // Apply initial reset to put DUT in known state
        apply_reset_and_check();

        // Run all test scenarios
        test_reset_clock_low();
        test_reset_clock_high();
        test_reset_normal_mode();
        test_reset_scan_mode();
        test_reset_overrides_scan();
        test_reset_level_sensitive();

        // All tests passed
        $display("PASS: [REQ_ASYNC_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_NORMAL_CAPTURE =====
module tb_REQ_NORMAL_CAPTURE;
    reg __req_done = 1'b0;

    // DUT parameters
    parameter SIZE = 8;

    // DUT signals
    logic [SIZE-1:0] din;
    logic            clk;
    logic            rst;
    logic [SIZE-1:0] q;
    logic            se;
    logic [SIZE-1:0] si;
    logic [SIZE-1:0] so;

    // Expected value tracking
    logic [SIZE-1:0] expected_q;

    // Clock generation
    localparam CLK_PERIOD = 10;
    initial clk = 0;
    always #(CLK_PERIOD/2) clk = ~clk;

    // DUT instantiation
    dffr_async #(.SIZE(SIZE)) dut (
        .din(din),
        .clk(clk),
        .rst(rst),
        .q(q),
        .se(se),
        .si(si),
        .so(so)
    );

    // Task to apply reset and verify
    task automatic apply_reset();
        rst = 1;
        din = '0;
        se  = 0;
        si  = '0;
        expected_q = '0;
        repeat(2) @(posedge clk);
        // Check reset value
        if (q !== '0 || so !== '0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] After async reset, q=%0d, so=%0d, expected 0", q, so); end
        end
        rst = 0;
        @(negedge clk); // Move away from edge
    endtask

    // Task to perform a normal capture cycle
    task automatic normal_capture(input logic [SIZE-1:0] data);
        // Setup inputs away from clock edge
        din = data;
        se  = 0;
        si  = '0; // si should be ignored
        expected_q = data;
        @(negedge clk); // Ensure setup time
        @(posedge clk); // Capture edge
        #1; // Small delay for output to settle
        // Check outputs
        if (q !== expected_q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] After normal capture, q=%0d, expected=%0d", q, expected_q); end
        end
        if (so !== expected_q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] After normal capture, so=%0d, expected=%0d", so, expected_q); end
        end
        @(negedge clk); // Move away from edge for next operation
    endtask

    // Task to verify that se=1 does not affect normal capture when se=0
    task automatic verify_se_isolation();
        logic [SIZE-1:0] test_data;
        test_data = 8'hA5;
        // First, set se=1 and si to some value, but don't clock
        se = 1;
        si = 8'hFF;
        din = test_data;
        @(negedge clk);
        // Now switch to se=0 and capture
        se = 0;
        expected_q = test_data;
        @(posedge clk);
        #1;
        if (q !== expected_q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] se isolation failed: q=%0d, expected=%0d", q, expected_q); end
        end
        if (so !== expected_q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] se isolation failed: so=%0d, expected=%0d", so, expected_q); end
        end
        @(negedge clk);
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs
        din = '0;
        se  = 0;
        si  = '0;
        rst = 0;
        expected_q = '0;

        // Apply reset to start from known state
        apply_reset();

        // Test scenario: normal_zero
        $display("Running test: normal_zero");
        normal_capture(8'h00);

        // Test scenario: normal_nonzero
        $display("Running test: normal_nonzero");
        normal_capture(8'hFF);

        // Test scenario: normal_distinct_inputs
        $display("Running test: normal_distinct_inputs");
        normal_capture(8'hA5);
        normal_capture(8'h5A);
        normal_capture(8'h33);
        normal_capture(8'hCC);

        // Verify that se=1 does not interfere with normal capture when se=0
        $display("Running test: se isolation");
        verify_se_isolation();

        // Verify multiple consecutive captures
        $display("Running test: consecutive captures");
        normal_capture(8'h01);
        normal_capture(8'h02);
        normal_capture(8'h04);
        normal_capture(8'h08);
        normal_capture(8'h10);
        normal_capture(8'h20);
        normal_capture(8'h40);
        normal_capture(8'h80);

        // Verify that q and so track each other
        $display("Running test: q and so tracking");
        din = 8'hAB;
        se  = 0;
        expected_q = 8'hAB;
        @(negedge clk);
        @(posedge clk);
        #1;
        if (q !== so) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] q=%0d and so=%0d do not match", q, so); end
        end

        // All tests passed
        $display("PASS: [REQ_NORMAL_CAPTURE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_SCAN_CAPTURE =====
module tb_REQ_SCAN_CAPTURE;
    reg __req_done = 1'b0;
    // Testbench parameters
    localparam SIZE = 8;
    localparam CLK_PERIOD = 10;
    localparam SETUP_TIME = 2;
    localparam HOLD_TIME = 2;

    // DUT signals
    logic [SIZE-1:0] din;
    logic clk;
    logic rst;
    logic [SIZE-1:0] q;
    logic se;
    logic [SIZE-1:0] si;
    logic [SIZE-1:0] so;

    // Expected value tracking
    logic [SIZE-1:0] expected_q;

    // DUT instantiation
    dffr_async #(.SIZE(SIZE)) dut (
        .din(din),
        .clk(clk),
        .rst(rst),
        .q(q),
        .se(se),
        .si(si),
        .so(so)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #(CLK_PERIOD/2) clk = ~clk;
    end

    // Task to apply reset
    task automatic apply_reset();
        rst = 1;
        din = '0;
        si = '0;
        se = 0;
        expected_q = '0;
        repeat(2) @(posedge clk);
        rst = 0;
        @(posedge clk);
    endtask

    // Task to perform scan capture and check
    task automatic check_scan_capture(
        input [SIZE-1:0] scan_input,
        input [SIZE-1:0] data_input,
        input string scenario_name
    );
        // Setup inputs away from clock edge
        @(negedge clk);
        se = 1;
        si = scan_input;
        din = data_input;
        expected_q = scan_input;

        // Wait for positive edge
        @(posedge clk);

        // Allow for propagation delay
        #(HOLD_TIME);

        // Check q output
        if (q !== expected_q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] %s: q mismatch. Expected %h, got %h",
                   scenario_name, expected_q, q); end
        end

        // Check so output (should equal q)
        if (so !== q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] %s: so mismatch. Expected %h, got %h",
                   scenario_name, q, so); end
        end

        // Verify that din was NOT captured (q should be si, not din)
        if (q === din && din !== scan_input) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] %s: q captured din instead of si. q=%h, din=%h, si=%h",
                   scenario_name, q, din, scan_input); end
        end

        $display("PASS: [REQ_SCAN_CAPTURE] %s check passed (si=%h, q=%h, so=%h)",
                 scenario_name, scan_input, q, so);
    endtask

    // Task to verify scan mode persists correctly
    task automatic verify_scan_persistence(
        input [SIZE-1:0] first_scan,
        input [SIZE-1:0] second_scan,
        input string scenario_name
    );
        // First scan capture
        check_scan_capture(first_scan, ~first_scan, {scenario_name, "_first"});

        // Second scan capture with different value
        check_scan_capture(second_scan, ~second_scan, {scenario_name, "_second"});

        // Verify q holds the second scan value
        #(HOLD_TIME);
        if (q !== second_scan) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] %s: q did not hold second scan value. Expected %h, got %h",
                   scenario_name, second_scan, q); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs
        din = '0;
        si = '0;
        se = 0;
        rst = 0;
        expected_q = '0;

        // Apply reset to start from known state
        apply_reset();

        // Verify reset state
        if (q !== '0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] After reset, q is not zero. Got %h", q); end
        end
        if (so !== '0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] After reset, so is not zero. Got %h", so); end
        end

        $display("INFO: Reset verified, starting scan capture tests");

        // Test 1: scan_zero - Capture zero through scan
        check_scan_capture('0, '1, "scan_zero");

        // Test 2: scan_nonzero - Capture non-zero pattern through scan
        check_scan_capture(8'hA5, 8'h5A, "scan_nonzero");

        // Test 3: scan_distinct_inputs - Verify scan captures si, not din
        check_scan_capture(8'hFF, 8'h00, "scan_distinct_inputs_FF_vs_00");
        check_scan_capture(8'h00, 8'hFF, "scan_distinct_inputs_00_vs_FF");
        check_scan_capture(8'h33, 8'hCC, "scan_distinct_inputs_33_vs_CC");
        check_scan_capture(8'hCC, 8'h33, "scan_distinct_inputs_CC_vs_33");

        // Test 4: Verify scan mode works after normal operation
        @(negedge clk);
        se = 0;
        din = 8'hAB;
        expected_q = 8'hAB;
        @(posedge clk);
        #(HOLD_TIME);
        if (q !== expected_q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Normal capture failed. Expected %h, got %h",
                   expected_q, q); end
        end

        // Now switch to scan mode and verify it overrides normal operation
        check_scan_capture(8'hCD, 8'hEF, "scan_after_normal_op");

        // Test 5: Multiple consecutive scan captures
        verify_scan_persistence(8'h11, 8'h22, "scan_consecutive");

        // Test 6: Scan with all ones and all zeros patterns
        check_scan_capture({SIZE{1'b1}}, {SIZE{1'b0}}, "scan_all_ones");
        check_scan_capture({SIZE{1'b0}}, {SIZE{1'b1}}, "scan_all_zeros");

        // Test 7: Verify scan capture with alternating bit patterns
        check_scan_capture(8'h55, 8'hAA, "scan_alternating_55");
        check_scan_capture(8'hAA, 8'h55, "scan_alternating_AA");

        // Test 8: Verify so always equals q during scan operations
        @(negedge clk);
        se = 1;
        si = 8'h99;
        din = 8'h66;
        expected_q = 8'h99;
        @(posedge clk);
        #(HOLD_TIME);
        if (so !== q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] so does not equal q during scan. so=%h, q=%h", so, q); end
        end

        // Test 9: Verify scan capture with reset deasserted and se=1
        // This is the core requirement: posedge clk, rst=0, se=1 => q=si
        @(negedge clk);
        rst = 0;
        se = 1;
        si = 8'h7E;
        din = 8'h81;
        expected_q = 8'h7E;
        @(posedge clk);
        #(HOLD_TIME);
        if (q !== expected_q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Core requirement failed: q should be si when rst=0, se=1. Expected %h, got %h",
                   expected_q, q); end
        end

        // Test 10: Verify scan capture with maximum width boundary values
        check_scan_capture(8'h01, 8'hFE, "scan_boundary_01");
        check_scan_capture(8'h80, 8'h7F, "scan_boundary_80");

        $display("PASS: [REQ_SCAN_CAPTURE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Simulation timeout - tests did not complete"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module dffr_async_combined_tb;
    tb_REQ_ASYNC_RESET u_REQ_ASYNC_RESET();
    tb_REQ_NORMAL_CAPTURE u_REQ_NORMAL_CAPTURE();
    tb_REQ_SCAN_CAPTURE u_REQ_SCAN_CAPTURE();

    initial begin
        wait (u_REQ_ASYNC_RESET.__req_done && u_REQ_NORMAL_CAPTURE.__req_done && u_REQ_SCAN_CAPTURE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
