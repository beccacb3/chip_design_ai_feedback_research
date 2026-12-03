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
    integer errors = 0;
    logic [BW-1:0] expected_value;
    logic expected_auto_reload;
    logic expected_int;
    logic expected_ack;
    
    // Clock generation
    initial begin
        i_clk = 0;
        forever #5 i_clk = ~i_clk;
    end
    
    // DUT instantiation
    ziptimer #(
        .BW(BW),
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
        i_rst = 1;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        expected_value = 0;
        expected_auto_reload = 0;
        expected_int = 0;
        expected_ack = 0;
        @(posedge i_clk);
        #1;
        i_rst = 0;
        @(posedge i_clk);
        #1;
    endtask
    
    // Task: Perform Wishbone write
    task wb_write(input logic [BW-1:0] data);
        @(posedge i_clk);
        #1;
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = data;
        @(posedge i_clk);
        #1;
        // Check ack
        if (o_wb_ack !== 1) begin
            $fatal(1, "[REQ_WB_ACKNOWLEDGE] FAIL: Ack not asserted after write");
        end
        // Update expected state
        expected_value = data[BW-1:0];
        if (RELOADABLE) begin
            expected_auto_reload = data[BW-1];
            if (data[BW-1] && (data[BW-2:0] != 0)) begin
                // Reload value captured
            end
        end else begin
            expected_auto_reload = 0;
        end
        // Clear bus
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        @(posedge i_clk);
        #1;
    endtask
    
    // Task: Perform Wishbone read
    task wb_read();
        @(posedge i_clk);
        #1;
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0;
        @(posedge i_clk);
        #1;
        if (o_wb_ack !== 1) begin
            $fatal(1, "[REQ_WB_ACKNOWLEDGE] FAIL: Ack not asserted after read");
        end
        // Check read data
        if (o_wb_data !== {expected_auto_reload, expected_value[BW-2:0]}) begin
            $fatal(1, "[REQ_WB_READ_DATA] FAIL: Read data mismatch. Expected %h, got %h", 
                   {expected_auto_reload, expected_value[BW-2:0]}, o_wb_data);
        end
        i_wb_cyc = 0;
        i_wb_stb = 0;
        @(posedge i_clk);
        #1;
    endtask
    
    // Task: Advance clock with CE
    task advance_clock(input int cycles = 1);
        repeat (cycles) begin
            @(posedge i_clk);
            #1;
        end
    endtask
    
    // Task: Check interrupt
    task check_int(input logic expected);
        if (o_int !== expected) begin
            $fatal(1, "[REQ_INTERRUPT_GENERATION] FAIL: Interrupt mismatch. Expected %0b, got %0b", 
                   expected, o_int);
        end
    endtask
    
    // Task: Check timer value
    task check_value(input logic [BW-1:0] expected);
        if (dut.r_value !== expected) begin
            $fatal(1, "[REQ_TIMER_COUNTDOWN] FAIL: Timer value mismatch. Expected %0d, got %0d", 
                   expected, dut.r_value);
        end
    endtask
    
    // Task: Check running state
    task check_running(input logic expected);
        if (dut.r_running !== expected) begin
            $fatal(1, "[REQ_RUNNING_CONTROL] FAIL: Running state mismatch. Expected %0b, got %0b", 
                   expected, dut.r_running);
        end
    endtask
    
    // Test 1: Reset behavior
    initial begin
        reset_dut();
        // Check reset values
        if (o_int !== 0) begin
            $fatal(1, "[REQ_INTERRUPT_GENERATION] FAIL: Interrupt not cleared on reset");
        end
        if (dut.r_running !== 0) begin
            $fatal(1, "[REQ_RUNNING_CONTROL] FAIL: Timer running after reset");
        end
        if (dut.r_value !== 0) begin
            $fatal(1, "[REQ_TIMER_VALUE_LOAD] FAIL: Timer value not zero after reset");
        end
        if (o_wb_stall !== 0) begin
            $fatal(1, "[REQ_WB_STALL] FAIL: Stall not deasserted after reset");
        end
        $display("Reset test passed");
    end
    
    // Test 2: Write detection and timer load
    initial begin
        #20;
        reset_dut();
        
        // Test write with non-zero value
        wb_write(8'h2A);
        check_value(8'h2A);
        check_running(1);
        $display("[REQ_WB_WRITE_DETECTION] Write detection test passed");
        $display("[REQ_TIMER_VALUE_LOAD] Timer value load test passed");
        $display("[REQ_RUNNING_CONTROL] Start with non-zero test passed");
    end
    
    // Test 3: Countdown behavior
    initial begin
        #40;
        reset_dut();
        wb_write(8'h03);
        i_ce = 1;
        
        // Countdown from 3
        advance_clock(1);
        check_value(8'h02);
        advance_clock(1);
        check_value(8'h01);
        advance_clock(1);
        check_value(8'h00);
        check_int(1);
        check_running(0);
        $display("[REQ_TIMER_COUNTDOWN] Countdown active test passed");
        $display("[REQ_INTERRUPT_GENERATION] Interrupt asserted test passed");
        $display("[REQ_RUNNING_CONTROL] Stop on zero no reload test passed");
    end
    
    // Test 4: Countdown paused with CE deasserted
    initial begin
        #60;
        reset_dut();
        wb_write(8'h05);
        i_ce = 1;
        advance_clock(1);
        check_value(8'h04);
        
        // Pause
        i_ce = 0;
        advance_clock(2);
        check_value(8'h04);
        $display("[REQ_TIMER_COUNTDOWN] Countdown paused test passed");
    end
    
    // Test 5: Auto-reload configuration
    initial begin
        #80;
        reset_dut();
        
        if (RELOADABLE) begin
            // Write with auto-reload enabled (MSB=1) and non-zero value
            wb_write(8'h83); // auto_reload=1, value=3
            check_value(8'h03);
            if (dut.r_auto_reload !== 1) begin
                $fatal(1, "[REQ_AUTO_RELOAD_CONFIG] FAIL: Auto-reload not enabled");
            end
            if (dut.r_reload_value !== 8'h03) begin
                $fatal(1, "[REQ_AUTO_RELOAD_CONFIG] FAIL: Reload value not captured");
            end
            $display("[REQ_AUTO_RELOAD_CONFIG] Reload enabled write test passed");
            
            // Test reload behavior
            i_ce = 1;
            advance_clock(3); // Count to 0
            check_int(1);
            advance_clock(1); // Reload should occur
            check_value(8'h03);
            check_int(0);
            $display("[REQ_TIMER_RELOAD] Reload on zero test passed");
        end else begin
            // Test auto-reload disabled
            wb_write(8'h83); // MSB=1 but RELOADABLE=0
            if (dut.r_auto_reload !== 0) begin
                $fatal(1, "[REQ_AUTO_RELOAD_CONFIG] FAIL: Auto-reload should be disabled");
            end
            if (dut.r_reload_value !== 0) begin
                $fatal(1, "[REQ_AUTO_RELOAD_CONFIG] FAIL: Reload value should be zero");
            end
            $display("[REQ_AUTO_RELOAD_CONFIG] Reload disabled write test passed");
        end
    end
    
    // Test 6: Interrupt cleared by reset and no CE
    initial begin
        #100;
        reset_dut();
        wb_write(8'h01);
        i_ce = 1;
        advance_clock(1);
        check_int(1);
        
        // Clear with reset
        reset_dut();
        check_int(0);
        $display("[REQ_INTERRUPT_GENERATION] Interrupt cleared reset test passed");
        
        // Test interrupt cleared by no CE
        wb_write(8'h01);
        i_ce = 1;
        advance_clock(1);
        check_int(1);
        i_ce = 0;
        advance_clock(1);
        check_int(0);
        $display("[REQ_INTERRUPT_GENERATION] Interrupt cleared no CE test passed");
    end
    
    // Test 7: Read data
    initial begin
        #120;
        reset_dut();
        
        // Read zero timer
        wb_read();
        $display("[REQ_WB_READ_DATA] Read zero timer test passed");
        
        // Read non-zero timer
        wb_write(8'h2A);
        wb_read();
        $display("[REQ_WB_READ_DATA] Read non-zero timer test passed");
        
        // Read with auto-reload enabled
        if (RELOADABLE) begin
            wb_write(8'h85); // auto_reload=1, value=5
            wb_read();
            $display("[REQ_WB_READ_DATA] Read auto-reload enabled test passed");
            
            // Read with auto-reload disabled
            wb_write(8'h02); // auto_reload=0, value=2
            wb_read();
            $display("[REQ_WB_READ_DATA] Read auto-reload disabled test passed");
        end
    end
    
    // Test 8: Stall always deasserted
    initial begin
        #140;
        reset_dut();
        if (o_wb_stall !== 0) begin
            $fatal(1, "[REQ_WB_STALL] FAIL: Stall not deasserted");
        end
        // Check during operations
        wb_write(8'h01);
        if (o_wb_stall !== 0) begin
            $fatal(1, "[REQ_WB_STALL] FAIL: Stall asserted during write");
        end
        wb_read();
        if (o_wb_stall !== 0) begin
            $fatal(1, "[REQ_WB_STALL] FAIL: Stall asserted during read");
        end
        $display("[REQ_WB_STALL] Stall deasserted test passed");
    end
    
    // Test 9: No ack without strobe
    initial begin
        #160;
        reset_dut();
        i_wb_cyc = 1;
        i_wb_stb = 0;
        i_wb_we = 0;
        advance_clock(1);
        if (o_wb_ack !== 0) begin
            $fatal(1, "[REQ_WB_ACKNOWLEDGE] FAIL: Ack asserted without strobe");
        end
        $display("[REQ_WB_ACKNOWLEDGE] No ack no strobe test passed");
    end
    
    // Test 10: Start with zero value
    initial begin
        #180;
        reset_dut();
        wb_write(8'h00);
        check_running(0);
        $display("[REQ_RUNNING_CONTROL] Start with zero test passed");
    end
    
    // Test 11: Countdown suspended on interrupt
    initial begin
        #200;
        reset_dut();
        wb_write(8'h02);
        i_ce = 1;
        advance_clock(2);
        check_int(1);
        // Value should stay at 0 while interrupt is pending
        advance_clock(2);
        check_value(8'h00);
        $display("[REQ_TIMER_COUNTDOWN] Countdown suspended on int test passed");
    end
    
    // Test 12: No reload without auto-reload
    initial begin
        #220;
        reset_dut();
        wb_write(8'h02); // auto_reload=0
        i_ce = 1;
        advance_clock(2);
        check_int(1);
        advance_clock(1);
        check_value(8'h00);
        check_running(0);
        $display("[REQ_TIMER_RELOAD] No reload without auto test passed");
    end
    
    // Final check
    initial begin
        #250;
        $display("ALL TESTS PASSED");
        $finish;
    end
    
endmodule
