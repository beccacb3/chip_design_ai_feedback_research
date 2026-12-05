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
    logic expected_running;
    logic expected_auto_reload;
    logic [BW-1:0] expected_reload_value;
    logic [BW-1:0] expected_timer_value;
    logic expected_int;

    // Update expected state on posedge to match DUT register updates
    always @(posedge i_clk or posedge i_rst) begin
        if (i_rst) begin
            expected_running <= 1'b0;
            expected_timer_value <= 0;
            expected_int <= 1'b0;
            expected_auto_reload <= 1'b0;
            expected_reload_value <= 0;
        end else begin
            // Countdown logic
            if (expected_running && i_ce && !expected_int) begin
                if (expected_timer_value > 0) begin
                    expected_timer_value <= expected_timer_value - 1;
                end
                if (expected_timer_value == 1) begin
                    expected_int <= 1'b1;
                    if (expected_auto_reload) begin
                        expected_timer_value <= expected_reload_value;
                        expected_int <= 1'b0;
                    end else begin
                        expected_running <= 1'b0;
                    end
                end
            end
            if (!i_ce) begin
                expected_int <= 1'b0;
            end
        end
    end

    // Helper tasks
    task automatic wb_write(input logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc <= 1'b1;
        i_wb_stb <= 1'b1;
        i_wb_we  <= 1'b1;
        i_wb_data <= data;
        @(negedge i_clk);
        if (o_wb_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] o_wb_ack not asserted during valid bus cycle");
        end
        i_wb_cyc <= 1'b0;
        i_wb_stb <= 1'b0;
        i_wb_we  <= 1'b0;
        @(negedge i_clk);
        if (o_wb_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] o_wb_ack not deasserted after bus cycle");
        end
    endtask

    task automatic wb_read(output logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc <= 1'b1;
        i_wb_stb <= 1'b1;
        i_wb_we  <= 1'b0;
        @(negedge i_clk);
        if (o_wb_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] o_wb_ack not asserted during valid read cycle");
        end
        data = o_wb_data;
        i_wb_cyc <= 1'b0;
        i_wb_stb <= 1'b0;
        @(negedge i_clk);
        if (o_wb_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] o_wb_ack not deasserted after read cycle");
        end
    endtask

    task automatic check_stall_deasserted;
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall is not always deasserted");
        end
    endtask

    task automatic check_int_asserted;
        if (o_int !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] o_int not asserted when expected");
        end
    endtask

    task automatic check_int_deasserted;
        if (o_int !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] o_int not deasserted when expected");
        end
    endtask

    task automatic check_timer_value(input logic [BW-1:0] expected);
        logic [BW-1:0] read_data;
        logic [BW-1:0] expected_lower;
        wb_read(read_data);
        expected_lower = expected;
        if (RELOADABLE) begin
            if (read_data[BW-2:0] !== expected_lower[BW-2:0]) begin
                $fatal(1, "FAIL: [REQ_WB_READ_DATA] Timer value mismatch. Expected: %0d, Got: %0d",
                       expected_lower[BW-2:0], read_data[BW-2:0]);
            end
        end else begin
            if (read_data !== expected_lower) begin
                $fatal(1, "FAIL: [REQ_WB_READ_DATA] Timer value mismatch. Expected: %0d, Got: %0d",
                       expected_lower, read_data);
            end
        end
    endtask

    task automatic check_auto_reload_bit(input logic expected);
        logic [BW-1:0] read_data;
        wb_read(read_data);
        if (read_data[BW-1] !== expected) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] Auto-reload bit mismatch. Expected: %b, Got: %b",
                   expected, read_data[BW-1]);
        end
    endtask

    task automatic update_expected_on_write(input logic [BW-1:0] data);
        // Update expected timer value
        expected_timer_value = data;
        // Update expected running state
        if (data != 0) begin
            expected_running = 1'b1;
        end else begin
            expected_running = 1'b0;
        end
        // Update expected auto-reload and reload value
        if (RELOADABLE) begin
            expected_auto_reload = data[BW-1];
            if (data[BW-1] && (data != 0)) begin
                expected_reload_value = data;
            end
        end else begin
            expected_auto_reload = 1'b0;
            expected_reload_value = 0;
        end
        // Clear expected interrupt on write
        expected_int = 1'b0;
    endtask

    task automatic run_clock_cycles(input int count);
        int i;
        for (i = 0; i < count; i++) begin
            @(negedge i_clk);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        i_clk = 0;
        i_rst = 1;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;

        // Apply reset and let it propagate
        repeat(5) @(negedge i_clk);
        i_rst = 0;
        repeat(3) @(negedge i_clk);

        // Test 1: Reset state verification
        $display("Test 1: Reset state verification");
        check_stall_deasserted;
        check_int_deasserted;
        check_timer_value(0);
        check_auto_reload_bit(0);

        // Test 2: [REQ_WB_WRITE_DETECTION] Write detection and [REQ_WB_ACKNOWLEDGE] Acknowledge
        $display("Test 2: Write detection and acknowledge");
        i_ce = 0;  // Keep CE low during writes and reads to freeze timer
        wb_write(32'h0000000A);
        update_expected_on_write(32'h0000000A);
        check_timer_value(32'h0000000A);
        check_auto_reload_bit(0);

        // Test 3: [REQ_RUNNING_CONTROL] Start with non-zero value
        $display("Test 3: Start with non-zero value");
        i_ce = 1;
        run_clock_cycles(5);
        i_ce = 0;
        check_timer_value(32'h00000005);

        // Test 4: [REQ_TIMER_COUNTDOWN] Countdown active
        $display("Test 4: Countdown active");
        // Write 0x0A (10), run 10 cycles to reach zero
        wb_write(32'h0000000A);
        update_expected_on_write(32'h0000000A);
        i_ce = 1;
        run_clock_cycles(10);
        i_ce = 0;
        check_timer_value(32'h00000000);
        check_int_asserted;

        // Test 5: [REQ_RUNNING_CONTROL] Stop on zero without reload
        $display("Test 5: Stop on zero without reload");
        i_ce = 1;
        run_clock_cycles(2);
        i_ce = 0;
        check_timer_value(32'h00000000);
        check_int_asserted;

        // Test 6: [REQ_INTERRUPT_GENERATION] Interrupt cleared by no CE
        $display("Test 6: Interrupt cleared by no CE");
        i_ce = 0;
        run_clock_cycles(2);
        check_int_deasserted;

        // Test 7: [REQ_AUTO_RELOAD_CONFIG] Reload enabled write
        $display("Test 7: Reload enabled write");
        wb_write(32'h8000000A);
        update_expected_on_write(32'h8000000A);
        check_auto_reload_bit(1);
        check_timer_value(32'h0000000A);

        // Test 8: [REQ_TIMER_RELOAD] Reload on zero
        $display("Test 8: Reload on zero");
        i_ce = 1;
        run_clock_cycles(10);
        i_ce = 0;
        check_timer_value(32'h0000000A);
        check_int_deasserted;

        // Test 9: [REQ_TIMER_VALUE_LOAD] Load timer value
        $display("Test 9: Load timer value");
        wb_write(32'h00000005);
        update_expected_on_write(32'h00000005);
        check_timer_value(32'h00000005);
        check_auto_reload_bit(0);

        // Test 10: [REQ_RUNNING_CONTROL] Start with zero value
        $display("Test 10: Start with zero value");
        wb_write(32'h00000000);
        update_expected_on_write(32'h00000000);
        check_timer_value(32'h00000000);
        i_ce = 1;
        run_clock_cycles(2);
        i_ce = 0;
        check_timer_value(32'h00000000);
        check_int_deasserted;

        // Test 11: [REQ_AUTO_RELOAD_CONFIG] Reload disabled write
        $display("Test 11: Reload disabled write");
        wb_write(32'h0000000A);
        update_expected_on_write(32'h0000000A);
        check_auto_reload_bit(0);
        check_timer_value(32'h0000000A);

        // Test 12: [REQ_TIMER_COUNTDOWN] Countdown paused by CE
        $display("Test 12: Countdown paused by CE");
        i_ce = 1;
        run_clock_cycles(3);
        i_ce = 0;
        run_clock_cycles(2);
        check_timer_value(32'h00000007);

        // Test 13: [REQ_TIMER_COUNTDOWN] Countdown suspended on interrupt
        $display("Test 13: Countdown suspended on interrupt");
        wb_write(32'h00000001);
        update_expected_on_write(32'h00000001);
        i_ce = 1;
        run_clock_cycles(1);
        i_ce = 0;
        check_int_asserted;
        i_ce = 1;
        run_clock_cycles(2);
        i_ce = 0;
        check_timer_value(32'h00000000);

        // Test 14: [REQ_INTERRUPT_GENERATION] Interrupt cleared by reset
        $display("Test 14: Interrupt cleared by reset");
        i_rst = 1;
        repeat(3) @(negedge i_clk);
        i_rst = 0;
        repeat(3) @(negedge i_clk);
        check_int_deasserted;
        check_timer_value(0);

        // Test 15: [REQ_WB_READ_DATA] Read zero timer
        $display("Test 15: Read zero timer");
        check_timer_value(0);

        // Test 16: [REQ_WB_READ_DATA] Read non-zero timer
        $display("Test 16: Read non-zero timer");
        wb_write(32'h0000000F);
        update_expected_on_write(32'h0000000F);
        check_timer_value(32'h0000000F);

        // Test 17: [REQ_WB_READ_DATA] Read auto-reload enabled
        $display("Test 17: Read auto-reload enabled");
        wb_write(32'h8000000F);
        update_expected_on_write(32'h8000000F);
        check_auto_reload_bit(1);

        // Test 18: [REQ_WB_READ_DATA] Read auto-reload disabled
        $display("Test 18: Read auto-reload disabled");
        wb_write(32'h0000000F);
        update_expected_on_write(32'h0000000F);
        check_auto_reload_bit(0);

        // Test 19: [REQ_WB_STALL] Stall always deasserted
        $display("Test 19: Stall always deasserted");
        check_stall_deasserted;
        wb_write(32'h0000000A);
        update_expected_on_write(32'h0000000A);
        check_stall_deasserted;
        begin
            logic [BW-1:0] dummy_read;
            wb_read(dummy_read);
        end
        check_stall_deasserted;

        // Test 20: [REQ_TIMER_RELOAD] No reload without auto-reload
        $display("Test 20: No reload without auto-reload");
        wb_write(32'h00000001);
        update_expected_on_write(32'h00000001);
        i_ce = 1;
        run_clock_cycles(1);
        i_ce = 0;
        check_int_asserted;
        i_ce = 1;
        run_clock_cycles(2);
        i_ce = 0;
        check_timer_value(32'h00000000);

        // Test 21: [REQ_RUNNING_CONTROL] Reset asserted
        $display("Test 21: Reset asserted");
        wb_write(32'h0000000A);
        update_expected_on_write(32'h0000000A);
        i_ce = 1;
        run_clock_cycles(3);
        i_rst = 1;
        repeat(3) @(negedge i_clk);
        i_rst = 0;
        repeat(3) @(negedge i_clk);
        check_timer_value(0);
        check_int_deasserted;

        // Test 22: [REQ_AUTO_RELOAD_CONFIG] Reload value capture
        $display("Test 22: Reload value capture");
        wb_write(32'h8000000A);
        update_expected_on_write(32'h8000000A);
        i_ce = 1;
        run_clock_cycles(10);
        i_ce = 0;
        check_timer_value(32'h0000000A);
        wb_write(32'h80000005);
        update_expected_on_write(32'h80000005);
        i_ce = 1;
        run_clock_cycles(5);
        i_ce = 0;
        check_timer_value(32'h00000005);

        // Test 23: [REQ_WB_WRITE_DETECTION] Write deasserted
        $display("Test 23: Write deasserted");
        @(negedge i_clk);
        i_wb_cyc <= 1'b1;
        i_wb_stb <= 1'b0;
        i_wb_we  <= 1'b1;
        i_wb_data <= 32'h0000000F;
        @(negedge i_clk);
        if (o_wb_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] o_wb_ack asserted without strobe");
        end
        i_wb_cyc <= 1'b0;
        i_wb_stb <= 1'b0;
        i_wb_we  <= 1'b0;

        // Test 24: [REQ_WB_ACKNOWLEDGE] No ack without strobe
        $display("Test 24: No ack without strobe");
        @(negedge i_clk);
        i_wb_cyc <= 1'b1;
        i_wb_stb <= 1'b0;
        i_wb_we  <= 1'b0;
        @(negedge i_clk);
        if (o_wb_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] o_wb_ack asserted without strobe during read");
        end
        i_wb_cyc <= 1'b0;
        i_wb_stb <= 1'b0;
        i_wb_we  <= 1'b0;

        // Test 25: [REQ_TIMER_VALUE_LOAD] Load zero value
        $display("Test 25: Load zero value");
        wb_write(32'h00000000);
        update_expected_on_write(32'h00000000);
        check_timer_value(32'h00000000);

        // Test 26: [REQ_INTERRUPT_GENERATION] Interrupt assertion with CE
        $display("Test 26: Interrupt assertion with CE");
        wb_write(32'h00000001);
        update_expected_on_write(32'h00000001);
        i_ce = 1;
        run_clock_cycles(1);
        i_ce = 0;
        check_int_asserted;

        // Test 27: [REQ_INTERRUPT_GENERATION] Interrupt cleared by no CE
        $display("Test 27: Interrupt cleared by no CE");
        i_ce = 0;
        run_clock_cycles(2);
        check_int_deasserted;

        // Test 28: [REQ_TIMER_RELOAD] Countdown with reload and interrupt
        $display("Test 28: Countdown with reload and interrupt");
        wb_write(32'h80000003);
        update_expected_on_write(32'h80000003);
        i_ce = 1;
        run_clock_cycles(3);
        i_ce = 0;
        check_int_deasserted;
        check_timer_value(32'h00000003);
        i_ce = 1;
        run_clock_cycles(3);
        i_ce = 0;
        check_timer_value(32'h00000003);

        // Test 29: [REQ_WB_READ_DATA] Read during countdown
        $display("Test 29: Read during countdown");
        wb_write(32'h0000000A);
        update_expected_on_write(32'h0000000A);
        i_ce = 1;
        run_clock_cycles(3);
        i_ce = 0;
        check_timer_value(32'h00000007);

        // Test 30: [REQ_WB_READ_DATA] Read after interrupt
        $display("Test 30: Read after interrupt");
        wb_write(32'h00000001);
        update_expected_on_write(32'h00000001);
        i_ce = 1;
        run_clock_cycles(1);
        i_ce = 0;
        check_int_asserted;
        check_timer_value(32'h00000000);

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Monitor for unexpected stall assertion
    always @(negedge i_clk) begin
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall asserted unexpectedly");
        end
    end

endmodule
