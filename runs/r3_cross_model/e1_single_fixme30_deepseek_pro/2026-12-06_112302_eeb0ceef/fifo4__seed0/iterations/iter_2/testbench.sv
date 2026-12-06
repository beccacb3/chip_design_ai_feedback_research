`timescale 1ns / 1ps

module tb_fifo4;

    // DUT parameters
    parameter DW = 8;
    parameter DEPTH = 4;

    // Testbench signals
    logic clk;
    logic rst;
    logic clr;
    logic [DW:1] din;
    logic we;
    logic [DW:1] dout;
    logic re;
    logic full;
    logic empty;

    // Expected state tracking
    logic [DW:1] expected_mem [0:DEPTH-1];
    logic [1:0]  expected_wp;
    logic [1:0]  expected_rp;
    logic        expected_gb;
    logic        expected_full;
    logic        expected_empty;
    logic [DW:1] expected_dout;

    // Test control
    integer test_num;
    integer i;

    // Clock generation
    always #5 clk = ~clk;

    // DUT instantiation
    fifo4 #(.dw(DW)) dut (
        .clk   (clk),
        .rst   (rst),
        .clr   (clr),
        .din   (din),
        .we    (we),
        .dout  (dout),
        .re    (re),
        .full  (full),
        .empty (empty)
    );

    // Task to update expected state after write
    task automatic update_expected_write();
        if (!expected_full) begin
            expected_mem[expected_wp] = din;
            expected_wp = expected_wp + 1;
            // Check if write causes full condition
            if (expected_wp == expected_rp)
                expected_gb = 1'b1;
        end
    endtask

    // Task to update expected state after read
    task automatic update_expected_read();
        if (!expected_empty) begin
            expected_dout = expected_mem[expected_rp];
            expected_rp = expected_rp + 1;
            // Check if read causes empty condition
            if (expected_wp == expected_rp)
                expected_gb = 1'b0;
        end
    endtask

    // Task to compute expected flags
    task automatic compute_expected_flags();
        expected_full  = (expected_wp == expected_rp) && expected_gb;
        expected_empty = (expected_wp == expected_rp) && !expected_gb;
    endtask

    // Task to initialize expected state
    task automatic init_expected_state();
        for (i = 0; i < DEPTH; i++) begin
            expected_mem[i] = '0;
        end
        expected_wp    = 2'b00;
        expected_rp    = 2'b00;
        expected_gb    = 1'b0;
        expected_dout  = '0;
        compute_expected_flags();
    endtask

    // Task to apply reset and wait for stabilization
    task automatic apply_reset();
        // Assert active-low reset
        rst = 1'b0;
        @(posedge clk);
        // Deassert reset
        rst = 1'b1;
        // Wait one cycle for outputs to stabilize after reset deassertion
        @(posedge clk);
        // Re-initialize expected state to match reset behavior
        init_expected_state();
    endtask

    // Task to apply clear and wait for stabilization
    task automatic apply_clear();
        clr = 1'b1;
        @(posedge clk);
        clr = 1'b0;
        // Wait one cycle for outputs to stabilize after clear deassertion
        @(posedge clk);
        init_expected_state();
    endtask

    // Task to perform a write operation
    task automatic do_write(input logic [DW:1] data);
        // Drive data and write enable before clock edge
        din = data;
        we  = 1'b1;
        re  = 1'b0;
        @(posedge clk);
        // Deassert write enable after clock edge
        we  = 1'b0;
        // Wait one cycle for DUT to propagate outputs
        @(posedge clk);
        // Update expected state based on operation
        update_expected_write();
        compute_expected_flags();
    endtask

    // Task to perform a read operation
    task automatic do_read();
        we  = 1'b0;
        re  = 1'b1;
        @(posedge clk);
        re  = 1'b0;
        // Wait one cycle for DUT to propagate outputs
        @(posedge clk);
        update_expected_read();
        compute_expected_flags();
    endtask

    // Task to perform simultaneous write and read
    task automatic do_write_read(input logic [DW:1] data);
        din = data;
        we  = 1'b1;
        re  = 1'b1;
        @(posedge clk);
        we  = 1'b0;
        re  = 1'b0;
        // Wait one cycle for DUT to propagate outputs
        @(posedge clk);
        // Order matters: read happens first (from current state), then write
        update_expected_read();
        update_expected_write();
        compute_expected_flags();
    endtask

    // Task to check DUT outputs against expected state
    task automatic check_outputs();
        // Check full flag
        if (full !== expected_full) begin
            $fatal(1, "FAIL: full flag mismatch. DUT=%b, Expected=%b at time %t",
                   full, expected_full, $time);
        end
        // Check empty flag
        if (empty !== expected_empty) begin
            $fatal(1, "FAIL: empty flag mismatch. DUT=%b, Expected=%b at time %t",
                   empty, expected_empty, $time);
        end
        // Check dout only when not empty (spec says dout is valid when not empty)
        if (!expected_empty) begin
            if (dout !== expected_dout) begin
                $fatal(1, "FAIL: dout mismatch. DUT=%h, Expected=%h at time %t",
                       dout, expected_dout, $time);
            end
        end
    endtask

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        // Initialize all signals at time 0
        clk = 1'b0;
        rst = 1'b0;  // Start with reset asserted (active-low)
        clr = 1'b0;
        din = '0;
        we  = 1'b0;
        re  = 1'b0;

        // Initialize expected state
        init_expected_state();

        // Hold reset for a few cycles to ensure proper initialization
        repeat(3) @(posedge clk);

        // Deassert reset and wait for stabilization
        rst = 1'b1;
        @(posedge clk);
        // After reset deassertion, expected state should match reset values
        init_expected_state();

        $display("============================================");
        $display("Starting FIFO4 Self-Checking Testbench");
        $display("============================================");

        // --------------------------------------------------------
        // Test 1: Reset behavior
        // --------------------------------------------------------
        $display("Test 1: Reset behavior");
        test_num = 1;

        // Write some data first
        do_write(8'hAA);
        do_write(8'hBB);
        // Apply reset
        apply_reset();
        // Check that FIFO is empty after reset
        check_outputs();
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: FIFO not empty after reset");
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: FIFO full after reset");
        end
        $display("Test 1 PASSED");

        // --------------------------------------------------------
        // Test 2: Clear behavior
        // --------------------------------------------------------
        $display("Test 2: Clear behavior");
        test_num = 2;

        // Write some data
        do_write(8'h11);
        do_write(8'h22);
        do_write(8'h33);
        // Apply clear
        apply_clear();
        // Check that FIFO is empty after clear
        check_outputs();
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: FIFO not empty after clear");
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: FIFO full after clear");
        end
        $display("Test 2 PASSED");

        // --------------------------------------------------------
        // Test 3: Basic write and read (single element)
        // --------------------------------------------------------
        $display("Test 3: Basic write and read");
        test_num = 3;
        apply_reset();

        // Write one element
        do_write(8'hA5);
        check_outputs();
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: FIFO empty after write");
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: FIFO full with only one element");
        end

        // Read it back
        do_read();
        check_outputs();
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: FIFO not empty after reading last element");
        end
        $display("Test 3 PASSED");

        // --------------------------------------------------------
        // Test 4: Fill FIFO completely and check full flag
        // --------------------------------------------------------
        $display("Test 4: Fill FIFO and check full");
        test_num = 4;
        apply_reset();

        // Write 4 elements
        do_write(8'h01);
        check_outputs();
        do_write(8'h02);
        check_outputs();
        do_write(8'h03);
        check_outputs();
        do_write(8'h04);
        check_outputs();

        // Check full flag
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: FIFO not full after 4 writes");
        end
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: FIFO empty when full");
        end

        // Attempt write when full (should be ignored)
        din = 8'hFF;
        we  = 1'b1;
        re  = 1'b0;
        @(posedge clk);
        we  = 1'b0;
        // Wait one cycle for DUT to propagate outputs
        @(posedge clk);
        // Expected state should not change (write ignored)
        check_outputs();
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: Full flag changed after write to full FIFO");
        end
        $display("Test 4 PASSED");

        // --------------------------------------------------------
        // Test 5: Read all elements and check empty flag
        // --------------------------------------------------------
        $display("Test 5: Read all elements and check empty");
        test_num = 5;
        // FIFO is full from previous test, read all 4 elements
        do_read();
        check_outputs();
        do_read();
        check_outputs();
        do_read();
        check_outputs();
        do_read();
        check_outputs();

        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: FIFO not empty after reading all elements");
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: FIFO full when empty");
        end

        // Attempt read when empty (should be ignored)
        we  = 1'b0;
        re  = 1'b1;
        @(posedge clk);
        re  = 1'b0;
        // Wait one cycle for DUT to propagate outputs
        @(posedge clk);
        check_outputs();
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: Empty flag changed after read from empty FIFO");
        end
        $display("Test 5 PASSED");

        // --------------------------------------------------------
        // Test 6: Data order integrity (FIFO behavior)
        // --------------------------------------------------------
        $display("Test 6: Data order integrity");
        test_num = 6;
        apply_reset();

        // Write sequence
        do_write(8'h10);
        do_write(8'h20);
        do_write(8'h30);
        do_write(8'h40);

        // Read and verify order
        do_read();
        if (dout !== 8'h10) begin
            $fatal(1, "FAIL: Data order mismatch. Expected 0x10, got 0x%h", dout);
        end
        do_read();
        if (dout !== 8'h20) begin
            $fatal(1, "FAIL: Data order mismatch. Expected 0x20, got 0x%h", dout);
        end
        do_read();
        if (dout !== 8'h30) begin
            $fatal(1, "FAIL: Data order mismatch. Expected 0x30, got 0x%h", dout);
        end
        do_read();
        if (dout !== 8'h40) begin
            $fatal(1, "FAIL: Data order mismatch. Expected 0x40, got 0x%h", dout);
        end
        $display("Test 6 PASSED");

        // --------------------------------------------------------
        // Test 7: Wrap-around behavior
        // --------------------------------------------------------
        $display("Test 7: Wrap-around behavior");
        test_num = 7;
        apply_reset();

        // Write 4, read 2, write 2 more to test wrap-around
        do_write(8'hAA);
        do_write(8'hBB);
        do_write(8'hCC);
        do_write(8'hDD);

        do_read(); // AA
        do_read(); // BB

        do_write(8'hEE);
        do_write(8'hFF);

        // Now read remaining: CC, DD, EE, FF
        do_read();
        if (dout !== 8'hCC) begin
            $fatal(1, "FAIL: Wrap-around data mismatch. Expected 0xCC, got 0x%h", dout);
        end
        do_read();
        if (dout !== 8'hDD) begin
            $fatal(1, "FAIL: Wrap-around data mismatch. Expected 0xDD, got 0x%h", dout);
        end
        do_read();
        if (dout !== 8'hEE) begin
            $fatal(1, "FAIL: Wrap-around data mismatch. Expected 0xEE, got 0x%h", dout);
        end
        do_read();
        if (dout !== 8'hFF) begin
            $fatal(1, "FAIL: Wrap-around data mismatch. Expected 0xFF, got 0x%h", dout);
        end
        check_outputs();
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: FIFO not empty after wrap-around test");
        end
        $display("Test 7 PASSED");

        // --------------------------------------------------------
        // Test 8: Simultaneous read and write (empty FIFO)
        // --------------------------------------------------------
        $display("Test 8: Simultaneous read/write on empty FIFO");
        test_num = 8;
        apply_reset();

        // Write and read simultaneously on empty FIFO
        // Read should be ignored (empty), write should succeed
        din = 8'h55;
        we  = 1'b1;
        re  = 1'b1;
        @(posedge clk);
        we  = 1'b0;
        re  = 1'b0;
        // Wait one cycle for DUT to propagate outputs
        @(posedge clk);
        // Expected: write succeeds, read ignored
        expected_mem[expected_wp] = din;
        expected_wp = expected_wp + 1;
        // wp != rp, so gb stays 0
        compute_expected_flags();
        check_outputs();
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: FIFO should not be empty after simultaneous write/read on empty");
        end
        // Read back to verify
        do_read();
        if (dout !== 8'h55) begin
            $fatal(1, "FAIL: Data mismatch after simultaneous write/read on empty. Expected 0x55, got 0x%h", dout);
        end
        $display("Test 8 PASSED");

        // --------------------------------------------------------
        // Test 9: Simultaneous read and write (full FIFO)
        // --------------------------------------------------------
        $display("Test 9: Simultaneous read/write on full FIFO");
        test_num = 9;
        apply_reset();

        // Fill FIFO
        do_write(8'h01);
        do_write(8'h02);
        do_write(8'h03);
        do_write(8'h04);
        // FIFO is full

        // Simultaneous read and write on full FIFO
        // Read should succeed, write should be ignored
        din = 8'hFF;
        we  = 1'b1;
        re  = 1'b1;
        @(posedge clk);
        we  = 1'b0;
        re  = 1'b0;
        // Wait one cycle for DUT to propagate outputs
        @(posedge clk);
        // Expected: read succeeds (output 0x01), write ignored
        expected_dout = expected_mem[expected_rp];
        expected_rp = expected_rp + 1;
        // wp != rp after read, so gb should be 0
        expected_gb = 1'b0;
        compute_expected_flags();
        check_outputs();
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: FIFO should not be full after simultaneous read/write on full");
        end
        if (dout !== 8'h01) begin
            $fatal(1, "FAIL: Data mismatch after simultaneous read/write on full. Expected 0x01, got 0x%h", dout);
        end
        $display("Test 9 PASSED");

        // --------------------------------------------------------
        // Test 10: Simultaneous read and write (neither full nor empty)
        // --------------------------------------------------------
        $display("Test 10: Simultaneous read/write with 2 elements");
        test_num = 10;
        apply_reset();

        // Write 2 elements
        do_write(8'hAA);
        do_write(8'hBB);

        // Simultaneous read and write
        din = 8'hCC;
        we  = 1'b1;
        re  = 1'b1;
        @(posedge clk);
        we  = 1'b0;
        re  = 1'b0;
        // Wait one cycle for DUT to propagate outputs
        @(posedge clk);
        // Expected: read AA, write CC
        expected_dout = expected_mem[expected_rp];
        expected_rp = expected_rp + 1;
        expected_mem[expected_wp] = din;
        expected_wp = expected_wp + 1;
        // wp and rp both incremented, gb unchanged
        compute_expected_flags();
        check_outputs();
        if (dout !== 8'hAA) begin
            $fatal(1, "FAIL: Data mismatch after simultaneous read/write. Expected 0xAA, got 0x%h", dout);
        end
        // Read remaining: BB, CC
        do_read();
        if (dout !== 8'hBB) begin
            $fatal(1, "FAIL: Data mismatch. Expected 0xBB, got 0x%h", dout);
        end
        do_read();
        if (dout !== 8'hCC) begin
            $fatal(1, "FAIL: Data mismatch. Expected 0xCC, got 0x%h", dout);
        end
        check_outputs();
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: FIFO not empty after simultaneous test");
        end
        $display("Test 10 PASSED");

        // --------------------------------------------------------
        // Test 11: Reset during operation
        // --------------------------------------------------------
        $display("Test 11: Reset during operation");
        test_num = 11;
        apply_reset();

        do_write(8'h11);
        do_write(8'h22);
        // Apply reset mid-operation
        apply_reset();
        check_outputs();
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: FIFO not empty after mid-operation reset");
        end
        // Verify we can write and read after reset
        do_write(8'h33);
        do_read();
        if (dout !== 8'h33) begin
            $fatal(1, "FAIL: Data mismatch after post-reset operation. Expected 0x33, got 0x%h", dout);
        end
        $display("Test 11 PASSED");

        // --------------------------------------------------------
        // Test 12: Clear during operation
        // --------------------------------------------------------
        $display("Test 12: Clear during operation");
        test_num = 12;
        apply_reset();

        do_write(8'hAA);
        do_write(8'hBB);
        do_write(8'hCC);
        // Apply clear mid-operation
        apply_clear();
        check_outputs();
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: FIFO not empty after mid-operation clear");
        end
        // Verify we can write and read after clear
        do_write(8'hDD);
        do_read();
        if (dout !== 8'hDD) begin
            $fatal(1, "FAIL: Data mismatch after post-clear operation. Expected 0xDD, got 0x%h", dout);
        end
        $display("Test 12 PASSED");

        // --------------------------------------------------------
        // Test 13: Full-Empty-Full cycle (stress gray bit)
        // --------------------------------------------------------
        $display("Test 13: Full-Empty-Full cycle");
        test_num = 13;
        apply_reset();

        // Fill
        do_write(8'h01);
        do_write(8'h02);
        do_write(8'h03);
        do_write(8'h04);
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: FIFO not full after fill");
        end

        // Empty
        do_read();
        do_read();
        do_read();
        do_read();
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: FIFO not empty after drain");
        end

        // Fill again
        do_write(8'h05);
        do_write(8'h06);
        do_write(8'h07);
        do_write(8'h08);
        if (full !== 1'b1) begin
            $fatal(1, "FAIL: FIFO not full after second fill");
        end

        // Read back and verify
        do_read();
        if (dout !== 8'h05) begin
            $fatal(1, "FAIL: Data mismatch after full-empty-full. Expected 0x05, got 0x%h", dout);
        end
        do_read();
        if (dout !== 8'h06) begin
            $fatal(1, "FAIL: Data mismatch. Expected 0x06, got 0x%h", dout);
        end
        do_read();
        if (dout !== 8'h07) begin
            $fatal(1, "FAIL: Data mismatch. Expected 0x07, got 0x%h", dout);
        end
        do_read();
        if (dout !== 8'h08) begin
            $fatal(1, "FAIL: Data mismatch. Expected 0x08, got 0x%h", dout);
        end
        $display("Test 13 PASSED");

        // --------------------------------------------------------
        // Test 14: Write enable and read enable deasserted
        // --------------------------------------------------------
        $display("Test 14: No operation stability");
        test_num = 14;
        apply_reset();

        do_write(8'h99);
        // No operation for a cycle
        we = 1'b0;
        re = 1'b0;
        @(posedge clk);
        // Wait one cycle for DUT to propagate outputs
        @(posedge clk);
        check_outputs();
        // State should be unchanged
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: Empty flag changed with no operation");
        end
        // Read back to verify data preserved
        do_read();
        if (dout !== 8'h99) begin
            $fatal(1, "FAIL: Data not preserved during no-op. Expected 0x99, got 0x%h", dout);
        end
        $display("Test 14 PASSED");

        // --------------------------------------------------------
        // Test 15: Flag transitions
        // --------------------------------------------------------
        $display("Test 15: Flag transitions");
        test_num = 15;
        apply_reset();

        // Check initial state
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: Initial empty flag not set");
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: Initial full flag set");
        end

        // Write one -> not empty, not full
        do_write(8'h01);
        if (empty !== 1'b0 || full !== 1'b0) begin
            $fatal(1, "FAIL: Flags wrong after 1 write");
        end

        // Write three more -> full
        do_write(8'h02);
        do_write(8'h03);
        do_write(8'h04);
        if (empty !== 1'b0 || full !== 1'b1) begin
            $fatal(1, "FAIL: Flags wrong when full");
        end

        // Read one -> not full, not empty
        do_read();
        if (empty !== 1'b0 || full !== 1'b0) begin
            $fatal(1, "FAIL: Flags wrong after 1 read from full");
        end

        // Read three more -> empty
        do_read();
        do_read();
        do_read();
        if (empty !== 1'b1 || full !== 1'b0) begin
            $fatal(1, "FAIL: Flags wrong when empty");
        end
        $display("Test 15 PASSED");

        // --------------------------------------------------------
        // All tests passed
        // --------------------------------------------------------
        $display("============================================");
        $display("ALL TESTS PASSED");
        $display("============================================");
        $finish;
    end

endmodule
