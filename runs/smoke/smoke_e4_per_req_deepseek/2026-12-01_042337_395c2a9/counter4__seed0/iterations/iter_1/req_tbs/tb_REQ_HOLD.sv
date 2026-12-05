module tb_REQ_HOLD;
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
            $fatal(1, "[REQ_HOLD] FAIL: %s - q=%0d, expected=%0d", check_name, q, expected);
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "[REQ_HOLD] FAIL: Testbench timeout");
    end
    
endmodule
