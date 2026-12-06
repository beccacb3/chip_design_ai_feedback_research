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

    // Testbench state
    integer            write_count;
    integer            read_count;
    integer            fifo_level;
    integer            i;

    // Clock generation
    always #5 wclk = ~wclk;
    always #7 rclk = ~rclk;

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

    // Task to perform write reset
    task automatic wreset();
        @(negedge wclk);
        wrst_n = 1'b0;
        @(negedge wclk);
        wrst_n = 1'b1;
        @(negedge wclk);
    endtask

    // Task to perform read reset
    task automatic rreset();
        @(negedge rclk);
        rrst_n = 1'b0;
        @(negedge rclk);
        rrst_n = 1'b1;
        @(negedge rclk);
    endtask

    // Task to write one word into the FIFO
    task automatic write_word();
        @(negedge wclk);
        wen = 1'b1;
        @(negedge wclk);
        wen = 1'b0;
        write_count = write_count + 1;
        fifo_level  = fifo_level + 1;
    endtask

    // Task to read one word from the FIFO
    task automatic read_word();
        @(negedge rclk);
        ren = 1'b1;
        @(negedge rclk);
        ren = 1'b0;
        read_count = read_count + 1;
        fifo_level  = fifo_level - 1;
    endtask

    // Task to wait for synchronization across clock domains
    task automatic wait_sync();
        repeat(10) @(posedge rclk);
    endtask

    // Task to check rempty and ralmost_empty against expected level
    task automatic check_read_status(input integer level);
        logic expected_rempty;
        logic expected_ralmost_empty;

        expected_rempty = (level == 0) ? 1'b1 : 1'b0;
        expected_ralmost_empty = (level <= ALMOST_EMPTY_THRESH) ? 1'b1 : 1'b0;

        if (rempty !== expected_rempty) begin
            $fatal(1, "FAIL: [REQ_READ_STATUS] rempty mismatch: level=%0d, expected=%0b, got=%0b",
                   level, expected_rempty, rempty);
        end

        if (ralmost_empty !== expected_ralmost_empty) begin
            $fatal(1, "FAIL: [REQ_READ_STATUS] ralmost_empty mismatch: level=%0d, expected=%0b, got=%0b",
                   level, expected_ralmost_empty, ralmost_empty);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        wclk   = 1'b0;
        rclk   = 1'b0;
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        wen    = 1'b0;
        ren    = 1'b0;
        write_count = 0;
        read_count  = 0;
        fifo_level  = 0;

        // Apply resets
        fork
            wreset();
            rreset();
        join

        // Wait for synchronization after reset
        wait_sync();

        // ------------------------------------------------------------
        // Scenario 1: fifo_empty
        // FIFO is empty after reset. Check rempty and ralmost_empty.
        // ------------------------------------------------------------
        $display("Checking fifo_empty scenario...");
        check_read_status(0);

        // ------------------------------------------------------------
        // Scenario 2: fifo_not_empty
        // Write one word, then check that rempty deasserts and
        // ralmost_empty remains asserted (since level=1 <= threshold=1).
        // ------------------------------------------------------------
        $display("Checking fifo_not_empty scenario...");
        write_word();
        wait_sync();
        check_read_status(1);

        // ------------------------------------------------------------
        // Scenario 3: almost_empty_boundary
        // Write a second word so level=2 > threshold=1.
        // ralmost_empty should deassert.
        // ------------------------------------------------------------
        $display("Checking almost_empty_boundary scenario...");
        write_word();
        wait_sync();
        check_read_status(2);

        // ------------------------------------------------------------
        // Scenario 4: above_almost_empty
        // Fill FIFO to a higher level (e.g., 4) and verify
        // ralmost_empty remains deasserted.
        // ------------------------------------------------------------
        $display("Checking above_almost_empty scenario...");
        // Write two more words to reach level 4
        write_word();
        write_word();
        wait_sync();
        check_read_status(4);

        // ------------------------------------------------------------
        // Additional corner: Read back down to almost_empty boundary
        // Read two words: level goes 4 -> 3 -> 2
        // At level 2, ralmost_empty should still be deasserted.
        // ------------------------------------------------------------
        $display("Checking read down to almost_empty boundary...");
        read_word();
        wait_sync();
        check_read_status(3);

        read_word();
        wait_sync();
        check_read_status(2);

        // ------------------------------------------------------------
        // Read down to level 1 (almost_empty threshold)
        // ralmost_empty should assert again.
        // ------------------------------------------------------------
        $display("Checking read down to almost_empty threshold...");
        read_word();
        wait_sync();
        check_read_status(1);

        // ------------------------------------------------------------
        // Read down to empty (level 0)
        // rempty should assert, ralmost_empty should remain asserted.
        // ------------------------------------------------------------
        $display("Checking read down to empty...");
        read_word();
        wait_sync();
        check_read_status(0);

        // ------------------------------------------------------------
        // Additional corner: Attempt read when empty
        // Verify rempty stays asserted and ralmost_empty stays asserted.
        // ------------------------------------------------------------
        $display("Checking read when empty...");
        @(negedge rclk);
        ren = 1'b1;
        @(negedge rclk);
        ren = 1'b0;
        wait_sync();
        check_read_status(0);

        // All checks passed
        $display("PASS: [REQ_READ_STATUS]");
        $finish;
    end

endmodule
