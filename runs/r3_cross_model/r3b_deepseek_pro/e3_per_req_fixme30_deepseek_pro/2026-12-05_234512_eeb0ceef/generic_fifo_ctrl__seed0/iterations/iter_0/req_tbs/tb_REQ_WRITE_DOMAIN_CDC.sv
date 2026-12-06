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
    // Read clock: period 8ns (slightly different to exercise CDC)
    always #4 rclk = ~rclk;

    // Internal DUT signal probing via hierarchical paths
    // These are used for verification only
    // Write domain synchronization registers
    logic [AWIDTH:0] dut_wr_gray_reg;
    logic [AWIDTH:0] dut_rd_gray_meta;
    logic [AWIDTH:0] dut_rd_gray_sync;
    // Write pointer
    logic [AWIDTH:0] dut_wr_ptr;
    // Read pointer
    logic [AWIDTH:0] dut_rd_ptr;
    // Read domain Gray code
    logic [AWIDTH:0] dut_rd_gray;

    // Assign hierarchical references
    // Note: These paths assume the internal signal names from the specification
    // If the DUT uses different names, these will need to be adjusted
    // Using generate/assign to probe internal signals
    // The actual internal signal names are based on the specification
    assign dut_wr_gray_reg = dut.wr_gray_reg;
    assign dut_rd_gray_meta = dut.rd_gray_meta;
    assign dut_rd_gray_sync = dut.rd_gray_sync;
    assign dut_wr_ptr = dut.wr_ptr;
    assign dut_rd_ptr = dut.rd_ptr;
    assign dut_rd_gray = dut.rd_gray;

    // Task to initialize all signals
    task automatic init_signals();
        wclk = 0;
        wrst_n = 0;
        wen = 0;
        rclk = 0;
        rrst_n = 0;
        ren = 0;
    endtask

    // Task to apply write reset
    task automatic apply_write_reset();
        @(negedge wclk);
        wrst_n = 0;
        @(negedge wclk);
        @(negedge wclk);
        wrst_n = 1;
        @(negedge wclk);
    endtask

    // Task to apply read reset
    task automatic apply_read_reset();
        @(negedge rclk);
        rrst_n = 0;
        @(negedge rclk);
        @(negedge rclk);
        rrst_n = 1;
        @(negedge rclk);
    endtask

    // Task to perform a write operation
    task automatic do_write();
        @(negedge wclk);
        wen = 1;
        @(negedge wclk);
        wen = 0;
    endtask

    // Task to perform a read operation
    task automatic do_read();
        @(negedge rclk);
        ren = 1;
        @(negedge rclk);
        ren = 0;
    endtask

    // Task to wait for specified number of write clock cycles
    task automatic wait_wclk(int cycles);
        repeat (cycles) @(negedge wclk);
    endtask

    // Task to wait for specified number of read clock cycles
    task automatic wait_rclk(int cycles);
        repeat (cycles) @(negedge rclk);
    endtask

    // Function to convert binary to Gray code
    function automatic logic [AWIDTH:0] bin2gray(logic [AWIDTH:0] bin);
        return bin ^ (bin >> 1);
    endfunction

    // Main test sequence
    initial begin
        // Initialize
        init_signals();

        // Wait for initial stabilization
        wait_wclk(5);
        wait_rclk(5);

        // ============================================
        // Test 1: write_domain_reset
        // Verify that when write reset is asserted, the write domain
        // synchronization registers are cleared to zero
        // ============================================
        $display("Test 1: write_domain_reset");

        // First, perform some operations to set non-zero values
        // Release resets
        wrst_n = 1;
        rrst_n = 1;
        wait_wclk(2);
        wait_rclk(2);

        // Perform a few writes to advance write pointer
        repeat (3) do_write();
        wait_wclk(2);

        // Perform a few reads to advance read pointer
        repeat (2) do_read();
        wait_rclk(2);
        wait_wclk(5); // Allow CDC synchronization to propagate

        // Now assert write reset
        @(negedge wclk);
        wrst_n = 0;
        @(negedge wclk);
        @(negedge wclk); // Wait for reset to take effect

        // Check that write domain synchronization registers are zero
        if (dut_wr_gray_reg !== '0) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] write_domain_reset: wr_gray_reg not cleared. Expected 0, got %0d", dut_wr_gray_reg);
        end
        if (dut_rd_gray_meta !== '0) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] write_domain_reset: rd_gray_meta not cleared. Expected 0, got %0d", dut_rd_gray_meta);
        end
        if (dut_rd_gray_sync !== '0) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] write_domain_reset: rd_gray_sync not cleared. Expected 0, got %0d", dut_rd_gray_sync);
        end

        $display("Test 1 PASSED: write_domain_reset");

        // Release write reset
        @(negedge wclk);
        wrst_n = 1;
        wait_wclk(3);

        // ============================================
        // Test 2: read_pointer_crossing
        // Verify that when read pointer changes, the new value
        // propagates through the two-stage synchronizer in the write domain
        // ============================================
        $display("Test 2: read_pointer_crossing");

        // Ensure both domains are out of reset
        wrst_n = 1;
        rrst_n = 1;
        wait_wclk(5);
        wait_rclk(5);

        // Record current read pointer and its Gray code
        @(negedge rclk);
        logic [AWIDTH:0] expected_rd_ptr;
        expected_rd_ptr = dut_rd_ptr;
        logic [AWIDTH:0] expected_rd_gray;
        expected_rd_gray = bin2gray(expected_rd_ptr);

        // Perform a read to advance the read pointer
        do_read();
        wait_rclk(2);

        // Get the new read pointer and its Gray code
        @(negedge rclk);
        logic [AWIDTH:0] new_rd_ptr;
        new_rd_ptr = dut_rd_ptr;
        logic [AWIDTH:0] new_rd_gray;
        new_rd_gray = bin2gray(new_rd_ptr);

        // Verify read pointer actually changed
        if (new_rd_ptr == expected_rd_ptr) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] read_pointer_crossing: Read pointer did not advance after read operation");
        end

        // Wait for the new read Gray code to propagate through the two-stage synchronizer
        // Stage 1: rd_gray_meta should capture rd_gray after some wclk cycles
        // Stage 2: rd_gray_sync should capture rd_gray_meta after one more wclk cycle
        wait_wclk(10); // Allow sufficient time for synchronization

        // Check that rd_gray_sync eventually matches the new read Gray code
        // The synchronization delay is at least 2 wclk cycles
        // We'll check after waiting
        if (dut_rd_gray_sync !== new_rd_gray) begin
            // It's possible that synchronization hasn't completed yet
            // Wait a bit more and check again
            wait_wclk(5);
            if (dut_rd_gray_sync !== new_rd_gray) begin
                $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] read_pointer_crossing: rd_gray_sync did not capture new read Gray code. Expected %0d, got %0d",
                       new_rd_gray, dut_rd_gray_sync);
            end
        end

        // Also verify that wr_gray_reg captures the current write Gray code
        logic [AWIDTH:0] expected_wr_gray;
        expected_wr_gray = bin2gray(dut_wr_ptr);
        if (dut_wr_gray_reg !== expected_wr_gray) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] read_pointer_crossing: wr_gray_reg does not match write pointer Gray code. Expected %0d, got %0d",
                   expected_wr_gray, dut_wr_gray_reg);
        end

        $display("Test 2 PASSED: read_pointer_crossing");

        // ============================================
        // Test 3: read_pointer_settled
        // Verify that when read pointer is stable, the synchronized value
        // in the write domain remains stable and correct
        // ============================================
        $display("Test 3: read_pointer_settled");

        // Stop read operations and let the read pointer settle
        ren = 0;
        wait_rclk(5);

        // Record the current read pointer and its Gray code
        @(negedge rclk);
        logic [AWIDTH:0] settled_rd_ptr;
        settled_rd_ptr = dut_rd_ptr;
        logic [AWIDTH:0] settled_rd_gray;
        settled_rd_gray = bin2gray(settled_rd_ptr);

        // Wait for synchronization to complete
        wait_wclk(10);

        // Check that rd_gray_sync is stable and correct
        if (dut_rd_gray_sync !== settled_rd_gray) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] read_pointer_settled: rd_gray_sync does not match settled read Gray code. Expected %0d, got %0d",
                   settled_rd_gray, dut_rd_gray_sync);
        end

        // Wait more cycles and verify it remains stable
        for (int i = 0; i < 5; i++) begin
            @(negedge wclk);
            if (dut_rd_gray_sync !== settled_rd_gray) begin
                $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] read_pointer_settled: rd_gray_sync changed while read pointer is stable. Expected %0d, got %0d at cycle %0d",
                       settled_rd_gray, dut_rd_gray_sync, i);
            end
        end

        // Also verify wr_gray_reg remains correct
        logic [AWIDTH:0] settled_wr_gray;
        settled_wr_gray = bin2gray(dut_wr_ptr);
        if (dut_wr_gray_reg !== settled_wr_gray) begin
            $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] read_pointer_settled: wr_gray_reg does not match write pointer Gray code. Expected %0d, got %0d",
                   settled_wr_gray, dut_wr_gray_reg);
        end

        $display("Test 3 PASSED: read_pointer_settled");

        // ============================================
        // Additional verification: Multiple read pointer changes
        // Verify synchronization tracks multiple sequential changes
        // ============================================
        $display("Test 4: Multiple read pointer changes");

        // Perform several reads to advance the read pointer multiple times
        for (int i = 0; i < 3; i++) begin
            do_read();
            wait_rclk(2);

            // Get the new read pointer Gray code
            @(negedge rclk);
            logic [AWIDTH:0] current_rd_ptr;
            current_rd_ptr = dut_rd_ptr;
            logic [AWIDTH:0] current_rd_gray;
            current_rd_gray = bin2gray(current_rd_ptr);

            // Wait for synchronization
            wait_wclk(10);

            // Check that rd_gray_sync eventually matches
            if (dut_rd_gray_sync !== current_rd_gray) begin
                wait_wclk(5);
                if (dut_rd_gray_sync !== current_rd_gray) begin
                    $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] Multiple changes: rd_gray_sync did not track read pointer change %0d. Expected %0d, got %0d",
                           i, current_rd_gray, dut_rd_gray_sync);
                end
            end
        end

        $display("Test 4 PASSED: Multiple read pointer changes");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_WRITE_DOMAIN_CDC]");
        $finish;
    end

endmodule
