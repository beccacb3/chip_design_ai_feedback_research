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

    task automatic check_ack;
        @(posedge i_clk);
        #1; // small delay to avoid race
        if (o_wb_ack !== 1'b1)
            $fatal(1, "[REQ_WB_ACKNOWLEDGE] FAIL: o_wb_ack not asserted after valid cycle");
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

    task automatic check_value(input logic [BW-1:0] expected);
        @(posedge i_clk);
        #1;
        if (dut.r_value !== expected)
            $fatal(1, $sformatf("[REQ_TIMER_VALUE_LOAD] FAIL: r_value mismatch. Expected %h, got %h", expected, dut.r_value));
    endtask

    task automatic check_running(input logic expected);
        @(posedge i_clk);
        #1;
        if (dut.r_running !== expected)
            $fatal(1, $sformatf("[REQ_RUNNING_CONTROL] FAIL: r_running mismatch. Expected %b, got %b", expected, dut.r_running));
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

        // Ack with strobe (write)
        wb_write(32'h0000_0005);
        check_ack();
        $display("[REQ_WB_ACKNOWLEDGE] PASS: Ack on write");

        // Ack with strobe (read)
        wb_read();
        check_ack();
        $display("[REQ_WB_ACKNOWLEDGE] PASS: Ack on read");

        // =============================================
        // [REQ_WB_WRITE_DETECTION] Check write detection
        // =============================================
        // Write detection is internal, verified by observing state changes
        // Write with non-zero value starts timer
        wb_write(32'h0000_000A);
        check_running(1'b1);
        $display("[REQ_WB_WRITE_DETECTION] PASS: Write detected, timer started");

        // Write with zero value stops timer
        wb_write(32'h0000_0000);
        check_running(1'b0);
        $display("[REQ_WB_WRITE_DETECTION] PASS: Write with zero detected, timer stopped");

        // =============================================
        // [REQ_RUNNING_CONTROL] Running state control
        // =============================================
        // Start with non-zero
        wb_write(32'h0000_0003);
        check_running(1'b1);
        $display("[REQ_RUNNING_CONTROL] PASS: Start with non-zero");

        // Start with zero
        wb_write(32'h0000_0000);
        check_running(1'b0);
        $display("[REQ_RUNNING_CONTROL] PASS: Start with zero");

        // Stop on zero without reload
        wb_write(32'h0000_0001);
        i_ce <= 1'b1;
        wait_cycles(1); // countdown to 0
        check_running(1'b0);
        $display("[REQ_RUNNING_CONTROL] PASS: Stop on zero without reload");

        // Reset asserted
        wb_write(32'h0000_0005);
        reset_pulse();
        check_running(1'b0);
        $display("[REQ_RUNNING_CONTROL] PASS: Reset stops timer");

        // =============================================
        // [REQ_AUTO_RELOAD_CONFIG] Auto-reload configuration
        // =============================================
        // RELOADABLE is 1 in this testbench
        // Write with auto-reload bit set and non-zero value
        wb_write({1'b1, 31'h0000_000A});
        if (dut.r_auto_reload !== 1'b1)
            $fatal(1, "[REQ_AUTO_RELOAD_CONFIG] FAIL: Auto-reload not enabled");
        if (dut.r_reload_value !== 31'h0000_000A)
            $fatal(1, "[REQ_AUTO_RELOAD_CONFIG] FAIL: Reload value not captured");
        $display("[REQ_AUTO_RELOAD_CONFIG] PASS: Auto-reload enabled with reload value");

        // Write with auto-reload bit clear
        wb_write({1'b0, 31'h0000_0005});
        if (dut.r_auto_reload !== 1'b0)
            $fatal(1, "[REQ_AUTO_RELOAD_CONFIG] FAIL: Auto-reload not disabled");
        $display("[REQ_AUTO_RELOAD_CONFIG] PASS: Auto-reload disabled");

        // Write with auto-reload set but zero timer value (reload value not updated)
        wb_write({1'b1, 31'h0000_0000});
        if (dut.r_auto_reload !== 1'b1)
            $fatal(1, "[REQ_AUTO_RELOAD_CONFIG] FAIL: Auto-reload flag not updated on zero write");
        if (dut.r_reload_value !== 31'h0000_000A)
            $fatal(1, "[REQ_AUTO_RELOAD_CONFIG] FAIL: Reload value changed on zero write");
        $display("[REQ_AUTO_RELOAD_CONFIG] PASS: Auto-reload flag updated, reload value preserved on zero write");

        // =============================================
        // [REQ_TIMER_VALUE_LOAD] Timer value loading
        // =============================================
        wb_write(32'h0000_00FF);
        check_value(32'h0000_00FF);
        $display("[REQ_TIMER_VALUE_LOAD] PASS: Timer value loaded");

        wb_write(32'h0000_0000);
        check_value(32'h0000_0000);
        $display("[REQ_TIMER_VALUE_LOAD] PASS: Zero value loaded");

        // =============================================
        // [REQ_TIMER_COUNTDOWN] Countdown operation
        // =============================================
        i_ce <= 1'b1;
        wb_write(32'h0000_0003);
        wait_cycles(1);
        check_value(32'h0000_0002);
        wait_cycles(1);
        check_value(32'h0000_0001);
        wait_cycles(1);
        check_value(32'h0000_0000);
        $display("[REQ_TIMER_COUNTDOWN] PASS: Countdown active");

        // Countdown paused (ce=0)
        wb_write(32'h0000_0005);
        i_ce <= 1'b0;
        wait_cycles(2);
        check_value(32'h0000_0005);
        $display("[REQ_TIMER_COUNTDOWN] PASS: Countdown paused");

        // Countdown suspended on interrupt (auto-reload disabled)
        i_ce <= 1'b1;
        wb_write(32'h0000_0001);
        wait_cycles(1); // reaches 0, int asserted
        check_int(1'b1);
        wait_cycles(2); // should stay at 0
        check_value(32'h0000_0000);
        $display("[REQ_TIMER_COUNTDOWN] PASS: Countdown suspended on interrupt");

        // =============================================
        // [REQ_TIMER_RELOAD] Reload on zero with auto-reload
        // =============================================
        i_ce <= 1'b1;
        wb_write({1'b1, 31'h0000_0003}); // auto-reload enabled, reload=3
        wait_cycles(1); // 2
        wait_cycles(1); // 1
        wait_cycles(1); // 0 -> reload to 3
        check_value(32'h0000_0003);
        $display("[REQ_TIMER_RELOAD] PASS: Reload on zero with auto-reload");

        // No reload without auto-reload
        wb_write({1'b0, 31'h0000_0002});
        wait_cycles(1); // 1
        wait_cycles(1); // 0
        check_value(32'h0000_0000);
        wait_cycles(2); // stays 0
        check_value(32'h0000_0000);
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

        // Interrupt not cleared by write (spec says RTL does not directly clear on every write)
        // Actually, the RTL clears o_int on write: o_int <= 1'b0 in write block.
        // Let's verify: write while int is high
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
        check_value(32'h7FFF_FFFF); // lower bits only
        if (dut.r_auto_reload !== 1'b1)
            $fatal(1, "FAIL: Auto-reload not set with all-ones write");
        $display("PASS: All-ones write corner case");

        // Write with MSB set but zero value
        wb_write({1'b1, 31'h0000_0000});
        check_value(32'h0000_0000);
        if (dut.r_auto_reload !== 1'b1)
            $fatal(1, "FAIL: Auto-reload not set with MSB=1, value=0");
        $display("PASS: MSB=1, value=0 corner case");

        // Continuous reload and interrupt generation
        i_ce <= 1'b1;
        wb_write({1'b1, 31'h0000_0002});
        wait_cycles(1); // 1
        wait_cycles(1); // 0 -> int, reload to 2
        check_int(1'b1);
        check_value(32'h0000_0002);
        wait_cycles(1); // 1
        wait_cycles(1); // 0 -> int, reload to 2
        check_int(1'b1);
        check_value(32'h0000_0002);
        $display("PASS: Continuous reload and interrupt");

        // Clock enable gating during countdown
        wb_write(32'h0000_0005);
        i_ce <= 1'b1;
        wait_cycles(1); // 4
        i_ce <= 1'b0;
        wait_cycles(2); // still 4
        check_value(32'h0000_0004);
        i_ce <= 1'b1;
        wait_cycles(1); // 3
        check_value(32'h0000_0003);
        $display("PASS: Clock enable gating");

        // =============================================
        // All tests passed
        // =============================================
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
