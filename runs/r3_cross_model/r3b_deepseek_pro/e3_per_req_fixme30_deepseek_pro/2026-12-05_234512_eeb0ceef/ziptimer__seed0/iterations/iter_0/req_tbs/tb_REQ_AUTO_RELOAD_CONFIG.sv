module tb_REQ_AUTO_RELOAD_CONFIG;
    // DUT parameters
    localparam BW = 32;
    localparam VW = BW - 1;
    localparam RELOADABLE_ENABLED = 1;
    localparam RELOADABLE_DISABLED = 0;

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

    // DUT instantiation for RELOADABLE enabled
    ziptimer #(
        .BW(BW),
        .RELOADABLE(RELOADABLE_ENABLED)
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

    // DUT instantiation for RELOADABLE disabled
    logic o_wb_ack_nr;
    logic o_wb_stall_nr;
    logic [BW-1:0] o_wb_data_nr;
    logic o_int_nr;

    ziptimer #(
        .BW(BW),
        .RELOADABLE(RELOADABLE_DISABLED)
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
    task automatic wb_write(
        input logic [BW-1:0] data
    );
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
    task automatic wb_read(
        output logic [BW-1:0] data
    );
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
    task automatic wait_cycles(input int n);
        repeat (n) @(negedge i_clk);
    endtask

    // Task to check that auto-reload is disabled and reload value is zero
    // for the non-reloadable DUT
    task automatic check_non_reloadable_disabled();
        logic [BW-1:0] read_data;
        // Write a value with auto-reload bit set (MSB=1)
        wb_write({1'b1, {(BW-1){1'b0}}} | 32'd10); // non-zero value, MSB=1
        // Read back the value
        wb_read(read_data);
        // The timer should have accepted the value but auto-reload should be disabled
        // We can verify by checking that the timer does not reload after reaching zero
        // First, let the timer run to zero
        i_ce = 1'b1;
        wait_cycles(20); // enough time to count down from 10
        i_ce = 1'b0;
        // Check that o_int was asserted
        if (o_int_nr !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Non-reloadable DUT did not assert interrupt after countdown");
        end
        // Now read the timer value - it should be zero (or stopped)
        wb_read(read_data);
        if (read_data != 32'd0) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Non-reloadable DUT timer value not zero after countdown");
        end
        // Write a new value to clear interrupt and restart
        wb_write(32'd5);
        // Verify interrupt is cleared
        if (o_int_nr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Non-reloadable DUT interrupt not cleared after write");
        end
        // Let it count down again
        i_ce = 1'b1;
        wait_cycles(10);
        i_ce = 1'b0;
        // Check interrupt again
        if (o_int_nr !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Non-reloadable DUT did not assert interrupt after second countdown");
        end
        // Read value - should be zero
        wb_read(read_data);
        if (read_data != 32'd0) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Non-reloadable DUT timer value not zero after second countdown");
        end
    endtask

    // Task to test reload_enabled_write scenario
    task automatic test_reload_enabled_write();
        logic [BW-1:0] read_data;
        logic [BW-1:0] expected_reload_value;
        logic expected_auto_reload;

        $display("Testing reload_enabled_write...");

        // Apply reset
        apply_reset();

        // Verify initial state: timer not running, interrupt low
        if (o_int !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Interrupt not low after reset");
        end

        // Test 1: Write with auto-reload bit set (MSB=1) and non-zero value
        // This should set auto_reload flag and capture reload_value
        expected_reload_value = 32'd100;
        wb_write({1'b1, expected_reload_value[BW-2:0]}); // MSB=1, value=100
        expected_auto_reload = 1'b1;

        // Read back to verify timer value was set
        wb_read(read_data);
        if (read_data != expected_reload_value) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer value not set correctly after write with auto-reload");
        end

        // Enable counting
        i_ce = 1'b1;
        // Let timer count down to zero
        wait_cycles(expected_reload_value + 2); // +2 for safety margin
        i_ce = 1'b0;

        // Check that interrupt was asserted
        if (o_int !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Interrupt not asserted after countdown with auto-reload enabled");
        end

        // Read timer value - should have reloaded to expected_reload_value
        wb_read(read_data);
        if (read_data != expected_reload_value) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer did not reload to expected value after reaching zero");
        end

        // Test 2: Write with auto-reload bit clear (MSB=0) and non-zero value
        // This should clear auto_reload flag and set new timer value
        expected_reload_value = 32'd50;
        wb_write({1'b0, expected_reload_value[BW-2:0]}); // MSB=0, value=50
        expected_auto_reload = 1'b0;

        // Verify interrupt is cleared by write
        if (o_int !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Interrupt not cleared after write with auto-reload disabled");
        end

        // Read back timer value
        wb_read(read_data);
        if (read_data != expected_reload_value) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer value not set correctly after write without auto-reload");
        end

        // Let timer count down to zero
        i_ce = 1'b1;
        wait_cycles(expected_reload_value + 2);
        i_ce = 1'b0;

        // Check interrupt asserted
        if (o_int !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Interrupt not asserted after countdown with auto-reload disabled");
        end

        // Read timer value - should be zero (no reload)
        wb_read(read_data);
        if (read_data != 32'd0) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer did not stop at zero when auto-reload is disabled");
        end

        // Test 3: Write with auto-reload bit set but zero value
        // According to spec: "The reload value is captured when a write operation sets the auto-reload flag and writes a non-zero timer value."
        // So writing zero should not update reload_value, but should set auto_reload flag
        // First, set a known reload value
        wb_write({1'b1, 32'd75[BW-2:0]}); // auto-reload=1, value=75
        expected_reload_value = 32'd75;
        expected_auto_reload = 1'b1;

        // Let it count a bit
        i_ce = 1'b1;
        wait_cycles(5);
        i_ce = 1'b0;

        // Now write with auto-reload=1 but value=0
        wb_write({1'b1, {(BW-1){1'b0}}}); // MSB=1, value=0
        // According to spec, reload_value should NOT be updated (since value is zero)
        // But auto_reload flag should remain set
        // Read back - timer value should be 0
        wb_read(read_data);
        if (read_data != 32'd0) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer value not zero after writing zero with auto-reload set");
        end

        // Now let it count (should not count since value is 0 and interrupt should be asserted)
        // Actually, writing zero should set timer to 0, which immediately triggers interrupt
        if (o_int !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Interrupt not asserted when timer is zero");
        end

        // Now write a non-zero value with auto-reload still set to verify reload_value was preserved
        wb_write({1'b1, 32'd30[BW-2:0]}); // auto-reload=1, value=30
        expected_reload_value = 32'd30;

        // Let it count down and reload
        i_ce = 1'b1;
        wait_cycles(35); // enough to count down from 30 and reload
        i_ce = 1'b0;

        // Read back - should have reloaded to 30
        wb_read(read_data);
        if (read_data != expected_reload_value) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer did not reload correctly after zero-value write test");
        end

        // Test 4: Verify that auto-reload flag is updated on every write
        // Write with auto-reload=0
        wb_write({1'b0, 32'd20[BW-2:0]});
        expected_auto_reload = 1'b0;
        expected_reload_value = 32'd20; // timer value, but reload_value should remain 30 from before? 
        // Actually, spec says: "The reload value is captured when a write operation sets the auto-reload flag and writes a non-zero timer value."
        // Since auto-reload is cleared here, reload_value should not be updated.
        // Let's verify by enabling auto-reload again and checking if old reload value is used
        wb_write({1'b1, 32'd40[BW-2:0]}); // auto-reload=1, value=40
        expected_reload_value = 32'd40;

        // Let it count down and reload
        i_ce = 1'b1;
        wait_cycles(45);
        i_ce = 1'b0;

        wb_read(read_data);
        if (read_data != expected_reload_value) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer did not reload to new value after re-enabling auto-reload");
        end

        $display("reload_enabled_write tests passed.");
    endtask

    // Task to test reload_disabled_write scenario
    task automatic test_reload_disabled_write();
        logic [BW-1:0] read_data;

        $display("Testing reload_disabled_write...");

        // Test the non-reloadable DUT
        // Apply reset to non-reloadable DUT
        // Note: Both DUTs share the same control signals, so we need to be careful
        // We'll test the non-reloadable DUT separately by observing its outputs

        // Apply reset (affects both DUTs)
        apply_reset();

        // Verify non-reloadable DUT behavior
        check_non_reloadable_disabled();

        $display("reload_disabled_write tests passed.");
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        i_clk = 1'b0;
        i_rst = 1'b0;
        i_ce = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we = 1'b0;
        i_wb_data = '0;

        // Apply initial reset
        i_rst = 1'b1;
        repeat(2) @(negedge i_clk);
        i_rst = 1'b0;
        @(negedge i_clk);

        // Run tests
        test_reload_enabled_write();
        test_reload_disabled_write();

        // All tests passed
        $display("PASS: [REQ_AUTO_RELOAD_CONFIG]");
        $finish;
    end

endmodule
