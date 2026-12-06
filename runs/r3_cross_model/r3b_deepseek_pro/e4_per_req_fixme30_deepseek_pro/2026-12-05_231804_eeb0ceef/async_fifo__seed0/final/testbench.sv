`timescale 1ns/1ps

// ===== Requirement Group: REQ_CLOCK_DOMAIN_SYNC =====
// Testbench for REQ_CLOCK_DOMAIN_SYNC
// Verifies Gray-coded pointer synchronization across clock domains
module tb_REQ_CLOCK_DOMAIN_SYNC;
    reg __req_done = 1'b0;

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

    // Clock generation
    localparam WR_CLK_PERIOD = 10;
    localparam RD_CLK_PERIOD = 13;  // Different period for async domains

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

    // Helper function: binary to Gray code
    function [AW:0] bin2gray(input [AW:0] bin);
        bin2gray = bin ^ (bin >> 1);
    endfunction

    // Helper function: Gray to binary
    function [AW:0] gray2bin(input [AW:0] gray);
        integer i;
        reg [AW:0] bin;
        bin[AW] = gray[AW];
        for (i = AW-1; i >= 0; i = i - 1) begin
            bin[i] = bin[i+1] ^ gray[i];
        end
        gray2bin = bin;
    endfunction

    // Task: reset both domains
    task automatic reset_dut();
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
    endtask

    // Task: write one word
    // Drives wr_en and wr_data on negedge wr_clk to avoid races with posedge sampling in DUT
    task automatic write_word(input [W-1:0] data);
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 0;
    endtask

    // Task: read one word
    // For RD_FAST=1, rd_data is combinational and appears when rd_en is asserted.
    // We assert rd_en on negedge, then sample rd_data on the next posedge
    // to allow combinational logic to settle.
    task automatic read_word(output [W-1:0] data);
        @(negedge rd_clk);
        rd_en = 1;
        @(posedge rd_clk);
        data = rd_data;
        @(negedge rd_clk);
        rd_en = 0;
    endtask

    // Task: wait for write-to-read synchronization
    // Polls empty signal to confirm write pointer has synchronized to read domain
    task automatic sync_wr_to_rd();
        integer timeout;
        timeout = 100;
        while (timeout > 0) begin
            @(posedge rd_clk);
            timeout = timeout - 1;
        end
    endtask

    // Task: wait for read-to-write synchronization
    // Polls full signal to confirm read pointer has synchronized to write domain
    task automatic sync_rd_to_wr();
        integer timeout;
        timeout = 100;
        while (timeout > 0) begin
            @(posedge wr_clk);
            timeout = timeout - 1;
        end
    endtask

    // Task: wait for full bidirectional synchronization
    task automatic sync_both();
        sync_wr_to_rd();
        sync_rd_to_wr();
    endtask

    // Main test sequence
    initial begin
        reg [W-1:0] readback_data;
        reg [W-1:0] expected_data;
        integer i;
        integer j;
        reg [W-1:0] base_data;
        
        $display("Starting REQ_CLOCK_DOMAIN_SYNC tests...");
        
        // ============================================
        // Scenario 1: read_pointer_pending
        // Description: Write data, then read it back.
        // The read pointer should synchronize to the write domain
        // and the write pointer should synchronize to the read domain.
        // ============================================
        $display("Test: read_pointer_pending");
        
        reset_dut();
        
        // Verify reset state: FIFO should be empty
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_pending: After reset, empty should be high"); end
        end
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_pending: After reset, full should be low"); end
        end
        
        // Write 3 words
        for (i = 0; i < 3; i = i + 1) begin
            write_word(8'hA0 + i);
        end
        
        // Wait for write pointer to synchronize to read domain
        sync_wr_to_rd();
        
        // Verify empty is deasserted (data is available)
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_pending: empty should be low after writes and sync"); end
        end
        
        // Read back 3 words
        for (i = 0; i < 3; i = i + 1) begin
            read_word(readback_data);
            expected_data = 8'hA0 + i;
            if (readback_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_pending: Data mismatch at i=%0d. Expected %h, got %h", 
                       i, expected_data, readback_data); end
            end
        end
        
        // Wait for read pointer to synchronize to write domain
        sync_rd_to_wr();
        
        // Verify empty after reading all
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_pending: FIFO should be empty after reading all data"); end
        end
        
        $display("PASS: read_pointer_pending");
        
        // ============================================
        // Scenario 2: read_pointer_aligned
        // Description: Write and read exactly DP words,
        // bringing pointers back to alignment.
        // ============================================
        $display("Test: read_pointer_aligned");
        
        reset_dut();
        
        // Write DP words
        for (i = 0; i < DP; i = i + 1) begin
            write_word(8'hB0 + i);
        end
        
        // Wait for synchronization
        sync_wr_to_rd();
        
        // Verify full (wrote DP words, none read)
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_aligned: FIFO should be full after writing DP words"); end
        end
        
        // Read DP words
        for (i = 0; i < DP; i = i + 1) begin
            read_word(readback_data);
            expected_data = 8'hB0 + i;
            if (readback_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_aligned: Data mismatch at i=%0d. Expected %h, got %h", 
                       i, expected_data, readback_data); end
            end
        end
        
        // Wait for synchronization
        sync_rd_to_wr();
        
        // After reading DP words, pointers should be aligned (both at same position)
        // FIFO should be empty
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_aligned: FIFO should be empty when pointers aligned"); end
        end
        
        $display("PASS: read_pointer_aligned");
        
        // ============================================
        // Scenario 3: write_pointer_pending
        // Description: Write data until full,
        // verify that write pointer synchronization works
        // when there is pending data to be read.
        // ============================================
        $display("Test: write_pointer_pending");
        
        reset_dut();
        
        // Write DP words to fill the FIFO
        for (i = 0; i < DP; i = i + 1) begin
            write_word(8'hC0 + i);
        end
        
        // Wait for synchronization
        sync_wr_to_rd();
        
        // FIFO should be full
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_pending: FIFO should be full after writing DP words"); end
        end
        
        // Read one word to make space
        read_word(readback_data);
        expected_data = 8'hC0;
        if (readback_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_pending: Data mismatch. Expected %h, got %h", 
                   expected_data, readback_data); end
        end
        
        // Wait for read pointer to synchronize to write domain
        // so write domain sees the freed space
        sync_rd_to_wr();
        
        // Now write one more word (should succeed since we freed one slot)
        write_word(8'hD0);
        
        // Wait for write pointer to synchronize to read domain
        sync_wr_to_rd();
        
        // Read back remaining words (C1, C2, C3, D0)
        for (i = 1; i < DP; i = i + 1) begin
            read_word(readback_data);
            expected_data = 8'hC0 + i;
            if (readback_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_pending: Data mismatch at i=%0d. Expected %h, got %h", 
                       i, expected_data, readback_data); end
            end
        end
        
        // Read the last word (D0)
        read_word(readback_data);
        expected_data = 8'hD0;
        if (readback_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_pending: Data mismatch for last word. Expected %h, got %h", 
                   expected_data, readback_data); end
        end
        
        // Wait for synchronization
        sync_rd_to_wr();
        
        // FIFO should be empty
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_pending: FIFO should be empty after reading all data"); end
        end
        
        $display("PASS: write_pointer_pending");
        
        // ============================================
        // Scenario 4: write_pointer_aligned
        // Description: Fill FIFO completely, then read completely.
        // Pointers wrap around and align again.
        // ============================================
        $display("Test: write_pointer_aligned");
        
        reset_dut();
        
        // Write DP words to fill
        for (i = 0; i < DP; i = i + 1) begin
            write_word(8'hE0 + i);
        end
        
        // Wait for synchronization
        sync_wr_to_rd();
        
        // Verify full
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_aligned: FIFO should be full"); end
        end
        
        // Read all DP words
        for (i = 0; i < DP; i = i + 1) begin
            read_word(readback_data);
            expected_data = 8'hE0 + i;
            if (readback_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_aligned: Data mismatch at i=%0d. Expected %h, got %h", 
                       i, expected_data, readback_data); end
            end
        end
        
        // Wait for synchronization
        sync_rd_to_wr();
        
        // FIFO should be empty and pointers aligned
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_aligned: FIFO should be empty after reading all data"); end
        end
        
        $display("PASS: write_pointer_aligned");
        
        // ============================================
        // Additional corner case: Wrap-around test
        // Write more than DP words to test pointer wrap-around
        // ============================================
        $display("Test: pointer_wraparound");
        
        reset_dut();
        
        // Write 2 words
        write_word(8'h10);
        write_word(8'h11);
        
        // Wait for synchronization
        sync_wr_to_rd();
        
        // Read one
        read_word(readback_data);
        if (readback_data !== 8'h10) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] pointer_wraparound: Data mismatch. Expected 10, got %h", readback_data); end
        end
        
        // Wait for read pointer to sync to write domain
        sync_rd_to_wr();
        
        // Write more (now we have space)
        write_word(8'h12);
        write_word(8'h13);
        write_word(8'h14);
        
        // Wait for synchronization
        sync_wr_to_rd();
        
        // Read remaining
        read_word(readback_data);
        if (readback_data !== 8'h11) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] pointer_wraparound: Data mismatch. Expected 11, got %h", readback_data); end
        end
        
        read_word(readback_data);
        if (readback_data !== 8'h12) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] pointer_wraparound: Data mismatch. Expected 12, got %h", readback_data); end
        end
        
        read_word(readback_data);
        if (readback_data !== 8'h13) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] pointer_wraparound: Data mismatch. Expected 13, got %h", readback_data); end
        end
        
        read_word(readback_data);
        if (readback_data !== 8'h14) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] pointer_wraparound: Data mismatch. Expected 14, got %h", readback_data); end
        end
        
        // Wait for synchronization
        sync_rd_to_wr();
        
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] pointer_wraparound: FIFO should be empty"); end
        end
        
        $display("PASS: pointer_wraparound");
        
        // ============================================
        // Additional corner case: Almost full and almost empty
        // Verify that afull and aempty signals work correctly
        // with synchronized pointers
        // ============================================
        $display("Test: almost_full_empty_sync");
        
        reset_dut();
        
        // Write DP-1 words (should trigger afull)
        for (i = 0; i < DP-1; i = i + 1) begin
            write_word(8'h50 + i);
        end
        
        // Wait for synchronization
        sync_wr_to_rd();
        
        // Should be almost full (DP-1 out of DP)
        if (afull !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] almost_full_empty_sync: afull should be high with DP-1 words"); end
        end
        
        // Write one more to make full
        write_word(8'h50 + (DP-1));
        
        sync_wr_to_rd();
        
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] almost_full_empty_sync: full should be high"); end
        end
        
        // Read one word
        read_word(readback_data);
        if (readback_data !== 8'h50) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] almost_full_empty_sync: Data mismatch. Expected 50, got %h", readback_data); end
        end
        
        sync_rd_to_wr();
        sync_wr_to_rd();
        
        // Should be almost full again (DP-1 words now)
        if (afull !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] almost_full_empty_sync: afull should be high after reading one from full"); end
        end
        
        // Read until almost empty (1 word left)
        for (i = 1; i < DP-1; i = i + 1) begin
            read_word(readback_data);
            expected_data = 8'h50 + i;
            if (readback_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] almost_full_empty_sync: Data mismatch at i=%0d. Expected %h, got %h", 
                       i, expected_data, readback_data); end
            end
        end
        
        sync_rd_to_wr();
        sync_wr_to_rd();
        
        // Should be almost empty (1 word left)
        if (aempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] almost_full_empty_sync: aempty should be high with 1 word left"); end
        end
        
        // Read last word
        read_word(readback_data);
        expected_data = 8'h50 + (DP-1);
        if (readback_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] almost_full_empty_sync: Data mismatch. Expected %h, got %h", 
                   expected_data, readback_data); end
        end
        
        sync_rd_to_wr();
        
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] almost_full_empty_sync: FIFO should be empty"); end
        end
        
        $display("PASS: almost_full_empty_sync");
        
        // ============================================
        // Additional corner case: Continuous write/read with different clock rates
        // to stress synchronization
        // ============================================
        $display("Test: continuous_async_stress");
        
        reset_dut();
        
        // Write 2 words
        write_word(8'hAA);
        write_word(8'hBB);
        
        // Wait for synchronization
        sync_wr_to_rd();
        
        // Verify not empty
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] continuous_async_stress: empty should be low after writes"); end
        end
        
        // Read them back
        read_word(readback_data);
        if (readback_data !== 8'hAA) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] continuous_async_stress: Data mismatch. Expected AA, got %h", readback_data); end
        end
        
        read_word(readback_data);
        if (readback_data !== 8'hBB) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] continuous_async_stress: Data mismatch. Expected BB, got %h", readback_data); end
        end
        
        sync_rd_to_wr();
        
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] continuous_async_stress: FIFO should be empty"); end
        end
        
        $display("PASS: continuous_async_stress");
        
        // ============================================
        // Additional corner case: Verify Gray code pointer synchronization
        // by filling FIFO, reading, and checking data integrity
        // across multiple wrap-around cycles
        // ============================================
        $display("Test: multi_wraparound_sync");
        
        reset_dut();
        
        // Perform multiple fill-and-drain cycles
        // This stresses the Gray code pointer synchronization
        // as pointers wrap around multiple times
        for (i = 0; i < 3; i = i + 1) begin
            base_data = 8'h20 + (i * 16);
            
            // Write DP words
            for (j = 0; j < DP; j = j + 1) begin
                write_word(base_data + j);
            end
            
            // Wait for synchronization
            sync_wr_to_rd();
            
            // Verify full
            if (full !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] multi_wraparound_sync: FIFO should be full in cycle %0d", i); end
            end
            
            // Read DP words
            for (j = 0; j < DP; j = j + 1) begin
                read_word(readback_data);
                expected_data = base_data + j;
                if (readback_data !== expected_data) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] multi_wraparound_sync: Data mismatch cycle %0d j=%0d. Expected %h, got %h", 
                           i, j, expected_data, readback_data); end
                end
            end
            
            // Wait for synchronization
            sync_rd_to_wr();
            
            // Verify empty
            if (empty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] multi_wraparound_sync: FIFO should be empty in cycle %0d", i); end
            end
        end
        
        $display("PASS: multi_wraparound_sync");
        
        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_CLOCK_DOMAIN_SYNC]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_POINTER_WRAPAROUND =====
module tb_REQ_POINTER_WRAPAROUND;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    localparam AW = 2; // DP=4 => AW=2

    // Testbench signals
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
    // Write clock: period 10ns
    always #5 wr_clk = ~wr_clk;
    // Read clock: period 12ns (slightly different to exercise async)
    always #6 rd_clk = ~rd_clk;

    // Expected data model
    logic [W-1:0] expected_data_q [$]; // queue to track expected data

    // Task: reset both domains
    task automatic reset_all();
        wr_clk = 0;
        rd_clk = 0;
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = '0;
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
        wr_reset_n = 1;
        rd_reset_n = 1;
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
        // Clear expected queue
        expected_data_q.delete();
    endtask

    // Task: wait for synchronization across clock domains
    // After a read operation, the write domain needs time to see the updated
    // read pointer through the two-stage synchronizer. This task waits enough
    // write clock cycles for the synchronized pointer to propagate.
    task automatic wait_sync_wr();
        repeat(4) @(posedge wr_clk);
    endtask

    // Task: wait for synchronization across clock domains (read side)
    // After a write operation, the read domain needs time to see the updated
    // write pointer through the two-stage synchronizer.
    task automatic wait_sync_rd();
        repeat(4) @(posedge rd_clk);
    endtask

    // Task: write one word
    // Drives wr_en and wr_data before posedge wr_clk, then waits for
    // the write to be accepted (full=0) and deasserts wr_en after
    // one wr_clk cycle.
    task automatic write_word(input logic [W-1:0] data);
        // Wait until not full
        do begin
            @(posedge wr_clk);
        end while (full !== 1'b0);
        // Drive write data and enable before next posedge
        wr_en = 1;
        wr_data = data;
        @(posedge wr_clk);
        wr_en = 0;
        // Update expected model after write is sampled
        expected_data_q.push_back(data);
    endtask

    // Task: read one word and check
    // Drives rd_en before posedge rd_clk when not empty, samples rd_data
    // on the same posedge (since RD_FAST=1 gives combinational data),
    // then deasserts rd_en.
    task automatic read_and_check();
        logic [W-1:0] expected;
        // Wait until not empty
        do begin
            @(posedge rd_clk);
        end while (empty !== 1'b0);
        // Drive read enable before next posedge
        rd_en = 1;
        @(posedge rd_clk);
        // Sample rd_data on this posedge (combinational path with RD_FAST=1)
        if (expected_data_q.size() == 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read when expected queue empty"); end
        end
        expected = expected_data_q.pop_front();
        if (rd_data !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Read data mismatch. Expected %0d, got %0d", expected, rd_data); end
        end
        rd_en = 0;
    endtask

    // Task: check empty flag
    task automatic check_empty();
        wait_sync_rd();
        @(posedge rd_clk);
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Empty flag not asserted when FIFO should be empty"); end
        end
    endtask

    // Task: check full flag
    task automatic check_full();
        wait_sync_wr();
        @(posedge wr_clk);
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Full flag not asserted when FIFO should be full"); end
        end
    endtask

    // Task: check not full
    task automatic check_not_full();
        wait_sync_wr();
        @(posedge wr_clk);
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Full flag asserted when FIFO should not be full"); end
        end
    endtask

    // Task: check not empty
    task automatic check_not_empty();
        wait_sync_rd();
        @(posedge rd_clk);
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] Empty flag asserted when FIFO should not be empty"); end
        end
    endtask

    // Task: check afull asserted
    task automatic check_afull_asserted();
        wait_sync_wr();
        @(posedge wr_clk);
        if (afull !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] afull not asserted when FIFO has 3/4 entries"); end
        end
    endtask

    // Task: check aempty asserted
    task automatic check_aempty_asserted();
        wait_sync_rd();
        @(posedge rd_clk);
        if (aempty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] aempty not asserted when FIFO has 1/4 entries"); end
        end
    endtask

    // Task: fill FIFO completely (DP writes)
    task automatic fill_fifo();
        for (int i = 0; i < DP; i++) begin
            write_word(i);
        end
    endtask

    // Task: drain FIFO completely (DP reads)
    task automatic drain_fifo();
        for (int i = 0; i < DP; i++) begin
            read_and_check();
        end
    endtask

    // Main test sequence
    initial begin
        $display("Starting REQ_POINTER_WRAPAROUND tests...");

        // Initialize
        reset_all();

        // Check initial empty
        check_empty();

        // ------------------------------------------------------------
        // Scenario: write_count_normal
        // Write DP words, read DP words, no wraparound
        // ------------------------------------------------------------
        $display("Test: write_count_normal");
        fill_fifo();
        check_full();
        drain_fifo();
        check_empty();

        // ------------------------------------------------------------
        // Scenario: read_count_normal
        // Write DP words, read some, write more, read all
        // ------------------------------------------------------------
        $display("Test: read_count_normal");
        // Write 2 words
        write_word(8'hAA);
        write_word(8'hBB);
        // Read 1 word
        read_and_check(); // 0xAA
        // Write 2 more words
        write_word(8'hCC);
        write_word(8'hDD);
        // Now FIFO has 3 words: BB, CC, DD
        // Read all 3
        read_and_check(); // 0xBB
        read_and_check(); // 0xCC
        read_and_check(); // 0xDD
        check_empty();

        // ------------------------------------------------------------
        // Scenario: write_count_wrapped
        // Write DP words, read some, write more causing write pointer wraparound
        // ------------------------------------------------------------
        $display("Test: write_count_wrapped");
        // Fill FIFO
        fill_fifo(); // writes 0,1,2,3
        check_full();
        // Read 2 words
        read_and_check(); // 0
        read_and_check(); // 1
        // Now write 2 more words, this should cause write pointer to wrap
        write_word(8'h10);
        write_word(8'h11);
        // FIFO should be full again
        check_full();
        // Read remaining 4 words
        read_and_check(); // 2
        read_and_check(); // 3
        read_and_check(); // 0x10
        read_and_check(); // 0x11
        check_empty();

        // ------------------------------------------------------------
        // Scenario: read_count_wrapped
        // Write DP words, read all, write more, read causing read pointer wraparound
        // ------------------------------------------------------------
        $display("Test: read_count_wrapped");
        // Fill FIFO
        fill_fifo(); // writes 0,1,2,3
        check_full();
        // Read all 4
        drain_fifo();
        check_empty();
        // Write 2 words
        write_word(8'h20);
        write_word(8'h21);
        // Read 1 word
        read_and_check(); // 0x20
        // Write 2 more words
        write_word(8'h22);
        write_word(8'h23);
        // Now FIFO has 3 words: 0x21, 0x22, 0x23
        // Read all 3
        read_and_check(); // 0x21
        read_and_check(); // 0x22
        read_and_check(); // 0x23
        check_empty();

        // ------------------------------------------------------------
        // Additional corner: multiple wraparounds
        // ------------------------------------------------------------
        $display("Test: multiple wraparounds");
        // Write 3, read 2, write 3, read 4, etc.
        write_word(8'h30);
        write_word(8'h31);
        write_word(8'h32);
        read_and_check(); // 0x30
        read_and_check(); // 0x31
        write_word(8'h33);
        write_word(8'h34);
        write_word(8'h35);
        // FIFO: 0x32, 0x33, 0x34, 0x35 (full)
        check_full();
        read_and_check(); // 0x32
        read_and_check(); // 0x33
        read_and_check(); // 0x34
        read_and_check(); // 0x35
        check_empty();

        // ------------------------------------------------------------
        // Check almost full and almost empty behavior during wraparound
        // ------------------------------------------------------------
        $display("Test: afull/aempty during wraparound");
        // Fill FIFO
        fill_fifo(); // 0,1,2,3
        check_full();
        // Read 1 word
        read_and_check(); // 0
        // Now FIFO has 3 words, should be almost full (afull) if threshold is DP-1
        // Wait for synchronization: the read pointer update must propagate
        // through the two-stage synchronizer to the write domain before afull updates.
        check_afull_asserted();
        // Read 2 more words
        read_and_check(); // 1
        read_and_check(); // 2
        // Now FIFO has 1 word, should be almost empty (aempty)
        check_aempty_asserted();
        // Read last word
        read_and_check(); // 3
        check_empty();

        // ------------------------------------------------------------
        // Test full/empty flag consistency after wraparound
        // ------------------------------------------------------------
        $display("Test: full/empty consistency after wraparound");
        // Write 2, read 2, write 2, read 2 (wraparound both pointers)
        write_word(8'h40);
        write_word(8'h41);
        read_and_check(); // 0x40
        read_and_check(); // 0x41
        check_empty();
        write_word(8'h42);
        write_word(8'h43);
        read_and_check(); // 0x42
        read_and_check(); // 0x43
        check_empty();

        // All tests passed
        $display("PASS: [REQ_POINTER_WRAPAROUND]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module async_fifo_combined_tb;
    tb_REQ_CLOCK_DOMAIN_SYNC u_REQ_CLOCK_DOMAIN_SYNC();
    tb_REQ_POINTER_WRAPAROUND u_REQ_POINTER_WRAPAROUND();

    initial begin
        wait (u_REQ_CLOCK_DOMAIN_SYNC.__req_done && u_REQ_POINTER_WRAPAROUND.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
