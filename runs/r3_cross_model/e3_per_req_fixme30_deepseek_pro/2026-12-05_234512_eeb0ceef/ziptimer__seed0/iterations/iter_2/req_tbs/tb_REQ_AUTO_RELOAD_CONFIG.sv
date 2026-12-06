module tb_REQ_AUTO_RELOAD_CONFIG;
    // DUT parameters
    localparam BW = 32;
    localparam VW = BW - 1;
    localparam RELOADABLE_ENABLED = 1;
    localparam RELOADABLE_DISABLED = 0;

    // Testbench signals for RELOADABLE enabled DUT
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

    // Testbench signals for RELOADABLE disabled DUT
    logic i_rst_nr;
    logic i_ce_nr;
    logic i_wb_cyc_nr;
    logic i_wb_stb_nr;
    logic i_wb_we_nr;
    logic [BW-1:0] i_wb_data_nr;
    logic o_wb_ack_nr;
    logic o_wb_stall_nr;
    logic [BW-1:0] o_wb_data_nr;
    logic o_int_nr;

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
    ziptimer #(
        .BW(BW),
        .RELOADABLE(RELOADABLE_DISABLED)
    ) dut_non_reloadable (
        .i_clk(i_clk),
        .i_rst(i_rst_nr),
        .i_ce(i_ce_nr),
        .i_wb_cyc(i_wb_cyc_nr),
        .i_wb_stb(i_wb_stb_nr),
        .i_wb_we(i_wb_we_nr),
        .i_wb_data(i_wb_data_nr),
        .o_wb_ack(o_wb_ack_nr),
        .o_wb_stall(o_wb_stall_nr),
        .o_wb_data(o_wb_data_nr),
        .o_int(o_int_nr)
    );

    // Task to perform a Wishbone write on the reloadable DUT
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

    // Task to perform a Wishbone read on the reloadable DUT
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

    // Task to perform a Wishbone write on the non-reloadable DUT
    task automatic wb_write_nr(
        input logic [BW-1:0] data
    );
        @(negedge i_clk);
        i_wb_cyc_nr = 1'b1;
        i_wb_stb_nr = 1'b1;
        i_wb_we_nr  = 1'b1;
        i_wb_data_nr = data;
        @(negedge i_clk);
        while (!o_wb_ack_nr) begin
            @(negedge i_clk);
        end
        i_wb_cyc_nr = 1'b0;
        i_wb_stb_nr = 1'b0;
        i_wb_we_nr  = 1'b0;
        @(negedge i_clk);
    endtask

    // Task to perform a Wishbone read on the non-reloadable DUT
    task automatic wb_read_nr(
        output logic [BW-1:0] data
    );
        @(negedge i_clk);
        i_wb_cyc_nr = 1'b1;
        i_wb_stb_nr = 1'b1;
        i_wb_we_nr  = 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack_nr) begin
            @(negedge i_clk);
        end
        data = o_wb_data_nr;
        i_wb_cyc_nr = 1'b0;
        i_wb_stb_nr = 1'b0;
        @(negedge i_clk);
    endtask

    // Task to apply reset to reloadable DUT
    task automatic apply_reset;
        i_rst = 1'b1;
        @(negedge i_clk);
        i_rst = 1'b0;
        @(negedge i_clk);
    endtask

    // Task to apply reset to non-reloadable DUT
    task automatic apply_reset_nr;
        i_rst_nr = 1'b1;
        @(negedge i_clk);
        i_rst_nr = 1'b0;
        @(negedge i_clk);
    endtask

    // Task to wait for a specified number of clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(negedge i_clk);
    endtask

    // Helper function: extract timer value from write data (lower BW-1 bits)
    function automatic logic [BW-1:0] extract_timer_value(input logic [BW-1:0] write_data);
        logic [BW-1:0] result;
        result = {1'b0, write_data[BW-2:0]};
        return result;
    endfunction

    // Task to test reload_enabled_write scenario
    task automatic test_reload_enabled_write;
        logic [BW-1:0] read_data;
        logic [BW-1:0] expected_timer_value;
        logic [BW-1:0] expected_reload_value;
        logic [BW-1:0] write_val;

        $display("Testing reload_enabled_write...");

        // Apply reset
        apply_reset();

        // Verify initial state: interrupt low after reset
        if (o_int !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Interrupt not low after reset");
        end

        // Test 1: Write with auto-reload bit set (MSB=1) and non-zero value
        // This should set auto_reload flag and capture reload_value
        // The timer value should be the lower BW-1 bits (not including MSB)
        expected_timer_value = 32'd100;
        expected_reload_value = 32'd100;
        write_val = {1'b1, expected_timer_value[BW-2:0]};
        wb_write(write_val);

        // Read back to verify timer value was set (lower bits only)
        wb_read(read_data);
        if (read_data != expected_timer_value) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer value not set correctly after write with auto-reload");
        end

        // Enable counting and let timer count down to zero
        i_ce = 1'b1;
        wait_cycles(expected_timer_value + 2);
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
        expected_timer_value = 32'd50;
        write_val = {1'b0, expected_timer_value[BW-2:0]};
        wb_write(write_val);

        // Verify interrupt is cleared by write
        if (o_int !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Interrupt not cleared after write with auto-reload disabled");
        end

        // Read back timer value
        wb_read(read_data);
        if (read_data != expected_timer_value) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer value not set correctly after write without auto-reload");
        end

        // Let timer count down to zero
        i_ce = 1'b1;
        wait_cycles(expected_timer_value + 2);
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
        // According to spec: reload_value is captured only when writing non-zero timer value
        // So writing zero should not update reload_value, but should set auto_reload flag
        // First, set a known reload value
        expected_timer_value = 32'd75;
        expected_reload_value = 32'd75;
        write_val = {1'b1, expected_timer_value[BW-2:0]};
        wb_write(write_val);

        // Let it count a bit
        i_ce = 1'b1;
        wait_cycles(5);
        i_ce = 1'b0;

        // Now write with auto-reload=1 but value=0
        write_val = {1'b1, {(BW-1){1'b0}}};
        wb_write(write_val);

        // Read back - timer value should be 0
        wb_read(read_data);
        if (read_data != 32'd0) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer value not zero after writing zero with auto-reload set");
        end

        // Interrupt should be asserted when timer is zero
        if (o_int !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Interrupt not asserted when timer is zero");
        end

        // Now write a non-zero value with auto-reload still set
        // The reload_value should be updated to this new non-zero value
        expected_timer_value = 32'd30;
        expected_reload_value = 32'd30;
        write_val = {1'b1, expected_timer_value[BW-2:0]};
        wb_write(write_val);

        // Let it count down and reload
        i_ce = 1'b1;
        wait_cycles(35);
        i_ce = 1'b0;

        // Read back - should have reloaded to 30
        wb_read(read_data);
        if (read_data != expected_reload_value) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer did not reload correctly after zero-value write test");
        end

        // Test 4: Verify that auto-reload flag is updated on every write
        // Write with auto-reload=0
        expected_timer_value = 32'd20;
        write_val = {1'b0, expected_timer_value[BW-2:0]};
        wb_write(write_val);

        // Now write with auto-reload=1 and a new value
        expected_timer_value = 32'd40;
        expected_reload_value = 32'd40;
        write_val = {1'b1, expected_timer_value[BW-2:0]};
        wb_write(write_val);

        // Let it count down and reload
        i_ce = 1'b1;
        wait_cycles(45);
        i_ce = 1'b0;

        wb_read(read_data);
        if (read_data != expected_reload_value) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer did not reload to new value after re-enabling auto-reload");
        end

        // Test 5: Verify that auto-reload flag is updated on every write
        // even when writing zero (MSB determines auto_reload)
        // Write with auto-reload=1 and non-zero to set reload_value
        expected_timer_value = 32'd60;
        expected_reload_value = 32'd60;
        write_val = {1'b1, expected_timer_value[BW-2:0]};
        wb_write(write_val);

        // Let it count a bit
        i_ce = 1'b1;
        wait_cycles(10);
        i_ce = 1'b0;

        // Now write with auto-reload=0 and non-zero value
        // This should clear auto_reload flag
        expected_timer_value = 32'd25;
        write_val = {1'b0, expected_timer_value[BW-2:0]};
        wb_write(write_val);

        // Let it count down to zero - should NOT reload
        i_ce = 1'b1;
        wait_cycles(30);
        i_ce = 1'b0;

        wb_read(read_data);
        if (read_data != 32'd0) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer reloaded when auto-reload was cleared by write");
        end

        $display("reload_enabled_write tests passed.");
    endtask

    // Task to test reload_disabled_write scenario
    task automatic test_reload_disabled_write;
        logic [BW-1:0] read_data;
        logic [BW-1:0] expected_timer_value;
        logic [BW-1:0] write_val;

        $display("Testing reload_disabled_write...");

        // Apply reset to non-reloadable DUT
        apply_reset_nr();

        // Verify initial state: interrupt low after reset
        if (o_int_nr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Non-reloadable DUT interrupt not low after reset");
        end

        // Test 1: Write with auto-reload bit set (MSB=1) and non-zero value
        // When RELOADABLE is disabled, auto-reload should be permanently disabled
        // and reload value should be zero regardless of MSB
        // Timer value should be the lower BW-1 bits
        expected_timer_value = 32'd10;
        write_val = {1'b1, expected_timer_value[BW-2:0]};
        wb_write_nr(write_val);

        // Read back the value
        wb_read_nr(read_data);
        if (read_data != expected_timer_value) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Non-reloadable DUT timer value not set correctly");
        end

        // Let the timer run to zero
        i_ce_nr = 1'b1;
        wait_cycles(20);
        i_ce_nr = 1'b0;

        // Check that o_int was asserted
        if (o_int_nr !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Non-reloadable DUT did not assert interrupt after countdown");
        end

        // Read the timer value - it should be zero (stopped, no reload)
        wb_read_nr(read_data);
        if (read_data != 32'd0) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Non-reloadable DUT timer value not zero after countdown");
        end

        // Test 2: Write a new value to clear interrupt and restart
        expected_timer_value = 32'd5;
        wb_write_nr(expected_timer_value);

        // Verify interrupt is cleared
        if (o_int_nr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Non-reloadable DUT interrupt not cleared after write");
        end

        // Let it count down again
        i_ce_nr = 1'b1;
        wait_cycles(10);
        i_ce_nr = 1'b0;

        // Check interrupt again
        if (o_int_nr !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Non-reloadable DUT did not assert interrupt after second countdown");
        end

        // Read value - should be zero
        wb_read_nr(read_data);
        if (read_data != 32'd0) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Non-reloadable DUT timer value not zero after second countdown");
        end

        // Test 3: Write with auto-reload bit clear (MSB=0) and non-zero value
        // Should behave the same - no reload
        expected_timer_value = 32'd15;
        write_val = {1'b0, expected_timer_value[BW-2:0]};
        wb_write_nr(write_val);

        // Let it count down
        i_ce_nr = 1'b1;
        wait_cycles(20);
        i_ce_nr = 1'b0;

        // Check interrupt
        if (o_int_nr !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Non-reloadable DUT did not assert interrupt with MSB=0 write");
        end

        // Read value - should be zero
        wb_read_nr(read_data);
        if (read_data != 32'd0) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Non-reloadable DUT timer value not zero after MSB=0 countdown");
        end

        // Test 4: Write with auto-reload bit set and zero value
        // Should set timer to zero and trigger interrupt immediately
        write_val = {1'b1, {(BW-1){1'b0}}};
        wb_write_nr(write_val);

        // Interrupt should be asserted
        if (o_int_nr !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Non-reloadable DUT interrupt not asserted after zero write");
        end

        // Read value - should be zero
        wb_read_nr(read_data);
        if (read_data != 32'd0) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Non-reloadable DUT timer value not zero after zero write");
        end

        $display("reload_disabled_write tests passed.");
    endtask

    // Main test sequence
    initial begin
        // Initialize signals for reloadable DUT
        i_clk = 1'b0;
        i_rst = 1'b0;
        i_ce = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we = 1'b0;
        i_wb_data = '0;

        // Initialize signals for non-reloadable DUT
        i_rst_nr = 1'b0;
        i_ce_nr = 1'b0;
        i_wb_cyc_nr = 1'b0;
        i_wb_stb_nr = 1'b0;
        i_wb_we_nr = 1'b0;
        i_wb_data_nr = '0;

        // Apply initial reset to both DUTs
        i_rst = 1'b1;
        i_rst_nr = 1'b1;
        repeat(2) @(negedge i_clk);
        i_rst = 1'b0;
        i_rst_nr = 1'b0;
        @(negedge i_clk);

        // Run tests
        test_reload_enabled_write();
        test_reload_disabled_write();

        // All tests passed
        $display("PASS: [REQ_AUTO_RELOAD_CONFIG]");
        $finish;
    end

endmodule
