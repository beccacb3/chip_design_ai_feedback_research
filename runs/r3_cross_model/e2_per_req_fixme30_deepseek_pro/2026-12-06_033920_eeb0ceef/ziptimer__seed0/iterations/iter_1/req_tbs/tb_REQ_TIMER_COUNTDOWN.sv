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

    // Task: Perform a Wishbone write
    // Drives bus signals at negedge, waits for ack, then deasserts at negedge.
    // Returns at negedge after deassertion so DUT has sampled the write.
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

    // Task: Perform a Wishbone read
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

    // Task: Reset the DUT
    task automatic do_reset();
        i_rst = 1'b1;
        i_ce  = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = '0;
        @(negedge i_clk);
        @(negedge i_clk);
        i_rst = 1'b0;
        @(negedge i_clk);
        // After reset, timer should be stopped, value 0, no interrupt
        expected_running = 1'b0;
        expected_value   = '0;
        expected_int     = 1'b0;
    endtask

    // Task: Check DUT outputs against expected state via Wishbone read
    task automatic check_state(input string reason);
        logic [BW-1:0] read_data;
        wb_read(read_data);
        if (read_data !== expected_value) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] %s: Value mismatch. Expected %0d, got %0d",
                   reason, expected_value, read_data);
        end
        if (o_int !== expected_int) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] %s: Interrupt mismatch. Expected %0b, got %0b",
                   reason, expected_int, o_int);
        end
    endtask

    // Task: Advance one full clock cycle and update expected state.
    // The DUT samples inputs at posedge and updates outputs shortly after.
    // We drive stimulus at negedge, then wait one full cycle (negedge to negedge)
    // to allow the DUT to sample and update. The expected model is updated
    // at the end of the cycle, matching the DUT's new state.
    task automatic advance_cycle();
        // At negedge, DUT outputs are stable from previous posedge update.
        // We will update expected model here based on signals that were
        // stable during the preceding posedge.
        if (expected_running && i_ce && !expected_int) begin
            if (expected_value > 0) begin
                expected_value = expected_value - 1;
                if (expected_value == 0) begin
                    expected_int = 1'b1;
                end
            end
        end
        @(negedge i_clk);
    endtask

    // Task: Advance N cycles, updating expected state each cycle
    task automatic run_cycles(input int n);
        for (int i = 0; i < n; i++) begin
            advance_cycle();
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
        do_reset();

        // =============================================
        // Test 1: countdown_active
        // Verify timer decrements by 1 each cycle when running, CE=1, no interrupt
        // =============================================
        $display("Test 1: countdown_active");
        // Write initial value 10 (no auto-reload, MSB=0)
        wb_write(32'd10);
        expected_value = 32'd10;
        expected_running = 1'b1;
        expected_int = 1'b0;
        i_ce = 1'b1;

        // Run 5 cycles, expect value to decrement to 5
        run_cycles(5);
        check_state("countdown_active after 5 cycles");

        // Run 5 more cycles, expect value to reach 0 and interrupt asserted
        run_cycles(5);
        check_state("countdown_active after reaching zero");

        // =============================================
        // Test 2: countdown_paused
        // Verify timer does not decrement when CE=0
        // =============================================
        $display("Test 2: countdown_paused");
        // Reset and set new value
        do_reset();
        wb_write(32'd20);
        expected_value = 32'd20;
        expected_running = 1'b1;
        expected_int = 1'b0;
        i_ce = 1'b1;

        // Run 3 cycles
        run_cycles(3);
        check_state("countdown_paused before pause");

        // Pause by deasserting CE
        i_ce = 1'b0;
        // Run 5 cycles with CE=0, value should not change
        // advance_cycle checks i_ce before decrementing, so expected_value stays
        run_cycles(5);
        check_state("countdown_paused during pause");

        // Re-enable CE and run 2 more cycles
        i_ce = 1'b1;
        run_cycles(2);
        check_state("countdown_paused after resume");

        // =============================================
        // Test 3: countdown_suspended_on_int
        // Verify timer stops decrementing when interrupt is pending
        // =============================================
        $display("Test 3: countdown_suspended_on_int");
        do_reset();
        // Write value 3, no auto-reload
        wb_write(32'd3);
        expected_value = 32'd3;
        expected_running = 1'b1;
        expected_int = 1'b0;
        i_ce = 1'b1;

        // Run 3 cycles to reach zero and generate interrupt
        run_cycles(3);
        check_state("countdown_suspended_on_int at zero");

        // Now run additional cycles, value should stay at 0, interrupt stays high
        run_cycles(5);
        check_state("countdown_suspended_on_int after extra cycles");

        // Verify that a new write clears interrupt and restarts timer
        wb_write(32'd5);
        expected_value = 32'd5;
        expected_running = 1'b1;
        expected_int = 1'b0;
        i_ce = 1'b1;
        run_cycles(2);
        check_state("countdown_suspended_on_int after restart");

        // =============================================
        // Test 4: Corner case - value 1
        // =============================================
        $display("Test 4: Corner case value=1");
        do_reset();
        wb_write(32'd1);
        expected_value = 32'd1;
        expected_running = 1'b1;
        expected_int = 1'b0;
        i_ce = 1'b1;
        run_cycles(1);
        check_state("Corner case value=1 after one cycle");

        // =============================================
        // Test 5: Corner case - value 0 written
        // =============================================
        $display("Test 5: Corner case value=0");
        do_reset();
        wb_write(32'd0);
        expected_value = 32'd0;
        expected_running = 1'b1;
        // Writing 0: timer starts at 0, so interrupt should assert immediately
        // The DUT will see value=0 on the first posedge after write and assert o_int.
        expected_int = 1'b1;
        i_ce = 1'b1;
        // Advance one cycle to let DUT sample and update
        @(negedge i_clk);
        check_state("Corner case value=0 immediate interrupt");

        // =============================================
        // Test 6: Reset during countdown
        // =============================================
        $display("Test 6: Reset during countdown");
        do_reset();
        wb_write(32'd100);
        expected_value = 32'd100;
        expected_running = 1'b1;
        expected_int = 1'b0;
        i_ce = 1'b1;
        run_cycles(10);
        check_state("Reset test before reset");

        // Apply reset
        do_reset();
        check_state("Reset test after reset");

        // =============================================
        // Test 7: Write while counting
        // =============================================
        $display("Test 7: Write while counting");
        do_reset();
        wb_write(32'd50);
        expected_value = 32'd50;
        expected_running = 1'b1;
        expected_int = 1'b0;
        i_ce = 1'b1;
        run_cycles(5);
        check_state("Write while counting before new write");

        // Write new value
        wb_write(32'd30);
        expected_value = 32'd30;
        expected_running = 1'b1;
        expected_int = 1'b0;
        run_cycles(3);
        check_state("Write while counting after new write");

        // =============================================
        // Test 8: CE toggling edge cases
        // =============================================
        $display("Test 8: CE toggling");
        do_reset();
        wb_write(32'd10);
        expected_value = 32'd10;
        expected_running = 1'b1;
        expected_int = 1'b0;
        i_ce = 1'b1;
        run_cycles(1);
        i_ce = 1'b0;
        run_cycles(1);
        i_ce = 1'b1;
        run_cycles(1);
        i_ce = 1'b0;
        run_cycles(1);
        i_ce = 1'b1;
        run_cycles(1);
        check_state("CE toggling");

        // =============================================
        // Test 9: Large value countdown
        // =============================================
        $display("Test 9: Large value countdown");
        do_reset();
        wb_write(32'hFFFFFFFF);
        expected_value = 32'hFFFFFFFF;
        expected_running = 1'b1;
        expected_int = 1'b0;
        i_ce = 1'b1;
        run_cycles(100);
        check_state("Large value after 100 cycles");

        // All tests passed
        $display("PASS: [REQ_TIMER_COUNTDOWN]");
        $finish;
    end

endmodule
