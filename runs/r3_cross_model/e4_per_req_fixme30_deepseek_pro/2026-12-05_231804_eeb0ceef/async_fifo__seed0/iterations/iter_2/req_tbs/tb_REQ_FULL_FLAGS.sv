// Testbench for REQ_FULL_FLAGS
// Verifies full, almost-full assertion and deassertion
module tb_REQ_FULL_FLAGS;

    // DUT parameters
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
    // Write clock: 100MHz (10ns period)
    always #5 wr_clk = ~wr_clk;
    // Read clock: 75MHz (13.33ns period) - asynchronous
    always #6.667 rd_clk = ~rd_clk;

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

    // Expected state tracking
    integer wr_count;       // Number of words successfully written
    integer rd_count;       // Number of words successfully read
    integer fifo_occupancy; // wr_count - rd_count

    // Task: Apply write reset
    task automatic wr_reset();
        @(negedge wr_clk);
        wr_reset_n = 0;
        wr_en = 0;
        wr_data = 0;
        @(negedge wr_clk);
        wr_reset_n = 1;
        @(negedge wr_clk);
    endtask

    // Task: Apply read reset
    task automatic rd_reset();
        @(negedge rd_clk);
        rd_reset_n = 0;
        rd_en = 0;
        @(negedge rd_clk);
        rd_reset_n = 1;
        @(negedge rd_clk);
    endtask

    // Task: Write one word to FIFO (only when not full)
    task automatic do_write(input [W-1:0] data);
        // Wait until FIFO is not full before writing
        while (full) begin
            @(negedge wr_clk);
        end
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 0;
        wr_count = wr_count + 1;
        fifo_occupancy = wr_count - rd_count;
    endtask

    // Task: Read one word from FIFO (only when not empty)
    task automatic do_read();
        // Wait until FIFO is not empty before reading
        while (empty) begin
            @(negedge rd_clk);
        end
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        rd_count = rd_count + 1;
        fifo_occupancy = wr_count - rd_count;
    endtask

    // Task: Wait for synchronization (allow signals to propagate across clock domains)
    task automatic wait_sync();
        repeat(10) @(negedge wr_clk);
        repeat(10) @(negedge rd_clk);
    endtask

    // Task: Check full flag
    task automatic check_full(input logic expected, input string scenario);
        repeat(5) @(negedge wr_clk);
        if (full !== expected) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] %s: full = %b, expected %b (occupancy=%0d)",
                   scenario, full, expected, fifo_occupancy);
        end
    endtask

    // Task: Check afull flag
    task automatic check_afull(input logic expected, input string scenario);
        repeat(5) @(negedge wr_clk);
        if (afull !== expected) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] %s: afull = %b, expected %b (occupancy=%0d)",
                   scenario, afull, expected, fifo_occupancy);
        end
    endtask

    // Task: Check both full and afull
    task automatic check_flags(input logic exp_full, input logic exp_afull, input string scenario);
        repeat(5) @(negedge wr_clk);
        if (full !== exp_full) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] %s: full = %b, expected %b (occupancy=%0d)",
                   scenario, full, exp_full, fifo_occupancy);
        end
        if (afull !== exp_afull) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] %s: afull = %b, expected %b (occupancy=%0d)",
                   scenario, afull, exp_afull, fifo_occupancy);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        wr_clk = 0;
        rd_clk = 0;
        wr_reset_n = 1;
        rd_reset_n = 1;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        wr_count = 0;
        rd_count = 0;
        fifo_occupancy = 0;

        // Apply resets
        wr_reset();
        rd_reset();
        wait_sync();

        // After reset, FIFO should be empty, not full, not afull
        check_flags(1'b0, 1'b0, "after_reset");

        // ============================================
        // Scenario: full_asserted
        // Fill FIFO until full is asserted
        // afull is "almost full" (nearing capacity), not "at capacity"
        // When full=1, afull should be 0 (condition escalated to full)
        // ============================================
        $display("--- Testing full_asserted ---");
        // DP=4, so full at occupancy=4
        // Write 4 words
        do_write(8'hA1);
        do_write(8'hA2);
        do_write(8'hA3);
        do_write(8'hA4);
        wait_sync();
        // At full, afull is deasserted because FIFO is past "almost full"
        check_flags(1'b1, 1'b0, "full_asserted");

        // ============================================
        // Scenario: full_deasserted
        // Read one word, full should deassert
        // ============================================
        $display("--- Testing full_deasserted ---");
        do_read();
        wait_sync();
        // After one read, occupancy = 3, not full, but afull should assert (DP-1=3)
        check_flags(1'b0, 1'b1, "full_deasserted_afull_asserted");

        // Read another word, occupancy = 2, afull should deassert
        do_read();
        wait_sync();
        check_flags(1'b0, 1'b0, "full_deasserted_afull_deasserted");

        // ============================================
        // Scenario: almost_full
        // Fill to DP-1, verify afull asserted, full not asserted
        // ============================================
        $display("--- Testing almost_full ---");
        // Current occupancy = 2 (after 2 reads from full)
        // Write 1 more to reach occupancy=3 (DP-1)
        do_write(8'hB1);
        wait_sync();
        check_flags(1'b0, 1'b1, "almost_full_at_3");

        // Write one more to reach full (occupancy=4)
        do_write(8'hB2);
        wait_sync();
        // At full, afull deasserts
        check_flags(1'b1, 1'b0, "full_after_almost_full");

        // ============================================
        // Scenario: not_almost_full
        // Read down to occupancy=2, verify afull deasserted
        // ============================================
        $display("--- Testing not_almost_full ---");
        do_read(); // occupancy = 3
        wait_sync();
        check_flags(1'b0, 1'b1, "still_afull_at_3");

        do_read(); // occupancy = 2
        wait_sync();
        check_flags(1'b0, 1'b0, "not_almost_full_at_2");

        // ============================================
        // Additional corner: Fill again, verify flags
        // ============================================
        $display("--- Testing refill ---");
        do_write(8'hC1); // occupancy = 3
        wait_sync();
        check_flags(1'b0, 1'b1, "refill_afull");

        do_write(8'hC2); // occupancy = 4
        wait_sync();
        check_flags(1'b1, 1'b0, "refill_full");

        // ============================================
        // Corner: Verify write is blocked when full
        // ============================================
        $display("--- Testing write_blocked_when_full ---");
        // FIFO is currently full (occupancy=4)
        // Verify full flag is asserted
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] write_blocked: expected full=1 before blocked write test");
        end
        // Attempt a write while full - it should be ignored by DUT
        // Drive wr_en for one cycle while full
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = 8'hFF;
        @(negedge wr_clk);
        wr_en = 0;
        // Wait for synchronization
        wait_sync();
        // Flags should remain full and afull deasserted (write was blocked)
        check_flags(1'b1, 1'b0, "write_blocked_flags_unchanged");
        // Occupancy should still be 4 (write was blocked, so don't increment wr_count)
        if (fifo_occupancy != 4) begin
            $fatal(1, "FAIL: [REQ_FULL_FLAGS] write_blocked: occupancy should remain 4, got %0d", fifo_occupancy);
        end

        // Read all to empty
        do_read(); // occupancy = 3
        do_read(); // occupancy = 2
        do_read(); // occupancy = 1
        do_read(); // occupancy = 0
        wait_sync();
        check_flags(1'b0, 1'b0, "empty_after_all_reads");

        // ============================================
        // Corner: Rapid write/read sequences
        // ============================================
        $display("--- Testing rapid sequence ---");
        // Write 2, check not afull
        do_write(8'hD1); // occupancy = 1
        do_write(8'hD2); // occupancy = 2
        wait_sync();
        check_flags(1'b0, 1'b0, "rapid_occupancy_2");

        // Write 1 more, check afull
        do_write(8'hD3); // occupancy = 3
        wait_sync();
        check_flags(1'b0, 1'b1, "rapid_afull");

        // Read 1, occupancy=2, afull should deassert
        do_read(); // occupancy = 2
        wait_sync();
        check_flags(1'b0, 1'b0, "rapid_not_afull_after_read");

        // Write 2 to fill
        do_write(8'hD4); // occupancy = 3
        do_write(8'hD5); // occupancy = 4
        wait_sync();
        check_flags(1'b1, 1'b0, "rapid_full");

        // Read 2, occupancy=2
        do_read();
        do_read();
        wait_sync();
        check_flags(1'b0, 1'b0, "rapid_not_full_not_afull");

        // ============================================
        // Corner: Verify afull threshold is DP-1
        // ============================================
        $display("--- Testing afull threshold boundary ---");
        // Empty FIFO (occupancy=2 currently, read remaining)
        do_read(); // occupancy = 1
        do_read(); // occupancy = 0
        wait_sync();
        check_flags(1'b0, 1'b0, "afull_boundary_0");

        do_write(8'hE1); // occupancy = 1
        wait_sync();
        check_flags(1'b0, 1'b0, "afull_boundary_1");

        do_write(8'hE2); // occupancy = 2
        wait_sync();
        check_flags(1'b0, 1'b0, "afull_boundary_2");

        do_write(8'hE3); // occupancy = 3 (DP-1)
        wait_sync();
        check_flags(1'b0, 1'b1, "afull_boundary_3");

        do_write(8'hE4); // occupancy = 4 (DP, full)
        wait_sync();
        check_flags(1'b1, 1'b0, "afull_boundary_4_full");

        // Read back to verify transitions
        do_read(); // occupancy = 3
        wait_sync();
        check_flags(1'b0, 1'b1, "afull_boundary_back_to_3");

        do_read(); // occupancy = 2
        wait_sync();
        check_flags(1'b0, 1'b0, "afull_boundary_back_to_2");

        // All tests passed
        $display("PASS: [REQ_FULL_FLAGS]");
        $finish;
    end

endmodule
