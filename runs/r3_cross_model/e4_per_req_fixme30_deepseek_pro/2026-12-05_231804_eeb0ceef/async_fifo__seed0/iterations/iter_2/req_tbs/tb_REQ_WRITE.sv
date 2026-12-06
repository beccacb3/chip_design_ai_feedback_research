// Testbench for REQ_WRITE: Verifies write operations in async_fifo
// Covers: write_zero, write_nonzero, write_disabled, write_last_address

`timescale 1ns / 1ps

module tb_REQ_WRITE;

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

    // Expected state tracking
    reg [W-1:0]     expected_mem [0:DP-1];
    reg [AW:0]      expected_wr_ptr;  // extra bit for full detection
    reg [AW:0]      expected_rd_ptr;
    reg [W-1:0]     expected_rd_data;
    integer         i;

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
    always #5 wr_clk = ~wr_clk;   // 100 MHz write clock
    always #7 rd_clk = ~rd_clk;   // ~71.4 MHz read clock (asymmetric for async testing)

    // Task: Wait for cross-domain synchronization to settle
    task automatic sync_wait;
        begin
            repeat(20) @(posedge wr_clk);
            repeat(20) @(posedge rd_clk);
        end
    endtask

    // Task: Initialize all state
    task automatic init_state;
        begin
            wr_clk = 0;
            rd_clk = 0;
            wr_reset_n = 0;
            rd_reset_n = 0;
            wr_en = 0;
            rd_en = 0;
            wr_data = 0;
            expected_wr_ptr = 0;
            expected_rd_ptr = 0;
            expected_rd_data = 0;
            for (i = 0; i < DP; i = i + 1) begin
                expected_mem[i] = 0;
            end
            // Apply reset
            repeat(5) @(posedge wr_clk);
            repeat(5) @(posedge rd_clk);
            wr_reset_n = 1;
            rd_reset_n = 1;
            sync_wait();
        end
    endtask

    // Task: Perform a write operation and update expected state
    task automatic do_write(input [W-1:0] data);
        begin
            @(negedge wr_clk);  // Drive away from sampling edge
            wr_en = 1;
            wr_data = data;
            @(negedge wr_clk);
            wr_en = 0;
            // Update expected state
            expected_mem[expected_wr_ptr[AW-1:0]] = data;
            expected_wr_ptr = expected_wr_ptr + 1;
        end
    endtask

    // Task: Perform a read operation and update expected state
    task automatic do_read;
        reg [AW-1:0] rd_ptr_bits;
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(negedge rd_clk);
            rd_en = 0;
            rd_ptr_bits = expected_rd_ptr[AW-1:0];
            expected_rd_data = expected_mem[rd_ptr_bits];
            expected_rd_ptr = expected_rd_ptr + 1;
        end
    endtask

    // Task: Check that DUT outputs match expected state
    task automatic check_state(input string test_name);
        reg [AW:0] wr_cnt;
        reg [AW:0] rd_cnt;
        reg        expected_full;
        reg        expected_empty;
        reg        expected_afull;
        reg        expected_aempty;
        begin
            // Wait for synchronization to settle
            sync_wait();

            // Calculate expected full/empty based on expected pointers
            wr_cnt = expected_wr_ptr - expected_rd_ptr;
            rd_cnt = expected_wr_ptr - expected_rd_ptr;

            expected_full = (wr_cnt >= DP) ? 1'b1 : 1'b0;
            expected_empty = (rd_cnt == 0) ? 1'b1 : 1'b0;
            expected_afull = (wr_cnt >= (DP - 1)) ? 1'b1 : 1'b0;
            expected_aempty = (rd_cnt <= 1) ? 1'b1 : 1'b0;

            // Check full/empty/afull/aempty
            if (full !== expected_full) begin
                $fatal(1, "FAIL: [REQ_WRITE] %s: full mismatch. Expected %b, got %b",
                       test_name, expected_full, full);
            end
            if (empty !== expected_empty) begin
                $fatal(1, "FAIL: [REQ_WRITE] %s: empty mismatch. Expected %b, got %b",
                       test_name, expected_empty, empty);
            end
            if (afull !== expected_afull) begin
                $fatal(1, "FAIL: [REQ_WRITE] %s: afull mismatch. Expected %b, got %b",
                       test_name, expected_afull, afull);
            end
            if (aempty !== expected_aempty) begin
                $fatal(1, "FAIL: [REQ_WRITE] %s: aempty mismatch. Expected %b, got %b",
                       test_name, expected_aempty, aempty);
            end
        end
    endtask

    // Task: Verify read data matches expected value
    task automatic verify_read_data(input string test_name);
        begin
            sync_wait();  // Wait for read data to settle across clock domains
            if (rd_data !== expected_rd_data) begin
                $fatal(1, "FAIL: [REQ_WRITE] %s: rd_data mismatch. Expected %h, got %h",
                       test_name, expected_rd_data, rd_data);
            end
        end
    endtask

    // Task: Reset and verify empty state
    task automatic verify_reset;
        begin
            wr_reset_n = 0;
            rd_reset_n = 0;
            repeat(5) @(posedge wr_clk);
            repeat(5) @(posedge rd_clk);
            wr_reset_n = 1;
            rd_reset_n = 1;
            sync_wait();
            if (empty !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WRITE] After reset, empty should be 1, got %b", empty);
            end
            if (full !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WRITE] After reset, full should be 0, got %b", full);
            end
            expected_wr_ptr = 0;
            expected_rd_ptr = 0;
            expected_rd_data = 0;
            for (i = 0; i < DP; i = i + 1) begin
                expected_mem[i] = 0;
            end
        end
    endtask

    // Main test sequence
    initial begin
        $display("Starting REQ_WRITE tests...");

        // Initialize
        init_state();
        verify_reset();

        // Test 1: write_zero
        $display("Test 1: write_zero");
        do_write(8'h00);
        check_state("write_zero");
        do_read();
        verify_read_data("write_zero");

        // Test 2: write_nonzero
        $display("Test 2: write_nonzero");
        do_write(8'hA5);
        check_state("write_nonzero");
        do_read();
        verify_read_data("write_nonzero");

        // Test 3: write_disabled
        $display("Test 3: write_disabled");
        // Record current expected state before disabled write attempt
        // Attempt write with wr_en=0
        @(negedge wr_clk);
        wr_en = 0;
        wr_data = 8'hFF;
        @(negedge wr_clk);
        // State should not change - check that pointers haven't advanced
        check_state("write_disabled");
        // Verify that the data at the current write pointer was not overwritten
        // by reading the next entry (which should be whatever was there before)
        do_read();
        verify_read_data("write_disabled");

        // Test 4: write_last_address
        $display("Test 4: write_last_address");
        // Fill FIFO to last address (DP-1 = 3)
        // We already have 0 entries (both written entries were read back)
        // Write 4 entries to fill to DP=4
        do_write(8'h11);
        do_write(8'h22);
        do_write(8'h33);
        do_write(8'h44);
        check_state("write_last_address");

        // Verify full condition
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE] write_last_address: FIFO should be full, got full=%b", full);
        end

        // Test 5: Write when full (should be ignored)
        $display("Test 5: write_when_full");
        @(negedge wr_clk);
        wr_en = 1;
        wr_data = 8'hFF;
        @(negedge wr_clk);
        wr_en = 0;
        // State should not change (write pointer should not advance)
        // Check that full remains and data not corrupted
        sync_wait();
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE] write_when_full: full should remain 1, got %b", full);
        end
        // Read back all entries to verify they weren't corrupted
        for (i = 0; i < DP; i = i + 1) begin
            do_read();
            verify_read_data("write_when_full");
        end

        // Test 6: Write after reading (wrap-around)
        $display("Test 6: write_after_read");
        // FIFO should be empty now
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE] write_after_read: FIFO should be empty, got empty=%b", empty);
        end
        // Write new data
        do_write(8'h5A);
        check_state("write_after_read");
        do_read();
        verify_read_data("write_after_read");

        // Test 7: Multiple writes and reads interleaved
        $display("Test 7: interleaved_write_read");
        // Write two entries
        do_write(8'h6B);
        do_write(8'h7C);
        check_state("interleaved_write_read");
        // Read them back
        do_read();
        verify_read_data("interleaved_write_read_0");
        do_read();
        verify_read_data("interleaved_write_read_1");

        // Test 8: Write pointer wrap-around
        $display("Test 8: write_pointer_wraparound");
        // FIFO should be empty now
        // Write DP+1 entries to test wrap-around, reading one between to make room
        do_write(8'h10);
        do_write(8'h20);
        do_write(8'h30);
        do_write(8'h40);
        // Read one to make room
        do_read();
        verify_read_data("wraparound_read_0");
        // Write one more (should wrap around to address 0)
        do_write(8'h50);
        check_state("write_pointer_wraparound");
        // Read remaining entries
        do_read();
        verify_read_data("wraparound_read_1");
        do_read();
        verify_read_data("wraparound_read_2");
        do_read();
        verify_read_data("wraparound_read_3");
        do_read();
        verify_read_data("wraparound_read_4");

        // Test 9: Verify almost full and almost empty thresholds
        $display("Test 9: afull_aempty_thresholds");
        // FIFO should be empty now
        // Write entries until almost full (DP-1 = 3 entries)
        do_write(8'hAA);
        do_write(8'hBB);
        do_write(8'hCC);
        sync_wait();
        if (afull !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE] afull_aempty: afull should be 1 when DP-1 entries, got %b", afull);
        end
        // Read until almost empty (1 entry left)
        do_read();
        verify_read_data("afull_aempty_read_0");
        do_read();
        verify_read_data("afull_aempty_read_1");
        sync_wait();
        if (aempty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE] afull_aempty: aempty should be 1 when 1 entry left, got %b", aempty);
        end
        // Read last entry
        do_read();
        verify_read_data("afull_aempty_read_2");
        sync_wait();
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE] afull_aempty: empty should be 1 after reading all entries, got %b", empty);
        end

        // All tests passed
        $display("PASS: [REQ_WRITE]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_WRITE] Timeout - simulation did not complete");
    end

endmodule
