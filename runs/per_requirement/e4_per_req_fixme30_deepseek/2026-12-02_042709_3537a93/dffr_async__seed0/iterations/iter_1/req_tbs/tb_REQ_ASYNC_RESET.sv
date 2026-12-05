`timescale 1ns/1ps

module tb_REQ_ASYNC_RESET;
    parameter SIZE = 4;
    
    logic [SIZE-1:0] din;
    logic clk;
    logic rst;
    logic [SIZE-1:0] q;
    logic se;
    logic [SIZE-1:0] si;
    logic [SIZE-1:0] so;
    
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
        forever #5 clk = ~clk;
    end
    
    // Task to check reset behavior
    task check_reset(input string scenario);
        begin
            #1; // Small delay for outputs to settle
            if (q !== '0) 
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: q not reset to 0, got %0h", scenario, q);
            if (so !== '0) 
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: so not reset to 0, got %0h", scenario, so);
        end
    endtask
    
    // Task to setup non-reset state
    task setup_non_reset_state();
        begin
            // Initialize with known values
            rst = 0;
            se = 0;
            din = 'hA;
            si = 'h5;
            @(posedge clk);
            #1;
            // Verify data loaded
            if (q !== 'hA || so !== 'hA)
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] setup: Failed to load initial data");
        end
    endtask
    
    // Task to assert reset and verify
    task do_reset_check(input string scenario);
        begin
            rst = 1;
            check_reset(scenario);
            rst = 0;
            @(posedge clk);
            #1;
        end
    endtask
    
    initial begin
        // Initialize signals
        rst = 0;
        se = 0;
        din = '0;
        si = '0;
        
        // Test 1: reset_clock_low - Reset while clock is low
        $display("Testing reset_clock_low scenario");
        setup_non_reset_state();
        // Explicitly wait for clock to be low
        wait(clk == 0);
        #1; // Ensure clock is stable low
        if (clk !== 0)
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_clock_low: clock not low before reset");
        do_reset_check("reset_clock_low");
        
        // Test 2: reset_clock_high - Reset while clock is high
        $display("Testing reset_clock_high scenario");
        setup_non_reset_state();
        // Explicitly wait for clock to be high
        wait(clk == 1);
        #1; // Ensure clock is stable high
        if (clk !== 1)
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_clock_high: clock not high before reset");
        do_reset_check("reset_clock_high");
        
        // Test 3: reset_normal_mode - Reset in normal mode (se=0)
        $display("Testing reset_normal_mode scenario");
        setup_non_reset_state();
        se = 0;
        #1;
        do_reset_check("reset_normal_mode");
        
        // Test 4: reset_scan_mode - Reset in scan mode (se=1)
        $display("Testing reset_scan_mode scenario");
        setup_non_reset_state();
        se = 1;
        #1;
        do_reset_check("reset_scan_mode");
        se = 0;
        
        // Additional edge case: Reset during clock edge
        $display("Testing reset during clock edge");
        setup_non_reset_state();
        // Align reset with clock edge
        @(posedge clk);
        rst = 1;
        #1;
        check_reset("reset_at_clock_edge");
        rst = 0;
        @(posedge clk);
        #1;
        
        // Additional edge case: Multiple resets
        $display("Testing multiple resets");
        setup_non_reset_state();
        rst = 1;
        #1;
        rst = 0;
        #1;
        rst = 1;
        check_reset("multiple_resets");
        rst = 0;
        @(posedge clk);
        #1;
        
        // Verify normal operation still works after reset
        $display("Verifying normal operation after reset");
        rst = 0;
        se = 0;
        din = 'hF;
        @(posedge clk);
        #1;
        if (q !== 'hF || so !== 'hF)
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] Normal operation after reset failed");
        
        // Verify scan operation still works after reset
        $display("Verifying scan operation after reset");
        se = 1;
        si = 'h3;
        @(posedge clk);
        #1;
        if (q !== 'h3 || so !== 'h3)
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] Scan operation after reset failed");
        se = 0;
        
        $display("PASS: [REQ_ASYNC_RESET]");
        $finish;
    end
    
    // Monitor for unexpected reset behavior
    always @(rst) begin
        if (rst === 1) begin
            #1;
            if (q !== '0)
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] Async reset monitor: q not cleared");
            if (so !== '0)
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] Async reset monitor: so not cleared");
        end
    end
    
endmodule
