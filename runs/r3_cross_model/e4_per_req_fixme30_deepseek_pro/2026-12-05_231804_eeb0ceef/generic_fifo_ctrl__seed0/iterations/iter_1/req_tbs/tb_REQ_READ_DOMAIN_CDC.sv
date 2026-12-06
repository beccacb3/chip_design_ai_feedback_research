module tb_REQ_READ_DOMAIN_CDC;

    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;

    // DUT signals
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

    // Expected state tracking
    integer expected_writes;
    integer expected_reads;
    integer expected_fifo_count;

    // Task to initialize all signals
    task automatic init();
        wclk = 0;
        rclk = 0;
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        expected_writes = 0;
        expected_reads = 0;
        expected_fifo_count = 0;
        repeat(5) @(posedge wclk);
        repeat(5) @(posedge rclk);
    endtask

    // Task to reset write domain
    task automatic reset_write_domain();
        @(negedge wclk);
        wrst_n = 0;
        wen = 0;
        @(negedge wclk);
        wrst_n = 1;
        @(negedge wclk);
        expected_writes = 0;
        expected_fifo_count = expected_writes - expected_reads;
    endtask

    // Task to reset read domain
    task automatic reset_read_domain();
        @(negedge rclk);
        rrst_n = 0;
        ren = 0;
        @(negedge rclk);
        rrst_n = 1;
        @(negedge rclk);
        expected_reads = 0;
        expected_fifo_count = expected_writes - expected_reads;
    endtask

    // Task to perform a write operation
    task automatic do_write();
        @(negedge wclk);
        wen = 1;
        @(negedge wclk);
        wen = 0;
        expected_writes = expected_writes + 1;
        expected_fifo_count = expected_writes - expected_reads;
    endtask

    // Task to perform a read operation
    task automatic do_read();
        @(negedge rclk);
        ren = 1;
        @(negedge rclk);
        ren = 0;
        expected_reads = expected_reads + 1;
        expected_fifo_count = expected_writes - expected_reads;
    endtask

    // Task to wait for specified number of read clock cycles
    task automatic wait_rclk(int cycles);
        repeat(cycles) @(negedge rclk);
    endtask

    // Task to wait for specified number of write clock cycles
    task automatic wait_wclk(int cycles);
        repeat(cycles) @(negedge wclk);
    endtask

    // Task to wait for write pointer to propagate to read domain
    // After a write, the write pointer must cross clock domains through
    // the two-stage synchronizer. We wait enough read clock cycles for
    // the Gray-coded pointer to pass through wr_gray_reg -> wr_gray_meta -> wr_gray_sync
    task automatic wait_write_sync();
        // Wait sufficient read clock cycles for two-stage synchronization
        // plus some margin for clock domain crossing
        wait_rclk(10);
    endtask

    // Task to check FIFO empty condition
    task automatic check_rempty(logic expected_empty);
        if (rempty !== expected_empty) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rempty mismatch. Expected %0b, got %0b",
                   expected_empty, rempty);
        end
    endtask

    // Task to check FIFO almost empty condition
    task automatic check_ralmost_empty(logic expected_almost_empty);
        if (ralmost_empty !== expected_almost_empty) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] ralmost_empty mismatch. Expected %0b, got %0b",
                   expected_almost_empty, ralmost_empty);
        end
    endtask

    // Task to check that read address is at expected value
    task automatic check_mem_raddr(logic [AWIDTH:0] expected_addr);
        if (mem_raddr !== expected_addr) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] mem_raddr mismatch. Expected %0d, got %0d",
                   expected_addr, mem_raddr);
        end
    endtask

    // Main test sequence
    initial begin
        $display("Starting REQ_READ_DOMAIN_CDC testbench...");

        // Initialize
        init();

        // ============================================
        // Scenario 1: read_domain_reset
        // Description: When clock crossing is enabled and the read reset is asserted,
        // the read domain synchronization registers (rd_gray_reg, wr_gray_meta, wr_gray_sync)
        // must be cleared to zero.
        //
        // Verification approach: Since internal signals are not accessible, we verify
        // the observable effects of the reset:
        // - After read reset, rempty must be asserted (FIFO appears empty to read domain)
        // - mem_raddr must be 0 (read pointer reset)
        // - After writes and read reset, the read domain must see the FIFO as empty
        //   regardless of previous writes, because the sync registers are cleared
        // ============================================
        $display("Test 1: read_domain_reset");

        // First, perform some operations to set non-zero values in the synchronization registers
        reset_write_domain();
        reset_read_domain();

        // Perform a few writes to advance write pointer
        repeat(3) do_write();

        // Wait for write pointer to cross to read domain
        wait_write_sync();

        // After writes propagate, FIFO should not be empty from read perspective
        if (rempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] read_domain_reset: Expected rempty=0 after writes propagated, got %0b", rempty);
        end

        // Now assert read reset - this should clear the read domain sync registers
        @(negedge rclk);
        rrst_n = 0;
        @(negedge rclk);

        // After read reset, the read domain should see FIFO as empty
        // because rd_gray_reg, wr_gray_meta, wr_gray_sync are all cleared to 0
        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] read_domain_reset: rempty not asserted after read reset. Expected 1, got %0b", rempty);
        end

        // mem_raddr should be 0 after read reset
        if (mem_raddr !== '0) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] read_domain_reset: mem_raddr not 0 after read reset. Expected 0, got %0d", mem_raddr);
        end

        // ralmost_empty should be asserted (FIFO count is 0 from read perspective)
        if (ralmost_empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] read_domain_reset: ralmost_empty not asserted after read reset. Expected 1, got %0b", ralmost_empty);
        end

        $display("Test 1 PASSED: read_domain_reset");

        // Release read reset
        @(negedge rclk);
        rrst_n = 1;
        @(negedge rclk);

        // After releasing read reset, the read domain should still see empty
        // because the sync registers were cleared and no new writes have propagated
        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] read_domain_reset: rempty not asserted after read reset release. Expected 1, got %0b", rempty);
        end

        // ============================================
        // Scenario 2: write_pointer_crossing
        // Description: When clock crossing is enabled, the read domain synchronization
        // registers must be updated on the read clock: rd_gray_reg captures the current
        // read Gray code, and the write Gray code is passed through the two-stage synchronizer.
        //
        // Verification approach:
        // - After writes, the read domain must eventually see the updated FIFO level
        //   (rempty deasserted, ralmost_empty updated according to threshold)
        // - The propagation delay should be consistent with a two-stage synchronizer
        // - After reads, the read pointer updates must be reflected in rd_gray_reg
        //   (observable through mem_raddr changes and rempty/ralmost_empty updates)
        // ============================================
        $display("Test 2: write_pointer_crossing");

        // Reset both domains to start from known state
        reset_write_domain();
        reset_read_domain();

        // Verify initial state: FIFO should be empty
        check_rempty(1'b1);
        check_ralmost_empty(1'b1);
        check_mem_raddr('0);

        // Perform a write operation to advance write pointer
        do_write();

        // Immediately after write (before synchronization), read domain may still see empty
        // This is expected because the write pointer hasn't crossed clock domains yet

        // Wait for the write pointer to propagate through the two-stage synchronizer
        wait_write_sync();

        // After synchronization, the read domain should see the FIFO is not empty
        if (rempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write_pointer_crossing: rempty not deasserted after write synchronization. Expected 0, got %0b", rempty);
        end

        // With 1 item in FIFO and ALMOST_EMPTY_THRESH=1, ralmost_empty should be asserted
        if (ralmost_empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write_pointer_crossing: ralmost_empty not asserted with 1 item. Expected 1, got %0b", ralmost_empty);
        end

        // Perform a read to consume the item
        do_read();

        // After read, FIFO should be empty again
        wait_rclk(2);
        check_rempty(1'b1);
        check_ralmost_empty(1'b1);

        // mem_raddr should have advanced to 1
        check_mem_raddr(1);

        $display("Test 2 PASSED: write_pointer_crossing");

        // ============================================
        // Scenario 3: write_pointer_settled
        // Description: After write pointer changes propagate through the synchronizer,
        // the synchronized value should remain stable when no new writes occur.
        //
        // Verification approach:
        // - Write data, wait for synchronization, capture FIFO status
        // - Wait several cycles without writes, verify status remains stable
        // - Perform another write, verify status updates accordingly
        // ============================================
        $display("Test 3: write_pointer_settled");

        // Reset both domains
        reset_write_domain();
        reset_read_domain();

        // Perform a write to set a known write pointer value
        do_write();

        // Wait for synchronization to complete
        wait_write_sync();

        // Capture the FIFO status after first write
        logic captured_rempty;
        logic captured_ralmost_empty;
        logic [AWIDTH:0] captured_mem_raddr;
        captured_rempty = rempty;
        captured_ralmost_empty = ralmost_empty;
        captured_mem_raddr = mem_raddr;

        // Verify FIFO is not empty after write
        if (captured_rempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write_pointer_settled: FIFO should not be empty after write. Got rempty=%0b", captured_rempty);
        end

        // Wait several more read clock cycles without any write activity
        wait_rclk(10);

        // Verify that FIFO status remains stable (no new writes)
        if (rempty !== captured_rempty) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write_pointer_settled: rempty changed without new writes. Expected %0b, got %0b",
                   captured_rempty, rempty);
        end
        if (ralmost_empty !== captured_ralmost_empty) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write_pointer_settled: ralmost_empty changed without new writes. Expected %0b, got %0b",
                   captured_ralmost_empty, ralmost_empty);
        end
        if (mem_raddr !== captured_mem_raddr) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write_pointer_settled: mem_raddr changed without new writes. Expected %0d, got %0d",
                   captured_mem_raddr, mem_raddr);
        end

        // Perform another write to change the write pointer
        do_write();

        // Wait for new value to propagate
        wait_write_sync();

        // Verify that FIFO status has updated (now 2 items)
        // With 2 items and ALMOST_EMPTY_THRESH=1, ralmost_empty should be deasserted
        if (rempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write_pointer_settled: rempty should be 0 with 2 items. Got %0b", rempty);
        end
        if (ralmost_empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write_pointer_settled: ralmost_empty should be 0 with 2 items. Got %0b", ralmost_empty);
        end

        // Verify that the status is different from the old captured value
        if (ralmost_empty === captured_ralmost_empty && captured_ralmost_empty === 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write_pointer_settled: ralmost_empty did not change after new write. Old=%0b, New=%0b",
                   captured_ralmost_empty, ralmost_empty);
        end

        $display("Test 3 PASSED: write_pointer_settled");

        // ============================================
        // Additional checks for read domain synchronization
        // ============================================

        // Test multiple sequential writes to ensure proper tracking
        $display("Test 4: Multiple sequential writes synchronization");

        reset_write_domain();
        reset_read_domain();

        // Perform multiple writes and verify FIFO level tracking
        for (int i = 0; i < 5; i++) begin
            do_write();
            // Wait for synchronization
            wait_write_sync();

            // After each write propagates, FIFO should not be empty
            if (rempty !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] Multiple writes: rempty should be 0 after write %0d. Got %0b", i, rempty);
            end

            // Check ralmost_empty based on threshold
            // ALMOST_EMPTY_THRESH = 1, so ralmost_empty should be 1 when count <= 1
            if (i < 1) begin
                if (ralmost_empty !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] Multiple writes: ralmost_empty should be 1 with %0d items. Got %0b", i+1, ralmost_empty);
                end
            end else begin
                if (ralmost_empty !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] Multiple writes: ralmost_empty should be 0 with %0d items. Got %0b", i+1, ralmost_empty);
                end
            end
        end

        $display("Test 4 PASSED: Multiple sequential writes synchronization");

        // Test that read pointer updates are reflected in read domain outputs
        $display("Test 5: Read pointer tracking via observable outputs");

        reset_write_domain();
        reset_read_domain();

        // Perform writes so FIFO is not empty
        repeat(3) do_write();
        wait_write_sync();

        // Verify initial read address is 0
        check_mem_raddr('0);

        // Perform reads and check mem_raddr updates
        for (int i = 0; i < 3; i++) begin
            do_read();
            wait_rclk(2);

            // Check that mem_raddr advances with each read
            // After i+1 reads, mem_raddr should be (i+1) mod RAM_DEPTH
            logic [AWIDTH:0] expected_raddr;
            expected_raddr = (i + 1) % RAM_DEPTH;
            if (mem_raddr !== expected_raddr) begin
                $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] Read pointer tracking: mem_raddr mismatch after read %0d. Expected %0d, got %0d",
                       i, expected_raddr, mem_raddr);
            end
        end

        // After all reads, FIFO should be empty
        check_rempty(1'b1);
        check_ralmost_empty(1'b1);

        $display("Test 5 PASSED: Read pointer tracking via observable outputs");

        // Test that write pointer synchronization works after read reset
        $display("Test 6: Write pointer re-synchronization after read reset");

        reset_write_domain();
        reset_read_domain();

        // Perform writes
        repeat(2) do_write();
        wait_write_sync();

        // Verify FIFO is not empty
        if (rempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] re-sync: rempty should be 0 after writes. Got %0b", rempty);
        end

        // Assert read reset
        @(negedge rclk);
        rrst_n = 0;
        @(negedge rclk);
        rrst_n = 1;
        @(negedge rclk);

        // After read reset, FIFO should appear empty to read domain
        check_rempty(1'b1);

        // Perform more writes
        repeat(2) do_write();
        wait_write_sync();

        // After new writes propagate, FIFO should not be empty
        if (rempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] re-sync: rempty should be 0 after new writes. Got %0b", rempty);
        end

        // Should be able to read the new data
        do_read();
        wait_rclk(2);
        if (rempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] re-sync: rempty should be 0 after 1 read (1 remaining). Got %0b", rempty);
        end

        do_read();
        wait_rclk(2);
        check_rempty(1'b1);

        $display("Test 6 PASSED: Write pointer re-synchronization after read reset");

        // All tests passed
        $display("PASS: [REQ_READ_DOMAIN_CDC]");
        $finish;
    end

endmodule
