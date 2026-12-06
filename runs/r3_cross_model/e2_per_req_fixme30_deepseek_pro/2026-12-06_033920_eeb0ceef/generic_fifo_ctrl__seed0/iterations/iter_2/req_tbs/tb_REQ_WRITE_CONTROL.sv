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
    always #7 rclk = ~rclk;  // ~71.4 MHz read clock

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

    // Task to apply write reset and verify reset behavior
    task automatic apply_write_reset();
        @(negedge wclk);
        wrst_n = 0;
        @(negedge wclk);
        @(negedge wclk);
        wrst_n = 1;
        @(negedge wclk);
        // After reset, write pointer must be cleared to zero
        expected_wr_ptr      = 0;
        expected_mem_waddr   = 0;
        expected_mem_wen     = 0;
        expected_wfull       = 0;
        expected_walmost_full = 0;
    endtask

    // Task to perform a write operation and update expected state
    // Checks mem_wen and mem_waddr during the write cycle
    task automatic do_write();
        logic [AWIDTH:0] prev_wr_ptr;
        logic [AWIDTH:0] new_wr_ptr;
        prev_wr_ptr = expected_wr_ptr;

        // Drive wen high on negedge to avoid races
        @(negedge wclk);
        wen = 1;

        // On the next posedge, the DUT samples wen=1 and asserts mem_wen
        // Wait for posedge and a small delay for outputs to settle
        @(posedge wclk);
        #1;

        // During this cycle, mem_wen should be asserted (if not full)
        if (expected_wfull) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] do_write: Attempting write when FIFO is expected to be full");
        end

        if (mem_wen !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] do_write: mem_wen should be 1 during write. Got %0d", mem_wen);
        end

        // mem_waddr is driven by the current write pointer, which is the address
        // where the NEXT write will store data. After wen is sampled, the pointer
        // increments, so mem_waddr reflects the NEW pointer value.
        new_wr_ptr = prev_wr_ptr + 1'b1;
        if (mem_waddr !== new_wr_ptr) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] do_write: mem_waddr mismatch during write. Expected %0d, got %0d",
                   new_wr_ptr, mem_waddr);
        end

        // Deassert wen
        @(negedge wclk);
        wen = 0;

        // Update expected state: pointer increments, mem_waddr updates to new pointer
        expected_wr_ptr    = new_wr_ptr;
        expected_mem_waddr = expected_wr_ptr;
        expected_mem_wen   = 0;  // mem_wen should be deasserted after write

        // Update expected full/almost_full based on new pointer
        update_expected_full_status();

        // Wait one more cycle for outputs to settle, then verify steady state
        @(negedge wclk);
    endtask

    // Task to attempt a write when full (should be blocked)
    task automatic attempt_write_when_full();
        @(negedge wclk);
        wen = 1;

        @(posedge wclk);
        #1;

        // mem_wen should NOT be asserted when FIFO is full
        if (mem_wen !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] attempt_write_when_full: mem_wen should be 0 when full. Got %0d", mem_wen);
        end

        @(negedge wclk);
        wen = 0;

        // Expected state should NOT change
        expected_mem_wen = 0;
    endtask

    // Task to check steady-state write interface signals (wen=0)
    task automatic check_steady_state(string scenario);
        // mem_waddr should reflect current write pointer
        if (mem_waddr !== expected_mem_waddr) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: mem_waddr mismatch. Expected %0d, got %0d",
                   scenario, expected_mem_waddr, mem_waddr);
        end
        // mem_wen should be 0 when wen is not asserted
        if (mem_wen !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: mem_wen should be 0 when wen=0. Got %0d", mem_wen);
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
        // Since read pointer is at 0 (no reads performed), words in FIFO = expected_wr_ptr
        logic [AWIDTH:0] words;
        words = expected_wr_ptr;

        if (words >= RAM_DEPTH[AWIDTH:0]) begin
            expected_wfull = 1'b1;
        end else begin
            expected_wfull = 1'b0;
        end

        if (words >= ALMOST_FULL_THRESH[AWIDTH:0]) begin
            expected_walmost_full = 1'b1;
        end else begin
            expected_walmost_full = 1'b0;
        end
    endfunction

    // Task to wait for CDC synchronization
    task automatic wait_for_sync();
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
            check_steady_state(scenario);
        end

        // Now apply write reset
        apply_write_reset();
        wait_for_sync();

        // After reset, write pointer must be zero
        if (mem_waddr !== 0) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: After write reset, mem_waddr should be 0. Got %0d",
                   scenario, mem_waddr);
        end
        if (mem_wen !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: After write reset, mem_wen should be 0. Got %0d",
                   scenario, mem_wen);
        end
        if (wfull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: After write reset, wfull should be 0. Got %0d",
                   scenario, wfull);
        end
        if (walmost_full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: After write reset, walmost_full should be 0. Got %0d",
                   scenario, walmost_full);
        end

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
            check_steady_state(scenario);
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
            check_steady_state(scenario);
        end

        // Now FIFO should be full
        if (wfull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: FIFO should be full after %0d writes, but wfull=%0d",
                   scenario, RAM_DEPTH, wfull);
        end

        // Attempt another write - should be blocked
        attempt_write_when_full();
        wait_for_sync();
        check_steady_state(scenario);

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
            check_steady_state(scenario);
        end

        // Now keep wen low and verify no writes occur
        @(negedge wclk);
        wen = 0;
        expected_mem_wen = 0;
        // expected_wr_ptr and expected_mem_waddr should remain unchanged
        repeat(5) begin
            @(negedge wclk);
            check_steady_state(scenario);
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
            check_steady_state(scenario);
        end

        // Verify pointer has wrapped (should be at RAM_DEPTH, which is 2^AWIDTH)
        // The write pointer is AWIDTH+1 bits wide, so after RAM_DEPTH writes it should be RAM_DEPTH
        if (expected_wr_ptr !== RAM_DEPTH[AWIDTH:0]) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: Expected write pointer to be %0d after %0d writes, got %0d",
                   scenario, RAM_DEPTH, RAM_DEPTH, expected_wr_ptr);
        end

        // mem_waddr should reflect the current write pointer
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
