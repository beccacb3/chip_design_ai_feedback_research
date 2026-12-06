module tb_REQ_WRITE_CONTROL;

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

    // Expected state tracking
    logic [AWIDTH:0]   expected_wr_ptr;
    logic [AWIDTH:0]   expected_mem_waddr;
    logic              expected_mem_wen;
    logic              expected_wfull;
    logic              expected_walmost_full;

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
    always #7 rclk = ~rclk;  // ~71.4 MHz read clock (different frequency for CDC)

    // Task to initialize all signals
    task automatic init_signals();
        wclk   = 0;
        wrst_n = 1;
        wen    = 0;
        rclk   = 0;
        rrst_n = 1;
        ren    = 0;
        expected_wr_ptr      = 0;
        expected_mem_waddr   = 0;
        expected_mem_wen     = 0;
        expected_wfull       = 0;
        expected_walmost_full = 0;
    endtask

    // Task to apply write reset
    task automatic apply_write_reset();
        @(negedge wclk);
        wrst_n = 0;
        @(negedge wclk);
        @(negedge wclk);
        wrst_n = 1;
        @(negedge wclk);
        expected_wr_ptr      = 0;
        expected_mem_waddr   = 0;
        expected_mem_wen     = 0;
        expected_wfull       = 0;
        expected_walmost_full = 0;
    endtask

    // Task to perform a write operation and update expected state
    task automatic do_write();
        // Wait for a negedge to avoid races
        @(negedge wclk);
        wen = 1;
        @(negedge wclk);
        wen = 0;
        // Update expected state
        expected_wr_ptr    = expected_wr_ptr + 1'b1;
        expected_mem_waddr = expected_wr_ptr;  // mem_waddr was the old pointer during the write
        expected_mem_wen   = 1'b1;
        // Update expected full/almost_full based on new pointer
        update_expected_full_status();
    endtask

    // Task to attempt a write when full (should be blocked)
    task automatic attempt_write_when_full();
        @(negedge wclk);
        wen = 1;
        @(negedge wclk);
        wen = 0;
        // Expected state should NOT change
        expected_mem_wen = 0;
    endtask

    // Task to check write interface signals
    task automatic check_write_interface(string scenario);
        // Check mem_waddr
        if (mem_waddr !== expected_mem_waddr) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: mem_waddr mismatch. Expected %0d, got %0d",
                   scenario, expected_mem_waddr, mem_waddr);
        end
        // Check mem_wen
        if (mem_wen !== expected_mem_wen) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: mem_wen mismatch. Expected %0d, got %0d",
                   scenario, expected_mem_wen, mem_wen);
        end
        // Check wfull
        if (wfull !== expected_wfull) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: wfull mismatch. Expected %0d, got %0d",
                   scenario, expected_wfull, wfull);
        end
        // Check walmost_full
        if (walmost_full !== expected_walmost_full) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: walmost_full mismatch. Expected %0d, got %0d",
                   scenario, expected_walmost_full, walmost_full);
        end
    endtask

    // Function to update expected full/almost_full status
    function automatic void update_expected_full_status();
        // Calculate the number of words in FIFO from write perspective
        // For simplicity, we track the write pointer and assume read pointer is at 0
        // (since we don't perform reads in this testbench)
        // wfull: when write pointer has wrapped and caught up to read pointer
        // walmost_full: when (RAM_DEPTH - words) <= (RAM_DEPTH - ALMOST_FULL_THRESH)
        //              i.e., words >= ALMOST_FULL_THRESH
        // Since read pointer is 0, words = expected_wr_ptr
        logic [AWIDTH:0] words;
        words = expected_wr_ptr;

        if (words >= RAM_DEPTH) begin
            expected_wfull = 1'b1;
        end else begin
            expected_wfull = 1'b0;
        end

        if (words >= ALMOST_FULL_THRESH) begin
            expected_walmost_full = 1'b1;
        end else begin
            expected_walmost_full = 1'b0;
        end
    endfunction

    // Task to wait for CDC synchronization
    task automatic wait_for_sync();
        // Wait enough cycles for double-flop synchronization
        repeat(10) @(negedge wclk);
    endtask

    // Main test sequence
    initial begin
        string scenario;
        int i;

        init_signals();

        // Apply reset to both domains
        wrst_n = 0;
        rrst_n = 0;
        repeat(5) @(negedge wclk);
        wrst_n = 1;
        rrst_n = 1;
        repeat(5) @(negedge wclk);

        expected_wr_ptr      = 0;
        expected_mem_waddr   = 0;
        expected_mem_wen     = 0;
        expected_wfull       = 0;
        expected_walmost_full = 0;

        // ============================================
        // Scenario: write_reset
        // ============================================
        scenario = "write_reset";
        $display("Running scenario: %s", scenario);

        // First, do a few writes to move pointer away from zero
        repeat(3) begin
            do_write();
            wait_for_sync();
            check_write_interface(scenario);
        end

        // Now apply write reset
        apply_write_reset();
        wait_for_sync();
        check_write_interface(scenario);

        $display("PASS: %s", scenario);

        // ============================================
        // Scenario: accepted_write
        // ============================================
        scenario = "accepted_write";
        $display("Running scenario: %s", scenario);

        // Reset to known state
        apply_write_reset();
        wait_for_sync();

        // Perform several accepted writes
        for (i = 0; i < 5; i++) begin
            do_write();
            wait_for_sync();
            check_write_interface(scenario);
        end

        $display("PASS: %s", scenario);

        // ============================================
        // Scenario: blocked_full_write
        // ============================================
        scenario = "blocked_full_write";
        $display("Running scenario: %s", scenario);

        // Reset to known state
        apply_write_reset();
        wait_for_sync();

        // Fill the FIFO completely
        for (i = 0; i < RAM_DEPTH; i++) begin
            do_write();
            wait_for_sync();
            check_write_interface(scenario);
        end

        // Now FIFO should be full
        if (wfull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: FIFO should be full after %0d writes, but wfull=%0d",
                   scenario, RAM_DEPTH, wfull);
        end

        // Attempt another write - should be blocked
        attempt_write_when_full();
        wait_for_sync();
        check_write_interface(scenario);

        // Verify mem_wen is not asserted
        if (mem_wen !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: mem_wen should be 0 when writing to full FIFO, got %0d",
                   scenario, mem_wen);
        end

        $display("PASS: %s", scenario);

        // ============================================
        // Scenario: write_disabled
        // ============================================
        scenario = "write_disabled";
        $display("Running scenario: %s", scenario);

        // Reset to known state
        apply_write_reset();
        wait_for_sync();

        // Do a couple of writes first
        repeat(2) begin
            do_write();
            wait_for_sync();
            check_write_interface(scenario);
        end

        // Now keep wen low and verify no writes occur
        @(negedge wclk);
        wen = 0;
        expected_mem_wen = 0;
        // expected_wr_ptr and expected_mem_waddr should remain unchanged
        repeat(5) begin
            @(negedge wclk);
            check_write_interface(scenario);
        end

        $display("PASS: %s", scenario);

        // ============================================
        // Scenario: write_pointer_wrap
        // ============================================
        scenario = "write_pointer_wrap";
        $display("Running scenario: %s", scenario);

        // Reset to known state
        apply_write_reset();
        wait_for_sync();

        // Fill the FIFO completely to cause wrap
        for (i = 0; i < RAM_DEPTH; i++) begin
            do_write();
            wait_for_sync();
            check_write_interface(scenario);
        end

        // Verify pointer has wrapped (should be at RAM_DEPTH, which is 2^AWIDTH)
        // The write pointer is AWIDTH+1 bits wide, so after RAM_DEPTH writes it should be RAM_DEPTH
        if (expected_wr_ptr !== RAM_DEPTH) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: Expected write pointer to be %0d after %0d writes, got %0d",
                   scenario, RAM_DEPTH, RAM_DEPTH, expected_wr_ptr);
        end

        // The mem_waddr should be the lower AWIDTH bits of the pointer
        // After RAM_DEPTH writes, the last mem_waddr should be RAM_DEPTH-1
        // (mem_waddr is driven by the current write pointer before increment)
        // Actually, mem_waddr is the address where data is written.
        // After the last write, expected_mem_waddr was updated to the old pointer value.
        // Let's verify the current mem_waddr reflects the current write pointer (which is RAM_DEPTH)
        // But mem_waddr is AWIDTH:0 bits, so it can represent RAM_DEPTH
        if (mem_waddr !== expected_wr_ptr) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: mem_waddr should equal write pointer. Expected %0d, got %0d",
                   scenario, expected_wr_ptr, mem_waddr);
        end

        $display("PASS: %s", scenario);

        // ============================================
        // All scenarios passed
        // ============================================
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_WRITE_CONTROL]");
        $finish;
    end

endmodule
