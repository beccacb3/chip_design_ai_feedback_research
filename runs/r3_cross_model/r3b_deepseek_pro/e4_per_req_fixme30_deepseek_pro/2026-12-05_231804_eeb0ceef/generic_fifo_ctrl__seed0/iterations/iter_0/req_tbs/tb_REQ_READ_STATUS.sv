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

    // Clock generation
    localparam WCLK_PERIOD = 10;
    localparam RCLK_PERIOD = 12;

    initial wclk = 0;
    always #(WCLK_PERIOD/2) wclk = ~wclk;

    initial rclk = 0;
    always #(RCLK_PERIOD/2) rclk = ~rclk;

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

    // Test control
    integer test_phase;
    integer i;
    integer write_count;
    integer read_count;
    integer expected_level;

    // Helper tasks
    task automatic reset_all();
        wrst_n = 0;
        rrst_n = 0;
        wen = 0;
        ren = 0;
        @(posedge wclk);
        @(posedge rclk);
        wrst_n = 1;
        rrst_n = 1;
        @(posedge wclk);
        @(posedge rclk);
        write_count = 0;
        read_count = 0;
        expected_level = 0;
    endtask

    task automatic write_one();
        @(posedge wclk);
        wen = 1;
        @(posedge wclk);
        wen = 0;
        write_count++;
    endtask

    task automatic read_one();
        @(posedge rclk);
        ren = 1;
        @(posedge rclk);
        ren = 0;
        read_count++;
    endtask

    task automatic write_n(int n);
        for (int j = 0; j < n; j++) begin
            write_one();
        end
    endtask

    task automatic read_n(int n);
        for (int j = 0; j < n; j++) begin
            read_one();
        end
    endtask

    task automatic wait_sync();
        // Allow CDC synchronization to propagate
        repeat(10) @(posedge rclk);
    endtask

    task automatic check_rempty(logic expected, string scenario);
        if (rempty !== expected) begin
            $fatal(1, "FAIL: [REQ_READ_STATUS] %s: rempty expected %b, got %b", scenario, expected, rempty);
        end
    endtask

    task automatic check_ralmost_empty(logic expected, string scenario);
        if (ralmost_empty !== expected) begin
            $fatal(1, "FAIL: [REQ_READ_STATUS] %s: ralmost_empty expected %b, got %b", scenario, expected, ralmost_empty);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        wen = 0;
        ren = 0;
        write_count = 0;
        read_count = 0;
        expected_level = 0;

        // Apply reset
        reset_all();

        // ============================================
        // Scenario: fifo_empty
        // After reset, FIFO should be empty
        // ============================================
        wait_sync();
        check_rempty(1'b1, "fifo_empty after reset");
        check_ralmost_empty(1'b1, "fifo_empty after reset (almost empty)");

        // ============================================
        // Scenario: fifo_not_empty
        // Write one item, then check not empty
        // ============================================
        write_one();
        wait_sync();
        check_rempty(1'b0, "fifo_not_empty after 1 write");
        // With 1 item, level=1, threshold=1, so almost_empty should be asserted
        check_ralmost_empty(1'b1, "fifo_not_empty almost empty with 1 item");

        // ============================================
        // Scenario: almost_empty_boundary
        // Fill to exactly ALMOST_EMPTY_THRESH (1) and check
        // Already at 1 item, check boundary
        // ============================================
        check_ralmost_empty(1'b1, "almost_empty_boundary at threshold=1");

        // Write one more to go above threshold
        write_one();
        wait_sync();
        // Now level = 2, threshold = 1, almost_empty should be deasserted
        check_ralmost_empty(1'b0, "above_almost_empty with 2 items");
        check_rempty(1'b0, "above_almost_empty not empty with 2 items");

        // ============================================
        // Scenario: above_almost_empty
        // Fill more and verify almost_empty stays deasserted
        // ============================================
        write_n(2); // total 4 items
        wait_sync();
        check_ralmost_empty(1'b0, "above_almost_empty with 4 items");
        check_rempty(1'b0, "above_almost_empty not empty with 4 items");

        // ============================================
        // Read down to boundary again
        // ============================================
        read_n(3); // 4 -> 1 item
        wait_sync();
        check_rempty(1'b0, "after reading down to 1 item");
        check_ralmost_empty(1'b1, "almost_empty_boundary after reading to 1 item");

        // ============================================
        // Read last item -> empty
        // ============================================
        read_one(); // 1 -> 0
        wait_sync();
        check_rempty(1'b1, "fifo_empty after reading all items");
        check_ralmost_empty(1'b1, "fifo_empty almost empty when empty");

        // ============================================
        // Fill completely and read down verifying transitions
        // ============================================
        write_n(RAM_DEPTH); // fill to 8
        wait_sync();
        check_rempty(1'b0, "full fifo not empty");
        check_ralmost_empty(1'b0, "full fifo not almost empty");

        // Read until almost empty threshold
        read_n(RAM_DEPTH - ALMOST_EMPTY_THRESH - 1); // 8 -> 2
        wait_sync();
        check_rempty(1'b0, "2 items not empty");
        check_ralmost_empty(1'b0, "2 items above threshold");

        // Read one more to hit threshold
        read_one(); // 2 -> 1
        wait_sync();
        check_rempty(1'b0, "1 item not empty");
        check_ralmost_empty(1'b1, "1 item at threshold");

        // Read last item
        read_one(); // 1 -> 0
        wait_sync();
        check_rempty(1'b1, "empty after final read");
        check_ralmost_empty(1'b1, "almost empty when empty");

        // ============================================
        // Test with EARLY_READ disabled (default)
        // Verify mem_ren behavior aligns with rempty
        // ============================================
        reset_all();
        wait_sync();

        // Empty: mem_ren should be 0
        if (mem_ren !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_STATUS] mem_ren should be 0 when empty");
        end

        // Write one, read one
        write_one();
        wait_sync();
        @(posedge rclk);
        ren = 1;
        @(posedge rclk);
        ren = 0;
        wait_sync();
        check_rempty(1'b1, "empty after single write/read cycle");

        $display("PASS: [REQ_READ_STATUS]");
        $finish;
    end

endmodule
