module tb_REQ_TIMER_RELOAD;

    // DUT parameters
    localparam BW = 32;
    localparam VW = BW - 1;
    localparam RELOADABLE = 1;

    // DUT signals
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
    // i_ce must be low during configuration to prevent unwanted decrements
    task wb_write(input logic [BW-1:0] data);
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

    // Task: Perform a Wishbone read operation
    // i_ce must be low during reads to prevent unwanted decrements
    task wb_read(output logic [BW-1:0] data);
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

    // Task: Apply reset
    task apply_reset();
        i_rst = 1'b1;
        @(negedge i_clk);
        @(negedge i_clk);
        i_rst = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: Wait for a specified number of clock cycles
    // Only counts cycles where i_ce is high (timer is active)
    task wait_ce_cycles(input int cycles);
        repeat (cycles) @(negedge i_clk);
    endtask

    // Test variables
    logic [BW-1:0] read_data;
    logic [BW-1:0] write_val;
    logic [BW-1:0] expected_val;
    logic [BW-1:0] reload_val;
    int i;

    // Initial block for test execution
    initial begin
        // Initialize signals
        i_clk = 1'b0;
        i_rst = 1'b0;
        i_ce  = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = '0;

        // Apply reset
        apply_reset();

        // ------------------------------------------------------------
        // Test 1: reload_on_zero
        // Description: Verify that when the timer is running, auto-reload
        // is enabled, and the timer reaches zero, it reloads from the
        // stored reload value and continues counting down.
        // ------------------------------------------------------------
        $display("Running Test 1: reload_on_zero");

        // Keep clock enable low during all configuration
        i_ce = 1'b0;

        // Write a value with auto-reload enabled and value=0
        // This will immediately trigger interrupt and reload when i_ce goes high
        // MSB = 1 enables auto-reload, remaining bits = timer value
        write_val = 32'h8000_0000;
        wb_write(write_val);

        // Verify the written value is stored correctly
        wb_read(read_data);
        if (read_data != write_val) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] After write 0x80000000, expected 0x%08h, got 0x%08h",
                   write_val, read_data);
        end

        // Enable counting - timer value is 0, so interrupt should assert immediately
        i_ce = 1'b1;
        @(negedge i_clk);
        @(negedge i_clk); // Wait for interrupt to propagate

        // Check interrupt is asserted
        if (o_int !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Interrupt not asserted when timer value is 0 with auto-reload enabled");
        end

        // Disable i_ce to read the reloaded value without further decrements
        i_ce = 1'b0;
        @(negedge i_clk);

        // Read timer value after reload - should be the reload value (0x80000000)
        wb_read(read_data);
        if (read_data != write_val) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] After reload from 0, expected 0x%08h, got 0x%08h",
                   write_val, read_data);
        end

        // Verify the timer continues counting down after reload
        // Re-enable i_ce and let it count for 2 cycles
        i_ce = 1'b1;
        wait_ce_cycles(2);

        // Disable i_ce to read without further decrements
        i_ce = 1'b0;
        @(negedge i_clk);

        wb_read(read_data);
        expected_val = write_val - 2;
        if (read_data != expected_val) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] After 2 cycles post-reload, expected 0x%08h, got 0x%08h",
                   expected_val, read_data);
        end

        // Now test reload with a small non-zero value
        apply_reset();
        i_ce = 1'b0;

        // Write 0x80000001 (auto_reload=1, value=1)
        // Timer will count: 1 -> 0 -> reload to 1
        write_val = 32'h8000_0001;
        wb_write(write_val);

        wb_read(read_data);
        if (read_data != write_val) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] After write 0x80000001, expected 0x%08h, got 0x%08h",
                   write_val, read_data);
        end

        // Enable counting
        i_ce = 1'b1;

        // Wait 2 cycles: 1 -> 0 (interrupt) -> reload to 1
        wait_ce_cycles(2);

        // Check interrupt is asserted
        if (o_int !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Interrupt not asserted after countdown from 1 with auto-reload");
        end

        // Disable i_ce to read
        i_ce = 1'b0;
        @(negedge i_clk);

        // Read timer value - should be reloaded to 0x80000001
        wb_read(read_data);
        if (read_data != write_val) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] After reload from 1, expected 0x%08h, got 0x%08h",
                   write_val, read_data);
        end

        // Verify periodic interrupt generation
        // Re-enable and let it count through another full cycle
        i_ce = 1'b1;
        wait_ce_cycles(2); // 1 -> 0 -> reload to 1

        // Check interrupt is still asserted (or re-asserted)
        if (o_int !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Interrupt not asserted on second reload cycle");
        end

        // Disable i_ce to read
        i_ce = 1'b0;
        @(negedge i_clk);

        // Verify value reloaded again
        wb_read(read_data);
        if (read_data != write_val) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] After second reload, expected 0x%08h, got 0x%08h",
                   write_val, read_data);
        end

        $display("Test 1 PASSED");

        // ------------------------------------------------------------
        // Test 2: no_reload_without_auto
        // Description: Verify that when auto-reload is disabled, the
        // timer does NOT reload upon reaching zero. It should stop
        // and assert interrupt.
        // ------------------------------------------------------------
        $display("Running Test 2: no_reload_without_auto");

        // Apply reset to clear state
        apply_reset();
        i_ce = 1'b0;

        // Set a value without auto-reload (MSB = 0)
        // Write 0x00000003 (auto_reload=0, value=3)
        write_val = 32'h0000_0003;
        wb_write(write_val);

        // Verify initial value
        wb_read(read_data);
        if (read_data != write_val) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] After write (no reload), expected 0x%08h, got 0x%08h",
                   write_val, read_data);
        end

        // Enable counting
        i_ce = 1'b1;

        // Wait for timer to reach zero: 3 -> 2 -> 1 -> 0 (4 cycles to see interrupt)
        wait_ce_cycles(4);

        // Check interrupt is asserted
        if (o_int !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Interrupt not asserted when timer reached zero (no reload)");
        end

        // Disable i_ce to read
        i_ce = 1'b0;
        @(negedge i_clk);

        // Read timer value - should be 0 (stopped, no reload)
        wb_read(read_data);
        if (read_data != 32'h0000_0000) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] After zero without reload, expected 0x00000000, got 0x%08h",
                   read_data);
        end

        // Wait a few more cycles with i_ce high and verify it stays at 0
        i_ce = 1'b1;
        wait_ce_cycles(3);

        // Disable i_ce to read
        i_ce = 1'b0;
        @(negedge i_clk);

        wb_read(read_data);
        if (read_data != 32'h0000_0000) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Timer value changed after stopping at zero: 0x%08h",
                   read_data);
        end

        // Verify interrupt remains asserted (or is still high)
        if (o_int !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Interrupt deasserted unexpectedly after timer stopped at zero");
        end

        // Test with a different value to ensure no reload is consistent
        apply_reset();
        i_ce = 1'b0;

        // Write 0x00000001 (auto_reload=0, value=1)
        write_val = 32'h0000_0001;
        wb_write(write_val);

        wb_read(read_data);
        if (read_data != write_val) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] After write 0x00000001 (no reload), expected 0x%08h, got 0x%08h",
                   write_val, read_data);
        end

        // Enable counting
        i_ce = 1'b1;

        // Wait 2 cycles: 1 -> 0
        wait_ce_cycles(2);

        // Check interrupt
        if (o_int !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Interrupt not asserted after countdown from 1 (no reload)");
        end

        // Disable i_ce to read
        i_ce = 1'b0;
        @(negedge i_clk);

        // Read timer value - should be 0, not reloaded to 1
        wb_read(read_data);
        if (read_data != 32'h0000_0000) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] After zero without reload (value=1), expected 0x00000000, got 0x%08h",
                   read_data);
        end

        $display("Test 2 PASSED");

        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_TIMER_RELOAD]");
        $finish;
    end

endmodule
