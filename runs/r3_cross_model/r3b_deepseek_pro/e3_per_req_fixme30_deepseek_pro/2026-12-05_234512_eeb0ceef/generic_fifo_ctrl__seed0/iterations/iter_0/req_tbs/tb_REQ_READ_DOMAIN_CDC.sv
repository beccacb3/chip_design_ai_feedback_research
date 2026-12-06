module tb_REQ_READ_DOMAIN_CDC;

    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;

    // Testbench signals
    logic wclk;
    logic wrst_n;
    logic wen;
    logic wfull;
    logic walmost_full;
    logic mem_wen;
    logic [AWIDTH:0] mem_waddr;
    logic rclk;
    logic rrst_n;
    logic ren;
    logic rempty;
    logic ralmost_empty;
    logic mem_ren;
    logic [AWIDTH:0] mem_raddr;

    // DUT instantiation
    generic_fifo_ctrl #(
        .AWIDTH(AWIDTH),
        .RAM_DEPTH(RAM_DEPTH),
        .EARLY_READ(EARLY_READ),
        .CLOCK_CROSSING(CLOCK_CROSSING),
        .ALMOST_EMPTY_THRESH(ALMOST_EMPTY_THRESH),
        .ALMOST_FULL_THRESH(ALMOST_FULL_THRESH)
    ) dut (
        .wclk(wclk),
        .wrst_n(wrst_n),
        .wen(wen),
        .wfull(wfull),
        .walmost_full(walmost_full),
        .mem_wen(mem_wen),
        .mem_waddr(mem_waddr),
        .rclk(rclk),
        .rrst_n(rrst_n),
        .ren(ren),
        .rempty(rempty),
        .ralmost_empty(ralmost_empty),
        .mem_ren(mem_ren),
        .mem_raddr(mem_raddr)
    );

    // Clock generation
    always #5 wclk = ~wclk;  // 100 MHz write clock
    always #7 rclk = ~rclk;  // ~71.4 MHz read clock

    // Task to wait for a specified number of rising edges of a clock
    task automatic wait_clk_cycles(input int cycles, input logic clk);
        repeat (cycles) @(posedge clk);
    endtask

    // Task to apply write reset
    task automatic apply_write_reset();
        wrst_n = 1'b0;
        @(posedge wclk);
        wrst_n = 1'b1;
        @(posedge wclk);
    endtask

    // Task to apply read reset
    task automatic apply_read_reset();
        rrst_n = 1'b0;
        @(posedge rclk);
        rrst_n = 1'b1;
        @(posedge rclk);
    endtask

    // Task to perform a write operation
    task automatic do_write();
        @(posedge wclk);
        wen = 1'b1;
        @(posedge wclk);
        wen = 1'b0;
    endtask

    // Task to perform a read operation
    task automatic do_read();
        @(posedge rclk);
        ren = 1'b1;
        @(posedge rclk);
        ren = 1'b0;
    endtask

    // Task to check read domain synchronization registers after reset
    task automatic check_read_domain_reset();
        // After read reset, rd_gray_reg, wr_gray_meta, wr_gray_sync should be 0
        // We can't directly access internal signals, so we infer their state
        // by checking that the FIFO appears empty from the read side and that
        // subsequent operations behave correctly.
        // The specification says: "When clock crossing is enabled and the read reset
        // is asserted, the read domain synchronization registers (rd_gray_reg,
        // wr_gray_meta, wr_gray_sync) must be cleared to zero."
        // We verify this indirectly: after read reset, the read side should see
        // the FIFO as empty (rempty=1) regardless of any previous writes.
        // Also, after reset, a write followed by a read should work correctly,
        // indicating the synchronization registers were properly cleared.
        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] After read reset, rempty should be 1");
        end
        if (ralmost_empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] After read reset, ralmost_empty should be 1");
        end
    endtask

    // Task to check write pointer crossing to read domain
    task automatic check_write_pointer_crossing();
        // Write some data, then verify that the read side sees the data
        // This confirms that the write pointer crossed to the read domain correctly
        // through the two-stage synchronizer (wr_gray -> wr_gray_meta -> wr_gray_sync)
        integer i;
        for (i = 0; i < 3; i++) begin
            do_write();
        end
        // Wait for synchronization to complete (at least 2 read clock cycles + some margin)
        wait_clk_cycles(5, rclk);
        // Now the read side should see the FIFO as not empty
        if (rempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] After writes, rempty should be 0 (write pointer crossing)");
        end
        // Read the data back
        for (i = 0; i < 3; i++) begin
            do_read();
        end
        // After reading all data, FIFO should be empty again
        wait_clk_cycles(3, rclk);
        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] After reading all data, rempty should be 1");
        end
    endtask

    // Task to check write pointer settled (no new writes, read side stabilizes)
    task automatic check_write_pointer_settled();
        // Write one piece of data
        do_write();
        // Wait for the write pointer to synchronize to the read domain
        wait_clk_cycles(5, rclk);
        // Read the data
        do_read();
        // Wait for the read pointer to synchronize back to the write domain
        wait_clk_cycles(5, wclk);
        // Now the FIFO should be empty and stable
        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] After write pointer settled and read, rempty should be 1");
        end
        // Write again to ensure the settled state didn't corrupt anything
        do_write();
        wait_clk_cycles(5, rclk);
        if (rempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] After settled state and new write, rempty should be 0");
        end
        do_read();
        wait_clk_cycles(3, rclk);
        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] After settled state read, rempty should be 1");
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        wclk = 1'b0;
        rclk = 1'b0;
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        wen = 1'b0;
        ren = 1'b0;

        // Apply resets
        apply_write_reset();
        apply_read_reset();

        // Scenario 1: read_domain_reset
        $display("Running read_domain_reset scenario...");
        // Write some data before read reset to ensure synchronization registers have non-zero values
        do_write();
        do_write();
        wait_clk_cycles(5, rclk);
        // Now apply read reset
        apply_read_reset();
        // Check that read domain synchronization registers are cleared
        check_read_domain_reset();
        $display("read_domain_reset scenario passed.");

        // Scenario 2: write_pointer_crossing
        $display("Running write_pointer_crossing scenario...");
        // Reset both domains to start clean
        apply_write_reset();
        apply_read_reset();
        // Verify write pointer crossing through the two-stage synchronizer
        check_write_pointer_crossing();
        $display("write_pointer_crossing scenario passed.");

        // Scenario 3: write_pointer_settled
        $display("Running write_pointer_settled scenario...");
        // Reset both domains to start clean
        apply_write_reset();
        apply_read_reset();
        // Verify that after writes stop, the read side stabilizes correctly
        check_write_pointer_settled();
        $display("write_pointer_settled scenario passed.");

        // Additional corner case: multiple writes and reads to stress the synchronization
        $display("Running additional stress test...");
        apply_write_reset();
        apply_read_reset();
        // Write until almost full
        for (int i = 0; i < RAM_DEPTH - 1; i++) begin
            do_write();
        end
        wait_clk_cycles(10, rclk);
        // Read all data
        for (int i = 0; i < RAM_DEPTH - 1; i++) begin
            do_read();
        end
        wait_clk_cycles(5, rclk);
        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] After stress test, rempty should be 1");
        end
        $display("Additional stress test passed.");

        // All checks passed
        $display("PASS: [REQ_READ_DOMAIN_CDC]");
        $finish;
    end

endmodule
