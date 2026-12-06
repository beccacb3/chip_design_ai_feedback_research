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
    task wait_cycles(input int cycles);
        repeat (cycles) @(negedge i_clk);
    endtask

    // Test variables
    logic [BW-1:0] read_data;
    logic [BW-1:0] reload_val;
    logic [BW-1:0] initial_val;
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

        // Enable clock enable
        i_ce = 1'b1;

        // ------------------------------------------------------------
        // Test 1: reload_on_zero
        // Description: Verify that when the timer is running, auto-reload
        // is enabled, and the timer reaches zero, it reloads from the
        // stored reload value and continues counting down.
        // ------------------------------------------------------------
        $display("Running Test 1: reload_on_zero");

        // Set reload value and enable auto-reload
        // MSB of data = 1 enables auto-reload (when RELOADABLE=1)
        // Lower bits set the reload value
        reload_val = 32'h0000_0005;
        wb_write({1'b1, reload_val[BW-2:0]}); // auto_reload=1, value=5

        // Verify that the timer is running and has the correct value
        wb_read(read_data);
        if (read_data != reload_val) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] After write, expected timer value %0d, got %0d",
                   reload_val, read_data);
        end

        // Let the timer count down to zero
        // It should take 5 cycles (value 5,4,3,2,1,0 -> interrupt at 0)
        // Wait for 6 cycles to ensure it reaches zero and reloads
        wait_cycles(6);

        // Check that interrupt was asserted
        if (o_int !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Interrupt not asserted when timer reached zero");
        end

        // Read the timer value after reload
        wb_read(read_data);
        // After reload, the timer should have the reload value (5)
        if (read_data != reload_val) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] After reload, expected timer value %0d, got %0d",
                   reload_val, read_data);
        end

        // Verify that the timer continues counting down after reload
        // Wait 2 cycles, value should decrement
        wait_cycles(2);
        wb_read(read_data);
        if (read_data != (reload_val - 2)) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] After 2 cycles post-reload, expected %0d, got %0d",
                   reload_val - 2, read_data);
        end

        // Let it count down to zero again and verify another reload
        wait_cycles(4); // 3->2->1->0 (4 cycles to reach zero from 3)
        // Check interrupt again
        if (o_int !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Interrupt not asserted on second zero crossing");
        end
        wb_read(read_data);
        if (read_data != reload_val) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] After second reload, expected %0d, got %0d",
                   reload_val, read_data);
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
        i_ce = 1'b1;

        // Set a value without auto-reload (MSB = 0)
        initial_val = 32'h0000_0003;
        wb_write({1'b0, initial_val[BW-2:0]}); // auto_reload=0, value=3

        // Verify initial value
        wb_read(read_data);
        if (read_data != initial_val) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] After write (no reload), expected %0d, got %0d",
                   initial_val, read_data);
        end

        // Wait for timer to reach zero (3 cycles: 3,2,1,0 -> interrupt at 0)
        wait_cycles(4);

        // Check interrupt
        if (o_int !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Interrupt not asserted when timer reached zero (no reload)");
        end

        // Read timer value - should be 0 (stopped)
        wb_read(read_data);
        if (read_data != 32'h0000_0000) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] After zero without reload, expected 0, got %0d",
                   read_data);
        end

        // Wait a few more cycles and verify it stays at 0
        wait_cycles(3);
        wb_read(read_data);
        if (read_data != 32'h0000_0000) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Timer should remain at 0 without reload, got %0d",
                   read_data);
        end

        // Interrupt should remain asserted
        if (o_int !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Interrupt should remain asserted without reload");
        end

        $display("Test 2 PASSED");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_TIMER_RELOAD]");
        $finish;
    end

endmodule
