// Testbench for REQ_CLOCK_DOMAIN_SYNC
// Verifies Gray-coded pointer synchronization across clock domains
module tb_REQ_CLOCK_DOMAIN_SYNC;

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

    // Task: write one word (drives on negedge to avoid races)
    task automatic write_word(input [W-1:0] data);
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 0;
    endtask

    // Task: read one word (samples on negedge to avoid races)
    task automatic read_word(output [W-1:0] data);
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        data = rd_data;
        rd_en = 0;
    endtask

    // Task: wait for write-to-read synchronization
    // The write pointer must propagate through 2-stage synchronizer
    // to the read domain. We wait enough read clock cycles.
    task automatic sync_wr_to_rd();
        repeat(30) @(posedge rd_clk);
    endtask

    // Task: wait for read-to-write synchronization
    // The read pointer must propagate through 2-stage synchronizer
    // to the write domain.
    task automatic sync_rd_to_wr();
        repeat(30) @(posedge wr_clk);
    endtask

    // Task: wait for full bidirectional synchronization
    task automatic sync_both();
        repeat(30) @(posedge rd_clk);
        repeat(30) @(posedge wr_clk);
    endtask

    // Main test sequence
    initial begin
        reg [W-1:0] readback_data;
        reg [W-1:0] expected_data;
        integer i;
        integer wr_ptr_expected;
        integer rd_ptr_expected;
        
        $display("Starting REQ_CLOCK_DOMAIN_SYNC tests...");
        
        // Initialize expected pointers
        wr_ptr_expected = 0;
        rd_ptr_expected = 0;
        
        // Reset the DUT
        reset_dut();
        
        // Verify reset state: FIFO should be empty
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] After reset, empty should be high");
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] After reset, full should be low");
        end
        
        // ============================================
        // Scenario 1: read_pointer_pending
        // Description: Write data, then read it back.
        // The read pointer should synchronize to the write domain
        // and the write pointer should synchronize to the read domain.
        // ============================================
        $display("Test: read_pointer_pending");
        
        // Write 3 words
        for (i = 0; i < 3; i = i + 1) begin
            write_word(8'hA0 + i);
            wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
        end
        
        // Wait for write pointer to synchronize to read domain
        sync_wr_to_rd();
        
        // Verify empty is deasserted (data is available)
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_pending: empty should be low after writes and sync");
        end
        
        // Read back 3 words
        for (i = 0; i < 3; i = i + 1) begin
            read_word(readback_data);
            expected_data = 8'hA0 + i;
            if (readback_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_pending: Data mismatch at i=%0d. Expected %h, got %h", 
                       i, expected_data, readback_data);
            end
            rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        end
        
        // Wait for read pointer to synchronize to write domain
        sync_rd_to_wr();
        
        // Verify empty after reading all
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_pending: FIFO should be empty after reading all data");
        end
        
        $display("PASS: read_pointer_pending");
        
        // ============================================
        // Scenario 2: read_pointer_aligned
        // Description: Write and read exactly DP words,
        // bringing pointers back to alignment.
        // ============================================
        $display("Test: read_pointer_aligned");
        
        // Write DP words
        for (i = 0; i < DP; i = i + 1) begin
            write_word(8'hB0 + i);
            wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
        end
        
        // Wait for synchronization
        sync_wr_to_rd();
        
        // Verify full (wrote DP words, none read)
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_aligned: FIFO should be full after writing DP words");
        end
        
        // Read DP words
        for (i = 0; i < DP; i = i + 1) begin
            read_word(readback_data);
            expected_data = 8'hB0 + i;
            if (readback_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_aligned: Data mismatch at i=%0d. Expected %h, got %h", 
                       i, expected_data, readback_data);
            end
            rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        end
        
        // Wait for synchronization
        sync_rd_to_wr();
        
        // After reading DP words, pointers should be aligned (both at same position)
        // FIFO should be empty
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read_pointer_aligned: FIFO should be empty when pointers aligned");
        end
        
        $display("PASS: read_pointer_aligned");
        
        // ============================================
        // Scenario 3: write_pointer_pending
        // Description: Write data until full,
        // verify that write pointer synchronization works
        // when there is pending data to be read.
        // ============================================
        $display("Test: write_pointer_pending");
        
        // Write DP words to fill the FIFO
        for (i = 0; i < DP; i = i + 1) begin
            write_word(8'hC0 + i);
            wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
        end
        
        // Wait for synchronization
        sync_wr_to_rd();
        
        // FIFO should be full
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_pending: FIFO should be full after writing DP words");
        end
        
        // Read one word to make space
        read_word(readback_data);
        expected_data = 8'hC0;
        if (readback_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_pending: Data mismatch. Expected %h, got %h", 
                   expected_data, readback_data);
        end
        rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        
        // Wait for read pointer to synchronize to write domain
        // so write domain sees the freed space
        sync_rd_to_wr();
        
        // Now write one more word (should succeed since we freed one slot)
        write_word(8'hD0);
        wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
        
        // Wait for write pointer to synchronize to read domain
        sync_wr_to_rd();
        
        // Read back remaining words (C1, C2, C3, D0)
        for (i = 1; i < DP; i = i + 1) begin
            read_word(readback_data);
            expected_data = 8'hC0 + i;
            if (readback_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_pending: Data mismatch at i=%0d. Expected %h, got %h", 
                       i, expected_data, readback_data);
            end
            rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        end
        
        // Read the last word (D0)
        read_word(readback_data);
        expected_data = 8'hD0;
        if (readback_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_pending: Data mismatch for last word. Expected %h, got %h", 
                   expected_data, readback_data);
        end
        rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        
        // Wait for synchronization
        sync_rd_to_wr();
        
        // FIFO should be empty
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_pending: FIFO should be empty after reading all data");
        end
        
        $display("PASS: write_pointer_pending");
        
        // ============================================
        // Scenario 4: write_pointer_aligned
        // Description: Fill FIFO completely, then read completely.
        // Pointers wrap around and align again.
        // ============================================
        $display("Test: write_pointer_aligned");
        
        // Write DP words to fill
        for (i = 0; i < DP; i = i + 1) begin
            write_word(8'hE0 + i);
            wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
        end
        
        // Wait for synchronization
        sync_wr_to_rd();
        
        // Verify full
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_aligned: FIFO should be full");
        end
        
        // Read all DP words
        for (i = 0; i < DP; i = i + 1) begin
            read_word(readback_data);
            expected_data = 8'hE0 + i;
            if (readback_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_aligned: Data mismatch at i=%0d. Expected %h, got %h", 
                       i, expected_data, readback_data);
            end
            rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        end
        
        // Wait for synchronization
        sync_rd_to_wr();
        
        // FIFO should be empty and pointers aligned
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write_pointer_aligned: FIFO should be empty after reading all data");
        end
        
        $display("PASS: write_pointer_aligned");
        
        // ============================================
        // Additional corner case: Wrap-around test
        // Write more than DP words to test pointer wrap-around
        // ============================================
        $display("Test: pointer_wraparound");
        
        // Reset to start fresh
        reset_dut();
        wr_ptr_expected = 0;
        rd_ptr_expected = 0;
        
        // Write 2 words
        write_word(8'h10);
        wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
        write_word(8'h11);
        wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
        
        // Wait for synchronization
        sync_wr_to_rd();
        
        // Read one
        read_word(readback_data);
        if (readback_data !== 8'h10) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] pointer_wraparound: Data mismatch. Expected 10, got %h", readback_data);
        end
        rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        
        // Wait for read pointer to sync to write domain
        sync_rd_to_wr();
        
        // Write more (now we have space)
        write_word(8'h12);
        wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
        write_word(8'h13);
        wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
        write_word(8'h14);
        wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
        
        // Wait for synchronization
        sync_wr_to_rd();
        
        // Read remaining
        read_word(readback_data);
        if (readback_data !== 8'h11) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] pointer_wraparound: Data mismatch. Expected 11, got %h", readback_data);
        end
        rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        
        read_word(readback_data);
        if (readback_data !== 8'h12) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] pointer_wraparound: Data mismatch. Expected 12, got %h", readback_data);
        end
        rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        
        read_word(readback_data);
        if (readback_data !== 8'h13) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] pointer_wraparound: Data mismatch. Expected 13, got %h", readback_data);
        end
        rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        
        read_word(readback_data);
        if (readback_data !== 8'h14) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] pointer_wraparound: Data mismatch. Expected 14, got %h", readback_data);
        end
        rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        
        // Wait for synchronization
        sync_rd_to_wr();
        
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] pointer_wraparound: FIFO should be empty");
        end
        
        $display("PASS: pointer_wraparound");
        
        // ============================================
        // Additional corner case: Almost full and almost empty
        // Verify that afull and aempty signals work correctly
        // with synchronized pointers
        // ============================================
        $display("Test: almost_full_empty_sync");
        
        reset_dut();
        wr_ptr_expected = 0;
        rd_ptr_expected = 0;
        
        // Write DP-1 words (should trigger afull)
        for (i = 0; i < DP-1; i = i + 1) begin
            write_word(8'h50 + i);
            wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
        end
        
        // Wait for synchronization
        sync_wr_to_rd();
        
        // Should be almost full (DP-1 out of DP)
        if (afull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] almost_full_empty_sync: afull should be high with DP-1 words");
        end
        
        // Write one more to make full
        write_word(8'h50 + (DP-1));
        wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
        
        sync_wr_to_rd();
        
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] almost_full_empty_sync: full should be high");
        end
        
        // Read one word
        read_word(readback_data);
        if (readback_data !== 8'h50) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] almost_full_empty_sync: Data mismatch. Expected 50, got %h", readback_data);
        end
        rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        
        sync_rd_to_wr();
        sync_wr_to_rd();
        
        // Should be almost full again (DP-1 words now)
        if (afull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] almost_full_empty_sync: afull should be high after reading one from full");
        end
        
        // Read until almost empty (1 word left)
        for (i = 1; i < DP-1; i = i + 1) begin
            read_word(readback_data);
            expected_data = 8'h50 + i;
            if (readback_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] almost_full_empty_sync: Data mismatch at i=%0d. Expected %h, got %h", 
                       i, expected_data, readback_data);
            end
            rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        end
        
        sync_rd_to_wr();
        sync_wr_to_rd();
        
        // Should be almost empty (1 word left)
        if (aempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] almost_full_empty_sync: aempty should be high with 1 word left");
        end
        
        // Read last word
        read_word(readback_data);
        expected_data = 8'h50 + (DP-1);
        if (readback_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] almost_full_empty_sync: Data mismatch. Expected %h, got %h", 
                   expected_data, readback_data);
        end
        rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        
        sync_rd_to_wr();
        
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] almost_full_empty_sync: FIFO should be empty");
        end
        
        $display("PASS: almost_full_empty_sync");
        
        // ============================================
        // Additional corner case: Continuous write/read with different clock rates
        // to stress synchronization
        // ============================================
        $display("Test: continuous_async_stress");
        
        reset_dut();
        wr_ptr_expected = 0;
        rd_ptr_expected = 0;
        
        // Write 2 words
        write_word(8'hAA);
        wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
        write_word(8'hBB);
        wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
        
        // Wait for synchronization
        sync_wr_to_rd();
        
        // Verify not empty
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] continuous_async_stress: empty should be low after writes");
        end
        
        // Read them back
        read_word(readback_data);
        if (readback_data !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] continuous_async_stress: Data mismatch. Expected AA, got %h", readback_data);
        end
        rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        
        read_word(readback_data);
        if (readback_data !== 8'hBB) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] continuous_async_stress: Data mismatch. Expected BB, got %h", readback_data);
        end
        rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
        
        sync_rd_to_wr();
        
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] continuous_async_stress: FIFO should be empty");
        end
        
        $display("PASS: continuous_async_stress");
        
        // ============================================
        // Additional corner case: Verify Gray code pointer synchronization
        // by filling FIFO, reading, and checking data integrity
        // across multiple wrap-around cycles
        // ============================================
        $display("Test: multi_wraparound_sync");
        
        reset_dut();
        wr_ptr_expected = 0;
        rd_ptr_expected = 0;
        
        // Perform multiple fill-and-drain cycles
        // This stresses the Gray code pointer synchronization
        // as pointers wrap around multiple times
        for (i = 0; i < 3; i = i + 1) begin
            integer j;
            reg [W-1:0] base_data;
            base_data = 8'h20 + (i * 16);
            
            // Write DP words
            for (j = 0; j < DP; j = j + 1) begin
                write_word(base_data + j);
                wr_ptr_expected = (wr_ptr_expected + 1) % (2*DP);
            end
            
            // Wait for synchronization
            sync_wr_to_rd();
            
            // Verify full
            if (full !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] multi_wraparound_sync: FIFO should be full in cycle %0d", i);
            end
            
            // Read DP words
            for (j = 0; j < DP; j = j + 1) begin
                read_word(readback_data);
                expected_data = base_data + j;
                if (readback_data !== expected_data) begin
                    $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] multi_wraparound_sync: Data mismatch cycle %0d j=%0d. Expected %h, got %h", 
                           i, j, expected_data, readback_data);
                end
                rd_ptr_expected = (rd_ptr_expected + 1) % (2*DP);
            end
            
            // Wait for synchronization
            sync_rd_to_wr();
            
            // Verify empty
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] multi_wraparound_sync: FIFO should be empty in cycle %0d", i);
            end
        end
        
        $display("PASS: multi_wraparound_sync");
        
        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_CLOCK_DOMAIN_SYNC]");
        $finish;
    end

endmodule
