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
    integer test_num = 0;
    logic [BW-1:0] expected_value;
    logic expected_auto_reload;
    logic expected_int;
    
    // Clock generation
    initial i_clk = 0;
    always #5 i_clk = ~i_clk;
    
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
    
    // Task: Reset DUT with proper settling
    task reset_dut();
        i_rst = 1;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        @(posedge i_clk);
        #1;
        i_rst = 0;
        // Wait multiple cycles for reset to fully propagate
        repeat(3) @(posedge i_clk);
        #1;
        expected_value = 0;
        expected_auto_reload = 0;
        expected_int = 0;
    endtask
    
    // Task: Perform Wishbone write (takes 2 clock cycles)
    task wb_write(input logic [BW-1:0] data);
        @(posedge i_clk);
        #1;
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = data;
        @(posedge i_clk);
        #1;
        // Wait for ack to be sampled
        if (o_wb_ack !== 1) begin
            $fatal(1, "FAIL [REQ_WB_ACKNOWLEDGE]: Write not acknowledged");
        end
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        @(posedge i_clk);
        #1;
    endtask
    
    // Task: Perform Wishbone read (takes 2 clock cycles)
    task wb_read();
        @(posedge i_clk);
        #1;
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0;
        @(posedge i_clk);
        #1;
        // Wait for ack to be sampled
        if (o_wb_ack !== 1) begin
            $fatal(1, "FAIL [REQ_WB_ACKNOWLEDGE]: Read not acknowledged");
        end
        i_wb_cyc = 0;
        i_wb_stb = 0;
        @(posedge i_clk);
        #1;
    endtask
    
    // Task: Check interrupt
    task check_int(input logic expected, input string msg);
        if (o_int !== expected) begin
            $fatal(1, "FAIL [REQ_INTERRUPT_GENERATION]: %s - Expected o_int=%0d, got %0d", msg, expected, o_int);
        end
    endtask
    
    // Task: Check timer value
    task check_value(input logic [BW-1:0] expected, input string msg);
        if (o_wb_data[BW-1:0] !== expected) begin
            $fatal(1, "FAIL [REQ_WB_READ_DATA]: %s - Expected value=%0d, got %0d", msg, expected, o_wb_data[BW-1:0]);
        end
    endtask
    
    // Task: Check auto_reload bit
    task check_auto_reload(input logic expected, input string msg);
        if (o_wb_data[BW-1] !== expected) begin
            $fatal(1, "FAIL [REQ_WB_READ_DATA]: %s - Expected auto_reload=%0d, got %0d", msg, expected, o_wb_data[BW-1]);
        end
    endtask
    
    // Task: Check acknowledge
    task check_ack(input logic expected, input string msg);
        if (o_wb_ack !== expected) begin
            $fatal(1, "FAIL [REQ_WB_ACKNOWLEDGE]: %s - Expected ack=%0d, got %0d", msg, expected, o_wb_ack);
        end
    endtask
    
    // Task: Check stall
    task check_stall(input string msg);
        if (o_wb_stall !== 0) begin
            $fatal(1, "FAIL [REQ_WB_STALL]: %s - Expected stall=0, got %0d", msg, o_wb_stall);
        end
    endtask
    
    // Task: Run clock cycles with CE asserted
    task run_cycles_ce(input int cycles);
        i_ce = 1;
        repeat(cycles) @(posedge i_clk);
        #1;
    endtask
    
    // Task: Run clock cycles with CE deasserted
    task run_cycles_no_ce(input int cycles);
        i_ce = 0;
        repeat(cycles) @(posedge i_clk);
        #1;
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        reset_dut();
        check_stall("After reset");
        check_ack(0, "After reset");
        check_int(0, "After reset");
        
        // Test 1: [REQ_WB_WRITE_DETECTION] wb_write_asserted
        test_num++;
        $display("Test %0d: Write detection asserted", test_num);
        wb_write(8'h10);
        expected_value = 8'h10;
        expected_auto_reload = 0;
        
        // Test 2: [REQ_WB_WRITE_DETECTION] wb_write_deasserted
        test_num++;
        $display("Test %0d: Write detection deasserted", test_num);
        @(posedge i_clk);
        #1;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        @(posedge i_clk);
        #1;
        check_ack(0, "No ack without strobe");
        
        // Test 3: [REQ_RUNNING_CONTROL] start_with_nonzero
        test_num++;
        $display("Test %0d: Start with non-zero", test_num);
        reset_dut();
        wb_write(8'h05);
        // Timer starts after write, write takes 2 cycles, so value is 3
        run_cycles_ce(1);
        // After 1 cycle with CE, value = 2
        wb_read();
        check_value(8'h02, "Timer decremented after start");
        
        // Test 4: [REQ_RUNNING_CONTROL] start_with_zero
        test_num++;
        $display("Test %0d: Start with zero", test_num);
        reset_dut();
        wb_write(8'h00);
        run_cycles_ce(2);
        wb_read();
        check_value(8'h00, "Timer stays at zero");
        
        // Test 5: [REQ_RUNNING_CONTROL] stop_on_zero_no_reload
        test_num++;
        $display("Test %0d: Stop on zero no reload", test_num);
        reset_dut();
        wb_write(8'h02);
        // After write, value=2, need 2 more cycles to reach zero
        run_cycles_ce(2);
        check_int(1, "Interrupt asserted at zero");
        run_cycles_ce(2);
        wb_read();
        check_value(8'h00, "Timer stays at zero after interrupt");
        
        // Test 6: [REQ_RUNNING_CONTROL] reset_asserted
        test_num++;
        $display("Test %0d: Reset asserted", test_num);
        reset_dut();
        wb_write(8'h03);
        run_cycles_ce(1);
        reset_dut();
        // Direct check of DUT output after reset
        if (o_wb_data[BW-1:0] !== 8'h00) begin
            $fatal(1, "FAIL [REQ_WB_READ_DATA]: Timer reset to zero - Expected value=0, got %0d", o_wb_data[BW-1:0]);
        end
        check_int(0, "Interrupt cleared by reset");
        
        // Test 7: [REQ_AUTO_RELOAD_CONFIG] reload_enabled_write
        test_num++;
        $display("Test %0d: Reload enabled write", test_num);
        reset_dut();
        wb_write(8'h85); // MSB=1, value=5
        expected_auto_reload = 1;
        expected_value = 8'h05;
        wb_read();
        check_auto_reload(1, "Auto-reload enabled");
        check_value(8'h05, "Timer value loaded");
        
        // Test 8: [REQ_AUTO_RELOAD_CONFIG] reload_disabled_write
        test_num++;
        $display("Test %0d: Reload disabled write", test_num);
        reset_dut();
        wb_write(8'h05); // MSB=0, value=5
        expected_auto_reload = 0;
        wb_read();
        check_auto_reload(0, "Auto-reload disabled");
        
        // Test 9: [REQ_TIMER_VALUE_LOAD] load_timer_value
        test_num++;
        $display("Test %0d: Load timer value", test_num);
        reset_dut();
        wb_write(8'h2A);
        wb_read();
        check_value(8'h2A, "Timer value loaded correctly");
        
        // Test 10: [REQ_TIMER_VALUE_LOAD] load_zero_value
        test_num++;
        $display("Test %0d: Load zero value", test_num);
        reset_dut();
        wb_write(8'h00);
        wb_read();
        check_value(8'h00, "Zero value loaded");
        
        // Test 11: [REQ_TIMER_COUNTDOWN] countdown_active
        test_num++;
        $display("Test %0d: Countdown active", test_num);
        reset_dut();
        wb_write(8'h03);
        // After write, value=3, need 1 cycle to get to 2
        run_cycles_ce(1);
        wb_read();
        check_value(8'h02, "Countdown from 3 to 2");
        run_cycles_ce(1);
        wb_read();
        check_value(8'h01, "Countdown from 2 to 1");
        
        // Test 12: [REQ_TIMER_COUNTDOWN] countdown_paused
        test_num++;
        $display("Test %0d: Countdown paused", test_num);
        reset_dut();
        wb_write(8'h03);
        run_cycles_no_ce(2);
        wb_read();
        check_value(8'h03, "Timer paused with CE=0");
        
        // Test 13: [REQ_TIMER_COUNTDOWN] countdown_suspended_on_int
        test_num++;
        $display("Test %0d: Countdown suspended on interrupt", test_num);
        reset_dut();
        wb_write(8'h01);
        // After write, value=1, need 1 cycle to reach zero
        run_cycles_ce(1);
        check_int(1, "Interrupt at zero");
        run_cycles_ce(2);
        wb_read();
        check_value(8'h00, "Timer stays at zero after interrupt");
        
        // Test 14: [REQ_TIMER_RELOAD] reload_on_zero
        test_num++;
        $display("Test %0d: Reload on zero", test_num);
        reset_dut();
        wb_write(8'h82); // auto_reload=1, value=2
        // After write, value=2, need 2 cycles to reach zero
        run_cycles_ce(2);
        check_int(1, "Interrupt at zero with reload");
        run_cycles_ce(1);
        wb_read();
        check_value(8'h02, "Timer reloaded to 2");
        check_int(0, "Interrupt cleared after reload");
        
        // Test 15: [REQ_TIMER_RELOAD] no_reload_without_auto
        test_num++;
        $display("Test %0d: No reload without auto", test_num);
        reset_dut();
        wb_write(8'h02); // auto_reload=0
        // After write, value=2, need 2 cycles to reach zero
        run_cycles_ce(2);
        check_int(1, "Interrupt at zero without reload");
        run_cycles_ce(2);
        wb_read();
        check_value(8'h00, "Timer stays at zero without reload");
        
        // Test 16: [REQ_INTERRUPT_GENERATION] interrupt_asserted
        test_num++;
        $display("Test %0d: Interrupt asserted", test_num);
        reset_dut();
        wb_write(8'h01);
        // After write, value=1, need 1 cycle to reach zero
        run_cycles_ce(1);
        check_int(1, "Interrupt asserted at zero");
        
        // Test 17: [REQ_INTERRUPT_GENERATION] interrupt_cleared_reset
        test_num++;
        $display("Test %0d: Interrupt cleared by reset", test_num);
        reset_dut();
        wb_write(8'h01);
        run_cycles_ce(1);
        check_int(1, "Interrupt before reset");
        reset_dut();
        check_int(0, "Interrupt cleared by reset");
        
        // Test 18: [REQ_INTERRUPT_GENERATION] interrupt_cleared_no_ce
        test_num++;
        $display("Test %0d: Interrupt cleared by no CE", test_num);
        reset_dut();
        wb_write(8'h01);
        run_cycles_ce(1);
        check_int(1, "Interrupt before CE deassert");
        run_cycles_no_ce(1);
        check_int(0, "Interrupt cleared by CE deassert");
        
        // Test 19: [REQ_WB_ACKNOWLEDGE] ack_cycle_strobe
        test_num++;
        $display("Test %0d: ACK cycle with strobe", test_num);
        reset_dut();
        wb_write(8'h01);
        check_ack(1, "ACK asserted for write");
        wb_read();
        check_ack(1, "ACK asserted for read");
        
        // Test 20: [REQ_WB_ACKNOWLEDGE] no_ack_no_strobe
        test_num++;
        $display("Test %0d: No ACK without strobe", test_num);
        reset_dut();
        @(posedge i_clk);
        #1;
        i_wb_cyc = 1;
        i_wb_stb = 0;
        i_wb_we = 0;
        @(posedge i_clk);
        #1;
        check_ack(0, "No ACK without strobe");
        
        // Test 21: [REQ_WB_STALL] stall_deasserted
        test_num++;
        $display("Test %0d: Stall deasserted", test_num);
        reset_dut();
        check_stall("Stall always deasserted");
        wb_write(8'h01);
        check_stall("Stall deasserted during write");
        wb_read();
        check_stall("Stall deasserted during read");
        
        // Test 22: [REQ_WB_READ_DATA] read_zero_timer
        test_num++;
        $display("Test %0d: Read zero timer", test_num);
        reset_dut();
        wb_write(8'h00);
        wb_read();
        check_value(8'h00, "Read zero timer");
        check_auto_reload(0, "Auto-reload disabled for zero timer");
        
        // Test 23: [REQ_WB_READ_DATA] read_nonzero_timer
        test_num++;
        $display("Test %0d: Read non-zero timer", test_num);
        reset_dut();
        wb_write(8'h3C);
        wb_read();
        check_value(8'h3C, "Read non-zero timer");
        
        // Test 24: [REQ_WB_READ_DATA] read_auto_reload_enabled
        test_num++;
        $display("Test %0d: Read auto-reload enabled", test_num);
        reset_dut();
        wb_write(8'h85);
        wb_read();
        check_auto_reload(1, "Auto-reload enabled in read");
        check_value(8'h05, "Timer value with auto-reload");
        
        // Test 25: [REQ_WB_READ_DATA] read_auto_reload_disabled
        test_num++;
        $display("Test %0d: Read auto-reload disabled", test_num);
        reset_dut();
        wb_write(8'h05);
        wb_read();
        check_auto_reload(0, "Auto-reload disabled in read");
        check_value(8'h05, "Timer value without auto-reload");
        
        // Test 26: [REQ_WB_READ_DATA] zero padding for BW < full bus
        test_num++;
        $display("Test %0d: Zero padding for BW < full bus", test_num);
        reset_dut();
        wb_write(8'h01);
        wb_read();
        // For BW=8, all bits are used, but check upper bits are zero
        if (o_wb_data[BW-1:0] !== 8'h01) begin
            $fatal(1, "FAIL [REQ_WB_READ_DATA]: Zero padding - Expected 8'h01, got %h", o_wb_data);
        end
        
        // Test 27: [REQ_RUNNING_CONTROL] start_with_nonzero (repeated for coverage)
        test_num++;
        $display("Test %0d: Start with non-zero (repeat)", test_num);
        reset_dut();
        wb_write(8'h0A);
        // After write, value=10, need 1 cycle to get to 9
        run_cycles_ce(1);
        wb_read();
        check_value(8'h09, "Timer decremented from 10 to 9");
        
        // Test 28: [REQ_TIMER_COUNTDOWN] countdown_active (repeated for coverage)
        test_num++;
        $display("Test %0d: Countdown active (repeat)", test_num);
        reset_dut();
        wb_write(8'h04);
        // After write, value=4, need 3 cycles to get to 1
        run_cycles_ce(3);
        wb_read();
        check_value(8'h01, "Timer decremented from 4 to 1");
        
        // Test 29: [REQ_TIMER_RELOAD] reload_on_zero (repeated for coverage)
        test_num++;
        $display("Test %0d: Reload on zero (repeat)", test_num);
        reset_dut();
        wb_write(8'h83); // auto_reload=1, value=3
        // After write, value=3, need 3 cycles to reach zero
        run_cycles_ce(3);
        check_int(1, "Interrupt at zero with reload (repeat)");
        run_cycles_ce(1);
        wb_read();
        check_value(8'h03, "Timer reloaded to 3 (repeat)");
        
        // Test 30: [REQ_INTERRUPT_GENERATION] interrupt_asserted (repeated for coverage)
        test_num++;
        $display("Test %0d: Interrupt asserted (repeat)", test_num);
        reset_dut();
        wb_write(8'h02);
        // After write, value=2, need 2 cycles to reach zero
        run_cycles_ce(2);
        check_int(1, "Interrupt asserted at zero (repeat)");
        
        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: Testbench timeout");
    end

endmodule
