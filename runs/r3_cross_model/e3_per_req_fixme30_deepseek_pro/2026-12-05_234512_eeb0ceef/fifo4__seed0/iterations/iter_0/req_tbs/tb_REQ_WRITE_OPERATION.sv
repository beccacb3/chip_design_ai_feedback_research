`timescale 1ns / 1ps

module tb_REQ_WRITE_OPERATION;

    // DUT parameters
    localparam DW = 8;

    // DUT signals
    logic               clk;
    logic               rst;
    logic               clr;
    logic [DW:1]        din;
    logic               we;
    logic [DW:1]        dout;
    logic               re;
    logic               full;
    logic               empty;

    // Testbench control
    logic               test_done;
    int                 error_count;

    // Expected state tracking
    logic [DW:1]        expected_mem [0:3];
    logic [1:0]         expected_wp;
    logic [1:0]         expected_rp;
    logic               expected_gb;

    // DUT instantiation
    fifo4 #(.dw(DW)) dut (
        .clk    (clk),
        .rst    (rst),
        .clr    (clr),
        .din    (din),
        .we     (we),
        .dout   (dout),
        .re     (re),
        .full   (full),
        .empty  (empty)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Task: Initialize DUT and expected state
    task automatic init_dut();
        clk   = 0;
        rst   = 1'b0;  // Active low reset asserted
        clr   = 1'b0;
        din   = '0;
        we    = 1'b0;
        re    = 1'b0;
        test_done = 1'b0;
        error_count = 0;

        // Initialize expected state
        for (int i = 0; i < 4; i++) begin
            expected_mem[i] = '0;
        end
        expected_wp = 2'b00;
        expected_rp = 2'b00;
        expected_gb = 1'b0;

        // Apply reset
        @(negedge clk);
        rst = 1'b1;  // De-assert reset
        @(negedge clk);

        // Verify reset state
        check_empty_flag(1'b1, "after reset");
        check_full_flag(1'b0, "after reset");
    endtask

    // Task: Perform a write operation
    task automatic do_write(input logic [DW:1] data);
        // Wait for a negedge to avoid races
        @(negedge clk);
        din = data;
        we  = 1'b1;
        re  = 1'b0;
        clr = 1'b0;

        // Update expected state before clock edge
        expected_mem[expected_wp] = data;
        expected_wp = expected_wp + 2'b01;

        // Check if this write makes the FIFO full
        if (expected_wp == expected_rp) begin
            expected_gb = 1'b1;
        end

        // Wait for posedge where DUT samples
        @(posedge clk);
        // Wait a small time for outputs to settle
        #1;

        // De-assert write enable after the operation
        @(negedge clk);
        we = 1'b0;
        din = '0;
    endtask

    // Task: Perform a read operation
    task automatic do_read(output logic [DW:1] read_data);
        @(negedge clk);
        re  = 1'b1;
        we  = 1'b0;
        clr = 1'b0;

        // Update expected state before clock edge
        expected_rp = expected_rp + 2'b01;

        // Check if this read makes the FIFO empty
        if (expected_wp == expected_rp) begin
            expected_gb = 1'b0;
        end

        @(posedge clk);
        #1;
        read_data = dout;

        @(negedge clk);
        re = 1'b0;
    endtask

    // Task: Check empty flag
    task automatic check_empty_flag(input logic expected_val, input string context);
        if (empty !== expected_val) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Empty flag mismatch %s. Expected %b, got %b",
                   context, expected_val, empty);
        end
    endtask

    // Task: Check full flag
    task automatic check_full_flag(input logic expected_val, input string context);
        if (full !== expected_val) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Full flag mismatch %s. Expected %b, got %b",
                   context, expected_val, full);
        end
    endtask

    // Task: Verify memory content via readback
    task automatic verify_memory_content();
        logic [DW:1] readback_data;
        logic [1:0]  orig_wp, orig_rp;
        logic        orig_gb;

        // Save current state
        orig_wp = expected_wp;
        orig_rp = expected_rp;
        orig_gb = expected_gb;

        // Read all entries that should be present
        // First, check how many entries are in the FIFO
        int num_entries;
        if (expected_gb) begin
            num_entries = 4;  // Full
        end else if (expected_wp == expected_rp) begin
            num_entries = 0;  // Empty
        end else if (expected_wp > expected_rp) begin
            num_entries = expected_wp - expected_rp;
        end else begin
            num_entries = 4 - expected_rp + expected_wp;
        end

        // Read back and compare
        for (int i = 0; i < num_entries; i++) begin
            do_read(readback_data);
            if (readback_data !== expected_mem[(orig_rp + i) % 4]) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Memory content mismatch at entry %0d. Expected 0x%0h, got 0x%0h",
                       i, expected_mem[(orig_rp + i) % 4], readback_data);
            end
        end

        // Verify FIFO is now empty
        check_empty_flag(1'b1, "after memory verification readback");
    endtask

    // Task: Clear FIFO and verify
    task automatic do_clear();
        @(negedge clk);
        clr = 1'b1;
        we  = 1'b0;
        re  = 1'b0;

        // Update expected state
        expected_wp = 2'b00;
        expected_rp = 2'b00;
        expected_gb = 1'b0;
        // Memory contents are cleared (but we don't need to track them as they're invalid)

        @(posedge clk);
        #1;

        @(negedge clk);
        clr = 1'b0;

        // Verify empty after clear
        check_empty_flag(1'b1, "after clear");
        check_full_flag(1'b0, "after clear");
    endtask

    // Main test sequence
    initial begin
        $display("Starting REQ_WRITE_OPERATION tests...");

        // Initialize
        init_dut();

        // ============================================
        // Test 1: write_when_empty
        // ============================================
        $display("Test 1: write_when_empty");
        do_write(8'hA5);
        check_empty_flag(1'b0, "after first write (should not be empty)");
        check_full_flag(1'b0, "after first write (should not be full)");
        verify_memory_content();

        // ============================================
        // Test 2: write_to_first_slot
        // ============================================
        $display("Test 2: write_to_first_slot");
        do_clear();
        // First slot is wp=0
        do_write(8'h11);
        check_empty_flag(1'b0, "after write to first slot");
        // Verify via readback
        verify_memory_content();

        // ============================================
        // Test 3: write_to_last_slot
        // ============================================
        $display("Test 3: write_to_last_slot");
        do_clear();
        // Fill slots 0,1,2
        do_write(8'h01);
        do_write(8'h02);
        do_write(8'h03);
        // Now wp should be 3 (last slot)
        do_write(8'h04);
        check_full_flag(1'b1, "after writing to last slot (FIFO should be full)");
        check_empty_flag(1'b0, "after writing to last slot (should not be empty)");
        verify_memory_content();

        // ============================================
        // Test 4: write_when_not_full (multiple writes)
        // ============================================
        $display("Test 4: write_when_not_full");
        do_clear();
        // Write 3 entries, verify not full
        do_write(8'hAA);
        check_full_flag(1'b0, "after 1st write");
        do_write(8'hBB);
        check_full_flag(1'b0, "after 2nd write");
        do_write(8'hCC);
        check_full_flag(1'b0, "after 3rd write");
        // 4th write should make it full
        do_write(8'hDD);
        check_full_flag(1'b1, "after 4th write (should be full)");
        verify_memory_content();

        // ============================================
        // Test 5: Write pointer wrap-around
        // ============================================
        $display("Test 5: Write pointer wrap-around");
        do_clear();
        // Fill FIFO completely
        do_write(8'h10);
        do_write(8'h20);
        do_write(8'h30);
        do_write(8'h40);
        check_full_flag(1'b1, "FIFO should be full after 4 writes");

        // Read one entry to make space
        begin
            logic [DW:1] rd;
            do_read(rd);
            if (rd !== 8'h10) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Readback after fill mismatch. Expected 0x10, got 0x%0h", rd);
            end
        end
        check_full_flag(1'b0, "FIFO should not be full after one read");
        check_empty_flag(1'b0, "FIFO should not be empty after one read");

        // Now write again - wp should wrap to 0
        do_write(8'h50);
        // Verify content by reading all 4 entries
        begin
            logic [DW:1] rd;
            do_read(rd);
            if (rd !== 8'h20) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Wrap test: expected 0x20, got 0x%0h", rd);
            do_read(rd);
            if (rd !== 8'h30) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Wrap test: expected 0x30, got 0x%0h", rd);
            do_read(rd);
            if (rd !== 8'h40) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Wrap test: expected 0x40, got 0x%0h", rd);
            do_read(rd);
            if (rd !== 8'h50) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Wrap test: expected 0x50, got 0x%0h", rd);
        end
        check_empty_flag(1'b1, "FIFO should be empty after reading all entries");

        // ============================================
        // Test 6: Write when full (should be ignored)
        // ============================================
        $display("Test 6: Write when full (should be ignored)");
        do_clear();
        // Fill FIFO
        do_write(8'hF1);
        do_write(8'hF2);
        do_write(8'hF3);
        do_write(8'hF4);
        check_full_flag(1'b1, "FIFO should be full");

        // Attempt write when full
        @(negedge clk);
        din = 8'hFF;
        we  = 1'b1;
        re  = 1'b0;
        clr = 1'b0;
        @(posedge clk);
        #1;
        @(negedge clk);
        we  = 1'b0;
        din = '0;

        // Verify that the FIFO contents are unchanged
        // Read back all entries
        begin
            logic [DW:1] rd;
            do_read(rd);
            if (rd !== 8'hF1) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Write-when-full: expected 0xF1, got 0x%0h", rd);
            do_read(rd);
            if (rd !== 8'hF2) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Write-when-full: expected 0xF2, got 0x%0h", rd);
            do_read(rd);
            if (rd !== 8'hF3) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Write-when-full: expected 0xF3, got 0x%0h", rd);
            do_read(rd);
            if (rd !== 8'hF4) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Write-when-full: expected 0xF4, got 0x%0h", rd);
        end
        check_empty_flag(1'b1, "FIFO should be empty after reading all entries");

        // ============================================
        // Test 7: Reset during write operation
        // ============================================
        $display("Test 7: Reset during write operation");
        do_clear();
        do_write(8'h77);
        do_write(8'h88);

        // Assert reset
        @(negedge clk);
        rst = 1'b0;  // Active low reset
        @(posedge clk);
        #1;
        check_empty_flag(1'b1, "after reset during operation");
        check_full_flag(1'b0, "after reset during operation");

        @(negedge clk);
        rst = 1'b1;  // De-assert reset

        // Update expected state after reset
        expected_wp = 2'b00;
        expected_rp = 2'b00;
        expected_gb = 1'b0;

        // Verify we can write after reset
        do_write(8'h99);
        check_empty_flag(1'b0, "after write following reset");
        verify_memory_content();

        // ============================================
        // Test 8: Clear during write operation
        // ============================================
        $display("Test 8: Clear during write operation");
        do_clear();
        do_write(8'hC1);
        do_write(8'hC2);

        // Assert clear
        @(negedge clk);
        clr = 1'b1;
        we  = 1'b0;
        re  = 1'b0;
        @(posedge clk);
        #1;
        check_empty_flag(1'b1, "after clear during operation");
        check_full_flag(1'b0, "after clear during operation");

        @(negedge clk);
        clr = 1'b0;

        // Update expected state
        expected_wp = 2'b00;
        expected_rp = 2'b00;
        expected_gb = 1'b0;

        // Verify we can write after clear
        do_write(8'hD1);
        check_empty_flag(1'b0, "after write following clear");
        verify_memory_content();

        // ============================================
        // Test 9: Simultaneous read and write (read has priority? spec doesn't say, but we test write behavior)
        // ============================================
        $display("Test 9: Write with simultaneous read");
        do_clear();
        do_write(8'hE1);
        do_write(8'hE2);

        // Now do simultaneous read and write
        @(negedge clk);
        din = 8'hE3;
        we  = 1'b1;
        re  = 1'b1;
        clr = 1'b0;

        // Expected: read happens from rp, write happens to wp
        // Before this cycle: wp=2, rp=0, gb=0
        // After: wp=3, rp=1, gb=0
        expected_mem[2] = 8'hE3;
        expected_wp = 2'b11;
        expected_rp = 2'b01;
        expected_gb = 1'b0;

        @(posedge clk);
        #1;

        // Check dout (should be 0xE1 from rp=0)
        if (dout !== 8'hE1) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Simultaneous read/write: expected dout=0xE1, got 0x%0h", dout);
        end

        @(negedge clk);
        we = 1'b0;
        re = 1'b0;
        din = '0;

        // Verify remaining contents
        begin
            logic [DW:1] rd;
            do_read(rd);
            if (rd !== 8'hE2) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] After simultaneous op: expected 0xE2, got 0x%0h", rd);
            do_read(rd);
            if (rd !== 8'hE3) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] After simultaneous op: expected 0xE3, got 0x%0h", rd);
        end
        check_empty_flag(1'b1, "FIFO should be empty after reading remaining entries");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_WRITE_OPERATION]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Testbench timeout - simulation did not complete");
    end

endmodule
