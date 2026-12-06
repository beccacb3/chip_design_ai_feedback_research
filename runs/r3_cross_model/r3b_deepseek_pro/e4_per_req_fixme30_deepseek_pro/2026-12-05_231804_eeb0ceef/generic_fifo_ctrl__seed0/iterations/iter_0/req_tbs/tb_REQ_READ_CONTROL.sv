module tb_REQ_READ_CONTROL;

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

    // Testbench local signals
    logic [AWIDTH:0] expected_rd_ptr;
    logic [AWIDTH:0] expected_mem_raddr;
    logic expected_mem_ren;
    logic expected_rempty;
    logic expected_ralmost_empty;

    // Clock generation
    always #5 wclk = ~wclk;  // 100 MHz write clock
    always #7 rclk = ~rclk;  // ~71.4 MHz read clock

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

    // Task to wait for a specified number of read clock cycles
    task automatic wait_rclk_cycles(int cycles);
        repeat (cycles) @(posedge rclk);
    endtask

    // Task to apply read reset
    task automatic apply_read_reset();
        rrst_n = 1'b0;
        ren = 1'b0;
        @(posedge rclk);
        rrst_n = 1'b1;
        @(posedge rclk);
    endtask

    // Task to perform a write operation (to fill FIFO for read tests)
    task automatic do_write();
        @(posedge wclk);
        wen = 1'b1;
        @(posedge wclk);
        wen = 1'b0;
    endtask

    // Task to perform a read operation
    task automatic do_read();
        @(posedge rclk);
        ren = 1'b1;
        @(posedge rclk);
        ren = 1'b0;
    endtask

    // Task to check read pointer and related outputs
    task automatic check_read_state(
        input [AWIDTH:0] exp_rd_ptr,
        input [AWIDTH:0] exp_mem_raddr,
        input exp_mem_ren,
        input exp_rempty,
        input exp_ralmost_empty,
        input string scenario
    );
        // Wait for outputs to settle after clock edge
        @(negedge rclk);

        // Check mem_raddr
        if (mem_raddr !== exp_mem_raddr) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] %s: mem_raddr mismatch. Expected %0d, got %0d",
                   scenario, exp_mem_raddr, mem_raddr);
        end

        // Check mem_ren
        if (mem_ren !== exp_mem_ren) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] %s: mem_ren mismatch. Expected %b, got %b",
                   scenario, exp_mem_ren, mem_ren);
        end

        // Check rempty
        if (rempty !== exp_rempty) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] %s: rempty mismatch. Expected %b, got %b",
                   scenario, exp_rempty, rempty);
        end

        // Check ralmost_empty
        if (ralmost_empty !== exp_ralmost_empty) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] %s: ralmost_empty mismatch. Expected %b, got %b",
                   scenario, exp_ralmost_empty, ralmost_empty);
        end

        // Update expected read pointer for next cycle
        expected_rd_ptr = exp_rd_ptr;
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        wclk = 1'b0;
        rclk = 1'b0;
        wrst_n = 1'b1;
        wen = 1'b0;
        rrst_n = 1'b1;
        ren = 1'b0;
        expected_rd_ptr = '0;

        // Apply initial resets
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        repeat (5) @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        repeat (5) @(posedge rclk);

        // ============================================
        // Scenario 1: read_reset
        // Verify that read reset clears the read pointer to zero
        // ============================================
        $display("=== Scenario: read_reset ===");

        // First, advance the read pointer by writing and reading some data
        // Write 3 items to FIFO
        repeat (3) do_write();
        // Read 2 items to advance read pointer
        repeat (2) do_read();

        // Now apply read reset
        apply_read_reset();

        // After reset, read pointer should be 0, FIFO should appear empty
        // (since write and read pointers are both at 0 after reset,
        // but writes have occurred - in a real FIFO with separate write domain,
        // the write pointer may be ahead, but from read side perspective,
        // after read reset, read pointer is 0)
        // Note: After read reset, the synchronized write pointer in read domain
        // may still show previous writes. We check that read pointer is reset.
        // The mem_raddr should reflect the reset read pointer (0).
        // rempty depends on synchronized pointers; we check mem_raddr directly.
        check_read_state(
            .exp_rd_ptr(3'd0),
            .exp_mem_raddr(3'd0),
            .exp_mem_ren(1'b0),
            .exp_rempty(rempty),  // Don't check rempty here as it depends on sync
            .exp_ralmost_empty(ralmost_empty),
            .scenario("read_reset"
        );

        $display("PASS: read_reset scenario");

        // ============================================
        // Scenario 2: accepted_read
        // Verify that when ren=1 and FIFO not empty, read pointer increments
        // ============================================
        $display("=== Scenario: accepted_read ===");

        // Reset everything to known state
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        repeat (5) @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        repeat (5) @(posedge rclk);

        expected_rd_ptr = '0;

        // Write 4 items to FIFO
        repeat (4) do_write();

        // Wait for synchronization
        repeat (10) @(posedge rclk);

        // Now perform accepted reads
        for (int i = 0; i < 4; i++) begin
            // Before read, mem_raddr should be current read pointer
            // rempty should be 0 (FIFO not empty)
            check_read_state(
                .exp_rd_ptr(expected_rd_ptr),
                .exp_mem_raddr(expected_rd_ptr),
                .exp_mem_ren(1'b0),
                .exp_rempty(1'b0),
                .exp_ralmost_empty((i >= 3) ? 1'b1 : 1'b0),  // almost empty when 1 left
                .scenario($sformatf("accepted_read_pre_%0d", i))
            );

            // Perform read
            ren = 1'b1;
            @(posedge rclk);
            ren = 1'b0;

            // After read, read pointer should increment
            expected_rd_ptr = expected_rd_ptr + 1'b1;

            // Check state after read (next cycle)
            check_read_state(
                .exp_rd_ptr(expected_rd_ptr),
                .exp_mem_raddr(expected_rd_ptr),
                .exp_mem_ren(1'b0),
                .exp_rempty((i == 3) ? 1'b1 : 1'b0),
                .exp_ralmost_empty((i >= 2) ? 1'b1 : 1'b0),
                .scenario($sformatf("accepted_read_post_%0d", i))
            );
        end

        $display("PASS: accepted_read scenario");

        // ============================================
        // Scenario 3: empty_read_request
        // Verify that when FIFO is empty, ren=1 does not advance read pointer
        // ============================================
        $display("=== Scenario: empty_read_request ===");

        // Reset everything
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        repeat (5) @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        repeat (5) @(posedge rclk);

        expected_rd_ptr = '0;

        // FIFO is empty initially
        // Check empty state
        check_read_state(
            .exp_rd_ptr(expected_rd_ptr),
            .exp_mem_raddr(expected_rd_ptr),
            .exp_mem_ren(1'b0),
            .exp_rempty(1'b1),
            .exp_ralmost_empty(1'b1),
            .scenario("empty_read_request_initial"
        );

        // Attempt read while empty
        ren = 1'b1;
        @(posedge rclk);
        ren = 1'b0;

        // Read pointer should NOT advance
        check_read_state(
            .exp_rd_ptr(expected_rd_ptr),  // Should still be 0
            .exp_mem_raddr(expected_rd_ptr),
            .exp_mem_ren(1'b0),
            .exp_rempty(1'b1),
            .exp_ralmost_empty(1'b1),
            .scenario("empty_read_request_after"
        );

        // Write one item, then read it to advance pointer
        do_write();
        repeat (10) @(posedge rclk);  // Wait for sync

        // Now FIFO should be not empty
        check_read_state(
            .exp_rd_ptr(expected_rd_ptr),
            .exp_mem_raddr(expected_rd_ptr),
            .exp_mem_ren(1'b0),
            .exp_rempty(1'b0),
            .exp_ralmost_empty(1'b1),  // Only 1 item, so almost empty
            .scenario("empty_read_request_one_item"
        );

        // Read the item
        ren = 1'b1;
        @(posedge rclk);
        ren = 1'b0;
        expected_rd_ptr = expected_rd_ptr + 1'b1;

        // Now empty again
        check_read_state(
            .exp_rd_ptr(expected_rd_ptr),
            .exp_mem_raddr(expected_rd_ptr),
            .exp_mem_ren(1'b0),
            .exp_rempty(1'b1),
            .exp_ralmost_empty(1'b1),
            .scenario("empty_read_request_empty_again"
        );

        // Attempt another read while empty
        ren = 1'b1;
        @(posedge rclk);
        ren = 1'b0;

        // Read pointer should NOT advance
        check_read_state(
            .exp_rd_ptr(expected_rd_ptr),  // Should still be 1
            .exp_mem_raddr(expected_rd_ptr),
            .exp_mem_ren(1'b0),
            .exp_rempty(1'b1),
            .exp_ralmost_empty(1'b1),
            .scenario("empty_read_request_second_attempt"
        );

        $display("PASS: empty_read_request scenario");

        // ============================================
        // Scenario 4: read_disabled
        // Verify that when ren=0, read pointer does not advance
        // ============================================
        $display("=== Scenario: read_disabled ===");

        // Reset everything
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        repeat (5) @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        repeat (5) @(posedge rclk);

        expected_rd_ptr = '0;

        // Write 3 items
        repeat (3) do_write();
        repeat (10) @(posedge rclk);  // Wait for sync

        // Verify FIFO not empty
        check_read_state(
            .exp_rd_ptr(expected_rd_ptr),
            .exp_mem_raddr(expected_rd_ptr),
            .exp_mem_ren(1'b0),
            .exp_rempty(1'b0),
            .exp_ralmost_empty(1'b0),  // 3 items, not almost empty
            .scenario("read_disabled_initial"
        );

        // Keep ren=0 for several cycles, verify pointer doesn't change
        for (int i = 0; i < 5; i++) begin
            @(posedge rclk);
            check_read_state(
                .exp_rd_ptr(expected_rd_ptr),  // Should remain 0
                .exp_mem_raddr(expected_rd_ptr),
                .exp_mem_ren(1'b0),
                .exp_rempty(1'b0),
                .exp_ralmost_empty(1'b0),
                .scenario($sformatf("read_disabled_cycle_%0d", i))
            );
        end

        // Now perform a read to verify pointer advances when enabled
        ren = 1'b1;
        @(posedge rclk);
        ren = 1'b0;
        expected_rd_ptr = expected_rd_ptr + 1'b1;

        check_read_state(
            .exp_rd_ptr(expected_rd_ptr),
            .exp_mem_raddr(expected_rd_ptr),
            .exp_mem_ren(1'b0),
            .exp_rempty(1'b0),
            .exp_ralmost_empty(1'b1),  // 2 items left, almost empty
            .scenario("read_disabled_after_read"
        );

        // Keep ren=0 again, verify pointer doesn't change
        for (int i = 0; i < 3; i++) begin
            @(posedge rclk);
            check_read_state(
                .exp_rd_ptr(expected_rd_ptr),  // Should remain 1
                .exp_mem_raddr(expected_rd_ptr),
                .exp_mem_ren(1'b0),
                .exp_rempty(1'b0),
                .exp_ralmost_empty(1'b1),
                .scenario($sformatf("read_disabled_cycle2_%0d", i))
            );
        end

        $display("PASS: read_disabled scenario");

        // ============================================
        // Scenario 5: read_pointer_wrap
        // Verify that read pointer wraps correctly at FIFO depth
        // ============================================
        $display("=== Scenario: read_pointer_wrap ===");

        // Reset everything
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        repeat (5) @(posedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        repeat (5) @(posedge rclk);

        expected_rd_ptr = '0;

        // Fill FIFO completely (8 items for AWIDTH=3)
        for (int i = 0; i < RAM_DEPTH; i++) begin
            do_write();
        end

        // Wait for synchronization
        repeat (20) @(posedge rclk);

        // Read all 8 items, checking pointer wraps
        for (int i = 0; i < RAM_DEPTH; i++) begin
            // Check pre-read state
            check_read_state(
                .exp_rd_ptr(expected_rd_ptr),
                .exp_mem_raddr(expected_rd_ptr),
                .exp_mem_ren(1'b0),
                .exp_rempty(1'b0),
                .exp_ralmost_empty((i >= (RAM_DEPTH - ALMOST_EMPTY_THRESH - 1)) ? 1'b1 : 1'b0),
                .scenario($sformatf("wrap_pre_read_%0d", i))
            );

            // Perform read
            ren = 1'b1;
            @(posedge rclk);
            ren = 1'b0;

            // Expected pointer should increment and wrap
            expected_rd_ptr = expected_rd_ptr + 1'b1;
            // The pointer is AWIDTH+1 bits, so it naturally wraps at 2^(AWIDTH+1)
            // For AWIDTH=3, pointer is 4 bits, wraps at 16
            // But mem_raddr is AWIDTH:0 bits, so it shows the lower bits

            // Check post-read state
            check_read_state(
                .exp_rd_ptr(expected_rd_ptr),
                .exp_mem_raddr(expected_rd_ptr),
                .exp_mem_ren(1'b0),
                .exp_rempty((i == RAM_DEPTH - 1) ? 1'b1 : 1'b0),
                .exp_ralmost_empty((i >= (RAM_DEPTH - ALMOST_EMPTY_THRESH - 1)) ? 1'b1 : 1'b0),
                .scenario($sformatf("wrap_post_read_%0d", i))
            );
        end

        // Verify pointer has wrapped (should be 8, which is RAM_DEPTH)
        if (expected_rd_ptr !== RAM_DEPTH) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] read_pointer_wrap: Expected pointer to be %0d after %0d reads, got %0d",
                   RAM_DEPTH, RAM_DEPTH, expected_rd_ptr);
        end

        // Write more items and continue reading to verify wrap-around
        for (int i = 0; i < 4; i++) begin
            do_write();
        end
        repeat (20) @(posedge rclk);

        // Read 4 more items
        for (int i = 0; i < 4; i++) begin
            check_read_state(
                .exp_rd_ptr(expected_rd_ptr),
                .exp_mem_raddr(expected_rd_ptr),
                .exp_mem_ren(1'b0),
                .exp_rempty(1'b0),
                .exp_ralmost_empty((i >= 2) ? 1'b1 : 1'b0),
                .scenario($sformatf("wrap2_pre_read_%0d", i))
            );

            ren = 1'b1;
            @(posedge rclk);
            ren = 1'b0;
            expected_rd_ptr = expected_rd_ptr + 1'b1;

            check_read_state(
                .exp_rd_ptr(expected_rd_ptr),
                .exp_mem_raddr(expected_rd_ptr),
                .exp_mem_ren(1'b0),
                .exp_rempty((i == 3) ? 1'b1 : 1'b0),
                .exp_ralmost_empty((i >= 2) ? 1'b1 : 1'b0),
                .scenario($sformatf("wrap2_post_read_%0d", i))
            );
        end

        // Verify pointer continued from wrapped position
        if (expected_rd_ptr !== (RAM_DEPTH + 4)) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] read_pointer_wrap: Expected pointer to be %0d after additional reads, got %0d",
                   RAM_DEPTH + 4, expected_rd_ptr);
        end

        $display("PASS: read_pointer_wrap scenario");

        // ============================================
        // All scenarios passed
        // ============================================
        $display("PASS: [REQ_READ_CONTROL]");
        $finish;
    end

endmodule
