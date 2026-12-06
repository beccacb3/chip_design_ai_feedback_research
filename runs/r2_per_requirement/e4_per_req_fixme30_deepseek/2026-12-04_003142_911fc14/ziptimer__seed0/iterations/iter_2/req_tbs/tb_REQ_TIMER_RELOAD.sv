`timescale 1ns/1ps

module tb_REQ_TIMER_RELOAD;
    parameter BW = 32;
    parameter VW = BW - 1;
    parameter RELOADABLE = 1;
    
    // DUT signals
    reg i_clk = 0;
    reg i_rst = 1;
    reg i_ce = 0;
    reg i_wb_cyc = 0;
    reg i_wb_stb = 0;
    reg i_wb_we = 0;
    reg [BW-1:0] i_wb_data = 0;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [BW-1:0] o_wb_data;
    wire o_int;
    
    // Testbench control
    integer test_count = 0;
    reg [BW-1:0] expected_value;
    reg expected_int;
    reg [BW-1:0] expected_reload;
    reg expected_auto_reload;
    
    // DUT instantiation
    ziptimer #(
        .BW(BW),
        .VW(VW),
        .RELOADABLE(RELOADABLE)
    ) dut (
        .i_clk(i_clk),
        .i_rst(i_rst),
        .i_ce(i_ce),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data),
        .o_int(o_int)
    );
    
    // Clock generation
    always #5 i_clk = ~i_clk;
    
    // Task: Perform Wishbone write
    task wb_write;
        input [BW-1:0] data;
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            @(posedge i_clk);
            @(negedge i_clk);
            if (!o_wb_ack) begin
                $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Write operation did not get acknowledged");
            end
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            @(posedge i_clk);
        end
    endtask
    
    // Task: Perform Wishbone read
    task wb_read;
        output [BW-1:0] data;
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            if (!o_wb_ack) begin
                $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Read operation did not get acknowledged");
            end
            data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
            @(posedge i_clk);
        end
    endtask
    
    // Task: Wait for interrupt
    task wait_for_interrupt;
        integer i;
        reg found;
        begin
            found = 0;
            // Wait up to 100 clock cycles for interrupt
            for (i = 0; i < 100; i = i + 1) begin
                @(posedge i_clk);
                if (o_int) begin
                    found = 1;
                    i = 100; // exit loop
                end
            end
            if (!found) begin
                $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Interrupt not generated within expected time");
            end
        end
    endtask
    
    // Task: Check timer value
    task check_timer_value;
        input [BW-1:0] expected;
        input string check_name;
        begin
            if (o_wb_data !== expected) begin
                $fatal(1, "FAIL: [REQ_TIMER_RELOAD] %s - Expected timer value %0d, got %0d", 
                       check_name, expected, o_wb_data);
            end
        end
    endtask
    
    // Task: Check interrupt state
    task check_interrupt;
        input expected;
        input string check_name;
        begin
            if (o_int !== expected) begin
                $fatal(1, "FAIL: [REQ_TIMER_RELOAD] %s - Expected interrupt %0d, got %0d", 
                       check_name, expected, o_int);
            end
        end
    endtask
    
    // Task: Reset DUT
    task reset_dut;
        begin
            i_rst = 1;
            i_ce = 0;
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            i_rst = 0;
            @(posedge i_clk);
            @(negedge i_clk);
        end
    endtask
    
    // Test 1: reload_on_zero - Timer reloads from stored value when auto-reload enabled
    task test_reload_on_zero;
        reg [BW-1:0] read_data;
        reg [BW-1:0] write_data;
        begin
            $display("Starting test: reload_on_zero");
            
            // Reset DUT
            reset_dut();
            
            // Configure timer with reload value 5 and auto-reload enabled
            // MSB (bit 31) = 1 for auto-reload, lower bits = reload value
            write_data = (1 << VW) | 5;
            wb_write(write_data);
            
            // Verify configuration - timer value should be the full written data
            wb_read(read_data);
            check_timer_value(write_data, "Initial timer value after write");
            check_interrupt(0, "No interrupt after write");
            
            // Start timer
            i_ce = 1;
            
            // Wait for interrupt (should occur after 5 clock cycles)
            wait_for_interrupt();
            check_interrupt(1, "Interrupt should be asserted when timer reaches zero");
            
            // Read timer value - should be reloaded to the full write value
            wb_read(read_data);
            check_timer_value(write_data, "Timer should reload to full write value after interrupt");
            
            // Check that interrupt is cleared after read
            check_interrupt(0, "Interrupt should be cleared after read");
            
            // Wait for another interrupt to verify periodic generation
            wait_for_interrupt();
            check_interrupt(1, "Second interrupt should be generated");
            
            // Read timer value again - should be reloaded to full write value
            wb_read(read_data);
            check_timer_value(write_data, "Timer should reload to full write value after second interrupt");
            
            // Stop timer
            i_ce = 0;
            
            $display("Test reload_on_zero passed");
        end
    endtask
    
    // Test 2: no_reload_without_auto - Timer does not reload when auto-reload disabled
    task test_no_reload_without_auto;
        reg [BW-1:0] read_data;
        reg [BW-1:0] write_data;
        begin
            $display("Starting test: no_reload_without_auto");
            
            // Reset DUT
            reset_dut();
            
            // Configure timer with value 3 and auto-reload disabled
            // MSB (bit 31) = 0 for no auto-reload, lower bits = initial value
            write_data = 3;
            wb_write(write_data);
            
            // Verify configuration - timer value should be the full written data
            wb_read(read_data);
            check_timer_value(write_data, "Initial timer value after write");
            check_interrupt(0, "No interrupt after write");
            
            // Start timer
            i_ce = 1;
            
            // Wait for interrupt (should occur after 3 clock cycles)
            wait_for_interrupt();
            check_interrupt(1, "Interrupt should be asserted when timer reaches zero");
            
            // Read timer value - should be 0 (no reload)
            wb_read(read_data);
            check_timer_value(0, "Timer should stay at 0 without auto-reload");
            
            // Check that interrupt is cleared after read
            check_interrupt(0, "Interrupt should be cleared after read");
            
            // Wait a few more cycles to verify no new interrupt is generated
            repeat (5) @(posedge i_clk);
            check_interrupt(0, "No new interrupt should be generated without auto-reload");
            
            // Read timer value - should still be 0
            wb_read(read_data);
            check_timer_value(0, "Timer should remain at 0");
            
            // Stop timer
            i_ce = 0;
            
            $display("Test no_reload_without_auto passed");
        end
    endtask
    
    // Main test flow
    initial begin
        // Initialize expected values
        expected_value = 0;
        expected_int = 0;
        expected_reload = 0;
        expected_auto_reload = 0;
        
        // Wait for reset to complete
        #20;
        
        // Run tests
        test_reload_on_zero();
        test_no_reload_without_auto();
        
        // All tests passed
        $display("PASS: [REQ_TIMER_RELOAD]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Testbench timeout");
    end
    
endmodule
