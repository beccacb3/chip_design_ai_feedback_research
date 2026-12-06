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

    // Check outputs against expected value
    task automatic check_outputs(input string scenario);
        if (q !== expected_q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: q mismatch. Expected %0d, got %0d",
                   scenario, expected_q, q); end
        end
        if (so !== expected_q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: so mismatch. Expected %0d, got %0d",
                   scenario, expected_q, so); end
        end
    endtask

    // Apply reset and verify immediate effect
    task automatic apply_reset_and_check(input string scenario);
        // Assert reset
        rst = 1'b1;
        expected_q = '0;
        #(SETUP_TIME);
        check_outputs(scenario);
        #(HOLD_TIME);
        // Deassert reset
        rst = 1'b0;
        #(SETUP_TIME);
    endtask

    // Initialize DUT to a known non-zero state
    task automatic initialize_dut(input string scenario);
        // Ensure reset is deasserted
        rst = 1'b0;
        se  = 1'b0;
        // Apply a non-zero value through normal operation
        din = {SIZE{1'b1}};
        @(posedge clk);
        #(SETUP_TIME);
        expected_q = din;
        check_outputs({scenario, " - initialization"});
    endtask

    // Initialize DUT to a known non-zero state in scan mode
    task automatic initialize_dut_scan(input string scenario);
        // Ensure reset is deasserted
        rst = 1'b0;
        se  = 1'b1;
        // Apply a non-zero value through scan operation
        si = {SIZE{1'b1}};
        @(posedge clk);
        #(SETUP_TIME);
        expected_q = si;
        check_outputs({scenario, " - scan initialization"});
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs
        clk = 1'b0;
        rst = 1'b0;
        din = '0;
        se  = 1'b0;
        si  = '0;
        expected_q = '0;

        // Wait for initial stabilization
        #(CLK_PERIOD);

        // ============================================
        // Scenario 1: reset_clock_low
        // Verify asynchronous reset when clock is low
        // ============================================
        begin
            string scenario = "reset_clock_low";
            // Initialize DUT to non-zero value
            initialize_dut(scenario);
            // Ensure clock is low
            clk = 1'b0;
            #(SETUP_TIME);
            // Apply reset and verify immediate effect
            apply_reset_and_check(scenario);
        end

        // ============================================
        // Scenario 2: reset_clock_high
        // Verify asynchronous reset when clock is high
        // ============================================
        begin
            string scenario = "reset_clock_high";
            // Initialize DUT to non-zero value
            initialize_dut(scenario);
            // Ensure clock is high
            @(posedge clk);
            #(SETUP_TIME);
            // Apply reset and verify immediate effect
            apply_reset_and_check(scenario);
        end

        // ============================================
        // Scenario 3: reset_normal_mode
        // Verify asynchronous reset in normal mode (se=0)
        // ============================================
        begin
            string scenario = "reset_normal_mode";
            // Set normal mode
            se = 1'b0;
            // Initialize DUT to non-zero value
            initialize_dut(scenario);
            // Apply reset and verify immediate effect
            apply_reset_and_check(scenario);
            // Verify that after reset deassertion, normal operation resumes
            din = 4'b1010;
            @(posedge clk);
            #(SETUP_TIME);
            expected_q = din;
            check_outputs({scenario, " - post-reset normal operation"});
        end

        // ============================================
        // Scenario 4: reset_scan_mode
        // Verify asynchronous reset in scan mode (se=1)
        // ============================================
        begin
            string scenario = "reset_scan_mode";
            // Set scan mode
            se = 1'b1;
            // Initialize DUT to non-zero value via scan
            initialize_dut_scan(scenario);
            // Apply reset and verify immediate effect
            apply_reset_and_check(scenario);
            // Verify that after reset deassertion, scan operation resumes
            si = 4'b0101;
            @(posedge clk);
            #(SETUP_TIME);
            expected_q = si;
            check_outputs({scenario, " - post-reset scan operation"});
        end

        // ============================================
        // Additional corner case: Reset assertion during clock edge
        // Verify reset overrides clock edge
        // ============================================
        begin
            string scenario = "reset_during_clock_edge";
            // Initialize DUT to non-zero value
            se = 1'b0;
            initialize_dut(scenario);
            // Set din to a different value
            din = 4'b1100;
            // Assert reset just before clock edge
            rst = 1'b1;
            expected_q = '0;
            #(SETUP_TIME);
            check_outputs({scenario, " - reset before edge"});
            // Apply clock edge while reset is asserted
            @(posedge clk);
            #(SETUP_TIME);
            // Output should remain 0, not capture din
            check_outputs({scenario, " - reset during edge"});
            // Deassert reset
            rst = 1'b0;
            #(SETUP_TIME);
        end

        // ============================================
        // Additional corner case: Reset assertion from power-up
        // Verify reset works immediately from unknown state
        // ============================================
        begin
            string scenario = "reset_from_powerup";
            // Assert reset immediately
            rst = 1'b1;
            expected_q = '0;
            #(SETUP_TIME);
            check_outputs(scenario);
            // Deassert reset
            rst = 1'b0;
            #(SETUP_TIME);
        end

        // ============================================
        // Additional corner case: Glitch-free reset behavior
        // Verify reset deassertion doesn't cause spurious changes
        // ============================================
        begin
            string scenario = "reset_deassertion_stable";
            // Initialize DUT to non-zero value
            se = 1'b0;
            initialize_dut(scenario);
            // Assert reset
            rst = 1'b1;
            expected_q = '0;
            #(SETUP_TIME);
            check_outputs({scenario, " - reset asserted"});
            // Deassert reset
            rst = 1'b0;
            #(SETUP_TIME);
            // Value should remain 0 until next clock edge
            check_outputs({scenario, " - reset deasserted, before clock"});
            // Apply clock edge with new data
            din = 4'b0011;
            @(posedge clk);
            #(SETUP_TIME);
            expected_q = din;
            check_outputs({scenario, " - after clock edge"});
        end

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
    always #5 clk = ~clk;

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

    // Task to apply reset
    task automatic apply_reset();
        rst = 1'b1;
        din = '0;
        se  = 1'b0;
        si  = '0;
        @(negedge clk);
        rst = 1'b0;
        expected_q = '0;
        @(negedge clk);
    endtask

    // Task to perform a normal capture cycle (se=0, rst=0)
    task automatic normal_capture(input logic [SIZE-1:0] data);
        din = data;
        se  = 1'b0;
        si  = '0;
        @(negedge clk); // Drive away from posedge
        @(posedge clk);
        expected_q = data;
        #1; // Allow outputs to settle
    endtask

    // Task to check outputs against expected value
    task automatic check_outputs(input string scenario);
        if (q !== expected_q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] %s: q mismatch. Expected %0d, got %0d",
                   scenario, expected_q, q); end
        end
        if (so !== expected_q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] %s: so mismatch. Expected %0d, got %0d",
                   scenario, expected_q, so); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk = 1'b0;
        rst = 1'b0;
        din = '0;
        se  = 1'b0;
        si  = '0;
        expected_q = '0;

        // Apply reset to start from known state
        apply_reset();

        // Verify reset state
        check_outputs("after_reset");

        // --- Scenario: normal_zero ---
        // Capture zero value with se=0, rst=0
        normal_capture('0);
        check_outputs("normal_zero");

        // --- Scenario: normal_nonzero ---
        // Capture non-zero value with se=0, rst=0
        normal_capture(8'hA5);
        check_outputs("normal_nonzero");

        // --- Scenario: normal_distinct_inputs ---
        // Capture several distinct values to ensure no cross-coupling
        normal_capture(8'hFF);
        check_outputs("normal_distinct_inputs_FF");

        normal_capture(8'h55);
        check_outputs("normal_distinct_inputs_55");

        normal_capture(8'hAA);
        check_outputs("normal_distinct_inputs_AA");

        normal_capture(8'h01);
        check_outputs("normal_distinct_inputs_01");

        normal_capture(8'h10);
        check_outputs("normal_distinct_inputs_10");

        // Verify that after toggling se, normal capture still works correctly.
        // Set se=1 temporarily (scan mode), then return to se=0 and capture.
        se  = 1'b1;
        si  = 8'h3C;
        din = 8'h00;
        @(negedge clk);
        @(posedge clk);
        #1;
        // Note: q may have changed due to scan mode (si captured).
        // This is expected per specification. We do not check q here
        // because [REQ_NORMAL_CAPTURE] only governs se=0 behavior.

        // Return to normal mode and capture a new value.
        // This verifies that normal capture still functions after scan mode.
        normal_capture(8'h7E);
        check_outputs("normal_after_scan_toggle");

        // All checks passed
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
        clk = 1'b0;
        forever #(CLK_PERIOD/2) clk = ~clk;
    end

    // Main test sequence
    initial begin
        // Initialize all inputs
        din = {SIZE{1'b0}};
        si  = {SIZE{1'b0}};
        se  = 1'b0;
        rst = 1'b1;
        expected_q = {SIZE{1'b0}};

        // Apply reset and wait for it to take effect
        @(posedge clk);
        #(SETUP_TIME);
        rst = 1'b0;

        // Wait a few cycles to ensure reset is deasserted
        repeat(2) @(posedge clk);

        // ------------------------------------------------------------
        // Test 1: scan_zero - Scan capture of all zeros
        // ------------------------------------------------------------
        test_scan_capture("scan_zero", {SIZE{1'b0}});

        // ------------------------------------------------------------
        // Test 2: scan_nonzero - Scan capture of all ones
        // ------------------------------------------------------------
        test_scan_capture("scan_nonzero", {SIZE{1'b1}});

        // ------------------------------------------------------------
        // Test 3: scan_distinct_inputs - Scan capture of alternating pattern
        // ------------------------------------------------------------
        test_scan_capture("scan_distinct_inputs", 8'b10101010);

        // ------------------------------------------------------------
        // Test 4: scan_distinct_inputs - Scan capture of another distinct pattern
        // ------------------------------------------------------------
        test_scan_capture("scan_distinct_inputs_2", 8'b01010101);

        // ------------------------------------------------------------
        // Test 5: Verify that scan capture works after normal operation
        // ------------------------------------------------------------
        // First do a normal capture
        se = 1'b0;
        din = 8'b11110000;
        expected_q = din;
        @(posedge clk);
        #(HOLD_TIME);
        check_outputs("normal_capture_before_scan");

        // Then do a scan capture
        test_scan_capture("scan_after_normal", 8'b00001111);

        // ------------------------------------------------------------
        // Test 6: Verify that scan capture works with different SIZE patterns
        // ------------------------------------------------------------
        test_scan_capture("scan_pattern_0x55", 8'h55);
        test_scan_capture("scan_pattern_0xAA", 8'hAA);
        test_scan_capture("scan_pattern_0x0F", 8'h0F);
        test_scan_capture("scan_pattern_0xF0", 8'hF0);

        // All tests passed
        $display("PASS: [REQ_SCAN_CAPTURE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // ------------------------------------------------------------
    // Task: test_scan_capture
    // Description: Tests scan capture behavior for a given scan input value
    // ------------------------------------------------------------
    task automatic test_scan_capture(string test_name, logic [SIZE-1:0] scan_value);
        // Ensure rst is deasserted
        rst = 1'b0;

        // Set up scan mode
        se = 1'b1;
        si = scan_value;
        din = ~scan_value; // Set din to opposite to verify si is selected

        // Expected value after clock edge
        expected_q = scan_value;

        // Wait for clock edge
        @(posedge clk);

        // Allow time for outputs to settle
        #(HOLD_TIME);

        // Check outputs
        check_outputs(test_name);
    endtask

    // ------------------------------------------------------------
    // Task: check_outputs
    // Description: Checks q and so against expected_q
    // ------------------------------------------------------------
    task automatic check_outputs(string test_name);
        if (q !== expected_q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Test '%s': q mismatch. Expected %h, got %h",
                   test_name, expected_q, q); end
        end

        if (so !== expected_q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Test '%s': so mismatch. Expected %h, got %h",
                   test_name, expected_q, so); end
        end

        // Verify that so equals q (as per specification: so is continuously assigned to q)
        if (so !== q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] Test '%s': so (%h) does not equal q (%h)",
                   test_name, so, q); end
        end
    endtask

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
