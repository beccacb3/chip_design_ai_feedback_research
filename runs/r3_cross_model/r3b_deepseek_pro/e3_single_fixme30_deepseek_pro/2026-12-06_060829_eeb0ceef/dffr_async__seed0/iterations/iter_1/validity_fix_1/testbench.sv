// Self-checking testbench for dffr_async module
// Tests all behaviors and corner cases per specification

module tb_dffr_async;

    // Testbench parameters
    parameter SIZE = 4;
    parameter CLK_PERIOD = 10;
    parameter SETUP_TIME = 2;
    parameter HOLD_TIME = 2;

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

    // Test control
    integer test_count;
    integer pass_count;
    integer fail_count;

    // Loop variables declared at module scope for Icarus compatibility
    integer i;
    reg [SIZE-1:0] loop_data;
    reg [255:0] test_name_str;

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

    // Check function for immediate verification
    function automatic void check_output(string test_name, string req_id);
        if (q !== expected_q) begin
            $fatal(1, "FAIL [%s]: %s - q mismatch. Expected %0d, got %0d at time %0t",
                   req_id, test_name, expected_q, q, $time);
        end
        if (so !== expected_q) begin
            $fatal(1, "FAIL [%s]: %s - so mismatch. Expected %0d, got %0d at time %0t",
                   req_id, test_name, expected_q, so, $time);
        end
    endfunction

    // Apply reset and verify
    task automatic apply_reset;
        rst = 1'b1;
        #(SETUP_TIME);
        expected_q = {SIZE{1'b0}};
        check_output("reset_asserted", "REQ_ASYNC_RESET");
        #(CLK_PERIOD);
        check_output("reset_held", "REQ_ASYNC_RESET");
    endtask

    // Release reset
    task automatic release_reset;
        rst = 1'b0;
        #(SETUP_TIME);
    endtask

    // Apply clock edge with setup/hold timing
    task automatic apply_clock_edge;
        #(SETUP_TIME);
        @(posedge clk);
        #(HOLD_TIME);
    endtask

    // Test normal capture mode
    task automatic test_normal_capture(
        input string test_name,
        input logic [SIZE-1:0] data_in
    );
        din = data_in;
        se = 1'b0;
        si = {SIZE{1'b0}};  // Don't care in normal mode
        expected_q = data_in;
        apply_clock_edge();
        check_output(test_name, "REQ_NORMAL_CAPTURE");
    endtask

    // Test scan capture mode
    task automatic test_scan_capture(
        input string test_name,
        input logic [SIZE-1:0] scan_in
    );
        din = {SIZE{1'b0}};  // Don't care in scan mode
        se = 1'b1;
        si = scan_in;
        expected_q = scan_in;
        apply_clock_edge();
        check_output(test_name, "REQ_SCAN_CAPTURE");
    endtask

    // Test reset during various conditions
    task automatic test_reset_during_operation(
        input string test_name,
        input logic [SIZE-1:0] current_din,
        input logic current_se,
        input logic [SIZE-1:0] current_si
    );
        // Setup inputs
        din = current_din;
        se = current_se;
        si = current_si;

        // Apply reset
        rst = 1'b1;
        #(SETUP_TIME);
        expected_q = {SIZE{1'b0}};
        check_output(test_name, "REQ_ASYNC_RESET");

        // Verify reset overrides clock
        #(CLK_PERIOD);
        check_output({test_name, "_held"}, "REQ_ASYNC_RESET");

        // Release reset
        release_reset();
    endtask

    // Main test sequence
    initial begin
        // Initialize
        test_count = 0;
        pass_count = 0;
        fail_count = 0;
        din = {SIZE{1'b0}};
        se = 1'b0;
        si = {SIZE{1'b0}};
        rst = 1'b0;
        expected_q = {SIZE{1'b0}};

        // Wait for initial stabilization
        #(CLK_PERIOD * 2);

        $display("========================================");
        $display("Starting dffr_async testbench (SIZE=%0d)", SIZE);
        $display("========================================");

        // ============================================
        // [REQ_ASYNC_RESET] Tests
        // ============================================
        $display("\n--- [REQ_ASYNC_RESET] Tests ---");

        // Test 1: Reset with clock low
        test_count = test_count + 1;
        $display("Test %0d: Reset with clock low", test_count);
        din = 4'hA;
        se = 1'b0;
        si = 4'h5;
        // Ensure clock is low
        if (clk !== 1'b0) @(negedge clk);
        #(SETUP_TIME);
        rst = 1'b1;
        #(SETUP_TIME);
        expected_q = {SIZE{1'b0}};
        check_output("reset_clock_low", "REQ_ASYNC_RESET");
        release_reset();
        pass_count = pass_count + 1;

        // Test 2: Reset with clock high
        test_count = test_count + 1;
        $display("Test %0d: Reset with clock high", test_count);
        din = 4'hB;
        se = 1'b0;
        si = 4'h6;
        // Ensure clock is high
        if (clk !== 1'b1) @(posedge clk);
        #(SETUP_TIME);
        rst = 1'b1;
        #(SETUP_TIME);
        expected_q = {SIZE{1'b0}};
        check_output("reset_clock_high", "REQ_ASYNC_RESET");
        release_reset();
        pass_count = pass_count + 1;

        // Test 3: Reset during normal mode operation
        test_count = test_count + 1;
        $display("Test %0d: Reset during normal mode", test_count);
        // First capture some data
        test_normal_capture("pre_reset_normal", 4'hC);
        // Now apply reset
        test_reset_during_operation("reset_normal_mode", 4'hD, 1'b0, 4'hE);
        pass_count = pass_count + 1;

        // Test 4: Reset during scan mode operation
        test_count = test_count + 1;
        $display("Test %0d: Reset during scan mode", test_count);
        // First capture scan data
        test_scan_capture("pre_reset_scan", 4'hF);
        // Now apply reset
        test_reset_during_operation("reset_scan_mode", 4'h1, 1'b1, 4'h2);
        pass_count = pass_count + 1;

        // Test 5: Reset assertion and deassertion timing
        test_count = test_count + 1;
        $display("Test %0d: Reset assertion/deassertion timing", test_count);
        // Assert reset
        rst = 1'b1;
        #(SETUP_TIME);
        expected_q = {SIZE{1'b0}};
        check_output("reset_assert_timing", "REQ_ASYNC_RESET");
        // Deassert reset
        rst = 1'b0;
        #(SETUP_TIME);
        // q should remain 0 until next clock edge
        check_output("reset_deassert_timing", "REQ_ASYNC_RESET");
        pass_count = pass_count + 1;

        // ============================================
        // [REQ_NORMAL_CAPTURE] Tests
        // ============================================
        $display("\n--- [REQ_NORMAL_CAPTURE] Tests ---");

        // Ensure clean state
        apply_reset();
        release_reset();

        // Test 6: Normal capture of zero
        test_count = test_count + 1;
        $display("Test %0d: Normal capture zero", test_count);
        test_normal_capture("normal_zero", 4'h0);
        pass_count = pass_count + 1;

        // Test 7: Normal capture of non-zero
        test_count = test_count + 1;
        $display("Test %0d: Normal capture non-zero", test_count);
        test_normal_capture("normal_nonzero", 4'hA);
        pass_count = pass_count + 1;

        // Test 8: Normal capture of all ones
        test_count = test_count + 1;
        $display("Test %0d: Normal capture all ones", test_count);
        test_normal_capture("normal_all_ones", 4'hF);
        pass_count = pass_count + 1;

        // Test 9: Normal capture of distinct patterns
        test_count = test_count + 1;
        $display("Test %0d: Normal capture distinct patterns", test_count);
        test_normal_capture("normal_pattern_1", 4'h5);
        test_normal_capture("normal_pattern_2", 4'hA);
        test_normal_capture("normal_pattern_3", 4'h3);
        test_normal_capture("normal_pattern_4", 4'hC);
        pass_count = pass_count + 1;

        // Test 10: Normal capture with se=0, verify si is ignored
        test_count = test_count + 1;
        $display("Test %0d: Normal capture ignores si", test_count);
        din = 4'h6;
        se = 1'b0;
        si = 4'h9;  // Should be ignored
        expected_q = 4'h6;
        apply_clock_edge();
        check_output("normal_ignores_si", "REQ_NORMAL_CAPTURE");
        pass_count = pass_count + 1;

        // Test 11: Multiple normal captures in sequence
        test_count = test_count + 1;
        $display("Test %0d: Sequential normal captures", test_count);
        for (i = 0; i < 16; i = i + 1) begin
            loop_data = i[SIZE-1:0];
            $sformat(test_name_str, "seq_normal_%0d", i);
            test_normal_capture(test_name_str, loop_data);
        end
        pass_count = pass_count + 1;

        // ============================================
        // [REQ_SCAN_CAPTURE] Tests
        // ============================================
        $display("\n--- [REQ_SCAN_CAPTURE] Tests ---");

        // Ensure clean state
        apply_reset();
        release_reset();

        // Test 12: Scan capture of zero
        test_count = test_count + 1;
        $display("Test %0d: Scan capture zero", test_count);
        test_scan_capture("scan_zero", 4'h0);
        pass_count = pass_count + 1;

        // Test 13: Scan capture of non-zero
        test_count = test_count + 1;
        $display("Test %0d: Scan capture non-zero", test_count);
        test_scan_capture("scan_nonzero", 4'hA);
        pass_count = pass_count + 1;

        // Test 14: Scan capture of all ones
        test_count = test_count + 1;
        $display("Test %0d: Scan capture all ones", test_count);
        test_scan_capture("scan_all_ones", 4'hF);
        pass_count = pass_count + 1;

        // Test 15: Scan capture of distinct patterns
        test_count = test_count + 1;
        $display("Test %0d: Scan capture distinct patterns", test_count);
        test_scan_capture("scan_pattern_1", 4'h5);
        test_scan_capture("scan_pattern_2", 4'hA);
        test_scan_capture("scan_pattern_3", 4'h3);
        test_scan_capture("scan_pattern_4", 4'hC);
        pass_count = pass_count + 1;

        // Test 16: Scan capture with se=1, verify din is ignored
        test_count = test_count + 1;
        $display("Test %0d: Scan capture ignores din", test_count);
        din = 4'h6;  // Should be ignored
        se = 1'b1;
        si = 4'h9;
        expected_q = 4'h9;
        apply_clock_edge();
        check_output("scan_ignores_din", "REQ_SCAN_CAPTURE");
        pass_count = pass_count + 1;

        // Test 17: Multiple scan captures in sequence
        test_count = test_count + 1;
        $display("Test %0d: Sequential scan captures", test_count);
        for (i = 0; i < 16; i = i + 1) begin
            loop_data = i[SIZE-1:0];
            $sformat(test_name_str, "seq_scan_%0d", i);
            test_scan_capture(test_name_str, loop_data);
        end
        pass_count = pass_count + 1;

        // ============================================
        // Mode switching tests
        // ============================================
        $display("\n--- Mode Switching Tests ---");

        // Test 18: Switch from normal to scan mode
        test_count = test_count + 1;
        $display("Test %0d: Normal to scan mode switch", test_count);
        apply_reset();
        release_reset();
        test_normal_capture("mode_switch_normal", 4'h3);
        test_scan_capture("mode_switch_scan", 4'hC);
        pass_count = pass_count + 1;

        // Test 19: Switch from scan to normal mode
        test_count = test_count + 1;
        $display("Test %0d: Scan to normal mode switch", test_count);
        apply_reset();
        release_reset();
        test_scan_capture("mode_switch_scan2", 4'h7);
        test_normal_capture("mode_switch_normal2", 4'h8);
        pass_count = pass_count + 1;

        // Test 20: Rapid mode switching
        test_count = test_count + 1;
        $display("Test %0d: Rapid mode switching", test_count);
        apply_reset();
        release_reset();
        for (i = 0; i < 8; i = i + 1) begin
            if (i % 2 == 0) begin
                loop_data = i[SIZE-1:0];
                $sformat(test_name_str, "rapid_normal_%0d", i);
                test_normal_capture(test_name_str, loop_data);
            end else begin
                loop_data = (15-i)[SIZE-1:0];
                $sformat(test_name_str, "rapid_scan_%0d", i);
                test_scan_capture(test_name_str, loop_data);
            end
        end
        pass_count = pass_count + 1;

        // ============================================
        // Corner case tests
        // ============================================
        $display("\n--- Corner Case Tests ---");

        // Test 21: Reset immediately after capture
        test_count = test_count + 1;
        $display("Test %0d: Reset immediately after normal capture", test_count);
        apply_reset();
        release_reset();
        test_normal_capture("corner_capture_then_reset", 4'hF);
        // Immediately assert reset
        rst = 1'b1;
        #(SETUP_TIME);
        expected_q = {SIZE{1'b0}};
        check_output("corner_immediate_reset", "REQ_ASYNC_RESET");
        release_reset();
        pass_count = pass_count + 1;

        // Test 22: Reset coincident with clock edge
        test_count = test_count + 1;
        $display("Test %0d: Reset coincident with clock edge", test_count);
        apply_reset();
        release_reset();
        din = 4'hA;
        se = 1'b0;
        si = 4'h5;
        // Apply reset at same time as clock edge
        @(posedge clk);
        rst = 1'b1;
        #(SETUP_TIME);
        expected_q = {SIZE{1'b0}};
        check_output("corner_reset_at_edge", "REQ_ASYNC_RESET");
        release_reset();
        pass_count = pass_count + 1;

        // Test 23: se change between clock edges
        test_count = test_count + 1;
        $display("Test %0d: se change between clock edges", test_count);
        apply_reset();
        release_reset();
        // Setup for normal capture
        din = 4'h5;
        se = 1'b0;
        si = 4'hA;
        expected_q = 4'h5;
        apply_clock_edge();
        check_output("corner_se_change_normal", "REQ_NORMAL_CAPTURE");
        // Change se before next edge
        #(CLK_PERIOD/2);
        se = 1'b1;
        si = 4'hB;
        expected_q = 4'hB;
        apply_clock_edge();
        check_output("corner_se_change_scan", "REQ_SCAN_CAPTURE");
        pass_count = pass_count + 1;

        // Test 24: Data hold verification
        test_count = test_count + 1;
        $display("Test %0d: Data hold between clock edges", test_count);
        apply_reset();
        release_reset();
        test_normal_capture("hold_test_capture", 4'h9);
        // Wait without clock edge
        #(CLK_PERIOD * 2);
        check_output("hold_test_verify", "REQ_NORMAL_CAPTURE");
        pass_count = pass_count + 1;

        // Test 25: Back-to-back captures with different modes
        test_count = test_count + 1;
        $display("Test %0d: Back-to-back mode changes", test_count);
        apply_reset();
        release_reset();
        // Normal -> Scan -> Normal -> Scan
        test_normal_capture("btb_normal1", 4'h1);
        test_scan_capture("btb_scan1", 4'h2);
        test_normal_capture("btb_normal2", 4'h3);
        test_scan_capture("btb_scan2", 4'h4);
        pass_count = pass_count + 1;

        // ============================================
        // Summary
        // ============================================
        $display("\n========================================");
        $display("Test Summary:");
        $display("  Total tests: %0d", test_count);
        $display("  Passed:      %0d", pass_count);
        $display("  Failed:      %0d", fail_count);
        $display("========================================");

        if (fail_count > 0) begin
            $fatal(1, "FAIL: %0d tests failed", fail_count);
        end else begin
            $display("ALL TESTS PASSED");
            $finish;
        end
    end

    // Timeout watchdog
    initial begin
        #(CLK_PERIOD * 1000);
        $fatal(1, "FAIL: Simulation timeout - tests took too long");
    end

endmodule
