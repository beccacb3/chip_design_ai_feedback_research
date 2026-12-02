`timescale 1ns/1ps

module tb_dffr_async;
    parameter SIZE = 4;
    
    // DUT signals
    logic [SIZE-1:0] din;
    logic            clk;
    logic            rst;
    logic [SIZE-1:0] q;
    logic            se;
    logic [SIZE-1:0] si;
    logic [SIZE-1:0] so;
    
    // Expected values
    logic [SIZE-1:0] expected_q;
    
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
    
    // Task to apply clock edge and check
    task automatic apply_and_check(input string test_name, input [SIZE-1:0] exp_q);
        begin
            @(posedge clk);
            #1; // Small delay for output settle
            if (q !== exp_q) begin
                $fatal(1, "FAIL [%s]: q = %0h, expected %0h", test_name, q, exp_q);
            end
            if (so !== exp_q) begin
                $fatal(1, "FAIL [%s]: so = %0h, expected %0h", test_name, so, exp_q);
            end
        end
    endtask
    
    // Task to check reset behavior
    task automatic check_reset(input string test_name);
        begin
            rst = 1;
            #1;
            if (q !== 0) begin
                $fatal(1, "FAIL [%s]: q = %0h, expected 0", test_name, q);
            end
            if (so !== 0) begin
                $fatal(1, "FAIL [%s]: so = %0h, expected 0", test_name, so);
            end
            rst = 0;
            #1;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        din = 0;
        rst = 0;
        se = 0;
        si = 0;
        expected_q = 0;
        
        // Wait for initial reset
        #10;
        
        // ============ REQ_ASYNC_RESET Tests ============
        
        // Test reset with clock low
        rst = 1;
        #1;
        if (q !== 0) $fatal(1, "FAIL [REQ_ASYNC_RESET]: reset_clock_low q = %0h, expected 0", q);
        if (so !== 0) $fatal(1, "FAIL [REQ_ASYNC_RESET]: reset_clock_low so = %0h, expected 0", so);
        rst = 0;
        #1;
        
        // Test reset with clock high
        @(posedge clk);
        #1;
        rst = 1;
        #1;
        if (q !== 0) $fatal(1, "FAIL [REQ_ASYNC_RESET]: reset_clock_high q = %0h, expected 0", q);
        if (so !== 0) $fatal(1, "FAIL [REQ_ASYNC_RESET]: reset_clock_high so = %0h, expected 0", so);
        rst = 0;
        #1;
        
        // Test reset in normal mode (se=0)
        se = 0;
        din = 4'hA;
        @(posedge clk);
        #1;
        rst = 1;
        #1;
        if (q !== 0) $fatal(1, "FAIL [REQ_ASYNC_RESET]: reset_normal_mode q = %0h, expected 0", q);
        if (so !== 0) $fatal(1, "FAIL [REQ_ASYNC_RESET]: reset_normal_mode so = %0h, expected 0", so);
        rst = 0;
        #1;
        
        // Test reset in scan mode (se=1)
        se = 1;
        si = 4'h5;
        @(posedge clk);
        #1;
        rst = 1;
        #1;
        if (q !== 0) $fatal(1, "FAIL [REQ_ASYNC_RESET]: reset_scan_mode q = %0h, expected 0", q);
        if (so !== 0) $fatal(1, "FAIL [REQ_ASYNC_RESET]: reset_scan_mode so = %0h, expected 0", so);
        rst = 0;
        se = 0;
        #1;
        
        // ============ REQ_NORMAL_CAPTURE Tests ============
        
        // Test normal capture with zero
        se = 0;
        din = 4'h0;
        expected_q = 4'h0;
        apply_and_check("REQ_NORMAL_CAPTURE normal_zero", expected_q);
        
        // Test normal capture with non-zero
        din = 4'hF;
        expected_q = 4'hF;
        apply_and_check("REQ_NORMAL_CAPTURE normal_nonzero", expected_q);
        
        // Test normal capture with distinct inputs
        din = 4'h3;
        expected_q = 4'h3;
        apply_and_check("REQ_NORMAL_CAPTURE normal_distinct_inputs", expected_q);
        
        din = 4'hC;
        expected_q = 4'hC;
        apply_and_check("REQ_NORMAL_CAPTURE normal_distinct_inputs", expected_q);
        
        // ============ REQ_SCAN_CAPTURE Tests ============
        
        // Test scan capture with zero
        se = 1;
        si = 4'h0;
        expected_q = 4'h0;
        apply_and_check("REQ_SCAN_CAPTURE scan_zero", expected_q);
        
        // Test scan capture with non-zero
        si = 4'hA;
        expected_q = 4'hA;
        apply_and_check("REQ_SCAN_CAPTURE scan_nonzero", expected_q);
        
        // Test scan capture with distinct inputs
        si = 4'h5;
        expected_q = 4'h5;
        apply_and_check("REQ_SCAN_CAPTURE scan_distinct_inputs", expected_q);
        
        si = 4'h9;
        expected_q = 4'h9;
        apply_and_check("REQ_SCAN_CAPTURE scan_distinct_inputs", expected_q);
        
        // ============ Additional edge cases ============
        
        // Test switching between modes
        se = 0;
        din = 4'h7;
        expected_q = 4'h7;
        apply_and_check("REQ_NORMAL_CAPTURE mode_switch", expected_q);
        
        se = 1;
        si = 4'h2;
        expected_q = 4'h2;
        apply_and_check("REQ_SCAN_CAPTURE mode_switch", expected_q);
        
        // Test reset during normal operation
        se = 0;
        din = 4'hB;
        @(posedge clk);
        #1;
        rst = 1;
        #1;
        if (q !== 0) $fatal(1, "FAIL [REQ_ASYNC_RESET]: reset_during_normal q = %0h, expected 0", q);
        if (so !== 0) $fatal(1, "FAIL [REQ_ASYNC_RESET]: reset_during_normal so = %0h, expected 0", so);
        rst = 0;
        #1;
        
        // Test reset during scan operation
        se = 1;
        si = 4'h6;
        @(posedge clk);
        #1;
        rst = 1;
        #1;
        if (q !== 0) $fatal(1, "FAIL [REQ_ASYNC_RESET]: reset_during_scan q = %0h, expected 0", q);
        if (so !== 0) $fatal(1, "FAIL [REQ_ASYNC_RESET]: reset_during_scan so = %0h, expected 0", so);
        rst = 0;
        se = 0;
        #1;
        
        // Test all bits toggling
        se = 0;
        din = 4'hF;
        expected_q = 4'hF;
        apply_and_check("REQ_NORMAL_CAPTURE all_bits_high", expected_q);
        
        din = 4'h0;
        expected_q = 4'h0;
        apply_and_check("REQ_NORMAL_CAPTURE all_bits_low", expected_q);
        
        // Final check
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: Simulation timeout");
    end
    
endmodule
