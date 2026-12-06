module tb_REQ_WRITE_STATUS;

    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;

    // Derived threshold: almost_full asserts when level >= RAM_DEPTH - ALMOST_FULL_THRESH
    localparam AF_ASSERT_LEVEL = RAM_DEPTH - ALMOST_FULL_THRESH;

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

    // Testbench state
    integer wck_level;
    integer rck_level;
    integer write_count;
    integer read_count;
    integer i;

    // Clock generation
    always #5 wclk = ~wclk;
    always #7 rclk = ~rclk;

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

    // Task to perform a write operation and verify it was accepted
    task automatic do_write();
        integer attempts;
        attempts = 0;
        // Wait until FIFO is not full in write domain, with timeout
        while (wfull === 1'b1 && attempts < 100) begin
            @(negedge wclk);
            attempts++;
        end
        if (wfull === 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] do_write: FIFO stuck full, cannot write");
        end
        @(negedge wclk);
        wen = 1'b1;
        @(negedge wclk);
        wen = 1'b0;
        // Verify write was accepted
        if (mem_wen !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] do_write: mem_wen not asserted, write not accepted");
        end
        write_count++;
    endtask

    // Task to perform a read operation and verify it was accepted
    task automatic do_read();
        integer attempts;
        attempts = 0;
        // Wait until FIFO is not empty in read domain, with timeout
        while (rempty === 1'b1 && attempts < 100) begin
            @(negedge rclk);
            attempts++;
        end
        if (rempty === 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] do_read: FIFO stuck empty, cannot read");
        end
        @(negedge rclk);
        ren = 1'b1;
        @(negedge rclk);
        ren = 1'b0;
        // Verify read was accepted
        if (mem_ren !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] do_read: mem_ren not asserted, read not accepted");
        end
        read_count++;
    endtask

    // Task to reset both domains
    task automatic reset_all();
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        wen = 1'b0;
        ren = 1'b0;
        write_count = 0;
        read_count = 0;
        wck_level = 0;
        rck_level = 0;
        repeat(5) @(negedge wclk);
        repeat(5) @(negedge rclk);
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        repeat(5) @(negedge wclk);
        repeat(5) @(negedge rclk);
    endtask

    // Task to wait for write domain to settle
    task automatic wait_wclk_cycles(int n);
        repeat(n) @(negedge wclk);
    endtask

    // Task to wait for read domain to settle
    task automatic wait_rclk_cycles(int n);
        repeat(n) @(negedge rclk);
    endtask

    // Task to wait for CDC synchronization to complete
    // After a read, the write domain needs time to see the updated read pointer
    task automatic wait_cdc_settle();
        // Wait enough cycles for 2-stage synchronizer + combinational logic
        wait_wclk_cycles(10);
        wait_rclk_cycles(10);
        wait_wclk_cycles(10);
    endtask

    // Task to check wfull and walmost_full
    task automatic check_write_status(
        string scenario,
        int expected_level,
        logic expected_full,
        logic expected_almost_full
    );
        // Wait for synchronization to propagate
        wait_cdc_settle();

        if (wfull !== expected_full) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] %s: wfull = %b, expected %b (level=%0d)",
                   scenario, wfull, expected_full, expected_level);
        end
        if (walmost_full !== expected_almost_full) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] %s: walmost_full = %b, expected %b (level=%0d)",
                   scenario, walmost_full, expected_almost_full, expected_level);
        end
    endtask

    // Main test sequence
    initial begin
        wclk = 1'b0;
        rclk = 1'b0;
        wrst_n = 1'b0;
        rrst_n = 1'b0;
        wen = 1'b0;
        ren = 1'b0;
        write_count = 0;
        read_count = 0;
        wck_level = 0;
        rck_level = 0;

        // Apply reset
        reset_all();

        // ============================================
        // Test 1: fifo_not_full (below full, but almost_full may be asserted)
        // ============================================
        // Write RAM_DEPTH-1 entries, should not be full.
        // At level=7, almost_full IS asserted because 7 >= AF_ASSERT_LEVEL (2).
        for (i = 0; i < RAM_DEPTH - 1; i++) begin
            do_write();
            wck_level++;
            rck_level++;
        end
        check_write_status("fifo_not_full", wck_level, 1'b0, 1'b1);

        // ============================================
        // Test 2: almost_full_boundary
        // ============================================
        // ALMOST_FULL_THRESH = RAM_DEPTH-2 = 6
        // almost_full asserts when level >= RAM_DEPTH - ALMOST_FULL_THRESH = 2
        // Reset and test boundary
        reset_all();

        // Write 1 entry: level=1, almost_full should be 0 (1 < 2)
        do_write();
        wck_level = 1;
        rck_level = 1;
        check_write_status("below_almost_full_1", wck_level, 1'b0, 1'b0);

        // Write 2nd entry: level=2, almost_full should assert (2 >= 2)
        do_write();
        wck_level = 2;
        rck_level = 2;
        check_write_status("almost_full_boundary_2", wck_level, 1'b0, 1'b1);

        // Write 3rd entry: level=3, almost_full should remain asserted
        do_write();
        wck_level = 3;
        rck_level = 3;
        check_write_status("almost_full_boundary_3", wck_level, 1'b0, 1'b1);

        // ============================================
        // Test 3: fifo_full
        // ============================================
        // Fill FIFO completely
        for (i = wck_level; i < RAM_DEPTH; i++) begin
            do_write();
            wck_level++;
            rck_level++;
        end
        check_write_status("fifo_full", wck_level, 1'b1, 1'b1);

        // ============================================
        // Test 4: below_almost_full (after reads)
        // ============================================
        // Read one entry, level drops to RAM_DEPTH-1 (7), almost_full still asserted (7 >= 2)
        do_read();
        wck_level--;
        rck_level--;
        check_write_status("below_almost_full_after_read_1", wck_level, 1'b0, 1'b1);

        // Read another entry, level drops to RAM_DEPTH-2 (6), almost_full still asserted (6 >= 2)
        do_read();
        wck_level--;
        rck_level--;
        check_write_status("below_almost_full_after_read_2", wck_level, 1'b0, 1'b1);

        // Read until level = 1 (below almost_full threshold: 1 < 2)
        for (i = wck_level; i > 1; i--) begin
            do_read();
            wck_level--;
            rck_level--;
        end
        check_write_status("below_almost_full_final", wck_level, 1'b0, 1'b0);

        // ============================================
        // Test 5: fifo_full with writes and reads interleaved
        // ============================================
        reset_all();

        // Fill to almost full (level=2)
        for (i = 0; i < AF_ASSERT_LEVEL; i++) begin
            do_write();
            wck_level++;
            rck_level++;
        end
        check_write_status("interleaved_almost_full", wck_level, 1'b0, 1'b1);

        // Fill to full
        for (i = wck_level; i < RAM_DEPTH; i++) begin
            do_write();
            wck_level++;
            rck_level++;
        end
        check_write_status("interleaved_full", wck_level, 1'b1, 1'b1);

        // Read one, then wait for CDC sync, then write one (should stay full)
        do_read();
        wck_level--;
        rck_level--;
        // Wait for write domain to see the read pointer update
        wait_cdc_settle();
        do_write();
        wck_level++;
        rck_level++;
        check_write_status("interleaved_still_full", wck_level, 1'b1, 1'b1);

        // Read two, wait for CDC sync, write one (should drop below full, but almost_full remains)
        do_read();
        wck_level--;
        rck_level--;
        do_read();
        wck_level--;
        rck_level--;
        // Wait for write domain to see both read pointer updates
        wait_cdc_settle();
        do_write();
        wck_level++;
        rck_level++;
        check_write_status("interleaved_not_full", wck_level, 1'b0, 1'b1);

        $display("PASS: [REQ_WRITE_STATUS]");
        $finish;
    end

endmodule
