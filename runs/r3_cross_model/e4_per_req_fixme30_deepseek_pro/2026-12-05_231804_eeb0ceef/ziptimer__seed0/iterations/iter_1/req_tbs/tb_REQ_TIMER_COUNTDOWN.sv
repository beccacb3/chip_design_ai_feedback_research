module tb_REQ_TIMER_COUNTDOWN;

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

    // Expected state tracking
    logic [BW-1:0] expected_value;
    logic expected_running;
    logic expected_int;
    logic expected_auto_reload;
    logic [BW-1:0] expected_reload_value;

    // -------------------------------------------------------------------------
    // Wait for one full clock cycle (posedge then negedge)
    // This ensures DUT has sampled any stimulus applied at negedge.
    // -------------------------------------------------------------------------
    task automatic wait_cycle();
        @(posedge i_clk);
        @(negedge i_clk);
    endtask

    // -------------------------------------------------------------------------
    // Wishbone write task
    // Drives signals at negedge, then waits for ack and one full cycle
    // so DUT internal state is updated before we proceed.
    // -------------------------------------------------------------------------
    task automatic wb_write(input logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc  = 1'b1;
        i_wb_stb  = 1'b1;
        i_wb_we   = 1'b1;
        i_wb_data = data;
        @(negedge i_clk);
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        // Let DUT process the write on the next posedge
        wait_cycle();
    endtask

    // -------------------------------------------------------------------------
    // Wishbone read task
    // -------------------------------------------------------------------------
    task automatic wb_read(output logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc  = 1'b1;
        i_wb_stb  = 1'b1;
        i_wb_we   = 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        data = o_wb_data;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        wait_cycle();
    endtask

    // -------------------------------------------------------------------------
    // Reset task
    // -------------------------------------------------------------------------
    task automatic do_reset();
        i_rst = 1'b1;
        wait_cycle();
        wait_cycle();
        i_rst = 1'b0;
        wait_cycle();
        // After reset, timer should be stopped, value 0, int 0
        expected_running = 1'b0;
        expected_value   = 32'h0;
        expected_int     = 1'b0;
        expected_auto_reload = 1'b0;
        expected_reload_value = 32'h0;
    endtask

    // -------------------------------------------------------------------------
    // Check DUT outputs against expected state
    // -------------------------------------------------------------------------
    task automatic check_state(string reason);
        logic [BW-1:0] read_val;
        wb_read(read_val);
        if (read_val !== expected_value) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] %s: value mismatch. Expected %0h, got %0h",
                   reason, expected_value, read_val);
        end
        if (o_int !== expected_int) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] %s: interrupt mismatch. Expected %0b, got %0b",
                   reason, expected_int, o_int);
        end
    endtask

    // -------------------------------------------------------------------------
    // Run N clock cycles with CE asserted, updating expected state.
    // The DUT decrements on posedge; we update the expected model on posedge
    // and then wait for negedge to keep testbench aligned.
    // -------------------------------------------------------------------------
    task automatic run_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i++) begin
            @(posedge i_clk);
            // Update expected model on the same edge DUT samples
            if (expected_running && i_ce && !expected_int) begin
                expected_value = expected_value - 1;
                if (expected_value == 32'hFFFFFFFF) begin
                    $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Unexpected underflow in expected model");
                end
                if (expected_value == 32'h0) begin
                    expected_int = 1'b1;
                    if (expected_auto_reload) begin
                        expected_value = expected_reload_value;
                        expected_int = 1'b0;
                    end else begin
                        expected_running = 1'b0;
                    end
                end
            end
            @(negedge i_clk);
        end
    endtask

    // -------------------------------------------------------------------------
    // Main test sequence
    // -------------------------------------------------------------------------
    initial begin
        // Initialize signals
        i_clk = 1'b0;
        i_rst = 1'b0;
        i_ce  = 1'b0;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = 32'h0;

        expected_value   = 32'h0;
        expected_running = 1'b0;
        expected_int     = 1'b0;
        expected_auto_reload = 1'b0;
        expected_reload_value = 32'h0;

        // Apply reset
        do_reset();

        // -------------------------------------------------
        // Test 1: countdown_active
        // Description: Decrements the timer value by one each clock cycle when
        // the timer is running, clock enable is asserted, and no interrupt is pending.
        // -------------------------------------------------
        $display("--- Test: countdown_active ---");

        // Configure timer: set value to 10, start timer, no auto-reload
        i_ce = 1'b1;
        wb_write(32'h0000000A); // value=10, auto_reload=0
        expected_value = 32'h0000000A;
        expected_running = 1'b1;
        expected_int = 1'b0;
        expected_auto_reload = 1'b0;
        expected_reload_value = 32'h0000000A;

        // Run for 5 cycles, value should decrement to 5
        run_cycles(5);
        check_state("countdown_active after 5 cycles");

        // Run 5 more cycles, should reach 0 and generate interrupt, then stop
        run_cycles(5);
        if (expected_value !== 32'h0) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_active: expected value 0 after full countdown");
        end
        if (expected_int !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_active: expected interrupt after reaching zero");
        end
        if (expected_running !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_active: expected timer to stop after one-shot");
        end
        check_state("countdown_active after reaching zero");

        // -------------------------------------------------
        // Test 2: countdown_paused
        // Description: Timer does not decrement when clock enable is deasserted.
        // -------------------------------------------------
        $display("--- Test: countdown_paused ---");

        // Reset and reconfigure
        do_reset();
        i_ce = 1'b1;
        wb_write(32'h00000014); // value=20, no auto-reload
        expected_value = 32'h00000014;
        expected_running = 1'b1;
        expected_int = 1'b0;
        expected_auto_reload = 1'b0;
        expected_reload_value = 32'h00000014;

        // Run 3 cycles
        run_cycles(3);
        check_state("countdown_paused after 3 cycles");

        // Deassert CE (at negedge to avoid races)
        @(negedge i_clk);
        i_ce = 1'b0;
        wait_cycle();

        // Run 5 cycles with CE low, value should not change
        run_cycles(5);
        check_state("countdown_paused with CE low");

        // Reassert CE
        @(negedge i_clk);
        i_ce = 1'b1;
        wait_cycle();

        // Run 2 more cycles, should decrement normally
        run_cycles(2);
        check_state("countdown_paused after CE reasserted");

        // -------------------------------------------------
        // Test 3: countdown_suspended_on_int
        // Description: Timer does not decrement when interrupt is pending
        // (i.e., after reaching zero in one-shot mode, value stays at zero
        // and no further decrement occurs).
        // -------------------------------------------------
        $display("--- Test: countdown_suspended_on_int ---");

        // Reset and reconfigure
        do_reset();
        i_ce = 1'b1;
        wb_write(32'h00000003); // value=3, no auto-reload
        expected_value = 32'h00000003;
        expected_running = 1'b1;
        expected_int = 1'b0;
        expected_auto_reload = 1'b0;
        expected_reload_value = 32'h00000003;

        // Run 3 cycles to reach zero
        run_cycles(3);
        check_state("countdown_suspended_on_int after reaching zero");

        // Run additional cycles, value should remain 0, int should remain 1
        run_cycles(5);
        if (expected_value !== 32'h0) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_suspended_on_int: value changed after interrupt");
        end
        if (expected_int !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] countdown_suspended_on_int: interrupt deasserted unexpectedly");
        end
        check_state("countdown_suspended_on_int after extra cycles");

        // Verify that a write clears the interrupt and allows restart
        wb_write(32'h00000005); // value=5
        expected_value = 32'h00000005;
        expected_running = 1'b1;
        expected_int = 1'b0;
        expected_auto_reload = 1'b0;
        expected_reload_value = 32'h00000005;
        check_state("countdown_suspended_on_int after write clears interrupt");

        // Run 1 cycle to confirm decrement resumes
        run_cycles(1);
        check_state("countdown_suspended_on_int after resume");

        // -------------------------------------------------
        // Additional corner: countdown with auto-reload (continuous mode)
        // -------------------------------------------------
        $display("--- Test: countdown_active with auto-reload ---");

        do_reset();
        i_ce = 1'b1;
        // Set auto-reload with value 4: bit[31] = 1, value = 4
        wb_write(32'h80000004);
        expected_value = 32'h00000004;
        expected_running = 1'b1;
        expected_int = 1'b0;
        expected_auto_reload = 1'b1;
        expected_reload_value = 32'h00000004;

        // Run 4 cycles to reach zero, should reload and continue
        run_cycles(4);
        if (expected_value !== 32'h00000004) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] auto-reload: expected reload value 4, got %0h", expected_value);
        end
        if (expected_int !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] auto-reload: interrupt should be 0 after reload");
        end
        if (expected_running !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] auto-reload: timer should still be running");
        end
        check_state("auto-reload after first reload");

        // Run 2 more cycles, value should be 2
        run_cycles(2);
        check_state("auto-reload after 2 more cycles");

        // -------------------------------------------------
        // All tests passed
        // -------------------------------------------------
        $display("PASS: [REQ_TIMER_COUNTDOWN]");
        $finish;
    end

endmodule
