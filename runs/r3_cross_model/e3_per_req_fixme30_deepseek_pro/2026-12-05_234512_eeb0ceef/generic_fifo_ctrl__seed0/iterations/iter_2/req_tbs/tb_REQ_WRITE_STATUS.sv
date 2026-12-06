module tb_REQ_WRITE_STATUS;

    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;

    // Testbench signals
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
    int unsigned write_count;
    int unsigned read_count;

    // Task to reset both clock domains
    task automatic reset_all();
        wclk = 0;
        rclk = 0;
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        write_count = 0;
        read_count = 0;
        repeat(5) @(posedge wclk);
        repeat(5) @(posedge rclk);
        wrst_n = 1;
        rrst_n = 1;
        repeat(5) @(posedge wclk);
        repeat(5) @(posedge rclk);
    endtask

    // Task to perform a write operation
    task automatic do_write();
        @(posedge wclk);
        wen = 1;
        @(posedge wclk);
        wen = 0;
        write_count++;
    endtask

    // Task to perform a read operation
    task automatic do_read();
        @(posedge rclk);
        ren = 1;
        @(posedge rclk);
        ren = 0;
        read_count++;
    endtask

    // Task to wait for CDC synchronization (write domain sees updated read ptr)
    task automatic wait_sync();
        repeat(10) @(posedge wclk);
        repeat(10) @(posedge rclk);
    endtask

    // Compute expected write-domain level based on synchronized pointers
    function automatic int unsigned expected_wck_level();
        int unsigned level;
        level = write_count - read_count;
        if (level > RAM_DEPTH)
            level = RAM_DEPTH;
        return level;
    endfunction

    // Task to check wfull and walmost_full against expected level
    task automatic check_write_status();
        int unsigned exp_level;
        logic expected_full;
        logic expected_almost_full;

        // Wait for CDC synchronization to propagate
        wait_sync();

        exp_level = expected_wck_level();

        expected_full = (exp_level == RAM_DEPTH) ? 1'b1 : 1'b0;
        expected_almost_full = (exp_level >= (RAM_DEPTH - ALMOST_FULL_THRESH)) ? 1'b1 : 1'b0;

        if (wfull !== expected_full) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] wfull mismatch: expected %b, got %b (exp_level=%0d, writes=%0d, reads=%0d)",
                   expected_full, wfull, exp_level, write_count, read_count);
        end

        if (walmost_full !== expected_almost_full) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] walmost_full mismatch: expected %b, got %b (exp_level=%0d, writes=%0d, reads=%0d)",
                   expected_almost_full, walmost_full, exp_level, write_count, read_count);
        end
    endtask

    // Main test sequence
    initial begin
        $display("Starting REQ_WRITE_STATUS tests...");

        // Initialize
        reset_all();

        // Check initial state after reset (FIFO empty)
        check_write_status();

        // ============================================
        // Scenario: fifo_not_full
        // Fill FIFO partially and verify wfull=0
        // ============================================
        $display("Test: fifo_not_full");
        for (int i = 0; i < RAM_DEPTH - 1; i++) begin
            do_write();
            check_write_status();
        end

        // ============================================
        // Scenario: fifo_full
        // Fill FIFO completely and verify wfull=1
        // ============================================
        $display("Test: fifo_full");
        do_write(); // This should make FIFO full
        check_write_status();

        // Verify that wfull prevents further writes (mem_wen should be 0)
        @(posedge wclk);
        wen = 1;
        @(posedge wclk);
        wen = 0;
        wait_sync();
        if (mem_wen !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] mem_wen should be 0 when FIFO is full");
        end

        // ============================================
        // Scenario: almost_full_boundary
        // Drain FIFO completely, then fill to exact
        // almost_full boundary and verify walmost_full=1
        // ============================================
        $display("Test: almost_full_boundary");

        // Drain the FIFO completely
        while (read_count < write_count) begin
            do_read();
        end
        wait_sync();
        check_write_status();

        // Verify FIFO is empty
        if (expected_wck_level() != 0) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] FIFO should be empty before almost_full boundary test, level=%0d",
                   expected_wck_level());
        end

        // Fill until level == RAM_DEPTH - ALMOST_FULL_THRESH
        // ALMOST_FULL_THRESH = RAM_DEPTH - 2, so boundary = 2
        while (expected_wck_level() < (RAM_DEPTH - ALMOST_FULL_THRESH)) begin
            do_write();
            wait_sync();
            check_write_status();
        end

        // At this point, level should be exactly RAM_DEPTH - ALMOST_FULL_THRESH
        if (expected_wck_level() != (RAM_DEPTH - ALMOST_FULL_THRESH)) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] Unexpected level at almost_full boundary: %0d",
                   expected_wck_level());
        end

        // walmost_full should be asserted at the boundary
        if (walmost_full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] walmost_full should be 1 at almost_full boundary, got %b",
                   walmost_full);
        end

        // ============================================
        // Scenario: below_almost_full
        // Read one entry to drop below almost_full threshold
        // and verify walmost_full deasserts
        // ============================================
        $display("Test: below_almost_full");

        do_read();
        wait_sync();
        check_write_status();

        // Verify level is below threshold
        if (expected_wck_level() >= (RAM_DEPTH - ALMOST_FULL_THRESH)) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] Level should be below almost_full threshold after read, level=%0d",
                   expected_wck_level());
        end

        // walmost_full should be deasserted
        if (walmost_full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] walmost_full should be 0 below almost_full threshold, got %b",
                   walmost_full);
        end

        // ============================================
        // Additional verification: refill to full
        // ============================================
        $display("Test: refill to full");
        while (expected_wck_level() < RAM_DEPTH) begin
            do_write();
            wait_sync();
            check_write_status();
        end

        // Final check at full
        if (expected_wck_level() != RAM_DEPTH) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] FIFO should be full, level=%0d",
                   expected_wck_level());
        end
        check_write_status();

        $display("PASS: [REQ_WRITE_STATUS]");
        $finish;
    end

endmodule
