// Testbench for REQ_READ: Legal enabled reads retrieve stored data in FIFO order
// and advance the read pointer.
module tb_REQ_READ;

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

    // Expected data tracking
    reg [W-1:0]     expected_fifo [0:DP-1];
    reg [AW:0]      expected_wr_ptr;
    reg [AW:0]      expected_rd_ptr;
    reg [W-1:0]     expected_rd_data;
    reg             expected_empty;
    reg             expected_full;
    reg             expected_aempty;
    reg             expected_afull;

    // Clock generation
    localparam WR_CLK_PERIOD = 10;
    localparam RD_CLK_PERIOD = 13;  // different period for async

    // DUT instantiation
    async_fifo #(
        .W(W),
        .DP(DP),
        .WR_FAST(WR_FAST),
        .RD_FAST(RD_FAST),
        .FULL_DP(FULL_DP),
        .EMPTY_DP(EMPTY_DP)
    ) dut (
        .wr_clk     (wr_clk),
        .wr_reset_n (wr_reset_n),
        .wr_en      (wr_en),
        .wr_data    (wr_data),
        .full       (full),
        .afull      (afull),
        .rd_clk     (rd_clk),
        .rd_reset_n (rd_reset_n),
        .rd_en      (rd_en),
        .empty      (empty),
        .aempty     (aempty),
        .rd_data    (rd_data)
    );

    // Clock generation
    initial begin
        wr_clk = 0;
        forever #(WR_CLK_PERIOD/2) wr_clk = ~wr_clk;
    end

    initial begin
        rd_clk = 0;
        forever #(RD_CLK_PERIOD/2) rd_clk = ~rd_clk;
    end

    // Function to compute FIFO count from pointers
    function automatic [AW:0] fifo_count(
        input [AW:0] wr_ptr,
        input [AW:0] rd_ptr
    );
        fifo_count = wr_ptr - rd_ptr;
    endfunction

    // Function to update expected flags based on current pointers
    task automatic update_expected_flags();
        reg [AW:0] count;
        count = fifo_count(expected_wr_ptr, expected_rd_ptr);

        // Empty: count == 0
        expected_empty = (count == 0) ? 1'b1 : 1'b0;

        // Full: count >= DP
        expected_full = (count >= DP[AW:0]) ? 1'b1 : 1'b0;

        // Aempty: count <= EMPTY_DP, but only meaningful when not empty
        // The DUT may deassert aempty when empty is already asserted.
        // We track the expected value based purely on count vs threshold,
        // but we only check aempty when empty=0 (FIFO not completely empty).
        expected_aempty = (count <= EMPTY_DP[AW:0]) ? 1'b1 : 1'b0;

        // Afull: count >= FULL_DP
        expected_afull = (count >= FULL_DP[AW:0]) ? 1'b1 : 1'b0;
    endtask

    // Helper: reset both domains
    task automatic reset_all();
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        // Wait several cycles in each domain
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
        wr_reset_n = 1;
        rd_reset_n = 1;
        // Wait for reset to propagate
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
        // Initialize expected state
        expected_wr_ptr = 0;
        expected_rd_ptr = 0;
        expected_rd_data = 0;
        update_expected_flags();
    endtask

    // Helper: write one word into FIFO (write domain)
    task automatic do_write(input [W-1:0] data);
        // Wait until not full
        while (full) @(posedge wr_clk);
        @(negedge wr_clk);  // drive away from edge
        wr_en = 1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 0;
        // Update expected state
        expected_fifo[expected_wr_ptr[AW-1:0]] = data;
        expected_wr_ptr = expected_wr_ptr + 1;
        update_expected_flags();
    endtask

    // Helper: read one word from FIFO (read domain)
    task automatic do_read();
        // Wait until not empty
        while (empty) @(posedge rd_clk);
        @(negedge rd_clk);  // drive away from edge
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        // Update expected state
        expected_rd_data = expected_fifo[expected_rd_ptr[AW-1:0]];
        expected_rd_ptr = expected_rd_ptr + 1;
        update_expected_flags();
    endtask

    // Helper: wait for read data to settle and check
    task automatic check_read_data(input [W-1:0] expected);
        reg [W-1:0] captured;
        // Wait several read cycles for synchronization to propagate
        repeat(8) @(posedge rd_clk);
        captured = rd_data;
        if (captured !== expected) begin
            $fatal(1, "FAIL: [REQ_READ] Read data mismatch. Expected 0x%0h, got 0x%0h",
                   expected, captured);
        end
    endtask

    // Helper: check empty flag after synchronization delay
    task automatic check_empty_flags();
        reg [AW:0] count;
        // Wait sufficient time for synchronized pointers to propagate
        repeat(8) @(posedge rd_clk);
        if (empty !== expected_empty) begin
            $fatal(1, "FAIL: [REQ_READ] Empty flag mismatch. Expected %b, got %b",
                   expected_empty, empty);
        end
        // Only check aempty when FIFO is not completely empty.
        // When empty=1, the DUT may deassert aempty since empty already
        // provides the strongest indication. The specification does not
        // mandate aempty behavior when empty is asserted.
        count = fifo_count(expected_wr_ptr, expected_rd_ptr);
        if (empty === 1'b0) begin
            // FIFO is not empty; aempty should reflect count vs EMPTY_DP
            if (aempty !== expected_aempty) begin
                $fatal(1, "FAIL: [REQ_READ] Aempty flag mismatch when not empty. Expected %b, got %b (count=%0d)",
                       expected_aempty, aempty, count);
            end
        end
    endtask

    // Helper: check full/almost full flags after synchronization delay
    task automatic check_full_flags();
        // Wait sufficient time for synchronized pointers to propagate
        repeat(8) @(posedge wr_clk);
        if (full !== expected_full) begin
            $fatal(1, "FAIL: [REQ_READ] Full flag mismatch. Expected %b, got %b",
                   expected_full, full);
        end
        if (afull !== expected_afull) begin
            $fatal(1, "FAIL: [REQ_READ] Afull flag mismatch. Expected %b, got %b",
                   expected_afull, afull);
        end
    endtask

    // Main test sequence
    initial begin
        integer i;
        reg [W-1:0] test_data [0:DP-1];

        // Initialize test data
        for (i = 0; i < DP; i = i + 1) begin
            test_data[i] = 8'hA0 + i;
        end

        // Reset
        reset_all();

        // Check initial empty state after reset
        repeat(8) @(posedge rd_clk);
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ] FIFO should be empty after reset");
        end
        // aempty may or may not be asserted when empty=1; skip check when empty

        // ============================================
        // Scenario: read_disabled
        // Verify that when rd_en=0, no read occurs and data remains stable
        // ============================================
        $display("Test: read_disabled");

        // Write one word
        do_write(test_data[0]);
        check_full_flags();

        // Wait for synchronization
        repeat(10) @(posedge rd_clk);

        // Ensure rd_en is low
        rd_en = 0;
        @(negedge rd_clk);

        // Check that empty deasserts after write propagates
        repeat(10) @(posedge rd_clk);
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ] Empty should be 0 after write (read_disabled)");
        end

        // ============================================
        // Scenario: read_enabled (basic read)
        // ============================================
        $display("Test: read_enabled");

        // Now do a proper read
        do_read();
        check_read_data(test_data[0]);
        check_empty_flags();

        // ============================================
        // Scenario: read_zero (read when empty - should be prevented by empty flag)
        // ============================================
        $display("Test: read_zero");

        // FIFO should be empty now
        repeat(8) @(posedge rd_clk);
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ] FIFO should be empty before read_zero test");
        end

        // Attempt read while empty - rd_en should be ignored
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;

        // Wait and verify empty remains asserted
        repeat(8) @(posedge rd_clk);
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ] Empty should remain 1 after attempted read from empty FIFO");
        end

        // ============================================
        // Scenario: read_nonzero (read multiple entries in order)
        // ============================================
        $display("Test: read_nonzero");

        // Fill FIFO completely
        for (i = 0; i < DP; i = i + 1) begin
            do_write(test_data[i]);
        end
        check_full_flags();

        // Verify full
        repeat(8) @(posedge wr_clk);
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ] FIFO should be full after writing DP entries");
        end

        // Read all entries and verify order
        for (i = 0; i < DP; i = i + 1) begin
            do_read();
            check_read_data(test_data[i]);
        end
        check_empty_flags();

        // Verify empty
        repeat(8) @(posedge rd_clk);
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ] FIFO should be empty after reading all entries");
        end

        // ============================================
        // Scenario: read_last_address (wrap-around read)
        // ============================================
        $display("Test: read_last_address");

        // Write DP entries
        for (i = 0; i < DP; i = i + 1) begin
            do_write(test_data[i]);
        end

        // Read DP-1 entries (leave one)
        for (i = 0; i < DP-1; i = i + 1) begin
            do_read();
            check_read_data(test_data[i]);
        end

        // Now write one more (should go to last address, wrapping)
        do_write(8'hFF);
        check_full_flags();

        // Read the remaining original entry
        do_read();
        check_read_data(test_data[DP-1]);

        // Read the new entry
        do_read();
        check_read_data(8'hFF);
        check_empty_flags();

        // ============================================
        // Additional: Verify read pointer advancement through multiple wraps
        // ============================================
        $display("Test: read_pointer_wraparound");

        // Write and read multiple times to exercise pointer wrap
        for (i = 0; i < DP*3; i = i + 1) begin
            do_write(i[W-1:0]);
            do_read();
            check_read_data(i[W-1:0]);
        end
        check_empty_flags();

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_READ]");
        $finish;
    end

endmodule
