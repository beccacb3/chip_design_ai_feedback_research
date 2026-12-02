`timescale 1ns/1ps

module tb_dffr_async;
    parameter SIZE = 4;
    
    // DUT signals
    reg [SIZE-1:0] din;
    reg clk;
    reg rst;
    wire [SIZE-1:0] q;
    reg se;
    reg [SIZE-1:0] si;
    wire [SIZE-1:0] so;
    
    // Expected values
    reg [SIZE-1:0] expected_q;
    
    // Clock period
    localparam CLK_PERIOD = 10;
    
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
    
    // Task to check outputs
    task check_outputs(input string test_name, input [SIZE-1:0] expected);
        begin
            if (q !== expected) begin
                $fatal(1, "FAIL [%s]: q = %0h, expected %0h", test_name, q, expected);
            end
            if (so !== expected) begin
                $fatal(1, "FAIL [%s]: so = %0h, expected %0h", test_name, so, expected);
            end
        end
    endtask
    
    // Task to apply reset
    task apply_reset;
        begin
            rst = 1;
            #(CLK_PERIOD/2);
            expected_q = 0;
            check_outputs("REQ_ASYNC_RESET reset_clock_low", expected_q);
            rst = 0;
            #(CLK_PERIOD/2);
        end
    endtask
    
    // Task to apply clock edge and check capture
    task apply_clock_edge(input string test_name);
        begin
            #(CLK_PERIOD/2);
            // Sample after clock edge
            #1;
            check_outputs(test_name, expected_q);
            #(CLK_PERIOD/2 - 1);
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
        #(CLK_PERIOD);
        
        // ============ REQ_ASYNC_RESET Tests ============
        
        // Test reset with clock low
        $display("Testing REQ_ASYNC_RESET: reset_clock_low");
        rst = 1;
        #(CLK_PERIOD/2);
        expected_q = 0;
        check_outputs("REQ_ASYNC_RESET reset_clock_low", expected_q);
        rst = 0;
        #(CLK_PERIOD/2);
        
        // Test reset with clock high
        $display("Testing REQ_ASYNC_RESET: reset_clock_high");
        #(CLK_PERIOD/2); // Wait for clock high
        rst = 1;
        #(CLK_PERIOD/2);
        expected_q = 0;
        check_outputs("REQ_ASYNC_RESET reset_clock_high", expected_q);
        rst = 0;
        #(CLK_PERIOD/2);
        
        // Test reset in normal mode
        $display("Testing REQ_ASYNC_RESET: reset_normal_mode");
        se = 0;
        din = 4'hA;
        #(CLK_PERIOD/2);
        rst = 1;
        #(CLK_PERIOD/2);
        expected_q = 0;
        check_outputs("REQ_ASYNC_RESET reset_normal_mode", expected_q);
        rst = 0;
        #(CLK_PERIOD/2);
        
        // Test reset in scan mode
        $display("Testing REQ_ASYNC_RESET: reset_scan_mode");
        se = 1;
        si = 4'hB;
        #(CLK_PERIOD/2);
        rst = 1;
        #(CLK_PERIOD/2);
        expected_q = 0;
        check_outputs("REQ_ASYNC_RESET reset_scan_mode", expected_q);
        rst = 0;
        se = 0;
        #(CLK_PERIOD/2);
        
        // ============ REQ_NORMAL_CAPTURE Tests ============
        
        // Test normal capture with zero
        $display("Testing REQ_NORMAL_CAPTURE: normal_zero");
        se = 0;
        din = 4'h0;
        expected_q = 4'h0;
        apply_clock_edge("REQ_NORMAL_CAPTURE normal_zero");
        
        // Test normal capture with nonzero
        $display("Testing REQ_NORMAL_CAPTURE: normal_nonzero");
        din = 4'h5;
        expected_q = 4'h5;
        apply_clock_edge("REQ_NORMAL_CAPTURE normal_nonzero");
        
        // Test normal capture with distinct inputs
        $display("Testing REQ_NORMAL_CAPTURE: normal_distinct_inputs");
        din = 4'hF;
        expected_q = 4'hF;
        apply_clock_edge("REQ_NORMAL_CAPTURE normal_distinct_inputs");
        
        din = 4'h3;
        expected_q = 4'h3;
        apply_clock_edge("REQ_NORMAL_CAPTURE normal_distinct_inputs");
        
        // ============ REQ_SCAN_CAPTURE Tests ============
        
        // Test scan capture with zero
        $display("Testing REQ_SCAN_CAPTURE: scan_zero");
        se = 1;
        si = 4'h0;
        expected_q = 4'h0;
        apply_clock_edge("REQ_SCAN_CAPTURE scan_zero");
        
        // Test scan capture with nonzero
        $display("Testing REQ_SCAN_CAPTURE: scan_nonzero");
        si = 4'h7;
        expected_q = 4'h7;
        apply_clock_edge("REQ_SCAN_CAPTURE scan_nonzero");
        
        // Test scan capture with distinct inputs
        $display("Testing REQ_SCAN_CAPTURE: scan_distinct_inputs");
        si = 4'hC;
        expected_q = 4'hC;
        apply_clock_edge("REQ_SCAN_CAPTURE scan_distinct_inputs");
        
        si = 4'h2;
        expected_q = 4'h2;
        apply_clock_edge("REQ_SCAN_CAPTURE scan_distinct_inputs");
        
        // ============ Additional edge cases ============
        
        // Test switching between modes
        $display("Testing mode switching");
        se = 0;
        din = 4'h9;
        expected_q = 4'h9;
        apply_clock_edge("mode_switch normal");
        
        se = 1;
        si = 4'h6;
        expected_q = 4'h6;
        apply_clock_edge("mode_switch scan");
        
        // Test reset during operation
        $display("Testing reset during operation");
        se = 0;
        din = 4'hA;
        expected_q = 4'hA;
        apply_clock_edge("pre_reset");
        
        rst = 1;
        #(CLK_PERIOD/2);
        expected_q = 0;
        check_outputs("REQ_ASYNC_RESET during_operation", expected_q);
        rst = 0;
        #(CLK_PERIOD/2);
        
        // Final check
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Monitor for unexpected changes
    always @(posedge clk) begin
        if (rst === 0) begin
            // No additional checks needed here as main test handles verification
        end
    end
    
endmodule
