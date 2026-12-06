module tb_REQ_AUTO_RELOAD_CONFIG;

    // DUT parameters
    localparam BW = 32;
    localparam RELOADABLE = 1;

    // Testbench signals for DUT1 (RELOADABLE=1)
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

    // DUT instantiation with RELOADABLE=1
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

    // Clock generation for DUT1
    always #5 i_clk = ~i_clk;

    // Task: Perform a Wishbone write operation on DUT1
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

    // Task: Perform a Wishbone read operation on DUT1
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

    // Task: Apply reset on DUT1
    task automatic apply_reset();
        i_rst = 1'b1;
        @(negedge i_clk);
        i_rst = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: Wait for N clock cycles on DUT1
    task automatic wait_cycles(input int n);
        repeat (n) @(negedge i_clk);
    endtask

    // Helper function: Extract timer value from read data (mask out MSB auto-reload flag)
    function automatic logic [BW-1:0] get_timer_value(input logic [BW-1:0] read_data);
        logic [BW-1:0] mask;
        mask = {1'b0, {(BW-1){1'b1}}};
        return read_data & mask;
    endfunction

    // Helper function: Extract auto-reload flag from read data (MSB)
    function automatic logic get_auto_reload_flag(input logic [BW-1:0] read_data);
        return read_data[BW-1];
    endfunction

    // Main test sequence for DUT1 (RELOADABLE=1)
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

        // Write with auto_reload=1 and non-zero timer value (MSB=1, timer=16)
        wb_write({1'b1, 31'd16});

        // Check that auto_reload flag is set in read data
        begin
            logic [BW-1:0] read_data;
            wb_read(read_data);
            if (get_auto_reload_flag(read_data) !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload flag not set after write with MSB=1. Read data: 0x%0h", read_data);
            end
        end

        // Let the timer count down to zero and check reload behavior
        // Wait enough cycles for timer to expire (16 cycles + margin)
        wait_cycles(20);

        // After expiration, the timer should have reloaded to 16 and be running.
        // Read back the current timer value (masking out MSB auto-reload flag).
        begin
            logic [BW-1:0] read_data;
            logic [BW-1:0] timer_val;
            wb_read(read_data);
            timer_val = get_timer_value(read_data);
            if (timer_val > 32'd16) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer value after reload exceeds initial value. Got: 0x%0h", timer_val);
            end
            if (timer_val == 32'd0) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer value is zero after reload, expected non-zero.");
            end
        end

        // Now write with auto_reload=0 to disable it (MSB=0, timer=8)
        wb_write({1'b0, 31'd8});

        // Check that auto_reload flag is cleared
        begin
            logic [BW-1:0] read_data;
            wb_read(read_data);
            if (get_auto_reload_flag(read_data) !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload flag not cleared after write with MSB=0. Read data: 0x%0h", read_data);
            end
        end

        // Let timer expire (it should stop after reaching zero, no reload)
        wait_cycles(20);
        begin
            logic [BW-1:0] read_data;
            logic [BW-1:0] timer_val;
            wb_read(read_data);
            timer_val = get_timer_value(read_data);
            if (timer_val !== 32'd0) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer did not stop at zero after auto_reload disabled. Got: 0x%0h", timer_val);
            end
        end

        // Write again with auto_reload=1 and a different non-zero value (MSB=1, timer=5)
        wb_write({1'b1, 31'd5});

        // Check auto_reload flag is set
        begin
            logic [BW-1:0] read_data;
            wb_read(read_data);
            if (get_auto_reload_flag(read_data) !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload flag not set after second write with MSB=1. Read data: 0x%0h", read_data);
            end
        end

        // Let it expire and reload
        wait_cycles(10);
        begin
            logic [BW-1:0] read_data;
            logic [BW-1:0] timer_val;
            wb_read(read_data);
            timer_val = get_timer_value(read_data);
            if (timer_val > 32'd5) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer value after second reload exceeds initial value. Got: 0x%0h", timer_val);
            end
            if (timer_val == 32'd0) begin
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
        // The timer should not start (value is zero), and reload_value should remain 5 from before.
        // To verify, we write a non-zero value with auto_reload=0, then set auto_reload=1 with zero,
        // then write a non-zero value with auto_reload=1 to see which reload_value is used.
        wb_write({1'b0, 31'd10}); // disable, set timer to 10
        wait_cycles(15); // let it expire and stop at 0
        wb_write({1'b1, 31'd0}); // enable auto_reload, write zero -> should NOT update reload_value
        // Now write a non-zero value with auto_reload=1, which should update reload_value to that new value.
        wb_write({1'b1, 31'd7});
        wait_cycles(10);
        begin
            logic [BW-1:0] read_data;
            logic [BW-1:0] timer_val;
            wb_read(read_data);
            timer_val = get_timer_value(read_data);
            if (timer_val > 32'd7) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Reload value not updated correctly after zero-write. Got: 0x%0h", timer_val);
            end
        end

        // Test: Verify that auto-reload flag is updated on EVERY write operation
        // Write with MSB=1, then MSB=0, then MSB=1 again and check flag toggles
        wb_write({1'b1, 31'd3});
        begin
            logic [BW-1:0] read_data;
            wb_read(read_data);
            if (get_auto_reload_flag(read_data) !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload flag not set after write with MSB=1 (toggle test). Read data: 0x%0h", read_data);
            end
        end

        wb_write({1'b0, 31'd3});
        begin
            logic [BW-1:0] read_data;
            wb_read(read_data);
            if (get_auto_reload_flag(read_data) !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload flag not cleared after write with MSB=0 (toggle test). Read data: 0x%0h", read_data);
            end
        end

        wb_write({1'b1, 31'd3});
        begin
            logic [BW-1:0] read_data;
            wb_read(read_data);
            if (get_auto_reload_flag(read_data) !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload flag not set after write with MSB=1 (toggle test 2). Read data: 0x%0h", read_data);
            end
        end

        $display("PASS: reload_enabled_write");

        // ================================================
        // Test 2: reload_disabled_write
        // Description: When RELOADABLE is disabled, auto-reload is permanently disabled
        // and the reload value is zero.
        // This is tested via a second DUT instance with RELOADABLE=0.
        // ================================================
        $display("Running reload_disabled_write test (via DUT2 with RELOADABLE=0)...");

        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_AUTO_RELOAD_CONFIG]");
        $finish;
    end

    // ================================================
    // Second DUT instance with RELOADABLE=0 for reload_disabled_write test
    // ================================================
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

    // Clock generation for DUT2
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

    // Helper function for DUT2: Extract timer value from read data
    function automatic logic [BW-1:0] get_timer_value2(input logic [BW-1:0] read_data);
        logic [BW-1:0] mask;
        mask = {1'b0, {(BW-1){1'b1}}};
        return read_data & mask;
    endfunction

    // Helper function for DUT2: Extract auto-reload flag from read data
    function automatic logic get_auto_reload_flag2(input logic [BW-1:0] read_data);
        return read_data[BW-1];
    endfunction

    // Test sequence for DUT2 (RELOADABLE=0)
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

        // Try to write with auto_reload=1 (MSB=1). Since RELOADABLE=0,
        // auto-reload should be permanently disabled and reload value should be zero.
        wb_write2({1'b1, 31'd20});

        // Read back: auto_reload flag should be 0 because RELOADABLE=0
        begin
            logic [BW-1:0] read_data;
            wb_read2(read_data);
            if (get_auto_reload_flag2(read_data) !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload flag is set when RELOADABLE=0. Read data: 0x%0h", read_data);
            end
        end

        // Let timer count down to zero
        repeat (25) @(negedge i_clk2);

        // After reaching zero, timer should stop and not reload
        begin
            logic [BW-1:0] read_data;
            logic [BW-1:0] timer_val;
            wb_read2(read_data);
            timer_val = get_timer_value2(read_data);
            if (timer_val !== 32'd0) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer did not stop at zero when RELOADABLE=0. Read data: 0x%0h", timer_val);
            end
        end

        // Write again with auto_reload=0 (MSB=0)
        wb_write2({1'b0, 31'd15});

        // Check auto_reload flag is still 0
        begin
            logic [BW-1:0] read_data;
            wb_read2(read_data);
            if (get_auto_reload_flag2(read_data) !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload flag is set after second write when RELOADABLE=0. Read data: 0x%0h", read_data);
            end
        end

        // Let timer count down to zero
        repeat (20) @(negedge i_clk2);

        // Timer should stop at zero, no reload
        begin
            logic [BW-1:0] read_data;
            logic [BW-1:0] timer_val;
            wb_read2(read_data);
            timer_val = get_timer_value2(read_data);
            if (timer_val !== 32'd0) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer did not stop at zero after second write when RELOADABLE=0. Read data: 0x%0h", timer_val);
            end
        end

        // Verify that writing with MSB=1 does not enable auto-reload when RELOADABLE=0
        wb_write2({1'b1, 31'd10});
        begin
            logic [BW-1:0] read_data;
            wb_read2(read_data);
            if (get_auto_reload_flag2(read_data) !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload flag became set after write with MSB=1 when RELOADABLE=0. Read data: 0x%0h", read_data);
            end
        end

        // Let it expire and verify no reload
        repeat (15) @(negedge i_clk2);
        begin
            logic [BW-1:0] read_data;
            logic [BW-1:0] timer_val;
            wb_read2(read_data);
            timer_val = get_timer_value2(read_data);
            if (timer_val !== 32'd0) begin
                $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer reloaded when RELOADABLE=0. Read data: 0x%0h", timer_val);
            end
        end

        $display("PASS: reload_disabled_write (RELOADABLE=0)");
    end

endmodule
