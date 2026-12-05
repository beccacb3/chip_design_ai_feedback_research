`timescale 1ns/1ps

module tb_REQ_ASYNC_RESET;
    parameter SIZE = 4;
    
    // DUT signals
    logic [SIZE-1:0] din;
    logic            clk;
    logic            rst;
    logic [SIZE-1:0] q;
    logic            se;
    logic [SIZE-1:0] si;
    logic [SIZE-1:0] so;
    
    // Testbench control
    int test_count = 0;
    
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
        if (q !== '0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: q not reset to 0, got %0h", scenario, q);
        end
        if (so !== '0) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: so not reset to 0, got %0h", scenario, so);
        end
        test_count++;
    endtask
    
    // Task to setup non-reset state
    task setup_non_reset_state();
        // Set up normal mode with known data
        rst = 0;
        se = 0;
        din = 'hA;
        si = 'h5;
        @(negedge clk);
        @(posedge clk);
        #1;
        // Verify data loaded
        if (q !== 'hA) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] setup: q did not load data, got %0h", q);
        end
    endtask
    
    // Test 1: Reset with clock low
    initial begin
        // Initialize inputs
        rst = 0;
        se = 0;
        din = '0;
        si = '0;
        
        // Wait for initial state
        @(negedge clk);
        #1;
        
        // Load some data first
        din = 'hF;
        @(posedge clk);
        #1;
        
        // Assert reset while clock is low
        @(negedge clk);
        #1;
        rst = 1;
        #1;
        check_reset("reset_clock_low");
        
        // Deassert reset
        rst = 0;
        @(negedge clk);
        #1;
    end
    
    // Test 2: Reset with clock high
    initial begin
        // Wait for test 1 to complete
        @(negedge clk);
        #1;
        
        // Load some data
        setup_non_reset_state();
        
        // Assert reset while clock is high
        @(posedge clk);
        #1;
        rst = 1;
        #1;
        check_reset("reset_clock_high");
        
        // Deassert reset
        rst = 0;
        @(negedge clk);
        #1;
    end
    
    // Test 3: Reset in normal mode
    initial begin
        // Wait for test 2 to complete
        @(negedge clk);
        #1;
        
        // Setup normal mode with data
        setup_non_reset_state();
        
        // Assert reset in normal mode
        rst = 1;
        #1;
        check_reset("reset_normal_mode");
        
        // Deassert reset
        rst = 0;
        @(negedge clk);
        #1;
    end
    
    // Test 4: Reset in scan mode
    initial begin
        // Wait for test 3 to complete
        @(negedge clk);
        #1;
        
        // Setup scan mode with data
        rst = 0;
        se = 1;
        si = 'h3;
        din = 'hC;
        @(negedge clk);
        @(posedge clk);
        #1;
        
        // Verify scan data loaded
        if (q !== 'h3) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] setup: scan data not loaded, got %0h", q);
        end
        
        // Assert reset in scan mode
        rst = 1;
        #1;
        check_reset("reset_scan_mode");
        
        // Deassert reset
        rst = 0;
        @(negedge clk);
        #1;
    end
    
    // Test 5: Reset during clock edge (race condition check)
    initial begin
        // Wait for test 4 to complete
        @(negedge clk);
        #1;
        
        // Setup data
        setup_non_reset_state();
        
        // Assert reset exactly at clock edge
        @(posedge clk);
        rst = 1;
        #1;
        check_reset("reset_at_clock_edge");
        
        // Deassert reset
        rst = 0;
        @(negedge clk);
        #1;
    end
    
    // Test 6: Reset with all ones data
    initial begin
        // Wait for test 5 to complete
        @(negedge clk);
        #1;
        
        // Load all ones
        rst = 0;
        se = 0;
        din = '1;
        @(negedge clk);
        @(posedge clk);
        #1;
        
        // Assert reset
        rst = 1;
        #1;
        check_reset("reset_all_ones_data");
        
        // Deassert reset
        rst = 0;
        @(negedge clk);
        #1;
    end
    
    // Test 7: Reset with alternating pattern
    initial begin
        // Wait for test 6 to complete
        @(negedge clk);
        #1;
        
        // Load alternating pattern
        rst = 0;
        se = 0;
        din = 'hA;  // 1010 pattern
        @(negedge clk);
        @(posedge clk);
        #1;
        
        // Assert reset
        rst = 1;
        #1;
        check_reset("reset_alternating_pattern");
        
        // Deassert reset
        rst = 0;
        @(negedge clk);
        #1;
    end
    
    // Test 8: Reset with scan mode and alternating pattern
    initial begin
        // Wait for test 7 to complete
        @(negedge clk);
        #1;
        
        // Load alternating pattern in scan mode
        rst = 0;
        se = 1;
        si = 'h5;  // 0101 pattern
        din = 'hA;
        @(negedge clk);
        @(posedge clk);
        #1;
        
        // Assert reset
        rst = 1;
        #1;
        check_reset("reset_scan_alternating");
        
        // Deassert reset
        rst = 0;
        @(negedge clk);
        #1;
    end
    
    // Test 9: Reset pulse width check (short reset)
    initial begin
        // Wait for test 8 to complete
        @(negedge clk);
        #1;
        
        // Load data
        setup_non_reset_state();
        
        // Short reset pulse
        rst = 1;
        #0.5;
        check_reset("short_reset_pulse");
        rst = 0;
        
        @(negedge clk);
        #1;
    end
    
    // Test 10: Reset then continue operation
    initial begin
        // Wait for test 9 to complete
        @(negedge clk);
        #1;
        
        // Load data
        setup_non_reset_state();
        
        // Reset
        rst = 1;
        #1;
        check_reset("reset_then_continue");
        rst = 0;
        
        // Continue with normal operation
        @(negedge clk);
        din = 'h7;
        @(posedge clk);
        #1;
        
        // Verify normal operation resumes
        if (q !== 'h7) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_then_continue: q did not load new data after reset, got %0h", q);
        end
        test_count++;
        
        @(negedge clk);
        #1;
    end
    
    // Final check and finish
    initial begin
        // Wait for all tests to complete
        #100;
        
        // Check that all tests were executed
        if (test_count < 10) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] Not all tests executed. Expected 10, got %0d", test_count);
        end
        
        $display("PASS: [REQ_ASYNC_RESET]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_ASYNC_RESET] Simulation timeout");
    end

endmodule
