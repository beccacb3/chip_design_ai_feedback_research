`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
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
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q to 0 (q=%0d)", q); end
        end
        reset = 0;
        
        // Test 2: Reset clears q when q is non-zero
        // First increment q to a non-zero value
        en = 1;
        repeat (3) @(posedge clk);
        #1;
        if (q === 4'b0000) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Counter did not increment from 0"); end
        end
        
        // Now apply reset
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Reset did not clear non-zero q to 0 (q=%0d)", q); end
        end
        reset = 0;
        
        // Test 3: Reset clears q when q is at max value (15)
        // Increment to 15
        en = 1;
        repeat (15) @(posedge clk);
        #1;
        if (q !== 4'b1111) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 15 (q=%0d)", q); end
        end
        
        // Apply reset at max value
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q from 15 to 0 (q=%0d)", q); end
        end
        reset = 0;
        
        // Test 4: Reset is synchronous - only takes effect on posedge
        // Set reset high but don't wait for posedge
        reset = 1;
        #1;
        if (q !== 4'b0000) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Reset changed q without clock edge (q=%0d)", q); end
        end
        
        // Wait for posedge and verify reset takes effect
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Reset did not take effect on posedge (q=%0d)", q); end
        end
        reset = 0;
        
        // Test 5: Reset overrides enable
        // Set en high and reset high simultaneously
        en = 1;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Reset did not override enable (q=%0d)", q); end
        end
        reset = 0;
        en = 0;
        
        // Test 6: Reset works when q is at wrap-around point
        // Increment to 15, then wrap to 0, then increment to 1
        en = 1;
        repeat (15) @(posedge clk);
        #1;
        if (q !== 4'b1111) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 15 (q=%0d)", q); end
        end
        
        // Wrap to 0
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Counter did not wrap to 0 (q=%0d)", q); end
        end
        
        // Increment to 1
        @(posedge clk);
        #1;
        if (q !== 4'b0001) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Counter did not increment to 1 (q=%0d)", q); end
        end
        
        // Apply reset
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q from 1 to 0 (q=%0d)", q); end
        end
        reset = 0;
        
        // Test 7: Reset works when en is low
        // Set q to non-zero first
        en = 1;
        repeat (5) @(posedge clk);
        #1;
        if (q === 4'b0000) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Counter did not increment"); end
        end
        
        // Disable en and apply reset
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Reset did not work with en low (q=%0d)", q); end
        end
        reset = 0;
        
        // Test 8: Reset works when en is high
        // Set q to non-zero first
        en = 1;
        repeat (5) @(posedge clk);
        #1;
        if (q === 4'b0000) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Counter did not increment"); end
        end
        
        // Apply reset with en still high
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Reset did not work with en high (q=%0d)", q); end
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
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Reset did not maintain q=0 over multiple cycles (q=%0d)", q); end
        end
        reset = 0;
        
        // Test 10: Reset works when q is at various values
        // Test with q=2
        en = 1;
        repeat (2) @(posedge clk);
        #1;
        if (q !== 4'b0010) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 2 (q=%0d)", q); end
        end
        
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q=2 (q=%0d)", q); end
        end
        reset = 0;
        
        // Test with q=7
        en = 1;
        repeat (7) @(posedge clk);
        #1;
        if (q !== 4'b0111) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 7 (q=%0d)", q); end
        end
        
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q=7 (q=%0d)", q); end
        end
        reset = 0;
        
        // Test with q=10
        en = 1;
        repeat (10) @(posedge clk);
        #1;
        if (q !== 4'b1010) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 10 (q=%0d)", q); end
        end
        
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q=10 (q=%0d)", q); end
        end
        reset = 0;
        
        // Test with q=13
        en = 1;
        repeat (13) @(posedge clk);
        #1;
        if (q !== 4'b1101) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 13 (q=%0d)", q); end
        end
        
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q=13 (q=%0d)", q); end
        end
        reset = 0;
        
        // Test 11: Reset works when q is at 14
        en = 1;
        repeat (14) @(posedge clk);
        #1;
        if (q !== 4'b1110) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 14 (q=%0d)", q); end
        end
        
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q=14 (q=%0d)", q); end
        end
        reset = 0;
        
        // Test 12: Reset works when q is at 8
        en = 1;
        repeat (8) @(posedge clk);
        #1;
        if (q !== 4'b1000) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 8 (q=%0d)", q); end
        end
        
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q=8 (q=%0d)", q); end
        end
        reset = 0;
        
        // Test 13: Reset works when q is at 4
        en = 1;
        repeat (4) @(posedge clk);
        #1;
        if (q !== 4'b0100) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 4 (q=%0d)", q); end
        end
        
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q=4 (q=%0d)", q); end
        end
        reset = 0;
        
        // Test 14: Reset works when q is at 6
        en = 1;
        repeat (6) @(posedge clk);
        #1;
        if (q !== 4'b0110) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 6 (q=%0d)", q); end
        end
        
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q=6 (q=%0d)", q); end
        end
        reset = 0;
        
        // Test 15: Reset works when q is at 11
        en = 1;
        repeat (11) @(posedge clk);
        #1;
        if (q !== 4'b1011) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 11 (q=%0d)", q); end
        end
        
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q=11 (q=%0d)", q); end
        end
        reset = 0;
        
        // Test 16: Reset works when q is at 12
        en = 1;
        repeat (12) @(posedge clk);
        #1;
        if (q !== 4'b1100) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 12 (q=%0d)", q); end
        end
        
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q=12 (q=%0d)", q); end
        end
        reset = 0;
        
        // Test 17: Reset works when q is at 9
        en = 1;
        repeat (9) @(posedge clk);
        #1;
        if (q !== 4'b1001) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 9 (q=%0d)", q); end
        end
        
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q=9 (q=%0d)", q); end
        end
        reset = 0;
        
        // Test 18: Reset works when q is at 3
        en = 1;
        repeat (3) @(posedge clk);
        #1;
        if (q !== 4'b0011) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 3 (q=%0d)", q); end
        end
        
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q=3 (q=%0d)", q); end
        end
        reset = 0;
        
        // Test 19: Reset works when q is at 5
        en = 1;
        repeat (5) @(posedge clk);
        #1;
        if (q !== 4'b0101) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 5 (q=%0d)", q); end
        end
        
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q=5 (q=%0d)", q); end
        end
        reset = 0;
        
        // Test 20: Reset works when q is at 1
        en = 1;
        repeat (1) @(posedge clk);
        #1;
        if (q !== 4'b0001) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Counter did not reach 1 (q=%0d)", q); end
        end
        
        en = 0;
        reset = 1;
        @(posedge clk);
        #1;
        if (q !== 4'b0000) begin
            begin if (!__req_done) $fatal(1, "[REQ_RESET] FAIL: Reset did not clear q=1 (q=%0d)", q); end
        end
        reset = 0;
        
        // All tests passed
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; end
    end
    
endmodule

// ===== Requirement Group: REQ_INCREMENT =====
module tb_REQ_INCREMENT;
    reg __req_done = 1'b0;
    // DUT signals
    logic clk;
    logic reset;
    logic en;
    logic [3:0] q;
    
    // Expected value tracking
    logic [3:0] expected_q;
    
    // Clock period
    localparam CLK_PERIOD = 10;
    
    // DUT instantiation
    counter4 dut (
        .clk(clk),
        .reset(reset),
        .en(en),
        .q(q)
    );
    
    // Clock generation
    initial begin
        clk = 0;
        forever #(CLK_PERIOD/2) clk = ~clk;
    end
    
    // Task to apply reset
    task apply_reset();
        reset = 1;
        en = 0;
        @(posedge clk);
        #1;
        reset = 0;
        expected_q = 0;
    endtask
    
    // Task to check current q value
    task check_q(input logic [3:0] expected, input string scenario);
        if (q !== expected) begin
            begin if (!__req_done) $fatal(1, "[REQ_INCREMENT] FAIL: %s - q=%0d, expected=%0d", scenario, q, expected); end
        end
    endtask
    
    // Task to perform one increment cycle
    task do_increment();
        en = 1;
        @(posedge clk);
        #1;
        expected_q = (expected_q + 1) & 4'hF;
        check_q(expected_q, "increment_active");
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset = 0;
        en = 0;
        expected_q = 0;
        
        // Wait for initial stabilization
        #(CLK_PERIOD);
        
        // Test scenario: increment_active
        // Reset the counter first
        apply_reset();
        check_q(0, "after_reset");
        
        // Test increment from 0 to 15 (full wrap)
        for (int i = 0; i < 16; i++) begin
            do_increment();
        end
        
        // Verify wrap from 15 to 0
        check_q(0, "wrap_to_zero");
        
        // Test increment with en=0 (hold)
        en = 0;
        @(posedge clk);
        #1;
        check_q(0, "hold_when_disabled");
        
        // Test increment again
        do_increment();
        check_q(1, "increment_after_hold");
        
        // Test multiple increments
        for (int i = 0; i < 5; i++) begin
            do_increment();
        end
        check_q(6, "multiple_increments");
        
        // Test reset during operation
        apply_reset();
        check_q(0, "reset_during_operation");
        
        // Final increment test
        do_increment();
        check_q(1, "final_increment");
        
        // All tests passed
        $display("PASS: [REQ_INCREMENT]");
        begin __req_done = 1'b1; end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "[REQ_INCREMENT] FAIL: Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_HOLD =====
module tb_REQ_HOLD;
    reg __req_done = 1'b0;
    // DUT signals
    logic clk;
    logic reset;
    logic en;
    logic [3:0] q;
    
    // Expected value tracking
    logic [3:0] expected_q;
    
    // Clock period
    localparam CLK_PERIOD = 10;
    
    // DUT instantiation
    counter4 dut (
        .clk(clk),
        .reset(reset),
        .en(en),
        .q(q)
    );
    
    // Clock generation
    initial begin
        clk = 0;
        forever #(CLK_PERIOD/2) clk = ~clk;
    end
    
    // Task to apply reset
    task apply_reset();
        reset = 1;
        en = 0;
        @(posedge clk);
        #1;
        reset = 0;
        expected_q = 0;
        #1;
    endtask
    
    // Task to check current q value
    task check_q(input [3:0] expected, input string check_name);
        if (q !== expected) begin
            begin if (!__req_done) $fatal(1, "[REQ_HOLD] FAIL: %s - q=%0d, expected=%0d", check_name, q, expected); end
        end
    endtask
    
    // Task to advance one clock cycle with given en value
    task advance_cycle(input logic en_val);
        en = en_val;
        @(posedge clk);
        #1; // Sample after clock edge
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset = 0;
        en = 0;
        expected_q = 0;
        
        // Apply reset to initialize DUT
        apply_reset();
        check_q(0, "after reset");
        
        // Test 1: Hold at 0 when disabled
        advance_cycle(0);
        check_q(0, "hold at 0");
        
        // Test 2: Enable to increment to known value, then hold
        advance_cycle(1);
        expected_q = 1;
        check_q(1, "increment to 1");
        
        advance_cycle(1);
        expected_q = 2;
        check_q(2, "increment to 2");
        
        // Now hold at 2
        advance_cycle(0);
        check_q(2, "hold at 2");
        
        // Hold for multiple cycles
        repeat (3) begin
            advance_cycle(0);
            check_q(2, "hold at 2 (repeated)");
        end
        
        // Test 3: Hold at non-zero value after multiple increments
        advance_cycle(1);
        expected_q = 3;
        check_q(3, "increment to 3");
        
        advance_cycle(1);
        expected_q = 4;
        check_q(4, "increment to 4");
        
        // Hold at 4
        advance_cycle(0);
        check_q(4, "hold at 4");
        
        // Test 4: Hold near wrap boundary
        // Increment to 14
        repeat (10) begin
            advance_cycle(1);
            expected_q = expected_q + 1;
            check_q(expected_q, "increment sequence");
        end
        // Now at 14
        check_q(14, "at 14");
        
        // Hold at 14
        advance_cycle(0);
        check_q(14, "hold at 14");
        
        // Test 5: Hold at 15 (wrap boundary)
        advance_cycle(1);
        expected_q = 15;
        check_q(15, "increment to 15");
        
        advance_cycle(0);
        check_q(15, "hold at 15");
        
        // Hold at 15 for multiple cycles
        repeat (2) begin
            advance_cycle(0);
            check_q(15, "hold at 15 (repeated)");
        end
        
        // Test 6: Verify hold after wrap
        advance_cycle(1);
        expected_q = 0;
        check_q(0, "wrap to 0");
        
        advance_cycle(0);
        check_q(0, "hold at 0 after wrap");
        
        // Test 7: Random hold pattern
        // Increment to 7
        repeat (7) begin
            advance_cycle(1);
            expected_q = expected_q + 1;
            check_q(expected_q, "increment to 7");
        end
        
        // Hold with alternating enable patterns
        advance_cycle(0);
        check_q(7, "hold at 7 (first)");
        
        advance_cycle(1);
        expected_q = 8;
        check_q(8, "increment to 8");
        
        advance_cycle(0);
        check_q(8, "hold at 8");
        
        advance_cycle(0);
        check_q(8, "hold at 8 (second)");
        
        // Final check: reset while holding
        apply_reset();
        check_q(0, "reset while holding");
        
        // All checks passed
        $display("PASS: [REQ_HOLD]");
        begin __req_done = 1'b1; end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "[REQ_HOLD] FAIL: Testbench timeout"); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module counter4_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_INCREMENT u_REQ_INCREMENT();
    tb_REQ_HOLD u_REQ_HOLD();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_INCREMENT.__req_done && u_REQ_HOLD.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
