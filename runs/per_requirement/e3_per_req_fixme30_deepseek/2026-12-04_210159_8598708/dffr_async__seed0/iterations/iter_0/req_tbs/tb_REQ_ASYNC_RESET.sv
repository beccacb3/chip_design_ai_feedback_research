`timescale 1ns/1ps

module tb_REQ_ASYNC_RESET;
    parameter SIZE = 4;
    
    // DUT signals
    logic [SIZE-1:0] din;
    logic clk;
    logic rst;
    logic [SIZE-1:0] q;
    logic se;
    logic [SIZE-1:0] si;
    logic [SIZE-1:0] so;
    
    // Testbench control
    logic [SIZE-1:0] expected_q;
    integer test_count;
    
    // Clock generation
    initial clk = 0;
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
    
    // Task to check reset behavior
    task check_reset;
        input string scenario;
        begin
            // Apply reset
            rst = 1;
            #1; // Small delay for reset to propagate
            
            // Check q and so are zero
            if (q !== '0) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: q not reset to 0, got %0h", scenario, q);
            end
            if (so !== '0) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: so not reset to 0, got %0h", scenario, so);
            end
            
            // Deassert reset
            rst = 0;
            #1;
        end
    endtask
    
    // Task to setup non-zero state before reset check
    task setup_nonzero_state;
        begin
            // Setup normal mode with non-zero data
            se = 0;
            din = 'hA; // Non-zero data
            rst = 0;
            @(posedge clk);
            #1;
            
            // Verify data was captured
            if (q !== 'hA) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] setup: Failed to capture data, q=%0h", q);
            end
        end
    endtask
    
    // Task to setup non-zero state in scan mode
    task setup_nonzero_scan_state;
        begin
            // Setup scan mode with non-zero data
            se = 1;
            si = 'h5; // Non-zero scan data
            rst = 0;
            @(posedge clk);
            #1;
            
            // Verify data was captured
            if (q !== 'h5) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] setup_scan: Failed to capture scan data, q=%0h", q);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        din = '0;
        rst = 0;
        se = 0;
        si = '0;
        test_count = 0;
        
        // Wait for initial reset
        #10;
        
        // Test 1: reset_clock_low - Reset while clock is low
        $display("Testing reset_clock_low scenario...");
        // Setup non-zero state first
        setup_nonzero_state();
        test_count++;
        
        // Ensure clock is low
        wait (clk == 0);
        #1;
        check_reset("reset_clock_low");
        test_count++;
        
        // Test 2: reset_clock_high - Reset while clock is high
        $display("Testing reset_clock_high scenario...");
        // Setup non-zero state first
        setup_nonzero_state();
        test_count++;
        
        // Ensure clock is high
        wait (clk == 1);
        #1;
        check_reset("reset_clock_high");
        test_count++;
        
        // Test 3: reset_normal_mode - Reset in normal mode (se=0)
        $display("Testing reset_normal_mode scenario...");
        // Setup non-zero state in normal mode
        setup_nonzero_state();
        test_count++;
        
        // Apply reset in normal mode
        se = 0;
        rst = 1;
        #1;
        
        // Check reset
        if (q !== '0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_normal_mode: q not reset to 0, got %0h", q);
        end
        if (so !== '0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_normal_mode: so not reset to 0, got %0h", so);
        end
        rst = 0;
        test_count++;
        
        // Test 4: reset_scan_mode - Reset in scan mode (se=1)
        $display("Testing reset_scan_mode scenario...");
        // Setup non-zero state in scan mode
        setup_nonzero_scan_state();
        test_count++;
        
        // Apply reset in scan mode
        se = 1;
        rst = 1;
        #1;
        
        // Check reset
        if (q !== '0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_scan_mode: q not reset to 0, got %0h", q);
        end
        if (so !== '0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_scan_mode: so not reset to 0, got %0h", so);
        end
        rst = 0;
        test_count++;
        
        // Additional edge case: Reset during clock edge
        $display("Testing reset during clock edge...");
        // Setup non-zero state
        setup_nonzero_state();
        test_count++;
        
        // Apply reset exactly at clock edge
        @(posedge clk);
        rst = 1;
        #1;
        
        // Check reset
        if (q !== '0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_at_edge: q not reset to 0, got %0h", q);
        end
        if (so !== '0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_at_edge: so not reset to 0, got %0h", so);
        end
        rst = 0;
        test_count++;
        
        // Verify normal operation still works after reset
        $display("Verifying normal operation after reset...");
        se = 0;
        din = 'hF;
        @(posedge clk);
        #1;
        
        if (q !== 'hF) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] post_reset_normal: q not correct after reset, got %0h", q);
        end
        if (so !== 'hF) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] post_reset_normal: so not correct after reset, got %0h", so);
        end
        test_count++;
        
        // Verify scan operation still works after reset
        $display("Verifying scan operation after reset...");
        se = 1;
        si = 'h3;
        @(posedge clk);
        #1;
        
        if (q !== 'h3) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] post_reset_scan: q not correct after reset, got %0h", q);
        end
        if (so !== 'h3) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] post_reset_scan: so not correct after reset, got %0h", so);
        end
        test_count++;
        
        // All tests passed
        $display("PASS: [REQ_ASYNC_RESET]");
        $display("Total checks performed: %0d", test_count);
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_ASYNC_RESET] Testbench timeout");
    end

endmodule
