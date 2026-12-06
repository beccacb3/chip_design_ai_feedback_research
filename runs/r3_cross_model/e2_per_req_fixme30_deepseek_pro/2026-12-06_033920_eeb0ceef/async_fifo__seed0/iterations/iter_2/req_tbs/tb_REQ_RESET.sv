// Testbench for async_fifo: REQ_RESET verification
// Verifies active-low reset behavior for write and read domains

`timescale 1ns / 1ps

module tb_REQ_RESET;

    // DUT parameters (matching defaults from specification)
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

    // DUT signals
    logic                    wr_clk;
    logic                    wr_reset_n;
    logic                    wr_en;
    logic [W-1:0]            wr_data;
    logic                    full;
    logic                    afull;
    logic                    rd_clk;
    logic                    rd_reset_n;
    logic                    rd_en;
    logic                    empty;
    logic                    aempty;
    logic [W-1:0]            rd_data;

    // Clock generation
    // Write clock: 100MHz (10ns period)
    always #5 wr_clk = ~wr_clk;
    // Read clock: 75MHz (13.33ns period) - different frequency for async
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

    // Number of clock cycles to wait for cross-domain synchronization
    // Two-stage synchronizer needs at least 2 cycles in destination domain,
    // plus margin for clock phase differences
    localparam SYNC_WAIT_CYCLES = 10;

    // Task: Apply write reset
    task automatic apply_write_reset();
        @(negedge wr_clk);
        wr_reset_n = 1'b0;
        wr_en = 1'b0;
        wr_data = '0;
        repeat (3) @(negedge wr_clk);
    endtask

    // Task: Release write reset
    task automatic release_write_reset();
        @(negedge wr_clk);
        wr_reset_n = 1'b1;
        repeat (2) @(negedge wr_clk);
    endtask

    // Task: Apply read reset
    task automatic apply_read_reset();
        @(negedge rd_clk);
        rd_reset_n = 1'b0;
        rd_en = 1'b0;
        repeat (3) @(negedge rd_clk);
    endtask

    // Task: Release read reset
    task automatic release_read_reset();
        @(negedge rd_clk);
        rd_reset_n = 1'b1;
        repeat (2) @(negedge rd_clk);
    endtask

    // Task: Apply both resets simultaneously
    task automatic apply_both_resets();
        fork
            begin
                @(negedge wr_clk);
                wr_reset_n = 1'b0;
                wr_en = 1'b0;
                wr_data = '0;
                repeat (3) @(negedge wr_clk);
            end
            begin
                @(negedge rd_clk);
                rd_reset_n = 1'b0;
                rd_en = 1'b0;
                repeat (3) @(negedge rd_clk);
            end
        join
    endtask

    // Task: Release both resets
    task automatic release_both_resets();
        fork
            begin
                @(negedge wr_clk);
                wr_reset_n = 1'b1;
                repeat (2) @(negedge wr_clk);
            end
            begin
                @(negedge rd_clk);
                rd_reset_n = 1'b1;
                repeat (2) @(negedge rd_clk);
            end
        join
    endtask

    // Task: Wait for N write clock cycles
    task automatic wait_wr_cycles(int n);
        repeat (n) @(negedge wr_clk);
    endtask

    // Task: Wait for N read clock cycles
    task automatic wait_rd_cycles(int n);
        repeat (n) @(negedge rd_clk);
    endtask

    // Task: Wait for cross-domain synchronization to settle
    // After any reset or pointer change, both domains need time
    // for the two-stage synchronizers to propagate new pointer values
    task automatic wait_sync_settle();
        wait_wr_cycles(SYNC_WAIT_CYCLES);
        wait_rd_cycles(SYNC_WAIT_CYCLES);
    endtask

    // Task: Write one word to FIFO
    task automatic write_word(input logic [W-1:0] data);
        @(negedge wr_clk);
        wr_en = 1'b1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 1'b0;
        wr_data = '0;
    endtask

    // Task: Read one word from FIFO, return data
    task automatic read_word(output logic [W-1:0] data);
        @(negedge rd_clk);
        rd_en = 1'b1;
        @(negedge rd_clk);
        data = rd_data;
        rd_en = 1'b0;
    endtask

    // Task: Check write domain reset state (while reset is asserted)
    // These signals are in the write domain and should reflect reset immediately
    task automatic check_write_reset_state();
        // After write reset, full should be 0, afull should be 0
        // (FIFO is empty after reset, not full)
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] Write reset: full should be 0, got %b", full);
        end
        if (afull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] Write reset: afull should be 0, got %b", afull);
        end
    endtask

    // Task: Check read domain reset state (while reset is asserted)
    // These signals are in the read domain and should reflect reset immediately
    task automatic check_read_reset_state();
        // After read reset, empty should be 1, aempty should be 1
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] Read reset: empty should be 1, got %b", empty);
        end
        if (aempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] Read reset: aempty should be 1, got %b", aempty);
        end
    endtask

    // Task: Check both domains after both resets released and synchronized
    // This should only be called after BOTH domains have been reset and
    // sufficient synchronization time has elapsed
    task automatic check_both_released_state();
        // After both resets released and synchronized, FIFO should be empty
        // empty = 1, aempty = 1, full = 0, afull = 0
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] Both released: empty should be 1, got %b", empty);
        end
        if (aempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] Both released: aempty should be 1, got %b", aempty);
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] Both released: full should be 0, got %b", full);
        end
        if (afull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] Both released: afull should be 0, got %b", afull);
        end
    endtask

    // Task: Check write domain outputs after write reset and synchronization
    // After write-only reset, write domain outputs should reflect reset state
    // Read domain outputs depend on synchronized write pointer and may not be empty
    task automatic check_write_domain_after_reset();
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] Write domain after reset: full should be 0, got %b", full);
        end
        if (afull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] Write domain after reset: afull should be 0, got %b", afull);
        end
    endtask

    // Task: Check read domain outputs after read reset and synchronization
    // After read-only reset, read domain outputs should reflect reset state
    task automatic check_read_domain_after_reset();
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] Read domain after reset: empty should be 1, got %b", empty);
        end
        if (aempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] Read domain after reset: aempty should be 1, got %b", aempty);
        end
    endtask

    // Task: Verify FIFO functional after reset (write then read)
    task automatic verify_post_reset_functionality();
        logic [W-1:0] test_data;
        logic [W-1:0] read_back;
        
        test_data = 8'hA5;
        
        // Write one word
        write_word(test_data);
        
        // Wait for synchronization
        wait_sync_settle();
        
        // Check empty deasserted after write
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] Post-reset: empty should be 0 after write, got %b", empty);
        end
        
        // Read the word back
        read_word(read_back);
        
        // Check data matches
        if (read_back !== test_data) begin
            $fatal(1, "FAIL: [REQ_RESET] Post-reset: read data mismatch. Expected %h, got %h", test_data, read_back);
        end
        
        // Check empty reasserted after read
        wait_rd_cycles(5);
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] Post-reset: empty should be 1 after read, got %b", empty);
        end
    endtask

    // ============================================
    // Main test sequence
    // ============================================
    initial begin
        // Initialize clocks
        wr_clk = 1'b0;
        rd_clk = 1'b0;
        
        // Initialize control signals to inactive
        wr_reset_n = 1'b1;
        wr_en = 1'b0;
        wr_data = '0;
        rd_reset_n = 1'b1;
        rd_en = 1'b0;
        
        // Apply global reset first to initialize all internal state
        // Both domains must be reset before any outputs are valid
        apply_both_resets();
        release_both_resets();
        
        // Wait for synchronization after global reset
        wait_sync_settle();
        
        $display("========================================");
        $display("TEST: REQ_RESET - Reset Verification");
        $display("========================================");
        
        // --------------------------------------------------
        // Scenario 1: Write reset only (read domain already initialized)
        // --------------------------------------------------
        $display("--- Scenario 1: Write reset only ---");
        
        // Apply write reset while read domain remains active
        apply_write_reset();
        
        // Check write domain reset state (while reset asserted)
        check_write_reset_state();
        
        // Release write reset
        release_write_reset();
        
        // Wait for synchronization - write domain reset propagates to read domain
        wait_sync_settle();
        
        // After write-only reset, write domain outputs should be reset
        check_write_domain_after_reset();
        
        // Read domain: the synchronized write pointer should now be 0
        // Since read pointer was also 0 (from global reset), FIFO should appear empty
        // But we need to verify this after full synchronization
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] Write reset only: empty should be 1 after sync, got %b", empty);
        end
        if (aempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] Write reset only: aempty should be 1 after sync, got %b", aempty);
        end
        
        $display("  Write reset scenario PASSED");
        
        // --------------------------------------------------
        // Scenario 2: Read reset only (write domain already initialized)
        // --------------------------------------------------
        $display("--- Scenario 2: Read reset only ---");
        
        // Apply read reset while write domain remains active
        apply_read_reset();
        
        // Check read domain reset state (while reset asserted)
        check_read_reset_state();
        
        // Release read reset
        release_read_reset();
        
        // Wait for synchronization - read domain reset propagates to write domain
        wait_sync_settle();
        
        // After read-only reset, read domain outputs should be reset
        check_read_domain_after_reset();
        
        // Write domain: the synchronized read pointer should now be 0
        // Since write pointer was also 0 (from global reset), FIFO should appear empty
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] Read reset only: full should be 0 after sync, got %b", full);
        end
        if (afull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] Read reset only: afull should be 0 after sync, got %b", afull);
        end
        
        $display("  Read reset scenario PASSED");
        
        // --------------------------------------------------
        // Scenario 3: Both resets simultaneously
        // --------------------------------------------------
        $display("--- Scenario 3: Both resets simultaneously ---");
        
        // Apply both resets at the same time
        apply_both_resets();
        
        // Check write domain reset state (while reset asserted)
        check_write_reset_state();
        
        // Check read domain reset state (while reset asserted)
        check_read_reset_state();
        
        // Release both resets
        release_both_resets();
        
        // Wait for synchronization
        wait_sync_settle();
        
        // Check both domains after both resets released
        check_both_released_state();
        
        $display("  Both resets scenario PASSED");
        
        // --------------------------------------------------
        // Scenario 4: Write reset while FIFO has data
        // --------------------------------------------------
        $display("--- Scenario 4: Write reset while FIFO has data ---");
        
        // First, write some data to fill FIFO partially
        write_word(8'h11);
        write_word(8'h22);
        
        // Wait for synchronization
        wait_sync_settle();
        
        // Verify FIFO is not empty
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] Pre-reset: empty should be 0 after writes, got %b", empty);
        end
        
        // Apply write reset
        apply_write_reset();
        
        // Check write domain reset state (while reset asserted)
        check_write_reset_state();
        
        // Release write reset
        release_write_reset();
        
        // Wait for synchronization
        wait_sync_settle();
        
        // After write reset, the write pointer is reset to 0
        // The read pointer still points to where it was (after 2 writes, rd_ptr=0 since we haven't read)
        // Since both pointers are at 0, FIFO should appear empty
        // The key check: full and afull should be 0 after write reset
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] Write reset with data: full should be 0, got %b", full);
        end
        if (afull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] Write reset with data: afull should be 0, got %b", afull);
        end
        
        // After write reset, the write pointer is 0, read pointer is 0
        // FIFO should appear empty from read domain perspective
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] Write reset with data: empty should be 1, got %b", empty);
        end
        if (aempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] Write reset with data: aempty should be 1, got %b", aempty);
        end
        
        $display("  Write reset with data scenario PASSED");
        
        // --------------------------------------------------
        // Scenario 5: Read reset while FIFO has data
        // --------------------------------------------------
        $display("--- Scenario 5: Read reset while FIFO has data ---");
        
        // Reset everything first to start clean
        apply_both_resets();
        release_both_resets();
        wait_sync_settle();
        
        // Write some data
        write_word(8'h33);
        write_word(8'h44);
        
        // Wait for synchronization
        wait_sync_settle();
        
        // Verify FIFO is not empty
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] Pre-read-reset: empty should be 0 after writes, got %b", empty);
        end
        
        // Apply read reset
        apply_read_reset();
        
        // Check read domain reset state (while reset asserted)
        check_read_reset_state();
        
        // Release read reset
        release_read_reset();
        
        // Wait for synchronization
        wait_sync_settle();
        
        // After read reset, the read pointer is reset to 0
        // The write pointer still points to where it was (after 2 writes, wr_ptr=2)
        // The FIFO should appear not empty (since write pointer > read pointer)
        // empty should be 0, aempty should be 0
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] Read reset with data: empty should be 0, got %b", empty);
        end
        if (aempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] Read reset with data: aempty should be 0, got %b", aempty);
        end
        
        // Write domain: should see the read pointer reset to 0
        // With wr_ptr=2 and rd_ptr=0, FIFO has 2 entries, not full
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] Read reset with data: full should be 0, got %b", full);
        end
        if (afull !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] Read reset with data: afull should be 0, got %b", afull);
        end
        
        $display("  Read reset with data scenario PASSED");
        
        // --------------------------------------------------
        // Scenario 6: Verify functionality after reset sequence
        // --------------------------------------------------
        $display("--- Scenario 6: Post-reset functionality check ---");
        
        // Apply both resets to start clean
        apply_both_resets();
        release_both_resets();
        wait_sync_settle();
        
        // Verify post-reset functionality
        verify_post_reset_functionality();
        
        $display("  Post-reset functionality check PASSED");
        
        // --------------------------------------------------
        // Scenario 7: Multiple reset assertions
        // --------------------------------------------------
        $display("--- Scenario 7: Multiple reset assertions ---");
        
        // Assert and release write reset multiple times
        for (int i = 0; i < 3; i++) begin
            apply_write_reset();
            check_write_reset_state();
            release_write_reset();
            wait_sync_settle();
            check_write_domain_after_reset();
        end
        
        // Assert and release read reset multiple times
        for (int i = 0; i < 3; i++) begin
            apply_read_reset();
            check_read_reset_state();
            release_read_reset();
            wait_sync_settle();
            check_read_domain_after_reset();
        end
        
        // Final state check after all resets
        wait_sync_settle();
        check_both_released_state();
        
        $display("  Multiple reset assertions scenario PASSED");
        
        // --------------------------------------------------
        // All tests passed
        // --------------------------------------------------
        $display("========================================");
        $display("PASS: [REQ_RESET]");
        $display("========================================");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_RESET] Simulation timeout - tests did not complete");
    end

endmodule
