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
    logic              expected_wfull;
    logic              expected_mem_wen;
    logic [AWIDTH:0]   expected_mem_waddr;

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

    // Read side kept idle (not the focus of this testbench)
    initial begin
        ren   = 0;
        rrst_n = 1;
    end

    // Task to apply write reset
    task automatic apply_write_reset();
        @(negedge wclk);
        wrst_n = 0;
        @(negedge wclk);
        wrst_n = 1;
        @(negedge wclk);
    endtask

    // Task to perform a write operation and check results
    task automatic do_write_and_check(
        input logic expect_success,
        input string  scenario
    );
        logic [AWIDTH:0] prev_wr_ptr;
        logic            prev_wfull;
        logic            prev_mem_wen;
        logic [AWIDTH:0] prev_mem_waddr;

        // Capture previous state
        prev_wr_ptr   = expected_wr_ptr;
        prev_wfull    = expected_wfull;
        prev_mem_wen  = expected_mem_wen;
        prev_mem_waddr = expected_mem_waddr;

        // Apply write enable
        @(negedge wclk);
        wen = 1;
        @(negedge wclk);
        wen = 0;

        // Allow time for outputs to settle
        #1;

        if (expect_success) begin
            // Check that write pointer incremented
            if (mem_waddr !== (prev_wr_ptr + 1'b1)) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: mem_waddr did not increment. Expected %0d, got %0d",
                       scenario, prev_wr_ptr + 1'b1, mem_waddr);
            end
            // Check that mem_wen was asserted
            if (mem_wen !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: mem_wen was not asserted during write", scenario);
            end
            // Update expected state
            expected_wr_ptr   = prev_wr_ptr + 1'b1;
            expected_mem_waddr = expected_wr_ptr;
            expected_mem_wen  = 1'b0; // Will be updated on next cycle

            // Check wfull if we just filled the FIFO
            if (expected_wr_ptr[AWIDTH-1:0] == 0 && expected_wr_ptr[AWIDTH] != prev_wr_ptr[AWIDTH]) begin
                // Wrapped around - FIFO is full
                expected_wfull = 1'b1;
            end
        end else begin
            // Check that write pointer did NOT increment
            if (mem_waddr !== prev_mem_waddr) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: mem_waddr changed unexpectedly. Expected %0d, got %0d",
                       scenario, prev_mem_waddr, mem_waddr);
            end
            // Check that mem_wen was NOT asserted
            if (mem_wen !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: mem_wen was asserted when it should not be", scenario);
            end
            // Expected state remains unchanged
        end

        // Check wfull output matches expected
        if (wfull !== expected_wfull) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: wfull mismatch. Expected %0d, got %0d",
                   scenario, expected_wfull, wfull);
        end

        // Check mem_waddr output matches expected
        if (mem_waddr !== expected_mem_waddr) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: mem_waddr mismatch. Expected %0d, got %0d",
                   scenario, expected_mem_waddr, mem_waddr);
        end
    endtask

    // Task to check reset state
    task automatic check_reset_state(input string scenario);
        #1;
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

    // Main test sequence
    initial begin
        integer i;

        // Initialize signals
        wen   = 0;
        wrst_n = 1;
        expected_wr_ptr   = '0;
        expected_wfull    = 1'b0;
        expected_mem_wen  = 1'b0;
        expected_mem_waddr = '0;

        // Wait for initial clocks
        repeat(5) @(negedge wclk);

        // ============================================
        // SCENARIO: write_reset
        // ============================================
        $display("Running scenario: write_reset");

        // Do a few writes to move pointer away from zero
        for (i = 0; i < 3; i++) begin
            do_write_and_check(1, "write_reset: pre-reset write");
        end

        // Apply write reset
        apply_write_reset();

        // Check that write pointer is cleared to zero
        expected_wr_ptr   = '0;
        expected_wfull    = 1'b0;
        expected_mem_wen  = 1'b0;
        expected_mem_waddr = '0;
        check_reset_state("write_reset");

        $display("PASS: write_reset scenario");

        // ============================================
        // SCENARIO: accepted_write
        // ============================================
        $display("Running scenario: accepted_write");

        // Reset to known state
        apply_write_reset();
        expected_wr_ptr   = '0;
        expected_wfull    = 1'b0;
        expected_mem_wen  = 1'b0;
        expected_mem_waddr = '0;

        // Perform several accepted writes
        for (i = 0; i < 5; i++) begin
            do_write_and_check(1, $sformatf("accepted_write: write %0d", i));
        end

        $display("PASS: accepted_write scenario");

        // ============================================
        // SCENARIO: blocked_full_write
        // ============================================
        $display("Running scenario: blocked_full_write");

        // Reset to known state
        apply_write_reset();
        expected_wr_ptr   = '0;
        expected_wfull    = 1'b0;
        expected_mem_wen  = 1'b0;
        expected_mem_waddr = '0;

        // Fill the FIFO completely
        // RAM_DEPTH = 8, so we need 8 writes to fill
        for (i = 0; i < RAM_DEPTH; i++) begin
            do_write_and_check(1, $sformatf("blocked_full_write: fill write %0d", i));
        end

        // Now FIFO should be full
        if (wfull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] blocked_full_write: wfull not asserted after filling FIFO");
        end

        // Attempt write when full - should be blocked
        do_write_and_check(0, "blocked_full_write: blocked write");

        $display("PASS: blocked_full_write scenario");

        // ============================================
        // SCENARIO: write_disabled
        // ============================================
        $display("Running scenario: write_disabled");

        // Reset to known state
        apply_write_reset();
        expected_wr_ptr   = '0;
        expected_wfull    = 1'b0;
        expected_mem_wen  = 1'b0;
        expected_mem_waddr = '0;

        // Do one write to move from reset
        do_write_and_check(1, "write_disabled: initial write");

        // Now keep wen low and verify no writes occur
        @(negedge wclk);
        wen = 0;
        @(negedge wclk);
        #1;

        // Check that outputs remain stable
        if (mem_waddr !== expected_mem_waddr) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] write_disabled: mem_waddr changed when wen=0");
        end
        if (mem_wen !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] write_disabled: mem_wen asserted when wen=0");
        end

        // Multiple cycles with wen=0
        repeat(3) begin
            @(negedge wclk);
            #1;
            if (mem_waddr !== expected_mem_waddr) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] write_disabled: mem_waddr changed during disabled cycles");
            end
            if (mem_wen !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WRITE_CONTROL] write_disabled: mem_wen asserted during disabled cycles");
            end
        end

        $display("PASS: write_disabled scenario");

        // ============================================
        // SCENARIO: write_pointer_wrap
        // ============================================
        $display("Running scenario: write_pointer_wrap");

        // Reset to known state
        apply_write_reset();
        expected_wr_ptr   = '0;
        expected_wfull    = 1'b0;
        expected_mem_wen  = 1'b0;
        expected_mem_waddr = '0;

        // We need to simulate reads to make space for wrap-around
        // Since we're not testing read side, we'll use reset to clear pointers
        // and then fill again to demonstrate wrap behavior

        // First, fill the FIFO partially
        for (i = 0; i < 4; i++) begin
            do_write_and_check(1, $sformatf("write_pointer_wrap: pre-wrap write %0d", i));
        end

        // Record current pointer value
        // Now reset to clear read pointer (simulating reads)
        // Actually, we can't easily simulate reads without controlling read side.
        // Instead, we'll fill the FIFO completely, then reset, then fill again
        // to show the pointer wraps around correctly.

        // Fill completely
        for (i = 4; i < RAM_DEPTH; i++) begin
            do_write_and_check(1, $sformatf("write_pointer_wrap: fill to full %0d", i));
        end

        // Verify full
        if (wfull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] write_pointer_wrap: FIFO not full before wrap test");
        end

        // Now reset to clear both pointers
        apply_write_reset();
        expected_wr_ptr   = '0;
        expected_wfull    = 1'b0;
        expected_mem_wen  = 1'b0;
        expected_mem_waddr = '0;

        // Fill again to demonstrate pointer increments through full range
        for (i = 0; i < RAM_DEPTH; i++) begin
            do_write_and_check(1, $sformatf("write_pointer_wrap: post-reset fill %0d", i));
        end

        // Verify full again
        if (wfull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] write_pointer_wrap: FIFO not full after second fill");
        end

        // The pointer should have wrapped from 7 to 8 (binary: 111 to 1000)
        // mem_waddr should show the lower AWIDTH bits (3 bits) = 0
        // but the extended bit indicates wrap
        if (mem_waddr[AWIDTH-1:0] !== '0) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] write_pointer_wrap: mem_waddr lower bits not zero after wrap. Got %0d",
                   mem_waddr[AWIDTH-1:0]);
        end

        $display("PASS: write_pointer_wrap scenario");

        // ============================================
        // Additional checks: mem_wen behavior
        // ============================================
        $display("Running additional mem_wen checks");

        // Reset
        apply_write_reset();
        expected_wr_ptr   = '0;
        expected_wfull    = 1'b0;
        expected_mem_wen  = 1'b0;
        expected_mem_waddr = '0;

        // Verify mem_wen is low when wen=0
        @(negedge wclk);
        wen = 0;
        @(negedge wclk);
        #1;
        if (mem_wen !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen check: mem_wen high when wen=0");
        end

        // Verify mem_wen is high when wen=1 and not full
        @(negedge wclk);
        wen = 1;
        @(negedge wclk);
        #1;
        if (mem_wen !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen check: mem_wen low when wen=1 and not full");
        end
        wen = 0;

        // Fill FIFO
        for (i = 1; i < RAM_DEPTH; i++) begin
            do_write_and_check(1, $sformatf("mem_wen check: fill %0d", i));
        end

        // Now FIFO is full, verify mem_wen is low when wen=1
        @(negedge wclk);
        wen = 1;
        @(negedge wclk);
        #1;
        if (mem_wen !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen check: mem_wen high when wen=1 and FIFO full");
        end
        wen = 0;

        $display("PASS: additional mem_wen checks");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_WRITE_CONTROL]");
        $finish;
    end

endmodule
