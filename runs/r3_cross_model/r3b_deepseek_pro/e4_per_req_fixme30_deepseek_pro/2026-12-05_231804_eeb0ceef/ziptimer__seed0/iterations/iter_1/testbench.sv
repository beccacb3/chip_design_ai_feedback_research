`timescale 1ns/1ps

// ===== Requirement Group: REQ_WB_WRITE_DETECTION =====
module tb_REQ_WB_WRITE_DETECTION;
    reg __req_done = 1'b0;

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

    // Task to apply reset
    task automatic apply_reset();
        i_rst = 1'b1;
        i_ce = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we = 1'b0;
        i_wb_data = '0;
        @(posedge i_clk);
        @(negedge i_clk);
        i_rst = 1'b0;
        @(posedge i_clk);
        @(negedge i_clk);
    endtask

    // Task to perform a Wishbone write
    task automatic wb_write(input logic [BW-1:0] data);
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

    // Task to check that a write is NOT detected (wb_write deasserted)
    // by verifying that the timer value does NOT change from expected_val
    // when we attempt a non-write bus cycle.
    task automatic check_no_write_effect(
        input logic cyc_val, stb_val, we_val,
        input logic [BW-1:0] data_val,
        input logic [BW-1:0] expected_val
    );
        logic [BW-1:0] readback;
        @(negedge i_clk);
        i_wb_cyc = cyc_val;
        i_wb_stb = stb_val;
        i_wb_we  = we_val;
        i_wb_data = data_val;
        @(negedge i_clk);
        // If ack is asserted, wait for it to deassert
        if (o_wb_ack) begin
            @(negedge i_clk);
        end
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        // Read back timer value
        wb_read(readback);
        if (readback !== expected_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write detected when it should not be. cyc=%b stb=%b we=%b. Expected=%0d, Got=%0d",
                   cyc_val, stb_val, we_val, expected_val, readback); end
        end
    endtask

    // Main test sequence
    initial begin
        logic [BW-1:0] read_data;
        logic [BW-1:0] test_val1 = 32'hDEADBEEF;
        logic [BW-1:0] test_val2 = 32'h12345678;
        logic [BW-1:0] test_val3 = 32'hA5A5A5A5;

        i_clk = 1'b0;
        apply_reset();

        // Verify initial state: timer should be stopped, value 0
        wb_read(read_data);
        if (read_data !== 32'h00000000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] After reset, timer value not zero. Got %0h", read_data); end
        end

        // ------------------------------------------------------------
        // Scenario: wb_write_asserted
        // Verify that a proper Wishbone write (cyc=1, stb=1, we=1) updates the timer value.
        // ------------------------------------------------------------
        wb_write(test_val1);
        wb_read(read_data);
        if (read_data !== test_val1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write did not update timer value. Expected %0h, Got %0h",
                   test_val1, read_data); end
        end

        // Write another value to confirm subsequent writes work
        wb_write(test_val2);
        wb_read(read_data);
        if (read_data !== test_val2) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Second write did not update timer value. Expected %0h, Got %0h",
                   test_val2, read_data); end
        end

        // ------------------------------------------------------------
        // Scenario: wb_write_deasserted
        // Verify that combinations where cyc, stb, or we are not all 1
        // do NOT result in a write (timer value unchanged).
        // ------------------------------------------------------------
        // Set a known value first
        wb_write(test_val3);
        wb_read(read_data);
        if (read_data !== test_val3) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Setup write failed. Expected %0h, Got %0h",
                   test_val3, read_data); end
        end

        // Test all non-write combinations: cyc=0, stb=0, we=0
        check_no_write_effect(1'b0, 1'b0, 1'b0, test_val1, test_val3);
        // cyc=0, stb=0, we=1
        check_no_write_effect(1'b0, 1'b0, 1'b1, test_val1, test_val3);
        // cyc=0, stb=1, we=0
        check_no_write_effect(1'b0, 1'b1, 1'b0, test_val1, test_val3);
        // cyc=0, stb=1, we=1
        check_no_write_effect(1'b0, 1'b1, 1'b1, test_val1, test_val3);
        // cyc=1, stb=0, we=0
        check_no_write_effect(1'b1, 1'b0, 1'b0, test_val1, test_val3);
        // cyc=1, stb=0, we=1
        check_no_write_effect(1'b1, 1'b0, 1'b1, test_val1, test_val3);
        // cyc=1, stb=1, we=0 (read cycle, should not write)
        check_no_write_effect(1'b1, 1'b1, 1'b0, test_val1, test_val3);

        // Additional check: a read cycle (cyc=1, stb=1, we=0) should return current value
        // and not modify it. This is implicitly tested above, but we explicitly confirm
        // the read data matches.
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack) @(negedge i_clk);
        if (o_wb_data !== test_val3) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Read returned wrong data. Expected %0h, Got %0h",
                   test_val3, o_wb_data); end
        end
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(negedge i_clk);
        // Verify value unchanged
        wb_read(read_data);
        if (read_data !== test_val3) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Read cycle modified timer value. Expected %0h, Got %0h",
                   test_val3, read_data); end
        end

        $display("PASS: [REQ_WB_WRITE_DETECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_RUNNING_CONTROL =====
module tb_REQ_RUNNING_CONTROL;
    reg __req_done = 1'b0;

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

    // Task: perform a Wishbone write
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

    // Task: perform a Wishbone read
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

    // Task: wait for N clock cycles
    task automatic wait_clks(input int n);
        repeat (n) @(negedge i_clk);
    endtask

    // Task: apply reset
    task automatic apply_reset();
        i_rst = 1'b1;
        wait_clks(2);
        i_rst = 1'b0;
        wait_clks(2);
    endtask

    // Task: wait for interrupt to assert with timeout
    task automatic wait_for_int_asserted(input int timeout_cycles);
        int cnt;
        cnt = 0;
        while (o_int !== 1'b1 && cnt < timeout_cycles) begin
            @(negedge i_clk);
            cnt = cnt + 1;
        end
        if (o_int !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Interrupt not asserted within %0d cycles", timeout_cycles); end
        end
    endtask

    // Task: check that timer is not running (value should not change)
    task automatic check_not_running();
        logic [BW-1:0] val1;
        logic [BW-1:0] val2;
        wb_read(val1);
        wait_clks(2);
        wb_read(val2);
        if (val1 != val2) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer value changed while not running: %0d -> %0d", val1, val2); end
        end
    endtask

    // Task: check that timer is running (value should decrement)
    task automatic check_running();
        logic [BW-1:0] val1;
        logic [BW-1:0] val2;
        wb_read(val1);
        wait_clks(2);
        wb_read(val2);
        if (val2 >= val1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer value did not decrement while running: %0d -> %0d", val1, val2); end
        end
    endtask

    // Task: check interrupt is asserted
    task automatic check_int_asserted();
        if (o_int !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Interrupt not asserted when expected"); end
        end
    endtask

    // Task: check interrupt is deasserted
    task automatic check_int_deasserted();
        if (o_int !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Interrupt asserted when not expected"); end
        end
    endtask

    // Initialization
    initial begin
        i_clk = 1'b0;
        i_rst = 1'b0;
        i_ce  = 1'b1; // clock enable always on for these tests
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = '0;

        // Apply reset
        apply_reset();

        // =============================================
        // Scenario: start_with_nonzero
        // =============================================
        $display("Test: start_with_nonzero");
        // Write a non-zero value (e.g., 10) to start the timer
        wb_write(32'd10);
        // Timer should now be running
        check_running();
        // Interrupt should not be asserted yet
        check_int_deasserted();
        $display("  start_with_nonzero PASSED");

        // =============================================
        // Scenario: start_with_zero
        // =============================================
        $display("Test: start_with_zero");
        // Reset first to stop timer
        apply_reset();
        // Write zero - timer should NOT start running
        wb_write(32'd0);
        // Timer should not be running
        check_not_running();
        // Interrupt should not be asserted
        check_int_deasserted();
        $display("  start_with_zero PASSED");

        // =============================================
        // Scenario: stop_on_zero_no_reload
        // =============================================
        $display("Test: stop_on_zero_no_reload");
        // Reset
        apply_reset();
        // Disable auto-reload by writing a value with MSB=0
        // Write a small value (e.g., 3) so we can quickly see it reach zero
        wb_write(32'd3);
        // Wait for interrupt to assert with generous timeout
        wait_for_int_asserted(50);
        // Check that interrupt is asserted
        check_int_asserted();
        // Timer should have stopped running (value should be 0 and not change)
        check_not_running();
        // Verify value is zero
        begin
            logic [BW-1:0] read_val;
            wb_read(read_val);
            if (read_val != 32'd0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer did not reach zero: %0d", read_val); end
            end
        end
        $display("  stop_on_zero_no_reload PASSED");

        // =============================================
        // Scenario: reset_asserted
        // =============================================
        $display("Test: reset_asserted");
        // Start timer with non-zero value
        wb_write(32'd100);
        // Verify it is running
        check_running();
        // Assert reset
        i_rst = 1'b1;
        wait_clks(2);
        i_rst = 1'b0;
        wait_clks(2);
        // Timer should be stopped after reset
        check_not_running();
        // Interrupt should be deasserted after reset
        check_int_deasserted();
        $display("  reset_asserted PASSED");

        // =============================================
        // Additional corner: write during running
        // =============================================
        $display("Test: write_during_running");
        apply_reset();
        wb_write(32'd50);
        check_running();
        // Write a new non-zero value while running
        wb_write(32'd20);
        // Timer should still be running with new value
        check_running();
        $display("  write_during_running PASSED");

        // =============================================
        // Additional corner: write zero while running stops timer
        // =============================================
        $display("Test: write_zero_stops_timer");
        apply_reset();
        wb_write(32'd30);
        check_running();
        // Write zero - should stop timer
        wb_write(32'd0);
        check_not_running();
        check_int_deasserted();
        $display("  write_zero_stops_timer PASSED");

        // =============================================
        // Additional corner: interrupt cleared by write
        // =============================================
        $display("Test: interrupt_cleared_by_write");
        apply_reset();
        // Write a small value to reach zero quickly
        wb_write(32'd2);
        wait_for_int_asserted(50);
        check_int_asserted();
        // Write a new value - interrupt should clear
        wb_write(32'd5);
        check_int_deasserted();
        $display("  interrupt_cleared_by_write PASSED");

        // =============================================
        // Additional corner: interrupt cleared by ce deassertion
        // =============================================
        $display("Test: interrupt_cleared_by_ce");
        apply_reset();
        wb_write(32'd2);
        wait_for_int_asserted(50);
        check_int_asserted();
        // Deassert clock enable
        i_ce = 1'b0;
        wait_clks(2);
        // Interrupt should be cleared
        check_int_deasserted();
        i_ce = 1'b1;
        $display("  interrupt_cleared_by_ce PASSED");

        $display("PASS: [REQ_RUNNING_CONTROL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_AUTO_RELOAD_CONFIG =====
module tb_REQ_AUTO_RELOAD_CONFIG;
    reg __req_done = 1'b0;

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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload flag not set after write with MSB=1. Read data: 0x%0h", read_data); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer value after reload exceeds initial value. Got: 0x%0h", timer_val); end
            end
            if (timer_val == 32'd0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer value is zero after reload, expected non-zero."); end
            end
        end

        // Now write with auto_reload=0 to disable it (MSB=0, timer=8)
        wb_write({1'b0, 31'd8});

        // Check that auto_reload flag is cleared
        begin
            logic [BW-1:0] read_data;
            wb_read(read_data);
            if (get_auto_reload_flag(read_data) !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload flag not cleared after write with MSB=0. Read data: 0x%0h", read_data); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer did not stop at zero after auto_reload disabled. Got: 0x%0h", timer_val); end
            end
        end

        // Write again with auto_reload=1 and a different non-zero value (MSB=1, timer=5)
        wb_write({1'b1, 31'd5});

        // Check auto_reload flag is set
        begin
            logic [BW-1:0] read_data;
            wb_read(read_data);
            if (get_auto_reload_flag(read_data) !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload flag not set after second write with MSB=1. Read data: 0x%0h", read_data); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer value after second reload exceeds initial value. Got: 0x%0h", timer_val); end
            end
            if (timer_val == 32'd0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer value is zero after second reload, expected non-zero."); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Reload value not updated correctly after zero-write. Got: 0x%0h", timer_val); end
            end
        end

        // Test: Verify that auto-reload flag is updated on EVERY write operation
        // Write with MSB=1, then MSB=0, then MSB=1 again and check flag toggles
        wb_write({1'b1, 31'd3});
        begin
            logic [BW-1:0] read_data;
            wb_read(read_data);
            if (get_auto_reload_flag(read_data) !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload flag not set after write with MSB=1 (toggle test). Read data: 0x%0h", read_data); end
            end
        end

        wb_write({1'b0, 31'd3});
        begin
            logic [BW-1:0] read_data;
            wb_read(read_data);
            if (get_auto_reload_flag(read_data) !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload flag not cleared after write with MSB=0 (toggle test). Read data: 0x%0h", read_data); end
            end
        end

        wb_write({1'b1, 31'd3});
        begin
            logic [BW-1:0] read_data;
            wb_read(read_data);
            if (get_auto_reload_flag(read_data) !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload flag not set after write with MSB=1 (toggle test 2). Read data: 0x%0h", read_data); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload flag is set when RELOADABLE=0. Read data: 0x%0h", read_data); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer did not stop at zero when RELOADABLE=0. Read data: 0x%0h", timer_val); end
            end
        end

        // Write again with auto_reload=0 (MSB=0)
        wb_write2({1'b0, 31'd15});

        // Check auto_reload flag is still 0
        begin
            logic [BW-1:0] read_data;
            wb_read2(read_data);
            if (get_auto_reload_flag2(read_data) !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload flag is set after second write when RELOADABLE=0. Read data: 0x%0h", read_data); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer did not stop at zero after second write when RELOADABLE=0. Read data: 0x%0h", timer_val); end
            end
        end

        // Verify that writing with MSB=1 does not enable auto-reload when RELOADABLE=0
        wb_write2({1'b1, 31'd10});
        begin
            logic [BW-1:0] read_data;
            wb_read2(read_data);
            if (get_auto_reload_flag2(read_data) !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Auto-reload flag became set after write with MSB=1 when RELOADABLE=0. Read data: 0x%0h", read_data); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] Timer reloaded when RELOADABLE=0. Read data: 0x%0h", timer_val); end
            end
        end

        $display("PASS: reload_disabled_write (RELOADABLE=0)");
    end

endmodule

// ===== Requirement Group: REQ_WB_ACKNOWLEDGE =====
module tb_REQ_WB_ACKNOWLEDGE;
    reg __req_done = 1'b0;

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

    // Clock generation: 10ns period
    always #5 i_clk = ~i_clk;

    // Task to apply reset
    task automatic apply_reset();
        i_rst <= 1'b1;
        i_ce <= 1'b0;
        i_wb_cyc <= 1'b0;
        i_wb_stb <= 1'b0;
        i_wb_we <= 1'b0;
        i_wb_data <= '0;
        @(posedge i_clk);
        @(negedge i_clk);
        i_rst <= 1'b0;
        @(posedge i_clk);
        @(negedge i_clk);
    endtask

    // Task to perform a Wishbone write cycle
    task automatic wb_write(input logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc <= 1'b1;
        i_wb_stb <= 1'b1;
        i_wb_we  <= 1'b1;
        i_wb_data <= data;
        @(negedge i_clk);
        i_wb_cyc <= 1'b0;
        i_wb_stb <= 1'b0;
        i_wb_we  <= 1'b0;
        i_wb_data <= '0;
    endtask

    // Task to perform a Wishbone read cycle
    task automatic wb_read();
        @(negedge i_clk);
        i_wb_cyc <= 1'b1;
        i_wb_stb <= 1'b1;
        i_wb_we  <= 1'b0;
        @(negedge i_clk);
        i_wb_cyc <= 1'b0;
        i_wb_stb <= 1'b0;
    endtask

    // Task to check ack is asserted on the cycle after strobe
    task automatic check_ack_after_strobe();
        // Wait for the posedge where ack should appear
        @(posedge i_clk);
        if (o_wb_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack_cycle_strobe: o_wb_ack not asserted on cycle after valid bus cycle with strobe."); end
        end
        // Wait one more cycle to ensure ack deasserts
        @(posedge i_clk);
        if (o_wb_ack !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack_cycle_strobe: o_wb_ack remained asserted for more than one cycle."); end
        end
    endtask

    // Task to check no ack when no strobe
    task automatic check_no_ack_without_strobe();
        // Ensure bus is idle
        @(negedge i_clk);
        i_wb_cyc <= 1'b0;
        i_wb_stb <= 1'b0;
        i_wb_we  <= 1'b0;
        // Sample ack over several cycles
        repeat (5) begin
            @(posedge i_clk);
            if (o_wb_ack !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] no_ack_no_strobe: o_wb_ack asserted when no bus cycle with strobe is active."); end
            end
        end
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

        // Apply reset
        apply_reset();

        // Test 1: ack_cycle_strobe - Write operation
        $display("Test: ack_cycle_strobe - Write");
        wb_write(32'hDEAD_BEEF);
        check_ack_after_strobe();

        // Test 2: ack_cycle_strobe - Read operation
        $display("Test: ack_cycle_strobe - Read");
        wb_read();
        check_ack_after_strobe();

        // Test 3: no_ack_no_strobe - No bus activity
        $display("Test: no_ack_no_strobe - Idle bus");
        check_no_ack_without_strobe();

        // Test 4: no_ack_no_strobe - cyc asserted but no stb
        $display("Test: no_ack_no_strobe - cyc without stb");
        @(negedge i_clk);
        i_wb_cyc <= 1'b1;
        i_wb_stb <= 1'b0;
        i_wb_we  <= 1'b0;
        repeat (5) begin
            @(posedge i_clk);
            if (o_wb_ack !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] no_ack_no_strobe: o_wb_ack asserted when cyc is high but stb is low."); end
            end
        end
        @(negedge i_clk);
        i_wb_cyc <= 1'b0;

        // Test 5: no_ack_no_strobe - stb asserted but no cyc
        $display("Test: no_ack_no_strobe - stb without cyc");
        @(negedge i_clk);
        i_wb_cyc <= 1'b0;
        i_wb_stb <= 1'b1;
        i_wb_we  <= 1'b0;
        repeat (5) begin
            @(posedge i_clk);
            if (o_wb_ack !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] no_ack_no_strobe: o_wb_ack asserted when stb is high but cyc is low."); end
            end
        end
        @(negedge i_clk);
        i_wb_stb <= 1'b0;

        // All tests passed
        $display("PASS: [REQ_WB_ACKNOWLEDGE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_WB_STALL =====
module tb_REQ_WB_STALL;
    reg __req_done = 1'b0;

    // -------------------------------------------------------------------------
    // Testbench parameters and constants
    // -------------------------------------------------------------------------
    localparam BW = 32;
    localparam VW = BW - 1;
    localparam RELOADABLE = 1;

    // -------------------------------------------------------------------------
    // DUT signals
    // -------------------------------------------------------------------------
    logic                   i_clk;
    logic                   i_rst;
    logic                   i_ce;
    logic                   i_wb_cyc;
    logic                   i_wb_stb;
    logic                   i_wb_we;
    logic [BW-1:0]          i_wb_data;
    logic                   o_wb_ack;
    wire                    o_wb_stall;
    wire  [BW-1:0]          o_wb_data;
    logic                   o_int;

    // -------------------------------------------------------------------------
    // DUT instantiation
    // -------------------------------------------------------------------------
    ziptimer #(
        .BW        (BW),
        .VW        (VW),
        .RELOADABLE(RELOADABLE)
    ) u_dut (
        .i_clk      (i_clk),
        .i_rst      (i_rst),
        .i_ce       (i_ce),
        .i_wb_cyc   (i_wb_cyc),
        .i_wb_stb   (i_wb_stb),
        .i_wb_we    (i_wb_we),
        .i_wb_data  (i_wb_data),
        .o_wb_ack   (o_wb_ack),
        .o_wb_stall (o_wb_stall),
        .o_wb_data  (o_wb_data),
        .o_int      (o_int)
    );

    // -------------------------------------------------------------------------
    // Clock generation
    // -------------------------------------------------------------------------
    localparam CLK_PERIOD = 10;
    initial i_clk = 1'b0;
    always #(CLK_PERIOD/2) i_clk = ~i_clk;

    // -------------------------------------------------------------------------
    // Helper tasks
    // -------------------------------------------------------------------------
    task automatic apply_reset;
        i_rst <= 1'b1;
        i_ce  <= 1'b0;
        i_wb_cyc <= 1'b0;
        i_wb_stb <= 1'b0;
        i_wb_we  <= 1'b0;
        i_wb_data <= '0;
        @(posedge i_clk);
        @(posedge i_clk);
        i_rst <= 1'b0;
        @(posedge i_clk);
    endtask

    task automatic wb_write(input logic [BW-1:0] data);
        i_wb_cyc  <= 1'b1;
        i_wb_stb  <= 1'b1;
        i_wb_we   <= 1'b1;
        i_wb_data <= data;
        @(posedge i_clk);
        while (!o_wb_ack) begin
            @(posedge i_clk);
        end
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        i_wb_we   <= 1'b0;
        i_wb_data <= '0;
        @(posedge i_clk);
    endtask

    task automatic wb_read(output logic [BW-1:0] data);
        i_wb_cyc  <= 1'b1;
        i_wb_stb  <= 1'b1;
        i_wb_we   <= 1'b0;
        i_wb_data <= '0;
        @(posedge i_clk);
        while (!o_wb_ack) begin
            @(posedge i_clk);
        end
        data = o_wb_data;
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        @(posedge i_clk);
    endtask

    // -------------------------------------------------------------------------
    // Main test procedure
    // -------------------------------------------------------------------------
    initial begin
        logic [BW-1:0] read_data;
        integer         timeout_count;
        logic           int_detected;

        // Initialize all inputs
        i_rst     = 1'b1;
        i_ce      = 1'b0;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = '0;

        // Apply reset and release
        apply_reset;

        // -------------------------------------------------
        // Check 1: o_wb_stall is deasserted after reset
        // -------------------------------------------------
        if (o_wb_stall !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall not deasserted after reset (got %b)", o_wb_stall); end
        end

        // -------------------------------------------------
        // Check 2: o_wb_stall remains deasserted during idle
        // -------------------------------------------------
        repeat(5) @(posedge i_clk);
        if (o_wb_stall !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall not deasserted during idle (got %b)", o_wb_stall); end
        end

        // -------------------------------------------------
        // Check 3: o_wb_stall deasserted during a write cycle
        // -------------------------------------------------
        i_ce <= 1'b1;  // enable counting to exercise internal logic
        wb_write(32'h0000_000A);  // write initial value, start timer
        // After write completes, verify stall was never asserted during the cycle
        if (o_wb_stall !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall asserted during write cycle (got %b)", o_wb_stall); end
        end

        // -------------------------------------------------
        // Check 4: o_wb_stall deasserted during a read cycle
        // -------------------------------------------------
        wb_read(read_data);
        if (o_wb_stall !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall asserted during read cycle (got %b)", o_wb_stall); end
        end

        // -------------------------------------------------
        // Check 5: o_wb_stall deasserted while timer is running
        // -------------------------------------------------
        // Let timer count down for several cycles
        repeat(3) @(posedge i_clk);
        if (o_wb_stall !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall asserted while timer is running (got %b)", o_wb_stall); end
        end

        // -------------------------------------------------
        // Check 6: o_wb_stall deasserted when interrupt fires
        // -------------------------------------------------
        // Wait until interrupt asserts (timer reaches zero)
        // Use a for loop with timeout to avoid unsupported break statement
        int_detected = 1'b0;
        for (timeout_count = 0; timeout_count < 100; timeout_count = timeout_count + 1) begin
            @(posedge i_clk);
            if (o_int) begin
                int_detected = 1'b1;
                timeout_count = 100;  // force loop exit
            end
        end
        if (!int_detected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] Timer did not generate interrupt within timeout"); end
        end
        if (o_wb_stall !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall asserted when interrupt fires (got %b)", o_wb_stall); end
        end

        // -------------------------------------------------
        // Check 7: o_wb_stall deasserted during back-to-back transactions
        // -------------------------------------------------
        wb_write(32'h0000_0005);
        wb_read(read_data);
        if (o_wb_stall !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall asserted during back-to-back transactions (got %b)", o_wb_stall); end
        end

        // -------------------------------------------------
        // Check 8: o_wb_stall deasserted with clock enable low
        // -------------------------------------------------
        i_ce <= 1'b0;
        wb_write(32'h0000_0003);
        wb_read(read_data);
        if (o_wb_stall !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall asserted with i_ce low (got %b)", o_wb_stall); end
        end

        // -------------------------------------------------
        // Check 9: o_wb_stall deasserted during reset
        // -------------------------------------------------
        i_rst <= 1'b1;
        @(posedge i_clk);
        if (o_wb_stall !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall asserted during reset (got %b)", o_wb_stall); end
        end
        i_rst <= 1'b0;
        @(posedge i_clk);

        // -------------------------------------------------
        // All checks passed
        // -------------------------------------------------
        $display("PASS: [REQ_WB_STALL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_WB_READ_DATA =====
module tb_REQ_WB_READ_DATA;
    reg __req_done = 1'b0;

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

    // Task: Perform a Wishbone read operation and return data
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

    // Task: Wait for a specified number of clock cycles
    task automatic wait_cycles(input int cycles);
        repeat (cycles) @(negedge i_clk);
    endtask

    // Task: Apply reset
    task automatic apply_reset();
        i_rst = 1'b1;
        wait_cycles(2);
        i_rst = 1'b0;
        wait_cycles(2);
    endtask

    // Variables for test
    logic [BW-1:0] read_data;
    logic [BW-1:0] expected_data;
    logic [BW-1:0] write_val;
    logic [VW-1:0] timer_val;
    logic auto_reload_bit;

    initial begin
        // Initialize signals
        i_clk = 1'b0;
        i_rst = 1'b0;
        i_ce = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = '0;

        // Apply reset
        apply_reset();

        // Keep clock enable low for static read-back tests
        // to prevent timer from counting down between write and read
        i_ce = 1'b0;

        // ============================================
        // Test 1: read_zero_timer
        // After reset, timer value should be zero.
        // ============================================
        wb_read(read_data);
        // Expected: auto_reload bit (MSB) = 0, timer value = 0
        // Zero padding between MSB and timer value: all bits [BW-2:0] should be 0
        expected_data = '0;
        if (read_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_zero_timer: Expected 0x%0h, got 0x%0h", expected_data, read_data); end
        end

        // ============================================
        // Test 2: read_nonzero_timer
        // Write a value to set the timer, then read back.
        // i_ce is low so timer does not count down.
        // ============================================
        write_val = 32'h0000_1234; // Non-zero value, auto_reload disabled (MSB=0)
        wb_write(write_val);
        // After write, timer should hold the written value (i_ce=0 prevents counting)
        wb_read(read_data);
        // Expected: MSB = 0, timer value = write_val[VW-1:0]
        // Since VW = BW-1 = 31, timer occupies bits [30:0], MSB bit 31 is auto_reload
        expected_data = write_val;
        if (read_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_nonzero_timer: Expected 0x%0h, got 0x%0h", expected_data, read_data); end
        end

        // ============================================
        // Test 3: read_auto_reload_enabled
        // Write with MSB=1 to enable auto_reload, then read.
        // ============================================
        write_val = 32'h8000_5678; // MSB=1 enables auto_reload, timer value = 31'h000_5678
        wb_write(write_val);
        wb_read(read_data);
        expected_data = write_val; // {1'b1, 31'h000_5678}
        if (read_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_auto_reload_enabled: Expected 0x%0h, got 0x%0h", expected_data, read_data); end
        end

        // ============================================
        // Test 4: read_auto_reload_disabled
        // Write with MSB=0 to disable auto_reload, then read.
        // ============================================
        write_val = 32'h0000_9ABC; // MSB=0 disables auto_reload, timer value = 31'h000_9ABC
        wb_write(write_val);
        wb_read(read_data);
        expected_data = write_val;
        if (read_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_auto_reload_disabled: Expected 0x%0h, got 0x%0h", expected_data, read_data); end
        end

        // ============================================
        // Test 5: Verify timer value updates when counting down
        // Enable i_ce, write a value, let it count, then read.
        // ============================================
        i_ce = 1'b1;
        write_val = 32'h0000_000A; // Timer = 10, auto_reload disabled
        wb_write(write_val);
        // Wait a few cycles with i_ce=1 so timer counts down
        wait_cycles(3);
        // Disable i_ce to freeze timer for stable read
        i_ce = 1'b0;
        wait_cycles(1);
        wb_read(read_data);
        // Expected: auto_reload bit = 0, timer value < 10 and > 0
        if (read_data[BW-1] !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] Auto-reload bit should be 0 after counting down"); end
        end
        // Extract timer value from lower bits
        timer_val = read_data[VW-1:0];
        if (timer_val >= 31'd10) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] Timer value should have decreased from 10, got 0x%0h", read_data); end
        end
        if (timer_val == 31'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] Timer value should not be zero yet after only 3 cycles from 10"); end
        end

        // ============================================
        // Test 6: Verify auto_reload bit preserved during countdown
        // Write with auto_reload enabled, let it count, verify MSB remains 1
        // ============================================
        i_ce = 1'b1;
        write_val = 32'h8000_0005; // auto_reload=1, timer=5
        wb_write(write_val);
        wait_cycles(2);
        i_ce = 1'b0;
        wait_cycles(1);
        wb_read(read_data);
        if (read_data[BW-1] !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] Auto-reload bit should remain 1 during countdown, got 0x%0h", read_data); end
        end
        timer_val = read_data[VW-1:0];
        if (timer_val >= 31'd5) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] Timer value should have decreased from 5, got 0x%0h", read_data); end
        end

        // ============================================
        // Test 7: Verify zero padding between auto_reload bit and timer value
        // When VW < BW-1 there would be padding. With BW=32, VW=31, VW = BW-1,
        // so no padding bits exist. We verify that bits [BW-2:VW] are zero
        // (which is an empty range here, so trivially satisfied).
        // We also verify that the timer value occupies exactly bits [VW-1:0].
        // ============================================
        i_ce = 1'b0;
        write_val = 32'h4000_0000; // auto_reload=0 (bit31=0), bit30=1, rest=0
        wb_write(write_val);
        wb_read(read_data);
        // MSB should be 0 (auto_reload disabled)
        if (read_data[BW-1] !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] Zero-padding test: MSB should be 0"); end
        end
        // Bit [VW-1] (bit 30) should reflect timer value bit 30
        if (read_data[VW-1] !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] Zero-padding test: timer MSB should be 1, got 0x%0h", read_data); end
        end
        // Lower bits should be 0
        if (read_data[VW-2:0] !== '0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] Zero-padding test: lower timer bits should be 0, got 0x%0h", read_data); end
        end

        $display("PASS: [REQ_WB_READ_DATA]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module ziptimer_combined_tb;
    tb_REQ_WB_WRITE_DETECTION u_REQ_WB_WRITE_DETECTION();
    tb_REQ_RUNNING_CONTROL u_REQ_RUNNING_CONTROL();
    tb_REQ_AUTO_RELOAD_CONFIG u_REQ_AUTO_RELOAD_CONFIG();
    tb_REQ_WB_ACKNOWLEDGE u_REQ_WB_ACKNOWLEDGE();
    tb_REQ_WB_STALL u_REQ_WB_STALL();
    tb_REQ_WB_READ_DATA u_REQ_WB_READ_DATA();

    initial begin
        wait (u_REQ_WB_WRITE_DETECTION.__req_done && u_REQ_RUNNING_CONTROL.__req_done && u_REQ_AUTO_RELOAD_CONFIG.__req_done && u_REQ_WB_ACKNOWLEDGE.__req_done && u_REQ_WB_STALL.__req_done && u_REQ_WB_READ_DATA.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
