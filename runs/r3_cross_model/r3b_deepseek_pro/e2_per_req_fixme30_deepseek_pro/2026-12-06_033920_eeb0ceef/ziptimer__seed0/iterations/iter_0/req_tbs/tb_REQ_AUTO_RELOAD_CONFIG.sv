module tb_REQ_AUTO_RELOAD_CONFIG;

    // DUT parameters
    localparam BW = 32;
    localparam VW = BW - 1;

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

    // Clock generation
    always #5 i_clk = ~i_clk;

    // DUT instantiation for RELOADABLE=1
    ziptimer #(
        .BW(BW),
        .RELOADABLE(1)
    ) dut_reloadable (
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

    // DUT instantiation for RELOADABLE=0
    logic o_wb_ack_nr;
    logic o_wb_stall_nr;
    logic [BW-1:0] o_wb_data_nr;
    logic o_int_nr;

    ziptimer #(
        .BW(BW),
        .RELOADABLE(0)
    ) dut_non_reloadable (
        .i_clk(i_clk),
        .i_rst(i_rst),
        .i_ce(i_ce),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack_nr),
        .o_wb_stall(o_wb_stall_nr),
        .o_wb_data(o_wb_data_nr),
        .o_int(o_int_nr)
    );

    // Task to perform a Wishbone write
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

    // Task to perform a Wishbone read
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

    // Task to apply reset
    task automatic apply_reset();
        i_rst = 1'b1;
        @(negedge i_clk);
        i_rst = 1'b0;
        @(negedge i_clk);
    endtask

    // Task to wait for a specified number of clock cycles
    task automatic wait_cycles(input int cycles);
        repeat (cycles) @(negedge i_clk);
    endtask

    // Task to check that the timer is not running and value is zero
    task automatic check_idle();
        logic [BW-1:0] read_data;
        wb_read(read_data);
        if (read_data != 32'h0) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Expected timer value 0 after reset, got %0h", read_data);
        end
        if (o_int != 1'b0) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Interrupt should be deasserted after reset");
        end
    endtask

    // ========================================================================
    // Test: RELOADABLE enabled - auto_reload flag update and reload_value capture
    // ========================================================================
    task automatic test_reload_enabled();
        logic [BW-1:0] read_data;
        logic [BW-1:0] expected_reload_value;
        logic expected_auto_reload;

        $display("Running test_reload_enabled...");

        // Initialize
        i_clk = 1'b0;
        i_ce = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = 32'h0;
        apply_reset();
        check_idle();

        // Enable clock enable for counting
        i_ce = 1'b1;

        // --- Scenario 1: Write with auto_reload=1 and non-zero value ---
        // MSB set (auto_reload=1), value = 0x80000010
        // Expected: auto_reload enabled, reload_value = 0x80000010
        wb_write(32'h80000010);
        expected_reload_value = 32'h80000010;
        expected_auto_reload = 1'b1;

        // Verify by reading back (read returns current timer value, which should be the written value)
        wb_read(read_data);
        if (read_data != expected_reload_value) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] After write with auto_reload=1, timer value mismatch. Expected %0h, got %0h",
                   expected_reload_value, read_data);
        end

        // Let timer count down a bit, then check reload behavior
        // Wait for timer to reach zero and reload
        // Since value is 0x80000010 (2147483664), we can't wait that long.
        // Instead, write a small value to observe reload quickly.
        // Write with auto_reload=1, value=5
        wb_write(32'h80000005);
        expected_reload_value = 32'h80000005;

        // Wait for timer to count down to zero and reload
        // 5 cycles to reach zero, then reload on next cycle
        wait_cycles(6); // 5 counts + 1 for reload
        wb_read(read_data);
        // After reload, value should be reload_value again
        if (read_data != expected_reload_value) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] After reload, timer value mismatch. Expected %0h, got %0h",
                   expected_reload_value, read_data);
        end

        // Check interrupt was asserted (it should be cleared on read? Spec says: reset by reset, new write, or i_ce deasserted)
        // Interrupt should have been asserted when timer hit zero
        // Since we did a read (which is not a write), interrupt may still be high if not cleared.
        // Actually, spec: "It is reset by the reset signal, a new write operation, or automatically if i_ce is deasserted."
        // So after reload, interrupt might still be asserted until cleared.
        // We'll clear it by doing a write.

        // --- Scenario 2: Write with auto_reload=0 and non-zero value ---
        // MSB clear (auto_reload=0), value = 0x00000003
        wb_write(32'h00000003);
        expected_reload_value = 32'h80000005; // reload_value should NOT change because auto_reload was 0
        expected_auto_reload = 1'b0;

        // Verify timer value
        wb_read(read_data);
        if (read_data != 32'h00000003) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] After write with auto_reload=0, timer value mismatch. Expected 0x00000003, got %0h", read_data);
        end

        // Wait for timer to expire (3 cycles)
        wait_cycles(4); // 3 counts + 1 extra
        wb_read(read_data);
        // Timer should be 0 and not reload (auto_reload disabled)
        if (read_data != 32'h00000000) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer should stop at 0 when auto_reload=0. Got %0h", read_data);
        end

        // --- Scenario 3: Write with auto_reload=1 but zero value ---
        // According to spec: "The reload value is captured when a write operation sets the auto-reload flag and writes a non-zero timer value."
        // So if value is zero, reload_value should NOT be updated.
        wb_write(32'h80000000); // auto_reload=1, value=0
        // reload_value should remain 0x80000005 from previous capture
        // But timer value becomes 0, so it should immediately trigger interrupt and reload?
        // Actually, writing 0: timer value becomes 0, interrupt asserts, and if auto_reload is set, it should reload.
        // But spec says reload_value captured only on non-zero write. So reload_value stays 0x80000005.
        // Timer value becomes 0, then reloads to 0x80000005.
        wait_cycles(1);
        wb_read(read_data);
        if (read_data != 32'h80000005) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] After write with auto_reload=1 and zero value, expected reload to previous reload_value 0x80000005, got %0h", read_data);
        end

        // --- Scenario 4: Verify auto_reload flag updates on every write ---
        // Write with auto_reload=0, value=0x0000000A
        wb_write(32'h0000000A);
        // Now auto_reload should be 0, reload_value unchanged (still 0x80000005)
        // Let timer expire
        wait_cycles(11); // 10 counts + 1
        wb_read(read_data);
        if (read_data != 32'h00000000) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer should stop at 0 when auto_reload=0 after write. Got %0h", read_data);
        end

        // Write with auto_reload=1, value=0x00000002
        wb_write(32'h80000002);
        // reload_value should update to 0x80000002
        expected_reload_value = 32'h80000002;
        wait_cycles(3); // 2 counts + reload
        wb_read(read_data);
        if (read_data != expected_reload_value) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] After write with auto_reload=1, reload value mismatch. Expected %0h, got %0h",
                   expected_reload_value, read_data);
        end

        $display("test_reload_enabled PASSED");
    endtask

    // ========================================================================
    // Test: RELOADABLE disabled - auto_reload permanently disabled, reload_value zero
    // ========================================================================
    task automatic test_reload_disabled();
        logic [BW-1:0] read_data;

        $display("Running test_reload_disabled...");

        // Use the non-reloadable DUT signals for checking
        // We need to drive the same Wishbone bus to both DUTs, but check non-reloadable DUT separately.
        // Since both DUTs share the same input signals, we can just read from the non-reloadable DUT.
        // However, o_wb_ack from both DUTs will be driven simultaneously. That's fine for reading.
        // We'll use a separate read task for the non-reloadable DUT.

        // Initialize
        i_clk = 1'b0;
        i_ce = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = 32'h0;
        apply_reset();

        // Check non-reloadable DUT idle state
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack_nr) begin
            @(negedge i_clk);
        end
        read_data = o_wb_data_nr;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(negedge i_clk);

        if (read_data != 32'h0) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Non-reloadable DUT: Expected timer value 0 after reset, got %0h", read_data);
        end

        i_ce = 1'b1;

        // Write with auto_reload=1 (MSB set) and non-zero value
        // Since RELOADABLE=0, auto_reload should be permanently disabled.
        wb_write(32'h80000005);

        // Read from non-reloadable DUT
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack_nr) begin
            @(negedge i_clk);
        end
        read_data = o_wb_data_nr;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(negedge i_clk);

        // Timer value should be 0x80000005 (the written value, but auto_reload ignored)
        if (read_data != 32'h80000005) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Non-reloadable DUT: After write, timer value mismatch. Expected 0x80000005, got %0h", read_data);
        end

        // Wait for timer to expire (0x80000005 is large, so write a small value instead)
        wb_write(32'h00000003);

        // Wait for expiration
        wait_cycles(4); // 3 counts + 1
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack_nr) begin
            @(negedge i_clk);
        end
        read_data = o_wb_data_nr;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(negedge i_clk);

        // Timer should be 0 and not reload
        if (read_data != 32'h00000000) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Non-reloadable DUT: Timer should stop at 0. Got %0h", read_data);
        end

        // Verify that reload_value is zero (by checking that no reload occurs even if we somehow trigger it)
        // Actually, we can't directly read reload_value, but we can infer it from behavior.
        // Write with auto_reload=1 again, value=2
        wb_write(32'h80000002);
        wait_cycles(3); // 2 counts + 1
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack_nr) begin
            @(negedge i_clk);
        end
        read_data = o_wb_data_nr;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(negedge i_clk);

        if (read_data != 32'h00000000) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Non-reloadable DUT: Timer should not reload. Expected 0, got %0h", read_data);
        end

        $display("test_reload_disabled PASSED");
    endtask

    // ========================================================================
    // Main test sequence
    // ========================================================================
    initial begin
        $display("Starting tb_REQ_AUTO_RELOAD_CONFIG...");
        test_reload_enabled();
        test_reload_disabled();
        $display("PASS: [REQ_AUTO_RELOAD_CONFIG]");
        $finish;
    end

endmodule
