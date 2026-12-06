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

    // Expected read pointer tracking
    logic [AWIDTH:0] expected_rd_ptr;
    logic [AWIDTH:0] expected_mem_raddr;
    logic expected_mem_ren;

    // Task to apply read reset
    task automatic apply_read_reset();
        @(negedge rclk);
        rrst_n = 1'b0;
        @(negedge rclk);
        rrst_n = 1'b1;
        @(negedge rclk);
    endtask

    // Task to perform a write operation (to fill FIFO)
    task automatic do_write();
        @(negedge wclk);
        wen = 1'b1;
        @(negedge wclk);
        wen = 1'b0;
    endtask

    // Task to perform a read operation
    task automatic do_read();
        @(negedge rclk);
        ren = 1'b1;
        @(negedge rclk);
        ren = 1'b0;
    endtask

    // Task to check read pointer and memory interface
    task automatic check_read_state(
        input string scenario,
        input logic [AWIDTH:0] exp_rd_ptr,
        input logic [AWIDTH:0] exp_mem_raddr,
        input logic exp_mem_ren
    );
        @(negedge rclk);
        // Allow time for outputs to settle
        #1;
        if (mem_raddr !== exp_mem_raddr) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] %s: mem_raddr mismatch. Expected %0d, got %0d",
                   scenario, exp_mem_raddr, mem_raddr);
        end
        if (mem_ren !== exp_mem_ren) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] %s: mem_ren mismatch. Expected %b, got %b",
                   scenario, exp_mem_ren, mem_ren);
        end
        // We cannot directly observe rd_ptr, but we can infer it from mem_raddr
        // when EARLY_READ=0. The spec says: "When early read is disabled, the memory
        // read address must be driven by the current read pointer"
        // So mem_raddr reflects the current read pointer.
        if (mem_raddr !== exp_rd_ptr) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] %s: read pointer mismatch (via mem_raddr). Expected %0d, got %0d",
                   scenario, exp_rd_ptr, mem_raddr);
        end
    endtask

    // Task to check empty status
    task automatic check_empty(
        input string scenario,
        input logic exp_empty
    );
        @(negedge rclk);
        #1;
        if (rempty !== exp_empty) begin
            $fatal(1, "FAIL: [REQ_READ_CONTROL] %s: rempty mismatch. Expected %b, got %b",
                   scenario, exp_empty, rempty);
        end
    endtask

    // Initialize
    initial begin
        wclk = 1'b0;
        rclk = 1'b0;
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        wen = 1'b0;
        ren = 1'b0;
        expected_rd_ptr = '0;
        expected_mem_raddr = '0;
        expected_mem_ren = 1'b0;

        // Apply initial resets
        @(negedge wclk);
        wrst_n = 1'b0;
        @(negedge wclk);
        wrst_n = 1'b1;

        @(negedge rclk);
        rrst_n = 1'b0;
        @(negedge rclk);
        rrst_n = 1'b1;

        // Wait a few cycles for synchronization
        repeat(5) @(negedge rclk);

        // ============================================
        // Scenario: read_reset
        // Description: When the read reset is asserted (active low), the read pointer
        // must be cleared to zero.
        // ============================================
        begin
            // First, advance the read pointer by writing and reading some data
            // Write 3 items
            repeat(3) do_write();
            // Read 2 items to advance read pointer to 2
            repeat(2) do_read();
            expected_rd_ptr = 3'd2;
            check_read_state("read_reset: before reset", expected_rd_ptr, expected_rd_ptr, 1'b0);

            // Now apply read reset
            apply_read_reset();
            expected_rd_ptr = '0;
            expected_mem_raddr = '0;
            expected_mem_ren = 1'b0;
            check_read_state("read_reset: after reset", expected_rd_ptr, expected_mem_raddr, expected_mem_ren);
            check_empty("read_reset: empty after reset", 1'b1);
        end

        // ============================================
        // Scenario: accepted_read
        // Description: When read enable is asserted and the FIFO is not empty,
        // the next read pointer must be the current read pointer incremented by one.
        // This advances the read position for the next read operation.
        // ============================================
        begin
            // Ensure FIFO has data: write 4 items
            repeat(4) do_write();
            expected_rd_ptr = '0;
            check_read_state("accepted_read: initial", expected_rd_ptr, expected_rd_ptr, 1'b0);
            check_empty("accepted_read: not empty", 1'b0);

            // Perform a read
            do_read();
            expected_rd_ptr = 3'd1;
            check_read_state("accepted_read: after first read", expected_rd_ptr, expected_rd_ptr, 1'b0);

            // Perform another read
            do_read();
            expected_rd_ptr = 3'd2;
            check_read_state("accepted_read: after second read", expected_rd_ptr, expected_rd_ptr, 1'b0);

            // Perform third read
            do_read();
            expected_rd_ptr = 3'd3;
            check_read_state("accepted_read: after third read", expected_rd_ptr, expected_rd_ptr, 1'b0);

            // Perform fourth read (should become empty)
            do_read();
            expected_rd_ptr = 3'd4;
            check_read_state("accepted_read: after fourth read", expected_rd_ptr, expected_rd_ptr, 1'b0);
            check_empty("accepted_read: empty after last read", 1'b1);
        end

        // ============================================
        // Scenario: empty_read_request
        // Description: The next read pointer defaults to the current read pointer
        // when read enable is not asserted or when the FIFO is empty.
        // This prevents unintended read pointer advancement.
        // ============================================
        begin
            // FIFO is currently empty (all items read in previous scenario)
            expected_rd_ptr = 3'd4;
            check_empty("empty_read_request: initially empty", 1'b1);

            // Attempt a read while empty
            @(negedge rclk);
            ren = 1'b1;
            @(negedge rclk);
            ren = 1'b0;
            // Read pointer should NOT advance
            check_read_state("empty_read_request: read while empty", expected_rd_ptr, expected_rd_ptr, 1'b0);
            check_empty("empty_read_request: still empty", 1'b1);

            // Write one item, then read it
            do_write();
            check_empty("empty_read_request: after write, not empty", 1'b0);
            do_read();
            expected_rd_ptr = 3'd5;
            check_read_state("empty_read_request: after valid read", expected_rd_ptr, expected_rd_ptr, 1'b0);
            check_empty("empty_read_request: empty again", 1'b1);

            // Attempt another read while empty
            @(negedge rclk);
            ren = 1'b1;
            @(negedge rclk);
            ren = 1'b0;
            check_read_state("empty_read_request: second empty read", expected_rd_ptr, expected_rd_ptr, 1'b0);
        end

        // ============================================
        // Scenario: read_disabled
        // Description: When early read is disabled, the memory read address must be
        // driven by the current read pointer, providing the address for the current
        // read operation. When early read is disabled, the memory read enable must
        // be driven directly by the read enable signal, controlling when reads occur.
        // ============================================
        begin
            // Write 2 items
            repeat(2) do_write();
            expected_rd_ptr = 3'd5;
            check_empty("read_disabled: not empty", 1'b0);

            // Check that mem_ren follows ren directly
            @(negedge rclk);
            ren = 1'b1;
            #1;
            if (mem_ren !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_READ_CONTROL] read_disabled: mem_ren should be 1 when ren=1");
            end
            // mem_raddr should be current read pointer (not next)
            if (mem_raddr !== expected_rd_ptr) begin
                $fatal(1, "FAIL: [REQ_READ_CONTROL] read_disabled: mem_raddr should be current rd_ptr when ren=1");
            end

            @(negedge rclk);
            ren = 1'b0;
            expected_rd_ptr = 3'd6; // read completed, pointer advances
            #1;
            if (mem_ren !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_READ_CONTROL] read_disabled: mem_ren should be 0 when ren=0");
            end
            if (mem_raddr !== expected_rd_ptr) begin
                $fatal(1, "FAIL: [REQ_READ_CONTROL] read_disabled: mem_raddr should reflect updated rd_ptr after read");
            end

            // Second read
            @(negedge rclk);
            ren = 1'b1;
            #1;
            if (mem_ren !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_READ_CONTROL] read_disabled: mem_ren should be 1 on second read");
            end
            if (mem_raddr !== expected_rd_ptr) begin
                $fatal(1, "FAIL: [REQ_READ_CONTROL] read_disabled: mem_raddr should be current rd_ptr on second read");
            end

            @(negedge rclk);
            ren = 1'b0;
            expected_rd_ptr = 3'd7;
            #1;
            if (mem_ren !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_READ_CONTROL] read_disabled: mem_ren should be 0 after second read");
            end
        end

        // ============================================
        // Scenario: read_pointer_wrap
        // Description: Verify that the read pointer wraps correctly when it reaches
        // the maximum value (RAM_DEPTH-1) and increments.
        // ============================================
        begin
            // Current expected_rd_ptr is 7 (RAM_DEPTH-1 for AWIDTH=3, depth=8)
            // Write 8 items to fill the FIFO
            repeat(8) do_write();
            check_empty("read_pointer_wrap: not empty after writes", 1'b0);

            // Read 1 item: pointer should wrap from 7 to 0 (since depth=8, pointer is AWIDTH:0 = 4 bits, range 0-15)
            // Actually, with AWIDTH=3, RAM_DEPTH=8, the pointer is 4 bits wide.
            // The pointer increments and wraps at the full counter width (16), not at RAM_DEPTH.
            // But the FIFO logic handles wrap-around for full/empty detection.
            // Let's verify the pointer simply increments.
            do_read();
            expected_rd_ptr = 4'd8; // 7 + 1 = 8
            check_read_state("read_pointer_wrap: after read from 7", expected_rd_ptr, expected_rd_ptr, 1'b0);

            // Continue reading until we wrap around the 4-bit counter
            // Read 7 more times to reach 15
            repeat(7) begin
                do_read();
                expected_rd_ptr = expected_rd_ptr + 1'b1;
                check_read_state("read_pointer_wrap: incrementing", expected_rd_ptr, expected_rd_ptr, 1'b0);
            end
            // expected_rd_ptr should be 15 now
            if (expected_rd_ptr !== 4'd15) begin
                $fatal(1, "FAIL: [REQ_READ_CONTROL] read_pointer_wrap: expected 15, got %0d", expected_rd_ptr);
            end

            // Write 1 item so we can read
            do_write();
            // Read one more: pointer should wrap from 15 to 0
            do_read();
            expected_rd_ptr = 4'd0;
            check_read_state("read_pointer_wrap: wrap to 0", expected_rd_ptr, expected_rd_ptr, 1'b0);
        end

        // All scenarios passed
        $display("PASS: [REQ_READ_CONTROL]");
        $finish;
    end

endmodule
