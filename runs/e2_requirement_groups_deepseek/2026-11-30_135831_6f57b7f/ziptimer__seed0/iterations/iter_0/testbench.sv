`timescale 1ns/1ps

module tb_ziptimer;
    parameter BW = 8;
    parameter VW = BW-1;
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
    
    // Testbench variables
    integer test_count = 0;
    reg [BW-1:0] expected_value;
    reg expected_auto_reload;
    reg expected_int;
    reg expected_ack;
    
    // Clock generation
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
    
    // Task to perform write operation
    task wb_write(input [BW-1:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            @(posedge i_clk);
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Task to perform read operation
    task wb_read();
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task to wait for interrupt
    task wait_for_int(input integer timeout_cycles);
        integer i;
        begin
            i = 0;
            while (!o_int && i < timeout_cycles) begin
                @(posedge i_clk);
                i = i + 1;
            end
        end
    endtask
    
    // Test 1: [REQ_WB_WRITE_DETECTION] wb_write_asserted
    task test_wb_write_asserted();
        begin
            $display("Test [REQ_WB_WRITE_DETECTION]: wb_write_asserted");
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
            
            // Write non-zero value
            wb_write(8'h05);
            #1;
            if (dut.r_value !== 8'h05)
                $fatal(1, "FAIL [REQ_WB_WRITE_DETECTION]: Timer value not loaded on write");
            if (dut.r_running !== 1)
                $fatal(1, "FAIL [REQ_WB_WRITE_DETECTION]: Timer not running after write");
            test_count = test_count + 1;
        end
    endtask
    
    // Test 2: [REQ_WB_WRITE_DETECTION] wb_write_deasserted
    task test_wb_write_deasserted();
        begin
            $display("Test [REQ_WB_WRITE_DETECTION]: wb_write_deasserted");
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
            
            // Write initial value
            wb_write(8'h0A);
            #1;
            expected_value = 8'h0A;
            
            // Wait a few cycles without write
            repeat (3) @(posedge i_clk);
            #1;
            if (dut.r_value !== expected_value - 3)
                $fatal(1, "FAIL [REQ_WB_WRITE_DETECTION]: Timer should have decremented without write");
            test_count = test_count + 1;
        end
    endtask
    
    // Test 3: [REQ_RUNNING_CONTROL] start_with_nonzero
    task test_start_with_nonzero();
        begin
            $display("Test [REQ_RUNNING_CONTROL]: start_with_nonzero");
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
            
            wb_write(8'h03);
            #1;
            if (dut.r_running !== 1)
                $fatal(1, "FAIL [REQ_RUNNING_CONTROL]: Timer should start with non-zero value");
            test_count = test_count + 1;
        end
    endtask
    
    // Test 4: [REQ_RUNNING_CONTROL] start_with_zero
    task test_start_with_zero();
        begin
            $display("Test [REQ_RUNNING_CONTROL]: start_with_zero");
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
            
            wb_write(8'h00);
            #1;
            if (dut.r_running !== 0)
                $fatal(1, "FAIL [REQ_RUNNING_CONTROL]: Timer should not start with zero value");
            test_count = test_count + 1;
        end
    endtask
    
    // Test 5: [REQ_RUNNING_CONTROL] stop_on_zero_no_reload
    task test_stop_on_zero_no_reload();
        begin
            $display("Test [REQ_RUNNING_CONTROL]: stop_on_zero_no_reload");
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
            
            // Write value 2 with auto-reload disabled (MSB=0)
            wb_write(8'h02);
            #1;
            i_ce = 1;
            
            // Wait for timer to reach zero
            repeat (3) @(posedge i_clk);
            #1;
            if (dut.r_running !== 0)
                $fatal(1, "FAIL [REQ_RUNNING_CONTROL]: Timer should stop after reaching zero without reload");
            if (dut.r_value !== 0)
                $fatal(1, "FAIL [REQ_RUNNING_CONTROL]: Timer value should be zero");
            i_ce = 0;
            test_count = test_count + 1;
        end
    endtask
    
    // Test 6: [REQ_RUNNING_CONTROL] reset_asserted
    task test_reset_asserted();
        begin
            $display("Test [REQ_RUNNING_CONTROL]: reset_asserted");
            i_rst = 1;
            @(negedge i_clk);
            #1;
            if (dut.r_running !== 0)
                $fatal(1, "FAIL [REQ_RUNNING_CONTROL]: Timer should stop on reset");
            if (dut.r_value !== 0)
                $fatal(1, "FAIL [REQ_RUNNING_CONTROL]: Timer value should be zero on reset");
            if (o_int !== 0)
                $fatal(1, "FAIL [REQ_RUNNING_CONTROL]: Interrupt should be cleared on reset");
            i_rst = 0;
            test_count = test_count + 1;
        end
    endtask
    
    // Test 7: [REQ_AUTO_RELOAD_CONFIG] reload_enabled_write
    task test_reload_enabled_write();
        begin
            $display("Test [REQ_AUTO_RELOAD_CONFIG]: reload_enabled_write");
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
            
            // Write with MSB=1 (auto-reload enabled) and non-zero value
            wb_write(8'h85);  // 0x85 = 1000_0101
            #1;
            if (dut.r_auto_reload !== 1)
                $fatal(1, "FAIL [REQ_AUTO_RELOAD_CONFIG]: Auto-reload should be enabled");
            if (dut.r_reload_value !== 8'h05)
                $fatal(1, "FAIL [REQ_AUTO_RELOAD_CONFIG]: Reload value should be 0x05");
            test_count = test_count + 1;
        end
    endtask
    
    // Test 8: [REQ_AUTO_RELOAD_CONFIG] reload_disabled_write
    task test_reload_disabled_write();
        begin
            $display("Test [REQ_AUTO_RELOAD_CONFIG]: reload_disabled_write");
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
            
            // Write with MSB=0 (auto-reload disabled)
            wb_write(8'h03);
            #1;
            if (dut.r_auto_reload !== 0)
                $fatal(1, "FAIL [REQ_AUTO_RELOAD_CONFIG]: Auto-reload should be disabled");
            if (dut.r_reload_value !== 0)
                $fatal(1, "FAIL [REQ_AUTO_RELOAD_CONFIG]: Reload value should be zero");
            test_count = test_count + 1;
        end
    endtask
    
    // Test 9: [REQ_TIMER_VALUE_LOAD] load_timer_value
    task test_load_timer_value();
        begin
            $display("Test [REQ_TIMER_VALUE_LOAD]: load_timer_value");
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
            
            wb_write(8'h2A);
            #1;
            if (dut.r_value !== 8'h2A)
                $fatal(1, "FAIL [REQ_TIMER_VALUE_LOAD]: Timer value not loaded correctly");
            test_count = test_count + 1;
        end
    endtask
    
    // Test 10: [REQ_TIMER_VALUE_LOAD] load_zero_value
    task test_load_zero_value();
        begin
            $display("Test [REQ_TIMER_VALUE_LOAD]: load_zero_value");
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
            
            wb_write(8'h00);
            #1;
            if (dut.r_value !== 8'h00)
                $fatal(1, "FAIL [REQ_TIMER_VALUE_LOAD]: Zero value not loaded correctly");
            test_count = test_count + 1;
        end
    endtask
    
    // Test 11: [REQ_TIMER_COUNTDOWN] countdown_active
    task test_countdown_active();
        begin
            $display("Test [REQ_TIMER_COUNTDOWN]: countdown_active");
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
            
            wb_write(8'h05);
            #1;
            i_ce = 1;
            @(posedge i_clk);
            #1;
            if (dut.r_value !== 8'h04)
                $fatal(1, "FAIL [REQ_TIMER_COUNTDOWN]: Timer should decrement when running and CE asserted");
            i_ce = 0;
            test_count = test_count + 1;
        end
    endtask
    
    // Test 12: [REQ_TIMER_COUNTDOWN] countdown_paused
    task test_countdown_paused();
        begin
            $display("Test [REQ_TIMER_COUNTDOWN]: countdown_paused");
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
            
            wb_write(8'h05);
            #1;
            i_ce = 0;
            @(posedge i_clk);
            #1;
            if (dut.r_value !== 8'h05)
                $fatal(1, "FAIL [REQ_TIMER_COUNTDOWN]: Timer should not decrement when CE deasserted");
            test_count = test_count + 1;
        end
    endtask
    
    // Test 13: [REQ_TIMER_COUNTDOWN] countdown_suspended_on_int
    task test_countdown_suspended_on_int();
        begin
            $display("Test [REQ_TIMER_COUNTDOWN]: countdown_suspended_on_int");
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
            
            // Write value 1 with auto-reload disabled
            wb_write(8'h01);
            #1;
            i_ce = 1;
            
            // Wait for interrupt
            wait_for_int(10);
            #1;
            if (o_int !== 1)
                $fatal(1, "FAIL [REQ_TIMER_COUNTDOWN]: Interrupt should be asserted");
            
            // Check timer doesn't decrement below zero
            @(posedge i_clk);
            #1;
            if (dut.r_value !== 0)
                $fatal(1, "FAIL [REQ_TIMER_COUNTDOWN]: Timer should stay at zero when interrupt pending");
            i_ce = 0;
            test_count = test_count + 1;
        end
    endtask
    
    // Test 14: [REQ_TIMER_RELOAD] reload_on_zero
    task test_reload_on_zero();
        begin
            $display("Test [REQ_TIMER_RELOAD]: reload_on_zero");
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
            
            // Write value 2 with auto-reload enabled
            wb_write(8'h82);  // 0x82 = 1000_0010
            #1;
            i_ce = 1;
            
            // Wait for timer to reach zero and reload
            repeat (4) @(posedge i_clk);
            #1;
            if (dut.r_value !== 8'h02)
                $fatal(1, "FAIL [REQ_TIMER_RELOAD]: Timer should reload to 0x02");
            if (dut.r_running !== 1)
                $fatal(1, "FAIL [REQ_TIMER_RELOAD]: Timer should continue running after reload");
            i_ce = 0;
            test_count = test_count + 1;
        end
    endtask
    
    // Test 15: [REQ_TIMER_RELOAD] no_reload_without_auto
    task test_no_reload_without_auto();
        begin
            $display("Test [REQ_TIMER_RELOAD]: no_reload_without_auto");
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
            
            // Write value 1 with auto-reload disabled
            wb_write(8'h01);
            #1;
            i_ce = 1;
            
            // Wait for timer to reach zero
            wait_for_int(10);
            #1;
            if (dut.r_value !== 0)
                $fatal(1, "FAIL [REQ_TIMER_RELOAD]: Timer should stay at zero without auto-reload");
            if (dut.r_running !== 0)
                $fatal(1, "FAIL [REQ_TIMER_RELOAD]: Timer should stop without auto-reload");
            i_ce = 0;
            test_count = test_count + 1;
        end
    endtask
    
    // Test 16: [REQ_INTERRUPT_GENERATION] interrupt_asserted
    task test_interrupt_asserted();
        begin
            $display("Test [REQ_INTERRUPT_GENERATION]: interrupt_asserted");
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
            
            wb_write(8'h01);
            #1;
            i_ce = 1;
            
            wait_for_int(10);
            #1;
            if (o_int !== 1)
                $fatal(1, "FAIL [REQ_INTERRUPT_GENERATION]: Interrupt should be asserted when timer reaches zero");
            i_ce = 0;
            test_count = test_count + 1;
        end
    endtask
    
    // Test 17: [REQ_INTERRUPT_GENERATION] interrupt_cleared_reset
    task test_interrupt_cleared_reset();
        begin
            $display("Test [REQ_INTERRUPT_GENERATION]: interrupt_cleared_reset");
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
            
            wb_write(8'h01);
            #1;
            i_ce = 1;
            
            wait_for_int(10);
            #1;
            if (o_int !== 1)
                $fatal(1, "FAIL [REQ_INTERRUPT_GENERATION]: Interrupt should be asserted");
            
            i_rst = 1;
            @(negedge i_clk);
            #1;
            if (o_int !== 0)
                $fatal(1, "FAIL [REQ_INTERRUPT_GENERATION]: Interrupt should be cleared on reset");
            i_rst = 0;
            i_ce = 0;
            test_count = test_count + 1;
        end
    endtask
    
    // Test 18: [REQ_INTERRUPT_GENERATION] interrupt_cleared_no_ce
    task test_interrupt_cleared_no_ce();
        begin
            $display("Test [REQ_INTERRUPT_GENERATION]: interrupt_cleared_no_ce");
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
            
            wb_write(8'h01);
            #1;
            i_ce = 1;
            
            wait_for_int(10);
            #1;
            if (o_int !== 1)
                $fatal(1, "FAIL [REQ_INTERRUPT_GENERATION]: Interrupt should be asserted");
            
            i_ce = 0;
            @(posedge i_clk);
            #1;
            if (o_int !== 0)
                $fatal(1, "FAIL [REQ_INTERRUPT_GENERATION]: Interrupt should be cleared when CE deasserted");
            test_count = test_count + 1;
        end
    endtask
    
    // Test 19: [REQ_WB_ACKNOWLEDGE] ack_cycle_strobe
    task test_ack_cycle_strobe();
        begin
            $display("Test [REQ_WB_ACKNOWLEDGE]: ack_cycle_strobe");
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
            
            // Write operation
            wb_write(8'h05);
            #1;
            if (o_wb_ack !== 1)
                $fatal(1, "FAIL [REQ_WB_ACKNOWLEDGE]: ACK should be asserted after write");
            
            // Read operation
            wb_read();
            #1;
            if (o_wb_ack !== 1)
                $fatal(1, "FAIL [REQ_WB_ACKNOWLEDGE]: ACK should be asserted after read");
            test_count = test_count + 1;
        end
    endtask
    
    // Test 20: [REQ_WB_ACKNOWLEDGE] no_ack_no_strobe
    task test_no_ack_no_strobe();
        begin
            $display("Test [REQ_WB_ACKNOWLEDGE]: no_ack_no_strobe");
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
            
            // No bus activity
            i_wb_cyc = 0;
            i_wb_stb = 0;
            @(posedge i_clk);
            #1;
            if (o_wb_ack !== 0)
                $fatal(1, "FAIL [REQ_WB_ACKNOWLEDGE]: ACK should not be asserted without strobe");
            test_count = test_count + 1;
        end
    endtask
    
    // Test 21: [REQ_WB_STALL] stall_deasserted
    task test_stall_deasserted();
        begin
            $display("Test [REQ_WB_STALL]: stall_deasserted");
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
            
            // Check stall is always deasserted
            if (o_wb_stall !== 0)
                $fatal(1, "FAIL [REQ_WB_STALL]: Stall should always be deasserted");
            
            // During write
            wb_write(8'h05);
            #1;
            if (o_wb_stall !== 0)
                $fatal(1, "FAIL [REQ_WB_STALL]: Stall should be deasserted during write");
            
            // During read
            wb_read();
            #1;
            if (o_wb_stall !== 0)
                $fatal(1, "FAIL [REQ_WB_STALL]: Stall should be deasserted during read");
            test_count = test_count + 1;
        end
    endtask
    
    // Test 22: [REQ_WB_READ_DATA] read_zero_timer
    task test_read_zero_timer();
        begin
            $display("Test [REQ_WB_READ_DATA]: read_zero_timer");
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
            
            // Write zero
            wb_write(8'h00);
            #1;
            wb_read();
            #1;
            if (o_wb_data !== 8'h00)
                $fatal(1, "FAIL [REQ_WB_READ_DATA]: Read data should be zero for zero timer");
            test_count = test_count + 1;
        end
    endtask
    
    // Test 23: [REQ_WB_READ_DATA] read_nonzero_timer
    task test_read_nonzero_timer();
        begin
            $display("Test [REQ_WB_READ_DATA]: read_nonzero_timer");
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
            
            // Write non-zero value
            wb_write(8'h2A);
            #1;
            wb_read();
            #1;
            if (o_wb_data !== 8'h2A)
                $fatal(1, "FAIL [REQ_WB_READ_DATA]: Read data should match timer value");
            test_count = test_count + 1;
        end
    endtask
    
    // Test 24: [REQ_WB_READ_DATA] read_auto_reload_enabled
    task test_read_auto_reload_enabled();
        begin
            $display("Test [REQ_WB_READ_DATA]: read_auto_reload_enabled");
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
            
            // Write with auto-reload enabled
            wb_write(8'h85);  // 0x85 = 1000_0101
            #1;
            wb_read();
            #1;
            if (o_wb_data[BW-1] !== 1)
                $fatal(1, "FAIL [REQ_WB_READ_DATA]: MSB should indicate auto-reload enabled");
            if (o_wb_data[BW-2:0] !== 8'h05)
                $fatal(1, "FAIL [REQ_WB_READ_DATA]: Lower bits should show timer value");
            test_count = test_count + 1;
        end
    endtask
    
    // Test 25: [REQ_WB_READ_DATA] read_auto_reload_disabled
    task test_read_auto_reload_disabled();
        begin
            $display("Test [REQ_WB_READ_DATA]: read_auto_reload_disabled");
            i_rst = 1;
            @(negedge i_clk);
            i_rst = 0;
            @(negedge i_clk);
            
            // Write with auto-reload disabled
            wb_write(8'h03);
            #1;
            wb_read();
            #1;
            if (o_wb_data[BW-1] !== 0)
                $fatal(1, "FAIL [REQ_WB_READ_DATA]: MSB should indicate auto-reload disabled");
            if (o_wb_data[BW-2:0] !== 8'h03)
                $fatal(1, "FAIL [REQ_WB_READ_DATA]: Lower bits should show timer value");
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        i_rst = 1;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        
        // Wait for reset
        @(negedge i_clk);
        #1;
        
        // Run all tests
        test_wb_write_asserted();
        test_wb_write_deasserted();
        test_start_with_nonzero();
        test_start_with_zero();
        test_stop_on_zero_no_reload();
        test_reset_asserted();
        test_reload_enabled_write();
        test_reload_disabled_write();
        test_load_timer_value();
        test_load_zero_value();
        test_countdown_active();
        test_countdown_paused();
        test_countdown_suspended_on_int();
        test_reload_on_zero();
        test_no_reload_without_auto();
        test_interrupt_asserted();
        test_interrupt_cleared_reset();
        test_interrupt_cleared_no_ce();
        test_ack_cycle_strobe();
        test_no_ack_no_strobe();
        test_stall_deasserted();
        test_read_zero_timer();
        test_read_nonzero_timer();
        test_read_auto_reload_enabled();
        test_read_auto_reload_disabled();
        
        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: Testbench timeout");
    end

endmodule
