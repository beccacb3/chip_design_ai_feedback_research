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
        while (!o_wb_ack) @(negedge i_clk);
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
        while (!o_wb_ack) @(negedge i_clk);
        data = o_wb_data;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: apply reset
    task automatic apply_reset();
        i_rst = 1'b1;
        @(negedge i_clk);
        @(negedge i_clk);
        i_rst = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: wait for N clock cycles (posedge aligned for sampling)
    task automatic wait_clks(input int n);
        repeat (n) @(posedge i_clk);
    endtask

    // Task: wait for N negedge clock cycles
    task automatic wait_negedge_clks(input int n);
        repeat (n) @(negedge i_clk);
    endtask

    // Test variables
    logic [BW-1:0] read_data;
    logic o_int_captured;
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

        // Apply reset at start
        apply_reset();

        // Enable clock enable for all tests
        i_ce = 1'b1;

        // =============================================
        // Test 1: start_with_nonzero
        // Description: Write a non-zero value starts the timer.
        // =============================================
        $display("Running: start_with_nonzero");
        // Write value 10 (non-zero)
        wb_write(32'd10);
        // Check that timer is running: read back value should be less than 10 after some clocks
        wait_negedge_clks(3);
        wb_read(read_data);
        if (read_data >= 32'd10) begin
            $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] start_with_nonzero: Timer did not start counting down after non-zero write. Read value: %0d", read_data);
        end
        // Reset for next test
        apply_reset();

        // =============================================
        // Test 2: start_with_zero
        // Description: Writing zero should NOT start the timer.
        // =============================================
        $display("Running: start_with_zero");
        // Write value 0
        wb_write(32'd0);
        // Check that timer is not running: read back value should remain 0
        wait_negedge_clks(3);
        wb_read(read_data);
        if (read_data != 32'd0) begin
            $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] start_with_zero: Timer started running after zero write. Read value: %0d", read_data);
        end
        // Also check o_int is not asserted
        if (o_int !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] start_with_zero: o_int asserted after zero write.");
        end
        // Reset for next test
        apply_reset();

        // =============================================
        // Test 3: stop_on_zero_no_reload
        // Description: Timer stops when reaching zero and auto-reload is disabled.
        // =============================================
        $display("Running: stop_on_zero_no_reload");
        // Disable auto-reload by writing a value with MSB=0 (RELOADABLE=1, so MSB controls reload)
        // Write value 3 with MSB=0 (auto-reload disabled)
        wb_write(32'd3);

        // The timer counts down on each posedge of i_clk when i_ce is high and running.
        // After write completes, the timer value is 3.
        // Cycle 1: 3 -> 2
        // Cycle 2: 2 -> 1
        // Cycle 3: 1 -> 0, o_int asserts at this posedge
        // We wait 3 posedge cycles for the countdown to complete, then sample o_int
        // at the next negedge to ensure it has settled.
        wait_clks(3);
        @(negedge i_clk);  // Sample at negedge after o_int should be stable

        // Capture o_int BEFORE any Wishbone read, since a read may clear it
        o_int_captured = o_int;

        // Now check that o_int was asserted
        if (o_int_captured !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] stop_on_zero_no_reload: o_int not asserted when timer reached zero.");
        end

        // Now read back the timer value to verify it stopped at 0
        wb_read(read_data);
        if (read_data != 32'd0) begin
            $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] stop_on_zero_no_reload: Timer did not stop at zero. Read value: %0d", read_data);
        end

        // Verify timer is not running: wait more clocks and check value stays 0
        wait_negedge_clks(5);
        wb_read(read_data);
        if (read_data != 32'd0) begin
            $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] stop_on_zero_no_reload: Timer restarted after reaching zero. Read value: %0d", read_data);
        end
        // Reset for next test
        apply_reset();

        // =============================================
        // Test 4: reset_asserted
        // Description: Timer stops running when reset is asserted.
        // =============================================
        $display("Running: reset_asserted");
        // Start timer with non-zero value
        wb_write(32'd100);
        // Let it run for a few clocks
        wait_negedge_clks(5);
        // Assert reset
        i_rst = 1'b1;
        @(negedge i_clk);
        @(negedge i_clk);
        i_rst = 1'b0;
        @(negedge i_clk);
        // After reset, timer should be stopped and value should be 0
        wb_read(read_data);
        if (read_data != 32'd0) begin
            $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] reset_asserted: Timer value not zero after reset. Read value: %0d", read_data);
        end
        // Check o_int is deasserted after reset
        if (o_int !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] reset_asserted: o_int not deasserted after reset.");
        end
        // Verify timer is not running: wait and check value stays 0
        wait_negedge_clks(5);
        wb_read(read_data);
        if (read_data != 32'd0) begin
            $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] reset_asserted: Timer restarted after reset. Read value: %0d", read_data);
        end

        // All tests passed
        $display("PASS: [REQ_RUNNING_CONTROL]");
        $finish;
    end

endmodule
