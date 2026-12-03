`timescale 1ns/1ps

module tb_REQ_RESET;
    // DUT signals
    reg clk;
    reg reset;
    reg en;
    wire [3:0] q;
    
    // Clock generation
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) clk = ~clk;
    
    // DUT instantiation
    counter4 dut (
        .clk(clk),
        .reset(reset),
        .en(en),
        .q(q)
    );
    
    // Test stimulus
    initial begin
        // Initialize signals
        clk = 0;
        reset = 0;
        en = 0;
        
        // Wait for initial stabilization
        @(posedge clk);
        #1;
        
        // Test 1: Reset clears q when q is 0
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q to 0 (q=%0d)", q);
        end
        reset = 0;
        
        // Test 2: Reset clears q when q is non-zero
        // First increment q to a non-zero value
        en = 1;
        repeat (3) @(posedge clk);
        #1;
        if (q === 4'b0000) begin
            $fatal(1, "[REQ_RESET] FAIL: Counter did not increment from 0");
        end
        
        // Now apply reset
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            $fatal(1, "[REQ_RESET] FAIL: Reset did not clear non-zero q to 0 (q=%0d)", q);
        end
        reset = 0;
        
        // Test 3: Reset clears q when q is at max value (15)
        // Increment to 15
        en = 1;
        repeat (15) @(posedge clk);
        #1;
        if (q !== 4'b1111) begin
            $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 15 (q=%0d)", q);
        end
        
        // Apply reset at max value
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q from 15 to 0 (q=%0d)", q);
        end
        reset = 0;
        
        // Test 4: Reset is synchronous - only takes effect on posedge
        // Set reset high but don't wait for posedge
        reset = 1;
        #1;
        if (q !== 4'b0000) begin
            $fatal(1, "[REQ_RESET] FAIL: Reset changed q without clock edge (q=%0d)", q);
        end
        
        // Wait for posedge and verify reset takes effect
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            $fatal(1, "[REQ_RESET] FAIL: Reset did not take effect on posedge (q=%0d)", q);
        end
        reset = 0;
        
        // Test 5: Reset overrides enable
        // Set en high and reset high simultaneously
        en = 1;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            $fatal(1, "[REQ_RESET] FAIL: Reset did not override enable (q=%0d)", q);
        end
        reset = 0;
        en = 0;
        
        // Test 6: Reset works when q is at wrap-around point
        // Increment to 15, then wrap to 0, then increment to 1
        en = 1;
        repeat (15) @(posedge clk);
        #1;
        if (q !== 4'b1111) begin
            $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 15 (q=%0d)", q);
        end
        
        // Wrap to 0
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            $fatal(1, "[REQ_RESET] FAIL: Counter did not wrap to 0 (q=%0d)", q);
        end
        
        // Increment to 1
        @(posedge clk);
        #1;
        if (q !== 4'b0001) begin
            $fatal(1, "[REQ_RESET] FAIL: Counter did not increment to 1 (q=%0d)", q);
        end
        
        // Apply reset
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q from 1 to 0 (q=%0d)", q);
        end
        reset = 0;
        
        // Test 7: Reset works when en is low
        // Set q to non-zero first
        en = 1;
        repeat (5) @(posedge clk);
        #1;
        if (q === 4'b0000) begin
            $fatal(1, "[REQ_RESET] FAIL: Counter did not increment");
        end
        
        // Disable en and apply reset
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            $fatal(1, "[REQ_RESET] FAIL: Reset did not work with en low (q=%0d)", q);
        end
        reset = 0;
        
        // Test 8: Reset works when en is high
        // Set q to non-zero first
        en = 1;
        repeat (5) @(posedge clk);
        #1;
        if (q === 4'b0000) begin
            $fatal(1, "[REQ_RESET] FAIL: Counter did not increment");
        end
        
        // Apply reset with en still high
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            $fatal(1, "[REQ_RESET] FAIL: Reset did not work with en high (q=%0d)", q);
        end
        reset = 0;
        en = 0;
        
        // Test 9: Reset works after multiple cycles of being high
        // Set q to non-zero
        en = 1;
        repeat (3) @(posedge clk);
        #1;
        
        // Apply reset for multiple cycles
        en = 0;
        reset = 1;
        repeat (3) @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            $fatal(1, "[REQ_RESET] FAIL: Reset did not maintain q=0 over multiple cycles (q=%0d)", q);
        end
        reset = 0;
        
        // Test 10: Reset works when q is at various values
        // Test with q=2
        en = 1;
        repeat (2) @(posedge clk);
        #1;
        if (q !== 4'b0010) begin
            $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 2 (q=%0d)", q);
        end
        
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q=2 (q=%0d)", q);
        end
        reset = 0;
        
        // Test with q=7
        en = 1;
        repeat (7) @(posedge clk);
        #1;
        if (q !== 4'b0111) begin
            $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 7 (q=%0d)", q);
        end
        
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q=7 (q=%0d)", q);
        end
        reset = 0;
        
        // Test with q=10
        en = 1;
        repeat (10) @(posedge clk);
        #1;
        if (q !== 4'b1010) begin
            $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 10 (q=%0d)", q);
        end
        
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q=10 (q=%0d)", q);
        end
        reset = 0;
        
        // Test with q=13
        en = 1;
        repeat (13) @(posedge clk);
        #1;
        if (q !== 4'b1101) begin
            $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 13 (q=%0d)", q);
        end
        
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q=13 (q=%0d)", q);
        end
        reset = 0;
        
        // Test 11: Reset works when q is at 14
        en = 1;
        repeat (14) @(posedge clk);
        #1;
        if (q !== 4'b1110) begin
            $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 14 (q=%0d)", q);
        end
        
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q=14 (q=%0d)", q);
        end
        reset = 0;
        
        // Test 12: Reset works when q is at 8
        en = 1;
        repeat (8) @(posedge clk);
        #1;
        if (q !== 4'b1000) begin
            $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 8 (q=%0d)", q);
        end
        
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q=8 (q=%0d)", q);
        end
        reset = 0;
        
        // Test 13: Reset works when q is at 4
        en = 1;
        repeat (4) @(posedge clk);
        #1;
        if (q !== 4'b0100) begin
            $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 4 (q=%0d)", q);
        end
        
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q=4 (q=%0d)", q);
        end
        reset = 0;
        
        // Test 14: Reset works when q is at 6
        en = 1;
        repeat (6) @(posedge clk);
        #1;
        if (q !== 4'b0110) begin
            $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 6 (q=%0d)", q);
        end
        
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q=6 (q=%0d)", q);
        end
        reset = 0;
        
        // Test 15: Reset works when q is at 11
        en = 1;
        repeat (11) @(posedge clk);
        #1;
        if (q !== 4'b1011) begin
            $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 11 (q=%0d)", q);
        end
        
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q=11 (q=%0d)", q);
        end
        reset = 0;
        
        // Test 16: Reset works when q is at 12
        en = 1;
        repeat (12) @(posedge clk);
        #1;
        if (q !== 4'b1100) begin
            $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 12 (q=%0d)", q);
        end
        
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q=12 (q=%0d)", q);
        end
        reset = 0;
        
        // Test 17: Reset works when q is at 9
        en = 1;
        repeat (9) @(posedge clk);
        #1;
        if (q !== 4'b1001) begin
            $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 9 (q=%0d)", q);
        end
        
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q=9 (q=%0d)", q);
        end
        reset = 0;
        
        // Test 18: Reset works when q is at 3
        en = 1;
        repeat (3) @(posedge clk);
        #1;
        if (q !== 4'b0011) begin
            $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 3 (q=%0d)", q);
        end
        
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q=3 (q=%0d)", q);
        end
        reset = 0;
        
        // Test 19: Reset works when q is at 5
        en = 1;
        repeat (5) @(posedge clk);
        #1;
        if (q !== 4'b0101) begin
            $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 5 (q=%0d)", q);
        end
        
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q=5 (q=%0d)", q);
        end
        reset = 0;
        
        // Test 20: Reset works when q is at 1
        en = 1;
        repeat (1) @(posedge clk);
        #1;
        if (q !== 4'b0001) begin
            $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 1 (q=%0d)", q);
        end
        
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q=1 (q=%0d)", q);
        end
        reset = 0;
        
        // All tests passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end
    
endmodule
