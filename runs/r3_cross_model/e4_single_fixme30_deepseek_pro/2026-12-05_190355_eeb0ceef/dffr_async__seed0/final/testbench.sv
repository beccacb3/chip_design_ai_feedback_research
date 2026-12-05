`timescale 1ns / 1ps

module tb_dffr_async;

    // Testbench parameters
    localparam SIZE = 4;
    localparam CLK_PERIOD = 10;

    // DUT signals
    logic [SIZE-1:0] din;
    logic            clk;
    logic            rst;
    wire  [SIZE-1:0] q;
    logic            se;
    logic [SIZE-1:0] si;
    wire  [SIZE-1:0] so;

    // Expected state tracking
    logic [SIZE-1:0] expected_q;

    // DUT instantiation
    dffr_async #(
        .SIZE(SIZE)
    ) dut (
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

    // Task: Apply asynchronous reset and verify
    task automatic check_async_reset(
        input string scenario
    );
        // Apply reset
        rst = 1'b1;
        #(CLK_PERIOD/4);  // Small delay to allow reset propagation
        expected_q = {SIZE{1'b0}};
        if (q !== expected_q) begin
            $fatal(1, "FAIL [REQ_ASYNC_RESET] %s: q = %0h, expected %0h after reset assertion",
                   scenario, q, expected_q);
        end
        if (so !== expected_q) begin
            $fatal(1, "FAIL [REQ_ASYNC_RESET] %s: so = %0h, expected %0h after reset assertion",
                   scenario, so, expected_q);
        end
        // Deassert reset
        rst = 1'b0;
        #(CLK_PERIOD/4);
    endtask

    // Task: Apply clock edge and verify normal capture
    task automatic check_normal_capture(
        input string scenario,
        input logic [SIZE-1:0] din_val
    );
        // Setup inputs
        din = din_val;
        se = 1'b0;
        rst = 1'b0;
        expected_q = din_val;

        // Wait for clock edge
        @(posedge clk);
        #(CLK_PERIOD/4);  // Allow propagation

        if (q !== expected_q) begin
            $fatal(1, "FAIL [REQ_NORMAL_CAPTURE] %s: q = %0h, expected %0h after posedge clk",
                   scenario, q, expected_q);
        end
        if (so !== expected_q) begin
            $fatal(1, "FAIL [REQ_NORMAL_CAPTURE] %s: so = %0h, expected %0h after posedge clk",
                   scenario, so, expected_q);
        end
    endtask

    // Task: Apply clock edge and verify scan capture
    task automatic check_scan_capture(
        input string scenario,
        input logic [SIZE-1:0] si_val
    );
        // Setup inputs
        si = si_val;
        se = 1'b1;
        rst = 1'b0;
        expected_q = si_val;

        // Wait for clock edge
        @(posedge clk);
        #(CLK_PERIOD/4);  // Allow propagation

        if (q !== expected_q) begin
            $fatal(1, "FAIL [REQ_SCAN_CAPTURE] %s: q = %0h, expected %0h after posedge clk",
                   scenario, q, expected_q);
        end
        if (so !== expected_q) begin
            $fatal(1, "FAIL [REQ_SCAN_CAPTURE] %s: so = %0h, expected %0h after posedge clk",
                   scenario, so, expected_q);
        end
    endtask

    // Task: Initialize DUT to known state
    task automatic initialize_dut();
        // Apply reset to start from known state
        rst = 1'b1;
        din = {SIZE{1'b0}};
        se = 1'b0;
        si = {SIZE{1'b0}};
        #(CLK_PERIOD);
        rst = 1'b0;
        #(CLK_PERIOD/2);
        expected_q = {SIZE{1'b0}};
    endtask

    // Main test sequence
    initial begin
        // Initialize
        initialize_dut();

        // ============================================
        // [REQ_ASYNC_RESET] Tests
        // ============================================

        // Test 1: Reset when clock is low
        din = 4'hA;
        se = 1'b0;
        si = 4'h5;
        // First, set q to non-zero value
        @(posedge clk);
        #(CLK_PERIOD/4);
        expected_q = 4'hA;
        // Now apply reset while clock is low
        #(CLK_PERIOD/2);  // Wait for clock to go low
        check_async_reset("reset_clock_low");

        // Test 2: Reset when clock is high
        din = 4'hB;
        @(posedge clk);
        #(CLK_PERIOD/4);
        expected_q = 4'hB;
        // Apply reset while clock is high
        check_async_reset("reset_clock_high");

        // Test 3: Reset in normal mode (se=0)
        din = 4'hC;
        se = 1'b0;
        @(posedge clk);
        #(CLK_PERIOD/4);
        expected_q = 4'hC;
        check_async_reset("reset_normal_mode");

        // Test 4: Reset in scan mode (se=1)
        si = 4'hD;
        se = 1'b1;
        @(posedge clk);
        #(CLK_PERIOD/4);
        expected_q = 4'hD;
        check_async_reset("reset_scan_mode");

        // ============================================
        // [REQ_NORMAL_CAPTURE] Tests
        // ============================================

        // Test 5: Normal capture of zero
        check_normal_capture("normal_zero", 4'h0);

        // Test 6: Normal capture of non-zero value
        check_normal_capture("normal_nonzero", 4'hF);

        // Test 7: Normal capture of distinct input patterns
        for (int i = 0; i < 16; i++) begin
            check_normal_capture($sformatf("normal_distinct_inputs_%0d", i), i[SIZE-1:0]);
        end

        // ============================================
        // [REQ_SCAN_CAPTURE] Tests
        // ============================================

        // Test 8: Scan capture of zero
        check_scan_capture("scan_zero", 4'h0);

        // Test 9: Scan capture of non-zero value
        check_scan_capture("scan_nonzero", 4'hF);

        // Test 10: Scan capture of distinct input patterns
        for (int i = 0; i < 16; i++) begin
            check_scan_capture($sformatf("scan_distinct_inputs_%0d", i), i[SIZE-1:0]);
        end

        // ============================================
        // Additional corner case tests
        // ============================================

        // Test: Reset overrides scan mode
        si = 4'hE;
        se = 1'b1;
        din = 4'h3;
        @(posedge clk);
        #(CLK_PERIOD/4);
        expected_q = 4'hE;
        // Apply reset
        rst = 1'b1;
        #(CLK_PERIOD/4);
        expected_q = {SIZE{1'b0}};
        if (q !== expected_q) begin
            $fatal(1, "FAIL [REQ_ASYNC_RESET] reset_overrides_scan: q = %0h, expected %0h",
                   q, expected_q);
        end
        if (so !== expected_q) begin
            $fatal(1, "FAIL [REQ_ASYNC_RESET] reset_overrides_scan: so = %0h, expected %0h",
                   so, expected_q);
        end
        rst = 1'b0;
        #(CLK_PERIOD/4);

        // Test: Reset overrides normal mode
        din = 4'h7;
        se = 1'b0;
        @(posedge clk);
        #(CLK_PERIOD/4);
        expected_q = 4'h7;
        // Apply reset
        rst = 1'b1;
        #(CLK_PERIOD/4);
        expected_q = {SIZE{1'b0}};
        if (q !== expected_q) begin
            $fatal(1, "FAIL [REQ_ASYNC_RESET] reset_overrides_normal: q = %0h, expected %0h",
                   q, expected_q);
        end
        if (so !== expected_q) begin
            $fatal(1, "FAIL [REQ_ASYNC_RESET] reset_overrides_normal: so = %0h, expected %0h",
                   so, expected_q);
        end
        rst = 1'b0;
        #(CLK_PERIOD/4);

        // Test: Continuous reset assertion
        rst = 1'b1;
        #(CLK_PERIOD * 2);
        expected_q = {SIZE{1'b0}};
        if (q !== expected_q) begin
            $fatal(1, "FAIL [REQ_ASYNC_RESET] continuous_reset: q = %0h, expected %0h during continuous reset",
                   q, expected_q);
        end
        if (so !== expected_q) begin
            $fatal(1, "FAIL [REQ_ASYNC_RESET] continuous_reset: so = %0h, expected %0h during continuous reset",
                   so, expected_q);
        end
        rst = 1'b0;
        #(CLK_PERIOD/4);

        // Test: Mode switching between normal and scan
        // Normal capture
        din = 4'h9;
        se = 1'b0;
        @(posedge clk);
        #(CLK_PERIOD/4);
        expected_q = 4'h9;
        if (q !== expected_q) begin
            $fatal(1, "FAIL [REQ_NORMAL_CAPTURE] mode_switch_normal: q = %0h, expected %0h",
                   q, expected_q);
        end
        // Switch to scan mode
        si = 4'h6;
        se = 1'b1;
        @(posedge clk);
        #(CLK_PERIOD/4);
        expected_q = 4'h6;
        if (q !== expected_q) begin
            $fatal(1, "FAIL [REQ_SCAN_CAPTURE] mode_switch_scan: q = %0h, expected %0h",
                   q, expected_q);
        end
        // Switch back to normal mode
        din = 4'h1;
        se = 1'b0;
        @(posedge clk);
        #(CLK_PERIOD/4);
        expected_q = 4'h1;
        if (q !== expected_q) begin
            $fatal(1, "FAIL [REQ_NORMAL_CAPTURE] mode_switch_back_normal: q = %0h, expected %0h",
                   q, expected_q);
        end

        // Test: so always equals q
        din = 4'hA;
        se = 1'b0;
        @(posedge clk);
        #(CLK_PERIOD/4);
        if (so !== q) begin
            $fatal(1, "FAIL so_not_equal_q: so = %0h, q = %0h", so, q);
        end

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
