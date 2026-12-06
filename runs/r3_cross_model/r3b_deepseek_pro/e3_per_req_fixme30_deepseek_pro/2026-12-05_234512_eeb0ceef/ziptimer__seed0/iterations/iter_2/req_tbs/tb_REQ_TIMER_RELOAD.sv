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

    // Wishbone write task
    task automatic wb_write(input logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b1;
        i_wb_data = data;
        @(negedge i_clk);
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
    endtask

    // Wishbone read task
    task automatic wb_read(output logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        data = o_wb_data;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(negedge i_clk);
    endtask

    // Wait for a specific number of clock cycles with i_ce asserted
    task automatic wait_cycles(input int count);
        for (int i = 0; i < count; i++) begin
            @(negedge i_clk);
        end
    endtask

    // Main test sequence
    initial begin
        // Local variables
        logic [BW-1:0] read_val;
        logic [BW-1:0] read_val2;
        logic o_int_sampled;
        int elapsed;

        // Initialize signals
        i_clk = 1'b0;
        i_rst = 1'b1;
        i_ce  = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = '0;

        // Apply reset
        wait_cycles(5);
        @(negedge i_clk);
        i_rst = 1'b0;
        wait_cycles(2);

        // ------------------------------------------------------------
        // Test 1: reload_on_zero
        // Description: Verify that when the timer is running, auto-reload
        // is enabled, and the timer reaches zero, it reloads from the
        // stored reload value and continues counting down.
        // ------------------------------------------------------------
        $display("Starting Test 1: reload_on_zero");

        // Keep i_ce deasserted during configuration to prevent counting
        i_ce = 1'b0;

        // Set reload value and enable auto-reload
        // MSB of i_wb_data controls auto_reload when RELOADABLE=1
        // Write 0x80000005: auto_reload=1, reload_value=5
        wb_write(32'h8000_0005);

        // Read back to verify the value was written (timer not counting since i_ce=0)
        wb_read(read_val);
        if (read_val != 32'h8000_0005) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 1: After write with i_ce=0, expected r_value=0x80000005, got %h", read_val);
        end

        // Now enable counting
        i_ce = 1'b1;

        // Wait for the timer to count down to zero and reload
        // Starting from 5, it takes 5 cycles to reach 0, then reloads to 5
        // We wait 10 cycles total: 5 to zero, reload, 5 more to zero again
        wait_cycles(10);

        // Sample o_int BEFORE any Wishbone bus activity that might clear it
        // According to spec, o_int is cleared by write operations or i_ce deassertion
        o_int_sampled = o_int;

        // After 10 cycles, the timer should have reached zero twice
        // o_int should be asserted (second time reaching zero)
        if (o_int_sampled != 1'b1) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 1: Expected o_int to be asserted after reload and second countdown to zero");
        end

        // Read the current timer value - should be 0 (just reached zero again)
        wb_read(read_val);
        // The value should be 0, but the MSB indicates auto_reload is still set
        if (read_val != 32'h8000_0000) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 1: Expected r_value=0x80000000 after second countdown, got %h", read_val);
        end

        // Verify that the timer continues counting after reload by waiting
        // a few more cycles and checking that the value changes
        // First, clear the interrupt by writing (as per spec)
        wb_write(32'h8000_0005);
        i_ce = 1'b1;

        // Wait 2 cycles - value should decrement from 5 to 3
        wait_cycles(2);
        wb_read(read_val);
        // Expected: 0x80000003 (auto_reload=1, value=3)
        if (read_val != 32'h8000_0003) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 1: After 2 cycles, expected r_value=0x80000003, got %h", read_val);
        end

        // Wait 3 more cycles - should reach 0 and reload to 5
        wait_cycles(3);

        // Sample o_int before bus activity
        o_int_sampled = o_int;

        // After reaching 0 and reloading, value should be 5
        wb_read(read_val);
        if (read_val != 32'h8000_0005) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 1: After reload, expected r_value=0x80000005, got %h", read_val);
        end

        // Verify o_int was asserted during the reload
        if (o_int_sampled != 1'b1) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 1: Expected o_int to be asserted after reload");
        end

        $display("Test 1 PASSED");

        // ------------------------------------------------------------
        // Test 2: no_reload_without_auto
        // Description: Verify that when auto-reload is disabled, the timer
        // does NOT reload upon reaching zero. It should stop and assert
        // interrupt, but not reload.
        // ------------------------------------------------------------
        $display("Starting Test 2: no_reload_without_auto");

        // Disable counting during configuration
        i_ce = 1'b0;

        // Set timer value without auto-reload
        // Write 0x00000003: auto_reload=0, value=3
        wb_write(32'h0000_0003);

        // Verify initial value (no counting since i_ce=0)
        wb_read(read_val);
        if (read_val != 32'h0000_0003) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 2: After write with i_ce=0, expected r_value=0x00000003, got %h", read_val);
        end

        // Enable counting
        i_ce = 1'b1;

        // Wait for timer to count down to zero (3 cycles) plus extra
        wait_cycles(5);

        // Sample o_int before bus activity
        o_int_sampled = o_int;

        // After reaching zero, the timer should stop and o_int should be asserted
        if (o_int_sampled != 1'b1) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 2: Expected o_int to be asserted after countdown to zero");
        end

        // Read the timer value - it should be 0 and not reloaded
        wb_read(read_val);
        if (read_val != 32'h0000_0000) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 2: Expected r_value=0x00000000 after countdown without reload, got %h", read_val);
        end

        // Wait a few more cycles and verify the value doesn't change
        // (no reload, timer stopped)
        wait_cycles(3);

        // Sample o_int again before read
        o_int_sampled = o_int;

        wb_read(read_val);
        if (read_val != 32'h0000_0000) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 2: Expected r_value to remain 0 (no reload), got %h", read_val);
        end

        // Verify o_int remains asserted (timer stopped at zero)
        if (o_int_sampled != 1'b1) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 2: Expected o_int to remain asserted after timer stopped");
        end

        $display("Test 2 PASSED");

        // ------------------------------------------------------------
        // Test 3: reload behavior with i_ce toggling
        // Description: Verify that reload still works correctly when
        // i_ce is toggled during countdown.
        // ------------------------------------------------------------
        $display("Starting Test 3: reload behavior with i_ce toggling");

        // Disable counting during configuration
        i_ce = 1'b0;

        // Set auto-reload with value 4
        wb_write(32'h8000_0004);

        // Verify initial value
        wb_read(read_val);
        if (read_val != 32'h8000_0004) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 3: After write with i_ce=0, expected r_value=0x80000004, got %h", read_val);
        end

        // Enable counting
        i_ce = 1'b1;

        // Let it count for 2 cycles (value should become 2)
        wait_cycles(2);
        wb_read(read_val);
        if (read_val != 32'h8000_0002) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 3: After 2 cycles, expected r_value=0x80000002, got %h", read_val);
        end

        // Deassert i_ce, wait, reassert
        @(negedge i_clk);
        i_ce = 1'b0;
        wait_cycles(2);
        @(negedge i_clk);
        i_ce = 1'b1;

        // Value should still be 2 (no counting while i_ce was low)
        wb_read(read_val);
        if (read_val != 32'h8000_0002) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 3: After i_ce reasserted, expected r_value=0x80000002, got %h", read_val);
        end

        // Continue counting: 2 more cycles to reach 0, then reload to 4
        // Wait 6 cycles: 2 to zero, reload to 4, 4 more to zero again
        wait_cycles(6);

        // Sample o_int before bus activity
        o_int_sampled = o_int;

        // Should have reached zero again, o_int asserted
        if (o_int_sampled != 1'b1) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 3: Expected o_int to be asserted after reload with i_ce toggling");
        end

        // Read value - should be 0 with auto_reload still set
        wb_read(read_val);
        if (read_val != 32'h8000_0000) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 3: Expected r_value=0x80000000 after second countdown, got %h", read_val);
        end

        $display("Test 3 PASSED");

        // ------------------------------------------------------------
        // Test 4: Multiple consecutive reloads
        // Description: Verify that the timer correctly reloads multiple
        // times in succession when auto-reload is enabled.
        // ------------------------------------------------------------
        $display("Starting Test 4: Multiple consecutive reloads");

        // Disable counting during configuration
        i_ce = 1'b0;

        // Set auto-reload with value 3
        wb_write(32'h8000_0003);

        // Enable counting
        i_ce = 1'b1;

        // Wait for 3 cycles to reach zero and reload
        // Then 3 more to reach zero again, then 3 more to reach zero a third time
        // Total: 9 cycles, should have reloaded twice and be at zero a third time
        wait_cycles(9);

        // Sample o_int before bus activity
        o_int_sampled = o_int;

        // Should be at zero with o_int asserted
        if (o_int_sampled != 1'b1) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 4: Expected o_int to be asserted after multiple reloads");
        end

        wb_read(read_val);
        if (read_val != 32'h8000_0000) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 4: Expected r_value=0x80000000 after multiple reloads, got %h", read_val);
        end

        // Wait one more cycle - should reload to 3
        wait_cycles(1);
        wb_read(read_val);
        if (read_val != 32'h8000_0003) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 4: Expected r_value=0x80000003 after reload, got %h", read_val);
        end

        $display("Test 4 PASSED");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_TIMER_RELOAD]");
        $finish;
    end

endmodule
