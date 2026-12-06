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

    // Simulation timeout guard
    localparam int TIMEOUT_CYCLES = 10000;
    int cycle_count;

    // Clock generation
    initial begin
        wclk = 1'b0;
        forever #5 wclk = ~wclk;  // 100 MHz write clock
    end

    initial begin
        rclk = 1'b0;
        forever #7 rclk = ~rclk;  // ~71.4 MHz read clock
    end

    // Timeout counter on write clock
    always @(posedge wclk) begin
        cycle_count <= cycle_count + 1;
        if (cycle_count > TIMEOUT_CYCLES) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] Simulation timed out after %0d write clock cycles", TIMEOUT_CYCLES);
        end
    end

    // Task to wait for a specified number of rising edges of a clock
    task automatic wait_clk_cycles(input int cycles, input logic clk);
        repeat (cycles) @(posedge clk);
    endtask

    // Task to apply write reset asynchronously
    task automatic apply_write_reset();
        // Assert reset asynchronously (away from clock edge)
        @(negedge wclk);
        wrst_n = 1'b0;
        // Hold reset for multiple cycles to ensure internal state clears
        wait_clk_cycles(5, wclk);
        // Deassert reset away from clock edge
        @(negedge wclk);
        wrst_n = 1'b1;
        // Wait for reset deassertion to propagate
        wait_clk_cycles(3, wclk);
    endtask

    // Task to apply read reset asynchronously
    task automatic apply_read_reset();
        // Assert reset asynchronously (away from clock edge)
        @(negedge rclk);
        rrst_n = 1'b0;
        // Hold reset for multiple cycles to ensure internal state clears
        wait_clk_cycles(5, rclk);
        // Deassert reset away from clock edge
        @(negedge rclk);
        rrst_n = 1'b1;
        // Wait for reset deassertion to propagate
        wait_clk_cycles(3, rclk);
    endtask

    // Task to perform a write operation
    task automatic do_write();
        @(negedge wclk);
        wen = 1'b1;
        @(negedge wclk);
        wen = 1'b0;
    endtask

    // Task to perform a read operation
    task automatic do_read();
        @(negedge rclk);
        ren = 1'b1;
        @(negedge rclk);
        ren = 1'b0;
    endtask

    // Task to check read domain synchronization registers after reset
    task automatic check_read_domain_reset();
        // After read reset, rd_gray_reg, wr_gray_meta, wr_gray_sync should be 0.
        // We verify this indirectly: after read reset, the read side should see
        // the FIFO as empty (rempty=1) regardless of any previous writes.
        // Also, after reset, a write followed by a read should work correctly,
        // indicating the synchronization registers were properly cleared.
        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] After read reset, rempty should be 1, got %b", rempty);
        end
        if (ralmost_empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] After read reset, ralmost_empty should be 1, got %b", ralmost_empty);
        end
        // Verify that a write followed by a read works correctly after read reset
        do_write();
        wait_clk_cycles(5, rclk);
        if (rempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] After read reset and write, rempty should be 0, got %b", rempty);
        end
        do_read();
        wait_clk_cycles(3, rclk);
        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] After read reset, write, and read, rempty should be 1, got %b", rempty);
        end
    endtask

    // Task to check write pointer crossing to read domain
    task automatic check_write_pointer_crossing();
        // Write some data, then verify that the read side sees the data.
        // This confirms that the write pointer crossed to the read domain correctly
        // through the two-stage synchronizer (wr_gray -> wr_gray_meta -> wr_gray_sync).
        integer i;
        for (i = 0; i < 3; i++) begin
            do_write();
        end
        // Wait for synchronization to complete (at least 2 read clock cycles + margin)
        wait_clk_cycles(8, rclk);
        // Now the read side should see the FIFO as not empty
        if (rempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] After writes, rempty should be 0 (write pointer crossing), got %b", rempty);
        end
        // Read the data back
        for (i = 0; i < 3; i++) begin
            do_read();
        end
        // After reading all data, FIFO should be empty again
        wait_clk_cycles(5, rclk);
        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] After reading all data, rempty should be 1, got %b", rempty);
        end
    endtask

    // Task to check write pointer settled (no new writes, read side stabilizes)
    task automatic check_write_pointer_settled();
        // Write one piece of data
        do_write();
        // Wait for the write pointer to synchronize to the read domain
        wait_clk_cycles(8, rclk);
        // Verify data is visible
        if (rempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] After write, rempty should be 0, got %b", rempty);
        end
        // Read the data
        do_read();
        // Wait for the read pointer to synchronize back to the write domain
        wait_clk_cycles(8, wclk);
        // Now the FIFO should be empty and stable
        wait_clk_cycles(3, rclk);
        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] After write pointer settled and read, rempty should be 1, got %b", rempty);
        end
        // Write again to ensure the settled state didn't corrupt anything
        do_write();
        wait_clk_cycles(8, rclk);
        if (rempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] After settled state and new write, rempty should be 0, got %b", rempty);
        end
        do_read();
        wait_clk_cycles(5, rclk);
        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] After settled state read, rempty should be 1, got %b", rempty);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        cycle_count = 0;
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        wen = 1'b0;
        ren = 1'b0;

        // Wait for clocks to start toggling
        wait_clk_cycles(2, wclk);
        wait_clk_cycles(2, rclk);

        // Apply initial resets to both domains
        apply_write_reset();
        apply_read_reset();

        // Scenario 1: read_domain_reset
        $display("Running read_domain_reset scenario...");
        // Write some data before read reset to ensure synchronization registers have non-zero values
        do_write();
        do_write();
        // Wait for write pointers to synchronize to read domain
        wait_clk_cycles(8, rclk);
        // Verify data is visible before reset
        if (rempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] Before read reset, rempty should be 0 after writes, got %b", rempty);
        end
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
        wait_clk_cycles(15, rclk);
        // Verify not empty
        if (rempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] After stress writes, rempty should be 0, got %b", rempty);
        end
        // Read all data
        for (int i = 0; i < RAM_DEPTH - 1; i++) begin
            do_read();
        end
        wait_clk_cycles(10, rclk);
        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] After stress test, rempty should be 1, got %b", rempty);
        end
        $display("Additional stress test passed.");

        // All checks passed
        $display("PASS: [REQ_READ_DOMAIN_CDC]");
        $finish;
    end

endmodule
