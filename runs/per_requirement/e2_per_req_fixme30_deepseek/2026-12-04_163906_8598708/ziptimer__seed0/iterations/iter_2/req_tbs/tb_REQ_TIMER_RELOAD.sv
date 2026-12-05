`timescale 1ns/1ps

module tb_REQ_TIMER_RELOAD;
    // Parameters matching DUT defaults
    localparam BW = 32;
    localparam VW = BW - 1;
    localparam RELOADABLE = 1;
    
    // DUT signals
    reg i_clk, i_rst, i_ce;
    reg i_wb_cyc, i_wb_stb, i_wb_we;
    reg [BW-1:0] i_wb_data;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [BW-1:0] o_wb_data;
    wire o_int;
    
    // Testbench control
    integer test_count = 0;
    reg [BW-1:0] expected_value;
    reg expected_int;
    
    // Clock generation
    initial begin
        i_clk = 0;
        forever #5 i_clk = ~i_clk;
    end
    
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
    
    // Task: Perform Wishbone write
    task wb_write(input [BW-1:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            @(posedge i_clk);
            @(negedge i_clk);
            #1; // Small delay to allow ack to settle
            if (!o_wb_ack) begin
                $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Write acknowledge not received");
            end
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Task: Perform Wishbone read
    task wb_read(output [BW-1:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            #1; // Small delay to allow ack to settle
            if (!o_wb_ack) begin
                $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Read acknowledge not received");
            end
            data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task: Wait for interrupt
    task wait_for_interrupt;
        integer i;
        reg found;
        begin
            found = 0;
            // Wait up to 100 clock cycles for interrupt
            for (i = 0; i < 100; i++) begin
                @(posedge i_clk);
                if (o_int) begin
                    found = 1;
                    break;
                end
            end
            if (!found) begin
                $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Interrupt not generated within expected time");
            end
        end
    endtask
    
    // Task: Check timer value
    task check_timer_value(input [BW-1:0] expected);
        reg [BW-1:0] read_data;
        begin
            wb_read(read_data);
            if (read_data !== expected) begin
                $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Timer value mismatch. Expected %0d, got %0d", expected, read_data);
            end
        end
    endtask
    
    // Task: Check interrupt state
    task check_interrupt(input expected);
        begin
            if (o_int !== expected) begin
                $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Interrupt state mismatch. Expected %0b, got %0b", expected, o_int);
            end
        end
    endtask
    
    // Task: Run clock cycles
    task run_cycles(input integer cycles);
        integer i;
        begin
            for (i = 0; i < cycles; i++) begin
                @(posedge i_clk);
            end
        end
    endtask
    
    // Test 1: reload_on_zero - Timer reloads when auto-reload enabled
    task test_reload_on_zero;
        reg [BW-1:0] read_data;
        begin
            $display("Starting test: reload_on_zero");
            
            // Reset DUT
            i_rst = 1;
            i_ce = 0;
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            run_cycles(2);
            i_rst = 0;
            run_cycles(2);
            
            // Check reset state
            check_interrupt(0);
            check_timer_value(0);
            
            // Configure timer with reload value 5 and auto-reload enabled
            // MSB (bit 31) = 1 for auto-reload, lower bits = reload value
            wb_write(32'h80000005);
            expected_value = 5;
            check_timer_value(5);
            
            // Start timer by writing 0 (clears interrupt, starts running)
            wb_write(32'h00000000);
            
            // Enable clock enable
            i_ce = 1;
            
            // Run for 5 cycles to reach zero
            run_cycles(5);
            
            // Check interrupt is generated
            check_interrupt(1);
            
            // Check timer value at zero
            check_timer_value(0);
            
            // Run one more cycle - should reload to 5
            run_cycles(1);
            
            // Check timer reloaded to 5
            check_timer_value(5);
            
            // Check interrupt cleared after reload
            check_interrupt(0);
            
            // Run 5 more cycles to verify periodic behavior
            run_cycles(5);
            check_interrupt(1);
            check_timer_value(0);
            
            // Verify reload again
            run_cycles(1);
            check_timer_value(5);
            check_interrupt(0);
            
            $display("Test reload_on_zero passed");
        end
    endtask
    
    // Test 2: no_reload_without_auto - Timer stops at zero when auto-reload disabled
    task test_no_reload_without_auto;
        reg [BW-1:0] read_data;
        begin
            $display("Starting test: no_reload_without_auto");
            
            // Reset DUT
            i_rst = 1;
            i_ce = 0;
            run_cycles(2);
            i_rst = 0;
            run_cycles(2);
            
            // Configure timer with reload value 3 but auto-reload disabled
            // MSB (bit 31) = 0 for no auto-reload
            wb_write(32'h00000003);
            expected_value = 3;
            check_timer_value(3);
            
            // Start timer
            wb_write(32'h00000000);
            
            // Enable clock enable
            i_ce = 1;
            
            // Run for 3 cycles to reach zero
            run_cycles(3);
            
            // Check interrupt is generated
            check_interrupt(1);
            
            // Check timer value at zero
            check_timer_value(0);
            
            // Run more cycles - should stay at zero, no reload
            run_cycles(5);
            
            // Check timer still at zero
            check_timer_value(0);
            
            // Check interrupt remains asserted (no reload to clear it)
            check_interrupt(1);
            
            $display("Test no_reload_without_auto passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        i_clk = 0;
        i_rst = 0;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        expected_value = 0;
        expected_int = 0;
        
        // Run tests
        test_reload_on_zero;
        test_no_reload_without_auto;
        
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
