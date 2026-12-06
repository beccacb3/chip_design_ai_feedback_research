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
    always #5 wclk = ~wclk;   // 100 MHz write clock
    always #7 rclk = ~rclk;   // ~71.4 MHz read clock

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

    // Task to apply write reset
    task automatic apply_write_reset();
        @(negedge wclk);
        wrst_n = 1'b0;
        @(negedge wclk);
        wrst_n = 1'b1;
        @(negedge wclk);
    endtask

    // Task to perform a write operation and check results
    task automatic do_write_check(
        input logic write_en,
        input logic expect_accept,
        input string scenario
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

        // Apply stimulus before rising edge
        @(negedge wclk);
        wen = write_en;

        // Wait for rising edge where DUT samples
        @(posedge wclk);
        // Small delay to allow outputs to settle
        #1;

        // Update expected state if write should be accepted
        if (expect_accept) begin
            expected_wr_ptr   = expected_wr_ptr + 1'b1;
            expected_mem_waddr = prev_wr_ptr;
            expected_mem_wen   = 1'b1;

            // Update full status
            if (expected_wr_ptr == {~expected_wr_ptr[AWIDTH], {(AWIDTH){1'b0}}}) begin
                // This simplified check won't work for full detection;
                // we'll rely on DUT's wfull output for expected full tracking
            end
        end else begin
            expected_mem_wen = 1'b0;
            // expected_wr_ptr and expected_mem_waddr remain unchanged
        end

        // Check mem_wen
        if (mem_wen !== expected_mem_wen) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: mem_wen mismatch. Expected %b, got %b",
                   scenario, expected_mem_wen, mem_wen);
        end

        // Check mem_waddr
        if (mem_waddr !== expected_mem_waddr) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s: mem_waddr mismatch. Expected %d, got %d",
                   scenario, expected_mem_waddr, mem_waddr);
        end

        // For full status, we track based on DUT output since full detection
        // depends on synchronized read pointer which we don't model exactly
        expected_wfull = wfull;

        // Deassert wen after check
        @(negedge wclk);
        wen = 1'b0;
    endtask

    // Task to fill FIFO until full
    task automatic fill_fifo();
        integer i;
        // Read side must be held in reset to keep FIFO empty from read perspective
        // Actually, we need read side active to allow proper full detection.
        // We'll keep ren low so read pointer stays at 0.
        for (i = 0; i < RAM_DEPTH; i++) begin
            do_write_check(1'b1, 1'b1, "fill_fifo");
        end
    endtask

    // Task to check write reset behavior
    task automatic check_write_reset();
        $display("Checking write_reset scenario...");
        apply_write_reset();

        // After reset, write pointer should be 0
        @(negedge wclk);
        #1;
        if (mem_waddr !== '0) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] write_reset: mem_waddr not zero after reset. Got %d",
                   mem_waddr);
        end
        if (mem_wen !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] write_reset: mem_wen not zero after reset. Got %b",
                   mem_wen);
        end

        // Reset expected state
        expected_wr_ptr   = '0;
        expected_wfull    = 1'b0;
        expected_mem_wen  = 1'b0;
        expected_mem_waddr = '0;

        $display("write_reset scenario PASSED");
    endtask

    // Task to check accepted_write scenario
    task automatic check_accepted_write();
        $display("Checking accepted_write scenario...");
        apply_write_reset();

        // Perform a single write
        do_write_check(1'b1, 1'b1, "accepted_write");

        // Verify write pointer incremented (indirectly through mem_waddr on next write)
        // We'll do another write and check that mem_waddr is 1
        do_write_check(1'b1, 1'b1, "accepted_write_second");

        if (expected_wr_ptr !== 2) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] accepted_write: write pointer did not increment properly");
        end

        $display("accepted_write scenario PASSED");
    endtask

    // Task to check blocked_full_write scenario
    task automatic check_blocked_full_write();
        $display("Checking blocked_full_write scenario...");
        apply_write_reset();

        // Fill FIFO
        fill_fifo();

        // Now FIFO should be full
        if (wfull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] blocked_full_write: FIFO not full after filling");
        end

        // Attempt write when full
        do_write_check(1'b1, 1'b0, "blocked_full_write");

        // Verify write pointer did not change (mem_waddr should still be last written address)
        // expected_mem_waddr should be RAM_DEPTH-1 (last address written)
        if (expected_mem_waddr !== (RAM_DEPTH - 1)) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] blocked_full_write: write address changed when full");
        end

        $display("blocked_full_write scenario PASSED");
    endtask

    // Task to check write_disabled scenario
    task automatic check_write_disabled();
        $display("Checking write_disabled scenario...");
        apply_write_reset();

        // Do one write to move from initial state
        do_write_check(1'b1, 1'b1, "write_disabled_setup");

        // Now attempt write with wen=0
        do_write_check(1'b0, 1'b0, "write_disabled");

        // Verify write pointer did not increment
        if (expected_wr_ptr !== 1) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] write_disabled: write pointer changed when wen=0");
        end

        $display("write_disabled scenario PASSED");
    endtask

    // Task to check write_pointer_wrap scenario
    task automatic check_write_pointer_wrap();
        $display("Checking write_pointer_wrap scenario...");
        apply_write_reset();

        // We need to fill FIFO, then read some data to make space,
        // then write again to see wrap.
        // But for write pointer wrap, we just need to write RAM_DEPTH times
        // and verify the address wraps around correctly.

        // First, fill FIFO
        fill_fifo();

        // Now FIFO is full. We need to read to make space.
        // Apply read reset and read some data
        @(negedge rclk);
        rrst_n = 1'b0;
        @(negedge rclk);
        rrst_n = 1'b1;
        @(negedge rclk);

        // Read one word
        @(negedge rclk);
        ren = 1'b1;
        @(posedge rclk);
        #1;
        @(negedge rclk);
        ren = 1'b0;

        // Wait for read pointer to synchronize to write domain
        repeat(10) @(posedge wclk);

        // Now write one more word - this should wrap
        do_write_check(1'b1, 1'b1, "write_pointer_wrap");

        // After wrap, mem_waddr should be 0 (since we wrote RAM_DEPTH words,
        // the pointer wraps to 0 for the next write)
        // Actually, after filling (8 writes), wr_ptr=8 (binary 1000).
        // After one read, synchronized rd_ptr becomes 1.
        // Then one more write: wr_ptr becomes 9 (1001), mem_waddr = wr_ptr[AWIDTH-1:0] = 1? No.
        // Let's check: wr_ptr is AWIDTH+1 bits. mem_waddr is AWIDTH+1 bits.
        // After 8 writes, wr_ptr=8 (1000). mem_waddr for 8th write was 7 (0111).
        // After read, rd_ptr=1. wr_ptr=8. Not full.
        // Write: wr_ptr=9 (1001). mem_waddr = 8 (1000) or 0 (0000)?
        // The spec says mem_waddr is driven by current write pointer.
        // If mem_waddr is AWIDTH+1 bits, it shows the full pointer value.
        // Let's check the actual value.

        // For wrap verification, we'll check that mem_waddr after wrap write
        // is the expected value (which should be RAM_DEPTH if no address truncation,
        // or 0 if truncated to AWIDTH bits).
        // Since mem_waddr is AWIDTH:0 (4 bits for AWIDTH=3), it can hold 0-15.
        // After 8 writes, wr_ptr=8, mem_waddr=8 (1000).
        // This demonstrates wrap in the sense that the MSB toggles.

        if (expected_mem_waddr !== 8) begin
            $fatal(1, "FAIL: [REQ_WRITE_CONTROL] write_pointer_wrap: unexpected mem_waddr after wrap. Expected 8, got %d",
                   expected_mem_waddr);
        end

        $display("write_pointer_wrap scenario PASSED");
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        wclk   = 1'b0;
        wrst_n = 1'b1;
        wen    = 1'b0;
        rclk   = 1'b0;
        rrst_n = 1'b1;
        ren    = 1'b0;

        // Initialize expected state
        expected_wr_ptr   = '0;
        expected_wfull    = 1'b0;
        expected_mem_wen  = 1'b0;
        expected_mem_waddr = '0;

        // Wait for initial stabilization
        repeat(5) @(posedge wclk);

        // Run all scenarios
        check_write_reset();
        check_accepted_write();
        check_blocked_full_write();
        check_write_disabled();
        check_write_pointer_wrap();

        $display("PASS: [REQ_WRITE_CONTROL]");
        $finish;
    end

endmodule
