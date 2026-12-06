`timescale 1ns / 1ps

module tb_dffr_async;

    // Testbench parameters
    parameter SIZE = 4;
    parameter CLK_PERIOD = 10;
    parameter SETUP_TIME = 2;
    parameter HOLD_TIME = 2;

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

    // Check so matches q
    always @(q) begin
        if (so !== q) begin
            $fatal(1, "FAIL: so output does not match q. Expected so=%0d, got so=%0d", q, so);
        end
    end

    // Main test sequence
    initial begin
        // Initialize signals
        clk = 0;
        rst = 0;
        din = '0;
        se = 0;
        si = '0;
        expected_q = '0;

        // Wait for initial stabilization
        #(CLK_PERIOD * 2);

        // Test 1: Asynchronous reset assertion
        $display("Test 1: Asynchronous reset assertion");
        test_async_reset();

        // Test 2: Normal data capture (se=0)
        $display("Test 2: Normal data capture");
        test_normal_capture();

        // Test 3: Scan mode data capture (se=1)
        $display("Test 3: Scan mode data capture");
        test_scan_capture();

        // Test 4: Reset priority over clock
        $display("Test 4: Reset priority over clock");
        test_reset_priority();

        // Test 5: Mode switching between normal and scan
        $display("Test 5: Mode switching");
        test_mode_switching();

        // Test 6: Corner cases with all zeros and all ones
        $display("Test 6: Corner case data values");
        test_corner_data_values();

        // Test 7: Reset during scan mode
        $display("Test 7: Reset during scan mode");
        test_reset_during_scan();

        // Test 8: Multiple clock edges without reset
        $display("Test 8: Multiple clock edges");
        test_multiple_clocks();

        // Test 9: Reset release and immediate capture
        $display("Test 9: Reset release and capture");
        test_reset_release_capture();

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task: Apply asynchronous reset and verify
    task automatic test_async_reset;
        begin
            // Set some non-zero data
            din = 4'b1010;
            si = 4'b0101;
            se = 0;
            @(posedge clk);
            #(HOLD_TIME);

            // Assert reset
            rst = 1;
            #(SETUP_TIME);
            expected_q = '0;
            if (q !== expected_q) begin
                $fatal(1, "FAIL: Async reset did not clear q. Expected %0d, got %0d", expected_q, q);
            end
            if (so !== expected_q) begin
                $fatal(1, "FAIL: Async reset did not clear so. Expected %0d, got %0d", expected_q, so);
            end

            // De-assert reset
            rst = 0;
            #(SETUP_TIME);
            $display("  Async reset test passed");
        end
    endtask

    // Task: Test normal data capture
    task automatic test_normal_capture;
        begin
            rst = 0;
            se = 0;
            din = 4'b1100;
            expected_q = din;
            @(posedge clk);
            #(HOLD_TIME);
            if (q !== expected_q) begin
                $fatal(1, "FAIL: Normal capture failed. Expected %0d, got %0d", expected_q, q);
            end

            // Test another value
            din = 4'b0011;
            expected_q = din;
            @(posedge clk);
            #(HOLD_TIME);
            if (q !== expected_q) begin
                $fatal(1, "FAIL: Normal capture failed on second value. Expected %0d, got %0d", expected_q, q);
            end
            $display("  Normal capture test passed");
        end
    endtask

    // Task: Test scan mode capture
    task automatic test_scan_capture;
        begin
            rst = 0;
            se = 1;
            si = 4'b1111;
            expected_q = si;
            @(posedge clk);
            #(HOLD_TIME);
            if (q !== expected_q) begin
                $fatal(1, "FAIL: Scan capture failed. Expected %0d, got %0d", expected_q, q);
            end

            // Test another scan value
            si = 4'b0000;
            expected_q = si;
            @(posedge clk);
            #(HOLD_TIME);
            if (q !== expected_q) begin
                $fatal(1, "FAIL: Scan capture failed on second value. Expected %0d, got %0d", expected_q, q);
            end
            $display("  Scan capture test passed");
        end
    endtask

    // Task: Test reset priority over clock
    task automatic test_reset_priority;
        begin
            // Set up data
            din = 4'b1010;
            se = 0;
            @(posedge clk);
            #(HOLD_TIME);

            // Apply reset just before clock edge
            rst = 1;
            #(SETUP_TIME);
            expected_q = '0;
            if (q !== expected_q) begin
                $fatal(1, "FAIL: Reset did not take priority before clock. Expected %0d, got %0d", expected_q, q);
            end

            // Clock edge while reset is asserted
            @(posedge clk);
            #(HOLD_TIME);
            if (q !== expected_q) begin
                $fatal(1, "FAIL: Reset did not hold priority during clock. Expected %0d, got %0d", expected_q, q);
            end

            // Release reset
            rst = 0;
            #(SETUP_TIME);
            $display("  Reset priority test passed");
        end
    endtask

    // Task: Test mode switching
    task automatic test_mode_switching;
        begin
            rst = 0;
            // Normal mode capture
            se = 0;
            din = 4'b1001;
            expected_q = din;
            @(posedge clk);
            #(HOLD_TIME);
            if (q !== expected_q) begin
                $fatal(1, "FAIL: Mode switch: normal capture failed. Expected %0d, got %0d", expected_q, q);
            end

            // Switch to scan mode
            se = 1;
            si = 4'b0110;
            expected_q = si;
            @(posedge clk);
            #(HOLD_TIME);
            if (q !== expected_q) begin
                $fatal(1, "FAIL: Mode switch: scan capture failed. Expected %0d, got %0d", expected_q, q);
            end

            // Switch back to normal mode
            se = 0;
            din = 4'b0101;
            expected_q = din;
            @(posedge clk);
            #(HOLD_TIME);
            if (q !== expected_q) begin
                $fatal(1, "FAIL: Mode switch: back to normal failed. Expected %0d, got %0d", expected_q, q);
            end
            $display("  Mode switching test passed");
        end
    endtask

    // Task: Test corner case data values
    task automatic test_corner_data_values;
        begin
            rst = 0;
            se = 0;

            // All ones
            din = {SIZE{1'b1}};
            expected_q = din;
            @(posedge clk);
            #(HOLD_TIME);
            if (q !== expected_q) begin
                $fatal(1, "FAIL: All ones capture failed. Expected %0d, got %0d", expected_q, q);
            end

            // All zeros
            din = {SIZE{1'b0}};
            expected_q = din;
            @(posedge clk);
            #(HOLD_TIME);
            if (q !== expected_q) begin
                $fatal(1, "FAIL: All zeros capture failed. Expected %0d, got %0d", expected_q, q);
            end

            // Alternating pattern
            din = 4'b0101;
            expected_q = din;
            @(posedge clk);
            #(HOLD_TIME);
            if (q !== expected_q) begin
                $fatal(1, "FAIL: Alternating pattern capture failed. Expected %0d, got %0d", expected_q, q);
            end
            $display("  Corner data values test passed");
        end
    endtask

    // Task: Test reset during scan mode
    task automatic test_reset_during_scan;
        begin
            // Set up scan mode
            rst = 0;
            se = 1;
            si = 4'b1111;
            @(posedge clk);
            #(HOLD_TIME);

            // Assert reset during scan mode
            rst = 1;
            #(SETUP_TIME);
            expected_q = '0;
            if (q !== expected_q) begin
                $fatal(1, "FAIL: Reset during scan mode failed. Expected %0d, got %0d", expected_q, q);
            end

            // De-assert reset
            rst = 0;
            #(SETUP_TIME);
            $display("  Reset during scan test passed");
        end
    endtask

    // Task: Test multiple clock edges
    task automatic test_multiple_clocks;
        integer i;
        begin
            rst = 0;
            se = 0;

            // Sequence of values
            for (i = 0; i < 4; i++) begin
                din = i[SIZE-1:0];
                expected_q = din;
                @(posedge clk);
                #(HOLD_TIME);
                if (q !== expected_q) begin
                    $fatal(1, "FAIL: Multiple clocks: value %0d failed. Expected %0d, got %0d", i, expected_q, q);
                end
            end
            $display("  Multiple clock edges test passed");
        end
    endtask

    // Task: Test reset release and immediate capture
    task automatic test_reset_release_capture;
        begin
            // Assert reset
            rst = 1;
            #(SETUP_TIME);
            expected_q = '0;

            // Release reset and set up data
            rst = 0;
            din = 4'b1100;
            se = 0;
            expected_q = din;

            // Wait for clock edge
            @(posedge clk);
            #(HOLD_TIME);
            if (q !== expected_q) begin
                $fatal(1, "FAIL: Reset release capture failed. Expected %0d, got %0d", expected_q, q);
            end
            $display("  Reset release and capture test passed");
        end
    endtask

    // Timeout protection
    initial begin
        #1000;
        $fatal(1, "FAIL: Testbench timeout - simulation did not complete");
    end

endmodule
