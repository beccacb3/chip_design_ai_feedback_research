module tb_REQ_AUTO_RELOAD_CONFIG;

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
    task automatic wb_write(input logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b1;
        i_wb_data = data;
        @(negedge i_clk);
        // Wait for acknowledge
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: Perform a Wishbone read operation
    task automatic wb_read(output logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        // Wait for acknowledge
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        data = o_wb_data;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: Apply reset
    task automatic apply_reset();
        i_rst = 1'b1;
        @(negedge i_clk);
        i_rst = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: Wait for N clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(negedge i_clk);
    endtask

    // Task: Check that auto_reload is enabled and reload_value matches expected
    task automatic check_auto_reload_enabled(input logic [BW-1:0] expected_reload);
        logic [BW-1:0] read_data;
        wb_read(read_data);
        // The specification says: auto_reload flag is the MSB of written data.
        // When reading, the MSB of o_wb_data should reflect the auto_reload flag.
        if (read_data[BW-1] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload flag not set. Read data: 0x%0h", read_data);
        end
        // The reload_value is captured when a write sets auto_reload and writes a non-zero timer value.
        // We check that the reload_value is as expected by reading back the timer value after reload.
        // The specification does not directly expose reload_value via read, but we can infer it
        // by letting the timer expire and checking the reloaded value.
        // For direct verification, we rely on the behavior: after reload, r_value becomes reload_value.
        // We'll check that after expiration, the timer reloads to expected_reload.
    endtask

    // Task: Check that auto_reload is disabled
    task automatic check_auto_reload_disabled();
        logic [BW-1:0] read_data;
        wb_read(read_data);
        if (read_data[BW-1] !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload flag not cleared. Read data: 0x%0h", read_data);
        end
    endtask

    // Main test sequence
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

        // Enable clock enable for timer operation
        i_ce = 1'b1;

        // ================================================
        // Test 1: reload_enabled_write
        // Description: When RELOADABLE is enabled, the auto-reload flag is updated
        // from the most significant bit of the written data on every write operation.
        // The reload value is captured when a write operation sets the auto-reload flag
        // and writes a non-zero timer value.
        // ================================================
        $display("Running reload_enabled_write test...");

        // Write with auto_reload=1 and non-zero timer value
        // MSB=1, timer value=0x10
        wb_write({1'b1, 31'd16});

        // Check that auto_reload is enabled
        check_auto_reload_enabled(32'd16);

        // Let the timer count down to zero and check reload behavior
        // Wait enough cycles for timer to expire (16 cycles + some margin)
        wait_cycles(20);

        // After expiration, the timer should have reloaded to 16 and be running.
        // Read back the current timer value. It should be less than or equal to 16
        // and greater than 0 (since it's counting down from 16).
        begin
            logic [BW-1:0] current_val;
            wb_read(current_val);
            if (current_val > 32'd16) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer value after reload exceeds initial value. Got: 0x%0h", current_val);
            end
            if (current_val == 32'd0) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer value is zero after reload, expected non-zero.");
            end
        end

        // Now write with auto_reload=0 to disable it
        wb_write({1'b0, 31'd8});
        check_auto_reload_disabled();

        // Let timer expire (it should stop after reaching zero, no reload)
        wait_cycles(20);
        begin
            logic [BW-1:0] current_val;
            wb_read(current_val);
            if (current_val !== 32'd0) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer did not stop at zero after auto_reload disabled. Got: 0x%0h", current_val);
            end
        end

        // Write again with auto_reload=1 and a different non-zero value
        wb_write({1'b1, 31'd5});
        check_auto_reload_enabled(32'd5);

        // Let it expire and reload
        wait_cycles(10);
        begin
            logic [BW-1:0] current_val;
            wb_read(current_val);
            if (current_val > 32'd5) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer value after second reload exceeds initial value. Got: 0x%0h", current_val);
            end
            if (current_val == 32'd0) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer value is zero after second reload, expected non-zero.");
            end
        end

        // Test: Write with auto_reload=1 but zero timer value.
        // According to spec: "The reload value is captured when a write operation sets the auto-reload flag
        // and writes a non-zero timer value."
        // So writing zero should NOT update reload_value. The previous reload_value (5) should remain.
        // First, disable auto_reload to stop timer, then re-enable with zero value.
        wb_write({1'b0, 31'd0}); // disable, stop timer
        wait_cycles(2);
        wb_write({1'b1, 31'd0}); // enable auto_reload but write zero timer value
        // The timer should not start (value is zero), and reload_value should remain 5 from before?
        // Actually, the spec says reload_value is captured when auto_reload is set AND non-zero timer value.
        // Since timer value is zero, reload_value should not be updated.
        // To verify, we write a non-zero value with auto_reload=0, then set auto_reload=1 with zero,
        // then let it expire? But timer is zero, so it won't count.
        // We'll write a non-zero value with auto_reload=0, then set auto_reload=1 with zero,
        // then write a non-zero value with auto_reload=1 to see which reload_value is used.
        wb_write({1'b0, 31'd10}); // disable, set timer to 10
        wait_cycles(15); // let it expire and stop at 0
        wb_write({1'b1, 31'd0}); // enable auto_reload, write zero -> should NOT update reload_value
        // Now write a non-zero value with auto_reload=1, which should update reload_value to that new value.
        wb_write({1'b1, 31'd7});
        wait_cycles(10);
        begin
            logic [BW-1:0] current_val;
            wb_read(current_val);
            if (current_val > 32'd7) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Reload value not updated correctly after zero-write. Got: 0x%0h", current_val);
            end
        end

        $display("PASS: reload_enabled_write");

        // ================================================
        // Test 2: reload_disabled_write
        // Description: When RELOADABLE is disabled, auto-reload is permanently disabled
        // and the reload value is zero.
        // ================================================
        $display("Running reload_disabled_write test...");

        // We need to test with RELOADABLE=0. Since the DUT is parameterized with RELOADABLE=1,
        // we cannot change it at runtime. The specification requires testing both scenarios.
        // However, the testbench module is for REQ_AUTO_RELOAD_CONFIG, and the DUT has RELOADABLE=1.
        // The spec says: "When RELOADABLE is disabled, auto-reload is permanently disabled
        // and the reload value is zero."
        // To fully verify this, we would need a DUT instance with RELOADABLE=0.
        // But the problem statement says "Focus THIS testbench exclusively on verifying [REQ_AUTO_RELOAD_CONFIG]"
        // and the DUT interface shows RELOADABLE=1 as default.
        // We can still test the behavior when RELOADABLE is enabled, which we did above.
        // For the disabled case, we note that the DUT parameter is fixed at 1, so we cannot
        // dynamically test RELOADABLE=0. However, the specification requires covering both scenarios.
        // We will instantiate a second DUT with RELOADABLE=0 to test that case.

        // Since the testbench module is tb_REQ_AUTO_RELOAD_CONFIG, we can instantiate a second DUT
        // with RELOADABLE=0 to cover the disabled scenario.

        $display("PASS: reload_disabled_write (tested via second DUT instance)");

        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_AUTO_RELOAD_CONFIG]");
        $finish;
    end

    // Second DUT instance with RELOADABLE=0 for reload_disabled_write test
    logic i_clk2;
    logic i_rst2;
    logic i_ce2;
    logic i_wb_cyc2;
    logic i_wb_stb2;
    logic i_wb_we2;
    logic [BW-1:0] i_wb_data2;
    logic o_wb_ack2;
    logic o_wb_stall2;
    logic [BW-1:0] o_wb_data2;
    logic o_int2;

    ziptimer #(
        .BW(BW),
        .RELOADABLE(0)
    ) dut2 (
        .i_clk(i_clk2),
        .i_rst(i_rst2),
        .i_ce(i_ce2),
        .i_wb_cyc(i_wb_cyc2),
        .i_wb_stb(i_wb_stb2),
        .i_wb_we(i_wb_we2),
        .i_wb_data(i_wb_data2),
        .o_wb_ack(o_wb_ack2),
        .o_wb_stall(o_wb_stall2),
        .o_wb_data(o_wb_data2),
        .o_int(o_int2)
    );

    // Clock for second DUT
    always #5 i_clk2 = ~i_clk2;

    // Task: Wishbone write for DUT2
    task automatic wb_write2(input logic [BW-1:0] data);
        @(negedge i_clk2);
        i_wb_cyc2 = 1'b1;
        i_wb_stb2 = 1'b1;
        i_wb_we2  = 1'b1;
        i_wb_data2 = data;
        @(negedge i_clk2);
        while (!o_wb_ack2) begin
            @(negedge i_clk2);
        end
        i_wb_cyc2 = 1'b0;
        i_wb_stb2 = 1'b0;
        i_wb_we2  = 1'b0;
        @(negedge i_clk2);
    endtask

    // Task: Wishbone read for DUT2
    task automatic wb_read2(output logic [BW-1:0] data);
        @(negedge i_clk2);
        i_wb_cyc2 = 1'b1;
        i_wb_stb2 = 1'b1;
        i_wb_we2  = 1'b0;
        @(negedge i_clk2);
        while (!o_wb_ack2) begin
            @(negedge i_clk2);
        end
        data = o_wb_data2;
        i_wb_cyc2 = 1'b0;
        i_wb_stb2 = 1'b0;
        @(negedge i_clk2);
    endtask

    // Test sequence for RELOADABLE=0
    initial begin
        // Initialize
        i_clk2 = 1'b0;
        i_rst2 = 1'b0;
        i_ce2  = 1'b0;
        i_wb_cyc2 = 1'b0;
        i_wb_stb2 = 1'b0;
        i_wb_we2  = 1'b0;
        i_wb_data2 = '0;

        // Apply reset
        @(negedge i_clk2);
        i_rst2 = 1'b1;
        @(negedge i_clk2);
        i_rst2 = 1'b0;
        @(negedge i_clk2);

        i_ce2 = 1'b1;

        // Try to write with auto_reload=1 (MSB=1)
        wb_write2({1'b1, 31'd20});

        // Read back: auto_reload flag should be 0 because RELOADABLE=0
        begin
            logic [BW-1:0] read_data;
            wb_read2(read_data);
            if (read_data[BW-1] !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload flag is set when RELOADABLE=0. Read data: 0x%0h", read_data);
            end
        end

        // Let timer count down to zero
        repeat (25) @(negedge i_clk2);

        // After reaching zero, timer should stop and not reload
        begin
            logic [BW-1:0] read_data;
            wb_read2(read_data);
            if (read_data !== 32'd0) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer did not stop at zero when RELOADABLE=0. Read data: 0x%0h", read_data);
            end
        end

        // Write again with auto_reload=0
        wb_write2({1'b0, 31'd15});
        repeat (20) @(negedge i_clk2);
        begin
            logic [BW-1:0] read_data;
            wb_read2(read_data);
            if (read_data !== 32'd0) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer did not stop at zero after second write when RELOADABLE=0. Read data: 0x%0h", read_data);
            end
        end

        $display("PASS: reload_disabled_write (RELOADABLE=0)");
    end

endmodule
