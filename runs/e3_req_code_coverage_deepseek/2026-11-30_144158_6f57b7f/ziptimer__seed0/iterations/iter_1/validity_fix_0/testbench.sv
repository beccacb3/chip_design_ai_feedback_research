`timescale 1ns/1ps

module tb_ziptimer;
    parameter BW = 8;
    parameter VW = BW-1;
    parameter RELOADABLE = 1;
    
    // DUT signals
    logic i_clk, i_rst, i_ce;
    logic i_wb_cyc, i_wb_stb, i_wb_we;
    logic [BW-1:0] i_wb_data;
    logic o_wb_ack, o_wb_stall;
    logic [BW-1:0] o_wb_data;
    logic o_int;
    
    // Testbench control
    integer test_count = 0;
    logic [BW-1:0] expected_value;
    logic expected_auto_reload;
    logic expected_int;
    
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
    
    // Task: Reset DUT
    task reset_dut();
        begin
            i_rst = 1;
            i_ce = 0;
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            expected_value = 0;
            expected_auto_reload = 0;
            expected_int = 0;
            @(posedge i_clk);
            #1;
            i_rst = 0;
            @(posedge i_clk);
            #1;
        end
    endtask
    
    // Task: Perform Wishbone write
    task wb_write(input logic [BW-1:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            @(posedge i_clk);
            #1;
            if (!o_wb_ack) begin
                $fatal(1, "[REQ_WB_ACKNOWLEDGE] FAIL: No acknowledge on write");
            end
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Task: Perform Wishbone read
    task wb_read();
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            #1;
            if (!o_wb_ack) begin
                $fatal(1, "[REQ_WB_ACKNOWLEDGE] FAIL: No acknowledge on read");
            end
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task: Check read data
    task check_read_data(input logic [BW-1:0] expected_timer, input logic expected_ar);
        logic [BW-1:0] expected_data;
        begin
            expected_data = {expected_ar, expected_timer[BW-2:0]};
            if (o_wb_data !== expected_data) begin
                $fatal(1, "[REQ_WB_READ_DATA] FAIL: Read data mismatch. Expected %h, got %h", expected_data, o_wb_data);
            end
        end
    endtask
    
    // Task: Advance clock cycles
    task advance_clocks(input int cycles);
        begin
            repeat (cycles) @(posedge i_clk);
            #1;
        end
    endtask
    
    // Task: Check interrupt state
    task check_int(input logic expected);
        begin
            if (o_int !== expected) begin
                $fatal(1, "[REQ_INTERRUPT_GENERATION] FAIL: Interrupt mismatch. Expected %b, got %b", expected, o_int);
            end
        end
    endtask
    
    // Task: Check timer value via read
    task check_timer_value(input logic [BW-1:0] expected);
        logic [BW-1:0] read_data;
        begin
            wb_read();
            read_data = o_wb_data;
            if (read_data[BW-2:0] !== expected[BW-2:0]) begin
                $fatal(1, "[REQ_TIMER_COUNTDOWN] FAIL: Timer value mismatch. Expected %h, got %h", expected, read_data);
            end
        end
    endtask
    
    // Task: Check running state via countdown behavior
    task check_running(input logic expected);
        logic [BW-1:0] before_val, after_val;
        begin
            if (expected) begin
                // Write a known value and check it decrements
                wb_write(8'h05);
                advance_clocks(1);
                wb_read();
                before_val = o_wb_data;
                advance_clocks(1);
                wb_read();
                after_val = o_wb_data;
                if (after_val[BW-2:0] >= before_val[BW-2:0]) begin
                    $fatal(1, "[REQ_RUNNING_CONTROL] FAIL: Timer not running when expected");
                end
            end else begin
                // Write a value and check it doesn't decrement
                wb_write(8'h05);
                advance_clocks(1);
                wb_read();
                before_val = o_wb_data;
                advance_clocks(1);
                wb_read();
                after_val = o_wb_data;
                if (after_val[BW-2:0] !== before_val[BW-2:0]) begin
                    $fatal(1, "[REQ_RUNNING_CONTROL] FAIL: Timer running when not expected");
                end
            end
        end
    endtask
    
    // Task: Check auto_reload state via read
    task check_auto_reload(input logic expected);
        logic [BW-1:0] read_data;
        begin
            wb_read();
            read_data = o_wb_data;
            if (read_data[BW-1] !== expected) begin
                $fatal(1, "[REQ_AUTO_RELOAD_CONFIG] FAIL: Auto-reload mismatch. Expected %b, got %b", expected, read_data[BW-1]);
            end
        end
    endtask
    
    // Task: Check reload value via behavior
    task check_reload_value(input logic [BW-1:0] expected);
        logic [BW-1:0] read_data;
        begin
            // Write a small value and let it count to zero with auto-reload
            wb_write({1'b1, expected[BW-2:0]});
            advance_clocks(expected[BW-2:0] + 1);
            wb_read();
            read_data = o_wb_data;
            if (read_data[BW-2:0] !== expected[BW-2:0]) begin
                $fatal(1, "[REQ_AUTO_RELOAD_CONFIG] FAIL: Reload value mismatch. Expected %h, got %h", expected, read_data);
            end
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
        
        // Test 1: Reset behavior
        reset_dut();
        test_count++;
        check_int(0);
        wb_read();
        check_read_data(8'h00, 0);
        $display("Test %0d: Reset behavior passed", test_count);
        
        // Test 2: Stall always deasserted
        test_count++;
        if (o_wb_stall !== 0) begin
            $fatal(1, "[REQ_WB_STALL] FAIL: Stall not deasserted");
        end
        $display("Test %0d: Stall deasserted passed", test_count);
        
        // Test 3: Write detection and timer load
        test_count++;
        i_ce = 1;
        wb_write(8'h2A);
        check_timer_value(8'h2A); // [REQ_TIMER_VALUE_LOAD] load_timer_value
        check_auto_reload(0); // MSB is 0
        $display("Test %0d: Write detection and timer load passed", test_count);
        
        // Test 4: Countdown active
        test_count++;
        advance_clocks(1);
        check_timer_value(8'h29); // [REQ_TIMER_COUNTDOWN] countdown_active
        $display("Test %0d: Countdown active passed", test_count);
        
        // Test 5: Countdown paused with i_ce deasserted
        test_count++;
        i_ce = 0;
        advance_clocks(2);
        check_timer_value(8'h29); // [REQ_TIMER_COUNTDOWN] countdown_paused
        i_ce = 1;
        $display("Test %0d: Countdown paused passed", test_count);
        
        // Test 6: Write zero value stops timer
        test_count++;
        wb_write(8'h00);
        check_timer_value(8'h00); // [REQ_TIMER_VALUE_LOAD] load_zero_value
        $display("Test %0d: Write zero stops timer passed", test_count);
        
        // Test 7: Auto-reload configuration enabled
        test_count++;
        wb_write(8'h85); // MSB=1, value=5
        check_auto_reload(1); // [REQ_AUTO_RELOAD_CONFIG] reload_enabled_write
        check_reload_value(8'h05);
        check_timer_value(8'h05);
        $display("Test %0d: Auto-reload enabled passed", test_count);
        
        // Test 8: Countdown to zero with auto-reload
        test_count++;
        wb_write(8'h85); // Reset to value 5 with auto-reload
        advance_clocks(5);
        check_timer_value(8'h00);
        check_int(1); // [REQ_INTERRUPT_GENERATION] interrupt_asserted
        advance_clocks(1);
        check_timer_value(8'h05); // [REQ_TIMER_RELOAD] reload_on_zero
        check_int(0); // Interrupt cleared on reload
        $display("Test %0d: Auto-reload countdown passed", test_count);
        
        // Test 9: Stop on zero without auto-reload
        test_count++;
        wb_write(8'h03); // MSB=0, value=3
        check_auto_reload(0);
        advance_clocks(3);
        check_timer_value(8'h00);
        check_int(1);
        advance_clocks(1);
        check_timer_value(8'h00); // [REQ_RUNNING_CONTROL] stop_on_zero_no_reload
        $display("Test %0d: Stop on zero without reload passed", test_count);
        
        // Test 10: Interrupt cleared by reset
        test_count++;
        reset_dut();
        check_int(0); // [REQ_INTERRUPT_GENERATION] interrupt_cleared_reset
        $display("Test %0d: Interrupt cleared by reset passed", test_count);
        
        // Test 11: Interrupt cleared by deasserting i_ce
        test_count++;
        i_ce = 1;
        wb_write(8'h02);
        advance_clocks(2);
        check_int(1);
        i_ce = 0;
        #1;
        check_int(0); // [REQ_INTERRUPT_GENERATION] interrupt_cleared_no_ce
        i_ce = 1;
        $display("Test %0d: Interrupt cleared by no CE passed", test_count);
        
        // Test 12: Read data with zero timer
        test_count++;
        wb_write(8'h00);
        wb_read();
        check_read_data(8'h00, 0); // [REQ_WB_READ_DATA] read_zero_timer
        $display("Test %0d: Read zero timer passed", test_count);
        
        // Test 13: Read data with non-zero timer
        test_count++;
        wb_write(8'h2A);
        wb_read();
        check_read_data(8'h2A, 0); // [REQ_WB_READ_DATA] read_nonzero_timer
        $display("Test %0d: Read non-zero timer passed", test_count);
        
        // Test 14: Read data with auto-reload enabled
        test_count++;
        wb_write(8'h85);
        wb_read();
        check_read_data(8'h05, 1); // [REQ_WB_READ_DATA] read_auto_reload_enabled
        $display("Test %0d: Read auto-reload enabled passed", test_count);
        
        // Test 15: Read data with auto-reload disabled
        test_count++;
        wb_write(8'h05);
        wb_read();
        check_read_data(8'h05, 0); // [REQ_WB_READ_DATA] read_auto_reload_disabled
        $display("Test %0d: Read auto-reload disabled passed", test_count);
        
        // Test 16: No acknowledge without strobe
        test_count++;
        i_wb_cyc = 1;
        i_wb_stb = 0;
        i_wb_we = 1;
        @(posedge i_clk);
        #1;
        if (o_wb_ack !== 0) begin
            $fatal(1, "[REQ_WB_ACKNOWLEDGE] FAIL: Acknowledge asserted without strobe");
        end
        i_wb_cyc = 0;
        i_wb_we = 0;
        $display("Test %0d: No ack without strobe passed", test_count);
        
        // Test 17: Write detection deasserted
        test_count++;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        wb_write(8'h10);
        check_timer_value(8'h10); // Verify write still works
        $display("Test %0d: Write detection deasserted passed", test_count);
        
        // Test 18: Countdown suspended on interrupt
        test_count++;
        wb_write(8'h01);
        advance_clocks(1);
        check_timer_value(8'h00);
        check_int(1);
        advance_clocks(2);
        check_timer_value(8'h00); // [REQ_TIMER_COUNTDOWN] countdown_suspended_on_int
        $display("Test %0d: Countdown suspended on interrupt passed", test_count);
        
        // Test 19: No reload without auto-reload
        test_count++;
        wb_write(8'h02);
        advance_clocks(2);
        check_timer_value(8'h00);
        check_int(1);
        advance_clocks(1);
        check_timer_value(8'h00); // [REQ_TIMER_RELOAD] no_reload_without_auto
        $display("Test %0d: No reload without auto passed", test_count);
        
        // Test 20: Reset during operation
        test_count++;
        wb_write(8'h05);
        reset_dut();
        check_int(0); // [REQ_RUNNING_CONTROL] reset_asserted
        wb_read();
        check_read_data(8'h00, 0);
        $display("Test %0d: Reset during operation passed", test_count);
        
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: Testbench timeout");
    end

endmodule
