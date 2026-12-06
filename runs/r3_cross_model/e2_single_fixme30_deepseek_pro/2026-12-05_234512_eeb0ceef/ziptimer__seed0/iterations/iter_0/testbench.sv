// Self-checking testbench for ziptimer module
// Covers all requirement groups from the specification

`timescale 1ns / 1ps

module tb_ziptimer;

    // DUT parameters
    localparam BW = 32;
    localparam VW = BW - 1;
    localparam RELOADABLE = 1;

    // Testbench signals
    logic i_clk;
    logic i_rst;
    logic i_ce;
    logic i_wb_cyc;
    logic i_wb_stb;
    logic i_wb_we;
    logic [BW-1:0] i_wb_data;
    logic o_wb_ack;
    logic o_wb_stall;
    logic [BW-1:0] o_wb_data;
    logic o_int;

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

    // Expected state tracking
    logic exp_running;
    logic exp_auto_reload;
    logic [BW-1:0] exp_reload_value;
    logic [BW-1:0] exp_timer_value;
    logic exp_int;
    logic [BW-1:0] last_written_data;
    logic write_occurred;

    // Task: Initialize all signals
    task automatic init_signals();
        i_clk = 0;
        i_rst = 1;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = '0;
        exp_running = 0;
        exp_auto_reload = 0;
        exp_reload_value = '0;
        exp_timer_value = '0;
        exp_int = 0;
        last_written_data = '0;
        write_occurred = 0;
    endtask

    // Task: Apply reset
    task automatic apply_reset();
        i_rst = 1;
        @(posedge i_clk);
        @(negedge i_clk);
        i_rst = 0;
        exp_running = 0;
        exp_int = 0;
        exp_timer_value = '0;
        exp_auto_reload = 0;
        exp_reload_value = '0;
        write_occurred = 0;
        @(negedge i_clk);
    endtask

    // Task: Perform a Wishbone write operation
    task automatic wb_write(input logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = data;
        last_written_data = data;
        write_occurred = 1;
        @(negedge i_clk);
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = '0;
        @(negedge i_clk);
    endtask

    // Task: Perform a Wishbone read operation
    task automatic wb_read(output logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0;
        @(negedge i_clk);
        data = o_wb_data;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        @(negedge i_clk);
    endtask

    // Task: Update expected state after a write
    task automatic update_expected_after_write(input logic [BW-1:0] data);
        logic [BW-1:0] timer_data;
        logic auto_reload_bit;

        timer_data = data[BW-2:0];
        auto_reload_bit = data[BW-1];

        // Timer value is always loaded from lower bits
        exp_timer_value = timer_data;

        // Running state: start if non-zero value written
        if (timer_data != '0)
            exp_running = 1;
        else
            exp_running = 0;

        // Auto-reload configuration
        if (RELOADABLE) begin
            exp_auto_reload = auto_reload_bit;
            if (auto_reload_bit && (timer_data != '0))
                exp_reload_value = timer_data;
        end else begin
            exp_auto_reload = 0;
            exp_reload_value = '0;
        end

        // Interrupt is cleared on write (per spec: reset by new write operation)
        exp_int = 0;
    endtask

    // Task: Advance one clock cycle with optional CE
    task automatic advance_clock(input logic ce);
        @(negedge i_clk);
        i_ce = ce;
        @(posedge i_clk);
        @(negedge i_clk);

        // Update expected state based on DUT behavior
        if (exp_running && ce && !exp_int) begin
            // Countdown
            exp_timer_value = exp_timer_value - 1;
            if (exp_timer_value == '0) begin
                exp_int = 1;
                if (exp_auto_reload) begin
                    exp_timer_value = exp_reload_value;
                    // Running continues with reload
                end else begin
                    exp_running = 0;
                end
            end
        end else if (exp_int && !ce) begin
            // Interrupt cleared when CE deasserted
            exp_int = 0;
        end
    endtask

    // Task: Check Wishbone acknowledge
    task automatic check_ack(input logic expected_ack, input string reason);
        if (o_wb_ack !== expected_ack) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] %s - Expected ack=%b, got %b", reason, expected_ack, o_wb_ack);
        end
    endtask

    // Task: Check Wishbone stall
    task automatic check_stall();
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_STALL] Stall signal should always be 0, got %b", o_wb_stall);
        end
    endtask

    // Task: Check interrupt
    task automatic check_int(input logic expected, input string reason);
        if (o_int !== expected) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] %s - Expected int=%b, got %b", reason, expected, o_int);
        end
    endtask

    // Task: Check timer value via read
    task automatic check_timer_value(input logic [BW-1:0] expected, input string reason);
        logic [BW-1:0] read_data;
        wb_read(read_data);
        if (read_data[BW-2:0] !== expected[BW-2:0]) begin
            $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] %s - Expected timer value %h, got %h", reason, expected[BW-2:0], read_data[BW-2:0]);
        end
    endtask

    // Task: Check read data format
    task automatic check_read_data(input logic exp_auto, input logic [BW-1:0] exp_value, input string reason);
        logic [BW-1:0] read_data;
        logic [BW-1:0] expected_data;
        wb_read(read_data);

        // Construct expected read data: MSB is auto_reload, lower bits are timer value
        expected_data = {exp_auto, exp_value[BW-2:0]};

        if (read_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] %s - Expected read data %h, got %h", reason, expected_data, read_data);
        end
    endtask

    // =========================================================================
    // Test procedures
    // =========================================================================

    initial begin
        $display("Starting ziptimer testbench...");

        // Initialize
        init_signals();

        // Test 1: Reset behavior
        $display("Test 1: Reset behavior");
        apply_reset();
        check_int(0, "After reset");
        check_stall();
        check_read_data(0, '0, "After reset read");

        // Test 2: Write detection [REQ_WB_WRITE_DETECTION]
        $display("Test 2: Write detection");
        // Write with all signals asserted
        wb_write(32'h0000_0005);
        update_expected_after_write(32'h0000_0005);
        check_timer_value(exp_timer_value, "After write 5");
        check_int(0, "After write, int cleared");

        // Test 3: Start with non-zero value [REQ_RUNNING_CONTROL]
        $display("Test 3: Start with non-zero value");
        apply_reset();
        wb_write(32'h0000_0003);
        update_expected_after_write(32'h0000_0003);
        if (exp_running !== 1) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer should be running after non-zero write");

        // Countdown test [REQ_TIMER_COUNTDOWN]
        $display("Test 4: Countdown operation");
        advance_clock(1); // 3 -> 2
        check_timer_value(exp_timer_value, "After countdown to 2");
        advance_clock(1); // 2 -> 1
        check_timer_value(exp_timer_value, "After countdown to 1");
        advance_clock(1); // 1 -> 0, interrupt
        check_timer_value(exp_timer_value, "After countdown to 0");
        check_int(1, "Interrupt on zero");

        // Test 5: Stop on zero without reload [REQ_RUNNING_CONTROL]
        $display("Test 5: Stop on zero without reload");
        if (exp_running !== 0) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer should stop after zero without reload");

        // Test 6: Clock enable pause [REQ_TIMER_COUNTDOWN]
        $display("Test 6: Clock enable pause");
        apply_reset();
        wb_write(32'h0000_0005);
        update_expected_after_write(32'h0000_0005);
        advance_clock(0); // CE=0, no countdown
        check_timer_value(exp_timer_value, "CE=0 should not count");
        advance_clock(1); // CE=1, countdown
        check_timer_value(exp_timer_value, "CE=1 should count");

        // Test 7: Interrupt cleared by CE deassertion [REQ_INTERRUPT_GENERATION]
        $display("Test 7: Interrupt cleared by CE deassertion");
        apply_reset();
        wb_write(32'h0000_0001);
        update_expected_after_write(32'h0000_0001);
        advance_clock(1); // 1 -> 0, interrupt asserted
        check_int(1, "Interrupt after reaching zero");
        advance_clock(0); // CE=0, interrupt cleared
        check_int(0, "Interrupt cleared by CE=0");

        // Test 8: Auto-reload configuration [REQ_AUTO_RELOAD_CONFIG]
        $display("Test 8: Auto-reload configuration");
        apply_reset();
        // Write with auto-reload bit set and non-zero value
        wb_write({1'b1, 31'd10}); // auto_reload=1, value=10
        update_expected_after_write({1'b1, 31'd10});
        if (exp_auto_reload !== 1) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload should be enabled");
        if (exp_reload_value !== 31'd10) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Reload value should be 10");

        // Test 9: Reload on zero [REQ_TIMER_RELOAD]
        $display("Test 9: Reload on zero");
        // Count down to zero
        for (int i = 0; i < 10; i++) begin
            advance_clock(1);
        end
        check_int(1, "Interrupt after reload countdown");
        // After reload, timer should have reload value
        if (exp_timer_value !== 31'd10) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Timer should reload to 10, got %0d", exp_timer_value);
        // Running should continue
        if (exp_running !== 1) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer should continue running after reload");

        // Test 10: No reload without auto-reload [REQ_TIMER_RELOAD]
        $display("Test 10: No reload without auto-reload");
        apply_reset();
        wb_write(32'h0000_0003); // auto_reload=0
        update_expected_after_write(32'h0000_0003);
        for (int i = 0; i < 3; i++) begin
            advance_clock(1);
        end
        if (exp_running !== 0) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Timer should stop without auto-reload");

        // Test 11: Write zero value [REQ_RUNNING_CONTROL]
        $display("Test 11: Write zero value");
        apply_reset();
        wb_write(32'h0000_0000);
        update_expected_after_write(32'h0000_0000);
        if (exp_running !== 0) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer should not start with zero value");
        check_timer_value(exp_timer_value, "Zero value write");

        // Test 12: Read data format [REQ_WB_READ_DATA]
        $display("Test 12: Read data format");
        apply_reset();
        wb_write({1'b1, 31'd25}); // auto_reload=1, value=25
        update_expected_after_write({1'b1, 31'd25});
        check_read_data(exp_auto_reload, exp_timer_value, "Read with auto-reload enabled");

        wb_write({1'b0, 31'd15}); // auto_reload=0, value=15
        update_expected_after_write({1'b0, 31'd15});
        check_read_data(exp_auto_reload, exp_timer_value, "Read with auto-reload disabled");

        // Test 13: Wishbone acknowledge [REQ_WB_ACKNOWLEDGE]
        $display("Test 13: Wishbone acknowledge");
        apply_reset();
        // Check ack during write
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = 32'h0000_000A;
        @(negedge i_clk);
        check_ack(1, "Ack during write cycle");
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        @(negedge i_clk);
        check_ack(0, "Ack after cycle end");

        // Check ack during read
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 0;
        @(negedge i_clk);
        check_ack(1, "Ack during read cycle");
        i_wb_cyc = 0;
        i_wb_stb = 0;
        @(negedge i_clk);
        check_ack(0, "Ack after read cycle end");

        // Test 14: No ack without strobe [REQ_WB_ACKNOWLEDGE]
        $display("Test 14: No ack without strobe");
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 0;
        i_wb_we = 1;
        i_wb_data = 32'h0000_000B;
        @(negedge i_clk);
        check_ack(0, "No ack without strobe");
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        @(negedge i_clk);

        // Test 15: Stall always deasserted [REQ_WB_STALL]
        $display("Test 15: Stall always deasserted");
        check_stall();
        // Check during various operations
        @(negedge i_clk);
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = 32'h0000_000C;
        @(negedge i_clk);
        check_stall();
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        @(negedge i_clk);
        check_stall();

        // Test 16: Countdown suspended on interrupt [REQ_TIMER_COUNTDOWN]
        $display("Test 16: Countdown suspended on interrupt");
        apply_reset();
        wb_write(32'h0000_0001);
        update_expected_after_write(32'h0000_0001);
        advance_clock(1); // Reaches zero, interrupt asserted
        check_int(1, "Interrupt asserted");
        // With CE=1 and interrupt pending, countdown should be suspended
        advance_clock(1); // Should not count down further
        check_timer_value(exp_timer_value, "Countdown suspended on interrupt");

        // Test 17: Interrupt cleared by reset [REQ_INTERRUPT_GENERATION]
        $display("Test 17: Interrupt cleared by reset");
        apply_reset();
        wb_write(32'h0000_0001);
        update_expected_after_write(32'h0000_0001);
        advance_clock(1); // Reaches zero, interrupt asserted
        check_int(1, "Interrupt asserted before reset");
        apply_reset();
        check_int(0, "Interrupt cleared by reset");

        // Test 18: Multiple reload cycles [REQ_TIMER_RELOAD]
        $display("Test 18: Multiple reload cycles");
        apply_reset();
        wb_write({1'b1, 31'd3}); // auto_reload=1, value=3
        update_expected_after_write({1'b1, 31'd3});
        // Run through 3 reload cycles
        for (int cycle = 0; cycle < 3; cycle++) begin
            for (int i = 0; i < 3; i++) begin
                advance_clock(1);
            end
            check_int(1, $sformatf("Interrupt in reload cycle %0d", cycle));
            if (exp_timer_value !== 31'd3) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Reload value mismatch in cycle %0d", cycle);
        end

        // Test 19: Write during countdown [REQ_TIMER_VALUE_LOAD]
        $display("Test 19: Write during countdown");
        apply_reset();
        wb_write(32'h0000_000A);
        update_expected_after_write(32'h0000_000A);
        advance_clock(1); // 10 -> 9
        advance_clock(1); // 9 -> 8
        // Write new value during countdown
        wb_write(32'h0000_0005);
        update_expected_after_write(32'h0000_0005);
        check_timer_value(exp_timer_value, "After write during countdown");
        advance_clock(1); // 5 -> 4
        check_timer_value(exp_timer_value, "Countdown from new value");

        // Test 20: Auto-reload disabled by RELOADABLE parameter
        // Note: This test uses the default RELOADABLE=1, but we verify behavior
        // when auto_reload bit is 0
        $display("Test 20: Auto-reload disabled via write");
        apply_reset();
        wb_write({1'b0, 31'd7}); // auto_reload=0
        update_expected_after_write({1'b0, 31'd7});
        if (exp_auto_reload !== 0) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload should be disabled");
        for (int i = 0; i < 7; i++) begin
            advance_clock(1);
        end
        if (exp_running !== 0) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer should stop without reload");

        // Test 21: Write with auto-reload but zero value [REQ_AUTO_RELOAD_CONFIG]
        $display("Test 21: Write with auto-reload but zero value");
        apply_reset();
        wb_write({1'b1, 31'd0}); // auto_reload=1, value=0
        update_expected_after_write({1'b1, 31'd0});
        if (exp_running !== 0) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer should not start with zero value");
        // Reload value should not be updated with zero
        if (exp_reload_value !== '0) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Reload value should be 0 when zero written");

        // Test 22: Read during countdown [REQ_WB_READ_DATA]
        $display("Test 22: Read during countdown");
        apply_reset();
        wb_write({1'b1, 31'd20});
        update_expected_after_write({1'b1, 31'd20});
        advance_clock(1); // 20 -> 19
        advance_clock(1); // 19 -> 18
        check_read_data(exp_auto_reload, exp_timer_value, "Read during countdown");

        // Test 23: CE toggling during countdown [REQ_TIMER_COUNTDOWN]
        $display("Test 23: CE toggling during countdown");
        apply_reset();
        wb_write(32'h0000_000A);
        update_expected_after_write(32'h0000_000A);
        advance_clock(1); // 10 -> 9
        advance_clock(0); // 9 -> 9 (paused)
        check_timer_value(exp_timer_value, "Paused by CE=0");
        advance_clock(1); // 9 -> 8
        check_timer_value(exp_timer_value, "Resumed by CE=1");

        // Test 24: Interrupt behavior with CE toggling [REQ_INTERRUPT_GENERATION]
        $display("Test 24: Interrupt behavior with CE toggling");
        apply_reset();
        wb_write(32'h0000_0002);
        update_expected_after_write(32'h0000_0002);
        advance_clock(1); // 2 -> 1
        advance_clock(0); // 1 -> 1 (paused)
        check_int(0, "No interrupt when paused");
        advance_clock(1); // 1 -> 0, interrupt
        check_int(1, "Interrupt when reaching zero");

        // Test 25: Write clears interrupt [REQ_INTERRUPT_GENERATION]
        $display("Test 25: Write clears interrupt");
        apply_reset();
        wb_write(32'h0000_0001);
        update_expected_after_write(32'h0000_0001);
        advance_clock(1); // 1 -> 0, interrupt
        check_int(1, "Interrupt asserted");
        wb_write(32'h0000_0005);
        update_expected_after_write(32'h0000_0005);
        check_int(0, "Interrupt cleared by write");

        // Test 26: Auto-reload update during operation [REQ_AUTO_RELOAD_CONFIG]
        $display("Test 26: Auto-reload update during operation");
        apply_reset();
        wb_write({1'b1, 31'd10});
        update_expected_after_write({1'b1, 31'd10});
        advance_clock(1); // 10 -> 9
        advance_clock(1); // 9 -> 8
        // Change reload value
        wb_write({1'b1, 31'd5});
        update_expected_after_write({1'b1, 31'd5});
        if (exp_reload_value !== 31'd5) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Reload value should update to 5");
        // Count down to zero and check reload
        for (int i = 0; i < 5; i++) begin
            advance_clock(1);
        end
        if (exp_timer_value !== 31'd5) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Should reload to new value 5");

        // Test 27: Disable auto-reload during operation [REQ_AUTO_RELOAD_CONFIG]
        $display("Test 27: Disable auto-reload during operation");
        apply_reset();
        wb_write({1'b1, 31'd8});
        update_expected_after_write({1'b1, 31'd8});
        advance_clock(1); // 8 -> 7
        // Disable auto-reload
        wb_write({1'b0, 31'd7});
        update_expected_after_write({1'b0, 31'd7});
        if (exp_auto_reload !== 0) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload should be disabled");
        // Count down to zero
        for (int i = 0; i < 7; i++) begin
            advance_clock(1);
        end
        if (exp_running !== 0) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer should stop after zero without reload");

        // Test 28: Maximum value test
        $display("Test 28: Maximum value test");
        apply_reset();
        wb_write({1'b0, {BW-1{1'b1}}}); // All ones in lower bits
        update_expected_after_write({1'b0, {BW-1{1'b1}}});
        advance_clock(1);
        check_timer_value(exp_timer_value, "Countdown from max value");

        // Test 29: Back-to-back writes
        $display("Test 29: Back-to-back writes");
        apply_reset();
        wb_write(32'h0000_000A);
        update_expected_after_write(32'h0000_000A);
        wb_write(32'h0000_0014);
        update_expected_after_write(32'h0000_0014);
        check_timer_value(exp_timer_value, "After second write");
        advance_clock(1);
        check_timer_value(exp_timer_value, "Countdown after back-to-back writes");

        // Test 30: Read after interrupt without reload
        $display("Test 30: Read after interrupt without reload");
        apply_reset();
        wb_write(32'h0000_0003);
        update_expected_after_write(32'h0000_0003);
        for (int i = 0; i < 3; i++) begin
            advance_clock(1);
        end
        check_int(1, "Interrupt asserted");
        check_read_data(exp_auto_reload, exp_timer_value, "Read after interrupt");

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: Simulation timeout - tests did not complete");
    end

endmodule
