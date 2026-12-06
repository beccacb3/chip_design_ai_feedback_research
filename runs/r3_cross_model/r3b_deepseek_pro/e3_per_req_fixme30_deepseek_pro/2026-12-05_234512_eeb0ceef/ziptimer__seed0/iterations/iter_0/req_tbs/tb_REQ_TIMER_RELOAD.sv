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

        // Enable clock enable
        i_ce = 1'b1;

        // ------------------------------------------------------------
        // Test 1: reload_on_zero
        // Description: Verify that when the timer is running, auto-reload
        // is enabled, and the timer reaches zero, it reloads from the
        // stored reload value and continues counting down.
        // ------------------------------------------------------------
        $display("Starting Test 1: reload_on_zero");

        // Set reload value and enable auto-reload
        // MSB of i_wb_data controls auto_reload when RELOADABLE=1
        // reload_value is the lower bits (BW-1:0) but the spec says
        // "most significant bit of the last written data" controls auto_reload.
        // We'll write 0x80000005: auto_reload=1, reload_value=5
        wb_write(32'h8000_0005);

        // Verify that the timer is running after write
        // Read back the timer value
        begin
            logic [BW-1:0] read_val;
            wb_read(read_val);
            // After write, r_value should be set to the written data
            // The spec says: "It can be set directly via write operations"
            // So r_value should be 0x80000005 initially
            if (read_val != 32'h8000_0005) begin
                $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 1: After write, expected r_value=0x80000005, got %h", read_val);
            end
        end

        // Wait for the timer to count down to zero
        // The timer counts down when running and i_ce is asserted
        // Starting from 5, it will take 5 cycles to reach 0
        // At cycle 5, it should reach 0, generate interrupt, and reload
        // We need to wait enough cycles for the reload to happen
        // Let's wait 10 cycles to be safe
        wait_cycles(10);

        // After reload, the timer should have reloaded to 5 (the reload_value)
        // and auto_reload should still be set
        // Check that o_int was asserted at some point (we can't check past,
        // but we can check current state)
        // Read the current timer value
        begin
            logic [BW-1:0] read_val;
            wb_read(read_val);
            // The value should be somewhere between 5 and 0, depending on
            // how many cycles have passed since reload
            // Since we waited 10 cycles total from initial value 5:
            // - 5 cycles to reach 0
            // - reload to 5
            // - 5 more cycles counting down
            // So current value should be 0 or 1 (depending on exact timing)
            // Actually, let's be more precise: after 10 cycles from 5,
            // we should have reached 0 at cycle 5, reloaded to 5,
            // then counted down for 5 more cycles, reaching 0 again.
            // So o_int should be asserted now.
            if (o_int != 1'b1) begin
                $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 1: Expected o_int to be asserted after reload and countdown to zero again");
            end
            // The value should be 0 (since we reached zero again)
            if (read_val != 32'h8000_0000 && read_val != 32'h0000_0000) begin
                $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 1: Expected r_value to be 0 after second countdown, got %h", read_val);
            end
        end

        // Clear the interrupt by writing again (as per spec: "It is reset by
        // the reset signal, a new write operation, or automatically if i_ce is deasserted")
        wb_write(32'h0000_0005); // auto_reload=0, value=5

        $display("Test 1 PASSED");

        // ------------------------------------------------------------
        // Test 2: no_reload_without_auto
        // Description: Verify that when auto-reload is disabled, the timer
        // does NOT reload upon reaching zero. It should stop and assert
        // interrupt, but not reload.
        // ------------------------------------------------------------
        $display("Starting Test 2: no_reload_without_auto");

        // Set timer value without auto-reload
        // Write 0x00000003: auto_reload=0, value=3
        wb_write(32'h0000_0003);

        // Verify initial value
        begin
            logic [BW-1:0] read_val;
            wb_read(read_val);
            if (read_val != 32'h0000_0003) begin
                $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 2: After write, expected r_value=0x00000003, got %h", read_val);
            end
        end

        // Wait for timer to count down to zero (3 cycles)
        wait_cycles(5); // extra cycles to ensure we see the stop

        // After reaching zero, the timer should stop (r_running=0)
        // and o_int should be asserted
        if (o_int != 1'b1) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 2: Expected o_int to be asserted after countdown to zero");
        end

        // Read the timer value - it should be 0 and not reloaded
        begin
            logic [BW-1:0] read_val;
            wb_read(read_val);
            // The value should be 0 (since it stopped at zero)
            // Note: the MSB might still reflect auto_reload setting (0)
            if (read_val != 32'h0000_0000) begin
                $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 2: Expected r_value=0x00000000 after countdown without reload, got %h", read_val);
            end
        end

        // Wait a few more cycles and verify the value doesn't change
        // (no reload, timer stopped)
        wait_cycles(3);
        begin
            logic [BW-1:0] read_val;
            wb_read(read_val);
            if (read_val != 32'h0000_0000) begin
                $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 2: Expected r_value to remain 0 (no reload), got %h", read_val);
            end
        end

        $display("Test 2 PASSED");

        // ------------------------------------------------------------
        // Additional corner case: reload with i_ce deasserted
        // The spec says: "It is reset by ... automatically if i_ce is deasserted"
        // This is about o_int, not about reload. But we should verify
        // that reload still works correctly when i_ce is toggled.
        // ------------------------------------------------------------
        $display("Starting Test 3: reload behavior with i_ce toggling");

        // Set auto-reload with value 4
        wb_write(32'h8000_0004);

        // Let it count for 2 cycles (value should become 2)
        wait_cycles(2);

        // Deassert i_ce, wait, reassert
        @(negedge i_clk);
        i_ce = 1'b0;
        wait_cycles(2);
        @(negedge i_clk);
        i_ce = 1'b1;

        // Continue counting: should reach 0, reload to 4, continue
        wait_cycles(6); // 2 remaining + 4 after reload = 6 to reach 0 again

        if (o_int != 1'b1) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 3: Expected o_int to be asserted after reload with i_ce toggling");
        end

        $display("Test 3 PASSED");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_TIMER_RELOAD]");
        $finish;
    end

endmodule
