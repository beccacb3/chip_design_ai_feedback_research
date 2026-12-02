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
    
    // Task to check outputs
    task check_outputs(input string test_name, input [SIZE-1:0] exp_q);
        begin
            if (q !== exp_q) begin
                $fatal(1, "FAIL [%s]: q = %0h, expected %0h", test_name, q, exp_q);
            end
            if (so !== exp_q) begin
                $fatal(1, "FAIL [%s]: so = %0h, expected %0h", test_name, so, exp_q);
            end
        end
    endtask
    
    // Task to apply clock edge
    task apply_clock_edge();
        begin
            @(posedge clk);
            #1; // Small delay to avoid race
        end
    endtask
    
    // Task to apply reset
    task apply_reset();
        begin
            rst = 1;
            #1;
            check_outputs("REQ_ASYNC_RESET", 0);
            rst = 0;
            #1;
        end
    endtask
    
    // Test procedure
    initial begin
        // Initialize signals
        din = 0;
        rst = 0;
        se = 0;
        si = 0;
        expected_q = 0;
        
        // Wait for initial stabilization
        #10;
        
        // ============ REQ_ASYNC_RESET Tests ============
        
        // Test 1: Reset with clock low
        $display("Testing async reset with clock low...");
        rst = 1;
        #1;
        check_outputs("REQ_ASYNC_RESET reset_clock_low", 0);
        rst = 0;
        #1;
        
        // Test 2: Reset with clock high
        $display("Testing async reset with clock high...");
        @(posedge clk);
        #1;
        rst = 1;
        #1;
        check_outputs("REQ_ASYNC_RESET reset_clock_high", 0);
        rst = 0;
        #1;
        
        // Test 3: Reset in normal mode (se=0)
        $display("Testing async reset in normal mode...");
        din = 4'hA;
        apply_clock_edge();
        expected_q = 4'hA;
        check_outputs("REQ_NORMAL_CAPTURE normal_nonzero", expected_q);
        
        rst = 1;
        #1;
        check_outputs("REQ_ASYNC_RESET reset_normal_mode", 0);
        rst = 0;
        #1;
        
        // Test 4: Reset in scan mode (se=1)
        $display("Testing async reset in scan mode...");
        se = 1;
        si = 4'h5;
        apply_clock_edge();
        expected_q = 4'h5;
        check_outputs("REQ_SCAN_CAPTURE scan_nonzero", expected_q);
        
        rst = 1;
        #1;
        check_outputs("REQ_ASYNC_RESET reset_scan_mode", 0);
        rst = 0;
        se = 0;
        #1;
        
        // ============ REQ_NORMAL_CAPTURE Tests ============
        
        // Test 5: Normal capture of zero
        $display("Testing normal capture of zero...");
        din = 4'h0;
        apply_clock_edge();
        expected_q = 4'h0;
        check_outputs("REQ_NORMAL_CAPTURE normal_zero", expected_q);
        
        // Test 6: Normal capture of non-zero
        $display("Testing normal capture of non-zero...");
        din = 4'hF;
        apply_clock_edge();
        expected_q = 4'hF;
        check_outputs("REQ_NORMAL_CAPTURE normal_nonzero", expected_q);
        
        // Test 7: Normal capture with distinct inputs
        $display("Testing normal capture with distinct inputs...");
        din = 4'h3;
        apply_clock_edge();
        expected_q = 4'h3;
        check_outputs("REQ_NORMAL_CAPTURE normal_distinct_inputs", expected_q);
        
        din = 4'hC;
        apply_clock_edge();
        expected_q = 4'hC;
        check_outputs("REQ_NORMAL_CAPTURE normal_distinct_inputs", expected_q);
        
        // ============ REQ_SCAN_CAPTURE Tests ============
        
        // Test 8: Scan capture of zero
        $display("Testing scan capture of zero...");
        se = 1;
        si = 4'h0;
        apply_clock_edge();
        expected_q = 4'h0;
        check_outputs("REQ_SCAN_CAPTURE scan_zero", expected_q);
        
        // Test 9: Scan capture of non-zero
        $display("Testing scan capture of non-zero...");
        si = 4'hA;
        apply_clock_edge();
        expected_q = 4'hA;
        check_outputs("REQ_SCAN_CAPTURE scan_nonzero", expected_q);
        
        // Test 10: Scan capture with distinct inputs
        $display("Testing scan capture with distinct inputs...");
        si = 4'h5;
        apply_clock_edge();
        expected_q = 4'h5;
        check_outputs("REQ_SCAN_CAPTURE scan_distinct_inputs", expected_q);
        
        si = 4'h9;
        apply_clock_edge();
        expected_q = 4'h9;
        check_outputs("REQ_SCAN_CAPTURE scan_distinct_inputs", expected_q);
        
        // Switch back to normal mode
        se = 0;
        
        // ============ Additional Edge Cases ============
        
        // Test 11: Reset during normal operation with data present
        $display("Testing reset during normal operation...");
        din = 4'h7;
        apply_clock_edge();
        expected_q = 4'h7;
        check_outputs("REQ_NORMAL_CAPTURE normal_nonzero", expected_q);
        
        rst = 1;
        #1;
        check_outputs("REQ_ASYNC_RESET reset_normal_mode", 0);
        rst = 0;
        #1;
        
        // Test 12: Reset during scan operation with data present
        $display("Testing reset during scan operation...");
        se = 1;
        si = 4'hB;
        apply_clock_edge();
        expected_q = 4'hB;
        check_outputs("REQ_SCAN_CAPTURE scan_nonzero", expected_q);
        
        rst = 1;
        #1;
        check_outputs("REQ_ASYNC_RESET reset_scan_mode", 0);
        rst = 0;
        se = 0;
        #1;
        
        // Test 13: Verify normal operation after reset
        $display("Testing normal operation after reset...");
        din = 4'h2;
        apply_clock_edge();
        expected_q = 4'h2;
        check_outputs("REQ_NORMAL_CAPTURE normal_nonzero", expected_q);
        
        // Test 14: Verify scan operation after reset
        $display("Testing scan operation after reset...");
        se = 1;
        si = 4'h6;
        apply_clock_edge();
        expected_q = 4'h6;
        check_outputs("REQ_SCAN_CAPTURE scan_nonzero", expected_q);
        se = 0;
        
        // Test 15: Multiple clock cycles without reset
        $display("Testing multiple clock cycles...");
        din = 4'h1;
        apply_clock_edge();
        expected_q = 4'h1;
        check_outputs("REQ_NORMAL_CAPTURE normal_distinct_inputs", expected_q);
        
        din = 4'hE;
        apply_clock_edge();
        expected_q = 4'hE;
        check_outputs("REQ_NORMAL_CAPTURE normal_distinct_inputs", expected_q);
        
        din = 4'h8;
        apply_clock_edge();
        expected_q = 4'h8;
        check_outputs("REQ_NORMAL_CAPTURE normal_distinct_inputs", expected_q);
        
        // Test 16: Reset with all ones in data
        $display("Testing reset with all ones in data...");
        din = 4'hF;
        apply_clock_edge();
        expected_q = 4'hF;
        check_outputs("REQ_NORMAL_CAPTURE normal_nonzero", expected_q);
        
        rst = 1;
        #1;
        check_outputs("REQ_ASYNC_RESET reset_normal_mode", 0);
        rst = 0;
        #1;
        
        // Test 17: Scan mode with all ones
        $display("Testing scan mode with all ones...");
        se = 1;
        si = 4'hF;
        apply_clock_edge();
        expected_q = 4'hF;
        check_outputs("REQ_SCAN_CAPTURE scan_nonzero", expected_q);
        
        rst = 1;
        #1;
        check_outputs("REQ_ASYNC_RESET reset_scan_mode", 0);
        rst = 0;
        se = 0;
        #1;
        
        // Test 18: Verify so follows q in normal mode
        $display("Testing so follows q in normal mode...");
        din = 4'h4;
        apply_clock_edge();
        expected_q = 4'h4;
        check_outputs("REQ_NORMAL_CAPTURE normal_nonzero", expected_q);
        
        // Test 19: Verify so follows q in scan mode
        $display("Testing so follows q in scan mode...");
        se = 1;
        si = 4'h3;
        apply_clock_edge();
        expected_q = 4'h3;
        check_outputs("REQ_SCAN_CAPTURE scan_nonzero", expected_q);
        se = 0;
        
        // Test 20: Final reset to clean state
        $display("Testing final reset...");
        rst = 1;
        #1;
        check_outputs("REQ_ASYNC_RESET reset_normal_mode", 0);
        rst = 0;
        #1;
        
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: Testbench timeout - simulation did not complete");
    end
    
endmodule
