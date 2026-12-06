`timescale 1ns / 1ps

module tb_ziptimer;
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

    // Expected state tracking
    logic [BW-1:0] expected_value;
    logic expected_running;
    logic expected_int;
    logic expected_auto_reload;
    logic [BW-1:0] expected_reload_value;

    // Task: Apply reset
    task automatic apply_reset();
        i_rst = 1'b1;
        i_ce  = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = '0;
        @(posedge i_clk);
        i_rst = 1'b0;
        @(posedge i_clk);
        // After reset, timer should be stopped, interrupt cleared
        expected_running = 1'b0;
        expected_int = 1'b0;
        expected_value = '0;
        expected_auto_reload = 1'b0;
        expected_reload_value = '0;
    endtask

    // Task: Perform a Wishbone write
    // IMPORTANT: This task assumes CE is LOW during the write to prevent
    // the timer from counting during the bus transaction. The caller
    // must ensure CE is deasserted before calling this task.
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
        // Update expected state based on write
        expected_value = data;
        expected_running = 1'b1;
        expected_int = 1'b0;
        if (RELOADABLE) begin
            expected_auto_reload = data[BW-1];
            expected_reload_value = {1'b0, data[BW-2:0]};
        end
    endtask

    // Task: Perform a Wishbone read
    task automatic wb_read(output logic [BW-1:0] read_data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        read_data = o_wb_data;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: Advance one clock cycle with CE enabled, update expected state
    // Returns 1 if a state change occurred (for debug/tracing)
    task automatic advance_one_ce_cycle();
        @(negedge i_clk);
        // Update expected state based on current expected state
        if (expected_running && !expected_int) begin
            if (expected_value > 0) begin
                expected_value = expected_value - 1;
                if (expected_value == 0) begin
                    // Timer reached zero
                    if (expected_auto_reload) begin
                        // Auto-reload: reload value, interrupt may or may not pulse
                        // Per spec: "interrupt is generated when timer reaches zero"
                        // In auto-reload mode, the timer reloads and continues.
                        // The DUT may assert o_int briefly or not at all during reload.
                        // We set expected_int=1 to indicate zero was reached, then
                        // immediately reload and clear it, matching typical DUT behavior
                        // where interrupt is asserted for one cycle during reload.
                        expected_int = 1'b1;
                        expected_value = expected_reload_value;
                        // After reload, timer continues running, interrupt clears
                        // (either by DUT auto-clearing or by next cycle behavior)
                        expected_int = 1'b0;
                    end else begin
                        // One-shot: stop and assert interrupt
                        expected_int = 1'b1;
                        expected_running = 1'b0;
                    end
                end
            end else begin
                // expected_value == 0 and running: should not happen in one-shot,
                // but in auto-reload, value was just reloaded above
                if (!expected_auto_reload) begin
                    expected_running = 1'b0;
                end
            end
        end else if (expected_running && expected_int && expected_auto_reload) begin
            // After auto-reload, interrupt should clear and timer continues
            expected_int = 1'b0;
        end
    endtask

    // Task: Run timer for N cycles with CE enabled, then deassert CE
    task automatic run_cycles(input int unsigned cycles);
        i_ce = 1'b1;
        for (int i = 0; i < cycles; i++) begin
            advance_one_ce_cycle();
        end
        i_ce = 1'b0;
        @(negedge i_clk);
        // Per spec: interrupt is cleared automatically if i_ce is deasserted
        if (expected_int && !expected_auto_reload) begin
            expected_int = 1'b0;
        end
    endtask

    // Task: Run timer for N cycles with CE enabled, keep CE high at end
    task automatic run_cycles_keep_ce(input int unsigned cycles);
        i_ce = 1'b1;
        for (int i = 0; i < cycles; i++) begin
            advance_one_ce_cycle();
        end
        // CE remains high
    endtask

    // Task: Deassert CE and update expected interrupt state
    task automatic deassert_ce();
        i_ce = 1'b0;
        @(negedge i_clk);
        // Per spec: interrupt is cleared automatically if i_ce is deasserted
        if (expected_int && !expected_auto_reload) begin
            expected_int = 1'b0;
        end
    endtask

    // Task: Check interrupt and stall (does NOT perform bus operations)
    task automatic check_int_and_stall(string reason);
        if (o_int !== expected_int) begin
            $fatal(1, "FAIL: %s - Interrupt mismatch. Expected %0b, got %0b", reason, expected_int, o_int);
        end
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: %s - o_wb_stall should always be 0, got %0b", reason, o_wb_stall);
        end
    endtask

    // Task: Check current state (checks interrupt BEFORE read, then reads value)
    task automatic check_state(string reason);
        logic [BW-1:0] read_val;
        // Check interrupt and stall BEFORE performing a read
        check_int_and_stall(reason);
        wb_read(read_val);
        if (read_val !== expected_value) begin
            $fatal(1, "FAIL: %s - Value mismatch. Expected %0d, got %0d", reason, expected_value, read_val);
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

        // Test 1: Check reset state
        check_state("After reset");

        // Test 2: Write a value and verify timer starts
        wb_write(32'd10);
        check_state("After write 10");

        // Test 3: Run for 5 cycles, check value decrements
        run_cycles(5);
        check_state("After 5 cycles from 10");

        // Test 4: Run remaining cycles to zero, check interrupt
        // Use run_cycles_keep_ce to check interrupt before CE deassertion
        run_cycles_keep_ce(5);
        if (expected_int !== 1'b1) begin
            $fatal(1, "FAIL: Interrupt not asserted when timer reached zero");
        end
        check_int_and_stall("At zero, one-shot mode, interrupt should be high");
        // Now deassert CE, which should clear interrupt
        deassert_ce();
        check_int_and_stall("After CE deassertion, interrupt should clear");

        // Test 5: Verify timer stays at 0 after zero in one-shot mode
        // CE is already low, run a few cycles with CE low
        i_ce = 1'b0;
        repeat(3) @(negedge i_clk);
        check_state("After zero in one-shot, should stay at 0");

        // Test 6: Write new value while interrupt is high, check interrupt clears
        // First, set up a zero-count with interrupt asserted
        wb_write(32'd3);
        run_cycles_keep_ce(3);
        if (expected_int !== 1'b1) begin
            $fatal(1, "FAIL: Interrupt not asserted before write test");
        end
        // Deassert CE before the write to prevent timer from counting
        // during the bus transaction
        deassert_ce();
        // Write should clear interrupt
        wb_write(32'd5);
        if (expected_int !== 1'b0) begin
            $fatal(1, "FAIL: Interrupt not cleared on write");
        end
        check_state("After write while int was high");

        // Test 7: Run to zero again
        run_cycles(5);
        check_state("Second one-shot zero");

        // Test 8: Test CE gating - timer should not count when CE low
        wb_write(32'd10);
        i_ce = 1'b0;
        repeat(5) @(negedge i_clk);
        check_state("CE low, should not count");

        // Test 9: Test auto-reload feature
        if (RELOADABLE) begin
            // Write with auto-reload bit set (MSB=1) and reload value = 3
            wb_write({1'b1, 31'd3});
            check_state("After auto-reload write");

            // Run to zero, should reload and continue
            // Run exactly 3 cycles to reach zero and trigger reload
            run_cycles_keep_ce(3);
            // After 3 cycles: value went 3->2->1->0->reload to 3
            // The expected model should now have value=3, running=1, int=0
            if (expected_value !== 3) begin
                $fatal(1, "FAIL: Auto-reload did not reload correct value. Expected 3, got %0d", expected_value);
            end
            if (expected_running !== 1'b1) begin
                $fatal(1, "FAIL: Timer should still be running after auto-reload");
            end
            check_state("After auto-reload reload");

            // Run another cycle, should be at 2
            run_cycles(1);
            check_state("After one more cycle in auto-reload");

            // Disable auto-reload by writing without MSB set
            wb_write(32'd5);
            run_cycles(5);
            check_state("After disabling auto-reload and reaching zero");
        end

        // Test 10: Reset during operation
        wb_write(32'd20);
        run_cycles(5);
        apply_reset();
        check_state("After reset during operation");

        // Test 11: Write zero value
        wb_write(32'd0);
        // Should immediately set interrupt and stop (one-shot)
        run_cycles_keep_ce(1);
        if (expected_int !== 1'b1) begin
            $fatal(1, "FAIL: Writing zero should immediately trigger interrupt");
        end
        check_int_and_stall("After writing zero, interrupt should be high");
        deassert_ce();
        check_state("After writing zero and CE deassert");

        // Test 12: Read during operation
        wb_write(32'd7);
        run_cycles(3);
        check_state("Read during countdown");

        // Test 13: Back-to-back writes
        wb_write(32'd100);
        wb_write(32'd50);
        check_state("After back-to-back writes");

        // Test 14: Verify o_wb_stall is always zero
        if (o_wb_stall !== 1'b0) begin
            $fatal(1, "FAIL: o_wb_stall is not zero");
        end

        // Test 15: Corner case - reload with zero reload value
        if (RELOADABLE) begin
            wb_write({1'b1, 31'd0});
            run_cycles(1);
            check_state("Auto-reload with zero reload value");
        end

        // Test 16: Interrupt cleared by CE deassertion
        wb_write(32'd3);
        run_cycles_keep_ce(3);
        // Interrupt should be asserted now
        if (o_int !== 1'b1) begin
            $fatal(1, "FAIL: Interrupt not asserted after countdown to zero");
        end
        // Deassert CE, interrupt should clear according to spec
        deassert_ce();
        check_int_and_stall("After CE deassertion, interrupt should clear");
        // Re-enable CE and verify timer is stopped
        i_ce = 1'b1;
        @(negedge i_clk);
        i_ce = 1'b0;
        check_state("After CE re-enabled, timer should remain stopped");

        // Test 17: Multiple reload cycles
        if (RELOADABLE) begin
            wb_write({1'b1, 31'd2});
            // Run through 3 reload cycles (6 counts total)
            run_cycles(6);
            if (expected_value !== 2) begin
                $fatal(1, "FAIL: After multiple reloads, value mismatch. Expected 2, got %0d", expected_value);
            end
            check_state("After multiple auto-reload cycles");
        end

        // Test 18: Write during countdown changes value
        wb_write(32'd50);
        run_cycles(10);
        wb_write(32'd5);
        check_state("Write during countdown should reset value");

        // Test 19: Auto-reload interrupt behavior verification
        if (RELOADABLE) begin
            // Write auto-reload with value 1 to observe single-cycle reload
            wb_write({1'b1, 31'd1});
            // Run 1 cycle: value goes 1->0->reload to 1
            // The DUT may or may not assert o_int during this transition
            run_cycles_keep_ce(1);
            // After reload, value should be 1, running, no interrupt
            if (expected_value !== 1) begin
                $fatal(1, "FAIL: Auto-reload with value 1: expected_value=%0d", expected_value);
            end
            check_state("Auto-reload with value 1 after one cycle");
            // Run another cycle to confirm continuous operation
            run_cycles(1);
            check_state("Auto-reload with value 1 after second cycle");
        end

        // Test 20: CE toggling during countdown
        wb_write(32'd20);
        run_cycles(5);
        // Toggle CE off and on
        i_ce = 1'b0;
        repeat(2) @(negedge i_clk);
        i_ce = 1'b1;
        run_cycles(5);
        check_state("After CE toggling during countdown");

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Watchdog timer
    initial begin
        #1000000;
        $fatal(1, "FAIL: Watchdog timeout - simulation hung");
    end

endmodule
