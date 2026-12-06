`timescale 1ns/1ps

// ===== Requirement Group: REQ_WRITE =====
// Testbench for REQ_WRITE: Verify write operations in async_fifo
// Covers: write_zero, write_nonzero, write_disabled, write_last_address

module tb_REQ_WRITE;
    reg __req_done = 1'b0;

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
    reg [AW-1:0]    expected_wr_ptr;
    reg [AW-1:0]    expected_rd_ptr;
    reg             expected_full;
    reg             expected_empty;

    // Clock generation
    localparam WR_CLK_PERIOD = 10;
    localparam RD_CLK_PERIOD = 13;  // Different period for async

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
    initial wr_clk = 0;
    always #(WR_CLK_PERIOD/2) wr_clk = ~wr_clk;

    initial rd_clk = 0;
    always #(RD_CLK_PERIOD/2) rd_clk = ~rd_clk;

    // Task: Initialize expected state
    task init_expected_state();
        integer i;
        begin
            expected_wr_ptr = 0;
            expected_rd_ptr = 0;
            expected_full = 0;
            expected_empty = 1;
            for (i = 0; i < DP; i = i + 1) begin
                expected_mem[i] = 0;
            end
        end
    endtask

    // Task: Apply full reset (both domains)
    task apply_full_reset();
        begin
            wr_clk = 0;
            rd_clk = 0;
            wr_reset_n = 0;
            rd_reset_n = 0;
            wr_en = 0;
            rd_en = 0;
            wr_data = 0;
            repeat(5) @(posedge wr_clk);
            repeat(5) @(posedge rd_clk);
            wr_reset_n = 1;
            rd_reset_n = 1;
            repeat(2) @(posedge wr_clk);
            repeat(2) @(posedge rd_clk);
            init_expected_state();
        end
    endtask

    // Task: Wait for synchronization to settle
    task wait_sync();
        begin
            repeat(10) @(posedge wr_clk);
            repeat(10) @(posedge rd_clk);
        end
    endtask

    // Task: Check that FIFO is empty after reset
    task check_empty_after_reset();
        begin
            wait_sync();
            if (empty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should be empty after reset, empty=%b", empty); end
            end
            if (full !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should not be full after reset, full=%b", full); end
            end
        end
    endtask

    // Task: Perform a write operation and update expected state
    // Only writes if DUT full signal is low at the sampling edge
    task do_write(input [W-1:0] data);
        reg dut_full_at_edge;
        begin
            // Drive write signals before clock edge
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = data;
            @(posedge wr_clk);
            // Sample DUT full at the posedge where write would occur
            dut_full_at_edge = full;
            @(negedge wr_clk);
            wr_en = 0;
            // Update expected state only if DUT was not full
            if (!dut_full_at_edge) begin
                expected_mem[expected_wr_ptr] = data;
                expected_wr_ptr = expected_wr_ptr + 1;
                if (expected_wr_ptr == DP)
                    expected_wr_ptr = 0;
                // Update full/empty flags
                if (expected_wr_ptr == expected_rd_ptr)
                    expected_full = 1;
                expected_empty = 0;
            end
        end
    endtask

    // Task: Read and verify data from FIFO
    task read_and_verify(input [W-1:0] expected_data);
        reg [W-1:0] actual_data;
        reg dut_empty_at_edge;
        begin
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            actual_data = rd_data;
            dut_empty_at_edge = empty;
            @(negedge rd_clk);
            rd_en = 0;
            if (dut_empty_at_edge) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Attempted read from empty FIFO"); end
            end
            if (actual_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Read data mismatch. Expected=0x%0h, Got=0x%0h",
                       expected_data, actual_data); end
            end
            // Update expected state
            expected_rd_ptr = expected_rd_ptr + 1;
            if (expected_rd_ptr == DP)
                expected_rd_ptr = 0;
            expected_full = 0;
            if (expected_rd_ptr == expected_wr_ptr)
                expected_empty = 1;
        end
    endtask

    // ============================================
    // Test: write_zero
    // Description: Write zero value to FIFO and verify
    // ============================================
    task test_write_zero();
        begin
            $display("Running test_write_zero...");
            apply_full_reset();
            check_empty_after_reset();

            // Write zero
            do_write(8'h00);
            wait_sync();

            // Verify by reading back
            read_and_verify(8'h00);

            // Verify FIFO is empty after reading
            wait_sync();
            if (empty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should be empty after reading all entries, empty=%b", empty); end
            end

            $display("PASS: test_write_zero");
        end
    endtask

    // ============================================
    // Test: write_nonzero
    // Description: Write non-zero values to FIFO
    // ============================================
    task test_write_nonzero();
        integer i;
        reg [W-1:0] test_data;
        begin
            $display("Running test_write_nonzero...");
            apply_full_reset();
            check_empty_after_reset();

            // Write several non-zero values
            for (i = 0; i < DP; i = i + 1) begin
                test_data = 8'hA5 + i;
                do_write(test_data);
            end
            wait_sync();

            // Read back and verify all values
            for (i = 0; i < DP; i = i + 1) begin
                test_data = 8'hA5 + i;
                read_and_verify(test_data);
            end

            // Verify FIFO is empty after reading all
            wait_sync();
            if (empty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should be empty after reading all entries, empty=%b", empty); end
            end

            $display("PASS: test_write_nonzero");
        end
    endtask

    // ============================================
    // Test: write_disabled
    // Description: Verify that disabled writes do not
    //              store data or advance write pointer
    // ============================================
    task test_write_disabled();
        reg [W-1:0] first_data;
        reg [W-1:0] second_data;
        begin
            $display("Running test_write_disabled...");
            apply_full_reset();
            check_empty_after_reset();

            // Write first value
            first_data = 8'h3C;
            do_write(first_data);
            wait_sync();

            // Attempt disabled write (wr_en=0)
            @(negedge wr_clk);
            wr_en = 0;
            wr_data = 8'hFF;  // This should NOT be written
            @(posedge wr_clk);
            @(negedge wr_clk);
            wait_sync();

            // Write second value (should go to next location)
            second_data = 8'h5A;
            do_write(second_data);
            wait_sync();

            // Read back: first value should be first_data, not the disabled write data
            read_and_verify(first_data);
            read_and_verify(second_data);

            // Verify FIFO is empty
            wait_sync();
            if (empty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should be empty after reading all entries, empty=%b", empty); end
            end

            $display("PASS: test_write_disabled");
        end
    endtask

    // ============================================
    // Test: write_last_address
    // Description: Write to the last address of FIFO
    //              and verify wrap-around behavior
    // ============================================
    task test_write_last_address();
        integer i;
        reg [W-1:0] test_data;
        begin
            $display("Running test_write_last_address...");
            apply_full_reset();
            check_empty_after_reset();

            // Fill FIFO completely
            for (i = 0; i < DP; i = i + 1) begin
                test_data = 8'h10 + i;
                do_write(test_data);
            end
            wait_sync();

            // Verify FIFO is full
            if (full !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should be full after writing DP entries, full=%b", full); end
            end

            // Read one entry to make room
            read_and_verify(8'h10);
            wait_sync();

            // Write to the last address (which should be the one just freed)
            test_data = 8'hFF;
            do_write(test_data);
            wait_sync();

            // Read back remaining entries
            // Expected order: 8'h11, 8'h12, 8'h13, 8'hFF
            read_and_verify(8'h11);
            read_and_verify(8'h12);
            read_and_verify(8'h13);
            read_and_verify(8'hFF);

            // Verify FIFO is empty
            wait_sync();
            if (empty !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO should be empty after reading all entries, empty=%b", empty); end
            end

            $display("PASS: test_write_last_address");
        end
    endtask

    // ============================================
    // Main test sequence
    // ============================================
    initial begin
        $display("========================================");
        $display("Starting REQ_WRITE tests for async_fifo");
        $display("========================================");

        // Run all required tests
        test_write_zero();
        test_write_nonzero();
        test_write_disabled();
        test_write_last_address();

        $display("========================================");
        $display("PASS: [REQ_WRITE]");
        $display("ALL TESTS PASSED");
        $display("========================================");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #1000000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] Simulation timeout - tests did not complete"); end
    end

endmodule

// ===== Requirement Group: REQ_CLOCK_DOMAIN_SYNC =====
// Testbench for async_fifo: REQ_CLOCK_DOMAIN_SYNC
// Verifies Gray-coded pointer synchronization across clock domains
// and conversion back to binary.

module tb_REQ_CLOCK_DOMAIN_SYNC;
    reg __req_done = 1'b0;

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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Write-side synchronized read pointer mismatch. Expected %0d, got %0d",
                   expected_rd_ptr, sync_rd_ptr_bin); end
        end

        // Check read-side synchronized write pointer
        sync_wr_ptr_bin = gray2bin(dut.sync_wr_ptr_1);
        if (sync_wr_ptr_bin !== expected_wr_ptr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read-side synchronized write pointer mismatch. Expected %0d, got %0d",
                   expected_wr_ptr, sync_wr_ptr_bin); end
        end

        // Check Gray code conversion on write side
        if (dut.grey_wr_ptr !== expected_gray_wr_ptr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Write Gray pointer mismatch. Expected %b, got %b",
                   expected_gray_wr_ptr, dut.grey_wr_ptr); end
        end

        // Check Gray code conversion on read side
        if (dut.grey_rd_ptr !== expected_gray_rd_ptr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read Gray pointer mismatch. Expected %b, got %b",
                   expected_gray_rd_ptr, dut.grey_rd_ptr); end
        end

        // Check write count calculation
        dut_wr_cnt = dut.wr_cnt;
        wr_cnt_expected = expected_wr_ptr - sync_rd_ptr_bin;
        if (dut_wr_cnt !== wr_cnt_expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Write count mismatch. Expected %0d, got %0d",
                   wr_cnt_expected, dut_wr_cnt); end
        end

        // Check read count calculation
        dut_rd_cnt = dut.rd_cnt;
        rd_cnt_expected = sync_wr_ptr_bin - expected_rd_ptr;
        if (dut_rd_cnt !== rd_cnt_expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read count mismatch. Expected %0d, got %0d",
                   rd_cnt_expected, dut_rd_cnt); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Write pointer not zero after reset. Got %0d", dut.wr_ptr); end
        end
        if (dut.rd_ptr !== '0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read pointer not zero after reset. Got %0d", dut.rd_ptr); end
        end
        if (dut.grey_wr_ptr !== bin2gray('0)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Write Gray pointer not zero after reset."); end
        end
        if (dut.grey_rd_ptr !== bin2gray('0)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read Gray pointer not zero after reset."); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Read data mismatch at index %0d. Expected %0d, got %0d",
                       i, expected_fifo[i], read_data); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Aligned read data mismatch. Expected 0xAA, got 0x%0h", read_data); end
        end

        // Check synchronization when pointers are aligned (both at 1)
        check_synchronization();

        // Write and read multiple times to keep pointers moving together
        for (i = 0; i < DP*2; i++) begin
            do_write(i[W-1:0]);
            wait_rd_cycles(2);
            do_read(read_data);
            if (read_data !== i[W-1:0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Aligned streaming data mismatch. Expected %0d, got %0d",
                       i, read_data); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Partial read data mismatch. Expected %0d, got %0d",
                       expected_fifo[i], read_data); end
            end
        end

        // Check synchronization with write pointer ahead of read pointer
        check_synchronization();

        // Read remaining
        for (i = DP/2; i < DP; i++) begin
            do_read(read_data);
            if (read_data !== expected_fifo[i]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Remaining read data mismatch. Expected %0d, got %0d",
                       expected_fifo[i], read_data); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be full but full signal is not asserted."); end
        end
        check_synchronization();

        // Read one element
        do_read(read_data);
        if (read_data !== expected_fifo[0]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Full FIFO read data mismatch."); end
        end

        // Check that full deasserts
        wait_wr_cycles(3);
        if (full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be full after read."); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be empty after reset."); end
        end
        check_synchronization();

        // Write one element
        do_write(8'h5A);
        wait_rd_cycles(3);
        if (empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should not be empty after write."); end
        end
        check_synchronization();

        // Read it back
        do_read(read_data);
        if (read_data !== 8'h5A) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Empty FIFO read data mismatch."); end
        end
        wait_rd_cycles(3);
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be empty after reading last element."); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Wrap-around data mismatch at iteration %0d. Expected %0d, got %0d",
                       i, i+200, read_data); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] afull should be asserted when FIFO is almost full."); end
        end
        check_synchronization();

        // Write one more to make it full
        do_write(8'hFF);
        wait_wr_cycles(3);
        if (!full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be full."); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] aempty should be asserted when FIFO is almost empty."); end
        end
        check_synchronization();

        // Read last element
        do_read(read_data);
        wait_rd_cycles(3);
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] FIFO should be empty."); end
        end
        check_synchronization();

        $display("Almost full/empty synchronization passed.");

        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_CLOCK_DOMAIN_SYNC]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #1000000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] Testbench timeout - simulation did not complete."); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module async_fifo_combined_tb;
    tb_REQ_WRITE u_REQ_WRITE();
    tb_REQ_CLOCK_DOMAIN_SYNC u_REQ_CLOCK_DOMAIN_SYNC();

    initial begin
        wait (u_REQ_WRITE.__req_done && u_REQ_CLOCK_DOMAIN_SYNC.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
