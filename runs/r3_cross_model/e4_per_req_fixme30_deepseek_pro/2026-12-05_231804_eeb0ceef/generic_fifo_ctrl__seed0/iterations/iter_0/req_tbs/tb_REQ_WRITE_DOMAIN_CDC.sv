module tb_REQ_WRITE_DOMAIN_CDC;

    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;

    // DUT signals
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
        .AWIDTH             (AWIDTH),
        .RAM_DEPTH          (RAM_DEPTH),
        .EARLY_READ         (EARLY_READ),
        .CLOCK_CROSSING     (CLOCK_CROSSING),
        .ALMOST_EMPTY_THRESH(ALMOST_EMPTY_THRESH),
        .ALMOST_FULL_THRESH (ALMOST_FULL_THRESH)
    ) dut (
        .wclk         (wclk),
        .wrst_n       (wrst_n),
        .wen          (wen),
        .wfull        (wfull),
        .walmost_full (walmost_full),
        .mem_wen      (mem_wen),
        .mem_waddr    (mem_waddr),
        .rclk         (rclk),
        .rrst_n       (rrst_n),
        .ren          (ren),
        .rempty       (rempty),
        .ralmost_empty(ralmost_empty),
        .mem_ren      (mem_ren),
        .mem_raddr    (mem_raddr)
    );

    // Clock generation
    // Write clock: period 10ns
    always #5 wclk = ~wclk;
    // Read clock: period 12ns (slightly different to exercise CDC)
    always #6 rclk = ~rclk;

    // Internal DUT signal probing via hierarchical paths
    // These are used to check internal synchronization registers
    // Note: Icarus Verilog supports hierarchical references for verification
    logic [AWIDTH:0] dut_wr_gray_reg;
    logic [AWIDTH:0] dut_rd_gray_meta;
    logic [AWIDTH:0] dut_rd_gray_sync;
    logic [AWIDTH:0] dut_wr_gray;
    logic [AWIDTH:0] dut_rd_gray;
    logic [AWIDTH:0] dut_wr_ptr;
    logic [AWIDTH:0] dut_rd_ptr;

    // Assign hierarchical references
    // These signals exist in the DUT when CLOCK_CROSSING=1
    assign dut_wr_gray_reg = dut.wr_gray_reg;
    assign dut_rd_gray_meta = dut.rd_gray_meta;
    assign dut_rd_gray_sync = dut.rd_gray_sync;
    assign dut_wr_gray = dut.wr_gray;
    assign dut_rd_gray = dut.rd_gray;
    assign dut_wr_ptr = dut.wr_ptr;
    assign dut_rd_ptr = dut.rd_ptr;

    // Task: Apply write reset
    task automatic apply_write_reset();
        @(negedge wclk);
        wrst_n = 1'b0;
        @(negedge wclk);
        @(negedge wclk);
        wrst_n = 1'b1;
        @(negedge wclk);
    endtask

    // Task: Apply read reset
    task automatic apply_read_reset();
        @(negedge rclk);
        rrst_n = 1'b0;
        @(negedge rclk);
        @(negedge rclk);
        rrst_n = 1'b1;
        @(negedge rclk);
    endtask

    // Task: Perform a write operation
    task automatic do_write();
        @(negedge wclk);
        wen = 1'b1;
        @(negedge wclk);
        wen = 1'b0;
    endtask

    // Task: Perform a read operation
    task automatic do_read();
        @(negedge rclk);
        ren = 1'b1;
        @(negedge rclk);
        ren = 1'b0;
    endtask

    // Task: Wait for specified number of write clock cycles
    task automatic wait_wclk(int cycles);
        repeat(cycles) @(negedge wclk);
    endtask

    // Task: Wait for specified number of read clock cycles
    task automatic wait_rclk(int cycles);
        repeat(cycles) @(negedge rclk);
    endtask

    // Function: Binary to Gray conversion
    function automatic logic [AWIDTH:0] bin2gray(logic [AWIDTH:0] bin);
        return bin ^ (bin >> 1);
    endfunction

    // Initial block: Main test sequence
    initial begin
        // Initialize signals
        wclk = 1'b0;
        rclk = 1'b0;
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        wen = 1'b0;
        ren = 1'b0;

        // Wait for clocks to stabilize
        wait_wclk(5);
        wait_rclk(5);

        // ============================================
        // Test 1: write_domain_reset
        // Verify that write reset clears write domain synchronization registers
        // ============================================
        $display("Test 1: write_domain_reset");

        // First, perform some writes to advance the write pointer
        // and some reads to advance the read pointer, so that
        // synchronization registers have non-zero values
        apply_write_reset();
        apply_read_reset();

        // Do 3 writes
        repeat(3) do_write();
        // Do 2 reads
        repeat(2) do_read();

        // Wait for synchronization to propagate
        wait_wclk(10);
        wait_rclk(10);

        // Now assert write reset and check that write domain sync registers clear
        @(negedge wclk);
        wrst_n = 1'b0;
        @(negedge wclk);
        @(negedge wclk); // Allow reset to take effect

        // Check that write domain synchronization registers are zero
        if (dut_wr_gray_reg !== '0) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] write_domain_reset: wr_gray_reg not cleared (got %0d)", dut_wr_gray_reg);
        end
        if (dut_rd_gray_meta !== '0) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] write_domain_reset: rd_gray_meta not cleared (got %0d)", dut_rd_gray_meta);
        end
        if (dut_rd_gray_sync !== '0) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] write_domain_reset: rd_gray_sync not cleared (got %0d)", dut_rd_gray_sync);
        end

        // Release write reset
        @(negedge wclk);
        wrst_n = 1'b1;
        @(negedge wclk);

        $display("Test 1 PASSED");

        // ============================================
        // Test 2: read_pointer_crossing
        // Verify that read pointer Gray code correctly crosses
        // to the write domain through the two-stage synchronizer
        // ============================================
        $display("Test 2: read_pointer_crossing");

        // Reset both domains to start from known state
        apply_write_reset();
        apply_read_reset();

        // Verify initial state: all zeros
        if (dut_wr_gray_reg !== '0 || dut_rd_gray_meta !== '0 || dut_rd_gray_sync !== '0) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] read_pointer_crossing: Initial state not zero after reset");
        end

        // Perform a read to advance the read pointer
        do_read();

        // Wait for read pointer to update and Gray code to be generated
        wait_rclk(2);

        // Capture the expected read Gray code
        // The read pointer should be 1 after one read
        logic [AWIDTH:0] expected_rd_ptr;
        logic [AWIDTH:0] expected_rd_gray;
        expected_rd_ptr = dut_rd_ptr;
        expected_rd_gray = bin2gray(expected_rd_ptr);

        // Wait for synchronization to propagate to write domain
        // Two-stage synchronizer needs at least 2 wclk cycles
        wait_wclk(5);

        // Check that rd_gray_sync in write domain matches expected read Gray code
        if (dut_rd_gray_sync !== expected_rd_gray) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] read_pointer_crossing: rd_gray_sync (0x%0h) does not match expected (0x%0h)",
                   dut_rd_gray_sync, expected_rd_gray);
        end

        // Check that wr_gray_reg captures current write Gray code
        logic [AWIDTH:0] expected_wr_gray;
        expected_wr_gray = bin2gray(dut_wr_ptr);
        if (dut_wr_gray_reg !== expected_wr_gray) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] read_pointer_crossing: wr_gray_reg (0x%0h) does not match expected (0x%0h)",
                   dut_wr_gray_reg, expected_wr_gray);
        end

        // Perform multiple reads and verify synchronization tracks correctly
        for (int i = 0; i < 3; i++) begin
            do_read();
            wait_rclk(2);
            expected_rd_ptr = dut_rd_ptr;
            expected_rd_gray = bin2gray(expected_rd_ptr);
            wait_wclk(5);
            if (dut_rd_gray_sync !== expected_rd_gray) begin
                $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] read_pointer_crossing: After read %0d, rd_gray_sync (0x%0h) != expected (0x%0h)",
                       i+2, dut_rd_gray_sync, expected_rd_gray);
            end
        end

        $display("Test 2 PASSED");

        // ============================================
        // Test 3: read_pointer_settled
        // Verify that when read pointer is stable (no reads),
        // the synchronized value in write domain remains stable
        // and matches the last known read pointer
        // ============================================
        $display("Test 3: read_pointer_settled");

        // Reset both domains
        apply_write_reset();
        apply_read_reset();

        // Perform 2 reads to set read pointer to a known non-zero value
        repeat(2) do_read();
        wait_rclk(2);
        expected_rd_ptr = dut_rd_ptr;
        expected_rd_gray = bin2gray(expected_rd_ptr);

        // Wait for synchronization to settle
        wait_wclk(10);

        // Capture the synchronized value
        logic [AWIDTH:0] settled_rd_gray_sync;
        settled_rd_gray_sync = dut_rd_gray_sync;

        if (settled_rd_gray_sync !== expected_rd_gray) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] read_pointer_settled: rd_gray_sync (0x%0h) does not match expected (0x%0h) after settling",
                   settled_rd_gray_sync, expected_rd_gray);
        end

        // Now keep read pointer stable (no reads) for many cycles
        // and verify rd_gray_sync remains stable
        for (int i = 0; i < 10; i++) begin
            wait_wclk(2);
            if (dut_rd_gray_sync !== settled_rd_gray_sync) begin
                $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] read_pointer_settled: rd_gray_sync changed from 0x%0h to 0x%0h while read pointer stable",
                       settled_rd_gray_sync, dut_rd_gray_sync);
            end
        end

        // Also verify that wr_gray_reg tracks write pointer correctly
        // while read pointer is stable
        // Perform a write to change write pointer
        do_write();
        wait_wclk(2);
        expected_wr_gray = bin2gray(dut_wr_ptr);
        if (dut_wr_gray_reg !== expected_wr_gray) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] read_pointer_settled: wr_gray_reg (0x%0h) does not match expected (0x%0h) after write",
                   dut_wr_gray_reg, expected_wr_gray);
        end

        // rd_gray_sync should still be stable
        if (dut_rd_gray_sync !== settled_rd_gray_sync) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] read_pointer_settled: rd_gray_sync changed after write in write domain");
        end

        $display("Test 3 PASSED");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_WRITE_DOMAIN_CDC]");
        $finish;
    end

endmodule
