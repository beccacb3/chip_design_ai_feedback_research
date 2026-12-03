`timescale 1ns/1ps

module tb_dffr_async;
    parameter SIZE = 4;
    
    // DUT signals
    logic [SIZE-1:0] din;
    logic clk;
    logic rst;
    logic [SIZE-1:0] q;
    logic se;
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
                $fatal(1, "FAIL [%s]: q mismatch. Expected %0h, got %0h", test_name, exp_q, q);
            end
            if (so !== exp_q) begin
                $fatal(1, "FAIL [%s]: so mismatch. Expected %0h, got %0h", test_name, exp_q, so);
            end
        end
    endtask
    
    // Task to apply reset
    task apply_reset();
        begin
            rst = 1;
            #10;
            expected_q = 0;
            check_outputs("REQ_ASYNC_RESET", expected_q);
            rst = 0;
            #5;
        end
    endtask
    
    // Task to apply clock edge and check
    task apply_clock_edge();
        begin
            @(posedge clk);
            #1; // Small delay for output settling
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
        
        // Test 1: Asynchronous reset with clock low [REQ_ASYNC_RESET]
        begin
            rst = 1;
            #10;
            expected_q = 0;
            check_outputs("REQ_ASYNC_RESET_clock_low", expected_q);
            rst = 0;
            #5;
        end
        
        // Test 2: Asynchronous reset with clock high [REQ_ASYNC_RESET]
        begin
            @(posedge clk);
            #1;
            rst = 1;
            #10;
            expected_q = 0;
            check_outputs("REQ_ASYNC_RESET_clock_high", expected_q);
            rst = 0;
            #5;
        end
        
        // Test 3: Asynchronous reset in normal mode [REQ_ASYNC_RESET]
        begin
            se = 0;
            din = 4'hA;
            apply_clock_edge();
            expected_q = 4'hA;
            check_outputs("REQ_ASYNC_RESET_normal_mode_setup", expected_q);
            
            rst = 1;
            #10;
            expected_q = 0;
            check_outputs("REQ_ASYNC_RESET_normal_mode", expected_q);
            rst = 0;
            #5;
        end
        
        // Test 4: Asynchronous reset in scan mode [REQ_ASYNC_RESET]
        begin
            se = 1;
            si = 4'h5;
            apply_clock_edge();
            expected_q = 4'h5;
            check_outputs("REQ_ASYNC_RESET_scan_mode_setup", expected_q);
            
            rst = 1;
            #10;
            expected_q = 0;
            check_outputs("REQ_ASYNC_RESET_scan_mode", expected_q);
            rst = 0;
            se = 0;
            #5;
        end
        
        // Test 5: Normal capture - zero [REQ_NORMAL_CAPTURE]
        begin
            se = 0;
            din = 4'h0;
            apply_clock_edge();
            expected_q = 4'h0;
            check_outputs("REQ_NORMAL_CAPTURE_zero", expected_q);
        end
        
        // Test 6: Normal capture - nonzero [REQ_NORMAL_CAPTURE]
        begin
            din = 4'hF;
            apply_clock_edge();
            expected_q = 4'hF;
            check_outputs("REQ_NORMAL_CAPTURE_nonzero", expected_q);
        end
        
        // Test 7: Normal capture - distinct inputs [REQ_NORMAL_CAPTURE]
        begin
            din = 4'h3;
            apply_clock_edge();
            expected_q = 4'h3;
            check_outputs("REQ_NORMAL_CAPTURE_distinct_1", expected_q);
            
            din = 4'hC;
            apply_clock_edge();
            expected_q = 4'hC;
            check_outputs("REQ_NORMAL_CAPTURE_distinct_2", expected_q);
            
            din = 4'h5;
            apply_clock_edge();
            expected_q = 4'h5;
            check_outputs("REQ_NORMAL_CAPTURE_distinct_3", expected_q);
        end
        
        // Test 8: Scan capture - zero [REQ_SCAN_CAPTURE]
        begin
            se = 1;
            si = 4'h0;
            apply_clock_edge();
            expected_q = 4'h0;
            check_outputs("REQ_SCAN_CAPTURE_zero", expected_q);
        end
        
        // Test 9: Scan capture - nonzero [REQ_SCAN_CAPTURE]
        begin
            si = 4'hA;
            apply_clock_edge();
            expected_q = 4'hA;
            check_outputs("REQ_SCAN_CAPTURE_nonzero", expected_q);
        end
        
        // Test 10: Scan capture - distinct inputs [REQ_SCAN_CAPTURE]
        begin
            si = 4'h1;
            apply_clock_edge();
            expected_q = 4'h1;
            check_outputs("REQ_SCAN_CAPTURE_distinct_1", expected_q);
            
            si = 4'hE;
            apply_clock_edge();
            expected_q = 4'hE;
            check_outputs("REQ_SCAN_CAPTURE_distinct_2", expected_q);
            
            si = 4'h7;
            apply_clock_edge();
            expected_q = 4'h7;
            check_outputs("REQ_SCAN_CAPTURE_distinct_3", expected_q);
        end
        
        // Test 11: Verify so follows q in normal mode [REQ_NORMAL_CAPTURE]
        begin
            se = 0;
            din = 4'h9;
            apply_clock_edge();
            expected_q = 4'h9;
            check_outputs("REQ_NORMAL_CAPTURE_so_follows", expected_q);
        end
        
        // Test 12: Verify so follows q in scan mode [REQ_SCAN_CAPTURE]
        begin
            se = 1;
            si = 4'h6;
            apply_clock_edge();
            expected_q = 4'h6;
            check_outputs("REQ_SCAN_CAPTURE_so_follows", expected_q);
        end
        
        // Test 13: Reset during scan mode with clock edge [REQ_ASYNC_RESET]
        begin
            se = 1;
            si = 4'h2;
            apply_clock_edge();
            expected_q = 4'h2;
            check_outputs("REQ_ASYNC_RESET_scan_setup", expected_q);
            
            rst = 1;
            @(posedge clk);
            #1;
            expected_q = 0;
            check_outputs("REQ_ASYNC_RESET_during_clock_edge", expected_q);
            rst = 0;
            #5;
        end
        
        // Test 14: Reset during normal mode with clock edge [REQ_ASYNC_RESET]
        begin
            se = 0;
            din = 4'hB;
            apply_clock_edge();
            expected_q = 4'hB;
            check_outputs("REQ_ASYNC_RESET_normal_setup", expected_q);
            
            rst = 1;
            @(posedge clk);
            #1;
            expected_q = 0;
            check_outputs("REQ_ASYNC_RESET_during_clock_edge_normal", expected_q);
            rst = 0;
            #5;
        end
        
        // Test 15: Multiple resets [REQ_ASYNC_RESET]
        begin
            se = 0;
            din = 4'hD;
            apply_clock_edge();
            expected_q = 4'hD;
            check_outputs("REQ_ASYNC_RESET_multiple_setup", expected_q);
            
            rst = 1;
            #5;
            rst = 0;
            #5;
            rst = 1;
            #5;
            expected_q = 0;
            check_outputs("REQ_ASYNC_RESET_multiple", expected_q);
            rst = 0;
            #5;
        end
        
        // Test 16: Normal capture after reset [REQ_NORMAL_CAPTURE]
        begin
            se = 0;
            din = 4'h4;
            apply_clock_edge();
            expected_q = 4'h4;
            check_outputs("REQ_NORMAL_CAPTURE_after_reset", expected_q);
        end
        
        // Test 17: Scan capture after reset [REQ_SCAN_CAPTURE]
        begin
            se = 1;
            si = 4'h8;
            apply_clock_edge();
            expected_q = 4'h8;
            check_outputs("REQ_SCAN_CAPTURE_after_reset", expected_q);
        end
        
        // Test 18: Alternating normal and scan modes [REQ_NORMAL_CAPTURE][REQ_SCAN_CAPTURE]
        begin
            se = 0;
            din = 4'h1;
            apply_clock_edge();
            expected_q = 4'h1;
            check_outputs("REQ_NORMAL_CAPTURE_alternating_1", expected_q);
            
            se = 1;
            si = 4'h2;
            apply_clock_edge();
            expected_q = 4'h2;
            check_outputs("REQ_SCAN_CAPTURE_alternating_1", expected_q);
            
            se = 0;
            din = 4'h3;
            apply_clock_edge();
            expected_q = 4'h3;
            check_outputs("REQ_NORMAL_CAPTURE_alternating_2", expected_q);
            
            se = 1;
            si = 4'h4;
            apply_clock_edge();
            expected_q = 4'h4;
            check_outputs("REQ_SCAN_CAPTURE_alternating_2", expected_q);
        end
        
        // Test 19: Reset with all ones in data [REQ_ASYNC_RESET]
        begin
            se = 0;
            din = {SIZE{1'b1}};
            apply_clock_edge();
            expected_q = {SIZE{1'b1}};
            check_outputs("REQ_ASYNC_RESET_all_ones_setup", expected_q);
            
            rst = 1;
            #10;
            expected_q = 0;
            check_outputs("REQ_ASYNC_RESET_all_ones", expected_q);
            rst = 0;
            #5;
        end
        
        // Test 20: Reset with all ones in scan data [REQ_ASYNC_RESET]
        begin
            se = 1;
            si = {SIZE{1'b1}};
            apply_clock_edge();
            expected_q = {SIZE{1'b1}};
            check_outputs("REQ_ASYNC_RESET_scan_all_ones_setup", expected_q);
            
            rst = 1;
            #10;
            expected_q = 0;
            check_outputs("REQ_ASYNC_RESET_scan_all_ones", expected_q);
            rst = 0;
            se = 0;
            #5;
        end
        
        // Test 21: Verify no data corruption when se changes without clock [REQ_NORMAL_CAPTURE]
        begin
            se = 0;
            din = 4'hA;
            apply_clock_edge();
            expected_q = 4'hA;
            check_outputs("REQ_NORMAL_CAPTURE_no_corruption_setup", expected_q);
            
            se = 1;
            si = 4'hF;
            #10;
            check_outputs("REQ_NORMAL_CAPTURE_no_corruption", expected_q);
            se = 0;
            #5;
        end
        
        // Test 22: Verify no data corruption when din changes without clock [REQ_NORMAL_CAPTURE]
        begin
            din = 4'h5;
            #10;
            check_outputs("REQ_NORMAL_CAPTURE_din_change_no_clock", expected_q);
        end
        
        // Test 23: Verify no data corruption when si changes without clock [REQ_SCAN_CAPTURE]
        begin
            se = 1;
            si = 4'h3;
            #10;
            check_outputs("REQ_SCAN_CAPTURE_si_change_no_clock", expected_q);
            se = 0;
            #5;
        end
        
        // Test 24: Final reset to clean state [REQ_ASYNC_RESET]
        begin
            rst = 1;
            #10;
            expected_q = 0;
            check_outputs("REQ_ASYNC_RESET_final", expected_q);
            rst = 0;
            #5;
        end
        
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: Simulation timeout");
    end

endmodule
