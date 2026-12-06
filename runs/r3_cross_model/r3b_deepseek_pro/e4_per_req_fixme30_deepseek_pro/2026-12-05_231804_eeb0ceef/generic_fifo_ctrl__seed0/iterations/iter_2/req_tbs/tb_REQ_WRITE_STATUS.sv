module tb_REQ_WRITE_STATUS;

    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;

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
    integer wcount;  // number of words written and not yet read (testbench view)
    integer i;

    // Clock generation
    always #5 wclk = ~wclk;  // 100 MHz write clock
    always #7 rclk = ~rclk;  // ~71 MHz read clock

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

    // Task to wait for a specified number of write clock cycles
    task automatic wait_wclk(int cycles);
        repeat(cycles) @(posedge wclk);
    endtask

    // Task to wait for a specified number of read clock cycles
    task automatic wait_rclk(int cycles);
        repeat(cycles) @(posedge rclk);
    endtask

    // Task to wait for read-to-write domain synchronization to complete.
    // After a read, the synchronized read pointer must propagate to the
    // write domain before write-domain status signals reflect the new level.
    // We wait a conservatively large number of write-clock cycles to ensure
    // the two-stage synchronizer plus Gray-to-binary conversion has settled.
    task automatic wait_sync_wclk();
        // Two synchronizer stages + combinational settling + margin
        wait_wclk(20);
    endtask

    // Task to perform a write operation
    task automatic do_write();
        @(posedge wclk);
        wen <= 1'b1;
        @(posedge wclk);
        wen <= 1'b0;
        wcount <= wcount + 1;
    endtask

    // Task to perform a read operation
    task automatic do_read();
        @(posedge rclk);
        ren <= 1'b1;
        @(posedge rclk);
        ren <= 1'b0;
        wcount <= wcount - 1;
    endtask

    // Task to reset the DUT
    task automatic reset_dut();
        wrst_n <= 1'b0;
        rrst_n <= 1'b0;
        wen <= 1'b0;
        ren <= 1'b0;
        wcount <= 0;
        // Hold reset for a few cycles
        wait_wclk(5);
        wait_rclk(5);
        wrst_n <= 1'b1;
        rrst_n <= 1'b1;
        // Wait for reset to propagate
        wait_wclk(5);
        wait_rclk(5);
    endtask

    // Task to check wfull and walmost_full against expected values.
    // Sampling is done after a small delay from the posedge to avoid races.
    task automatic check_write_status(
        input logic expected_full,
        input logic expected_almost_full,
        input string scenario
    );
        @(posedge wclk);
        #1;
        if (wfull !== expected_full) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] %s: wfull = %b, expected %b (wcount=%0d)",
                   scenario, wfull, expected_full, wcount);
        end
        if (walmost_full !== expected_almost_full) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] %s: walmost_full = %b, expected %b (wcount=%0d)",
                   scenario, walmost_full, expected_almost_full, wcount);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize clocks
        wclk = 1'b0;
        rclk = 1'b0;

        // Reset the DUT
        reset_dut();

        // Verify initial state after reset
        check_write_status(1'b0, 1'b0, "after_reset");

        // ------------------------------------------------------------
        // Scenario: fifo_full
        // Fill the FIFO completely and verify wfull assertion
        // ------------------------------------------------------------
        $display("--- Testing fifo_full ---");
        for (i = 0; i < RAM_DEPTH; i++) begin
            do_write();
            // After each write, check status.
            // The almost_full threshold is: level >= (RAM_DEPTH - ALMOST_FULL_THRESH)
            // With ALMOST_FULL_THRESH = RAM_DEPTH-2 = 6, threshold = 2.
            // So almost_full asserts when wcount >= 2.
            if (i < RAM_DEPTH - 1) begin
                // Not yet full
                check_write_status(1'b0, (wcount >= (RAM_DEPTH - ALMOST_FULL_THRESH)),
                                   $sformatf("fifo_full_write_%0d", i));
            end else begin
                // Last write: FIFO should be full
                check_write_status(1'b1, 1'b1, "fifo_full_final");
            end
        end

        // Verify that wfull remains asserted and mem_wen is deasserted
        // Attempt another write while full
        @(posedge wclk);
        wen <= 1'b1;
        @(posedge wclk);
        wen <= 1'b0;
        #1;
        if (mem_wen !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_STATUS] fifo_full: mem_wen should be 0 when full");
        end
        check_write_status(1'b1, 1'b1, "fifo_full_after_extra_write_attempt");

        // ------------------------------------------------------------
        // Scenario: fifo_not_full
        // Read one word to make FIFO not full, verify wfull deasserts
        // ------------------------------------------------------------
        $display("--- Testing fifo_not_full ---");
        do_read();
        // Wait for read pointer to synchronize to write domain
        wait_sync_wclk();
        check_write_status(1'b0, 1'b1, "fifo_not_full_after_one_read");

        // ------------------------------------------------------------
        // Scenario: almost_full_boundary
        // Drain FIFO and refill to test almost_full threshold precisely
        // ------------------------------------------------------------
        $display("--- Testing almost_full_boundary ---");
        // Drain the FIFO completely
        while (wcount > 0) begin
            do_read();
        end
        wait_sync_wclk();
        check_write_status(1'b0, 1'b0, "drained_for_almost_full_test");

        // Fill to exactly (RAM_DEPTH - ALMOST_FULL_THRESH - 1) words.
        // With ALMOST_FULL_THRESH = 6, threshold = 2, so fill to 1 word.
        // At this level, almost_full should be 0.
        for (i = 0; i < (RAM_DEPTH - ALMOST_FULL_THRESH - 1); i++) begin
            do_write();
            check_write_status(1'b0, 1'b0, $sformatf("below_almost_full_%0d", i));
        end

        // Now fill one more word to reach (RAM_DEPTH - ALMOST_FULL_THRESH).
        // At this level (wcount = 2), almost_full should assert.
        do_write();
        check_write_status(1'b0, 1'b1, "almost_full_boundary_assert");

        // Fill one more to confirm almost_full stays asserted
        do_write();
        check_write_status(1'b0, 1'b1, "almost_full_boundary_above");

        // ------------------------------------------------------------
        // Scenario: below_almost_full
        // Read one word to go back below almost_full threshold
        // ------------------------------------------------------------
        $display("--- Testing below_almost_full ---");
        do_read();
        // Wait for synchronization: the read pointer must propagate
        // to the write domain before walmost_full updates.
        wait_sync_wclk();
        check_write_status(1'b0, 1'b0, "below_almost_full_after_read");

        // All tests passed
        $display("PASS: [REQ_WRITE_STATUS]");
        $finish;
    end

endmodule
