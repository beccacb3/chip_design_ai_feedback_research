module tb_REQ_FIFO_LEVELS;

    // DUT parameters
    localparam AWIDTH = 3;
    localparam RAM_DEPTH = (1 << AWIDTH);
    localparam EARLY_READ = 0;
    localparam CLOCK_CROSSING = 1;
    localparam ALMOST_EMPTY_THRESH = 1;
    localparam ALMOST_FULL_THRESH = RAM_DEPTH - 2;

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

    // Internal tracking variables
    int write_count;
    int read_count;
    int expected_wlevel;
    int expected_rlevel;

    // Task: Apply write reset
    task automatic apply_write_reset();
        @(negedge wclk);
        wrst_n = 1'b0;
        @(negedge wclk);
        wrst_n = 1'b1;
        @(posedge wclk);
    endtask

    // Task: Apply read reset
    task automatic apply_read_reset();
        @(negedge rclk);
        rrst_n = 1'b0;
        @(negedge rclk);
        rrst_n = 1'b1;
        @(posedge rclk);
    endtask

    // Task: Perform a write operation
    task automatic do_write();
        @(negedge wclk);
        wen = 1'b1;
        @(negedge wclk);
        wen = 1'b0;
        write_count++;
    endtask

    // Task: Perform a read operation
    task automatic do_read();
        @(negedge rclk);
        ren = 1'b1;
        @(negedge rclk);
        ren = 1'b0;
        read_count++;
    endtask

    // Task: Wait for CDC synchronization and verify initial state
    task automatic wait_for_sync_and_verify();
        integer i;
        // Wait many cycles in both domains to ensure CDC double-flop chains settle
        for (i = 0; i < 100; i++) begin
            @(posedge wclk);
        end
        for (i = 0; i < 100; i++) begin
            @(posedge rclk);
        end
        // Verify that after reset and synchronization, both domains see empty FIFO
        if (wfull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] After reset sync: Expected wfull=0, got wfull=%b", wfull);
        end
        if (walmost_full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] After reset sync: Expected walmost_full=0, got walmost_full=%b", walmost_full);
        end
        if (rempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] After reset sync: Expected rempty=1, got rempty=%b", rempty);
        end
        if (ralmost_empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FIFO_LEVELS] After reset sync: Expected ralmost_empty=1, got ralmost_empty=%b", ralmost_empty);
        end
    endtask

    // Task: Wait for write pointer to propagate to read domain
    task automatic wait_write_to_read_sync();
        integer i;
        for (i = 0; i < 50; i++) begin
            @(posedge rclk);
        end
    endtask

    // Task: Wait for read pointer to propagate to write domain
    task automatic wait_read_to_write_sync();
        integer i;
        for (i = 0; i < 50; i++) begin
            @(posedge wclk);
        end
    endtask

    // Task: Check write domain level
    task automatic check_write_level(int expected, string scenario);
        if (expected == 0) begin
            if (wfull !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected wfull=0 for write level 0, got wfull=%b", scenario, wfull);
            end
            if (walmost_full !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected walmost_full=0 for write level 0, got walmost_full=%b", scenario, walmost_full);
            end
        end else if (expected > 0 && expected < ALMOST_FULL_THRESH) begin
            if (wfull !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected wfull=0 for write level %0d, got wfull=%b", scenario, expected, wfull);
            end
            if (walmost_full !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected walmost_full=0 for write level %0d, got walmost_full=%b", scenario, expected, walmost_full);
            end
        end else if (expected >= ALMOST_FULL_THRESH && expected < RAM_DEPTH) begin
            if (wfull !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected wfull=0 for write level %0d, got wfull=%b", scenario, expected, wfull);
            end
            if (walmost_full !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected walmost_full=1 for write level %0d, got walmost_full=%b", scenario, expected, walmost_full);
            end
        end else if (expected == RAM_DEPTH) begin
            if (wfull !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected wfull=1 for write level %0d, got wfull=%b", scenario, expected, wfull);
            end
            if (walmost_full !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected walmost_full=1 for write level %0d, got walmost_full=%b", scenario, expected, walmost_full);
            end
        end
    endtask

    // Task: Check read domain level
    task automatic check_read_level(int expected, string scenario);
        if (expected == 0) begin
            if (rempty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected rempty=1 for read level 0, got rempty=%b", scenario, rempty);
            end
            if (ralmost_empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected ralmost_empty=1 for read level 0, got ralmost_empty=%b", scenario, ralmost_empty);
            end
        end else if (expected > 0 && expected <= ALMOST_EMPTY_THRESH) begin
            if (rempty !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected rempty=0 for read level %0d, got rempty=%b", scenario, expected, rempty);
            end
            if (ralmost_empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected ralmost_empty=1 for read level %0d, got ralmost_empty=%b", scenario, expected, ralmost_empty);
            end
        end else if (expected > ALMOST_EMPTY_THRESH) begin
            if (rempty !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected rempty=0 for read level %0d, got rempty=%b", scenario, expected, rempty);
            end
            if (ralmost_empty !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_FIFO_LEVELS] %s: Expected ralmost_empty=0 for read level %0d, got ralmost_empty=%b", scenario, expected, ralmost_empty);
            end
        end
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
        write_count = 0;
        read_count = 0;

        // Apply resets
        apply_write_reset();
        apply_read_reset();

        // Wait for full CDC synchronization and verify initial empty state
        wait_for_sync_and_verify();

        // ============================================
        // Scenario: write_level_zero
        // ============================================
        $display("Testing write_level_zero...");
        expected_wlevel = write_count - read_count;
        check_write_level(expected_wlevel, "write_level_zero after reset");
        $display("write_level_zero PASSED");

        // ============================================
        // Scenario: write_level_nonzero
        // ============================================
        $display("Testing write_level_nonzero...");

        // Perform writes to increase write level
        for (int i = 0; i < 3; i++) begin
            do_write();
            // Wait for write pointer to update internally
            repeat(5) @(posedge wclk);
            expected_wlevel = write_count - read_count;
            check_write_level(expected_wlevel, $sformatf("write_level_nonzero after write %0d", i+1));
        end

        // Fill FIFO to almost full threshold
        for (int i = 3; i < ALMOST_FULL_THRESH; i++) begin
            do_write();
            repeat(5) @(posedge wclk);
            expected_wlevel = write_count - read_count;
            check_write_level(expected_wlevel, $sformatf("write_level_nonzero at level %0d", expected_wlevel));
        end

        // Fill FIFO to full
        for (int i = ALMOST_FULL_THRESH; i < RAM_DEPTH; i++) begin
            do_write();
            repeat(5) @(posedge wclk);
            expected_wlevel = write_count - read_count;
            check_write_level(expected_wlevel, $sformatf("write_level_nonzero at level %0d", expected_wlevel));
        end

        $display("write_level_nonzero PASSED");

        // ============================================
        // Scenario: read_level_zero
        // ============================================
        $display("Testing read_level_zero...");

        // Read all entries to bring read level to zero
        for (int i = 0; i < RAM_DEPTH; i++) begin
            do_read();
            // Wait for synchronized write pointer to propagate to read domain
            wait_write_to_read_sync();
            expected_rlevel = write_count - read_count;
            check_read_level(expected_rlevel, $sformatf("read_level_zero after read %0d", i+1));
        end

        // Verify read level is zero
        expected_rlevel = write_count - read_count;
        check_read_level(expected_rlevel, "read_level_zero final");
        $display("read_level_zero PASSED");

        // ============================================
        // Scenario: read_level_nonzero
        // ============================================
        $display("Testing read_level_nonzero...");

        // Write some data to create non-zero read level
        for (int i = 0; i < 4; i++) begin
            do_write();
        end
        // Wait for synchronized write pointer to reach read domain
        wait_write_to_read_sync();

        // Check read level after writes
        expected_rlevel = write_count - read_count;
        check_read_level(expected_rlevel, "read_level_nonzero after writes");

        // Read one entry
        do_read();
        wait_write_to_read_sync();
        expected_rlevel = write_count - read_count;
        check_read_level(expected_rlevel, "read_level_nonzero after one read");

        // Read another entry
        do_read();
        wait_write_to_read_sync();
        expected_rlevel = write_count - read_count;
        check_read_level(expected_rlevel, "read_level_nonzero after two reads");

        // Write more to increase level
        for (int i = 0; i < 3; i++) begin
            do_write();
        end
        wait_write_to_read_sync();
        expected_rlevel = write_count - read_count;
        check_read_level(expected_rlevel, "read_level_nonzero after additional writes");

        // Read all remaining entries
        while (write_count > read_count) begin
            do_read();
            wait_write_to_read_sync();
            expected_rlevel = write_count - read_count;
            check_read_level(expected_rlevel, $sformatf("read_level_nonzero draining, level %0d", expected_rlevel));
        end

        // Final check: read level should be zero
        expected_rlevel = write_count - read_count;
        check_read_level(expected_rlevel, "read_level_nonzero final zero");
        $display("read_level_nonzero PASSED");

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
