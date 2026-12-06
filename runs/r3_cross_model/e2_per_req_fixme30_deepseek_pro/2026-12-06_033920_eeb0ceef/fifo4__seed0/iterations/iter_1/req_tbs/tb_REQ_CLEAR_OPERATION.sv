`timescale 1ns / 1ps

module tb_REQ_CLEAR_OPERATION;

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
            $fatal(1, "FAIL: %s - full mismatch: DUT=%b, Expected=%b", reason, full, expected_full);
        end
        if (empty !== expected_empty) begin
            $fatal(1, "FAIL: %s - empty mismatch: DUT=%b, Expected=%b", reason, empty, expected_empty);
        end
    endtask

    // Task: Perform a write operation and update expected state
    task automatic do_write(input logic [DW:1] data);
        // Pre-condition: FIFO must not be full
        if (expected_full) begin
            $fatal(1, "FAIL: Attempted write while FIFO expected full");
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
            $fatal(1, "FAIL: Attempted read while FIFO expected empty");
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
            $fatal(1, "FAIL: %s - FIFO not empty after clear", scenario);
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: %s - FIFO full after clear", scenario);
        end
    endtask

    // Task: Verify FIFO is empty and ready for new operations after clear
    task automatic verify_clear_effect(string scenario);
        // After clear, FIFO must be empty
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: %s - FIFO not empty after clear", scenario);
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: %s - FIFO full after clear", scenario);
        end
        // Verify that a write followed by a read works correctly,
        // proving the FIFO is ready for new operations
        do_write(8'h5A);
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: %s - FIFO still empty after post-clear write", scenario);
        end
        do_read();
        if (dout !== 8'h5A) begin
            $fatal(1, "FAIL: %s - unexpected data after post-clear write/read: %h", scenario, dout);
        end
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: %s - FIFO not empty after post-clear read", scenario);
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
            $fatal(1, "FAIL: clear_asserted_with_we - FIFO not empty after clear+we");
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: clear_asserted_with_we - FIFO full after clear+we");
        end

        // Verify that the FIFO is ready for new operations after clear+we
        // The specification requires wp=0, rp=0, gb=0 after clear.
        // A subsequent write should store data at address 0, and a read
        // should return that data, regardless of what was in memory before.
        do_write(8'h5A);
        if (empty !== 1'b0) begin
            $fatal(1, "FAIL: clear_asserted_with_we - FIFO still empty after post-clear write");
        end
        do_read();
        if (dout !== 8'h5A) begin
            $fatal(1, "FAIL: clear_asserted_with_we - unexpected data after post-clear write/read: %h", dout);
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
            $fatal(1, "FAIL: clear_asserted_with_re - FIFO not empty after clear+re");
        end
        if (full !== 1'b0) begin
            $fatal(1, "FAIL: clear_asserted_with_re - FIFO full after clear+re");
        end

        // Verify that the FIFO is ready for new operations after clear+re
        do_write(8'h6B);
        do_read();
        if (dout !== 8'h6B) begin
            $fatal(1, "FAIL: clear_asserted_with_re - unexpected data after post-clear write/read: %h", dout);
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
        $finish;
    end

endmodule
