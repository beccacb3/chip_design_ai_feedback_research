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
    always #7 rclk = ~rclk;  // ~71.4 MHz read clock (different frequency for CDC testing)

    // Task to initialize all signals
    task init();
        wclk = 0;
        rclk = 0;
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        repeat(5) @(posedge wclk);
        repeat(5) @(posedge rclk);
    endtask

    // Task to reset write domain
    task reset_write_domain();
        @(negedge wclk);
        wrst_n = 0;
        wen = 0;
        @(negedge wclk);
        wrst_n = 1;
        @(negedge wclk);
    endtask

    // Task to reset read domain
    task reset_read_domain();
        @(negedge rclk);
        rrst_n = 0;
        ren = 0;
        @(negedge rclk);
        rrst_n = 1;
        @(negedge rclk);
    endtask

    // Task to perform a write operation
    task do_write();
        @(negedge wclk);
        wen = 1;
        @(negedge wclk);
        wen = 0;
    endtask

    // Task to perform a read operation
    task do_read();
        @(negedge rclk);
        ren = 1;
        @(negedge rclk);
        ren = 0;
    endtask

    // Task to wait for specified number of read clock cycles
    task wait_rclk(int cycles);
        repeat(cycles) @(negedge rclk);
    endtask

    // Task to wait for specified number of write clock cycles
    task wait_wclk(int cycles);
        repeat(cycles) @(negedge wclk);
    endtask

    // Internal signals for checking (using hierarchical paths)
    // Note: These paths assume the DUT uses these internal signal names as per specification
    logic [AWIDTH:0] rd_gray_reg;
    logic [AWIDTH:0] wr_gray_meta;
    logic [AWIDTH:0] wr_gray_sync;
    logic [AWIDTH:0] rd_ptr;
    logic [AWIDTH:0] wr_ptr;
    logic [AWIDTH:0] rd_gray;
    logic [AWIDTH:0] wr_gray;

    // Assign internal signals from DUT hierarchy
    // Using generate to handle potential different internal signal names
    // The specification defines these internal signals, so we access them directly
    assign rd_gray_reg = dut.rd_gray_reg;
    assign wr_gray_meta = dut.wr_gray_meta;
    assign wr_gray_sync = dut.wr_gray_sync;
    assign rd_ptr = dut.rd_ptr;
    assign wr_ptr = dut.wr_ptr;
    assign rd_gray = dut.rd_gray;
    assign wr_gray = dut.wr_gray;

    // Function to convert binary to Gray code
    function logic [AWIDTH:0] bin2gray(logic [AWIDTH:0] bin);
        bin2gray = bin ^ (bin >> 1);
    endfunction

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
        // ============================================
        $display("Test 1: read_domain_reset");

        // First, perform some operations to set non-zero values in the synchronization registers
        reset_write_domain();
        reset_read_domain();

        // Perform a few writes to advance write pointer
        repeat(3) do_write();

        // Wait for write pointer to cross to read domain
        wait_rclk(5);

        // Check that synchronization registers have been updated (non-zero after writes)
        // Now assert read reset and check that registers are cleared
        @(negedge rclk);
        rrst_n = 0;
        @(negedge rclk);

        // Check that rd_gray_reg is cleared
        if (rd_gray_reg !== '0) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] read_domain_reset: rd_gray_reg not cleared. Expected 0, got %0d", rd_gray_reg);
        end

        // Check that wr_gray_meta is cleared
        if (wr_gray_meta !== '0) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] read_domain_reset: wr_gray_meta not cleared. Expected 0, got %0d", wr_gray_meta);
        end

        // Check that wr_gray_sync is cleared
        if (wr_gray_sync !== '0) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] read_domain_reset: wr_gray_sync not cleared. Expected 0, got %0d", wr_gray_sync);
        end

        $display("Test 1 PASSED: read_domain_reset");

        // Release read reset
        @(negedge rclk);
        rrst_n = 1;
        @(negedge rclk);

        // ============================================
        // Scenario 2: write_pointer_crossing
        // Description: When clock crossing is enabled, the read domain synchronization
        // registers must be updated on the read clock: rd_gray_reg captures the current
        // read Gray code, and the write Gray code is passed through the two-stage synchronizer.
        // ============================================
        $display("Test 2: write_pointer_crossing");

        // Reset both domains to start from known state
        reset_write_domain();
        reset_read_domain();

        // Verify initial state: all sync registers should be 0
        if (rd_gray_reg !== '0) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write_pointer_crossing: Initial rd_gray_reg not 0. Got %0d", rd_gray_reg);
        end
        if (wr_gray_meta !== '0) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write_pointer_crossing: Initial wr_gray_meta not 0. Got %0d", wr_gray_meta);
        end
        if (wr_gray_sync !== '0) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write_pointer_crossing: Initial wr_gray_sync not 0. Got %0d", wr_gray_sync);
        end

        // Perform a write operation to advance write pointer
        do_write();

        // Wait for the write pointer to propagate through the two-stage synchronizer
        // Stage 1: wr_gray -> wr_gray_reg (in write domain)
        // Stage 2: wr_gray_reg -> wr_gray_meta (first stage in read domain)
        // Stage 3: wr_gray_meta -> wr_gray_sync (second stage in read domain)
        // We need to wait enough read clock cycles for the synchronization to complete
        wait_rclk(5);

        // Check that rd_gray_reg captures the current read Gray code
        // Since no reads have been performed, rd_ptr should be 0, so rd_gray should be 0
        if (rd_gray_reg !== bin2gray(rd_ptr)) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write_pointer_crossing: rd_gray_reg does not match rd_gray. Expected %0d, got %0d",
                   bin2gray(rd_ptr), rd_gray_reg);
        end

        // Check that wr_gray_sync eventually matches the write Gray code
        // After synchronization, wr_gray_sync should equal wr_gray (from write domain)
        if (wr_gray_sync !== wr_gray) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write_pointer_crossing: wr_gray_sync does not match wr_gray. Expected %0d, got %0d",
                   wr_gray, wr_gray_sync);
        end

        // Check the two-stage synchronizer chain
        // wr_gray_meta should be the first stage (captured from wr_gray_reg in write domain)
        // wr_gray_sync should be the second stage (captured from wr_gray_meta)
        // We can verify that wr_gray_sync is one cycle delayed from wr_gray_meta
        // by checking that they are equal after synchronization settles
        if (wr_gray_meta !== wr_gray_sync) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write_pointer_crossing: Two-stage synchronizer mismatch. wr_gray_meta=%0d, wr_gray_sync=%0d",
                   wr_gray_meta, wr_gray_sync);
        end

        $display("Test 2 PASSED: write_pointer_crossing");

        // ============================================
        // Scenario 3: write_pointer_settled
        // Description: After write pointer changes propagate through the synchronizer,
        // the synchronized value should remain stable when no new writes occur.
        // ============================================
        $display("Test 3: write_pointer_settled");

        // Reset both domains
        reset_write_domain();
        reset_read_domain();

        // Perform a write to set a known write pointer value
        do_write();

        // Wait for synchronization to complete
        wait_rclk(5);

        // Capture the synchronized write pointer value
        logic [AWIDTH:0] captured_wr_gray_sync;
        captured_wr_gray_sync = wr_gray_sync;

        // Wait several more read clock cycles without any write activity
        wait_rclk(10);

        // Verify that wr_gray_sync remains stable (no new writes)
        if (wr_gray_sync !== captured_wr_gray_sync) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write_pointer_settled: wr_gray_sync changed without new writes. Expected %0d, got %0d",
                   captured_wr_gray_sync, wr_gray_sync);
        end

        // Perform another write to change the write pointer
        do_write();

        // Wait for new value to propagate
        wait_rclk(5);

        // Verify that wr_gray_sync has updated to the new write pointer value
        if (wr_gray_sync !== wr_gray) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write_pointer_settled: wr_gray_sync did not update after new write. Expected %0d, got %0d",
                   wr_gray, wr_gray_sync);
        end

        // Verify that the new value is different from the old captured value
        if (wr_gray_sync === captured_wr_gray_sync) begin
            $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write_pointer_settled: wr_gray_sync did not change after new write. Old=%0d, New=%0d",
                   captured_wr_gray_sync, wr_gray_sync);
        end

        $display("Test 3 PASSED: write_pointer_settled");

        // ============================================
        // Additional checks for read domain synchronization
        // ============================================

        // Test multiple sequential writes to ensure proper tracking
        $display("Test 4: Multiple sequential writes synchronization");

        reset_write_domain();
        reset_read_domain();

        // Perform multiple writes
        for (int i = 0; i < 5; i++) begin
            do_write();
            // Wait for synchronization
            wait_rclk(3);

            // Check that wr_gray_sync eventually matches wr_gray
            if (wr_gray_sync !== wr_gray) begin
                $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] Multiple writes: wr_gray_sync mismatch after write %0d. Expected %0d, got %0d",
                       i, wr_gray, wr_gray_sync);
            end
        end

        $display("Test 4 PASSED: Multiple sequential writes synchronization");

        // Test that rd_gray_reg tracks read pointer changes
        $display("Test 5: Read pointer tracking in rd_gray_reg");

        reset_write_domain();
        reset_read_domain();

        // Perform a write so FIFO is not empty
        do_write();
        wait_rclk(3);

        // Perform reads and check rd_gray_reg updates
        for (int i = 0; i < 1; i++) begin
            do_read();
            wait_rclk(2);

            // Check that rd_gray_reg matches the Gray code of rd_ptr
            if (rd_gray_reg !== bin2gray(rd_ptr)) begin
                $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] Read pointer tracking: rd_gray_reg mismatch after read %0d. Expected %0d, got %0d",
                       i, bin2gray(rd_ptr), rd_gray_reg);
            end
        end

        $display("Test 5 PASSED: Read pointer tracking in rd_gray_reg");

        // All tests passed
        $display("PASS: [REQ_READ_DOMAIN_CDC]");
        $finish;
    end

endmodule
