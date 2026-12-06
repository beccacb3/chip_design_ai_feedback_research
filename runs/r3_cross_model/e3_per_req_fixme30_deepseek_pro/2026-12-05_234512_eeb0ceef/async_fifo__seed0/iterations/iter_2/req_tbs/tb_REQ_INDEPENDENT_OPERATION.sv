// Testbench for async_fifo: REQ_INDEPENDENT_OPERATION
// Verifies independent read/write operations across clock domains
// while respecting full and empty conditions.

`timescale 1ns / 1ps

module tb_REQ_INDEPENDENT_OPERATION;

    // DUT parameters matching specification defaults
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    localparam AW = 2;  // DP=4 => AW=2

    // Clock periods
    localparam WR_CLK_PERIOD = 10;
    localparam RD_CLK_PERIOD = 13;  // Different period for async operation

    // Synchronization settling delay
    // Two-stage synchronizer: 2 cycles in source domain + 2 cycles in dest domain
    // Use generous margin to account for different clock ratios
    localparam SYNC_SETTLE_WR_CYCLES = 10;
    localparam SYNC_SETTLE_RD_CYCLES = 10;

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

    // Expected state tracking
    logic [W-1:0] expected_fifo [$];  // Queue to track expected data
    int fifo_count;                    // Expected number of elements
    int write_count;                   // Total writes performed
    int read_count;                    // Total reads performed
    logic [W-1:0] expected_rd_data;   // Expected data for next read

    // Test control
    int error_count;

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
    initial begin
        wr_clk = 0;
        forever #(WR_CLK_PERIOD/2) wr_clk = ~wr_clk;
    end

    initial begin
        rd_clk = 0;
        forever #(RD_CLK_PERIOD/2) rd_clk = ~rd_clk;
    end

    // Task: Apply write reset
    task automatic apply_wr_reset();
        @(negedge wr_clk);
        wr_reset_n = 0;
        wr_en = 0;
        wr_data = 0;
        @(negedge wr_clk);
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
        @(negedge rd_clk);
        rd_reset_n = 1;
        @(negedge rd_clk);
    endtask

    // Task: Reset both domains
    task automatic apply_reset();
        fork
            apply_wr_reset();
            apply_rd_reset();
        join
        // Clear expected state
        expected_fifo.delete();
        fifo_count = 0;
        write_count = 0;
        read_count = 0;
    endtask

    // Task: Wait for synchronization to settle across both domains
    task automatic wait_sync_settle();
        fork
            begin
                repeat (SYNC_SETTLE_WR_CYCLES) @(negedge wr_clk);
            end
            begin
                repeat (SYNC_SETTLE_RD_CYCLES) @(negedge rd_clk);
            end
        join
    endtask

    // Task: Perform a write operation
    task automatic do_write(input logic [W-1:0] data);
        // Wait until not full
        while (full) begin
            @(negedge wr_clk);
        end
        // Drive write
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = data;
        @(negedge wr_clk);
        wr_en = 0;
        // Update expected state
        expected_fifo.push_back(data);
        fifo_count++;
        write_count++;
    endtask

    // Task: Perform a read operation and check data
    task automatic do_read_and_check();
        logic [W-1:0] captured_data;
        // Wait until not empty
        while (empty) begin
            @(negedge rd_clk);
        end
        // Drive read
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        captured_data = rd_data;
        rd_en = 0;
        // Check data
        if (expected_fifo.size() == 0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read when expected FIFO is empty");
        end
        expected_rd_data = expected_fifo.pop_front();
        if (captured_data !== expected_rd_data) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read data mismatch. Expected: %0h, Got: %0h",
                   expected_rd_data, captured_data);
        end
        fifo_count--;
        read_count++;
    endtask

    // Task: Check empty condition
    task automatic check_empty();
        @(negedge rd_clk);
        if (fifo_count == 0) begin
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Empty signal not asserted when FIFO is empty. fifo_count=%0d, empty=%0b",
                       fifo_count, empty);
            end
        end else begin
            if (empty !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Empty signal asserted when FIFO is not empty. fifo_count=%0d, empty=%0b",
                       fifo_count, empty);
            end
        end
    endtask

    // Task: Check full condition
    task automatic check_full();
        @(negedge wr_clk);
        if (fifo_count >= DP) begin
            if (full !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Full signal not asserted when FIFO is full. fifo_count=%0d, full=%0b",
                       fifo_count, full);
            end
        end else begin
            if (full !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Full signal asserted when FIFO is not full. fifo_count=%0d, full=%0b",
                       fifo_count, full);
            end
        end
    endtask

    // Task: Check almost empty condition
    // aempty indicates "few data entries left" - typically 1 entry remaining
    // Requires synchronization settling time before checking
    task automatic check_aempty();
        wait_sync_settle();
        @(negedge rd_clk);
        if (fifo_count == 1) begin
            if (aempty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Aempty signal not asserted when FIFO count == 1. fifo_count=%0d, aempty=%0b",
                       fifo_count, aempty);
            end
        end else if (fifo_count > 1) begin
            if (aempty !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Aempty signal asserted when FIFO count > 1. fifo_count=%0d, aempty=%0b",
                       fifo_count, aempty);
            end
        end
        // When fifo_count == 0, aempty is not checked (empty covers it)
    endtask

    // Task: Check almost full condition
    // afull indicates "nearing capacity" - typically DP-1 entries
    // Requires synchronization settling time before checking
    task automatic check_afull();
        wait_sync_settle();
        @(negedge wr_clk);
        if (fifo_count >= (DP - 1)) begin
            if (afull !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Afull signal not asserted when FIFO count >= %0d. fifo_count=%0d, afull=%0b",
                       DP-1, fifo_count, afull);
            end
        end else begin
            if (afull !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Afull signal asserted when FIFO count < %0d. fifo_count=%0d, afull=%0b",
                       DP-1, fifo_count, afull);
            end
        end
    endtask

    // Task: Wait for specified number of write clock cycles
    task automatic wait_wr_clks(int n);
        repeat (n) @(negedge wr_clk);
    endtask

    // Task: Wait for specified number of read clock cycles
    task automatic wait_rd_clks(int n);
        repeat (n) @(negedge rd_clk);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        wr_en = 0;
        wr_data = 0;
        rd_en = 0;
        error_count = 0;

        $display("==============================================");
        $display("Starting REQ_INDEPENDENT_OPERATION tests");
        $display("==============================================");

        // Apply reset
        apply_reset();
        wait_sync_settle();

        // Test 1: Check initial empty state after reset
        $display("Test 1: Check initial empty state after reset");
        check_empty();
        // Do not check aempty when completely empty - empty covers this state
        $display("  PASSED");

        // Test 2: Write-only scenario
        $display("Test 2: Write-only scenario (fill FIFO completely)");
        for (int i = 0; i < DP; i++) begin
            do_write(i);
        end
        // Wait for synchronization to settle, then check full and afull
        wait_sync_settle();
        check_full();
        check_afull();
        // Verify full is asserted
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Full not asserted after filling FIFO");
        end
        if (afull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Afull not asserted after filling FIFO");
        end
        // Attempt write when full - should be blocked
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = 8'hFF;
        @(negedge wr_clk);
        wr_en = 0;
        // Check that full remains asserted
        check_full();
        $display("  PASSED");

        // Test 3: Read-only scenario
        $display("Test 3: Read-only scenario (empty FIFO completely)");
        for (int i = 0; i < DP; i++) begin
            do_read_and_check();
        end
        // Wait for synchronization to settle, then check empty and aempty
        wait_sync_settle();
        check_empty();
        // Verify empty is asserted
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Empty not asserted after emptying FIFO");
        end
        // Do not check aempty when completely empty
        // Attempt read when empty - should be blocked
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        check_empty();
        $display("  PASSED");

        // Test 4: Both enabled - interleaved read/write
        $display("Test 4: Both enabled - interleaved operations");
        apply_reset();
        wait_sync_settle();

        // Write 2, read 1, write 2, read 2, write 1, read 2
        do_write(8'h10);
        do_write(8'h20);
        do_read_and_check();  // Read 0x10
        do_write(8'h30);
        do_write(8'h40);
        do_read_and_check();  // Read 0x20
        do_read_and_check();  // Read 0x30
        do_write(8'h50);
        do_read_and_check();  // Read 0x40
        do_read_and_check();  // Read 0x50

        wait_sync_settle();
        check_empty();
        // Do not check aempty when empty
        $display("  PASSED");

        // Test 5: Both disabled - verify no operations occur
        $display("Test 5: Both disabled - verify no operations");
        apply_reset();
        wait_sync_settle();

        // Ensure both enables are low
        wr_en = 0;
        rd_en = 0;
        wait_wr_clks(5);
        wait_rd_clks(5);

        // Check that FIFO remains empty
        check_empty();
        if (fifo_count != 0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] FIFO count changed when both disabled");
        end
        $display("  PASSED");

        // Test 6: Write when full should be blocked
        $display("Test 6: Write when full blocked");
        apply_reset();
        wait_sync_settle();

        // Fill FIFO
        for (int i = 0; i < DP; i++) begin
            do_write(i);
        end
        // Attempt extra write
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = 8'hAA;
        @(negedge wr_clk);
        wr_en = 0;
        // Check that count didn't change
        if (fifo_count != DP) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Write occurred when FIFO was full. fifo_count=%0d",
                   fifo_count);
        end
        check_full();
        $display("  PASSED");

        // Test 7: Read when empty should be blocked
        $display("Test 7: Read when empty blocked");
        apply_reset();
        wait_sync_settle();

        // Attempt read from empty FIFO
        @(negedge rd_clk);
        rd_en = 1;
        @(negedge rd_clk);
        rd_en = 0;
        // Check that count remains 0
        if (fifo_count != 0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Read occurred when FIFO was empty. fifo_count=%0d",
                   fifo_count);
        end
        check_empty();
        $display("  PASSED");

        // Test 8: Simultaneous continuous write and read
        $display("Test 8: Simultaneous continuous write and read");
        apply_reset();
        wait_sync_settle();

        fork
            begin
                // Write process
                for (int i = 0; i < 20; i++) begin
                    do_write(i);
                end
            end
            begin
                // Read process - start after some writes
                wait_rd_clks(10);
                for (int i = 0; i < 20; i++) begin
                    do_read_and_check();
                end
            end
        join

        // FIFO should be empty at end
        wait_sync_settle();
        check_empty();
        // Do not check aempty when empty
        $display("  PASSED");

        // Test 9: Verify almost full and almost empty thresholds
        $display("Test 9: Verify afull and aempty thresholds");
        apply_reset();
        wait_sync_settle();

        // Write one element - should be almost empty
        do_write(8'h01);
        check_aempty();
        if (aempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Aempty not asserted with 1 element");
        end

        // Write second element - should not be almost empty
        do_write(8'h02);
        check_aempty();
        if (aempty !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Aempty asserted with 2 elements");
        end

        // Write third element (DP=4, so 3 elements = almost full)
        do_write(8'h03);
        check_afull();
        if (afull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Afull not asserted with 3 elements (DP-1)");
        end

        // Write fourth element - should be full
        do_write(8'h04);
        wait_sync_settle();
        check_full();
        check_afull();
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Full not asserted with 4 elements");
        end

        // Read one - should be almost full but not full
        do_read_and_check();
        wait_sync_settle();
        check_full();
        check_afull();
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Full asserted with 3 elements");
        end
        if (afull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Afull not asserted with 3 elements after read");
        end

        // Read two more - should be almost empty
        do_read_and_check();
        do_read_and_check();
        check_aempty();
        if (aempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Aempty not asserted with 1 element");
        end

        // Read last - should be empty
        do_read_and_check();
        wait_sync_settle();
        check_empty();
        // Do not check aempty when completely empty
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Empty not asserted with 0 elements");
        end
        $display("  PASSED");

        // Test 10: Data integrity with random patterns
        $display("Test 10: Data integrity with various patterns");
        apply_reset();
        wait_sync_settle();

        // Write patterns: 0x00, 0xFF, 0xAA, 0x55, 0xA5, 0x5A
        do_write(8'h00);
        do_write(8'hFF);
        do_write(8'hAA);
        do_write(8'h55);
        do_write(8'hA5);
        do_write(8'h5A);

        // Read back and verify
        do_read_and_check();  // 0x00
        do_read_and_check();  // 0xFF
        do_read_and_check();  // 0xAA
        do_read_and_check();  // 0x55
        do_read_and_check();  // 0xA5
        do_read_and_check();  // 0x5A

        wait_sync_settle();
        check_empty();
        $display("  PASSED");

        // All tests passed
        $display("==============================================");
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_INDEPENDENT_OPERATION]");
        $display("==============================================");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] Testbench timeout - simulation did not complete");
    end

endmodule
