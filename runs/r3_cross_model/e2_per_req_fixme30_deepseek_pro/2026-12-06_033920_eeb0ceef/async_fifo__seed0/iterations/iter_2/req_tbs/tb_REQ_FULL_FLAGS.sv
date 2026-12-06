// Testbench for async_fifo: REQ_FULL_FLAGS verification
// Covers full_asserted, full_deasserted, almost_full, not_almost_full

module tb_REQ_FULL_FLAGS;

    // DUT parameters (matching default values from specification)
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    localparam AW = 2;  // DP=4 => AW=2

    // Derived constants
    localparam FULL_THRESHOLD = FULL_DP;       // 4 entries for full
    localparam AFULL_THRESHOLD = FULL_DP - 1;  // 3 entries for almost full

    // Clock periods
    localparam WR_CLK_PERIOD = 10;
    localparam RD_CLK_PERIOD = 15;

    // DUT signals
    logic wr_clk;
    logic wr_reset_n;
    logic wr_en;
    logic [W-1:0] wr_data;
    logic full;
    logic afull;
    logic rd_clk;
    logic rd_reset_n;
    logic rd_en;
    logic empty;
    logic aempty;
    logic [W-1:0] rd_data;

    // Testbench state
    integer wr_count;       // Number of words written
    integer rd_count;       // Number of words read
    integer fifo_occupancy; // Expected occupancy
    logic [W-1:0] expected_data [$]; // Expected data queue

    // Instantiate DUT
    async_fifo #(
        .W(W),
        .DP(DP),
        .WR_FAST(WR_FAST),
        .RD_FAST(RD_FAST),
        .FULL_DP(FULL_DP),
        .EMPTY_DP(EMPTY_DP)
    ) dut (
        .wr_clk(wr_clk),
        .wr_reset_n(wr_reset_n),
        .wr_en(wr_en),
        .wr_data(wr_data),
        .full(full),
        .afull(afull),
        .rd_clk(rd_clk),
        .rd_reset_n(rd_reset_n),
        .rd_en(rd_en),
        .empty(empty),
        .aempty(aempty),
        .rd_data(rd_data)
    );

    // Clock generation
    initial wr_clk = 0;
    always #(WR_CLK_PERIOD/2) wr_clk = ~wr_clk;

    initial rd_clk = 0;
    always #(RD_CLK_PERIOD/2) rd_clk = ~rd_clk;

    // Task: Apply write reset
    task automatic wr_reset();
        wr_reset_n = 0;
        wr_en = 0;
        wr_data = 0;
        @(posedge wr_clk);
        @(posedge wr_clk);
        wr_reset_n = 1;
        @(posedge wr_clk);
    endtask

    // Task: Apply read reset
    task automatic rd_reset();
        rd_reset_n = 0;
        rd_en = 0;
        @(posedge rd_clk);
        @(posedge rd_clk);
        rd_reset_n = 1;
        @(posedge rd_clk);
    endtask

    // Task: Perform a write operation
    // Uses expected occupancy to gate writes, not the DUT full flag,
    // to avoid race conditions with flag propagation across clock domains.
    task automatic do_write(input logic [W-1:0] data);
        // Wait until FIFO is not logically full based on expected occupancy
        while (fifo_occupancy >= FULL_THRESHOLD) begin
            @(posedge wr_clk);
        end
        @(posedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(posedge wr_clk);
        wr_en = 0;
        wr_count++;
        fifo_occupancy++;
        expected_data.push_back(data);
    endtask

    // Task: Perform a read operation
    // Uses expected occupancy to gate reads, not the DUT empty flag.
    task automatic do_read();
        logic [W-1:0] expected_val;
        // Wait until FIFO is not logically empty based on expected occupancy
        while (fifo_occupancy <= 0) begin
            @(posedge rd_clk);
        end
        @(posedge rd_clk);
        rd_en = 1;
        @(posedge rd_clk);
        rd_en = 0;
        rd_count++;
        fifo_occupancy--;
        expected_val = expected_data.pop_front();
        // Check read data after a small delay for output to settle
        #(RD_CLK_PERIOD/4);
        if (rd_data !== expected_val) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] Read data mismatch. Expected %0d, got %0d",
                   expected_val, rd_data);
        end
    endtask

    // Task: Wait for synchronization (allow flags to propagate across domains)
    task automatic wait_sync();
        // Wait enough cycles for Gray code sync (2-stage synchronizer + logic)
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
    endtask

    // Task: Check full flag is asserted
    task automatic check_full_asserted();
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] Full flag not asserted when FIFO should be full. Occupancy=%0d",
                   fifo_occupancy);
        end
    endtask

    // Task: Check full flag is deasserted
    task automatic check_full_deasserted();
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] Full flag not deasserted when FIFO should not be full. Occupancy=%0d",
                   fifo_occupancy);
        end
    endtask

    // Task: Check almost full flag is asserted
    task automatic check_afull_asserted();
        if (afull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] Almost full flag not asserted when occupancy >= threshold. Occupancy=%0d",
                   fifo_occupancy);
        end
    endtask

    // Task: Check almost full flag is deasserted
    task automatic check_afull_deasserted();
        if (afull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] Almost full flag not deasserted when occupancy < threshold. Occupancy=%0d",
                   fifo_occupancy);
        end
    endtask

    // Main test sequence
    initial begin
        integer i;
        logic [W-1:0] test_data;

        // Initialize counters and queues
        wr_count = 0;
        rd_count = 0;
        fifo_occupancy = 0;
        expected_data = {};

        // Apply resets
        wr_reset();
        rd_reset();

        // Wait for synchronization after reset
        wait_sync();

        // Verify initial state: not full, not almost full
        check_full_deasserted();
        check_afull_deasserted();

        // ============================================
        // Test 1: Fill FIFO to almost full threshold
        // ============================================
        $display("Test 1: Fill to almost full threshold (occupancy = %0d)", AFULL_THRESHOLD);

        for (i = 0; i < AFULL_THRESHOLD; i++) begin
            test_data = i + 1;
            do_write(test_data);
        end

        // Wait for flags to update across domains
        wait_sync();

        // Check: almost full should be asserted, full should not
        check_afull_asserted();
        check_full_deasserted();

        // ============================================
        // Test 2: Fill FIFO to full
        // ============================================
        $display("Test 2: Fill to full (occupancy = %0d)", FULL_THRESHOLD);

        // Write one more to reach full
        test_data = 8'hAA;
        do_write(test_data);

        // Wait for flags to update
        wait_sync();

        // Check: full should be asserted, almost full should remain asserted
        check_full_asserted();
        check_afull_asserted();

        // ============================================
        // Test 3: Attempt write when full (should be blocked by DUT)
        // ============================================
        $display("Test 3: Attempt write when full");

        // Verify full is asserted before attempting blocked write
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] Full flag not asserted before blocked write test. Occupancy=%0d",
                   fifo_occupancy);
        end

        // Try to write while full - DUT should ignore this
        @(posedge wr_clk);
        wr_en = 1;
        wr_data = 8'hFF;
        @(posedge wr_clk);
        wr_en = 0;

        // Occupancy should not change (write blocked by DUT)
        // Full flag should remain asserted
        wait_sync();
        check_full_asserted();

        // Verify occupancy did not change by reading back all entries
        // and checking the last value is still 8'hAA, not 8'hFF
        // First drain the FIFO to verify contents
        while (fifo_occupancy > 0) begin
            do_read();
        end

        // ============================================
        // Test 4: Refill and read one word to deassert full
        // ============================================
        $display("Test 4: Refill to full, then read one word to deassert full");

        // Refill to full
        for (i = 0; i < FULL_THRESHOLD; i++) begin
            test_data = 8'hB0 + i;
            do_write(test_data);
        end

        wait_sync();
        check_full_asserted();
        check_afull_asserted();

        // Read one word
        do_read();

        // Wait for flags to update
        wait_sync();

        // Check: full should be deasserted, almost full should remain asserted
        check_full_deasserted();
        check_afull_asserted();

        // ============================================
        // Test 5: Read until almost full deasserts
        // ============================================
        $display("Test 5: Read until almost full deasserts");

        // Current occupancy is AFULL_THRESHOLD (3)
        // Read one more to go below threshold
        do_read();

        // Wait for flags to update
        wait_sync();

        // Check: almost full should be deasserted, full should remain deasserted
        check_afull_deasserted();
        check_full_deasserted();

        // Drain remaining entries
        while (fifo_occupancy > 0) begin
            do_read();
        end

        wait_sync();
        check_full_deasserted();
        check_afull_deasserted();

        // ============================================
        // Test 6: Fill to full again, then read all
        // ============================================
        $display("Test 6: Fill to full again, then read all");

        // Fill to full
        for (i = 0; i < FULL_THRESHOLD; i++) begin
            test_data = 8'h10 + i;
            do_write(test_data);
        end

        wait_sync();
        check_full_asserted();
        check_afull_asserted();

        // Read all entries
        while (fifo_occupancy > 0) begin
            do_read();
        end

        wait_sync();
        check_full_deasserted();
        check_afull_deasserted();

        // ============================================
        // Test 7: Rapid write/read to exercise flags
        // ============================================
        $display("Test 7: Rapid write/read sequence");

        // Write 2 entries
        for (i = 0; i < 2; i++) begin
            test_data = 8'h20 + i;
            do_write(test_data);
        end
        wait_sync();
        check_full_deasserted();
        check_afull_deasserted();

        // Write 1 more to reach almost full
        test_data = 8'h23;
        do_write(test_data);
        wait_sync();
        check_afull_asserted();
        check_full_deasserted();

        // Read 1 to go below almost full
        do_read();
        wait_sync();
        check_afull_deasserted();

        // Write 1 to reach almost full again
        test_data = 8'h24;
        do_write(test_data);
        wait_sync();
        check_afull_asserted();

        // Write 1 to reach full
        test_data = 8'h25;
        do_write(test_data);
        wait_sync();
        check_full_asserted();
        check_afull_asserted();

        // Read 2 to go below almost full
        do_read();
        do_read();
        wait_sync();
        check_full_deasserted();
        check_afull_deasserted();

        // Drain remaining entries
        while (fifo_occupancy > 0) begin
            do_read();
        end

        // ============================================
        // Test 8: Verify full deasserts after reset
        // ============================================
        $display("Test 8: Verify flags after write-domain reset");

        // Fill to full
        for (i = 0; i < FULL_THRESHOLD; i++) begin
            test_data = 8'h50 + i;
            do_write(test_data);
        end

        wait_sync();
        check_full_asserted();
        check_afull_asserted();

        // Apply write reset only
        wr_reset();
        wr_count = 0;
        fifo_occupancy = 0;
        expected_data = {};

        wait_sync();

        // After write reset, full and afull should deassert
        // (write pointer reset, so from write domain perspective FIFO is empty)
        check_full_deasserted();
        check_afull_deasserted();

        // Apply read reset to resynchronize
        rd_reset();
        rd_count = 0;
        wait_sync();

        check_full_deasserted();
        check_afull_deasserted();

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_FULL_FLAGS]");
        $finish;
    end

endmodule
