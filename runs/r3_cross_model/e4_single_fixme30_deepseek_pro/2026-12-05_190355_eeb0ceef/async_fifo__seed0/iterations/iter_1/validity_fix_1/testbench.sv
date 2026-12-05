// Self-checking testbench for async_fifo
// Covers all requirement groups: REQ_RESET, REQ_WRITE, REQ_READ, REQ_FULL_FLAGS,
// REQ_EMPTY_FLAGS, REQ_CLOCK_DOMAIN_SYNC, REQ_POINTER_WRAPAROUND, REQ_INDEPENDENT_OPERATION

`timescale 1ns / 1ps

module tb_async_fifo;

    // DUT parameters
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

    // Expected state tracking
    reg [W-1:0]     expected_mem [0:DP-1];
    reg [AW:0]      expected_wr_ptr;
    reg [AW:0]      expected_rd_ptr;
    reg [W-1:0]     expected_rd_data;
    reg             expected_full;
    reg             expected_empty;
    reg             expected_afull;
    reg             expected_aempty;

    // Clock generation
    always #5  wr_clk = ~wr_clk;   // 100 MHz
    always #8  rd_clk = ~rd_clk;   // 62.5 MHz (asymmetric to test async)

    // Task: Initialize all signals
    task init_signals();
        wr_clk = 0;
        rd_clk = 0;
        wr_reset_n = 1;
        rd_reset_n = 1;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
    endtask

    // Task: Reset write domain
    task reset_write_domain();
        @(negedge wr_clk);
        wr_reset_n = 0;
        @(negedge wr_clk);
        wr_reset_n = 1;
        @(negedge wr_clk);
        // After reset, expected state
        expected_wr_ptr = 0;
        expected_full = 0;
        expected_afull = 0;
        // Clear expected memory
        for (int i = 0; i < DP; i++) expected_mem[i] = 0;
    endtask

    // Task: Reset read domain
    task reset_read_domain();
        @(negedge rd_clk);
        rd_reset_n = 0;
        @(negedge rd_clk);
        rd_reset_n = 1;
        @(negedge rd_clk);
        expected_rd_ptr = 0;
        expected_empty = 1;
        expected_aempty = 1;
    endtask

    // Task: Wait for write-to-read synchronization (model delay)
    // The synchronized pointer appears after 2 rd_clk cycles (double-flop).
    // We wait 4 cycles to ensure stable sampling.
    task wait_wr_to_rd_sync();
        repeat(4) @(posedge rd_clk);
    endtask

    // Task: Wait for read-to-write synchronization
    task wait_rd_to_wr_sync();
        repeat(4) @(posedge wr_clk);
    endtask

    // Task: Perform a write operation
    task do_write(input [W-1:0] data);
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 0;
        // Update expected state
        if (!expected_full) begin
            expected_mem[expected_wr_ptr[AW-1:0]] = data;
            expected_wr_ptr = expected_wr_ptr + 1;
            // Update full/empty flags based on new occupancy
            update_expected_flags();
        end
    endtask

    // Task: Perform a read operation
    task do_read();
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        if (!expected_empty) begin
            expected_rd_data = expected_mem[expected_rd_ptr[AW-1:0]];
            expected_rd_ptr = expected_rd_ptr + 1;
            update_expected_flags();
        end
    endtask

    // Function to calculate occupancy
    function [AW:0] calc_occupancy();
        reg [AW:0] wr_ptr_bin, rd_ptr_bin;
        wr_ptr_bin = expected_wr_ptr;
        rd_ptr_bin = expected_rd_ptr;
        if (wr_ptr_bin >= rd_ptr_bin)
            calc_occupancy = wr_ptr_bin - rd_ptr_bin;
        else
            calc_occupancy = (1 << (AW+1)) - rd_ptr_bin + wr_ptr_bin;
    endfunction

    // Task: Update expected flags based on current pointers
    task update_expected_flags();
        reg [AW:0] occupancy;
        occupancy = calc_occupancy();
        expected_full = (occupancy == FULL_DP);
        expected_empty = (occupancy == EMPTY_DP);
        expected_afull = (occupancy >= FULL_DP - 1);
        expected_aempty = (occupancy <= 1);
    endtask

    // Task: Check DUT outputs against expected values after synchronization
    task check_outputs_synced(string test_name);
        // Wait for synchronization to settle
        wait_wr_to_rd_sync();
        wait_rd_to_wr_sync();
        // Sample at negedge to avoid races
        @(negedge wr_clk);
        @(negedge rd_clk);
        // Check full flag
        if (full !== expected_full) begin
            $fatal(1, "FAIL [REQ_FULL_FLAGS] %s: full mismatch. Expected %b, got %b", test_name, expected_full, full);
        end
        // Check empty flag
        if (empty !== expected_empty) begin
            $fatal(1, "FAIL [REQ_EMPTY_FLAGS] %s: empty mismatch. Expected %b, got %b", test_name, expected_empty, empty);
        end
        // Check afull flag
        if (afull !== expected_afull) begin
            $fatal(1, "FAIL [REQ_FULL_FLAGS] %s: afull mismatch. Expected %b, got %b", test_name, expected_afull, afull);
        end
        // Check aempty flag
        if (aempty !== expected_aempty) begin
            $fatal(1, "FAIL [REQ_EMPTY_FLAGS] %s: aempty mismatch. Expected %b, got %b", test_name, expected_aempty, aempty);
        end
    endtask

    // Task: Check outputs immediately (for post-reset checks before sync delay)
    task check_outputs_immediate(string test_name);
        @(negedge wr_clk);
        @(negedge rd_clk);
        // Check full flag
        if (full !== expected_full) begin
            $fatal(1, "FAIL [REQ_FULL_FLAGS] %s: full mismatch. Expected %b, got %b", test_name, expected_full, full);
        end
        // Check empty flag
        if (empty !== expected_empty) begin
            $fatal(1, "FAIL [REQ_EMPTY_FLAGS] %s: empty mismatch. Expected %b, got %b", test_name, expected_empty, empty);
        end
        // Check afull flag
        if (afull !== expected_afull) begin
            $fatal(1, "FAIL [REQ_FULL_FLAGS] %s: afull mismatch. Expected %b, got %b", test_name, expected_afull, afull);
        end
        // Check aempty flag
        if (aempty !== expected_aempty) begin
            $fatal(1, "FAIL [REQ_EMPTY_FLAGS] %s: aempty mismatch. Expected %b, got %b", test_name, expected_aempty, aempty);
        end
    endtask

    // Task: Check read data
    task check_read_data(string test_name);
        @(negedge rd_clk);
        if (rd_data !== expected_rd_data) begin
            $fatal(1, "FAIL [REQ_READ] %s: rd_data mismatch. Expected %h, got %h", test_name, expected_rd_data, rd_data);
        end
    endtask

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

    // Main test sequence
    initial begin
        init_signals();

        // ============================================
        // [REQ_RESET] Test reset behavior
        // ============================================
        $display("=== Testing REQ_RESET ===");
        // Apply resets
        reset_write_domain();
        reset_read_domain();
        // Check flags immediately after reset before synchronization delay
        // The combinational flags (afull, aempty) reflect current pointer state
        // which is 0 for both pointers after reset, so empty=1, aempty=1
        check_outputs_immediate("reset_both_immediate");
        if (empty !== 1) $fatal(1, "FAIL [REQ_RESET] After reset, empty should be 1");
        if (aempty !== 1) $fatal(1, "FAIL [REQ_RESET] After reset, aempty should be 1");
        if (full !== 0) $fatal(1, "FAIL [REQ_RESET] After reset, full should be 0");
        if (afull !== 0) $fatal(1, "FAIL [REQ_RESET] After reset, afull should be 0");
        // Also verify after synchronization settles
        check_outputs_synced("reset_both_synced");

        // ============================================
        // [REQ_WRITE] Test write operations
        // ============================================
        $display("=== Testing REQ_WRITE ===");
        // Write zero
        do_write(8'h00);
        check_outputs_synced("write_zero");
        // Write non-zero
        do_write(8'hAA);
        check_outputs_synced("write_nonzero");
        // Write disabled (wr_en=0) should not change state
        @(negedge wr_clk);
        wr_en = 0;
        wr_data = 8'hFF;
        @(negedge wr_clk);
        check_outputs_synced("write_disabled");
        // Write to last address (DP=4, addresses 0,1,2,3)
        do_write(8'hBB);
        do_write(8'hCC);
        // Now FIFO should be full
        check_outputs_synced("write_last_address");
        if (full !== 1) $fatal(1, "FAIL [REQ_FULL_FLAGS] FIFO should be full after 4 writes");

        // ============================================
        // [REQ_READ] Test read operations
        // ============================================
        $display("=== Testing REQ_READ ===");
        // Read first data (should be 0x00)
        do_read();
        check_read_data("read_zero");
        check_outputs_synced("read_zero");
        // Read non-zero
        do_read();
        check_read_data("read_nonzero");
        check_outputs_synced("read_nonzero");
        // Read disabled
        @(negedge rd_clk);
        rd_en = 0;
        @(negedge rd_clk);
        check_outputs_synced("read_disabled");
        // Read remaining
        do_read();
        check_read_data("read_third");
        do_read();
        check_read_data("read_last_address");
        // FIFO should be empty
        check_outputs_synced("read_all");
        if (empty !== 1) $fatal(1, "FAIL [REQ_EMPTY_FLAGS] FIFO should be empty after reading all");

        // ============================================
        // [REQ_FULL_FLAGS] and [REQ_EMPTY_FLAGS] detailed tests
        // ============================================
        $display("=== Testing REQ_FULL_FLAGS and REQ_EMPTY_FLAGS ===");
        // Reset to start fresh
        reset_write_domain();
        reset_read_domain();
        wait_wr_to_rd_sync();
        wait_rd_to_wr_sync();

        // Test almost full: write DP-1 = 3 entries
        do_write(8'h11);
        do_write(8'h22);
        do_write(8'h33);
        check_outputs_synced("almost_full");
        if (afull !== 1) $fatal(1, "FAIL [REQ_FULL_FLAGS] afull should be asserted when occupancy = DP-1");
        if (full !== 0) $fatal(1, "FAIL [REQ_FULL_FLAGS] full should not be asserted at DP-1");

        // Write one more to become full
        do_write(8'h44);
        check_outputs_synced("full_asserted");
        if (full !== 1) $fatal(1, "FAIL [REQ_FULL_FLAGS] full should be asserted at DP");
        if (afull !== 1) $fatal(1, "FAIL [REQ_FULL_FLAGS] afull should remain asserted at full");

        // Read one to deassert full
        do_read();
        check_outputs_synced("full_deasserted");
        if (full !== 0) $fatal(1, "FAIL [REQ_FULL_FLAGS] full should deassert after read");
        if (afull !== 1) $fatal(1, "FAIL [REQ_FULL_FLAGS] afull should remain at DP-1");

        // Read until almost empty (1 entry left)
        do_read();
        do_read();
        check_outputs_synced("almost_empty");
        if (aempty !== 1) $fatal(1, "FAIL [REQ_EMPTY_FLAGS] aempty should be asserted at occupancy=1");
        if (empty !== 0) $fatal(1, "FAIL [REQ_EMPTY_FLAGS] empty should not be asserted at occupancy=1");

        // Read last entry
        do_read();
        check_outputs_synced("empty_asserted");
        if (empty !== 1) $fatal(1, "FAIL [REQ_EMPTY_FLAGS] empty should be asserted at occupancy=0");
        if (aempty !== 1) $fatal(1, "FAIL [REQ_EMPTY_FLAGS] aempty should remain at empty");

        // ============================================
        // [REQ_POINTER_WRAPAROUND] Test wraparound
        // ============================================
        $display("=== Testing REQ_POINTER_WRAPAROUND ===");
        reset_write_domain();
        reset_read_domain();
        wait_wr_to_rd_sync();
        wait_rd_to_wr_sync();

        // Fill FIFO completely
        do_write(8'h01);
        do_write(8'h02);
        do_write(8'h03);
        do_write(8'h04);
        check_outputs_synced("wraparound_full");
        if (full !== 1) $fatal(1, "FAIL [REQ_POINTER_WRAPAROUND] FIFO should be full");

        // Read all
        do_read();
        do_read();
        do_read();
        do_read();
        check_outputs_synced("wraparound_empty");
        if (empty !== 1) $fatal(1, "FAIL [REQ_POINTER_WRAPAROUND] FIFO should be empty after reading all");

        // Write again to test wraparound
        do_write(8'h05);
        do_write(8'h06);
        check_outputs_synced("wraparound_write_again");
        // Read to verify data integrity after wraparound
        do_read();
        check_read_data("wraparound_read_05");
        do_read();
        check_read_data("wraparound_read_06");

        // ============================================
        // [REQ_CLOCK_DOMAIN_SYNC] Test synchronization
        // ============================================
        $display("=== Testing REQ_CLOCK_DOMAIN_SYNC ===");
        reset_write_domain();
        reset_read_domain();
        wait_wr_to_rd_sync();
        wait_rd_to_wr_sync();

        // Write data and check that read domain eventually sees it
        do_write(8'h77);
        // Wait for synchronization
        wait_wr_to_rd_sync();
        // Now read should be possible
        if (empty !== 0) $fatal(1, "FAIL [REQ_CLOCK_DOMAIN_SYNC] Read domain should see written data after sync");
        do_read();
        check_read_data("sync_read_77");

        // Test read pointer synchronization to write domain
        // Write until full, then read one, then write again
        do_write(8'h11);
        do_write(8'h22);
        do_write(8'h33);
        do_write(8'h44);
        check_outputs_synced("sync_full");
        if (full !== 1) $fatal(1, "FAIL [REQ_CLOCK_DOMAIN_SYNC] Should be full");
        do_read();
        wait_rd_to_wr_sync();
        // Now write domain should see space available
        check_outputs_synced("sync_not_full");
        if (full !== 0) $fatal(1, "FAIL [REQ_CLOCK_DOMAIN_SYNC] Write domain should see read pointer update");
        do_write(8'h55);
        check_outputs_synced("sync_write_after_read");

        // ============================================
        // [REQ_INDEPENDENT_OPERATION] Test independent read/write
        // ============================================
        $display("=== Testing REQ_INDEPENDENT_OPERATION ===");
        reset_write_domain();
        reset_read_domain();
        wait_wr_to_rd_sync();
        wait_rd_to_wr_sync();

        // Write only: write multiple entries without reading
        do_write(8'hA1);
        do_write(8'hA2);
        do_write(8'hA3);
        check_outputs_synced("write_only");
        if (afull !== 1) $fatal(1, "FAIL [REQ_INDEPENDENT_OPERATION] afull should be asserted during write-only");

        // Read only: read all without writing
        do_read();
        do_read();
        do_read();
        check_outputs_synced("read_only");
        if (empty !== 1) $fatal(1, "FAIL [REQ_INDEPENDENT_OPERATION] Should be empty after read-only");

        // Both enabled: interleave writes and reads
        fork
            begin
                // Write process
                do_write(8'hB1);
                do_write(8'hB2);
                do_write(8'hB3);
                do_write(8'hB4);
            end
            begin
                // Read process (with some delay to allow writes to happen)
                repeat(2) @(posedge rd_clk);
                do_read();
                do_read();
                do_read();
                do_read();
            end
        join
        check_outputs_synced("both_enabled");
        if (empty !== 1) $fatal(1, "FAIL [REQ_INDEPENDENT_OPERATION] Should be empty after both operations");

        // Both disabled: no operations should change state
        @(negedge wr_clk);
        wr_en = 0;
        @(negedge rd_clk);
        rd_en = 0;
        check_outputs_synced("both_disabled");

        // ============================================
        // Additional corner case: Write when full should be ignored
        // ============================================
        $display("=== Testing write when full ===");
        reset_write_domain();
        reset_read_domain();
        wait_wr_to_rd_sync();
        wait_rd_to_wr_sync();

        // Fill FIFO
        do_write(8'hC1);
        do_write(8'hC2);
        do_write(8'hC3);
        do_write(8'hC4);
        check_outputs_synced("full_for_write_test");
        if (full !== 1) $fatal(1, "FAIL [REQ_FULL_FLAGS] Should be full");

        // Attempt write when full
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = 8'hFF;
        @(negedge wr_clk);
        wr_en = 0;
        // State should not change
        check_outputs_synced("write_when_full");
        if (full !== 1) $fatal(1, "FAIL [REQ_FULL_FLAGS] Full should remain after attempted write");

        // Read to verify data integrity (should be original data, not 0xFF)
        do_read();
        check_read_data("read_after_full_write_attempt");
        if (rd_data !== 8'hC1) $fatal(1, "FAIL [REQ_WRITE] Data corrupted after write when full");

        // ============================================
        // Additional corner case: Read when empty should be ignored
        // ============================================
        $display("=== Testing read when empty ===");
        // Read remaining entries
        do_read();
        do_read();
        do_read();
        check_outputs_synced("empty_for_read_test");
        if (empty !== 1) $fatal(1, "FAIL [REQ_EMPTY_FLAGS] Should be empty");

        // Attempt read when empty
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        check_outputs_synced("read_when_empty");
        if (empty !== 1) $fatal(1, "FAIL [REQ_EMPTY_FLAGS] Empty should remain after attempted read");

        // ============================================
        // Test reset during operation
        // ============================================
        $display("=== Testing reset during operation ===");
        do_write(8'hD1);
        do_write(8'hD2);
        // Reset write domain only
        reset_write_domain();
        wait_wr_to_rd_sync();
        wait_rd_to_wr_sync();
        @(negedge wr_clk);
        @(negedge rd_clk);
        if (full !== 0) $fatal(1, "FAIL [REQ_RESET] Full should be 0 after write reset");
        // Reset read domain
        reset_read_domain();
        wait_rd_to_wr_sync();
        wait_wr_to_rd_sync();
        @(negedge rd_clk);
        @(negedge wr_clk);
        if (empty !== 1) $fatal(1, "FAIL [REQ_RESET] Empty should be 1 after read reset");

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: Simulation timeout - tests did not complete");
    end

endmodule
