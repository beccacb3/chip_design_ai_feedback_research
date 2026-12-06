module tb_REQ_WRITE_DOMAIN_CDC;

    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;

    // Testbench signals
    logic              wclk;
    logic              wrst_n;
    logic              wen;
    logic              wfull;
    logic              walmost_full;
    logic              mem_wen;
    logic [AWIDTH:0]   mem_waddr;
    logic              rclk;
    logic              rrst_n;
    logic              ren;
    logic              rempty;
    logic              ralmost_empty;
    logic              mem_ren;
    logic [AWIDTH:0]   mem_raddr;

    // DUT instantiation
    generic_fifo_ctrl #(
        .AWIDTH              (AWIDTH),
        .RAM_DEPTH           (RAM_DEPTH),
        .EARLY_READ          (EARLY_READ),
        .CLOCK_CROSSING      (CLOCK_CROSSING),
        .ALMOST_EMPTY_THRESH (ALMOST_EMPTY_THRESH),
        .ALMOST_FULL_THRESH  (ALMOST_FULL_THRESH)
    ) dut (
        .wclk          (wclk),
        .wrst_n        (wrst_n),
        .wen           (wen),
        .wfull         (wfull),
        .walmost_full  (walmost_full),
        .mem_wen       (mem_wen),
        .mem_waddr     (mem_waddr),
        .rclk          (rclk),
        .rrst_n        (rrst_n),
        .ren           (ren),
        .rempty        (rempty),
        .ralmost_empty (ralmost_empty),
        .mem_ren       (mem_ren),
        .mem_raddr     (mem_raddr)
    );

    // Clock generation
    always #5 wclk = ~wclk;  // 100 MHz write clock
    always #7 rclk = ~rclk;  // ~71.4 MHz read clock (asymmetric for CDC testing)

    // Task to check write domain synchronization registers are zero
    task automatic check_wr_sync_regs_zero();
        if (dut.wr_gray_reg !== '0) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] After write reset, wr_gray_reg is not zero. Got %0d", dut.wr_gray_reg);
        end
        if (dut.rd_gray_meta !== '0) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] After write reset, rd_gray_meta is not zero. Got %0d", dut.rd_gray_meta);
        end
        if (dut.rd_gray_sync !== '0) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] After write reset, rd_gray_sync is not zero. Got %0d", dut.rd_gray_sync);
        end
    endtask

    // Task to apply write reset and check zero while reset is active
    task automatic apply_write_reset_and_check();
        @(negedge wclk);
        wrst_n = 1'b0;
        @(negedge wclk);  // One full cycle with reset asserted
        // Check while reset is still asserted (before deassertion)
        check_wr_sync_regs_zero();
        @(negedge wclk);
        wrst_n = 1'b1;
        @(negedge wclk);
    endtask

    // Task to apply read reset
    task automatic apply_read_reset();
        @(negedge rclk);
        rrst_n = 1'b0;
        @(negedge rclk);
        @(negedge rclk);
        rrst_n = 1'b1;
        @(negedge rclk);
    endtask

    // Task to apply both resets simultaneously (for initialization)
    task automatic apply_both_resets();
        // Assert both resets
        @(negedge wclk);
        wrst_n = 1'b0;
        @(negedge rclk);
        rrst_n = 1'b0;
        // Hold for two cycles in each domain
        @(negedge wclk);
        @(negedge rclk);
        @(negedge wclk);
        @(negedge rclk);
        // Deassert write reset, check zero
        wrst_n = 1'b1;
        @(negedge wclk);
        // Deassert read reset
        rrst_n = 1'b1;
        @(negedge rclk);
        @(negedge wclk);
        @(negedge rclk);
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

    // Task to wait for synchronization (4 write clock cycles for 2-stage sync + margin)
    task automatic wait_write_sync();
        repeat(4) @(negedge wclk);
    endtask

    // Task to wait for read domain to process and register its own pointer
    task automatic wait_read_domain_stable();
        repeat(4) @(negedge rclk);
    endtask

    // Function to convert binary to Gray code
    function automatic logic [AWIDTH:0] bin2gray(input logic [AWIDTH:0] bin);
        bin2gray = bin ^ (bin >> 1);
    endfunction

    // Expected values tracking
    logic [AWIDTH:0] expected_wr_ptr;
    logic [AWIDTH:0] expected_rd_ptr;
    logic [AWIDTH:0] expected_wr_gray;
    logic [AWIDTH:0] expected_rd_gray;

    // Initial block for test execution
    initial begin
        // Initialize signals
        wclk = 1'b0;
        rclk = 1'b0;
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        wen = 1'b0;
        ren = 1'b0;
        expected_wr_ptr = '0;
        expected_rd_ptr = '0;
        expected_wr_gray = '0;
        expected_rd_gray = '0;

        // Apply both resets at start to initialize all domains
        apply_both_resets();

        // ============================================
        // Scenario 1: write_domain_reset
        // ============================================
        $display("Starting write_domain_reset scenario...");

        // Apply write reset and check zero while reset is active
        apply_write_reset_and_check();

        $display("write_domain_reset scenario PASSED");

        // ============================================
        // Scenario 2: read_pointer_crossing
        // ============================================
        $display("Starting read_pointer_crossing scenario...");

        // Reset both domains to start from known state
        apply_both_resets();

        // Verify initial state after both resets
        check_wr_sync_regs_zero();

        // Reset expected pointers
        expected_wr_ptr = '0;
        expected_rd_ptr = '0;

        // Write 3 items
        repeat(3) begin
            do_write();
            expected_wr_ptr = expected_wr_ptr + 1'b1;
        end

        // Wait for write pointer to synchronize to read domain
        wait_read_domain_stable();

        // Now perform 2 reads to advance read pointer
        repeat(2) begin
            do_read();
            expected_rd_ptr = expected_rd_ptr + 1'b1;
        end

        // Calculate expected Gray code for read pointer
        expected_rd_gray = bin2gray(expected_rd_ptr);

        // Wait for read pointer to be registered in read domain and synchronize to write domain
        wait_read_domain_stable();
        wait_write_sync();

        // Check that rd_gray_sync in write domain matches expected read Gray code
        if (dut.rd_gray_sync !== expected_rd_gray) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync does not match expected read Gray code. Expected: %0d, Got: %0d",
                   expected_rd_gray, dut.rd_gray_sync);
        end

        // Check that wr_gray_reg captures current write Gray code
        expected_wr_gray = bin2gray(expected_wr_ptr);
        if (dut.wr_gray_reg !== expected_wr_gray) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] wr_gray_reg does not match expected write Gray code. Expected: %0d, Got: %0d",
                   expected_wr_gray, dut.wr_gray_reg);
        end

        $display("read_pointer_crossing scenario PASSED");

        // ============================================
        // Scenario 3: read_pointer_settled
        // ============================================
        $display("Starting read_pointer_settled scenario...");

        // Reset both domains again
        apply_both_resets();

        // Verify initial state
        check_wr_sync_regs_zero();

        // Reset expected pointers
        expected_wr_ptr = '0;
        expected_rd_ptr = '0;

        // Write 5 items
        repeat(5) begin
            do_write();
            expected_wr_ptr = expected_wr_ptr + 1'b1;
        end

        // Wait for write pointer to synchronize to read domain
        wait_read_domain_stable();

        // Read 1 item
        do_read();
        expected_rd_ptr = expected_rd_ptr + 1'b1;

        // Wait for read pointer to be registered in read domain and synchronize to write domain
        wait_read_domain_stable();
        wait_write_sync();

        // Now the read pointer should be settled at 1
        // Check that rd_gray_sync reflects the settled read pointer
        expected_rd_gray = bin2gray(expected_rd_ptr);
        if (dut.rd_gray_sync !== expected_rd_gray) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] After read pointer settled, rd_gray_sync does not match. Expected: %0d, Got: %0d",
                   expected_rd_gray, dut.rd_gray_sync);
        end

        // Perform another write to verify wr_gray_reg updates
        do_write();
        expected_wr_ptr = expected_wr_ptr + 1'b1;
        expected_wr_gray = bin2gray(expected_wr_ptr);

        // Check wr_gray_reg updates on write clock
        @(negedge wclk);
        if (dut.wr_gray_reg !== expected_wr_gray) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] wr_gray_reg not updated correctly after write. Expected: %0d, Got: %0d",
                   expected_wr_gray, dut.wr_gray_reg);
        end

        // Verify that rd_gray_sync remains stable (settled) when no new reads occur
        repeat(3) @(negedge wclk);
        if (dut.rd_gray_sync !== expected_rd_gray) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync changed unexpectedly when read pointer should be settled. Expected: %0d, Got: %0d",
                   expected_rd_gray, dut.rd_gray_sync);
        end

        // Now perform another read and verify the synchronization chain updates
        do_read();
        expected_rd_ptr = expected_rd_ptr + 1'b1;
        expected_rd_gray = bin2gray(expected_rd_ptr);

        // Wait for the new read pointer to propagate through the synchronizer
        wait_read_domain_stable();
        wait_write_sync();

        // Check that rd_gray_sync updates to new value
        if (dut.rd_gray_sync !== expected_rd_gray) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync not updated after read pointer change. Expected: %0d, Got: %0d",
                   expected_rd_gray, dut.rd_gray_sync);
        end

        $display("read_pointer_settled scenario PASSED");

        // ============================================
        // Additional checks: Verify two-stage synchronizer behavior
        // ============================================
        $display("Starting two-stage synchronizer verification...");

        // Reset both domains
        apply_both_resets();

        // Reset expected pointers
        expected_wr_ptr = '0;
        expected_rd_ptr = '0;

        // Write one item to advance write pointer
        do_write();
        expected_wr_ptr = 1;
        expected_wr_gray = bin2gray(expected_wr_ptr);

        // Check wr_gray_reg captures write Gray code immediately
        @(negedge wclk);
        if (dut.wr_gray_reg !== expected_wr_gray) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] wr_gray_reg not capturing write Gray code. Expected: %0d, Got: %0d",
                   expected_wr_gray, dut.wr_gray_reg);
        end

        // Wait for write pointer to synchronize to read domain
        wait_read_domain_stable();

        // Read one item
        do_read();
        expected_rd_ptr = 1;
        expected_rd_gray = bin2gray(expected_rd_ptr);

        // Wait for read pointer to be registered in read domain first
        wait_read_domain_stable();

        // Now check the two-stage synchronization in write domain
        // After 1 wclk cycle, rd_gray_meta should capture the read Gray code
        @(negedge wclk);
        if (dut.rd_gray_meta !== expected_rd_gray) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] First stage synchronizer (rd_gray_meta) not updated. Expected: %0d, Got: %0d",
                   expected_rd_gray, dut.rd_gray_meta);
        end

        // After another wclk cycle, rd_gray_sync should capture rd_gray_meta
        @(negedge wclk);
        if (dut.rd_gray_sync !== expected_rd_gray) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] Second stage synchronizer (rd_gray_sync) not updated. Expected: %0d, Got: %0d",
                   expected_rd_gray, dut.rd_gray_sync);
        end

        $display("Two-stage synchronizer verification PASSED");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_WRITE_DOMAIN_CDC]");
        $finish;
    end

endmodule
