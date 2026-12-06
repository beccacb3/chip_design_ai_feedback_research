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

    // Task: Perform a Wishbone read operation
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

    // Task: Apply reset
    task automatic apply_reset();
        i_rst = 1'b1;
        @(negedge i_clk);
        i_rst = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: Wait for a specified number of clock cycles
    task automatic wait_cycles(input int unsigned cycles);
        repeat (cycles) @(negedge i_clk);
    endtask

    // Task: Wait for interrupt to assert with timeout
    task automatic wait_for_interrupt(input int unsigned timeout_cycles);
        int unsigned cnt;
        cnt = 0;
        while (!o_int && cnt < timeout_cycles) begin
            @(negedge i_clk);
            cnt = cnt + 1;
        end
        if (!o_int) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Interrupt not asserted within %0d cycles", timeout_cycles);
        end
    endtask

    // Task: Check that timer value is zero when interrupt is asserted
    task automatic check_interrupt_value();
        logic [BW-1:0] read_val;
        wb_read(read_val);
        if (read_val != 0) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Timer value not zero at interrupt. Expected 0, got %0d", read_val);
        end
    endtask

    // Task: Verify timer value equals expected
    task automatic check_timer_value(input logic [BW-1:0] expected);
        logic [BW-1:0] read_val;
        wb_read(read_val);
        if (read_val != expected) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Timer value mismatch. Expected %0d, got %0d", expected, read_val);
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

        // ============================================
        // Test 1: countdown_active
        // Description: Decrements the timer value by one each clock cycle when
        // the timer is running, clock enable is asserted, and no interrupt is pending.
        // ============================================
        $display("Starting countdown_active test");

        // Ensure ce is deasserted before configuring
        i_ce = 1'b0;
        @(negedge i_clk);

        // Configure timer: set value to 5, auto-reload disabled (MSB=0)
        wb_write(32'h0000_0005);
        i_ce = 1'b1;

        // Wait for interrupt to assert (should happen after 5 decrements)
        wait_for_interrupt(20);
        check_interrupt_value();

        // Clear interrupt by writing new value (ce still high, but write clears int)
        wb_write(32'h0000_0003);
        i_ce = 1'b1;

        // Wait for interrupt
        wait_for_interrupt(20);
        check_interrupt_value();

        $display("countdown_active test passed");

        // ============================================
        // Test 2: countdown_paused
        // Description: Timer does not decrement when clock enable is deasserted.
        // ============================================
        $display("Starting countdown_paused test");

        // Deassert ce and wait before writing to prevent unintended decrements
        i_ce = 1'b0;
        @(negedge i_clk);

        // Set timer to 10, ce remains deasserted
        wb_write(32'h0000_000A);
        // Ensure ce stays deasserted after write
        i_ce = 1'b0;

        // Wait several cycles, timer should not change
        wait_cycles(5);
        check_timer_value(10);

        // Now enable ce and verify it counts down to zero
        i_ce = 1'b1;
        wait_for_interrupt(20);
        check_interrupt_value();

        // Pause again mid-count: deassert ce, write new value, keep ce low
        i_ce = 1'b0;
        @(negedge i_clk);
        wb_write(32'h0000_0008);
        i_ce = 1'b0;

        // Enable ce and let it count for 3 cycles (8 -> 5)
        i_ce = 1'b1;
        wait_cycles(3);
        // Pause: deassert ce
        i_ce = 1'b0;
        wait_cycles(3);
        // Value should still be 5
        check_timer_value(5);

        // Resume and finish
        i_ce = 1'b1;
        wait_for_interrupt(20);
        check_interrupt_value();

        $display("countdown_paused test passed");

        // ============================================
        // Test 3: countdown_suspended_on_int
        // Description: Timer does not decrement further once interrupt is asserted
        // (value stays at zero) until cleared by a write or ce deassertion.
        // ============================================
        $display("Starting countdown_suspended_on_int test");

        // Deassert ce before configuring
        i_ce = 1'b0;
        @(negedge i_clk);

        // Set timer to 3, enable ce
        wb_write(32'h0000_0003);
        i_ce = 1'b1;
        wait_for_interrupt(20);
        check_interrupt_value();

        // Now wait additional cycles, value should remain 0 and interrupt stays high
        wait_cycles(5);
        begin
            logic [BW-1:0] read_val;
            wb_read(read_val);
            if (read_val != 0) begin
                $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Timer value not suspended at 0. Got %0d", read_val);
            end
            if (!o_int) begin
                $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Interrupt deasserted while timer suspended at 0");
            end
        end

        // Clear interrupt by writing a new value
        wb_write(32'h0000_0004);
        if (o_int) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Interrupt not cleared after write");
        end
        i_ce = 1'b1;
        wait_for_interrupt(20);
        check_interrupt_value();

        // Test suspension again, then clear by deasserting ce
        i_ce = 1'b0;
        @(negedge i_clk);
        wb_write(32'h0000_0002);
        i_ce = 1'b1;
        wait_for_interrupt(20);
        check_interrupt_value();

        // Deassert ce to clear interrupt
        i_ce = 1'b0;
        @(negedge i_clk);
        if (o_int) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Interrupt not cleared after ce deassertion");
        end

        $display("countdown_suspended_on_int test passed");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_TIMER_COUNTDOWN]");
        $finish;
    end

endmodule
