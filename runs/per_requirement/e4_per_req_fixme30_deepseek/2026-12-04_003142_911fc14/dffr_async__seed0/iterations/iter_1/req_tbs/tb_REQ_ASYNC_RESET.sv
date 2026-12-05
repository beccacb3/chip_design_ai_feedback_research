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
    
    // Task to setup non-reset state in normal mode
    task setup_normal_state(input [SIZE-1:0] data);
        rst = 0;
        se = 0;
        din = data;
        si = '0;
        @(negedge clk);
        @(posedge clk);
        #2;
        if (q !== data) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] setup: q did not load data %0h, got %0h", data, q);
        end
        if (so !== data) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] setup: so did not reflect data %0h, got %0h", data, so);
        end
    endtask
    
    // Task to setup non-reset state in scan mode
    task setup_scan_state(input [SIZE-1:0] data);
        rst = 0;
        se = 1;
        si = data;
        din = ~data;  // Different from scan data to verify selection
        @(negedge clk);
        @(posedge clk);
        #2;
        if (q !== data) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] setup: scan data not loaded, got %0h", q);
        end
        if (so !== data) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] setup: so not reflecting scan data, got %0h", so);
        end
    endtask
    
    // Task to assert reset and check
    task assert_reset_check(input string scenario);
        rst = 1;
        #2;
        check_reset(scenario);
        rst = 0;
        #1;
    endtask
    
    // Main test sequence
    initial begin
        // Initialize all inputs
        rst = 0;
        se = 0;
        din = '0;
        si = '0;
        
        // Wait for initial state
        @(negedge clk);
        #2;
        
        // Test 1: Reset with clock low
        begin
            setup_normal_state('hF);
            @(negedge clk);
            #1;
            assert_reset_check("reset_clock_low");
        end
        
        // Test 2: Reset with clock high
        begin
            setup_normal_state('hA);
            @(posedge clk);
            #1;
            assert_reset_check("reset_clock_high");
        end
        
        // Test 3: Reset in normal mode
        begin
            setup_normal_state('h5);
            assert_reset_check("reset_normal_mode");
        end
        
        // Test 4: Reset in scan mode
        begin
            setup_scan_state('h3);
            assert_reset_check("reset_scan_mode");
        end
        
        // Test 5: Reset during clock edge
        begin
            setup_normal_state('hC);
            @(posedge clk);
            rst = 1;
            #2;
            check_reset("reset_at_clock_edge");
            rst = 0;
            #1;
        end
        
        // Test 6: Reset with all ones data
        begin
            setup_normal_state('hF);
            assert_reset_check("reset_all_ones_data");
        end
        
        // Test 7: Reset with alternating pattern
        begin
            setup_normal_state('hA);
            assert_reset_check("reset_alternating_pattern");
        end
        
        // Test 8: Reset with scan mode and alternating pattern
        begin
            setup_scan_state('h5);
            assert_reset_check("reset_scan_alternating");
        end
        
        // Test 9: Short reset pulse
        begin
            setup_normal_state('h7);
            rst = 1;
            #0.5;
            check_reset("short_reset_pulse");
            rst = 0;
            #1;
        end
        
        // Test 10: Reset then continue operation
        begin
            setup_normal_state('h9);
            assert_reset_check("reset_then_continue");
            
            // Continue with normal operation
            @(negedge clk);
            din = 'hB;
            se = 0;
            @(posedge clk);
            #2;
            if (q !== 'hB) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_then_continue: q did not load new data after reset, got %0h", q);
            end
            test_count++;
        end
        
        // Verify all tests executed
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
