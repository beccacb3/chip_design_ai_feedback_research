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
    logic [DW:1] expected_mem [0:3];
    logic [1:0] expected_wp;
    logic [1:0] expected_rp;
    logic expected_gb;
    logic [DW:1] expected_dout;
    logic expected_full;
    logic expected_empty;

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

    // Task to initialize expected state
    task automatic init_expected_state();
        expected_wp = 2'b00;
        expected_rp = 2'b00;
        expected_gb = 1'b0;
        expected_full = 1'b0;
        expected_empty = 1'b1;
        expected_dout = {DW{1'b0}};
        for (i = 0; i < DEPTH; i++) begin
            expected_mem[i] = {DW{1'b0}};
        end
    endtask

    // Task to apply reset and wait for state to settle
    task automatic apply_reset();
        // Drive rst low (active-low reset asserted)
        rst = 1'b0;
        @(posedge clk);
        // Deassert reset
        rst = 1'b1;
        @(posedge clk);
        #1; // Allow combinational outputs to settle
        init_expected_state();
    endtask

    // Task to apply clear and wait for state to settle
    task automatic apply_clear();
        // Drive clr high before clock edge
        clr = 1'b1;
        @(posedge clk);
        // Deassert clr after clock edge
        clr = 1'b0;
        @(posedge clk);
        #1; // Allow combinational outputs to settle
        init_expected_state();
    endtask

    // Task to perform a write operation
    // Drives din and we before the clock edge to avoid race conditions
    task automatic do_write(input logic [DW:1] data);
        // Set up write signals before the clock edge
        din = data;
        we = 1'b1;
        re = 1'b0;
        clr = 1'b0;
        @(posedge clk);
        // Deassert we after the clock edge
        we = 1'b0;
        #1; // Allow outputs to settle
        // Update expected state
        if (!expected_full) begin
            expected_mem[expected_wp] = data;
            expected_wp = expected_wp + 2'b01;
            if (expected_wp == expected_rp) begin
                expected_gb = 1'b1;
            end
        end
        update_expected_flags();
    endtask

    // Task to perform a read operation
    // Drives re before the clock edge to avoid race conditions
    task automatic do_read();
        // Set up read signals before the clock edge
        re = 1'b1;
        we = 1'b0;
        clr = 1'b0;
        @(posedge clk);
        // Deassert re after the clock edge
        re = 1'b0;
        #1; // Allow outputs to settle
        // Update expected state
        if (!expected_empty) begin
            expected_dout = expected_mem[expected_rp];
            expected_rp = expected_rp + 2'b01;
            expected_gb = 1'b0;
        end
        update_expected_flags();
    endtask

    // Task to update expected full and empty flags
    task automatic update_expected_flags();
        expected_full = (expected_wp == expected_rp) && expected_gb;
        expected_empty = (expected_wp == expected_rp) && !expected_gb;
    endtask

    // Task to check DUT outputs against expected state
    task automatic check_outputs(string check_name);
        if (full !== expected_full) begin
            $fatal(1, "FAIL [%s]: full flag mismatch. Expected %b, got %b", check_name, expected_full, full);
        end
        if (empty !== expected_empty) begin
            $fatal(1, "FAIL [%s]: empty flag mismatch. Expected %b, got %b", check_name, expected_empty, empty);
        end
        // Only check dout when a read was expected to produce valid data
        // (expected_empty was false before the read)
        if (!expected_empty && re) begin
            if (dout !== expected_dout) begin
                $fatal(1, "FAIL [%s]: dout mismatch. Expected %h, got %h", check_name, expected_dout, dout);
            end
        end
    endtask

    // Task to check reset/clear state
    task automatic check_reset_clear_state(string check_name);
        if (full !== 1'b0) begin
            $fatal(1, "FAIL [%s]: full should be 0 after reset/clear, got %b", check_name, full);
        end
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL [%s]: empty should be 1 after reset/clear, got %b", check_name, empty);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk = 1'b0;
        rst = 1'b0;  // Assert reset at time 0 to initialize DUT
        clr = 1'b0;
        din = {DW{1'b0}};
        we = 1'b0;
        re = 1'b0;
        test_num = 0;

        // Initialize expected state
        init_expected_state();

        // Hold reset for two clock cycles to ensure proper initialization
        @(posedge clk);
        @(posedge clk);
        rst = 1'b1;
        @(posedge clk);
        #1; // Allow combinational outputs to settle

        // ============================================
        // [REQ_ASYNC_RESET] Reset tests
        // ============================================
        $display("Running [REQ_ASYNC_RESET] tests...");

        // Test 1: reset_asserted
        test_num++;
        // Write some data first
        do_write(8'hAA);
        do_write(8'hBB);
        // Apply reset
        apply_reset();
        check_reset_clear_state($sformatf("REQ_ASYNC_RESET_reset_asserted_test%d", test_num));

        // Test 2: reset_asserted_with_we
        test_num++;
        do_write(8'h11);
        // Assert reset while we is high
        rst = 1'b0;
        we = 1'b1;
        din = 8'hFF;
        @(posedge clk);
        rst = 1'b1;
        we = 1'b0;
        @(posedge clk);
        #1;
        init_expected_state();
        check_reset_clear_state($sformatf("REQ_ASYNC_RESET_reset_asserted_with_we_test%d", test_num));

        // Test 3: reset_asserted_with_re
        test_num++;
        do_write(8'h22);
        do_write(8'h33);
        // Assert reset while re is high
        rst = 1'b0;
        re = 1'b1;
        @(posedge clk);
        rst = 1'b1;
        re = 1'b0;
        @(posedge clk);
        #1;
        init_expected_state();
        check_reset_clear_state($sformatf("REQ_ASYNC_RESET_reset_asserted_with_re_test%d", test_num));

        // ============================================
        // [REQ_CLEAR_OPERATION] Clear tests
        // ============================================
        $display("Running [REQ_CLEAR_OPERATION] tests...");

        // Test 4: clear_asserted
        test_num++;
        do_write(8'h44);
        do_write(8'h55);
        apply_clear();
        check_reset_clear_state($sformatf("REQ_CLEAR_OPERATION_clear_asserted_test%d", test_num));

        // Test 5: clear_asserted_with_we
        test_num++;
        do_write(8'h66);
        // Assert clear while we is high
        clr = 1'b1;
        we = 1'b1;
        din = 8'h77;
        @(posedge clk);
        clr = 1'b0;
        we = 1'b0;
        @(posedge clk);
        #1;
        init_expected_state();
        check_reset_clear_state($sformatf("REQ_CLEAR_OPERATION_clear_asserted_with_we_test%d", test_num));

        // Test 6: clear_asserted_with_re
        test_num++;
        do_write(8'h88);
        do_write(8'h99);
        // Assert clear while re is high
        clr = 1'b1;
        re = 1'b1;
        @(posedge clk);
        clr = 1'b0;
        re = 1'b0;
        @(posedge clk);
        #1;
        init_expected_state();
        check_reset_clear_state($sformatf("REQ_CLEAR_OPERATION_clear_asserted_with_re_test%d", test_num));

        // ============================================
        // [REQ_WRITE_OPERATION] Write tests
        // ============================================
        $display("Running [REQ_WRITE_OPERATION] tests...");

        // Test 7: write_when_empty (write_to_first_slot)
        test_num++;
        apply_reset();
        do_write(8'hA1);
        check_outputs($sformatf("REQ_WRITE_OPERATION_write_when_empty_test%d", test_num));
        // Verify data can be read back
        do_read();
        if (dout !== 8'hA1) begin
            $fatal(1, "FAIL [REQ_WRITE_OPERATION_write_when_empty_test%d]: Read back data mismatch. Expected 8'hA1, got %h", test_num, dout);
        end

        // Test 8: write_to_last_slot (fill FIFO completely)
        test_num++;
        apply_reset();
        do_write(8'h01);
        do_write(8'h02);
        do_write(8'h03);
        do_write(8'h04);
        check_outputs($sformatf("REQ_WRITE_OPERATION_write_to_last_slot_test%d", test_num));
        if (!full) begin
            $fatal(1, "FAIL [REQ_WRITE_OPERATION_write_to_last_slot_test%d]: FIFO should be full after 4 writes", test_num);
        end

        // Test 9: write_when_not_full (general case)
        test_num++;
        apply_reset();
        do_write(8'hB1);
        check_outputs($sformatf("REQ_WRITE_OPERATION_write_when_not_full_test%d_a", test_num));
        do_write(8'hB2);
        check_outputs($sformatf("REQ_WRITE_OPERATION_write_when_not_full_test%d_b", test_num));
        do_write(8'hB3);
        check_outputs($sformatf("REQ_WRITE_OPERATION_write_when_not_full_test%d_c", test_num));

        // ============================================
        // [REQ_READ_OPERATION] Read tests
        // ============================================
        $display("Running [REQ_READ_OPERATION] tests...");

        // Test 10: read_when_not_empty
        test_num++;
        apply_reset();
        do_write(8'hC1);
        do_write(8'hC2);
        do_read();
        check_outputs($sformatf("REQ_READ_OPERATION_read_when_not_empty_test%d", test_num));
        if (dout !== 8'hC1) begin
            $fatal(1, "FAIL [REQ_READ_OPERATION_read_when_not_empty_test%d]: dout mismatch. Expected 8'hC1, got %h", test_num, dout);
        end

        // Test 11: read_from_first_slot
        test_num++;
        apply_reset();
        do_write(8'hD1);
        do_read();
        check_outputs($sformatf("REQ_READ_OPERATION_read_from_first_slot_test%d", test_num));
        if (dout !== 8'hD1) begin
            $fatal(1, "FAIL [REQ_READ_OPERATION_read_from_first_slot_test%d]: dout mismatch. Expected 8'hD1, got %h", test_num, dout);
        end

        // Test 12: read_from_last_slot
        test_num++;
        apply_reset();
        do_write(8'hE1);
        do_write(8'hE2);
        do_write(8'hE3);
        do_write(8'hE4);
        do_read();
        do_read();
        do_read();
        do_read();
        check_outputs($sformatf("REQ_READ_OPERATION_read_from_last_slot_test%d", test_num));
        if (dout !== 8'hE4) begin
            $fatal(1, "FAIL [REQ_READ_OPERATION_read_from_last_slot_test%d]: dout mismatch. Expected 8'hE4, got %h", test_num, dout);
        end

        // Test 13: read_when_full
        test_num++;
        apply_reset();
        do_write(8'hF1);
        do_write(8'hF2);
        do_write(8'hF3);
        do_write(8'hF4);
        // FIFO is now full
        do_read();
        check_outputs($sformatf("REQ_READ_OPERATION_read_when_full_test%d", test_num));
        if (dout !== 8'hF1) begin
            $fatal(1, "FAIL [REQ_READ_OPERATION_read_when_full_test%d]: dout mismatch. Expected 8'hF1, got %h", test_num, dout);
        end

        // ============================================
        // [REQ_FULL_FLAG] Full flag tests
        // ============================================
        $display("Running [REQ_FULL_FLAG] tests...");

        // Test 14: fifo_is_full
        test_num++;
        apply_reset();
        do_write(8'h11);
        do_write(8'h22);
        do_write(8'h33);
        do_write(8'h44);
        if (!full) begin
            $fatal(1, "FAIL [REQ_FULL_FLAG_fifo_is_full_test%d]: full flag not asserted when FIFO is full", test_num);
        end
        if (empty) begin
            $fatal(1, "FAIL [REQ_FULL_FLAG_fifo_is_full_test%d]: empty flag should not be asserted when FIFO is full", test_num);
        end

        // Test 15: fifo_full_with_write_attempt
        test_num++;
        apply_reset();
        do_write(8'hAA);
        do_write(8'hBB);
        do_write(8'hCC);
        do_write(8'hDD);
        // FIFO is full, attempt another write
        din = 8'hEE;
        we = 1'b1;
        re = 1'b0;
        @(posedge clk);
        we = 1'b0;
        #1;
        // State should not change
        check_outputs($sformatf("REQ_FULL_FLAG_fifo_full_with_write_attempt_test%d", test_num));
        // Verify data integrity by reading all entries
        do_read();
        if (dout !== 8'hAA) begin
            $fatal(1, "FAIL [REQ_FULL_FLAG_fifo_full_with_write_attempt_test%d]: Data corrupted. Expected 8'hAA, got %h", test_num, dout);
        end
        do_read();
        if (dout !== 8'hBB) begin
            $fatal(1, "FAIL [REQ_FULL_FLAG_fifo_full_with_write_attempt_test%d]: Data corrupted. Expected 8'hBB, got %h", test_num, dout);
        end
        do_read();
        if (dout !== 8'hCC) begin
            $fatal(1, "FAIL [REQ_FULL_FLAG_fifo_full_with_write_attempt_test%d]: Data corrupted. Expected 8'hCC, got %h", test_num, dout);
        end
        do_read();
        if (dout !== 8'hDD) begin
            $fatal(1, "FAIL [REQ_FULL_FLAG_fifo_full_with_write_attempt_test%d]: Data corrupted. Expected 8'hDD, got %h", test_num, dout);
        end

        // ============================================
        // [REQ_EMPTY_FLAG] Empty flag tests
        // ============================================
        $display("Running [REQ_EMPTY_FLAG] tests...");

        // Test 16: fifo_is_empty
        test_num++;
        apply_reset();
        if (!empty) begin
            $fatal(1, "FAIL [REQ_EMPTY_FLAG_fifo_is_empty_test%d]: empty flag not asserted after reset", test_num);
        end
        if (full) begin
            $fatal(1, "FAIL [REQ_EMPTY_FLAG_fifo_is_empty_test%d]: full flag should not be asserted when FIFO is empty", test_num);
        end

        // Test 17: fifo_empty_with_read_attempt
        test_num++;
        apply_reset();
        // Attempt read from empty FIFO
        re = 1'b1;
        we = 1'b0;
        @(posedge clk);
        re = 1'b0;
        #1;
        check_outputs($sformatf("REQ_EMPTY_FLAG_fifo_empty_with_read_attempt_test%d", test_num));
        if (!empty) begin
            $fatal(1, "FAIL [REQ_EMPTY_FLAG_fifo_empty_with_read_attempt_test%d]: empty flag should remain asserted", test_num);
        end

        // ============================================
        // [REQ_GRAY_BIT_MANAGEMENT] Gray bit tests
        // ============================================
        $display("Running [REQ_GRAY_BIT_MANAGEMENT] tests...");

        // Test 18: gray_bit_cleared_on_read
        test_num++;
        apply_reset();
        // Fill FIFO to set gray bit
        do_write(8'h01);
        do_write(8'h02);
        do_write(8'h03);
        do_write(8'h04);
        // Now full, gray bit should be set
        if (!full) begin
            $fatal(1, "FAIL [REQ_GRAY_BIT_MANAGEMENT_gray_bit_cleared_on_read_test%d]: FIFO should be full", test_num);
        end
        // Read one entry, gray bit should be cleared
        do_read();
        if (full) begin
            $fatal(1, "FAIL [REQ_GRAY_BIT_MANAGEMENT_gray_bit_cleared_on_read_test%d]: full flag should be deasserted after read", test_num);
        end
        if (empty) begin
            $fatal(1, "FAIL [REQ_GRAY_BIT_MANAGEMENT_gray_bit_cleared_on_read_test%d]: empty flag should not be asserted yet", test_num);
        end

        // Test 19: gray_bit_cleared_on_reset
        test_num++;
        apply_reset();
        do_write(8'h11);
        do_write(8'h22);
        do_write(8'h33);
        do_write(8'h44);
        // FIFO is full, gray bit set
        if (!full) begin
            $fatal(1, "FAIL [REQ_GRAY_BIT_MANAGEMENT_gray_bit_cleared_on_reset_test%d]: FIFO should be full before reset", test_num);
        end
        apply_reset();
        if (!empty) begin
            $fatal(1, "FAIL [REQ_GRAY_BIT_MANAGEMENT_gray_bit_cleared_on_reset_test%d]: FIFO should be empty after reset", test_num);
        end
        if (full) begin
            $fatal(1, "FAIL [REQ_GRAY_BIT_MANAGEMENT_gray_bit_cleared_on_reset_test%d]: full flag should be deasserted after reset", test_num);
        end

        // Test 20: gray_bit_cleared_on_clear
        test_num++;
        apply_reset();
        do_write(8'hAA);
        do_write(8'hBB);
        do_write(8'hCC);
        do_write(8'hDD);
        // FIFO is full, gray bit set
        if (!full) begin
            $fatal(1, "FAIL [REQ_GRAY_BIT_MANAGEMENT_gray_bit_cleared_on_clear_test%d]: FIFO should be full before clear", test_num);
        end
        apply_clear();
        if (!empty) begin
            $fatal(1, "FAIL [REQ_GRAY_BIT_MANAGEMENT_gray_bit_cleared_on_clear_test%d]: FIFO should be empty after clear", test_num);
        end
        if (full) begin
            $fatal(1, "FAIL [REQ_GRAY_BIT_MANAGEMENT_gray_bit_cleared_on_clear_test%d]: full flag should be deasserted after clear", test_num);
        end

        // ============================================
        // Additional corner case: wrap-around test
        // ============================================
        $display("Running wrap-around tests...");

        // Test 21: Write and read wrap-around
        test_num++;
        apply_reset();
        // Write 4 entries
        do_write(8'h10);
        do_write(8'h20);
        do_write(8'h30);
        do_write(8'h40);
        // Read 2 entries
        do_read();
        do_read();
        // Write 2 more entries (should wrap around)
        do_write(8'h50);
        do_write(8'h60);
        // Read all 4 entries
        do_read();
        if (dout !== 8'h30) begin
            $fatal(1, "FAIL [WRAP_AROUND_test%d]: Expected 8'h30, got %h", test_num, dout);
        end
        do_read();
        if (dout !== 8'h40) begin
            $fatal(1, "FAIL [WRAP_AROUND_test%d]: Expected 8'h40, got %h", test_num, dout);
        end
        do_read();
        if (dout !== 8'h50) begin
            $fatal(1, "FAIL [WRAP_AROUND_test%d]: Expected 8'h50, got %h", test_num, dout);
        end
        do_read();
        if (dout !== 8'h60) begin
            $fatal(1, "FAIL [WRAP_AROUND_test%d]: Expected 8'h60, got %h", test_num, dout);
        end
        // FIFO should be empty
        if (!empty) begin
            $fatal(1, "FAIL [WRAP_AROUND_test%d]: FIFO should be empty after reading all entries", test_num);
        end

        // Test 22: Simultaneous read and write (when not full and not empty)
        test_num++;
        apply_reset();
        do_write(8'h71);
        do_write(8'h72);
        // Simultaneous read and write
        re = 1'b1;
        we = 1'b1;
        din = 8'h73;
        @(posedge clk);
        re = 1'b0;
        we = 1'b0;
        #1;
        // Expected: read 8'h71, write 8'h73
        if (dout !== 8'h71) begin
            $fatal(1, "FAIL [SIMULTANEOUS_RW_test%d]: Expected dout 8'h71, got %h", test_num, dout);
        end
        // Update expected state manually for simultaneous operation
        // Read occurred: advance rp, clear gb
        expected_dout = expected_mem[expected_rp];
        expected_rp = expected_rp + 2'b01;
        expected_gb = 1'b0;
        // Write occurred: store data at old wp, advance wp
        expected_mem[expected_wp] = 8'h73;
        expected_wp = expected_wp + 2'b01;
        if (expected_wp == expected_rp) begin
            expected_gb = 1'b1;
        end
        update_expected_flags();
        check_outputs($sformatf("SIMULTANEOUS_RW_test%d", test_num));

        // Test 23: Simultaneous read and write when full
        test_num++;
        apply_reset();
        do_write(8'h81);
        do_write(8'h82);
        do_write(8'h83);
        do_write(8'h84);
        // FIFO is full, attempt simultaneous read and write
        re = 1'b1;
        we = 1'b1;
        din = 8'h85;
        @(posedge clk);
        re = 1'b0;
        we = 1'b0;
        #1;
        // Should read 8'h81, write should be ignored (full)
        if (dout !== 8'h81) begin
            $fatal(1, "FAIL [SIMULTANEOUS_RW_FULL_test%d]: Expected dout 8'h81, got %h", test_num, dout);
        end
        // Update expected state: only read occurred
        expected_dout = expected_mem[expected_rp];
        expected_rp = expected_rp + 2'b01;
        expected_gb = 1'b0;
        update_expected_flags();
        check_outputs($sformatf("SIMULTANEOUS_RW_FULL_test%d", test_num));

        // Test 24: Simultaneous read and write when empty
        test_num++;
        apply_reset();
        // FIFO is empty, attempt simultaneous read and write
        re = 1'b1;
        we = 1'b1;
        din = 8'h91;
        @(posedge clk);
        re = 1'b0;
        we = 1'b0;
        #1;
        // Write should occur, read should be ignored (empty)
        expected_mem[expected_wp] = 8'h91;
        expected_wp = expected_wp + 2'b01;
        if (expected_wp == expected_rp) begin
            expected_gb = 1'b1;
        end
        update_expected_flags();
        check_outputs($sformatf("SIMULTANEOUS_RW_EMPTY_test%d", test_num));
        // Verify by reading back
        do_read();
        if (dout !== 8'h91) begin
            $fatal(1, "FAIL [SIMULTANEOUS_RW_EMPTY_test%d]: Expected dout 8'h91, got %h", test_num, dout);
        end

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
