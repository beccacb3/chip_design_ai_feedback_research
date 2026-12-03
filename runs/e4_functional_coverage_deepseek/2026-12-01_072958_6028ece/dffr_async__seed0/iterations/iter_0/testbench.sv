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
    
    // Task to apply clock edge and check
    task apply_clock_edge(input string test_name);
        begin
            @(posedge clk);
            #1; // Small delay for output settling
            check_outputs(test_name, expected_q);
        end
    endtask
    
    // Task for asynchronous reset test
    task test_async_reset(input string scenario);
        begin
            // Set up non-reset conditions first
            rst = 0;
            se = 0;
            din = 'hA;
            si = 'h5;
            #1;
            
            // Assert reset
            rst = 1;
            #1;
            expected_q = 'h0;
            check_outputs({"ASYNC_RESET_", scenario}, expected_q);
            
            // Deassert reset
            rst = 0;
            #1;
        end
    endtask
    
    // Task for normal capture test
    task test_normal_capture(input string scenario, input [SIZE-1:0] data);
        begin
            rst = 0;
            se = 0;
            din = data;
            si = ~data; // Different from din
            expected_q = data;
            apply_clock_edge({"NORMAL_CAPTURE_", scenario});
        end
    endtask
    
    // Task for scan capture test
    task test_scan_capture(input string scenario, input [SIZE-1:0] data);
        begin
            rst = 0;
            se = 1;
            si = data;
            din = ~data; // Different from si
            expected_q = data;
            apply_clock_edge({"SCAN_CAPTURE_", scenario});
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        rst = 0;
        se = 0;
        din = 'h0;
        si = 'h0;
        expected_q = 'h0;
        
        // Wait for initial stabilization
        #10;
        
        // Test 1: Asynchronous reset with clock low [REQ_ASYNC_RESET]
        clk = 0;
        test_async_reset("CLOCK_LOW");
        
        // Test 2: Asynchronous reset with clock high [REQ_ASYNC_RESET]
        clk = 1;
        test_async_reset("CLOCK_HIGH");
        
        // Test 3: Asynchronous reset in normal mode [REQ_ASYNC_RESET]
        clk = 0;
        rst = 0;
        se = 0;
        din = 'hF;
        #1;
        rst = 1;
        #1;
        expected_q = 'h0;
        check_outputs("ASYNC_RESET_NORMAL_MODE", expected_q);
        rst = 0;
        
        // Test 4: Asynchronous reset in scan mode [REQ_ASYNC_RESET]
        rst = 0;
        se = 1;
        si = 'hF;
        #1;
        rst = 1;
        #1;
        expected_q = 'h0;
        check_outputs("ASYNC_RESET_SCAN_MODE", expected_q);
        rst = 0;
        se = 0;
        
        // Test 5: Normal capture - zero [REQ_NORMAL_CAPTURE]
        test_normal_capture("ZERO", 'h0);
        
        // Test 6: Normal capture - nonzero [REQ_NORMAL_CAPTURE]
        test_normal_capture("NONZERO", 'hA);
        
        // Test 7: Normal capture - distinct inputs [REQ_NORMAL_CAPTURE]
        test_normal_capture("DISTINCT", 'h5);
        
        // Test 8: Scan capture - zero [REQ_SCAN_CAPTURE]
        test_scan_capture("ZERO", 'h0);
        
        // Test 9: Scan capture - nonzero [REQ_SCAN_CAPTURE]
        test_scan_capture("NONZERO", 'hA);
        
        // Test 10: Scan capture - distinct inputs [REQ_SCAN_CAPTURE]
        test_scan_capture("DISTINCT", 'h5);
        
        // Test 11: Verify normal capture after scan mode [REQ_NORMAL_CAPTURE]
        rst = 0;
        se = 0;
        din = 'h3;
        si = 'hC;
        expected_q = 'h3;
        apply_clock_edge("NORMAL_AFTER_SCAN");
        
        // Test 12: Verify scan capture after normal mode [REQ_SCAN_CAPTURE]
        rst = 0;
        se = 1;
        si = 'hC;
        din = 'h3;
        expected_q = 'hC;
        apply_clock_edge("SCAN_AFTER_NORMAL");
        
        // Test 13: Multiple clock cycles with different data [REQ_NORMAL_CAPTURE]
        rst = 0;
        se = 0;
        for (int i = 0; i < 4; i++) begin
            din = i;
            si = ~i;
            expected_q = i;
            apply_clock_edge($sformatf("MULTI_CYCLE_%0d", i));
        end
        
        // Test 14: Multiple scan cycles with different data [REQ_SCAN_CAPTURE]
        rst = 0;
        se = 1;
        for (int i = 0; i < 4; i++) begin
            si = i;
            din = ~i;
            expected_q = i;
            apply_clock_edge($sformatf("MULTI_SCAN_%0d", i));
        end
        
        // Test 15: Reset during operation then continue [REQ_ASYNC_RESET]
        rst = 0;
        se = 0;
        din = 'h7;
        expected_q = 'h7;
        apply_clock_edge("BEFORE_RESET");
        
        rst = 1;
        #1;
        expected_q = 'h0;
        check_outputs("RESET_DURING_OPERATION", expected_q);
        rst = 0;
        
        // Continue normal operation after reset
        din = 'h9;
        expected_q = 'h9;
        apply_clock_edge("AFTER_RESET");
        
        // Test 16: Reset with all ones data [REQ_ASYNC_RESET]
        rst = 0;
        se = 0;
        din = {SIZE{1'b1}};
        expected_q = {SIZE{1'b1}};
        apply_clock_edge("ALL_ONES");
        
        rst = 1;
        #1;
        expected_q = 'h0;
        check_outputs("RESET_ALL_ONES", expected_q);
        rst = 0;
        
        // Test 17: Scan mode with all ones [REQ_SCAN_CAPTURE]
        se = 1;
        si = {SIZE{1'b1}};
        din = 'h0;
        expected_q = {SIZE{1'b1}};
        apply_clock_edge("SCAN_ALL_ONES");
        
        // Test 18: Reset in scan mode with all ones [REQ_ASYNC_RESET]
        rst = 1;
        #1;
        expected_q = 'h0;
        check_outputs("RESET_SCAN_ALL_ONES", expected_q);
        rst = 0;
        se = 0;
        
        // Test 19: Alternating normal and scan operations [REQ_NORMAL_CAPTURE][REQ_SCAN_CAPTURE]
        for (int i = 0; i < 3; i++) begin
            // Normal operation
            se = 0;
            din = i + 1;
            si = ~(i + 1);
            expected_q = i + 1;
            apply_clock_edge($sformatf("ALTERNATE_NORMAL_%0d", i));
            
            // Scan operation
            se = 1;
            si = i + 5;
            din = ~(i + 5);
            expected_q = i + 5;
            apply_clock_edge($sformatf("ALTERNATE_SCAN_%0d", i));
        end
        
        // Test 20: Final reset check [REQ_ASYNC_RESET]
        rst = 1;
        #1;
        expected_q = 'h0;
        check_outputs("FINAL_RESET", expected_q);
        rst = 0;
        
        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: Testbench timeout - simulation did not complete");
    end
    
endmodule
