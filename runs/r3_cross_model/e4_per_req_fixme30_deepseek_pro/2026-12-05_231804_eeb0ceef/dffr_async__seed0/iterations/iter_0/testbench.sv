`timescale 1ns/1ps

// ===== Requirement Group: REQ_NORMAL_CAPTURE =====
module tb_REQ_NORMAL_CAPTURE;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam SIZE = 8;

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
    initial clk = 1'b0;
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
        rst = 1'b1;
        din = '0;
        se  = 1'b0;
        si  = '0;
        @(posedge clk);
        #1; // small delay to allow reset to propagate
        if (q !== '0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] After async reset, q should be 0, got %0d", q); end
        end
        if (so !== '0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] After async reset, so should be 0, got %0d", so); end
        end
        rst = 1'b0;
        expected_q = '0;
    endtask

    // Task to perform a normal capture cycle
    task automatic normal_capture(input logic [SIZE-1:0] data);
        // Ensure we are in normal mode
        se  = 1'b0;
        rst = 1'b0;
        din = data;
        si  = '1; // set si to non-zero to ensure it is not captured
        @(posedge clk);
        #1; // small delay to allow DUT to update
        expected_q = data;
        if (q !== expected_q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] q mismatch: expected %0d, got %0d", expected_q, q); end
        end
        if (so !== expected_q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] so mismatch: expected %0d, got %0d", expected_q, so); end
        end
    endtask

    // Task to verify that q and so hold their value when no capture occurs
    task automatic verify_hold(input logic [SIZE-1:0] expected_val);
        #1;
        if (q !== expected_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] q should hold value %0d, got %0d", expected_val, q); end
        end
        if (so !== expected_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] so should hold value %0d, got %0d", expected_val, so); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize inputs
        din = '0;
        se  = 1'b0;
        si  = '0;
        rst = 1'b1;
        expected_q = '0;

        // Wait a few clock cycles with reset asserted
        repeat(3) @(posedge clk);
        #1;
        if (q !== '0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] q should be 0 during reset, got %0d", q); end
        end
        if (so !== '0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] so should be 0 during reset, got %0d", so); end
        end

        // Release reset
        rst = 1'b0;
        @(posedge clk);
        #1;
        // After reset release, q should still be 0 until next posedge
        if (q !== '0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] After reset release, q should remain 0, got %0d", q); end
        end

        // Apply reset again to start clean
        apply_reset();

        // =============================================
        // Scenario: normal_zero
        // Capture zero value with se=0, rst=0
        // =============================================
        $display("Running normal_zero test...");
        normal_capture('0);
        // Verify hold after capture
        @(negedge clk); // move away from edge
        verify_hold('0);

        // =============================================
        // Scenario: normal_nonzero
        // Capture non-zero value with se=0, rst=0
        // =============================================
        $display("Running normal_nonzero test...");
        normal_capture(8'hA5);
        @(negedge clk);
        verify_hold(8'hA5);

        // Capture another non-zero value
        normal_capture(8'h5A);
        @(negedge clk);
        verify_hold(8'h5A);

        // =============================================
        // Scenario: normal_distinct_inputs
        // Capture multiple distinct values sequentially
        // =============================================
        $display("Running normal_distinct_inputs test...");
        normal_capture(8'h00);
        @(negedge clk);
        verify_hold(8'h00);

        normal_capture(8'hFF);
        @(negedge clk);
        verify_hold(8'hFF);

        normal_capture(8'h33);
        @(negedge clk);
        verify_hold(8'h33);

        normal_capture(8'hCC);
        @(negedge clk);
        verify_hold(8'hCC);

        normal_capture(8'h55);
        @(negedge clk);
        verify_hold(8'h55);

        normal_capture(8'hAA);
        @(negedge clk);
        verify_hold(8'hAA);

        // =============================================
        // Additional corner case: Verify that se=1 does NOT capture din
        // (This confirms normal capture is disabled when se=1)
        // =============================================
        $display("Verifying se=1 prevents normal capture...");
        // First capture a known value
        normal_capture(8'h12);
        @(negedge clk);
        verify_hold(8'h12);

        // Now set se=1 and change din, value should not be captured
        se  = 1'b1;
        din = 8'hED;
        si  = 8'h34; // scan data
        @(posedge clk);
        #1;
        // q should now be si (scan data), not din
        if (q !== 8'h34) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] With se=1, q should capture si (0x34), got 0x%0h", q); end
        end
        if (so !== 8'h34) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] With se=1, so should capture si (0x34), got 0x%0h", so); end
        end
        expected_q = 8'h34;

        // Return to normal mode and verify normal capture resumes
        se  = 1'b0;
        din = 8'h78;
        @(posedge clk);
        #1;
        expected_q = 8'h78;
        if (q !== expected_q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] After returning to normal mode, q mismatch: expected 0x%0h, got 0x%0h", expected_q, q); end
        end
        if (so !== expected_q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] After returning to normal mode, so mismatch: expected 0x%0h, got 0x%0h", expected_q, so); end
        end

        // =============================================
        // Corner case: Verify that rst overrides normal capture
        // =============================================
        $display("Verifying rst overrides normal capture...");
        apply_reset();
        normal_capture(8'hAB);
        @(negedge clk);
        verify_hold(8'hAB);

        // Assert reset asynchronously (not at posedge)
        #3;
        rst = 1'b1;
        #1;
        if (q !== '0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] Async reset should immediately clear q, got 0x%0h", q); end
        end
        if (so !== '0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_NORMAL_CAPTURE] Async reset should immediately clear so, got 0x%0h", so); end
        end
        expected_q = '0;
        rst = 1'b0;

        // =============================================
        // All tests passed
        // =============================================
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
    wire [SIZE-1:0] q;
    logic se;
    logic [SIZE-1:0] si;
    wire [SIZE-1:0] so;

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
        input logic [SIZE-1:0] scan_input,
        input string scenario_name
    );
        // Setup: ensure reset is deasserted and se is high
        rst = 0;
        se = 1;
        si = scan_input;
        din = ~scan_input; // Set din to opposite to verify si is selected
        expected_q = scan_input;

        // Wait for setup time before clock edge
        #(SETUP_TIME);

        // Apply clock edge
        @(posedge clk);

        // Wait for hold time after clock edge
        #(HOLD_TIME);

        // Check q output
        if (q !== expected_q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] %s: q mismatch. Expected %0h, got %0h",
                   scenario_name, expected_q, q); end
        end

        // Check so output (should equal q)
        if (so !== expected_q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] %s: so mismatch. Expected %0h, got %0h",
                   scenario_name, expected_q, so); end
        end

        // Verify so equals q
        if (so !== q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] %s: so does not equal q. so=%0h, q=%0h",
                   scenario_name, so, q); end
        end
    endtask

    // Task to verify scan mode does not capture din
    task automatic verify_scan_ignores_din(
        input logic [SIZE-1:0] scan_val,
        input logic [SIZE-1:0] din_val
    );
        rst = 0;
        se = 1;
        si = scan_val;
        din = din_val;
        expected_q = scan_val;

        #(SETUP_TIME);
        @(posedge clk);
        #(HOLD_TIME);

        if (q !== expected_q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] scan_ignores_din: q mismatch. Expected %0h, got %0h",
                   expected_q, q); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        din = '0;
        si = '0;
        se = 0;
        rst = 0;
        expected_q = '0;

        // Apply reset to start from known state
        apply_reset();

        // Verify reset state
        if (q !== '0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] After reset, q should be 0, got %0h", q); end
        end

        // Test 1: scan_zero - Capture zero through scan
        check_scan_capture('0, "scan_zero");

        // Test 2: scan_nonzero - Capture non-zero pattern through scan
        check_scan_capture(8'hA5, "scan_nonzero");

        // Test 3: scan_distinct_inputs - Verify multiple distinct scan inputs
        check_scan_capture(8'hFF, "scan_distinct_inputs_FF");
        check_scan_capture(8'h00, "scan_distinct_inputs_00");
        check_scan_capture(8'h55, "scan_distinct_inputs_55");
        check_scan_capture(8'hAA, "scan_distinct_inputs_AA");
        check_scan_capture(8'h12, "scan_distinct_inputs_12");
        check_scan_capture(8'h34, "scan_distinct_inputs_34");

        // Additional verification: scan mode ignores din
        verify_scan_ignores_din(8'h5A, 8'hA5);
        verify_scan_ignores_din(8'h0F, 8'hF0);
        verify_scan_ignores_din(8'h33, 8'hCC);

        // Verify that after scan operations, normal operation still works
        // (brief sanity check that se=0 captures din)
        rst = 0;
        se = 0;
        din = 8'h77;
        expected_q = 8'h77;
        #(SETUP_TIME);
        @(posedge clk);
        #(HOLD_TIME);
        if (q !== expected_q) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCAN_CAPTURE] normal_mode_after_scan: q mismatch. Expected %0h, got %0h",
                   expected_q, q); end
        end

        // All checks passed
        $display("PASS: [REQ_SCAN_CAPTURE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module dffr_async_combined_tb;
    tb_REQ_NORMAL_CAPTURE u_REQ_NORMAL_CAPTURE();
    tb_REQ_SCAN_CAPTURE u_REQ_SCAN_CAPTURE();

    initial begin
        wait (u_REQ_NORMAL_CAPTURE.__req_done && u_REQ_SCAN_CAPTURE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
