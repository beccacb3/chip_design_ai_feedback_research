`timescale 1ns/1ps

module tb_REQ_TIMER_COUNTDOWN;
    // Parameters matching DUT defaults
    parameter BW = 32;
    parameter VW = BW-1;
    parameter RELOADABLE = 1;
    
    // DUT signals
    logic i_clk, i_rst, i_ce;
    logic i_wb_cyc, i_wb_stb, i_wb_we;
    logic [BW-1:0] i_wb_data;
    logic o_wb_ack;
    logic o_wb_stall;
    logic [BW-1:0] o_wb_data;
    logic o_int;
    
    // Testbench control
    logic [BW-1:0] expected_value;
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
    
    // Task to perform Wishbone write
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
                $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Write not acknowledged");
            end
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Task to perform Wishbone read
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
                $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Read not acknowledged");
            end
            data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task to check current timer value
    task check_value;
        input [BW-1:0] exp_val;
        input [255:0] context;
        logic [BW-1:0] read_data;
        begin
            wb_read(read_data);
            if (read_data !== exp_val) begin
                $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] %s: Expected value %0d, got %0d", 
                       context, exp_val, read_data);
            end
        end
    endtask
    
    // Task to check interrupt state
    task check_int;
        input logic exp_int;
        input [255:0] context;
        begin
            if (o_int !== exp_int) begin
                $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] %s: Expected interrupt %0b, got %0b",
                       context, exp_int, o_int);
            end
        end
    endtask
    
    // Task to advance one clock cycle with clock enable
    task advance_cycle;
        input logic ce;
        begin
            @(negedge i_clk);
            i_ce = ce;
            @(posedge i_clk);
            #1;
        end
    endtask
    
    // Reset task
    task reset_dut;
        begin
            i_rst = 1;
            i_ce = 0;
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
            @(negedge i_clk);
            @(posedge i_clk);
            #1;
            i_rst = 0;
            @(negedge i_clk);
        end
    endtask
    
    // Main test sequence
    initial begin
        logic [BW-1:0] read_data;
        
        // Initialize signals
        i_rst = 0;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        
        // Reset the DUT
        reset_dut();
        
        // Test 1: countdown_active - Timer counts down when running, CE asserted, no interrupt
        $display("Test 1: countdown_active");
        // Write initial value 10 (without auto-reload bit)
        wb_write(32'h0000000A);
        // Start timer (write with running bit - MSB set, no auto-reload)
        wb_write(32'h8000000A);
        
        // Check initial value
        check_value(32'h0000000A, "Initial value after start");
        check_int(0, "No interrupt initially");
        
        // Advance 3 cycles with CE asserted
        expected_value = 32'h0000000A;
        for (int i = 0; i < 3; i++) begin
            advance_cycle(1);
            expected_value = expected_value - 1;
            check_value(expected_value, $sformatf("After %0d cycles", i+1));
            check_int(0, "No interrupt during countdown");
        end
        
        // Test 2: countdown_paused - Timer stops when CE deasserted
        $display("Test 2: countdown_paused");
        // Advance 2 cycles with CE deasserted
        for (int i = 0; i < 2; i++) begin
            advance_cycle(0);
            check_value(expected_value, $sformatf("Paused at cycle %0d", i+1));
            check_int(0, "No interrupt while paused");
        end
        
        // Resume counting
        advance_cycle(1);
        expected_value = expected_value - 1;
        check_value(expected_value, "After resume");
        
        // Test 3: countdown_suspended_on_int - Timer stops when interrupt pending
        $display("Test 3: countdown_suspended_on_int");
        // Write value 2 and start
        wb_write(32'h00000002);
        wb_write(32'h80000002);
        expected_value = 32'h00000002;
        
        // Count down to 1
        advance_cycle(1);
        expected_value = expected_value - 1;
        check_value(expected_value, "Countdown to 1");
        check_int(0, "No interrupt at value 1");
        
        // Count down to 0 - interrupt should assert
        advance_cycle(1);
        expected_value = expected_value - 1;
        check_value(expected_value, "Countdown to 0");
        check_int(1, "Interrupt asserted at zero");
        
        // With interrupt pending, timer should not decrement even with CE
        advance_cycle(1);
        check_value(expected_value, "Value unchanged with interrupt pending");
        check_int(1, "Interrupt remains asserted");
        
        // Clear interrupt by writing new value
        wb_write(32'h00000005);
        wb_write(32'h80000005);
        expected_value = 32'h00000005;
        check_int(0, "Interrupt cleared by write");
        
        // Verify countdown continues after interrupt cleared
        advance_cycle(1);
        expected_value = expected_value - 1;
        check_value(expected_value, "Countdown after interrupt cleared");
        
        // Test edge case: countdown to zero with CE deasserted
        $display("Test 4: countdown to zero with CE deasserted");
        wb_write(32'h00000001);
        wb_write(32'h80000001);
        expected_value = 32'h00000001;
        
        // Deassert CE before reaching zero
        advance_cycle(0);
        check_value(expected_value, "Value 1 with CE deasserted");
        check_int(0, "No interrupt with CE deasserted");
        
        // Assert CE to reach zero
        advance_cycle(1);
        expected_value = expected_value - 1;
        check_value(expected_value, "Value 0 with CE asserted");
        check_int(1, "Interrupt asserted at zero");
        
        // Verify no further decrement
        advance_cycle(1);
        check_value(expected_value, "No decrement at zero");
        check_int(1, "Interrupt still asserted");
        
        // Test edge case: countdown from 1 to 0 with CE asserted continuously
        $display("Test 5: continuous countdown to zero");
        wb_write(32'h00000003);
        wb_write(32'h80000003);
        expected_value = 32'h00000003;
        
        // Count down to zero with CE always asserted
        for (int i = 0; i < 3; i++) begin
            advance_cycle(1);
            expected_value = expected_value - 1;
            check_value(expected_value, $sformatf("Continuous countdown step %0d", i+1));
            if (i < 2) begin
                check_int(0, "No interrupt before zero");
            end
        end
        check_int(1, "Interrupt at zero");
        
        // Test edge case: countdown with CE toggling
        $display("Test 6: countdown with CE toggling");
        wb_write(32'h00000004);
        wb_write(32'h80000004);
        expected_value = 32'h00000004;
        
        // Toggle CE pattern: 1,0,1,0,1
        advance_cycle(1);
        expected_value = expected_value - 1;
        check_value(expected_value, "CE=1 step 1");
        
        advance_cycle(0);
        check_value(expected_value, "CE=0 step 2");
        
        advance_cycle(1);
        expected_value = expected_value - 1;
        check_value(expected_value, "CE=1 step 3");
        
        advance_cycle(0);
        check_value(expected_value, "CE=0 step 4");
        
        advance_cycle(1);
        expected_value = expected_value - 1;
        check_value(expected_value, "CE=1 step 5");
        
        // Test edge case: countdown with large value
        $display("Test 7: countdown with large value");
        wb_write(32'hFFFFFFF0);
        wb_write(32'h8FFFFFF0);
        expected_value = 32'hFFFFFFF0;
        
        // Count down a few cycles
        for (int i = 0; i < 3; i++) begin
            advance_cycle(1);
            expected_value = expected_value - 1;
            check_value(expected_value, $sformatf("Large value countdown step %0d", i+1));
        end
        
        // Test edge case: countdown from 0 (should immediately interrupt)
        $display("Test 8: countdown from 0");
        wb_write(32'h00000000);
        wb_write(32'h80000000);
        expected_value = 32'h00000000;
        check_int(1, "Interrupt immediately when starting at 0");
        
        // Verify no decrement below zero
        advance_cycle(1);
        check_value(expected_value, "No decrement below zero");
        check_int(1, "Interrupt remains at zero");
        
        // Test edge case: countdown with CE deasserted at start
        $display("Test 9: countdown with CE deasserted at start");
        wb_write(32'h00000005);
        wb_write(32'h80000005);
        expected_value = 32'h00000005;
        
        // Keep CE deasserted for 3 cycles
        for (int i = 0; i < 3; i++) begin
            advance_cycle(0);
            check_value(expected_value, $sformatf("CE deasserted cycle %0d", i+1));
        end
        
        // Assert CE and verify countdown resumes
        advance_cycle(1);
        expected_value = expected_value - 1;
        check_value(expected_value, "Countdown resumes after CE asserted");
        
        // Final cleanup - stop timer
        wb_write(32'h00000000);
        
        $display("PASS: [REQ_TIMER_COUNTDOWN]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Testbench timeout");
    end

endmodule
