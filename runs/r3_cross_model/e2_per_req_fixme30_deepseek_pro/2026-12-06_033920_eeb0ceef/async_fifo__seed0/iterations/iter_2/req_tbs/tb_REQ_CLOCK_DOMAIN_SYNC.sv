// Testbench for async_fifo: REQ_CLOCK_DOMAIN_SYNC
// Verifies Gray-coded pointer synchronization across clock domains
// and conversion back to binary.

`timescale 1ns / 1ps

module tb_REQ_CLOCK_DOMAIN_SYNC;

    // DUT parameters (matching default values from specification)
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    localparam AW = (DP == 2)   ? 1 : 
                    (DP == 4)   ? 2 :
                    (DP == 8)   ? 3 :
                    (DP == 16)  ? 4 :
                    (DP == 32)  ? 5 :
                    (DP == 64)  ? 6 :
                    (DP == 128) ? 7 :
                    (DP == 256) ? 8 : 0;

    // Clock periods
    localparam WR_CLK_PERIOD = 10;
    localparam RD_CLK_PERIOD = 13; // Different period to exercise async behavior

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

    // Expected state tracking
    logic [W-1:0] expected_fifo [0:DP-1];
    logic [AW:0] expected_wr_ptr; // binary write pointer (extended for count)
    logic [AW:0] expected_rd_ptr; // binary read pointer (extended for count)

    // Helper function: binary to Gray code
    function automatic logic [AW:0] bin2gray(input logic [AW:0] bin);
        return bin ^ (bin >> 1);
    endfunction

    // Helper function: Gray to binary
    function automatic logic [AW:0] gray2bin(input logic [AW:0] gray);
        logic [AW:0] bin;
        integer i;
        bin[AW] = gray[AW];
        for (i = AW-1; i >= 0; i--) begin
            bin[i] = bin[i+1] ^ gray[i];
        end
        return bin;
    endfunction

    // Task: apply write reset
    task automatic apply_wr_reset();
        @(negedge wr_clk);
        wr_reset_n = 0;
        wr_en = 0;
        wr_data = '0;
        @(negedge wr_clk);
        wr_reset_n = 1;
        @(negedge wr_clk);
    endtask

    // Task: apply read reset
    task automatic apply_rd_reset();
        @(negedge rd_clk);
        rd_reset_n = 0;
        rd_en = 0;
        @(negedge rd_clk);
        rd_reset_n = 1;
        @(negedge rd_clk);
    endtask

    // Task: perform a write operation
    // Drives wr_en and wr_data on negedge, deasserts on next negedge
    task automatic do_write(input logic [W-1:0] data);
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 0;
        // Update expected state: write to current pointer location, then increment
        expected_fifo[expected_wr_ptr[AW-1:0]] = data;
        expected_wr_ptr = expected_wr_ptr + 1;
    endtask

    // Task: perform a read operation
    // For RD_FAST=1, rd_data is combinational and reflects mem[rd_ptr].
    // When rd_en is asserted, the DUT samples rd_en on the next posedge
    // (or negedge depending on implementation) and increments rd_ptr.
    // We must sample rd_data BEFORE the DUT processes the read.
    // Strategy: assert rd_en on negedge, sample rd_data on the SAME negedge
    // (before DUT sees it), then wait one cycle and deassert.
    task automatic do_read(output logic [W-1:0] data);
        @(negedge rd_clk);
        rd_en = 1;
        // Sample immediately on this negedge before DUT processes rd_en
        // The DUT will see rd_en on the next clock edge and update rd_ptr
        data = rd_data;
        @(negedge rd_clk);
        rd_en = 0;
        // Update expected state: increment read pointer
        expected_rd_ptr = expected_rd_ptr + 1;
    endtask

    // Task: wait for a number of write clock cycles
    task automatic wait_wr_cycles(input int n);
        repeat (n) @(negedge wr_clk);
    endtask

    // Task: wait for a number of read clock cycles
    task automatic wait_rd_cycles(input int n);
        repeat (n) @(negedge rd_clk);
    endtask

    // Task: check that DUT outputs match expected state after synchronization
    task automatic check_synchronization();
        logic [AW:0] expected_gray_wr_ptr;
        logic [AW:0] expected_gray_rd_ptr;
        logic [AW:0] sync_wr_ptr_bin;
        logic [AW:0] sync_rd_ptr_bin;
        logic [AW:0] dut_wr_cnt;
        logic [AW:0] dut_rd_cnt;
        logic [AW:0] wr_cnt_expected;
        logic [AW:0] rd_cnt_expected;

        // Allow time for synchronization to propagate
        // Wait enough cycles in both domains for double-flop sync
        wait_wr_cycles(4);
        wait_rd_cycles(4);

        // Read internal DUT signals via hierarchical paths
        expected_gray_wr_ptr = bin2gray(expected_wr_ptr);
        expected_gray_rd_ptr = bin2gray(expected_rd_ptr);

        // Check write-side synchronized read pointer
        sync_rd_ptr_bin = gray2bin(dut.sync_rd_ptr_1);
        if (sync_rd_ptr_bin !== expected_rd_ptr) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Write-side synchronized read pointer mismatch. Expected %0d, got %0d",
                   expected_rd_ptr, sync_rd_ptr_bin);
        end

        // Check read-side synchronized write pointer
        sync_wr_ptr_bin = gray2bin(dut.sync_wr_ptr_1);
        if (sync_wr_ptr_bin !== expected_wr_ptr) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read-side synchronized write pointer mismatch. Expected %0d, got %0d",
                   expected_wr_ptr, sync_wr_ptr_bin);
        end

        // Check Gray code conversion on write side
        if (dut.grey_wr_ptr !== expected_gray_wr_ptr) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Write Gray pointer mismatch. Expected %b, got %b",
                   expected_gray_wr_ptr, dut.grey_wr_ptr);
        end

        // Check Gray code conversion on read side
        if (dut.grey_rd_ptr !== expected_gray_rd_ptr) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read Gray pointer mismatch. Expected %b, got %b",
                   expected_gray_rd_ptr, dut.grey_rd_ptr);
        end

        // Check write count calculation
        dut_wr_cnt = dut.wr_cnt;
        wr_cnt_expected = expected_wr_ptr - sync_rd_ptr_bin;
        if (dut_wr_cnt !== wr_cnt_expected) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Write count mismatch. Expected %0d, got %0d",
                   wr_cnt_expected, dut_wr_cnt);
        end

        // Check read count calculation
        dut_rd_cnt = dut.rd_cnt;
        rd_cnt_expected = sync_wr_ptr_bin - expected_rd_ptr;
        if (dut_rd_cnt !== rd_cnt_expected) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read count mismatch. Expected %0d, got %0d",
                   rd_cnt_expected, dut_rd_cnt);
        end
    endtask

    // Main test sequence
    initial begin
        logic [W-1:0] read_data;
        integer i;

        // Initialize expected state
        expected_wr_ptr = '0;
        expected_rd_ptr = '0;
        for (i = 0; i < DP; i++) begin
            expected_fifo[i] = '0;
        end

        // Initialize DUT inputs
        wr_en = 0;
        wr_data = '0;
        rd_en = 0;

        // Apply resets
        fork
            apply_wr_reset();
            apply_rd_reset();
        join

        // Verify reset state: pointers should be 0
        if (dut.wr_ptr !== '0) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Write pointer not zero after reset. Got %0d", dut.wr_ptr);
        end
        if (dut.rd_ptr !== '0) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read pointer not zero after reset. Got %0d", dut.rd_ptr);
        end
        if (dut.grey_wr_ptr !== bin2gray('0)) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Write Gray pointer not zero after reset.");
        end
        if (dut.grey_rd_ptr !== bin2gray('0)) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read Gray pointer not zero after reset.");
        end

        $display("Reset state verified.");

        // Scenario 1: read_pointer_pending
        // Write data, then read it back, verifying pointer synchronization
        $display("Test: read_pointer_pending");
        for (i = 0; i < DP; i++) begin
            do_write(i + 1); // Write values 1,2,3,4
        end

        // Check synchronization after writes
        check_synchronization();

        // Read back all data
        for (i = 0; i < DP; i++) begin
            do_read(read_data);
            if (read_data !== expected_fifo[i]) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch at index %0d. Expected %0d, got %0d",
                       i, expected_fifo[i], read_data);
            end
        end

        // Check synchronization after reads
        check_synchronization();

        $display("read_pointer_pending scenario passed.");

        // Scenario 2: read_pointer_aligned
        // Write and read simultaneously to keep pointers aligned
        $display("Test: read_pointer_aligned");
        // Reset again to start fresh
        fork
            apply_wr_reset();
            apply_rd_reset();
        join

        // Re-initialize expected state
        expected_wr_ptr = '0;
        expected_rd_ptr = '0;
        for (i = 0; i < DP; i++) begin
            expected_fifo[i] = '0;
        end

        // Write one element, then read it back immediately
        do_write(8'hAA);
        // Wait for write to propagate
        wait_rd_cycles(3);
        do_read(read_data);
        if (read_data !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Aligned read data mismatch. Expected 0xAA, got 0x%0h", read_data);
        end

        // Check synchronization when pointers are aligned (both at 1)
        check_synchronization();

        // Write and read multiple times to keep pointers moving together
        for (i = 0; i < DP*2; i++) begin
            do_write(i[W-1:0]);
            wait_rd_cycles(2);
            do_read(read_data);
            if (read_data !== i[W-1:0]) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Aligned streaming data mismatch. Expected %0d, got %0d",
                       i, read_data);
            end
        end

        check_synchronization();
        $display("read_pointer_aligned scenario passed.");

        // Scenario 3: write_pointer_pending
        // Write data, let read pointer catch up partially, verify sync
        $display("Test: write_pointer_pending");
        fork
            apply_wr_reset();
            apply_rd_reset();
        join

        // Re-initialize expected state
        expected_wr_ptr = '0;
        expected_rd_ptr = '0;
        for (i = 0; i < DP; i++) begin
            expected_fifo[i] = '0;
        end

        // Write multiple elements
        for (i = 0; i < DP; i++) begin
            do_write(i + 10);
        end

        // Read only half
        for (i = 0; i < DP/2; i++) begin
            do_read(read_data);
            if (read_data !== expected_fifo[i]) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Partial read data mismatch. Expected %0d, got %0d",
                       expected_fifo[i], read_data);
            end
        end

        // Check synchronization with write pointer ahead of read pointer
        check_synchronization();

        // Read remaining
        for (i = DP/2; i < DP; i++) begin
            do_read(read_data);
            if (read_data !== expected_fifo[i]) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Remaining read data mismatch. Expected %0d, got %0d",
                       expected_fifo[i], read_data);
            end
        end

        check_synchronization();
        $display("write_pointer_pending scenario passed.");

        // Scenario 4: Full FIFO synchronization
        $display("Test: Full FIFO pointer synchronization");
        fork
            apply_wr_reset();
            apply_rd_reset();
        join

        expected_wr_ptr = '0;
        expected_rd_ptr = '0;
        for (i = 0; i < DP; i++) begin
            expected_fifo[i] = '0;
        end

        // Fill FIFO completely
        for (i = 0; i < DP; i++) begin
            do_write(i + 100);
        end

        // Verify full condition and pointer sync
        wait_wr_cycles(3);
        if (!full) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be full but full signal is not asserted.");
        end
        check_synchronization();

        // Read one element
        do_read(read_data);
        if (read_data !== expected_fifo[0]) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Full FIFO read data mismatch.");
        end

        // Check that full deasserts
        wait_wr_cycles(3);
        if (full) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be full after read.");
        end
        check_synchronization();

        $display("Full FIFO synchronization passed.");

        // Scenario 5: Empty FIFO synchronization
        $display("Test: Empty FIFO pointer synchronization");
        fork
            apply_wr_reset();
            apply_rd_reset();
        join

        expected_wr_ptr = '0;
        expected_rd_ptr = '0;
        for (i = 0; i < DP; i++) begin
            expected_fifo[i] = '0;
        end

        // Verify empty condition
        wait_rd_cycles(3);
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be empty after reset.");
        end
        check_synchronization();

        // Write one element
        do_write(8'h5A);
        wait_rd_cycles(3);
        if (empty) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be empty after write.");
        end
        check_synchronization();

        // Read it back
        do_read(read_data);
        if (read_data !== 8'h5A) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Empty FIFO read data mismatch.");
        end
        wait_rd_cycles(3);
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be empty after reading last element.");
        end
        check_synchronization();

        $display("Empty FIFO synchronization passed.");

        // Scenario 6: Wrap-around pointer synchronization
        $display("Test: Wrap-around pointer synchronization");
        fork
            apply_wr_reset();
            apply_rd_reset();
        join

        expected_wr_ptr = '0;
        expected_rd_ptr = '0;
        for (i = 0; i < DP; i++) begin
            expected_fifo[i] = '0;
        end

        // Write and read enough to cause pointer wrap-around
        // DP=4, so after 4 writes pointer wraps
        for (i = 0; i < DP*3; i++) begin
            do_write(i + 200);
            wait_rd_cycles(2);
            do_read(read_data);
            if (read_data !== (i + 200)) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Wrap-around data mismatch at iteration %0d. Expected %0d, got %0d",
                       i, i+200, read_data);
            end
            // Check sync periodically
            if ((i % DP) == (DP-1)) begin
                check_synchronization();
            end
        end

        check_synchronization();
        $display("Wrap-around synchronization passed.");

        // Scenario 7: Almost full and almost empty synchronization
        $display("Test: Almost full/empty with pointer synchronization");
        fork
            apply_wr_reset();
            apply_rd_reset();
        join

        expected_wr_ptr = '0;
        expected_rd_ptr = '0;
        for (i = 0; i < DP; i++) begin
            expected_fifo[i] = '0;
        end

        // Write DP-1 elements (should trigger afull)
        for (i = 0; i < DP-1; i++) begin
            do_write(i + 50);
        end
        wait_wr_cycles(3);
        if (!afull) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] afull should be asserted when FIFO is almost full.");
        end
        check_synchronization();

        // Write one more to make it full
        do_write(8'hFF);
        wait_wr_cycles(3);
        if (!full) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be full.");
        end
        check_synchronization();

        // Read one element (should trigger aempty if threshold is 1)
        do_read(read_data);
        wait_rd_cycles(3);
        check_synchronization();

        // Read remaining until almost empty
        for (i = 0; i < DP-2; i++) begin
            do_read(read_data);
        end
        wait_rd_cycles(3);
        if (!aempty) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] aempty should be asserted when FIFO is almost empty.");
        end
        check_synchronization();

        // Read last element
        do_read(read_data);
        wait_rd_cycles(3);
        if (!empty) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be empty.");
        end
        check_synchronization();

        $display("Almost full/empty synchronization passed.");

        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_CLOCK_DOMAIN_SYNC]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Testbench timeout - simulation did not complete.");
    end

endmodule
