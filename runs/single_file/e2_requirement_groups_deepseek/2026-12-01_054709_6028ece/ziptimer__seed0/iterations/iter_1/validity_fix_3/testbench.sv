module tb_ziptimer;
    parameter BW = 8;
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
    integer test_count = 0;
    
    // Expected state tracking
    logic [BW-1:0] expected_timer_value;
    logic expected_auto_reload;
    logic expected_running;
    logic expected_int;
    logic [BW-1:0] expected_reload_value;
    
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
    initial begin
        i_clk = 0;
        forever #5 i_clk = ~i_clk;
    end
    
    // Task: Reset DUT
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
        expected_timer_value = 0;
        expected_auto_reload = 0;
        expected_running = 0;
        expected_int = 0;
        expected_reload_value = 0;
        @(posedge i_clk);
        #1;
    endtask
    
    // Task: Perform Wishbone write
    task wb_write(input [BW-1:0] data);
        @(posedge i_clk);
        #1;
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = data;
        @(posedge i_clk);
        #1;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        // Update expected state after write
        expected_timer_value = data[BW-2:0];
        if (RELOADABLE) begin
            expected_auto_reload = data[BW-1];
            if (data[BW-1] && (data[BW-2:0] != 0)) begin
                expected_reload_value = data[BW-2:0];
            end
        end else begin
            expected_auto_reload = 0;
            expected_reload_value = 0;
        end
        if (data[BW-2:0] != 0) begin
            expected_running = 1;
        end else begin
            expected_running = 0;
        end
        expected_int = 0;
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
        i_wb_cyc = 0;
        i_wb_stb = 0;
    endtask
    
    // Task: Run timer for N cycles (with proper expected state update)
    task run_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i++) begin
            // Check for interrupt generation first (before decrement)
            if (expected_running && i_ce && (expected_timer_value == 0)) begin
                expected_int = 1;
                if (expected_auto_reload) begin
                    // Will reload on next cycle
                end else begin
                    expected_running = 0;
                end
            end
            // Handle reload
            if (expected_int && expected_auto_reload && expected_running) begin
                expected_timer_value = expected_reload_value;
                expected_int = 0;
            end
            // Update expected state before clock edge
            if (expected_running && i_ce && !expected_int) begin
                if (expected_timer_value > 0) begin
                    expected_timer_value = expected_timer_value - 1;
                end
            end
            @(posedge i_clk);
            #1;
        end
    endtask
    
    // Task: Check condition
    task check(input bit condition, input string message);
        if (!condition) begin
            $fatal(1, "FAIL: %s", message);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        reset_dut();
        
        // [REQ_WB_STALL] - Check stall is always deasserted
        check(o_wb_stall == 0, "[REQ_WB_STALL] stall_deasserted: Stall should be 0 after reset");
        
        // [REQ_WB_ACKNOWLEDGE] - Test no ack without strobe
        i_wb_cyc = 1;
        i_wb_stb = 0;
        run_cycles(1);
        check(o_wb_ack == 0, "[REQ_WB_ACKNOWLEDGE] no_ack_no_strobe: Ack should be 0 without strobe");
        i_wb_cyc = 0;
        
        // [REQ_WB_ACKNOWLEDGE] - Test ack with strobe
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0;
        run_cycles(1);
        check(o_wb_ack == 1, "[REQ_WB_ACKNOWLEDGE] ack_cycle_strobe: Ack should be 1 with strobe");
        i_wb_cyc = 0;
        i_wb_stb = 0;
        
        // [REQ_WB_READ_DATA] - Read after reset (zero timer)
        wb_read();
        check(o_wb_data[BW-1] == 0, "[REQ_WB_READ_DATA] read_auto_reload_disabled: MSB should be 0");
        check(o_wb_data[BW-2:0] == 0, "[REQ_WB_READ_DATA] read_zero_timer: Timer value should be 0");
        
        // [REQ_WB_WRITE_DETECTION] - Test write detection with all signals asserted
        // [REQ_TIMER_VALUE_LOAD] - Load non-zero timer value
        wb_write(8'h2A);
        check(o_wb_ack == 1, "[REQ_WB_WRITE_DETECTION] wb_write_asserted: Write should be acknowledged");
        
        // [REQ_RUNNING_CONTROL] - Timer should start with non-zero value
        // Verify by checking countdown behavior
        i_ce = 1;
        run_cycles(1);
        check(o_wb_data[BW-2:0] == 8'h29, "[REQ_RUNNING_CONTROL] start_with_nonzero: Timer should be running and decrement");
        
        // [REQ_TIMER_VALUE_LOAD] - Check timer value loaded via read
        wb_read();
        check(o_wb_data[BW-2:0] == 8'h29, "[REQ_TIMER_VALUE_LOAD] load_timer_value: Timer value should be 0x29");
        
        // [REQ_TIMER_COUNTDOWN] - Test countdown
        run_cycles(1);
        wb_read();
        check(o_wb_data[BW-2:0] == 8'h28, "[REQ_TIMER_COUNTDOWN] countdown_active: Timer should decrement to 0x28");
        
        // [REQ_TIMER_COUNTDOWN] - Test pause with i_ce deasserted
        i_ce = 0;
        run_cycles(2);
        wb_read();
        check(o_wb_data[BW-2:0] == 8'h28, "[REQ_TIMER_COUNTDOWN] countdown_paused: Timer should not decrement when i_ce=0");
        
        // [REQ_INTERRUPT_GENERATION] - Test interrupt cleared when i_ce deasserted
        check(o_int == 0, "[REQ_INTERRUPT_GENERATION] interrupt_cleared_no_ce: Interrupt should be 0 when i_ce=0");
        
        // Resume countdown to zero
        i_ce = 1;
        run_cycles(40); // 0x28 = 40 cycles to reach 0
        wb_read();
        check(o_wb_data[BW-2:0] == 0, "[REQ_TIMER_COUNTDOWN] countdown_active: Timer should reach 0");
        
        // [REQ_INTERRUPT_GENERATION] - Check interrupt asserted
        check(o_int == 1, "[REQ_INTERRUPT_GENERATION] interrupt_asserted: Interrupt should be asserted at zero");
        
        // [REQ_RUNNING_CONTROL] - Timer should stop at zero without auto-reload
        // Verify by checking no further decrement
        run_cycles(2);
        wb_read();
        check(o_wb_data[BW-2:0] == 0, "[REQ_RUNNING_CONTROL] stop_on_zero_no_reload: Timer should stay at 0");
        
        // [REQ_TIMER_COUNTDOWN] - Test countdown suspended on interrupt
        check(o_wb_data[BW-2:0] == 0, "[REQ_TIMER_COUNTDOWN] countdown_suspended_on_int: Timer should stay at 0 when interrupt pending");
        
        // [REQ_INTERRUPT_GENERATION] - Test interrupt cleared on reset
        reset_dut();
        check(o_int == 0, "[REQ_INTERRUPT_GENERATION] interrupt_cleared_reset: Interrupt should be cleared on reset");
        
        // [REQ_RUNNING_CONTROL] - Test reset stops timer
        wb_read();
        check(o_wb_data[BW-2:0] == 0, "[REQ_RUNNING_CONTROL] reset_asserted: Timer should be stopped after reset");
        
        // [REQ_RUNNING_CONTROL] - Test start with zero value
        wb_write(8'h00);
        i_ce = 1;
        run_cycles(2);
        wb_read();
        check(o_wb_data[BW-2:0] == 0, "[REQ_RUNNING_CONTROL] start_with_zero: Timer should not start with zero value");
        
        // [REQ_AUTO_RELOAD_CONFIG] - Test auto-reload configuration
        // Write with MSB set (auto-reload enable) and non-zero timer value
        wb_write(8'h85); // MSB=1, timer value=5
        i_ce = 1;
        run_cycles(5); // Count down from 5 to 0
        check(o_int == 1, "[REQ_INTERRUPT_GENERATION] interrupt_asserted: Interrupt should be asserted");
        
        // [REQ_TIMER_RELOAD] - Test reload on zero
        run_cycles(1);
        wb_read();
        check(o_wb_data[BW-2:0] == 8'h05, "[REQ_TIMER_RELOAD] reload_on_zero: Timer should reload to 5");
        check(o_int == 0, "[REQ_INTERRUPT_GENERATION] interrupt_cleared_no_ce: Interrupt should be cleared after reload");
        
        // [REQ_WB_READ_DATA] - Test read with auto-reload enabled
        wb_read();
        check(o_wb_data[BW-1] == 1, "[REQ_WB_READ_DATA] read_auto_reload_enabled: MSB should be 1");
        check(o_wb_data[BW-2:0] == 8'h05, "[REQ_WB_READ_DATA] read_nonzero_timer: Timer value should be 5");
        
        // Test no reload without auto-reload
        wb_write(8'h03); // MSB=0, timer value=3
        i_ce = 1;
        run_cycles(3); // Count down to 0
        check(o_int == 1, "[REQ_INTERRUPT_GENERATION] interrupt_asserted: Interrupt should be asserted");
        
        // [REQ_TIMER_RELOAD] - No reload without auto-reload
        run_cycles(1);
        wb_read();
        check(o_wb_data[BW-2:0] == 0, "[REQ_TIMER_RELOAD] no_reload_without_auto: Timer should stay at 0");
        
        // [REQ_WB_READ_DATA] - Test read with auto-reload disabled
        wb_read();
        check(o_wb_data[BW-1] == 0, "[REQ_WB_READ_DATA] read_auto_reload_disabled: MSB should be 0");
        check(o_wb_data[BW-2:0] == 0, "[REQ_WB_READ_DATA] read_zero_timer: Timer value should be 0");
        
        // [REQ_WB_WRITE_DETECTION] - Test write detection deasserted
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        run_cycles(1);
        // Verify no state change occurred
        wb_read();
        check(o_wb_data[BW-2:0] == 0, "[REQ_WB_WRITE_DETECTION] wb_write_deasserted: Write should not be detected");
        
        // [REQ_TIMER_VALUE_LOAD] - Test load zero value
        wb_write(8'h00);
        wb_read();
        check(o_wb_data[BW-2:0] == 0, "[REQ_TIMER_VALUE_LOAD] load_zero_value: Timer value should be 0");
        
        // Test with RELOADABLE=0
        // Note: This would require a separate DUT instance with different parameter
        // For this testbench, we've tested with RELOADABLE=1
        
        $display("ALL TESTS PASSED");
        $finish;
    end
    
endmodule
