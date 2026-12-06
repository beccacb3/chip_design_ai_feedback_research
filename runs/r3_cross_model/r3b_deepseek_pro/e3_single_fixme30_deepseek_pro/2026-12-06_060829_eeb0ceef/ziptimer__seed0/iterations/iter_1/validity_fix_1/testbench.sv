`timescale 1ns/1ps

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
    logic [BW-1:0] expected_value;
    logic expected_running;
    logic expected_auto_reload;
    logic [BW-1:0] expected_reload_value;
    logic expected_int;

    // Helper tasks
    task automatic wb_write(input logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc <= 1'b1;
        i_wb_stb <= 1'b1;
        i_wb_we  <= 1'b1;
        i_wb_data <= data;
        @(negedge i_clk);
        // Sample ack on the posedge after the cycle with strobe asserted
        @(posedge i_clk);
        #1;
        if (o_wb_ack !== 1'b1)
            $fatal(1, "[REQ_WB_ACKNOWLEDGE] FAIL: o_wb_ack not asserted after valid write cycle");
        i_wb_cyc <= 1'b0;
        i_wb_stb <= 1'b0;
        i_wb_we  <= 1'b0;
        // Update expected state after write
        expected_value <= data[VW-1:0];
        if (data[VW-1:0] != '0)
            expected_running <= 1'b1;
        else
            expected_running <= 1'b0;
        if (RELOADABLE) begin
            expected_auto_reload <= data[BW-1];
            if (data[BW-1] && (data[VW-1:0] != '0))
                expected_reload_value <= data[VW-1:0];
        end else begin
            expected_auto_reload <= 1'b0;
            expected_reload_value <= '0;
        end
        expected_int <= 1'b0;
    endtask

    task automatic wb_read;
        @(negedge i_clk);
        i_wb_cyc <= 1'b1;
        i_wb_stb <= 1'b1;
        i_wb_we  <= 1'b0;
        @(negedge i_clk);
        // Sample ack on the posedge after the cycle with strobe asserted
        @(posedge i_clk);
        #1;
        if (o_wb_ack !== 1'b1)
            $fatal(1, "[REQ_WB_ACKNOWLEDGE] FAIL: o_wb_ack not asserted after valid read cycle");
        i_wb_cyc <= 1'b0;
        i_wb_stb <= 1'b0;
    endtask

    task automatic reset_pulse;
        @(negedge i_clk);
        i_rst <= 1'b1;
        @(negedge i_clk);
        i_rst <= 1'b0;
        expected_value <= '0;
        expected_running <= 1'b0;
        expected_auto_reload <= 1'b0;
        expected_reload_value <= '0;
        expected_int <= 1'b0;
    endtask

    task automatic check_no_ack;
        @(posedge i_clk);
        #1;
        if (o_wb_ack !== 1'b0)
            $fatal(1, "[REQ_WB_ACKNOWLEDGE] FAIL: o_wb_ack asserted without valid cycle");
    endtask

    task automatic check_stall;
        if (o_wb_stall !== 1'b0)
            $fatal(1, "[REQ_WB_STALL] FAIL: o_wb_stall is not deasserted");
    endtask

    task automatic check_read_data(input logic [BW-1:0] expected);
        @(posedge i_clk);
        #1;
        if (o_wb_data !== expected)
            $fatal(1, $sformatf("[REQ_WB_READ_DATA] FAIL: o_wb_data mismatch. Expected %h, got %h", expected, o_wb_data));
    endtask

    task automatic check_int(input logic expected);
        @(posedge i_clk);
        #1;
        if (o_int !== expected)
            $fatal(1, $sformatf("[REQ_INTERRUPT_GENERATION] FAIL: o_int mismatch. Expected %b, got %b", expected, o_int));
    endtask

    task automatic check_value_via_read(input logic [BW-1:0] expected);
        logic [BW-1:0] read_val;
        wb_read();
        @(posedge i_clk);
        #1;
        read_val = o_wb_data;
        if (read_val[VW-1:0] !== expected[VW-1:0])
            $fatal(1, $sformatf("[REQ_TIMER_VALUE_LOAD] FAIL: Timer value mismatch. Expected %h, got %h", expected[VW-1:0], read_val[VW-1:0]));
    endtask

    task automatic check_running_via_behavior(input logic expected);
        // Verify running state by checking if value changes after one clock with ce=1
        logic [BW-1:0] val_before;
        logic [BW-1:0] val_after;
        wb_read();
        @(posedge i_clk);
        #1;
        val_before = o_wb_data;
        @(posedge i_clk);
        #1;
        wb_read();
        @(posedge i_clk);
        #1;
        val_after = o_wb_data;
        if (expected) begin
            // If running and ce=1, value should have decremented (unless was 0)
            if (val_before[VW-1:0] != '0 && val_after[VW-1:0] != (val_before[VW-1:0] - 1'b1))
                $fatal(1, "[REQ_RUNNING_CONTROL] FAIL: Timer should be running but value did not decrement");
        end else begin
            // If not running, value should stay the same
            if (val_after[VW-1:0] !== val_before[VW-1:0])
                $fatal(1, "[REQ_RUNNING_CONTROL] FAIL: Timer should be stopped but value changed");
        end
    endtask

    task automatic check_auto_reload_via_read(input logic expected);
        logic [BW-1:0] read_val;
        wb_read();
        @(posedge i_clk);
        #1;
        read_val = o_wb_data;
        if (read_val[BW-1] !== expected)
            $fatal(1, $sformatf("[REQ_AUTO_RELOAD_CONFIG] FAIL: Auto-reload bit mismatch. Expected %b, got %b", expected, read_val[BW-1]));
    endtask

    task automatic wait_cycles(input int n);
        repeat (n) @(posedge i_clk);
    endtask

    // Initialization
    initial begin
        i_clk = 0;
        i_rst = 0;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = '0;
        expected_value = '0;
        expected_running = 1'b0;
        expected_auto_reload = 1'b0;
        expected_reload_value = '0;
        expected_int = 1'b0;

        // Apply reset
        reset_pulse();

        // =============================================
        // [REQ_WB_STALL] Check stall is always deasserted
        // =============================================
        check_stall();
        $display("[REQ_WB_STALL] PASS: o_wb_stall is deasserted");

        // =============================================
        // [REQ_WB_ACKNOWLEDGE] Check ack generation
        // =============================================
        // No ack without strobe
        @(negedge i_clk);
        i_wb_cyc <= 1'b1;
        i_wb_stb <= 1'b0;
        i_wb_we  <= 1'b0;
        check_no_ack();
        i_wb_cyc <= 1'b0;
        $display("[REQ_WB_ACKNOWLEDGE] PASS: No ack without strobe");

        // Ack with strobe (write) - tested inside wb_write
        wb_write(32'h0000_0005);
        $display("[REQ_WB_ACKNOWLEDGE] PASS: Ack on write");

        // Ack with strobe (read) - tested inside wb_read
        wb_read();
        $display("[REQ_WB_ACKNOWLEDGE] PASS: Ack on read");

        // =============================================
        // [REQ_WB_WRITE_DETECTION] Check write detection
        // =============================================
        // Write detection is internal, verified by observing state changes
        // Write with non-zero value starts timer
        i_ce <= 1'b1;
        wb_write(32'h0000_000A);
        check_running_via_behavior(1'b1);
        $display("[REQ_WB_WRITE_DETECTION] PASS: Write detected, timer started");

        // Write with zero value stops timer
        wb_write(32'h0000_0000);
        check_running_via_behavior(1'b0);
        $display("[REQ_WB_WRITE_DETECTION] PASS: Write with zero detected, timer stopped");

        // =============================================
        // [REQ_RUNNING_CONTROL] Running state control
        // =============================================
        // Start with non-zero
        i_ce <= 1'b1;
        wb_write(32'h0000_0003);
        check_running_via_behavior(1'b1);
        $display("[REQ_RUNNING_CONTROL] PASS: Start with non-zero");

        // Start with zero
        wb_write(32'h0000_0000);
        check_running_via_behavior(1'b0);
        $display("[REQ_RUNNING_CONTROL] PASS: Start with zero");

        // Stop on zero without reload
        wb_write(32'h0000_0001);
        i_ce <= 1'b1;
        wait_cycles(2); // countdown to 0, then one more to observe stopped
        check_running_via_behavior(1'b0);
        $display("[REQ_RUNNING_CONTROL] PASS: Stop on zero without reload");

        // Reset asserted
        wb_write(32'h0000_0005);
        reset_pulse();
        check_running_via_behavior(1'b0);
        $display("[REQ_RUNNING_CONTROL] PASS: Reset stops timer");

        // =============================================
        // [REQ_AUTO_RELOAD_CONFIG] Auto-reload configuration
        // =============================================
        // RELOADABLE is 1 in this testbench
        // Write with auto-reload bit set and non-zero value
        wb_write({1'b1, 31'h0000_000A});
        check_auto_reload_via_read(1'b1);
        $display("[REQ_AUTO_RELOAD_CONFIG] PASS: Auto-reload enabled");

        // Write with auto-reload bit clear
        wb_write({1'b0, 31'h0000_0005});
        check_auto_reload_via_read(1'b0);
        $display("[REQ_AUTO_RELOAD_CONFIG] PASS: Auto-reload disabled");

        // Write with auto-reload set but zero timer value (reload value not updated)
        // First set a known reload value
        wb_write({1'b1, 31'h0000_000A});
        // Now write with auto-reload set but zero value
        wb_write({1'b1, 31'h0000_0000});
        check_auto_reload_via_read(1'b1);
        // Verify reload value preserved by checking reload behavior
        i_ce <= 1'b1;
        // Write a non-zero value with auto-reload to start
        wb_write({1'b1, 31'h0000_0002});
        wait_cycles(2); // reaches 0, should reload to 0xA (previously set)
        check_value_via_read(32'h0000_000A);
        $display("[REQ_AUTO_RELOAD_CONFIG] PASS: Auto-reload flag updated, reload value preserved on zero write");

        // =============================================
        // [REQ_TIMER_VALUE_LOAD] Timer value loading
        // =============================================
        wb_write(32'h0000_00FF);
        check_value_via_read(32'h0000_00FF);
        $display("[REQ_TIMER_VALUE_LOAD] PASS: Timer value loaded");

        wb_write(32'h0000_0000);
        check_value_via_read(32'h0000_0000);
        $display("[REQ_TIMER_VALUE_LOAD] PASS: Zero value loaded");

        // =============================================
        // [REQ_TIMER_COUNTDOWN] Countdown operation
        // =============================================
        i_ce <= 1'b1;
        wb_write(32'h0000_0003);
        wait_cycles(1);
        check_value_via_read(32'h0000_0002);
        wait_cycles(1);
        check_value_via_read(32'h0000_0001);
        wait_cycles(1);
        check_value_via_read(32'h0000_0000);
        $display("[REQ_TIMER_COUNTDOWN] PASS: Countdown active");

        // Countdown paused (ce=0)
        wb_write(32'h0000_0005);
        i_ce <= 1'b0;
        wait_cycles(2);
        check_value_via_read(32'h0000_0005);
        $display("[REQ_TIMER_COUNTDOWN] PASS: Countdown paused");

        // Countdown suspended on interrupt (auto-reload disabled)
        i_ce <= 1'b1;
        wb_write(32'h0000_0001);
        wait_cycles(1); // reaches 0, int asserted
        check_int(1'b1);
        wait_cycles(2); // should stay at 0
        check_value_via_read(32'h0000_0000);
        $display("[REQ_TIMER_COUNTDOWN] PASS: Countdown suspended on interrupt");

        // =============================================
        // [REQ_TIMER_RELOAD] Reload on zero with auto-reload
        // =============================================
        i_ce <= 1'b1;
        wb_write({1'b1, 31'h0000_0003}); // auto-reload enabled, reload=3
        wait_cycles(1); // 2
        wait_cycles(1); // 1
        wait_cycles(1); // 0 -> reload to 3
        check_value_via_read(32'h0000_0003);
        $display("[REQ_TIMER_RELOAD] PASS: Reload on zero with auto-reload");

        // No reload without auto-reload
        wb_write({1'b0, 31'h0000_0002});
        wait_cycles(1); // 1
        wait_cycles(1); // 0
        check_value_via_read(32'h0000_0000);
        wait_cycles(2); // stays 0
        check_value_via_read(32'h0000_0000);
        $display("[REQ_TIMER_RELOAD] PASS: No reload without auto-reload");

        // =============================================
        // [REQ_INTERRUPT_GENERATION] Interrupt generation
        // =============================================
        // Interrupt asserted on zero with ce=1
        i_ce <= 1'b1;
        wb_write(32'h0000_0001);
        wait_cycles(1);
        check_int(1'b1);
        $display("[REQ_INTERRUPT_GENERATION] PASS: Interrupt asserted");

        // Interrupt cleared by reset
        reset_pulse();
        check_int(1'b0);
        $display("[REQ_INTERRUPT_GENERATION] PASS: Interrupt cleared by reset");

        // Interrupt cleared by ce=0
        wb_write(32'h0000_0001);
        i_ce <= 1'b1;
        wait_cycles(1); // int asserted
        check_int(1'b1);
        i_ce <= 1'b0;
        wait_cycles(1);
        check_int(1'b0);
        $display("[REQ_INTERRUPT_GENERATION] PASS: Interrupt cleared by ce=0");

        // Interrupt cleared by write (RTL behavior)
        wb_write(32'h0000_0001);
        i_ce <= 1'b1;
        wait_cycles(1); // int high
        check_int(1'b1);
        wb_write(32'h0000_0005); // write clears int
        check_int(1'b0);
        $display("[REQ_INTERRUPT_GENERATION] PASS: Interrupt cleared by write (RTL behavior)");

        // =============================================
        // [REQ_WB_READ_DATA] Read data format
        // =============================================
        // Read zero timer, auto-reload disabled
        wb_write({1'b0, 31'h0000_0000});
        wb_read();
        check_read_data({1'b0, 31'h0000_0000});
        $display("[REQ_WB_READ_DATA] PASS: Read zero timer, auto-reload disabled");

        // Read non-zero timer, auto-reload disabled
        wb_write({1'b0, 31'h0000_000A});
        wb_read();
        check_read_data({1'b0, 31'h0000_000A});
        $display("[REQ_WB_READ_DATA] PASS: Read non-zero timer, auto-reload disabled");

        // Read with auto-reload enabled
        wb_write({1'b1, 31'h0000_0007});
        wb_read();
        check_read_data({1'b1, 31'h0000_0007});
        $display("[REQ_WB_READ_DATA] PASS: Read with auto-reload enabled");

        // Read after countdown
        i_ce <= 1'b1;
        wb_write({1'b1, 31'h0000_0003});
        wait_cycles(2); // value = 1
        wb_read();
        check_read_data({1'b1, 31'h0000_0001});
        $display("[REQ_WB_READ_DATA] PASS: Read after countdown");

        // =============================================
        // Corner cases
        // =============================================
        // Write with all ones
        wb_write(32'hFFFF_FFFF);
        check_value_via_read(32'h7FFF_FFFF); // lower bits only
        check_auto_reload_via_read(1'b1);
        $display("PASS: All-ones write corner case");

        // Write with MSB set but zero value
        wb_write({1'b1, 31'h0000_0000});
        check_value_via_read(32'h0000_0000);
        check_auto_reload_via_read(1'b1);
        $display("PASS: MSB=1, value=0 corner case");

        // Continuous reload and interrupt generation
        i_ce <= 1'b1;
        wb_write({1'b1, 31'h0000_0002});
        wait_cycles(1); // 1
        wait_cycles(1); // 0 -> int, reload to 2
        check_int(1'b1);
        check_value_via_read(32'h0000_0002);
        wait_cycles(1); // 1
        wait_cycles(1); // 0 -> int, reload to 2
        check_int(1'b1);
        check_value_via_read(32'h0000_0002);
        $display("PASS: Continuous reload and interrupt");

        // Clock enable gating during countdown
        wb_write(32'h0000_0005);
        i_ce <= 1'b1;
        wait_cycles(1); // 4
        i_ce <= 1'b0;
        wait_cycles(2); // still 4
        check_value_via_read(32'h0000_0004);
        i_ce <= 1'b1;
        wait_cycles(1); // 3
        check_value_via_read(32'h0000_0003);
        $display("PASS: Clock enable gating");

        // =============================================
        // All tests passed
        // =============================================
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
