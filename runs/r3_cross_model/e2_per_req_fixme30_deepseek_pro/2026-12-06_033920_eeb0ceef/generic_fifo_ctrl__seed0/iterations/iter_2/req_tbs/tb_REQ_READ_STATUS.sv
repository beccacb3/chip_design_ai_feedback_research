module tb_REQ_READ_STATUS;

    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;

    // DUT signals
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

    // Testbench control
    logic              tb_wclk_en;
    logic              tb_rclk_en;
    integer            write_count;
    integer            read_count;
    integer            expected_level;
    integer            i;

    // Clock generation
    initial begin
        wclk = 1'b0;
        tb_wclk_en = 1'b1;
        forever #5 wclk = (tb_wclk_en) ? ~wclk : 1'b0;
    end

    initial begin
        rclk = 1'b0;
        tb_rclk_en = 1'b1;
        forever #7 rclk = (tb_rclk_en) ? ~rclk : 1'b0;
    end

    // DUT instantiation
    generic_fifo_ctrl #(
        .AWIDTH             (AWIDTH),
        .RAM_DEPTH          (RAM_DEPTH),
        .EARLY_READ         (EARLY_READ),
        .CLOCK_CROSSING     (CLOCK_CROSSING),
        .ALMOST_EMPTY_THRESH(ALMOST_EMPTY_THRESH),
        .ALMOST_FULL_THRESH (ALMOST_FULL_THRESH)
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

    // Helper task: wait for N write clock cycles
    task automatic wait_wclk(int n);
        repeat (n) @(posedge wclk);
    endtask

    // Helper task: wait for N read clock cycles
    task automatic wait_rclk(int n);
        repeat (n) @(posedge rclk);
    endtask

    // Helper task: perform a write operation
    task automatic do_write();
        @(posedge wclk);
        wen <= 1'b1;
        @(posedge wclk);
        wen <= 1'b0;
        write_count <= write_count + 1;
    endtask

    // Helper task: perform a read operation
    task automatic do_read();
        @(posedge rclk);
        ren <= 1'b1;
        @(posedge rclk);
        ren <= 1'b0;
        read_count <= read_count + 1;
    endtask

    // Helper task: reset both domains
    task automatic reset_all();
        wrst_n <= 1'b0;
        rrst_n <= 1'b0;
        wen    <= 1'b0;
        ren    <= 1'b0;
        write_count <= 0;
        read_count  <= 0;
        expected_level <= 0;
        // Hold reset for a few cycles in each domain
        wait_wclk(5);
        wait_rclk(5);
        wrst_n <= 1'b1;
        rrst_n <= 1'b1;
        // Wait for reset deassertion to propagate
        wait_wclk(5);
        wait_rclk(5);
    endtask

    // Helper task: fill FIFO to a specific level
    task automatic fill_fifo(int level);
        int remaining;
        remaining = level - (write_count - read_count);
        for (i = 0; i < remaining; i++) begin
            do_write();
        end
        // Wait for CDC synchronization
        wait_rclk(10);
    endtask

    // Helper task: drain FIFO by a specific number of reads
    task automatic drain_fifo(int count);
        for (i = 0; i < count; i++) begin
            do_read();
        end
        // Wait for CDC synchronization
        wait_rclk(10);
    endtask

    // Check empty condition
    task automatic check_empty(logic expected);
        @(posedge rclk);
        #1; // Small delay to allow outputs to settle
        if (rempty !== expected) begin
            $fatal(1, "FAIL: [REQ_READ_STATUS] rempty mismatch. Expected %b, got %b at time %t",
                   expected, rempty, $time);
        end
    endtask

    // Check almost empty condition
    task automatic check_almost_empty(logic expected);
        @(posedge rclk);
        #1;
        if (ralmost_empty !== expected) begin
            $fatal(1, "FAIL: [REQ_READ_STATUS] ralmost_empty mismatch. Expected %b, got %b at time %t",
                   expected, ralmost_empty, $time);
        end
    endtask

    // Main test sequence
    initial begin
        $display("Starting REQ_READ_STATUS tests...");

        // Initialize
        reset_all();

        // =============================================
        // Scenario 1: fifo_empty
        // Description: After reset, FIFO should be empty.
        // rempty = 1, ralmost_empty = 1 (level 0 <= ALMOST_EMPTY_THRESH)
        // =============================================
        $display("Test 1: fifo_empty after reset");
        check_empty(1'b1);
        check_almost_empty(1'b1);

        // =============================================
        // Scenario 2: fifo_not_empty
        // Description: Write one entry, FIFO should not be empty.
        // rempty = 0, ralmost_empty = 1 (level 1 <= ALMOST_EMPTY_THRESH)
        // =============================================
        $display("Test 2: fifo_not_empty (1 entry)");
        fill_fifo(1);
        check_empty(1'b0);
        check_almost_empty(1'b1);

        // =============================================
        // Scenario 3: almost_empty_boundary
        // Description: Test at the almost empty threshold.
        // ALMOST_EMPTY_THRESH = 1.
        // Level = 1: ralmost_empty = 1 (1 <= 1)
        // Level = 2: ralmost_empty = 0 (2 > 1)
        // =============================================
        $display("Test 3: almost_empty_boundary");

        // Drain to level 1 (already at level 1 from previous test)
        // Check level 1: ralmost_empty should be 1
        check_almost_empty(1'b1);

        // Add one more entry to reach level 2
        fill_fifo(2);
        // Level 2: ralmost_empty should be 0
        check_almost_empty(1'b0);

        // Drain back to level 1
        drain_fifo(1);
        // Level 1: ralmost_empty should be 1 again
        check_almost_empty(1'b1);

        // Drain to level 0
        drain_fifo(1);
        // Level 0: ralmost_empty should be 1
        check_almost_empty(1'b1);
        check_empty(1'b1);

        // =============================================
        // Scenario 4: above_almost_empty
        // Description: Fill FIFO to several levels above threshold.
        // ralmost_empty should be 0 for all levels > ALMOST_EMPTY_THRESH.
        // =============================================
        $display("Test 4: above_almost_empty");

        // Fill to level 3
        fill_fifo(3);
        check_almost_empty(1'b0);
        check_empty(1'b0);

        // Fill to level 5
        fill_fifo(5);
        check_almost_empty(1'b0);
        check_empty(1'b0);

        // Fill to full (RAM_DEPTH = 8)
        fill_fifo(8);
        check_almost_empty(1'b0);
        check_empty(1'b0);

        // Drain completely and verify empty state
        drain_fifo(8);
        check_empty(1'b1);
        check_almost_empty(1'b1);

        // =============================================
        // Additional corner: Write and read interleaved
        // =============================================
        $display("Test 5: Interleaved write/read");

        // Write 2, read 1 -> level 1
        fill_fifo(2);
        drain_fifo(1);
        check_empty(1'b0);
        check_almost_empty(1'b1);

        // Write 1, read 1 -> level 1
        fill_fifo(2);
        drain_fifo(1);
        check_empty(1'b0);
        check_almost_empty(1'b1);

        // Read 1 -> level 0
        drain_fifo(1);
        check_empty(1'b1);
        check_almost_empty(1'b1);

        // =============================================
        // All tests passed
        // =============================================
        $display("PASS: [REQ_READ_STATUS]");
        $finish;
    end

endmodule
