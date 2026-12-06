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
    integer            write_count;

    // Sampled values for checking (captured at posedge to avoid races)
    logic              sampled_mem_wen;
    logic [AWIDTH:0]   sampled_mem_waddr;
    logic              sampled_wfull;

    // Clock generation
    localparam WCLK_PERIOD = 10;
    localparam RCLK_PERIOD = 12;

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
    initial wclk = 0;
    always #(WCLK_PERIOD/2) wclk = ~wclk;

    initial rclk = 0;
    always #(RCLK_PERIOD/2) rclk = ~rclk;

    // Read side: apply reset then keep idle
    initial begin
        ren   = 0;
        rrst_n = 0;
        repeat(3) @(posedge rclk);
        rrst_n = 1;
    end

    // Sample DUT outputs at posedge wclk using NBA to capture
    // the values present during that cycle
    always @(posedge wclk) begin
        sampled_mem_wen   <= mem_wen;
        sampled_mem_waddr <= mem_waddr;
        sampled_wfull     <= wfull;
    end

    // Task to apply write reset and wait for it to take effect
    task automatic apply_write_reset();
        @(negedge wclk);
        wrst_n = 0;
        @(negedge wclk);
        wrst_n = 1;
        // Wait for reset to propagate and CDC to settle
        repeat(5) @(posedge wclk);
    endtask

    // Task to perform a write operation and check results
    // Drives wen on negedge, waits for posedge where DUT samples,
    // then checks the sampled outputs captured at that posedge.
    task automatic do_write_and_check(
        input logic expect_success,
        input string  scenario
    );
        logic [AWIDTH:0] prev_expected_wr_ptr;
        logic [AWIDTH:0] prev_expected_mem_waddr;
        integer          prev_write_count;

        // Capture previous expected state
        prev_expected_wr_ptr   = expected_wr_ptr;
        prev_expected_mem_waddr = expected_mem_waddr;
        prev_write_count       = write_count;

        // Drive wen on negedge to avoid races with posedge sampling
        @(negedge wclk);
        wen = 1;
        // Wait for the posedge where DUT samples wen=1
        @(posedge wclk);
        // Deassert wen after the sampling edge
        wen = 0;
        // Wait one more posedge for registered outputs to update
        @(posedge wclk);

        // Now check the sampled values from the cycle where wen was active
        if (expect_success) begin
            // Check that mem_wen was asserted during the write cycle
            if (sampled_mem_wen !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: mem_wen was not asserted during write. Got %b",
                       scenario, sampled_mem_wen);
            end

            // Check that mem_waddr equals the previous write pointer
            if (sampled_mem_waddr !== prev_expected_wr_ptr) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: mem_waddr mismatch. Expected %0d, got %0d",
                       scenario, prev_expected_wr_ptr, sampled_mem_waddr);
            end

            // Update expected state: write pointer increments
            expected_wr_ptr   = prev_expected_wr_ptr + 1'b1;
            expected_mem_waddr = expected_wr_ptr;
            write_count       = prev_write_count + 1;
        end else begin
            // Check that mem_wen was NOT asserted
            if (sampled_mem_wen !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: mem_wen was asserted when it should not be. Got %b",
                       scenario, sampled_mem_wen);
            end

            // Check that mem_waddr did not change from previous expected value
            if (sampled_mem_waddr !== prev_expected_mem_waddr) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: mem_waddr changed unexpectedly. Expected %0d, got %0d",
                       scenario, prev_expected_mem_waddr, sampled_mem_waddr);
            end

            // Expected state remains unchanged
        end
    endtask

    // Task to check reset state (uses current values after reset settling)
    task automatic check_reset_state(input string scenario);
        if (mem_waddr !== '0) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: mem_waddr not zero after reset. Got %0d", scenario, mem_waddr);
        end
        if (mem_wen !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: mem_wen not zero after reset. Got %0d", scenario, mem_wen);
        end
        if (wfull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: wfull not zero after reset. Got %0d", scenario, wfull);
        end
    endtask

    // Task to wait a full write clock cycle with wen=0 and verify no changes
    task automatic check_idle_cycle(input string scenario);
        @(negedge wclk);
        wen = 0;
        @(posedge wclk);
        @(posedge wclk); // wait for registered outputs
        if (sampled_mem_wen !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: mem_wen asserted when wen=0. Got %b",
                   scenario, sampled_mem_wen);
        end
        if (sampled_mem_waddr !== expected_mem_waddr) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: mem_waddr changed when wen=0. Expected %0d, got %0d",
                   scenario, expected_mem_waddr, sampled_mem_waddr);
        end
    endtask

    // Main test sequence
    initial begin
        integer i;

        // Initialize signals
        wen   = 0;
        wrst_n = 1;
        expected_wr_ptr   = '0;
        expected_mem_waddr = '0;
        write_count       = 0;

        // Wait for clocks to start and read-side reset to complete
        repeat(10) @(posedge wclk);

        // Apply initial write reset
        apply_write_reset();
        expected_wr_ptr   = '0;
        expected_mem_waddr = '0;
        write_count       = 0;

        // ============================================
        // SCENARIO: write_reset
        // ============================================
        $display("Running scenario: write_reset");

        // Do a few writes to move pointer away from zero
        for (i = 0; i < 3; i++) begin
            do_write_and_check(1, $sformatf("write_reset: pre-reset write %0d", i));
        end

        // Apply write reset
        apply_write_reset();

        // Check that write pointer is cleared to zero
        expected_wr_ptr   = '0;
        expected_mem_waddr = '0;
        write_count       = 0;
        check_reset_state("write_reset");

        $display("PASS: write_reset scenario");

        // ============================================
        // SCENARIO: accepted_write
        // ============================================
        $display("Running scenario: accepted_write");

        // Reset to known state
        apply_write_reset();
        expected_wr_ptr   = '0;
        expected_mem_waddr = '0;
        write_count       = 0;

        // Perform several accepted writes
        for (i = 0; i < 5; i++) begin
            do_write_and_check(1, $sformatf("accepted_write: write %0d", i));
        end

        // Verify write_count matches expected
        if (write_count != 5) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] accepted_write: write_count mismatch. Expected 5, got %0d", write_count);
        end

        $display("PASS: accepted_write scenario");

        // ============================================
        // SCENARIO: blocked_full_write
        // ============================================
        $display("Running scenario: blocked_full_write");

        // Reset to known state
        apply_write_reset();
        expected_wr_ptr   = '0;
        expected_mem_waddr = '0;
        write_count       = 0;

        // Fill the FIFO completely
        for (i = 0; i < RAM_DEPTH; i++) begin
            do_write_and_check(1, $sformatf("blocked_full_write: fill write %0d", i));
        end

        // Now FIFO should be full - check sampled_wfull from last write cycle
        if (sampled_wfull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] blocked_full_write: wfull not asserted after filling FIFO. Got %b",
                   sampled_wfull);
        end

        // Attempt write when full - should be blocked
        do_write_and_check(0, "blocked_full_write: blocked write");

        // Verify wfull remains asserted
        if (wfull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] blocked_full_write: wfull deasserted unexpectedly");
        end

        $display("PASS: blocked_full_write scenario");

        // ============================================
        // SCENARIO: write_disabled
        // ============================================
        $display("Running scenario: write_disabled");

        // Reset to known state
        apply_write_reset();
        expected_wr_ptr   = '0;
        expected_mem_waddr = '0;
        write_count       = 0;

        // Do one write to move from reset
        do_write_and_check(1, "write_disabled: initial write");

        // Now keep wen low and verify no writes occur over multiple cycles
        for (i = 0; i < 5; i++) begin
            check_idle_cycle($sformatf("write_disabled: idle cycle %0d", i));
        end

        $display("PASS: write_disabled scenario");

        // ============================================
        // SCENARIO: write_pointer_wrap
        // ============================================
        $display("Running scenario: write_pointer_wrap");

        // Reset to known state
        apply_write_reset();
        expected_wr_ptr   = '0;
        expected_mem_waddr = '0;
        write_count       = 0;

        // Fill the FIFO completely to exercise all address values
        for (i = 0; i < RAM_DEPTH; i++) begin
            do_write_and_check(1, $sformatf("write_pointer_wrap: fill write %0d", i));
        end

        // Verify full
        if (wfull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] write_pointer_wrap: FIFO not full after filling");
        end

        // Verify the write pointer has reached RAM_DEPTH (binary wrap)
        if (expected_wr_ptr != RAM_DEPTH) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] write_pointer_wrap: expected_wr_ptr mismatch. Expected %0d, got %0d",
                   RAM_DEPTH, expected_wr_ptr);
        end

        // mem_waddr should show the lower AWIDTH bits = 0 (wrapped)
        // Use a temporary variable for part-select
        begin
            logic [AWIDTH-1:0] addr_lower;
            addr_lower = mem_waddr[AWIDTH-1:0];
            if (addr_lower !== '0) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] write_pointer_wrap: mem_waddr lower bits not zero after wrap. Got %0d",
                       addr_lower);
            end
        end

        $display("PASS: write_pointer_wrap scenario");

        // ============================================
        // Additional checks: mem_wen behavior
        // ============================================
        $display("Running additional mem_wen checks");

        // Reset
        apply_write_reset();
        expected_wr_ptr   = '0;
        expected_mem_waddr = '0;
        write_count       = 0;

        // Verify mem_wen is low when wen=0 (idle cycle)
        check_idle_cycle("mem_wen check: idle");

        // Verify mem_wen is high when wen=1 and not full
        do_write_and_check(1, "mem_wen check: single write");

        // Fill FIFO to full
        for (i = 1; i < RAM_DEPTH; i++) begin
            do_write_and_check(1, $sformatf("mem_wen check: fill %0d", i));
        end

        // Verify full
        if (wfull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen check: FIFO not full");
        end

        // Now FIFO is full, attempt write and verify mem_wen is low
        do_write_and_check(0, "mem_wen check: blocked write when full");

        $display("PASS: additional mem_wen checks");

        // ============================================
        // Additional check: mem_waddr driven by current write pointer
        // ============================================
        $display("Running mem_waddr tracking check");

        // Reset
        apply_write_reset();
        expected_wr_ptr   = '0;
        expected_mem_waddr = '0;
        write_count       = 0;

        // After reset, mem_waddr should be 0
        if (mem_waddr !== '0) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_waddr tracking: not zero after reset. Got %0d", mem_waddr);
        end

        // Perform writes and verify mem_waddr tracks expected_wr_ptr
        for (i = 0; i < 4; i++) begin
            do_write_and_check(1, $sformatf("mem_waddr tracking: write %0d", i));
            // After the write, mem_waddr should reflect the updated pointer
            if (mem_waddr !== expected_mem_waddr) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_waddr tracking: mismatch after write %0d. Expected %0d, got %0d",
                       i, expected_mem_waddr, mem_waddr);
            end
        end

        $display("PASS: mem_waddr tracking check");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_WRITE_CONTROL]");
        $finish;
    end

endmodule
