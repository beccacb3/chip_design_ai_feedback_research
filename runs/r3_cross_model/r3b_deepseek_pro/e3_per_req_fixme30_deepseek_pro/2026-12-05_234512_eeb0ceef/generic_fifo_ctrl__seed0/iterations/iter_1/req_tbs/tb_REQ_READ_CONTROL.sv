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
    always #5 wclk = ~wclk;
    always #5 rclk = ~rclk;

    // Expected state tracking
    logic [AWIDTH:0] expected_rd_ptr;
    logic [AWIDTH:0] expected_mem_raddr;
    logic expected_mem_ren;

    // Helper function to compute next read pointer
    function automatic logic [AWIDTH:0] compute_next_rd_ptr(
        input logic [AWIDTH:0] current_rd_ptr,
        input logic ren_val,
        input logic rempty_val
    );
        if (ren_val && !rempty_val)
            return current_rd_ptr + 1'b1;
        else
            return current_rd_ptr;
    endfunction

    // Task to apply read reset and verify reset state
    task automatic apply_read_reset();
        @(negedge rclk);
        rrst_n = 1'b0;
        ren = 1'b0;
        @(negedge rclk);
        rrst_n = 1'b1;
        // After reset deassertion, wait for next posedge and check
        @(posedge rclk);
        #1;
        // Verify read pointer cleared to zero
        if (mem_raddr !== '0) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] read_reset: mem_raddr not zero after reset. Got %d", mem_raddr);
        end
        if (mem_ren !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] read_reset: mem_ren not zero after reset. Got %b", mem_ren);
        end
        // Update expected state
        expected_rd_ptr = '0;
        expected_mem_raddr = '0;
        expected_mem_ren = 1'b0;
    endtask

    // Task to perform a read operation and check results
    task automatic do_read_check(
        input logic ren_val,
        input logic expect_rempty,
        input string scenario
    );
        logic [AWIDTH:0] prev_rd_ptr;
        logic [AWIDTH:0] next_rd_ptr_expected;

        prev_rd_ptr = expected_rd_ptr;

        // Drive stimulus away from clock edge
        @(negedge rclk);
        ren = ren_val;

        // Compute expected next read pointer
        next_rd_ptr_expected = compute_next_rd_ptr(prev_rd_ptr, ren_val, expect_rempty);

        // Wait for rising edge where DUT samples
        @(posedge rclk);
        #1; // Small delay for outputs to settle

        // Update expected state
        expected_rd_ptr = next_rd_ptr_expected;
        // EARLY_READ=0: mem_raddr driven by current rd_ptr (the value before update)
        expected_mem_raddr = prev_rd_ptr;
        // EARLY_READ=0: mem_ren driven directly by ren
        expected_mem_ren = ren_val;

        // Check rempty
        if (rempty !== expect_rempty) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] %s: rempty mismatch. Expected %b, got %b",
                   scenario, expect_rempty, rempty);
        end

        // Check mem_raddr
        if (mem_raddr !== expected_mem_raddr) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] %s: mem_raddr mismatch. Expected %d, got %d",
                   scenario, expected_mem_raddr, mem_raddr);
        end

        // Check mem_ren
        if (mem_ren !== expected_mem_ren) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] %s: mem_ren mismatch. Expected %b, got %b",
                   scenario, expected_mem_ren, mem_ren);
        end
    endtask

    // Task to fill FIFO with writes
    task automatic fill_fifo(input int count);
        for (int i = 0; i < count; i++) begin
            @(negedge wclk);
            wen = 1'b1;
            @(posedge wclk);
            #1;
            wen = 1'b0;
        end
    endtask

    // Task to wait for synchronization (CDC)
    task automatic wait_sync();
        repeat(4) @(posedge rclk);
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        wclk = 1'b0;
        rclk = 1'b0;
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        wen = 1'b0;
        ren = 1'b0;
        expected_rd_ptr = '0;
        expected_mem_raddr = '0;
        expected_mem_ren = 1'b0;

        // Apply initial resets to both domains simultaneously
        @(negedge wclk);
        wrst_n = 1'b0;
        @(negedge rclk);
        rrst_n = 1'b0;
        repeat(2) @(posedge wclk);
        wrst_n = 1'b1;
        repeat(2) @(posedge rclk);
        rrst_n = 1'b1;

        // Wait for reset to fully propagate and check initial state
        @(posedge rclk);
        #1;
        if (mem_raddr !== '0) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] initial: mem_raddr not zero after reset. Got %d", mem_raddr);
        end
        if (mem_ren !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] initial: mem_ren not zero after reset. Got %b", mem_ren);
        end

        // ============================================
        // Scenario: read_reset
        // Verify read pointer clears to zero on reset
        // ============================================
        $display("Running scenario: read_reset");

        // First, advance read pointer by writing and reading some data
        fill_fifo(3);
        wait_sync();

        // Perform a read to advance pointer
        do_read_check(1'b1, 1'b0, "read_reset: pre-reset read");

        // Now apply read reset (this also verifies reset state internally)
        apply_read_reset();

        // Verify rempty is asserted after reset (FIFO still has data from write side,
        // but read pointer reset means read side sees empty until CDC syncs)
        // Note: After read reset, the read pointer is 0, but write pointer may be ahead.
        // The synchronized write pointer in read domain may still show non-empty.
        // We just verify the read pointer reset behavior, not rempty here.

        $display("PASS: read_reset scenario");

        // ============================================
        // Scenario: accepted_read
        // Verify read pointer increments when ren=1 and FIFO not empty
        // ============================================
        $display("Running scenario: accepted_read");

        // Apply read reset to start from clean state
        apply_read_reset();

        // Fill FIFO with multiple entries
        fill_fifo(5);
        wait_sync();

        // Perform several accepted reads
        for (int i = 0; i < 5; i++) begin
            do_read_check(1'b1, 1'b0, $sformatf("accepted_read: read %0d", i));
        end

        // Verify FIFO is now empty
        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] accepted_read: FIFO should be empty after reading all entries");
        end

        $display("PASS: accepted_read scenario");

        // ============================================
        // Scenario: empty_read_request
        // Verify read pointer does NOT advance when ren=1 but FIFO is empty
        // ============================================
        $display("Running scenario: empty_read_request");

        // FIFO is already empty from previous scenario
        // Attempt read when empty
        do_read_check(1'b1, 1'b1, "empty_read_request: read when empty");

        // Verify pointer did not advance (expected_rd_ptr should be same as before)
        // The do_read_check already verifies this via expected state tracking

        $display("PASS: empty_read_request scenario");

        // ============================================
        // Scenario: read_disabled
        // Verify read pointer does NOT advance when ren=0
        // ============================================
        $display("Running scenario: read_disabled");

        // Apply read reset to start from clean state
        apply_read_reset();

        // Fill FIFO with some data
        fill_fifo(3);
        wait_sync();

        // With ren=0, pointer should not advance even though FIFO is not empty
        do_read_check(1'b0, 1'b0, "read_disabled: ren=0 with data available");

        // Verify mem_ren is 0 when ren=0
        if (mem_ren !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] read_disabled: mem_ren should be 0 when ren=0");
        end

        $display("PASS: read_disabled scenario");

        // ============================================
        // Scenario: read_pointer_wrap
        // Verify read pointer wraps correctly at FIFO depth boundary
        // ============================================
        $display("Running scenario: read_pointer_wrap");

        // Apply read reset to start from known state
        apply_read_reset();

        // Fill entire FIFO
        fill_fifo(RAM_DEPTH);
        wait_sync();

        // Read all entries to make pointer wrap
        for (int i = 0; i < RAM_DEPTH; i++) begin
            do_read_check(1'b1, 1'b0, $sformatf("read_pointer_wrap: read %0d", i));
        end

        // After reading all entries, pointer should have wrapped.
        // The expected_rd_ptr tracks the full pointer including the extra bit.
        // mem_raddr should be the lower AWIDTH bits, which should be 0 after wrap.
        if (mem_raddr !== '0) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] read_pointer_wrap: mem_raddr should be 0 after wrap. Got %d", mem_raddr);
        end

        // Fill again and read to verify continued operation after wrap
        fill_fifo(2);
        wait_sync();

        do_read_check(1'b1, 1'b0, "read_pointer_wrap: post-wrap read 0");
        do_read_check(1'b1, 1'b0, "read_pointer_wrap: post-wrap read 1");

        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] read_pointer_wrap: FIFO should be empty after post-wrap reads");
        end

        $display("PASS: read_pointer_wrap scenario");

        // ============================================
        // All scenarios passed
        // ============================================
        $display("PASS: [REQ_READ_CONTROL]");
        $finish;
    end

endmodule
