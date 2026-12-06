module tb_REQ_TIMER_RELOAD;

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

    // Task: Perform a Wishbone write operation
    task wb_write(input logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b1;
        i_wb_data = data;
        @(negedge i_clk);
        // Wait for ack
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: Perform a Wishbone read operation
    task wb_read(output logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        // Wait for ack
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        data = o_wb_data;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: Apply reset
    task apply_reset();
        i_rst = 1'b1;
        @(negedge i_clk);
        @(negedge i_clk);
        i_rst = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: Wait for N clock cycles with clock enable
    task wait_cycles(input int N);
        i_ce = 1'b1;
        repeat (N) @(negedge i_clk);
        i_ce = 1'b0;
    endtask

    // Task: Wait for N clock cycles without clock enable
    task wait_cycles_no_ce(input int N);
        i_ce = 1'b0;
        repeat (N) @(negedge i_clk);
    endtask

    // Task: Check interrupt status
    task check_int(input logic expected, input string reason);
        if (o_int !== expected) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Interrupt mismatch: expected %b, got %b. Reason: %s",
                   expected, o_int, reason);
        end
    endtask

    // Task: Check timer value via readback
    task check_timer_value(input logic [BW-1:0] expected, input string reason);
        logic [BW-1:0] read_val;
        wb_read(read_val);
        if (read_val !== expected) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Timer value mismatch: expected %0d, got %0d. Reason: %s",
                   expected, read_val, reason);
        end
    endtask

    // Task: Check that o_wb_stall is always 0
    task check_stall();
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] o_wb_stall should always be 0, got %b", o_wb_stall);
        end
    endtask

    // Initialization
    initial begin
        i_clk = 1'b0;
        i_rst = 1'b0;
        i_ce = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we = 1'b0;
        i_wb_data = '0;

        // Apply reset
        apply_reset();

        // Check initial state after reset
        check_int(1'b0, "After reset, interrupt should be deasserted");
        check_stall();

        // =============================================
        // Test 1: reload_on_zero
        // Description: Reloads the timer value from the stored reload value when the timer is running,
        // auto-reload is enabled, and an interrupt is pending.
        // =============================================
        $display("Running Test 1: reload_on_zero");

        // Configure timer: set reload value to 5, enable auto-reload, start timer
        // MSB of data = 1 enables auto-reload (when RELOADABLE=1)
        // Lower bits set the reload value and initial timer value
        wb_write({1'b1, 31'd5}); // auto_reload=1, value=5

        // Verify timer value is 5
        check_timer_value(32'd5, "After write, timer should be 5");

        // Let timer count down to 0 (5 cycles with CE)
        wait_cycles(5);

        // After 5 cycles, timer should reach 0 and generate interrupt
        check_int(1'b1, "After counting down from 5, interrupt should be asserted");

        // Timer should have reloaded to 5 automatically
        check_timer_value(32'd5, "After reload, timer should be back to 5");

        // Interrupt should be cleared on next clock edge (spec says: reset by new write or if i_ce deasserted)
        // But with auto-reload and CE still high, interrupt should be cleared after one cycle
        // Let's check after one more cycle
        @(negedge i_clk);
        check_int(1'b0, "After reload, interrupt should be cleared on next cycle");

        // Verify timer continues counting down
        wait_cycles(1);
        check_timer_value(32'd4, "After one more cycle, timer should be 4");

        // Let it count down to 0 again
        wait_cycles(4);
        check_int(1'b1, "After second countdown, interrupt should be asserted again");
        check_timer_value(32'd5, "After second reload, timer should be back to 5");

        // Clear interrupt by deasserting CE
        i_ce = 1'b0;
        @(negedge i_clk);
        check_int(1'b0, "After deasserting CE, interrupt should be cleared");

        $display("Test 1 PASSED");

        // =============================================
        // Test 2: no_reload_without_auto
        // Description: Timer should NOT reload when auto-reload is disabled,
        // even if interrupt is pending.
        // =============================================
        $display("Running Test 2: no_reload_without_auto");

        // Apply reset to start fresh
        apply_reset();
        check_int(1'b0, "After reset, interrupt should be deasserted");

        // Configure timer: set value to 3, disable auto-reload, start timer
        wb_write({1'b0, 31'd3}); // auto_reload=0, value=3

        check_timer_value(32'd3, "After write, timer should be 3");

        // Count down to 0
        wait_cycles(3);

        // Interrupt should be asserted
        check_int(1'b1, "After counting down from 3, interrupt should be asserted");

        // Timer should stay at 0, not reload
        check_timer_value(32'd0, "Without auto-reload, timer should stay at 0");

        // Interrupt should remain asserted while CE is high and no new write
        @(negedge i_clk);
        check_int(1'b1, "Interrupt should remain asserted without auto-reload");

        // Clear interrupt by deasserting CE
        i_ce = 1'b0;
        @(negedge i_clk);
        check_int(1'b0, "After deasserting CE, interrupt should be cleared");

        // Timer should still be 0
        check_timer_value(32'd0, "Timer should remain at 0 after interrupt cleared");

        $display("Test 2 PASSED");

        // =============================================
        // Additional corner case: reload with value 1
        // =============================================
        $display("Running Test 3: reload with minimum value (1)");

        apply_reset();
        wb_write({1'b1, 31'd1}); // auto_reload=1, value=1

        // One cycle should trigger interrupt and reload
        wait_cycles(1);
        check_int(1'b1, "After 1 cycle, interrupt should be asserted");
        check_timer_value(32'd1, "After reload, timer should be back to 1");

        // Next cycle should clear interrupt
        @(negedge i_clk);
        check_int(1'b0, "Interrupt should be cleared after reload");

        $display("Test 3 PASSED");

        // =============================================
        // Additional corner case: reload with maximum value
        // =============================================
        $display("Running Test 4: reload with maximum value");

        apply_reset();
        // Set auto-reload with max value (all lower bits 1)
        wb_write({1'b1, {31{1'b1}}}); // auto_reload=1, value=0x7FFFFFFF

        logic [BW-1:0] max_val;
        max_val = {1'b1, {31{1'b1}}}; // 0xFFFFFFFF but MSB is auto_reload flag
        // Actually the value written is the full 32 bits, MSB is auto_reload flag
        // So the reload value is {31{1'b1}} = 0x7FFFFFFF
        // Let's read back to confirm
        check_timer_value({1'b1, {31{1'b1}}}, "Timer should be set to written value");

        // Count down a few cycles
        wait_cycles(3);
        check_timer_value({1'b1, {31{1'b1}}} - 32'd3, "Timer should have decremented by 3");

        $display("Test 4 PASSED");

        // =============================================
        // Additional corner case: write during countdown changes reload value
        // =============================================
        $display("Running Test 5: write during countdown updates reload value");

        apply_reset();
        wb_write({1'b1, 31'd10}); // auto_reload=1, value=10

        // Count down 3 cycles
        wait_cycles(3);
        check_timer_value(32'd7, "Timer should be 7 after 3 cycles");

        // Write new reload value while timer is running
        wb_write({1'b1, 31'd20}); // auto_reload=1, value=20

        // Timer should now be 20
        check_timer_value(32'd20, "After new write, timer should be 20");

        // Count down to 0 (20 cycles)
        wait_cycles(20);
        check_int(1'b1, "Interrupt should be asserted after 20 cycles");
        check_timer_value(32'd20, "After reload, timer should be back to 20");

        $display("Test 5 PASSED");

        // =============================================
        // Additional corner case: disable auto-reload while running
        // =============================================
        $display("Running Test 6: disable auto-reload while running");

        apply_reset();
        wb_write({1'b1, 31'd5}); // auto_reload=1, value=5

        // Count down 2 cycles
        wait_cycles(2);
        check_timer_value(32'd3, "Timer should be 3 after 2 cycles");

        // Disable auto-reload
        wb_write({1'b0, 31'd3}); // auto_reload=0, value=3 (keep current value)

        // Count down remaining 3 cycles
        wait_cycles(3);
        check_int(1'b1, "Interrupt should be asserted after reaching 0");
        check_timer_value(32'd0, "Timer should be 0, no reload since auto-reload disabled");

        $display("Test 6 PASSED");

        // =============================================
        // Additional corner case: CE deasserted during countdown
        // =============================================
        $display("Running Test 7: CE deasserted pauses countdown");

        apply_reset();
        wb_write({1'b1, 31'd5}); // auto_reload=1, value=5

        // Count 2 cycles with CE
        wait_cycles(2);
        check_timer_value(32'd3, "Timer should be 3 after 2 cycles");

        // Deassert CE for 2 cycles
        wait_cycles_no_ce(2);
        check_timer_value(32'd3, "Timer should still be 3 after CE deasserted");

        // Reassert CE and count remaining 3 cycles
        wait_cycles(3);
        check_int(1'b1, "Interrupt should be asserted after total 5 cycles with CE");
        check_timer_value(32'd5, "Timer should reload to 5");

        $display("Test 7 PASSED");

        // =============================================
        // Additional corner case: write clears interrupt
        // =============================================
        $display("Running Test 8: write clears pending interrupt");

        apply_reset();
        wb_write({1'b0, 31'd2}); // auto_reload=0, value=2

        // Count down to 0
        wait_cycles(2);
        check_int(1'b1, "Interrupt should be asserted");

        // Write new value while interrupt is pending
        wb_write({1'b0, 31'd10});
        check_int(1'b0, "Write should clear interrupt");
        check_timer_value(32'd10, "Timer should be updated to new value");

        $display("Test 8 PASSED");

        // =============================================
        // All tests passed
        // =============================================
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_TIMER_RELOAD]");
        $finish;
    end

    // Monitor o_wb_stall continuously
    always @(posedge i_clk) begin
        check_stall();
    end

endmodule
