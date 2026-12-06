`timescale 1ns / 1ps

module tb_dffr_async;

    // -------------------------------------------------------------------------
    // Parameters and constants
    // -------------------------------------------------------------------------
    localparam SIZE = 4;                // Test width
    localparam CLK_PERIOD = 10;         // Clock period in time units

    // -------------------------------------------------------------------------
    // DUT signals
    // -------------------------------------------------------------------------
    logic [SIZE-1:0] din;
    logic            clk;
    logic            rst;
    wire  [SIZE-1:0] q;
    logic            se;
    logic [SIZE-1:0] si;
    wire  [SIZE-1:0] so;

    // -------------------------------------------------------------------------
    // DUT instantiation
    // -------------------------------------------------------------------------
    dffr_async #(.SIZE(SIZE)) dut (
        .din(din),
        .clk(clk),
        .rst(rst),
        .q  (q),
        .se (se),
        .si (si),
        .so (so)
    );

    // -------------------------------------------------------------------------
    // Clock generation
    // -------------------------------------------------------------------------
    initial clk = 1'b0;
    always #(CLK_PERIOD/2) clk = ~clk;

    // -------------------------------------------------------------------------
    // Test control and expected value tracking
    // -------------------------------------------------------------------------
    logic [SIZE-1:0] expected_q;

    // -------------------------------------------------------------------------
    // Helper tasks
    // -------------------------------------------------------------------------

    // Apply reset and verify immediate asynchronous clear
    task automatic apply_reset_and_check();
        rst = 1'b1;
        #1;  // Allow delta propagation
        expected_q = '0;
        if (q !== expected_q) begin
            $fatal(1, "[REQ_ASYNC_RESET] FAIL: After asserting rst, q = %0h, expected %0h", q, expected_q);
        end
        if (so !== expected_q) begin
            $fatal(1, "[REQ_ASYNC_RESET] FAIL: After asserting rst, so = %0h, expected %0h", so, expected_q);
        end
    endtask

    // Deassert reset and wait a small time
    task automatic release_reset();
        rst = 1'b0;
        #1;
    endtask

    // Apply a full clock cycle with given din/si/se, then check outputs
    task automatic apply_clock_and_check(
        input logic [SIZE-1:0] din_val,
        input logic [SIZE-1:0] si_val,
        input logic            se_val,
        input string           req_tag
    );
        // Drive inputs away from clock edge
        din = din_val;
        si  = si_val;
        se  = se_val;
        @(negedge clk);  // Wait until negedge to avoid races
        @(posedge clk);  // Sample on posedge
        #1;              // Allow DUT to update

        // Update expected value
        if (se_val)
            expected_q = si_val;
        else
            expected_q = din_val;

        if (q !== expected_q) begin
            $fatal(1, "%s FAIL: After posedge clk, q = %0h, expected %0h", req_tag, q, expected_q);
        end
        if (so !== expected_q) begin
            $fatal(1, "%s FAIL: After posedge clk, so = %0h, expected %0h", req_tag, so, expected_q);
        end
    endtask

    // -------------------------------------------------------------------------
    // Main test sequence
    // -------------------------------------------------------------------------
    initial begin
        // Initialize inputs
        din = '0;
        si  = '0;
        se  = 1'b0;
        rst = 1'b0;
        expected_q = '0;

        // Wait for initial stabilization
        #(CLK_PERIOD);

        // =====================================================================
        // [REQ_ASYNC_RESET] Asynchronous reset tests
        // =====================================================================

        // --- reset_clock_low: Assert reset while clock is low ---
        @(negedge clk);  // Ensure clock is low
        apply_reset_and_check();

        // --- reset_clock_high: Assert reset while clock is high ---
        release_reset();
        @(posedge clk);  // Clock goes high
        apply_reset_and_check();

        // --- reset_normal_mode: Assert reset during normal operation ---
        release_reset();
        se = 1'b0;
        din = 4'b1010;
        si  = 4'b0101;
        // Apply a normal capture to set a known state
        apply_clock_and_check(din, si, se, "[REQ_NORMAL_CAPTURE]");
        // Now assert reset
        apply_reset_and_check();

        // --- reset_scan_mode: Assert reset during scan mode ---
        release_reset();
        se = 1'b1;
        din = 4'b1100;
        si  = 4'b0011;
        // Apply a scan capture to set a known state
        apply_clock_and_check(din, si, se, "[REQ_SCAN_CAPTURE]");
        // Now assert reset
        apply_reset_and_check();

        // =====================================================================
        // [REQ_NORMAL_CAPTURE] Normal mode tests (se=0)
        // =====================================================================
        release_reset();
        se = 1'b0;

        // --- normal_zero: Capture all zeros ---
        din = 4'b0000;
        si  = 4'b1111;  // Different from din to ensure se is not active
        apply_clock_and_check(din, si, se, "[REQ_NORMAL_CAPTURE]");

        // --- normal_nonzero: Capture all ones ---
        din = 4'b1111;
        si  = 4'b0000;
        apply_clock_and_check(din, si, se, "[REQ_NORMAL_CAPTURE]");

        // --- normal_distinct_inputs: Capture alternating pattern ---
        din = 4'b1010;
        si  = 4'b0101;
        apply_clock_and_check(din, si, se, "[REQ_NORMAL_CAPTURE]");

        // =====================================================================
        // [REQ_SCAN_CAPTURE] Scan mode tests (se=1)
        // =====================================================================
        release_reset();
        se = 1'b1;

        // --- scan_zero: Capture all zeros ---
        din = 4'b1111;  // Different from si to ensure din is ignored
        si  = 4'b0000;
        apply_clock_and_check(din, si, se, "[REQ_SCAN_CAPTURE]");

        // --- scan_nonzero: Capture all ones ---
        din = 4'b0000;
        si  = 4'b1111;
        apply_clock_and_check(din, si, se, "[REQ_SCAN_CAPTURE]");

        // --- scan_distinct_inputs: Capture alternating pattern ---
        din = 4'b0101;
        si  = 4'b1010;
        apply_clock_and_check(din, si, se, "[REQ_SCAN_CAPTURE]");

        // =====================================================================
        // Additional corner: Reset overrides scan enable
        // =====================================================================
        // Set up scan mode with non-zero data, then assert reset
        release_reset();
        se = 1'b1;
        din = 4'b1111;
        si  = 4'b1111;
        apply_clock_and_check(din, si, se, "[REQ_SCAN_CAPTURE]");
        // Assert reset while se is still high
        apply_reset_and_check();

        // =====================================================================
        // All tests passed
        // =====================================================================
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
