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

    // Expected data queue for verification
    reg [W-1:0] expected_queue [0:DP-1];
    reg [AW:0]  expected_wr_ptr;   // write pointer in write domain
    reg [AW:0]  expected_rd_ptr;   // read pointer in read domain
    reg [AW:0]  expected_count;    // number of valid entries

    // Clock generation
    always #5 wr_clk = ~wr_clk;   // 100 MHz write clock
    always #7 rd_clk = ~rd_clk;   // ~71.4 MHz read clock (asymmetric for async testing)

    // Task: Initialize all signals
    task init_signals();
        wr_clk = 0;
        rd_clk = 0;
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        wr_data = 0;
        rd_en = 0;
        expected_wr_ptr = 0;
        expected_rd_ptr = 0;
        expected_count = 0;
    endtask

    // Task: Reset both domains
    task reset_dut();
        wr_reset_n = 0;
        rd_reset_n = 0;
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
        wr_reset_n = 1;
        rd_reset_n = 1;
        // Wait for reset to propagate
        repeat(3) @(posedge wr_clk);
        repeat(3) @(posedge rd_clk);
        // Clear expected state
        expected_wr_ptr = 0;
        expected_rd_ptr = 0;
        expected_count = 0;
    endtask

    // Task: Write one data word into FIFO
    task write_fifo(input [W-1:0] data);
        @(posedge wr_clk);
        wr_en <= 1;
        wr_data <= data;
        @(posedge wr_clk);
        wr_en <= 0;
        // Update expected state
        expected_queue[expected_wr_ptr[AW-1:0]] = data;
        expected_wr_ptr = expected_wr_ptr + 1;
        expected_count = expected_count + 1;
    endtask

    // Task: Read one data word from FIFO and check
    task read_and_check(input [W-1:0] expected_data);
        reg [W-1:0] actual_data;
        @(posedge rd_clk);
        rd_en <= 1;
        @(posedge rd_clk);
        rd_en <= 0;
        // Sample data after read edge (registered output)
        @(posedge rd_clk);
        actual_data = rd_data;
        if (actual_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_READ] Read data mismatch. Expected: %0d, Got: %0d at read_ptr=%0d",
                   expected_data, actual_data, expected_rd_ptr);
        end
        // Update expected state
        expected_rd_ptr = expected_rd_ptr + 1;
        expected_count = expected_count - 1;
    endtask

    // Task: Check empty flag (combinational in read domain, no sync needed)
    task check_empty(input logic expected);
        @(posedge rd_clk);
        if (empty !== expected) begin
            $fatal(1, "FAIL: [REQ_READ] Empty flag mismatch. Expected: %b, Got: %b", expected, empty);
        end
    endtask

    // Task: Check aempty flag (depends on synchronized pointers, needs sync delay)
    task check_aempty(input logic expected);
        // Wait for cross-domain synchronization to settle
        wait_sync();
        @(posedge rd_clk);
        if (aempty !== expected) begin
            $fatal(1, "FAIL: [REQ_READ] Aempty flag mismatch. Expected: %b, Got: %b", expected, aempty);
        end
    endtask

    // Task: Wait for synchronization (allow pointers to cross domains)
    task wait_sync();
        repeat(10) @(posedge rd_clk);
        repeat(10) @(posedge wr_clk);
    endtask

    // Main test sequence
    initial begin
        init_signals();
        reset_dut();

        // After reset, FIFO should be empty
        check_empty(1'b1);
        // With EMPTY_DP=0, aempty should be 1 when empty (count=0)
        check_aempty(1'b1);

        // ============================================
        // Scenario: read_disabled
        // Verify that when rd_en=0, no read occurs and data remains
        // ============================================
        $display("Test: read_disabled");
        // Write one word
        write_fifo(8'hA5);
        wait_sync();
        // Attempt read with rd_en=0
        @(posedge rd_clk);
        rd_en <= 0;
        @(posedge rd_clk);
        // FIFO should still have data (not empty)
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ] read_disabled: FIFO should not be empty after write");
        end
        // Now read it properly to clear
        read_and_check(8'hA5);
        check_empty(1'b1);
        check_aempty(1'b1);

        // ============================================
        // Scenario: read_enabled
        // Write multiple words, read them back in order
        // ============================================
        $display("Test: read_enabled");
        write_fifo(8'h11);
        write_fifo(8'h22);
        write_fifo(8'h33);
        write_fifo(8'h44);  // FIFO is now full (DP=4)
        wait_sync();
        check_empty(1'b0);
        // Read all four words in order
        read_and_check(8'h11);
        read_and_check(8'h22);
        read_and_check(8'h33);
        read_and_check(8'h44);
        check_empty(1'b1);
        check_aempty(1'b1);

        // ============================================
        // Scenario: read_zero
        // Verify reading from empty FIFO does not corrupt state
        // ============================================
        $display("Test: read_zero");
        // FIFO is empty now
        check_empty(1'b1);
        check_aempty(1'b1);
        // Attempt read with rd_en=1 on empty FIFO
        @(posedge rd_clk);
        rd_en <= 1;
        @(posedge rd_clk);
        rd_en <= 0;
        @(posedge rd_clk);
        // Should still be empty, no data corruption
        check_empty(1'b1);
        check_aempty(1'b1);
        // Write and read to verify integrity
        write_fifo(8'h55);
        wait_sync();
        read_and_check(8'h55);
        check_empty(1'b1);
        check_aempty(1'b1);

        // ============================================
        // Scenario: read_nonzero
        // Read when FIFO has some but not all entries
        // ============================================
        $display("Test: read_nonzero");
        write_fifo(8'hAA);
        write_fifo(8'hBB);
        wait_sync();
        // With 2 entries, aempty should be 0 (EMPTY_DP=0, threshold is count=0)
        check_aempty(1'b0);
        // Read one, leaving one
        read_and_check(8'hAA);
        check_empty(1'b0);
        // With 1 entry and EMPTY_DP=0, aempty should be 0 (not almost empty yet)
        check_aempty(1'b0);
        // Read the remaining
        read_and_check(8'hBB);
        check_empty(1'b1);
        // Now empty, aempty should be 1
        check_aempty(1'b1);

        // ============================================
        // Scenario: read_last_address
        // Fill FIFO completely, then read all, verifying last address wraps correctly
        // ============================================
        $display("Test: read_last_address");
        // Fill FIFO to capacity
        write_fifo(8'hC0);
        write_fifo(8'hC1);
        write_fifo(8'hC2);
        write_fifo(8'hC3);
        wait_sync();
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ] read_last_address: FIFO should be full");
        end
        // Read all, checking each
        read_and_check(8'hC0);
        read_and_check(8'hC1);
        read_and_check(8'hC2);
        read_and_check(8'hC3);
        check_empty(1'b1);
        check_aempty(1'b1);

        // ============================================
        // Additional corner: wrap-around read pointer
        // Write DP+1 entries, read DP entries, then write more
        // to ensure pointer wrapping works correctly
        // ============================================
        $display("Test: read_pointer_wraparound");
        // Write 4 entries
        write_fifo(8'hD0);
        write_fifo(8'hD1);
        write_fifo(8'hD2);
        write_fifo(8'hD3);
        wait_sync();
        // Read 2 entries
        read_and_check(8'hD0);
        read_and_check(8'hD1);
        // Write 2 more (should wrap write pointer)
        write_fifo(8'hE0);
        write_fifo(8'hE1);
        wait_sync();
        // Read remaining 4 entries
        read_and_check(8'hD2);
        read_and_check(8'hD3);
        read_and_check(8'hE0);
        read_and_check(8'hE1);
        check_empty(1'b1);
        check_aempty(1'b1);

        // ============================================
        // Additional corner: continuous read/write interleaved
        // ============================================
        $display("Test: interleaved_read_write");
        write_fifo(8'hF0);
        wait_sync();
        read_and_check(8'hF0);
        write_fifo(8'hF1);
        write_fifo(8'hF2);
        wait_sync();
        read_and_check(8'hF1);
        write_fifo(8'hF3);
        wait_sync();
        read_and_check(8'hF2);
        read_and_check(8'hF3);
        check_empty(1'b1);
        check_aempty(1'b1);

        // ============================================
        // Additional corner: aempty flag transitions
        // EMPTY_DP=0 means aempty asserts only when count=0 (empty)
        // ============================================
        $display("Test: aempty_transitions");
        // Write 2 entries
        write_fifo(8'h01);
        write_fifo(8'h02);
        wait_sync();
        // With 2 entries, aempty should be 0
        check_aempty(1'b0);
        // Read one -> 1 entry left, aempty should still be 0
        read_and_check(8'h01);
        check_aempty(1'b0);
        // Read last -> empty, aempty should assert
        read_and_check(8'h02);
        check_empty(1'b1);
        check_aempty(1'b1);

        // ============================================
        // Additional corner: verify aempty with single entry
        // ============================================
        $display("Test: aempty_single_entry");
        write_fifo(8'h10);
        wait_sync();
        // With 1 entry, aempty should be 0 (EMPTY_DP=0)
        check_aempty(1'b0);
        read_and_check(8'h10);
        // Now empty, aempty should be 1
        check_aempty(1'b1);

        // All tests passed
        $display("PASS: [REQ_READ]");
        $finish;
    end

endmodule
