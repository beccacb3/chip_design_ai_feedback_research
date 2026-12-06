`timescale 1ns/1ps

// ===== Requirement Group: REQ_ASYNC_RESET =====
module tb_REQ_ASYNC_RESET;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam DW = 8;

    // DUT signals
    logic clk;
    logic rst;
    logic clr;
    logic [DW:1] din;
    logic we;
    logic [DW:1] dout;
    logic re;
    logic full;
    logic empty;

    // DUT instantiation
    fifo4 #(.dw(DW)) dut (
        .clk(clk),
        .rst(rst),
        .clr(clr),
        .din(din),
        .we(we),
        .dout(dout),
        .re(re),
        .full(full),
        .empty(empty)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Task to apply reset
    task apply_reset();
        rst = 1'b0;
        #10;
        rst = 1'b1;
        #10;
    endtask

    // Task to check basic reset state (empty, full, and functional write/read)
    task check_reset_state();
        // After reset, FIFO should be empty
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] After reset, empty flag should be 1, got %b", empty); end
        end
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] After reset, full flag should be 0, got %b", full); end
        end
        // Verify internal state by performing a read and checking empty remains
        // (since FIFO is empty, read should not change state)
        re = 1'b1;
        @(posedge clk);
        re = 1'b0;
        @(posedge clk);
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] After reset and read attempt, empty flag should remain 1, got %b", empty); end
        end
        // Verify write works after reset
        din = 8'hAA;
        we = 1'b1;
        @(posedge clk);
        we = 1'b0;
        @(posedge clk);
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] After reset and write, empty flag should be 0, got %b", empty); end
        end
        // Read back the written data (FIFO is not empty, so dout is valid)
        re = 1'b1;
        @(posedge clk);
        re = 1'b0;
        @(posedge clk);
        if (dout !== 8'hAA) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] After reset, write, and read, dout should be 8'hAA, got %h", dout); end
        end
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] After reset, write, and read, empty flag should be 1, got %b", empty); end
        end
    endtask

    // Task to check reset with we asserted
    task check_reset_with_we();
        // Write some data first
        din = 8'h55;
        we = 1'b1;
        @(posedge clk);
        we = 1'b0;
        @(posedge clk);
        // Now assert reset while we is high
        we = 1'b1;
        din = 8'hFF;
        rst = 1'b0;
        #10;
        rst = 1'b1;
        #10;
        we = 1'b0;
        // Check reset state
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] After reset with we asserted, empty flag should be 1, got %b", empty); end
        end
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] After reset with we asserted, full flag should be 0, got %b", full); end
        end
        // Verify FIFO is truly empty by writing and reading
        din = 8'h33;
        we = 1'b1;
        @(posedge clk);
        we = 1'b0;
        @(posedge clk);
        re = 1'b1;
        @(posedge clk);
        re = 1'b0;
        @(posedge clk);
        if (dout !== 8'h33) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] After reset with we, write/read data mismatch, expected 8'h33, got %h", dout); end
        end
    endtask

    // Task to check reset with re asserted
    task check_reset_with_re();
        // Write some data first
        din = 8'h77;
        we = 1'b1;
        @(posedge clk);
        we = 1'b0;
        @(posedge clk);
        // Now assert reset while re is high
        re = 1'b1;
        rst = 1'b0;
        #10;
        rst = 1'b1;
        #10;
        re = 1'b0;
        // Check reset state
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] After reset with re asserted, empty flag should be 1, got %b", empty); end
        end
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] After reset with re asserted, full flag should be 0, got %b", full); end
        end
        // Verify FIFO is truly empty by writing and reading
        din = 8'h11;
        we = 1'b1;
        @(posedge clk);
        we = 1'b0;
        @(posedge clk);
        re = 1'b1;
        @(posedge clk);
        re = 1'b0;
        @(posedge clk);
        if (dout !== 8'h11) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] After reset with re, write/read data mismatch, expected 8'h11, got %h", dout); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk = 1'b0;
        rst = 1'b1;
        clr = 1'b0;
        din = 8'h00;
        we = 1'b0;
        re = 1'b0;

        // Wait for initial stabilization
        #20;

        // Test 1: Basic reset assertion
        $display("Running test: reset_asserted");
        apply_reset();
        check_reset_state();

        // Test 2: Reset with write enable asserted
        $display("Running test: reset_asserted_with_we");
        apply_reset(); // Start from clean state
        check_reset_with_we();

        // Test 3: Reset with read enable asserted
        $display("Running test: reset_asserted_with_re");
        apply_reset(); // Start from clean state
        check_reset_with_re();

        // All tests passed
        $display("PASS: [REQ_ASYNC_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_CLEAR_OPERATION =====
module tb_REQ_CLEAR_OPERATION;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam DW = 8;

    // DUT signals
    logic clk;
    logic rst;
    logic clr;
    logic [DW:1] din;
    logic we;
    logic [DW:1] dout;
    logic re;
    logic full;
    logic empty;

    // Instantiate DUT
    fifo4 #(.dw(DW)) dut (
        .clk(clk),
        .rst(rst),
        .clr(clr),
        .din(din),
        .we(we),
        .dout(dout),
        .re(re),
        .full(full),
        .empty(empty)
    );

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // Expected state tracking
    logic [DW:1] expected_mem [0:3];
    logic [1:0]  expected_wp;
    logic [1:0]  expected_rp;
    logic        expected_gb;
    logic        expected_full;
    logic        expected_empty;

    // Task: Initialize expected state to default (empty FIFO)
    task automatic init_expected_state();
        expected_wp   = 2'b00;
        expected_rp   = 2'b00;
        expected_gb   = 1'b0;
        expected_full = 1'b0;
        expected_empty = 1'b1;
    endtask

    // Task: Apply reset sequence
    task automatic apply_reset();
        rst = 1'b0;
        clr = 1'b0;
        we  = 1'b0;
        re  = 1'b0;
        din = '0;
        @(negedge clk);
        rst = 1'b1;
        @(negedge clk);
        init_expected_state();
    endtask

    // Task: Wait for a few cycles to let DUT settle
    task automatic wait_cycles(input int n);
        repeat (n) @(negedge clk);
    endtask

    // Task: Check DUT outputs against expected state
    task automatic check_state(string reason);
        if (full !== expected_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: %s - full mismatch: DUT=%b, Expected=%b", reason, full, expected_full); end
        end
        if (empty !== expected_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: %s - empty mismatch: DUT=%b, Expected=%b", reason, empty, expected_empty); end
        end
    endtask

    // Task: Perform a write operation and update expected state
    task automatic do_write(input logic [DW:1] data);
        // Pre-condition: FIFO must not be full
        if (expected_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: Attempted write while FIFO expected full"); end
        end
        // Drive write
        @(negedge clk);
        we  = 1'b1;
        re  = 1'b0;
        din = data;
        clr = 1'b0;
        @(negedge clk);
        we  = 1'b0;
        // Update expected state
        expected_mem[expected_wp] = data;
        expected_wp = expected_wp + 2'b01;
        // Check if this write makes FIFO full
        if (expected_wp == expected_rp) begin
            expected_gb   = 1'b1;
            expected_full = 1'b1;
            expected_empty = 1'b0;
        end else begin
            expected_gb   = 1'b0;
            expected_full = 1'b0;
            expected_empty = 1'b0;
        end
    endtask

    // Task: Perform a read operation and update expected state
    task automatic do_read();
        // Pre-condition: FIFO must not be empty
        if (expected_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: Attempted read while FIFO expected empty"); end
        end
        @(negedge clk);
        re  = 1'b1;
        we  = 1'b0;
        clr = 1'b0;
        @(negedge clk);
        re  = 1'b0;
        // Update expected state
        expected_rp = expected_rp + 2'b01;
        if (expected_wp == expected_rp) begin
            expected_gb   = 1'b0;
            expected_full = 1'b0;
            expected_empty = 1'b1;
        end else begin
            expected_gb   = 1'b0;
            expected_full = 1'b0;
            expected_empty = 1'b0;
        end
    endtask

    // Task: Assert clear and check that FIFO becomes empty
    task automatic assert_clear_and_check(string scenario);
        @(negedge clk);
        clr = 1'b1;
        we  = 1'b0;
        re  = 1'b0;
        @(negedge clk);
        clr = 1'b0;
        // After clear, FIFO must be empty: wp=0, rp=0, gb=0
        init_expected_state();
        check_state(scenario);
        // Additional check: after clear, a read should not be possible (empty)
        // and a write should be possible (not full)
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: %s - FIFO not empty after clear", scenario); end
        end
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: %s - FIFO full after clear", scenario); end
        end
    endtask

    // Task: Verify FIFO is empty and ready for new operations after clear
    task automatic verify_clear_effect(string scenario);
        // After clear, FIFO must be empty
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: %s - FIFO not empty after clear", scenario); end
        end
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: %s - FIFO full after clear", scenario); end
        end
        // Verify that a write followed by a read works correctly,
        // proving the FIFO is ready for new operations
        do_write(8'h5A);
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: %s - FIFO still empty after post-clear write", scenario); end
        end
        do_read();
        if (dout !== 8'h5A) begin
            begin if (!__req_done) $fatal(1, "FAIL: %s - unexpected data after post-clear write/read: %h", scenario, dout); end
        end
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: %s - FIFO not empty after post-clear read", scenario); end
        end
    endtask

    // -------------------------------------------------------------------------
    // Test procedures
    // -------------------------------------------------------------------------
    initial begin
        // Initialize
        clk = 1'b0;
        rst = 1'b0;
        clr = 1'b0;
        we  = 1'b0;
        re  = 1'b0;
        din = '0;

        // Apply reset
        apply_reset();
        wait_cycles(2);

        // ============================================================
        // Scenario 1: clear_asserted
        // Description: Assert clear when FIFO is empty, partially filled, and full.
        // ============================================================
        $display("--- Test: clear_asserted ---");

        // 1a: Clear when empty
        assert_clear_and_check("clear_asserted_empty");
        verify_clear_effect("clear_asserted_empty");

        // 1b: Clear when partially filled (2 entries)
        apply_reset();
        wait_cycles(2);
        do_write(8'hAA);
        do_write(8'hBB);
        check_state("clear_asserted_partial_before_clear");
        assert_clear_and_check("clear_asserted_partial");
        verify_clear_effect("clear_asserted_partial");

        // 1c: Clear when full (4 entries)
        apply_reset();
        wait_cycles(2);
        do_write(8'h11);
        do_write(8'h22);
        do_write(8'h33);
        do_write(8'h44);
        check_state("clear_asserted_full_before_clear");
        assert_clear_and_check("clear_asserted_full");
        verify_clear_effect("clear_asserted_full");

        // ============================================================
        // Scenario 2: clear_asserted_with_we
        // Description: Assert clear while write enable is active.
        // ============================================================
        $display("--- Test: clear_asserted_with_we ---");

        // Fill FIFO partially
        apply_reset();
        wait_cycles(2);
        do_write(8'hA1);
        do_write(8'hA2);
        check_state("clear_asserted_with_we_before");

        // Assert clear and we simultaneously
        @(negedge clk);
        clr = 1'b1;
        we  = 1'b1;
        re  = 1'b0;
        din = 8'hFF; // Attempt to write while clearing
        @(negedge clk);
        clr = 1'b0;
        we  = 1'b0;
        // Clear should take precedence: FIFO must be empty
        init_expected_state();
        check_state("clear_asserted_with_we_after");
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: clear_asserted_with_we - FIFO not empty after clear+we"); end
        end
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: clear_asserted_with_we - FIFO full after clear+we"); end
        end

        // Verify that the FIFO is ready for new operations after clear+we
        // The specification requires wp=0, rp=0, gb=0 after clear.
        // A subsequent write should store data at address 0, and a read
        // should return that data, regardless of what was in memory before.
        do_write(8'h5A);
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: clear_asserted_with_we - FIFO still empty after post-clear write"); end
        end
        do_read();
        if (dout !== 8'h5A) begin
            begin if (!__req_done) $fatal(1, "FAIL: clear_asserted_with_we - unexpected data after post-clear write/read: %h", dout); end
        end
        check_state("clear_asserted_with_we_final");

        // ============================================================
        // Scenario 3: clear_asserted_with_re
        // Description: Assert clear while read enable is active.
        // ============================================================
        $display("--- Test: clear_asserted_with_re ---");

        // Fill FIFO partially
        apply_reset();
        wait_cycles(2);
        do_write(8'hB1);
        do_write(8'hB2);
        check_state("clear_asserted_with_re_before");

        // Assert clear and re simultaneously
        @(negedge clk);
        clr = 1'b1;
        re  = 1'b1;
        we  = 1'b0;
        @(negedge clk);
        clr = 1'b0;
        re  = 1'b0;
        // Clear should take precedence: FIFO must be empty
        init_expected_state();
        check_state("clear_asserted_with_re_after");
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: clear_asserted_with_re - FIFO not empty after clear+re"); end
        end
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: clear_asserted_with_re - FIFO full after clear+re"); end
        end

        // Verify that the FIFO is ready for new operations after clear+re
        do_write(8'h6B);
        do_read();
        if (dout !== 8'h6B) begin
            begin if (!__req_done) $fatal(1, "FAIL: clear_asserted_with_re - unexpected data after post-clear write/read: %h", dout); end
        end
        check_state("clear_asserted_with_re_final");

        // ============================================================
        // Additional corner: clear during reset
        // ============================================================
        $display("--- Test: clear_during_reset ---");
        apply_reset();
        wait_cycles(2);
        // Assert clear while rst is still active (low)
        rst = 1'b0;
        @(negedge clk);
        clr = 1'b1;
        @(negedge clk);
        clr = 1'b0;
        rst = 1'b1;
        @(negedge clk);
        init_expected_state();
        check_state("clear_during_reset");
        verify_clear_effect("clear_during_reset");

        // ============================================================
        // All tests passed
        // ============================================================
        $display("ALL TESTS PASSED");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_WRITE_OPERATION =====
module tb_REQ_WRITE_OPERATION;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam DW = 8;

    // DUT signals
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
    logic [DW:1] expected_mem [0:3];
    logic [1:0]  expected_wp;
    logic [1:0]  expected_rp;
    logic        expected_gb;
    logic        expected_full;
    logic        expected_empty;

    // Test control
    integer test_num;
    integer i;

    // DUT instantiation
    fifo4 #(.dw(DW)) dut (
        .clk(clk),
        .rst(rst),
        .clr(clr),
        .din(din),
        .we(we),
        .dout(dout),
        .re(re),
        .full(full),
        .empty(empty)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Task to initialize expected state after reset
    task automatic init_expected_state();
        expected_wp   = 2'b00;
        expected_rp   = 2'b00;
        expected_gb   = 1'b0;
        expected_full = 1'b0;
        expected_empty = 1'b1;
        for (i = 0; i < 4; i++) begin
            expected_mem[i] = {DW{1'b0}};
        end
    endtask

    // Task to apply reset and wait for DUT to settle
    task automatic apply_reset();
        rst = 1'b0;
        clr = 1'b0;
        we  = 1'b0;
        re  = 1'b0;
        din = {DW{1'b0}};
        @(posedge clk);
        rst = 1'b1;
        // Wait additional cycles for DUT outputs to settle after reset deassertion
        @(posedge clk);
        @(posedge clk);
        init_expected_state();
        // Verify DUT outputs are valid after reset
        #1;
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] After reset: full flag mismatch. Expected 0, got %b", full); end
        end
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] After reset: empty flag mismatch. Expected 1, got %b", empty); end
        end
    endtask

    // Task to apply clear
    task automatic apply_clear();
        @(negedge clk);
        clr = 1'b1;
        @(posedge clk);
        @(negedge clk);
        clr = 1'b0;
        @(posedge clk);
        @(posedge clk);
        init_expected_state();
        #1;
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] After clear: full flag mismatch. Expected 0, got %b", full); end
        end
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] After clear: empty flag mismatch. Expected 1, got %b", empty); end
        end
    endtask

    // Task to perform a write operation and check results
    task automatic write_check(input [DW:1] data, input bit expect_success);
        // Drive stimulus before rising edge
        @(negedge clk);
        din = data;
        we  = 1'b1;
        re  = 1'b0;
        clr = 1'b0;
        rst = 1'b1;

        // Update expected state if write should succeed
        if (expect_success) begin
            expected_mem[expected_wp] = data;
            expected_wp = expected_wp + 2'b01;
            // Check if FIFO becomes full
            if ((expected_wp == expected_rp) && !expected_gb) begin
                expected_gb   = 1'b1;
                expected_full = 1'b1;
                expected_empty = 1'b0;
            end else begin
                expected_empty = 1'b0;
            end
        end

        // Sample after rising edge
        @(posedge clk);
        #1; // Small delay to allow outputs to settle

        // Check full flag
        if (full !== expected_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Test %0d: full flag mismatch. Expected %b, got %b",
                   test_num, expected_full, full); end
        end

        // Check empty flag
        if (empty !== expected_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Test %0d: empty flag mismatch. Expected %b, got %b",
                   test_num, expected_empty, empty); end
        end

        // Deassert we
        @(negedge clk);
        we = 1'b0;
        @(posedge clk);
    endtask

    // Task to read and verify data
    task automatic read_check(input [DW:1] expected_data, input bit expect_success);
        @(negedge clk);
        re  = 1'b1;
        we  = 1'b0;
        clr = 1'b0;
        rst = 1'b1;

        if (expect_success) begin
            expected_rp = expected_rp + 2'b01;
            if ((expected_wp == expected_rp) && expected_gb) begin
                expected_gb   = 1'b0;
                expected_full = 1'b0;
                expected_empty = 1'b1;
            end else begin
                expected_full = 1'b0;
                expected_empty = 1'b0;
            end
        end

        @(posedge clk);
        #1;

        if (expect_success) begin
            if (dout !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Test %0d: read data mismatch. Expected %h, got %h",
                       test_num, expected_data, dout); end
            end
        end

        if (full !== expected_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Test %0d: full flag mismatch after read. Expected %b, got %b",
                   test_num, expected_full, full); end
        end

        if (empty !== expected_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Test %0d: empty flag mismatch after read. Expected %b, got %b",
                   test_num, expected_empty, empty); end
        end

        @(negedge clk);
        re = 1'b0;
        @(posedge clk);
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        test_num = 0;

        // Apply reset
        apply_reset();

        // ============================================
        // Test 1: write_when_empty (write to first slot)
        // ============================================
        test_num = 1;
        $display("Test %0d: write_when_empty (write to first slot)", test_num);
        write_check(8'hA5, 1'b1); // Write A5 to slot 0
        // Verify by reading back
        read_check(8'hA5, 1'b1);

        // ============================================
        // Test 2: write_to_first_slot after reset
        // ============================================
        test_num = 2;
        $display("Test %0d: write_to_first_slot after reset", test_num);
        apply_reset();
        write_check(8'h5A, 1'b1); // Write 5A to slot 0
        read_check(8'h5A, 1'b1);

        // ============================================
        // Test 3: write_when_not_full (multiple writes)
        // ============================================
        test_num = 3;
        $display("Test %0d: write_when_not_full (fill FIFO)", test_num);
        apply_reset();
        write_check(8'h11, 1'b1); // slot 0
        write_check(8'h22, 1'b1); // slot 1
        write_check(8'h33, 1'b1); // slot 2
        write_check(8'h44, 1'b1); // slot 3 (should become full)
        // Verify full flag
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Test %0d: FIFO should be full after 4 writes", test_num); end
        end
        // Read back all data in order
        read_check(8'h11, 1'b1);
        read_check(8'h22, 1'b1);
        read_check(8'h33, 1'b1);
        read_check(8'h44, 1'b1);

        // ============================================
        // Test 4: write_to_last_slot (wrap-around)
        // ============================================
        test_num = 4;
        $display("Test %0d: write_to_last_slot (wrap-around)", test_num);
        apply_reset();
        // Write 3 items, read 2, then write 2 more to test wrap
        write_check(8'hAA, 1'b1); // slot 0
        write_check(8'hBB, 1'b1); // slot 1
        write_check(8'hCC, 1'b1); // slot 2
        read_check(8'hAA, 1'b1);  // read slot 0
        read_check(8'hBB, 1'b1);  // read slot 1
        // Now wp=3, rp=2
        write_check(8'hDD, 1'b1); // slot 3 (last slot)
        write_check(8'hEE, 1'b1); // slot 0 (wrap to first slot)
        // Verify by reading
        read_check(8'hCC, 1'b1);  // slot 2
        read_check(8'hDD, 1'b1);  // slot 3
        read_check(8'hEE, 1'b1);  // slot 0

        // ============================================
        // Test 5: write when full (should be ignored)
        // ============================================
        test_num = 5;
        $display("Test %0d: write when full (should be ignored)", test_num);
        apply_reset();
        write_check(8'h11, 1'b1); // slot 0
        write_check(8'h22, 1'b1); // slot 1
        write_check(8'h33, 1'b1); // slot 2
        write_check(8'h44, 1'b1); // slot 3, full
        // Attempt write when full
        write_check(8'hFF, 1'b0); // should be ignored
        // Read back to verify data integrity
        read_check(8'h11, 1'b1);
        read_check(8'h22, 1'b1);
        read_check(8'h33, 1'b1);
        read_check(8'h44, 1'b1);
        // FIFO should be empty now
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Test %0d: FIFO should be empty after reading all", test_num); end
        end

        // ============================================
        // Test 6: clear operation and write after clear
        // ============================================
        test_num = 6;
        $display("Test %0d: clear operation and write after clear", test_num);
        apply_reset();
        write_check(8'h11, 1'b1);
        write_check(8'h22, 1'b1);
        apply_clear();
        // After clear, should be empty
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Test %0d: FIFO should be empty after clear", test_num); end
        end
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Test %0d: FIFO should not be full after clear", test_num); end
        end
        // Write after clear
        write_check(8'h99, 1'b1);
        read_check(8'h99, 1'b1);

        // ============================================
        // Test 7: write pointer wrap-around verification
        // ============================================
        test_num = 7;
        $display("Test %0d: write pointer wrap-around verification", test_num);
        apply_reset();
        // Fill FIFO
        write_check(8'h01, 1'b1);
        write_check(8'h02, 1'b1);
        write_check(8'h03, 1'b1);
        write_check(8'h04, 1'b1);
        // Read one
        read_check(8'h01, 1'b1);
        // Write one (should go to slot 0, wrapping)
        write_check(8'h05, 1'b1);
        // Read remaining
        read_check(8'h02, 1'b1);
        read_check(8'h03, 1'b1);
        read_check(8'h04, 1'b1);
        read_check(8'h05, 1'b1);

        // ============================================
        // Test 8: write with we=0 (should not write)
        // ============================================
        test_num = 8;
        $display("Test %0d: write with we=0 (should not write)", test_num);
        apply_reset();
        // Drive data but keep we=0
        @(negedge clk);
        din = 8'hFF;
        we  = 1'b0;
        re  = 1'b0;
        @(posedge clk);
        #1;
        // FIFO should still be empty
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Test %0d: FIFO should be empty when we=0", test_num); end
        end
        // Now do a real write and read back
        write_check(8'hAB, 1'b1);
        read_check(8'hAB, 1'b1);

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_WRITE_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_READ_OPERATION =====
module tb_REQ_READ_OPERATION;
    reg __req_done = 1'b0;
    // DUT parameters and local constants
    localparam DW = 8;
    localparam FIFO_DEPTH = 4;

    // DUT interface signals
    logic clk;
    logic rst;
    logic clr;
    logic [DW:1] din;
    logic we;
    logic [DW:1] dout;
    logic re;
    logic full;
    logic empty;

    // Instantiate DUT
    fifo4 #(.dw(DW)) dut (
        .clk(clk),
        .rst(rst),
        .clr(clr),
        .din(din),
        .we(we),
        .dout(dout),
        .re(re),
        .full(full),
        .empty(empty)
    );

    // Expected state tracking
    logic [DW:1] expected_mem [0:FIFO_DEPTH-1];
    logic [1:0] expected_rp;
    logic [1:0] expected_wp;
    logic expected_gb;

    // Clock generation
    always #5 clk = ~clk;

    // Task to initialize DUT and expected state
    task automatic init_dut();
        clk = 0;
        rst = 1;
        clr = 0;
        din = '0;
        we = 0;
        re = 0;
        // Apply reset
        @(negedge clk);
        rst = 0;
        @(negedge clk);
        rst = 1;
        @(negedge clk);
        // Initialize expected state
        expected_rp = 2'b00;
        expected_wp = 2'b00;
        expected_gb = 1'b0;
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            expected_mem[i] = '0;
        end
    endtask

    // Task to perform a write operation and update expected state
    task automatic write_fifo(input logic [DW:1] data);
        // Wait for a non-full condition if needed
        if (full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Attempted write while FIFO full"); end
        end
        @(negedge clk);
        din = data;
        we = 1;
        re = 0;
        @(negedge clk);
        we = 0;
        // Update expected state after write completes
        expected_mem[expected_wp] = data;
        expected_wp = expected_wp + 2'b01;
        // Update gray bit: if wp catches up to rp, set gb
        if (expected_wp == expected_rp) begin
            expected_gb = 1'b1;
        end
    endtask

    // Task to perform a read operation and check results
    task automatic read_and_check(input logic [DW:1] expected_data);
        if (empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Attempted read while FIFO empty"); end
        end
        // Assert re on negedge, DUT samples on next posedge
        @(negedge clk);
        re = 1;
        we = 0;
        // Wait for posedge where DUT samples re=1 and updates dout
        @(posedge clk);
        // Now dout should be valid; sample it
        @(negedge clk);
        if (dout !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Read data mismatch. Expected: %h, Got: %h",
                   expected_data, dout); end
        end
        re = 0;
        // Update expected state after read
        expected_rp = expected_rp + 2'b01;
        // If we read and gb was set, clear it (was full, now not full)
        if (expected_gb == 1'b1) begin
            expected_gb = 1'b0;
        end
    endtask

    // Task to check empty/full flags
    task automatic check_flags();
        logic expected_empty;
        logic expected_full;
        expected_empty = (expected_wp == expected_rp) && (expected_gb == 1'b0);
        expected_full  = (expected_wp == expected_rp) && (expected_gb == 1'b1);
        if (empty !== expected_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Empty flag mismatch. Expected: %b, Got: %b",
                   expected_empty, empty); end
        end
        if (full !== expected_full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Full flag mismatch. Expected: %b, Got: %b",
                   expected_full, full); end
        end
    endtask

    // Task to fill FIFO completely
    task automatic fill_fifo();
        for (int i = 0; i < FIFO_DEPTH; i++) begin
            write_fifo(i + 1); // Write distinct values 1,2,3,4
        end
    endtask

    // Main test sequence
    initial begin
        init_dut();

        // Verify initial empty state
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO not empty after reset"); end
        end
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO full after reset"); end
        end

        // ------------------------------------------------------------
        // Scenario: read_when_not_empty
        // Write one value, read it back, verify pointer increment
        // ------------------------------------------------------------
        $display("Test: read_when_not_empty");
        write_fifo(8'hAA);
        check_flags();
        if (empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO empty after write"); end
        end
        // Read back
        read_and_check(8'hAA);
        check_flags();
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO not empty after reading last element"); end
        end
        // Verify rp incremented
        if (expected_rp != 2'b01) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Read pointer not incremented after read. Expected: 1, Got: %d",
                   expected_rp); end
        end

        // ------------------------------------------------------------
        // Scenario: read_from_first_slot
        // Fill FIFO, read first element (slot 0), verify data and pointer
        // ------------------------------------------------------------
        $display("Test: read_from_first_slot");
        init_dut();
        fill_fifo(); // Writes 1,2,3,4 to slots 0,1,2,3
        check_flags();
        if (!full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO not full after 4 writes"); end
        end
        // Read first element (slot 0, value 1)
        read_and_check(8'h01);
        check_flags();
        if (full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO still full after read from full state"); end
        end
        if (expected_rp != 2'b01) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Read pointer not 1 after reading first slot"); end
        end

        // ------------------------------------------------------------
        // Scenario: read_from_last_slot
        // Read remaining elements until last slot (slot 3), verify wrap-around
        // ------------------------------------------------------------
        $display("Test: read_from_last_slot");
        // Read second element (slot 1, value 2)
        read_and_check(8'h02);
        // Read third element (slot 2, value 3)
        read_and_check(8'h03);
        // Now read last element (slot 3, value 4)
        read_and_check(8'h04);
        check_flags();
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO not empty after reading all elements"); end
        end
        // Verify rp wrapped around to 0
        if (expected_rp != 2'b00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Read pointer did not wrap to 0 after reading last slot. Got: %d",
                   expected_rp); end
        end

        // ------------------------------------------------------------
        // Scenario: read_when_full
        // Fill FIFO, read while full, verify data and state transitions
        // ------------------------------------------------------------
        $display("Test: read_when_full");
        init_dut();
        fill_fifo(); // Writes 1,2,3,4
        check_flags();
        if (!full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO not full before read_when_full test"); end
        end
        // Read while full
        read_and_check(8'h01);
        check_flags();
        if (full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO still full after read from full state"); end
        end
        if (empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO empty after single read from full state"); end
        end
        // Verify we can write again (not full)
        write_fifo(8'h55);
        check_flags();
        if (!full) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO not full after write following read from full"); end
        end
        // Read all to verify data integrity
        read_and_check(8'h02);
        read_and_check(8'h03);
        read_and_check(8'h04);
        read_and_check(8'h55);
        check_flags();
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO not empty after reading all elements in read_when_full test"); end
        end

        // ------------------------------------------------------------
        // Additional corner case: read pointer wrap-around verification
        // Fill, read 4, write 1, read 1 to verify wrap-around
        // ------------------------------------------------------------
        $display("Test: read_pointer_wraparound");
        init_dut();
        // Write 4 values
        for (int i = 0; i < 4; i++) begin
            write_fifo(i + 10);
        end
        // Read 4 values (rp wraps to 0)
        for (int i = 0; i < 4; i++) begin
            read_and_check(i + 10);
        end
        // Write one more (should go to slot 0)
        write_fifo(8'hFF);
        // Read it back
        read_and_check(8'hFF);
        check_flags();
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO not empty after wrap-around test"); end
        end

        // ------------------------------------------------------------
        // Verify clear operation resets pointers
        // ------------------------------------------------------------
        $display("Test: clear_operation");
        init_dut();
        write_fifo(8'h11);
        write_fifo(8'h22);
        // Assert clear
        @(negedge clk);
        clr = 1;
        @(negedge clk);
        clr = 0;
        // Update expected state after clear
        expected_rp = 2'b00;
        expected_wp = 2'b00;
        expected_gb = 1'b0;
        check_flags();
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO not empty after clear"); end
        end
        // Write and read to verify functionality after clear
        write_fifo(8'h33);
        read_and_check(8'h33);
        check_flags();
        if (!empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] FIFO not empty after clear and single read"); end
        end

        $display("PASS: [REQ_READ_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_FULL_FLAG =====
module tb_REQ_FULL_FLAG;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam DW = 8;

    // DUT signals
    logic clk;
    logic rst;
    logic clr;
    logic [DW:1] din;
    logic we;
    logic [DW:1] dout;
    logic re;
    logic full;
    logic empty;

    // Instantiate DUT
    fifo4 #(.dw(DW)) dut (
        .clk(clk),
        .rst(rst),
        .clr(clr),
        .din(din),
        .we(we),
        .dout(dout),
        .re(re),
        .full(full),
        .empty(empty)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Test variables
    integer test_num;
    integer i;
    logic [DW:1] expected_data [0:3];
    integer write_count;
    integer read_count;
    logic [1:0] expected_wp;
    logic [1:0] expected_rp;
    logic expected_gb;

    // Task to initialize DUT via reset with extended duration
    task automatic reset_dut();
        rst = 1'b0;
        clr = 1'b0;
        we = 1'b0;
        re = 1'b0;
        din = {DW{1'b0}};
        repeat (3) @(posedge clk);
        rst = 1'b1;
        repeat (2) @(posedge clk);
    endtask

    // Task to clear DUT via clr
    task automatic clear_dut();
        @(negedge clk);
        clr = 1'b1;
        @(posedge clk);
        clr = 1'b0;
        @(negedge clk);
    endtask

    // Task to write one word to FIFO
    task automatic write_fifo(input logic [DW:1] data);
        @(negedge clk);
        din = data;
        we = 1'b1;
        re = 1'b0;
        @(posedge clk);
        we = 1'b0;
        @(negedge clk);
    endtask

    // Task to read one word from FIFO
    task automatic read_fifo();
        @(negedge clk);
        we = 1'b0;
        re = 1'b1;
        @(posedge clk);
        re = 1'b0;
        @(negedge clk);
    endtask

    // Task to check full flag
    task automatic check_full(input logic expected, input string reason);
        @(negedge clk);
        if (full !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: Test %0d - Full flag mismatch. Expected %b, got %b. Reason: %s",
                   test_num, expected, full, reason); end
        end
    endtask

    // Task to check empty flag
    task automatic check_empty(input logic expected, input string reason);
        @(negedge clk);
        if (empty !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: Test %0d - Empty flag mismatch. Expected %b, got %b. Reason: %s",
                   test_num, expected, empty, reason); end
        end
    endtask

    // Task to check dout
    task automatic check_dout(input logic [DW:1] expected, input string reason);
        @(negedge clk);
        if (dout !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: Test %0d - Dout mismatch. Expected %h, got %h. Reason: %s",
                   test_num, expected, dout, reason); end
        end
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        test_num = 0;
        write_count = 0;
        read_count = 0;
        expected_wp = 2'b00;
        expected_rp = 2'b00;
        expected_gb = 1'b0;

        // Initialize expected data array
        for (i = 0; i < 4; i++) begin
            expected_data[i] = {DW{1'b0}};
        end

        // Test 1: Reset state - FIFO should be empty, not full
        test_num = 1;
        reset_dut();
        check_full(1'b0, "After reset, FIFO should not be full");
        check_empty(1'b1, "After reset, FIFO should be empty");

        // Test 2: Write one word - FIFO should not be full
        test_num = 2;
        write_fifo(8'hAA);
        expected_data[0] = 8'hAA;
        write_count = 1;
        expected_wp = 2'b01;
        check_full(1'b0, "After 1 write, FIFO should not be full");
        check_empty(1'b0, "After 1 write, FIFO should not be empty");

        // Test 3: Write second word - FIFO should not be full
        test_num = 3;
        write_fifo(8'hBB);
        expected_data[1] = 8'hBB;
        write_count = 2;
        expected_wp = 2'b10;
        check_full(1'b0, "After 2 writes, FIFO should not be full");
        check_empty(1'b0, "After 2 writes, FIFO should not be empty");

        // Test 4: Write third word - FIFO should not be full
        test_num = 4;
        write_fifo(8'hCC);
        expected_data[2] = 8'hCC;
        write_count = 3;
        expected_wp = 2'b11;
        check_full(1'b0, "After 3 writes, FIFO should not be full");
        check_empty(1'b0, "After 3 writes, FIFO should not be empty");

        // Test 5: Write fourth word - FIFO should become full
        // This is the key test: fifo_is_full
        test_num = 5;
        write_fifo(8'hDD);
        expected_data[3] = 8'hDD;
        write_count = 4;
        expected_wp = 2'b00; // wraps around
        expected_gb = 1'b1;  // gray bit set when wp == rp after write
        check_full(1'b1, "After 4 writes, FIFO should be full (wp==rp, gb=1)");
        check_empty(1'b0, "After 4 writes, FIFO should not be empty");

        // Test 6: Verify full flag stays asserted while FIFO is full
        test_num = 6;
        check_full(1'b1, "Full flag should remain asserted while FIFO is full");
        check_empty(1'b0, "Empty flag should remain deasserted while FIFO is full");

        // Test 7: Attempt write when full - fifo_full_with_write_attempt
        // According to spec, write should be ignored when full
        test_num = 7;
        @(negedge clk);
        din = 8'hEE;
        we = 1'b1;
        re = 1'b0;
        @(posedge clk);
        we = 1'b0;
        @(negedge clk);
        // Full flag should remain asserted
        check_full(1'b1, "Full flag should remain asserted after write attempt when full");
        // Data should not be corrupted - read back to verify
        // First read should return first written data
        read_fifo();
        check_dout(8'hAA, "First read after full should return first written data");
        check_full(1'b0, "After read from full, FIFO should not be full");
        check_empty(1'b0, "After read from full, FIFO should not be empty");
        read_count = 1;
        expected_rp = 2'b01;
        expected_gb = 1'b0; // gray bit cleared on read

        // Test 8: Read remaining data and verify no corruption from write attempt
        test_num = 8;
        read_fifo();
        check_dout(8'hBB, "Second read should return second written data");
        read_count = 2;
        expected_rp = 2'b10;

        read_fifo();
        check_dout(8'hCC, "Third read should return third written data");
        read_count = 3;
        expected_rp = 2'b11;

        read_fifo();
        check_dout(8'hDD, "Fourth read should return fourth written data");
        read_count = 4;
        expected_rp = 2'b00;
        check_empty(1'b1, "After reading all data, FIFO should be empty");
        check_full(1'b0, "After reading all data, FIFO should not be full");

        // Test 9: Fill FIFO again and verify full flag behavior
        test_num = 9;
        clear_dut();
        write_count = 0;
        read_count = 0;
        expected_wp = 2'b00;
        expected_rp = 2'b00;
        expected_gb = 1'b0;
        check_full(1'b0, "After clear, FIFO should not be full");
        check_empty(1'b1, "After clear, FIFO should be empty");

        // Write 4 words
        write_fifo(8'h11);
        expected_data[0] = 8'h11;
        write_count = 1;
        expected_wp = 2'b01;
        check_full(1'b0, "After 1 write post-clear, FIFO should not be full");

        write_fifo(8'h22);
        expected_data[1] = 8'h22;
        write_count = 2;
        expected_wp = 2'b10;
        check_full(1'b0, "After 2 writes post-clear, FIFO should not be full");

        write_fifo(8'h33);
        expected_data[2] = 8'h33;
        write_count = 3;
        expected_wp = 2'b11;
        check_full(1'b0, "After 3 writes post-clear, FIFO should not be full");

        write_fifo(8'h44);
        expected_data[3] = 8'h44;
        write_count = 4;
        expected_wp = 2'b00;
        expected_gb = 1'b1;
        check_full(1'b1, "After 4 writes post-clear, FIFO should be full");

        // Test 10: Read one, write one - verify full flag toggles correctly
        test_num = 10;
        read_fifo();
        check_dout(8'h11, "Read should return 0x11");
        read_count = 1;
        expected_rp = 2'b01;
        expected_gb = 1'b0;
        check_full(1'b0, "After read from full, full should deassert");
        check_empty(1'b0, "After read from full, empty should remain deasserted");

        // Write one more - should become full again
        write_fifo(8'h55);
        expected_data[0] = 8'h55; // overwrites position 0
        write_count = 5;
        expected_wp = 2'b01;
        expected_gb = 1'b1;
        check_full(1'b1, "After write when wp catches rp, FIFO should be full again");

        // Test 11: Multiple write attempts when full
        test_num = 11;
        for (i = 0; i < 3; i++) begin
            @(negedge clk);
            din = 8'hFF;
            we = 1'b1;
            re = 1'b0;
            @(posedge clk);
            we = 1'b0;
            @(negedge clk);
            check_full(1'b1, "Full flag should remain asserted during repeated write attempts");
        end

        // Verify data integrity after write attempts
        read_fifo();
        check_dout(8'h22, "After write attempts, first read should still be 0x22");
        read_fifo();
        check_dout(8'h33, "Second read should be 0x33");
        read_fifo();
        check_dout(8'h44, "Third read should be 0x44");
        read_fifo();
        check_dout(8'h55, "Fourth read should be 0x55");
        check_empty(1'b1, "After reading all, FIFO should be empty");

        // Test 12: Reset during full state
        test_num = 12;
        // Fill FIFO
        clear_dut();
        write_fifo(8'hA1);
        write_fifo(8'hA2);
        write_fifo(8'hA3);
        write_fifo(8'hA4);
        check_full(1'b1, "FIFO should be full before reset test");

        // Apply reset
        reset_dut();
        check_full(1'b0, "After reset, full should be deasserted");
        check_empty(1'b1, "After reset, empty should be asserted");

        // Test 13: Clear during full state
        test_num = 13;
        // Fill FIFO again
        write_fifo(8'hB1);
        write_fifo(8'hB2);
        write_fifo(8'hB3);
        write_fifo(8'hB4);
        check_full(1'b1, "FIFO should be full before clear test");

        // Apply clear
        clear_dut();
        check_full(1'b0, "After clear, full should be deasserted");
        check_empty(1'b1, "After clear, empty should be asserted");

        // Test 14: Verify full flag with interleaved reads and writes
        test_num = 14;
        clear_dut();
        write_fifo(8'hC1);
        write_fifo(8'hC2);
        read_fifo();
        check_dout(8'hC1, "Read should return 0xC1");
        write_fifo(8'hC3);
        write_fifo(8'hC4);
        write_fifo(8'hC5);
        check_full(1'b1, "After interleaved operations, FIFO should be full when wp catches rp");

        // Read all and verify
        read_fifo();
        check_dout(8'hC2, "Read should return 0xC2");
        read_fifo();
        check_dout(8'hC3, "Read should return 0xC3");
        read_fifo();
        check_dout(8'hC4, "Read should return 0xC4");
        read_fifo();
        check_dout(8'hC5, "Read should return 0xC5");
        check_empty(1'b1, "FIFO should be empty after reading all");

        // Test 15: Edge case - write and read same cycle
        test_num = 15;
        clear_dut();
        // Fill FIFO to almost full
        write_fifo(8'hD1);
        write_fifo(8'hD2);
        write_fifo(8'hD3);
        // Now: wp=11, rp=00, gb=0
        // Simultaneous read and write: read from rp=00, write to wp=11
        @(negedge clk);
        din = 8'hD4;
        we = 1'b1;
        re = 1'b1;
        @(posedge clk);
        we = 1'b0;
        re = 1'b0;
        @(negedge clk);
        check_full(1'b0, "After simultaneous read/write from almost full, should not be full");
        check_dout(8'hD1, "Read should return 0xD1");

        // Now write to fill
        write_fifo(8'hD5);
        check_full(1'b1, "After write that makes wp==rp, FIFO should be full");

        // Test 16: Verify full flag after reset and immediate fill
        test_num = 16;
        reset_dut();
        check_full(1'b0, "After reset, full should be 0");
        write_fifo(8'hE1);
        write_fifo(8'hE2);
        write_fifo(8'hE3);
        write_fifo(8'hE4);
        check_full(1'b1, "After filling post-reset, full should be 1");

        // All tests passed
        $display("ALL TESTS PASSED");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_EMPTY_FLAG =====
module tb_REQ_EMPTY_FLAG;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam DW = 8;

    // DUT signals
    logic clk;
    logic rst;
    logic clr;
    logic [DW:1] din;
    logic we;
    logic [DW:1] dout;
    logic re;
    logic full;
    logic empty;

    // Testbench state
    logic [DW:1] expected_mem [0:3];
    logic [1:0]  expected_wp;
    logic [1:0]  expected_rp;
    logic        expected_gb;
    logic        expected_empty;
    logic        expected_full;

    // Clock generation
    always #5 clk = ~clk;

    // DUT instantiation
    fifo4 #(.dw(DW)) dut (
        .clk(clk),
        .rst(rst),
        .clr(clr),
        .din(din),
        .we(we),
        .dout(dout),
        .re(re),
        .full(full),
        .empty(empty)
    );

    // Task to initialize DUT and expected state
    task automatic init();
        clk = 0;
        rst = 1'b0;  // active-low reset asserted
        clr = 1'b0;
        din = '0;
        we  = 1'b0;
        re  = 1'b0;
        expected_wp = 2'b00;
        expected_rp = 2'b00;
        expected_gb = 1'b0;
        expected_empty = 1'b1;
        expected_full  = 1'b0;
        foreach (expected_mem[i]) expected_mem[i] = '0;
        repeat(2) @(posedge clk);
        rst = 1'b1;  // de-assert reset
        @(posedge clk);
    endtask

    // Task to perform a write operation and update expected state
    task automatic write(input logic [DW:1] data);
        @(posedge clk);
        din = data;
        we  = 1'b1;
        re  = 1'b0;
        clr = 1'b0;
        @(posedge clk);
        we  = 1'b0;
        // Update expected state
        expected_mem[expected_wp] = data;
        expected_wp = expected_wp + 2'b01;
        // Update gray bit: set when wp catches up to rp
        if (expected_wp == expected_rp)
            expected_gb = 1'b1;
        expected_empty = 1'b0;
        expected_full  = (expected_wp == expected_rp) && expected_gb;
    endtask

    // Task to perform a read operation, verify data, and update expected state
    task automatic read();
        logic [1:0] read_addr;
        read_addr = expected_rp;
        @(posedge clk);
        we  = 1'b0;
        re  = 1'b1;
        clr = 1'b0;
        // Sample dout at the end of the read cycle, before pointer updates
        @(posedge clk);
        #1; // small delay to avoid race
        if (dout !== expected_mem[read_addr]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] read data mismatch. DUT=%h, Expected=%h",
                   dout, expected_mem[read_addr]); end
        end
        re  = 1'b0;
        // Update expected state
        expected_rp = expected_rp + 2'b01;
        // Gray bit cleared on read
        expected_gb = 1'b0;
        expected_empty = (expected_wp == expected_rp) && !expected_gb;
        expected_full  = 1'b0;
    endtask

    // Task to check empty flag and related state
    task automatic check_empty(string scenario);
        @(posedge clk);
        #1; // small delay to avoid race
        if (empty !== expected_empty) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] %s: empty flag mismatch. DUT=%b, Expected=%b",
                   scenario, empty, expected_empty); end
        end
        if (expected_empty && (expected_wp != expected_rp || expected_gb != 1'b0)) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAG] %s: internal state inconsistent with empty. wp=%0d, rp=%0d, gb=%b",
                   scenario, expected_wp, expected_rp, expected_gb); end
        end
    endtask

    // Main test sequence
    initial begin
        init();

        // ------------------------------------------------------------
        // Scenario: fifo_is_empty
        // Verify that after reset, FIFO is empty.
        // ------------------------------------------------------------
        check_empty("fifo_is_empty_after_reset");

        // Write one element, then read it back. FIFO should become empty.
        write(8'hA5);
        check_empty("fifo_is_empty_after_write_not_empty");
        read();
        check_empty("fifo_is_empty_after_read");

        // ------------------------------------------------------------
        // Scenario: fifo_empty_with_read_attempt
        // Attempt to read from an empty FIFO. Empty flag must remain asserted.
        // ------------------------------------------------------------
        // FIFO is currently empty. Perform a read attempt.
        @(posedge clk);
        we  = 1'b0;
        re  = 1'b1;
        clr = 1'b0;
        @(posedge clk);
        re  = 1'b0;
        // Expected state should NOT change because read from empty is invalid.
        // The DUT specification does not explicitly state behavior on invalid read,
        // but empty flag must remain asserted. We check that empty is still 1.
        check_empty("fifo_empty_with_read_attempt");

        // Write two elements, read one, then clear and check empty.
        write(8'h11);
        write(8'h22);
        read();
        // Now FIFO has one element (wp=2, rp=1, gb=0) -> not empty.
        check_empty("fifo_not_empty_before_clear");

        // Assert clr
        @(posedge clk);
        clr = 1'b1;
        we  = 1'b0;
        re  = 1'b0;
        @(posedge clk);
        clr = 1'b0;
        // After clear, pointers and gb reset -> empty
        expected_wp = 2'b00;
        expected_rp = 2'b00;
        expected_gb = 1'b0;
        expected_empty = 1'b1;
        expected_full  = 1'b0;
        check_empty("fifo_empty_after_clear");

        // Fill FIFO completely, then read all until empty.
        write(8'h33);
        write(8'h44);
        write(8'h55);
        write(8'h66); // FIFO full now
        check_empty("fifo_full_not_empty");
        read();
        read();
        read();
        read(); // Should be empty now
        check_empty("fifo_empty_after_reading_all");

        // Additional corner: write, read, write, read to exercise gray bit toggling.
        write(8'h77);
        read();
        check_empty("fifo_empty_after_write_read_cycle");
        write(8'h88);
        write(8'h99);
        read();
        read();
        check_empty("fifo_empty_after_two_write_read_cycle");

        // All checks passed
        $display("PASS: [REQ_EMPTY_FLAG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_GRAY_BIT_MANAGEMENT =====
module tb_REQ_GRAY_BIT_MANAGEMENT;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam DW = 8;

    // DUT signals
    logic clk;
    logic rst;
    logic clr;
    logic [DW:1] din;
    logic we;
    logic [DW:1] dout;
    logic re;
    logic full;
    logic empty;

    // DUT instantiation
    fifo4 #(.dw(DW)) dut (
        .clk(clk),
        .rst(rst),
        .clr(clr),
        .din(din),
        .we(we),
        .dout(dout),
        .re(re),
        .full(full),
        .empty(empty)
    );

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // Task: apply reset (active-low, then deassert)
    task automatic apply_reset();
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
        rst <= 1'b1;
        @(posedge clk);
    endtask

    // Task: apply clear pulse
    task automatic apply_clear();
        @(posedge clk);
        clr <= 1'b1;
        @(posedge clk);
        clr <= 1'b0;
        @(posedge clk);
    endtask

    // Task: write data to FIFO
    task automatic write_fifo(input logic [DW:1] data);
        @(posedge clk);
        din <= data;
        we  <= 1'b1;
        re  <= 1'b0;
        @(posedge clk);
        we  <= 1'b0;
        @(posedge clk);
    endtask

    // Task: read data from FIFO
    task automatic read_fifo();
        @(posedge clk);
        we  <= 1'b0;
        re  <= 1'b1;
        @(posedge clk);
        re  <= 1'b0;
        @(posedge clk);
    endtask

    // Task: check gray bit cleared on reset
    task automatic check_gray_bit_cleared_on_reset();
        logic [DW:1] data;
        // Fill FIFO to make it full (wp == rp, gb == 1)
        for (int i = 0; i < 4; i++) begin
            data = i + 1;
            write_fifo(data);
        end
        // Verify full is asserted
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be full before reset check"); end
        end
        // Apply reset
        apply_reset();
        // After reset, FIFO should be empty (wp == rp, gb == 0)
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after reset"); end
        end
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after reset"); end
        end
        // Write one element and read it back to verify normal operation
        data = 8'hAA;
        write_fifo(data);
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be empty after write following reset"); end
        end
        read_fifo();
        if (dout !== data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] Data mismatch after reset and write/read"); end
        end
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after read following reset"); end
        end
    endtask

    // Task: check gray bit cleared on clear
    task automatic check_gray_bit_cleared_on_clear();
        logic [DW:1] data;
        // Fill FIFO to make it full (wp == rp, gb == 1)
        for (int i = 0; i < 4; i++) begin
            data = i + 1;
            write_fifo(data);
        end
        // Verify full is asserted
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be full before clear check"); end
        end
        // Apply clear
        apply_clear();
        // After clear, FIFO should be empty (wp == rp, gb == 0)
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after clear"); end
        end
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after clear"); end
        end
        // Write one element and read it back to verify normal operation
        data = 8'h55;
        write_fifo(data);
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be empty after write following clear"); end
        end
        read_fifo();
        if (dout !== data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] Data mismatch after clear and write/read"); end
        end
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after read following clear"); end
        end
    endtask

    // Task: check gray bit cleared on read (making FIFO empty)
    task automatic check_gray_bit_cleared_on_read();
        logic [DW:1] data;
        // Scenario 1: Write one element, read it back -> FIFO becomes empty, gb should be 0
        data = 8'hA5;
        write_fifo(data);
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be empty after single write"); end
        end
        read_fifo();
        if (dout !== data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] Data mismatch on single read"); end
        end
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after reading the only element"); end
        end
        // Verify that after becoming empty, we can write and read again correctly
        data = 8'h5A;
        write_fifo(data);
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be empty after write following empty state"); end
        end
        read_fifo();
        if (dout !== data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] Data mismatch on second write/read cycle"); end
        end
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after second read"); end
        end

        // Scenario 2: Fill FIFO completely, then read all elements -> FIFO becomes empty, gb should be 0
        // First, clear to start fresh
        apply_clear();
        // Write 4 elements
        for (int i = 0; i < 4; i++) begin
            data = i + 10;
            write_fifo(data);
        end
        if (full !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be full after writing 4 elements"); end
        end
        // Read all 4 elements
        for (int i = 0; i < 4; i++) begin
            read_fifo();
            if (dout !== (i + 10)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] Data mismatch when reading all elements from full FIFO"); end
            end
        end
        // After reading all, FIFO should be empty
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after reading all elements from full state"); end
        end
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after reading all elements"); end
        end
        // Verify we can write and read again after becoming empty from full
        data = 8'hFF;
        write_fifo(data);
        if (empty !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be empty after write following empty-from-full state"); end
        end
        read_fifo();
        if (dout !== data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] Data mismatch after empty-from-full and write/read"); end
        end
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after final read"); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals with non-blocking assignments
        clk  = 1'b0;
        rst <= 1'b1;
        clr <= 1'b0;
        din <= '0;
        we  <= 1'b0;
        re  <= 1'b0;

        // Apply initial reset sequence
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
        rst <= 1'b1;
        @(posedge clk);

        // Verify initial empty state
        if (empty !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should be empty after initial reset"); end
        end
        if (full !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_BIT_MANAGEMENT] FIFO should not be full after initial reset"); end
        end

        // Run all checks
        check_gray_bit_cleared_on_reset();
        check_gray_bit_cleared_on_clear();
        check_gray_bit_cleared_on_read();

        // All checks passed
        $display("PASS: [REQ_GRAY_BIT_MANAGEMENT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module fifo4_combined_tb;
    tb_REQ_ASYNC_RESET u_REQ_ASYNC_RESET();
    tb_REQ_CLEAR_OPERATION u_REQ_CLEAR_OPERATION();
    tb_REQ_WRITE_OPERATION u_REQ_WRITE_OPERATION();
    tb_REQ_READ_OPERATION u_REQ_READ_OPERATION();
    tb_REQ_FULL_FLAG u_REQ_FULL_FLAG();
    tb_REQ_EMPTY_FLAG u_REQ_EMPTY_FLAG();
    tb_REQ_GRAY_BIT_MANAGEMENT u_REQ_GRAY_BIT_MANAGEMENT();

    initial begin
        wait (u_REQ_ASYNC_RESET.__req_done && u_REQ_CLEAR_OPERATION.__req_done && u_REQ_WRITE_OPERATION.__req_done && u_REQ_READ_OPERATION.__req_done && u_REQ_FULL_FLAG.__req_done && u_REQ_EMPTY_FLAG.__req_done && u_REQ_GRAY_BIT_MANAGEMENT.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
