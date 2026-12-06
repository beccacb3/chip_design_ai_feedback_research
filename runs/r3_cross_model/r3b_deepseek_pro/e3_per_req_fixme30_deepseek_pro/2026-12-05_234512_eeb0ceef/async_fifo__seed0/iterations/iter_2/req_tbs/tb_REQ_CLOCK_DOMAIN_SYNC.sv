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

    // DUT signals
    logic                   wr_clk;
    logic                   wr_reset_n;
    logic                   wr_en;
    logic [W-1:0]           wr_data;
    logic                   full;
    logic                   afull;
    logic                   rd_clk;
    logic                   rd_reset_n;
    logic                   rd_en;
    logic                   empty;
    logic                   aempty;
    logic [W-1:0]           rd_data;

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
    // Write clock: 100 MHz (10ns period)
    // Read clock: 75 MHz (13.333ns period) - asynchronous relationship
    localparam WR_CLK_PERIOD = 10;
    localparam RD_CLK_PERIOD = 13.333;

    initial wr_clk = 0;
    always #(WR_CLK_PERIOD/2) wr_clk = ~wr_clk;

    initial rd_clk = 0;
    always #(RD_CLK_PERIOD/2) rd_clk = ~rd_clk;

    // Expected state tracking
    logic [W-1:0] expected_mem [0:DP-1];
    logic [AW:0]  expected_wr_ptr;  // extra bit for full/empty detection
    logic [AW:0]  expected_rd_ptr;
    logic [W-1:0] expected_rd_data;
    logic         expected_full;
    logic         expected_empty;
    logic         expected_afull;
    logic         expected_aempty;

    // Helper function: binary to Gray code
    function automatic logic [AW:0] bin2gray(input logic [AW:0] bin);
        return bin ^ (bin >> 1);
    endfunction

    // Helper function: Gray code to binary
    function automatic logic [AW:0] gray2bin(input logic [AW:0] gray);
        logic [AW:0] bin;
        integer i;
        bin[AW] = gray[AW];
        for (i = AW-1; i >= 0; i--) begin
            bin[i] = bin[i+1] ^ gray[i];
        end
        return bin;
    endfunction

    // Task: wait for cross-domain synchronization to settle
    // After reset or pointer changes, synchronized pointers need time
    // to propagate through 2-stage synchronizers in both directions.
    // We wait a generous number of cycles in both domains to ensure
    // the synchronized pointers have stabilized.
    task automatic wait_sync_settle();
        // 2-stage sync in each direction: need at least 3-4 cycles per domain
        // plus margin for different clock frequencies and phase alignment.
        // Use 20 cycles in each domain to be safe.
        repeat(20) @(posedge wr_clk);
        repeat(20) @(posedge rd_clk);
    endtask

    // Task: reset both domains
    task automatic reset_all();
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        
        // Apply reset for several cycles in both domains
        repeat(5) @(posedge wr_clk);
        repeat(5) @(posedge rd_clk);
        
        wr_reset_n = 1;
        rd_reset_n = 1;
        
        // Wait for reset deassertion to propagate
        repeat(3) @(posedge wr_clk);
        repeat(3) @(posedge rd_clk);
        
        // Wait for cross-domain synchronization to settle
        wait_sync_settle();
        
        // Initialize expected state
        expected_wr_ptr = 0;
        expected_rd_ptr = 0;
        expected_full = 0;
        expected_empty = 1;
        expected_afull = 0;
        expected_aempty = 1;
        expected_rd_data = 0;
        for (int i = 0; i < DP; i++) begin
            expected_mem[i] = 0;
        end
    endtask

    // Task: write one word to FIFO
    task automatic do_write(input logic [W-1:0] data);
        // Wait until not full
        while (full) @(posedge wr_clk);
        
        @(negedge wr_clk);  // drive away from edge
        wr_en = 1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 0;
        
        // Update expected state
        expected_mem[expected_wr_ptr[AW-1:0]] = data;
        expected_wr_ptr = expected_wr_ptr + 1;
        
        // Update full/empty flags
        if (expected_wr_ptr[AW-1:0] == expected_rd_ptr[AW-1:0] && 
            expected_wr_ptr[AW] != expected_rd_ptr[AW]) begin
            expected_full = 1;
        end else begin
            expected_full = 0;
        end
        expected_empty = 0;
        
        // Update almost flags
        // afull: asserted when FIFO has DP-1 or more entries
        if (expected_wr_ptr - expected_rd_ptr >= FULL_DP - 1) begin
            expected_afull = 1;
        end else begin
            expected_afull = 0;
        end
        // aempty: asserted when FIFO has 1 or fewer entries
        if (expected_wr_ptr - expected_rd_ptr <= 1) begin
            expected_aempty = 1;
        end else begin
            expected_aempty = 0;
        end
    endtask

    // Task: read one word from FIFO
    task automatic do_read();
        // Wait until not empty
        while (empty) @(posedge rd_clk);
        
        @(negedge rd_clk);  // drive away from edge
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        
        // Update expected state
        expected_rd_data = expected_mem[expected_rd_ptr[AW-1:0]];
        expected_rd_ptr = expected_rd_ptr + 1;
        
        // Update full/empty flags
        expected_full = 0;
        if (expected_wr_ptr == expected_rd_ptr) begin
            expected_empty = 1;
        end else begin
            expected_empty = 0;
        end
        
        // Update almost flags
        if (expected_wr_ptr - expected_rd_ptr >= FULL_DP - 1) begin
            expected_afull = 1;
        end else begin
            expected_afull = 0;
        end
        if (expected_wr_ptr - expected_rd_ptr <= 1) begin
            expected_aempty = 1;
        end else begin
            expected_aempty = 0;
        end
    endtask

    // Task: check read data after read operation
    task automatic check_read_data();
        // Wait for read data to be valid (registered or combinational)
        // and for cross-domain synchronization
        repeat(5) @(posedge rd_clk);
        if (rd_data !== expected_rd_data) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch. Expected: %h, Got: %h", 
                   expected_rd_data, rd_data);
        end
    endtask

    // Task: check full/empty/afull/aempty flags
    // This task waits for cross-domain synchronization to settle
    // before checking flags that depend on synchronized pointers.
    task automatic check_flags();
        // Wait for cross-domain synchronization to settle
        wait_sync_settle();
        
        @(posedge wr_clk);
        #1; // small delay for combinational logic to settle
        if (full !== expected_full) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Full flag mismatch. Expected: %b, Got: %b", 
                   expected_full, full);
        end
        if (afull !== expected_afull) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Afull flag mismatch. Expected: %b, Got: %b", 
                   expected_afull, afull);
        end
        
        @(posedge rd_clk);
        #1;
        if (empty !== expected_empty) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Empty flag mismatch. Expected: %b, Got: %b", 
                   expected_empty, empty);
        end
        if (aempty !== expected_aempty) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Aempty flag mismatch. Expected: %b, Got: %b", 
                   expected_aempty, aempty);
        end
    endtask

    // Task: verify pointer synchronization by filling and emptying FIFO
    task automatic test_pointer_sync();
        integer i;
        logic [W-1:0] test_data;
        
        $display("INFO: [REQ_CLOCK_DOMAIN_SYNC] Starting pointer synchronization test...");
        
        // Scenario 1: read_pointer_pending - write data, then read it back
        // This verifies that the write pointer is correctly synchronized to read domain
        $display("INFO: [REQ_CLOCK_DOMAIN_SYNC] Test: read_pointer_pending");
        reset_all();
        check_flags();
        
        // Write 3 words
        for (i = 0; i < 3; i++) begin
            test_data = 8'hA0 + i;
            do_write(test_data);
            check_flags();
        end
        
        // Read back 3 words
        for (i = 0; i < 3; i++) begin
            do_read();
            check_read_data();
            check_flags();
        end
        
        // Scenario 2: read_pointer_aligned - write and read simultaneously
        // to verify pointers stay aligned across domains
        $display("INFO: [REQ_CLOCK_DOMAIN_SYNC] Test: read_pointer_aligned");
        reset_all();
        check_flags();
        
        // Write 2 words
        for (i = 0; i < 2; i++) begin
            test_data = 8'hB0 + i;
            do_write(test_data);
        end
        
        // Read 1 word, write 1 word (interleaved)
        fork
            begin
                do_read();
                check_read_data();
            end
            begin
                test_data = 8'hC0;
                do_write(test_data);
            end
        join
        
        check_flags();
        
        // Read remaining
        do_read();
        check_read_data();
        check_flags();
        
        // Scenario 3: write_pointer_pending - fill FIFO completely
        // to verify write pointer synchronization to read domain
        $display("INFO: [REQ_CLOCK_DOMAIN_SYNC] Test: write_pointer_pending");
        reset_all();
        check_flags();
        
        // Fill FIFO completely (DP=4)
        for (i = 0; i < DP; i++) begin
            test_data = 8'hD0 + i;
            do_write(test_data);
            check_flags();
        end
        
        // Verify full is asserted
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be full after writing DP words");
        end
        
        // Read all words back
        for (i = 0; i < DP; i++) begin
            do_read();
            check_read_data();
            check_flags();
        end
        
        // Verify empty is asserted
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be empty after reading all words");
        end
        
        // Scenario 4: write_pointer_aligned - continuous write/read cycle
        // to verify pointers remain synchronized over multiple cycles
        $display("INFO: [REQ_CLOCK_DOMAIN_SYNC] Test: write_pointer_aligned");
        reset_all();
        check_flags();
        
        // Perform multiple write-read cycles
        for (i = 0; i < 8; i++) begin
            test_data = 8'hE0 + (i % 256);
            do_write(test_data);
            do_read();
            check_read_data();
            check_flags();
        end
        
        // Scenario 5: Corner case - wrap-around pointer synchronization
        $display("INFO: [REQ_CLOCK_DOMAIN_SYNC] Test: pointer_wraparound");
        reset_all();
        check_flags();
        
        // Fill FIFO
        for (i = 0; i < DP; i++) begin
            test_data = 8'hF0 + i;
            do_write(test_data);
        end
        
        // Empty FIFO
        for (i = 0; i < DP; i++) begin
            do_read();
            check_read_data();
        end
        
        // Fill again (pointers should wrap around)
        for (i = 0; i < DP; i++) begin
            test_data = 8'h10 + i;
            do_write(test_data);
            check_flags();
        end
        
        // Read again
        for (i = 0; i < DP; i++) begin
            do_read();
            check_read_data();
            check_flags();
        end
        
        // Scenario 6: Almost full and almost empty verification
        $display("INFO: [REQ_CLOCK_DOMAIN_SYNC] Test: almost_full_empty");
        reset_all();
        check_flags();
        
        // Write DP-1 words (should assert afull)
        for (i = 0; i < DP-1; i++) begin
            test_data = 8'h20 + i;
            do_write(test_data);
            check_flags();
        end
        
        if (afull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Afull should be asserted when FIFO has DP-1 words");
        end
        
        // Write one more (should assert full)
        test_data = 8'h30;
        do_write(test_data);
        check_flags();
        
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Full should be asserted when FIFO has DP words");
        end
        
        // Read until 1 word left (should assert aempty)
        for (i = 0; i < DP-1; i++) begin
            do_read();
            check_read_data();
            check_flags();
        end
        
        if (aempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Aempty should be asserted when FIFO has 1 word");
        end
        
        // Read last word (should assert empty)
        do_read();
        check_read_data();
        check_flags();
        
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Empty should be asserted when FIFO has 0 words");
        end
        
        // Scenario 7: Stress test with random data and varying timing
        $display("INFO: [REQ_CLOCK_DOMAIN_SYNC] Test: stress_random");
        reset_all();
        check_flags();
        
        for (i = 0; i < 20; i++) begin
            // Random write or read based on conditions
            if (!$isunknown(full) && !full && (i % 3 != 0)) begin
                test_data = $random & 8'hFF;
                do_write(test_data);
            end
            if (!$isunknown(empty) && !empty && (i % 2 == 0)) begin
                do_read();
                check_read_data();
            end
            check_flags();
        end
        
        // Drain FIFO
        while (!empty) begin
            do_read();
            check_read_data();
            check_flags();
        end
        
        $display("INFO: [REQ_CLOCK_DOMAIN_SYNC] All pointer synchronization tests completed successfully.");
    endtask

    // Main test sequence
    initial begin
        $display("============================================================");
        $display("INFO: Starting REQ_CLOCK_DOMAIN_SYNC testbench");
        $display("============================================================");
        
        // Initialize signals
        wr_reset_n = 0;
        rd_reset_n = 0;
        wr_en = 0;
        rd_en = 0;
        wr_data = 0;
        
        // Wait for clocks to stabilize
        repeat(10) @(posedge wr_clk);
        repeat(10) @(posedge rd_clk);
        
        // Run pointer synchronization tests
        test_pointer_sync();
        
        // All tests passed
        $display("============================================================");
        $display("PASS: [REQ_CLOCK_DOMAIN_SYNC]");
        $display("ALL TESTS PASSED");
        $display("============================================================");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Testbench timeout - simulation did not complete");
    end

endmodule
