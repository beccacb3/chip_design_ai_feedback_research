module tb_REQ_RUNNING_CONTROL;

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
            $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Interrupt not asserted within %0d cycles", timeout_cycles);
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
            $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer value changed while not running: %0d -> %0d", val1, val2);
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
            $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer value did not decrement while running: %0d -> %0d", val1, val2);
        end
    endtask

    // Task: check interrupt is asserted
    task automatic check_int_asserted();
        if (o_int !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Interrupt not asserted when expected");
        end
    endtask

    // Task: check interrupt is deasserted
    task automatic check_int_deasserted();
        if (o_int !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Interrupt asserted when not expected");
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
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] Timer did not reach zero: %0d", read_val);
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
        $finish;
    end

endmodule
