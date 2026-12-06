// Testbench for REQ_FULL_FLAGS
// Verifies full, almost-full assertion and deassertion
module tb_REQ_FULL_FLAGS;

    // DUT parameters matching specification
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    localparam AW = 2;  // DP=4 => AW=2

    // Testbench signals
    reg             wr_clk;
    reg             wr_reset_n;
    reg             wr_en;
    reg  [W-1:0]    wr_data;
    wire            full;
    wire            afull;
    reg             rd_clk;
    reg             rd_reset_n;
    reg             rd_en;
    wire            empty;
    wire            aempty;
    wire [W-1:0]    rd_data;

    // Clock generation
    localparam WR_CLK_PERIOD = 10;
    localparam RD_CLK_PERIOD = 13;  // Different period for async

    // DUT instantiation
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

    // Expected state tracking
    integer expected_count;
    integer i;

    // Task: Apply write reset
    task automatic apply_wr_reset();
        @(negedge wr_clk);
        wr_reset_n = 0;
        wr_en = 0;
        wr_data = 0;
        @(negedge wr_clk);
        wr_reset_n = 1;
        @(negedge wr_clk);
    endtask

    // Task: Apply read reset
    task automatic apply_rd_reset();
        @(negedge rd_clk);
        rd_reset_n = 0;
        rd_en = 0;
        @(negedge rd_clk);
        rd_reset_n = 1;
        @(negedge rd_clk);
    endtask

    // Task: Perform a write operation
    task automatic do_write(input [W-1:0] data);
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 0;
        expected_count = expected_count + 1;
    endtask

    // Task: Perform a read operation
    task automatic do_read();
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        expected_count = expected_count - 1;
    endtask

    // Task: Wait for synchronization (allow time for CDC)
    task automatic wait_sync();
        repeat(10) @(posedge wr_clk);
        repeat(10) @(posedge rd_clk);
    endtask

    // Task: Check full flag
    task automatic check_full(input integer expected_val, input string scenario);
        repeat(5) @(posedge wr_clk);
        if (full !== expected_val) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] %s: full expected %0d, got %0d",
                   scenario, expected_val, full);
        end
    endtask

    // Task: Check afull flag
    task automatic check_afull(input integer expected_val, input string scenario);
        repeat(5) @(posedge wr_clk);
        if (afull !== expected_val) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] %s: afull expected %0d, got %0d",
                   scenario, expected_val, afull);
        end
    endtask

    // Task: Check empty flag
    task automatic check_empty(input integer expected_val, input string scenario);
        repeat(5) @(posedge rd_clk);
        if (empty !== expected_val) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] %s: empty expected %0d, got %0d",
                   scenario, expected_val, empty);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        wr_reset_n = 1;
        wr_en = 0;
        wr_data = 0;
        rd_reset_n = 1;
        rd_en = 0;
        expected_count = 0;

        // Apply resets
        apply_wr_reset();
        apply_rd_reset();

        // Wait for reset to propagate
        wait_sync();

        // Verify initial state: not full, not afull, empty
        check_full(0, "after_reset");
        check_afull(0, "after_reset");
        check_empty(1, "after_reset");

        // ============================================
        // Test 1: full_asserted
        // Fill FIFO completely and verify full asserts
        // ============================================
        $display("Test: full_asserted - Filling FIFO to full");

        // Write DP entries to fill the FIFO
        for (i = 0; i < DP; i = i + 1) begin
            do_write(i);
        end

        // Wait for synchronization
        wait_sync();

        // Check full is asserted
        check_full(1, "full_asserted");
        // afull may or may not be asserted when full; specification says
        // afull indicates "nearing capacity", not "at capacity".
        // We only verify that full=1 is correct. afull behavior at full
        // is implementation-defined and not required by the spec.

        // ============================================
        // Test 2: full_deasserted
        // Read one entry and verify full deasserts
        // ============================================
        $display("Test: full_deasserted - Reading to deassert full");

        do_read();
        wait_sync();

        // Full should be deasserted
        check_full(0, "full_deasserted");
        // afull should be asserted at DP-1 entries (almost full threshold)
        check_afull(1, "full_deasserted_afull");

        // ============================================
        // Test 3: almost_full
        // Verify afull asserts when FIFO is almost full (DP-1 entries)
        // ============================================
        $display("Test: almost_full - Verifying afull assertion at DP-1");

        // Read all entries to empty the FIFO
        for (i = 0; i < DP-1; i = i + 1) begin
            do_read();
        end
        wait_sync();

        // Verify empty
        check_empty(1, "almost_full_setup");
        check_full(0, "almost_full_setup");
        check_afull(0, "almost_full_setup");

        // Now fill to DP-1 (almost full threshold)
        for (i = 0; i < DP-1; i = i + 1) begin
            do_write(i);
        end
        wait_sync();

        // afull should be asserted, full should not
        check_afull(1, "almost_full_asserted");
        check_full(0, "almost_full_not_full");

        // ============================================
        // Test 4: not_almost_full
        // Verify afull deasserts when space becomes available
        // ============================================
        $display("Test: not_almost_full - Verifying afull deassertion");

        // Read one entry to go below almost full threshold (DP-2)
        do_read();
        wait_sync();

        // afull should be deasserted
        check_afull(0, "not_almost_full");
        check_full(0, "not_almost_full");

        // ============================================
        // Additional corner case: Verify full/afull after write reset
        // ============================================
        $display("Test: Corner case - Reset while full");

        // Fill FIFO completely again (currently at DP-2, need 2 more writes)
        for (i = 0; i < 2; i = i + 1) begin
            do_write(i + DP-2);
        end
        wait_sync();
        check_full(1, "corner_pre_reset");

        // Apply write reset
        apply_wr_reset();
        wait_sync();

        // After write reset, full and afull should be deasserted
        check_full(0, "after_wr_reset");
        check_afull(0, "after_wr_reset");

        // ============================================
        // Test: Verify full stays asserted when trying to write to full FIFO
        // ============================================
        $display("Test: Write to full FIFO");

        // Fill FIFO again
        for (i = 0; i < DP; i = i + 1) begin
            do_write(i);
        end
        wait_sync();
        check_full(1, "pre_overwrite");

        // Attempt write when full (should be ignored)
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = 8'hFF;
        @(negedge wr_clk);
        wr_en = 0;
        wait_sync();

        // Full should remain asserted
        check_full(1, "after_write_to_full");

        // ============================================
        // Test: Verify afull transitions during fill
        // ============================================
        $display("Test: afull transition during fill");

        // Empty the FIFO via resets
        apply_wr_reset();
        apply_rd_reset();
        wait_sync();
        expected_count = 0;

        // Fill one by one and check afull at DP-1
        for (i = 0; i < DP-2; i = i + 1) begin
            do_write(i);
            wait_sync();
            check_afull(0, $sformatf("fill_step_%0d", i));
        end

        // Write one more to reach DP-1
        do_write(DP-2);
        wait_sync();
        check_afull(1, "afull_at_DP_minus_1");
        check_full(0, "not_full_at_DP_minus_1");

        // Write one more to reach DP (full)
        do_write(DP-1);
        wait_sync();
        check_full(1, "full_at_DP");
        // afull at full is implementation-defined; do not check it here

        // ============================================
        // Test: Verify afull deasserts during read
        // ============================================
        $display("Test: afull deassertion during read");

        // Read one to go to DP-1
        do_read();
        wait_sync();
        check_full(0, "full_deassert_after_read");
        check_afull(1, "afull_still_asserted_at_DP_minus_1");

        // Read another to go to DP-2
        do_read();
        wait_sync();
        check_afull(0, "afull_deassert_at_DP_minus_2");
        check_full(0, "full_still_deasserted");

        // All tests passed
        $display("PASS: [REQ_FULL_FLAGS]");
        $finish;
    end

endmodule
