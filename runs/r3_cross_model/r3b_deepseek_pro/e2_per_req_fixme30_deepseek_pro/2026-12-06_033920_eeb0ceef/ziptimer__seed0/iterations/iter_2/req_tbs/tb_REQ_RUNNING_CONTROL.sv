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

    // Wishbone write task - drives on posedge to avoid races with DUT sampling
    task automatic wb_write(input logic [BW-1:0] data);
        @(posedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b1;
        i_wb_data = data;
        @(posedge i_clk);
        while (!o_wb_ack) begin
            @(posedge i_clk);
        end
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        @(posedge i_clk);
    endtask

    // Wishbone read task - drives on posedge to avoid races with DUT sampling
    task automatic wb_read(output logic [BW-1:0] data);
        @(posedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(posedge i_clk);
        while (!o_wb_ack) begin
            @(posedge i_clk);
        end
        // Sample data after ack to ensure stable output
        @(posedge i_clk);
        data = o_wb_data;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(posedge i_clk);
    endtask

    // Helper to wait for N clock cycles
    task automatic wait_clks(input int n);
        repeat (n) @(posedge i_clk);
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        i_clk = 1'b0;
        i_rst = 1'b1;
        i_ce  = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = '0;

        // Apply reset
        wait_clks(5);
        i_rst = 1'b0;
        wait_clks(2);

        // Enable clock enable for timer counting
        i_ce = 1'b1;

        // =============================================
        // Scenario: start_with_nonzero
        // Description: Timer starts running when a write operation
        // writes a non-zero value to the timer data field.
        // =============================================
        $display("Test: start_with_nonzero");
        begin
            logic [BW-1:0] read_val;
            // Write a non-zero value (e.g., 5) to start the timer
            wb_write(32'd5);
            // After write, timer should be running. Check that o_int is not asserted yet.
            if (o_int !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] start_with_nonzero: o_int asserted immediately after write");
            end
            // Read back the timer value. Since timer is counting down,
            // the value should be less than or equal to 5 (accounting for
            // clock cycles consumed by the read operation itself).
            wb_read(read_val);
            if (read_val > 32'd5) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] start_with_nonzero: read back value greater than written value");
            end
            if (read_val == 32'd0) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] start_with_nonzero: timer already reached zero unexpectedly");
            end
            // Wait a few clocks and verify timer is counting down further
            wait_clks(2);
            wb_read(read_val);
            if (read_val >= 32'd5) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] start_with_nonzero: timer did not count down after waiting");
            end
            $display("  start_with_nonzero passed");
        end

        // Reset for next test
        i_rst = 1'b1;
        wait_clks(2);
        i_rst = 1'b0;
        wait_clks(2);
        i_ce = 1'b1;

        // =============================================
        // Scenario: start_with_zero
        // Description: Writing zero should not start the timer.
        // The spec says: "starts running when a write operation
        // writes a non-zero value". So writing zero should leave
        // timer stopped.
        // =============================================
        $display("Test: start_with_zero");
        begin
            logic [BW-1:0] read_val;
            // Write zero
            wb_write(32'd0);
            // Timer should not be running. Read back value.
            wb_read(read_val);
            // The value should be zero.
            if (read_val != 32'd0) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] start_with_zero: timer value not zero after writing zero");
            end
            // Wait a few clocks and verify value does not change (timer not running)
            wait_clks(3);
            wb_read(read_val);
            if (read_val != 32'd0) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] start_with_zero: timer value changed after writing zero");
            end
            // o_int should be low because timer never ran
            if (o_int !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] start_with_zero: o_int asserted when timer not started");
            end
            $display("  start_with_zero passed");
        end

        // Reset for next test
        i_rst = 1'b1;
        wait_clks(2);
        i_rst = 1'b0;
        wait_clks(2);
        i_ce = 1'b1;

        // =============================================
        // Scenario: stop_on_zero_no_reload
        // Description: Timer stops running when it reaches zero
        // and auto-reload is disabled.
        // =============================================
        $display("Test: stop_on_zero_no_reload");
        begin
            logic [BW-1:0] read_val;
            // Disable auto-reload by writing a value with MSB = 0
            // (since RELOADABLE=1, MSB controls auto_reload)
            // Write value 3 with MSB=0 -> auto_reload disabled
            wb_write({1'b0, 31'd3});
            // Verify timer started by reading back a non-zero value
            wb_read(read_val);
            if (read_val == 32'd0) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] stop_on_zero_no_reload: timer did not start after write");
            end
            // Wait for timer to count down to zero (3 clocks with i_ce=1)
            // Add extra clock to ensure zero reached and interrupt generated
            wait_clks(5);
            // Check that o_int is asserted
            if (o_int !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] stop_on_zero_no_reload: o_int not asserted when timer reached zero");
            end
            // Read timer value, should be zero
            wb_read(read_val);
            if (read_val != 32'd0) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] stop_on_zero_no_reload: timer value not zero after reaching zero");
            end
            // Wait more clocks and verify timer does not continue counting (stays at zero)
            wait_clks(2);
            wb_read(read_val);
            if (read_val != 32'd0) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] stop_on_zero_no_reload: timer continued counting after zero");
            end
            // o_int should remain asserted.
            // Spec: "It is reset by the reset signal, a new write operation,
            // or automatically if i_ce is deasserted."
            // Since i_ce is still high, o_int should stay high.
            if (o_int !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] stop_on_zero_no_reload: o_int deasserted unexpectedly");
            end
            $display("  stop_on_zero_no_reload passed");
        end

        // Reset for next test
        i_rst = 1'b1;
        wait_clks(2);
        i_rst = 1'b0;
        wait_clks(2);
        i_ce = 1'b1;

        // =============================================
        // Scenario: reset_asserted
        // Description: Timer stops running on reset.
        // =============================================
        $display("Test: reset_asserted");
        begin
            logic [BW-1:0] read_val;
            // Start timer with non-zero value
            wb_write(32'd10);
            // Let it run a couple of clocks
            wait_clks(2);
            // Assert reset
            i_rst = 1'b1;
            wait_clks(1);
            // Check that o_int is deasserted (reset clears interrupt)
            if (o_int !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] reset_asserted: o_int not cleared by reset");
            end
            // Read timer value after reset
            wb_read(read_val);
            if (read_val != 32'd0) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] reset_asserted: timer value not reset to zero");
            end
            // Release reset
            i_rst = 1'b0;
            wait_clks(2);
            // Timer should not be running after reset
            wb_read(read_val);
            if (read_val != 32'd0) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] reset_asserted: timer value changed after reset release");
            end
            // o_int should remain low
            if (o_int !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] reset_asserted: o_int asserted after reset release");
            end
            $display("  reset_asserted passed");
        end

        // All tests passed
        $display("PASS: [REQ_RUNNING_CONTROL]");
        $finish;
    end

endmodule
