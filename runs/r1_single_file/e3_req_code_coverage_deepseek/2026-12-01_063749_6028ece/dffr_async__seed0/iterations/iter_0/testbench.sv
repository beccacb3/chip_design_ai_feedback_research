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
                $fatal(1, "FAIL [%s]: q = %0h, expected %0h", test_name, q, exp_q);
            end
            if (so !== exp_q) begin
                $fatal(1, "FAIL [%s]: so = %0h, expected %0h", test_name, so, exp_q);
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
    task apply_clock_edge(input string test_name);
        begin
            @(posedge clk);
            #1; // Small delay for output to settle
            check_outputs(test_name, expected_q);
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
        
        // Wait for initial stabilization
        #10;
        
        // Test 1: [REQ_ASYNC_RESET] - Reset with clock low
        $display("Test 1: Reset with clock low");
        rst = 1;
        #10;
        expected_q = 0;
        check_outputs("REQ_ASYNC_RESET", expected_q);
        rst = 0;
        #5;
        
        // Test 2: [REQ_ASYNC_RESET] - Reset with clock high
        $display("Test 2: Reset with clock high");
        @(posedge clk);
        #1;
        rst = 1;
        #10;
        expected_q = 0;
        check_outputs("REQ_ASYNC_RESET", expected_q);
        rst = 0;
        #5;
        
        // Test 3: [REQ_ASYNC_RESET] - Reset in normal mode
        $display("Test 3: Reset in normal mode");
        se = 0;
        din = 4'hA;
        @(posedge clk);
        #1;
        expected_q = 4'hA;
        check_outputs("REQ_NORMAL_CAPTURE", expected_q);
        rst = 1;
        #10;
        expected_q = 0;
        check_outputs("REQ_ASYNC_RESET", expected_q);
        rst = 0;
        #5;
        
        // Test 4: [REQ_ASYNC_RESET] - Reset in scan mode
        $display("Test 4: Reset in scan mode");
        se = 1;
        si = 4'hB;
        @(posedge clk);
        #1;
        expected_q = 4'hB;
        check_outputs("REQ_SCAN_CAPTURE", expected_q);
        rst = 1;
        #10;
        expected_q = 0;
        check_outputs("REQ_ASYNC_RESET", expected_q);
        rst = 0;
        se = 0;
        #5;
        
        // Test 5: [REQ_NORMAL_CAPTURE] - Normal capture zero
        $display("Test 5: Normal capture zero");
        din = 4'h0;
        se = 0;
        @(posedge clk);
        #1;
        expected_q = 4'h0;
        check_outputs("REQ_NORMAL_CAPTURE", expected_q);
        
        // Test 6: [REQ_NORMAL_CAPTURE] - Normal capture nonzero
        $display("Test 6: Normal capture nonzero");
        din = 4'h5;
        @(posedge clk);
        #1;
        expected_q = 4'h5;
        check_outputs("REQ_NORMAL_CAPTURE", expected_q);
        
        // Test 7: [REQ_NORMAL_CAPTURE] - Normal capture distinct inputs
        $display("Test 7: Normal capture distinct inputs");
        din = 4'hF;
        @(posedge clk);
        #1;
        expected_q = 4'hF;
        check_outputs("REQ_NORMAL_CAPTURE", expected_q);
        
        din = 4'h3;
        @(posedge clk);
        #1;
        expected_q = 4'h3;
        check_outputs("REQ_NORMAL_CAPTURE", expected_q);
        
        // Test 8: [REQ_SCAN_CAPTURE] - Scan capture zero
        $display("Test 8: Scan capture zero");
        se = 1;
        si = 4'h0;
        @(posedge clk);
        #1;
        expected_q = 4'h0;
        check_outputs("REQ_SCAN_CAPTURE", expected_q);
        
        // Test 9: [REQ_SCAN_CAPTURE] - Scan capture nonzero
        $display("Test 9: Scan capture nonzero");
        si = 4'h7;
        @(posedge clk);
        #1;
        expected_q = 4'h7;
        check_outputs("REQ_SCAN_CAPTURE", expected_q);
        
        // Test 10: [REQ_SCAN_CAPTURE] - Scan capture distinct inputs
        $display("Test 10: Scan capture distinct inputs");
        si = 4'hC;
        @(posedge clk);
        #1;
        expected_q = 4'hC;
        check_outputs("REQ_SCAN_CAPTURE", expected_q);
        
        si = 4'h2;
        @(posedge clk);
        #1;
        expected_q = 4'h2;
        check_outputs("REQ_SCAN_CAPTURE", expected_q);
        
        // Test 11: [REQ_NORMAL_CAPTURE] - Verify normal mode after scan
        $display("Test 11: Normal mode after scan");
        se = 0;
        din = 4'h9;
        @(posedge clk);
        #1;
        expected_q = 4'h9;
        check_outputs("REQ_NORMAL_CAPTURE", expected_q);
        
        // Test 12: [REQ_ASYNC_RESET] - Final reset check
        $display("Test 12: Final reset check");
        rst = 1;
        #10;
        expected_q = 0;
        check_outputs("REQ_ASYNC_RESET", expected_q);
        rst = 0;
        
        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: Simulation timeout");
    end
    
endmodule
