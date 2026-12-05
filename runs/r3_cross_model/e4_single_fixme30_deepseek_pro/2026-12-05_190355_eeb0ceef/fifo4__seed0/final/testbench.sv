`timescale 1ns / 1ps

module tb_fifo4;
    // DUT parameters
    parameter DW = 8;
    parameter DEPTH = 4;

    // Testbench signals
    reg clk;
    reg rst;
    reg clr;
    reg [DW:1] din;
    reg we;
    reg re;
    wire [DW:1] dout;
    wire full;
    wire empty;

    // Expected state tracking
    reg [DW:1] expected_mem [0:3];
    reg [1:0] expected_wp;
    reg [1:0] expected_rp;
    reg expected_gb;
    reg [DW:1] expected_dout;
    reg expected_full;
    reg expected_empty;

    // Helper variables
    integer i;
    reg [1:0] wp_p1;
    reg [1:0] rp_p1;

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

    // Task to update expected state after write
    task automatic update_expected_write;
        if (!expected_full) begin
            expected_mem[expected_wp] = din;
            wp_p1 = expected_wp + 2'b01;
            expected_wp = wp_p1;
            // Set gray bit if wp now equals rp
            if (expected_wp == expected_rp)
                expected_gb = 1'b1;
        end
    endtask

    // Task to update expected state after read
    task automatic update_expected_read;
        if (!expected_empty) begin
            expected_dout = expected_mem[expected_rp];
            rp_p1 = expected_rp + 2'b01;
            expected_rp = rp_p1;
            // Clear gray bit on read
            expected_gb = 1'b0;
        end
    endtask

    // Task to update expected flags
    task automatic update_expected_flags;
        expected_full = (expected_wp == expected_rp) && expected_gb;
        expected_empty = (expected_wp == expected_rp) && !expected_gb;
    endtask

    // Task to initialize expected state
    task automatic init_expected_state;
        for (i = 0; i < 4; i = i + 1)
            expected_mem[i] = {DW{1'b0}};
        expected_wp = 2'b00;
        expected_rp = 2'b00;
        expected_gb = 1'b0;
        expected_dout = {DW{1'b0}};
        expected_full = 1'b0;
        expected_empty = 1'b1;
    endtask

    // Task to check DUT outputs against expected state
    // Only checks dout when FIFO is not empty (per specification)
    task automatic check_outputs;
        // Check full flag
        if (full !== expected_full) begin
            $fatal(1, "FAIL: full flag mismatch. Expected %b, got %b at time %t",
                   expected_full, full, $time);
        end
        // Check empty flag
        if (empty !== expected_empty) begin
            $fatal(1, "FAIL: empty flag mismatch. Expected %b, got %b at time %t",
                   expected_empty, empty, $time);
        end
        // Check dout only when FIFO is not empty
        // Specification: dout presents data from location pointed to by rp
        // When empty, dout value is not guaranteed (memory may retain old data)
        if (!expected_empty) begin
            if (dout !== expected_dout) begin
                $fatal(1, "FAIL: dout mismatch. Expected %h, got %h at time %t",
                       expected_dout, dout, $time);
            end
        end
    endtask

    // Task to apply reset and verify
    task automatic apply_reset;
        // Assert active-low reset
        rst = 1'b0;
        // Hold reset for at least one clock cycle
        @(posedge clk);
        // Deassert reset away from clock edge
        #1;
        rst = 1'b1;
        // Wait one full clock cycle for outputs to update
        @(posedge clk);
        #1;
        // After reset, check state
        if (empty !== 1'b1) begin
            $fatal(1, "[REQ_ASYNC_RESET] FAIL: empty not asserted after reset at time %t", $time);
        end
        if (full !== 1'b0) begin
            $fatal(1, "[REQ_ASYNC_RESET] FAIL: full asserted after reset at time %t", $time);
        end
        // Update expected state
        init_expected_state();
    endtask

    // Task to apply clear and verify
    task automatic apply_clear;
        // Assert clear
        clr = 1'b1;
        @(posedge clk);
        #1;
        clr = 1'b0;
        // Wait one full clock cycle for outputs to update
        @(posedge clk);
        #1;
        if (empty !== 1'b1) begin
            $fatal(1, "[REQ_CLEAR_OPERATION] FAIL: empty not asserted after clear at time %t", $time);
        end
        if (full !== 1'b0) begin
            $fatal(1, "[REQ_CLEAR_OPERATION] FAIL: full asserted after clear at time %t", $time);
        end
        init_expected_state();
    endtask

    // Task to perform a write operation
    task automatic do_write(input [DW:1] data);
        din = data;
        we = 1'b1;
        re = 1'b0;
        clr = 1'b0;
        @(posedge clk);
        #1;
        update_expected_write();
        update_expected_flags();
        // Wait another clock cycle for DUT outputs to settle
        @(posedge clk);
        #1;
        check_outputs();
        we = 1'b0;
    endtask

    // Task to perform a read operation
    task automatic do_read;
        we = 1'b0;
        re = 1'b1;
        clr = 1'b0;
        @(posedge clk);
        #1;
        update_expected_read();
        update_expected_flags();
        // Wait another clock cycle for DUT outputs to settle
        @(posedge clk);
        #1;
        check_outputs();
        re = 1'b0;
    endtask

    // Task to attempt write when full (should be ignored)
    task automatic attempt_write_when_full(input [DW:1] data);
        din = data;
        we = 1'b1;
        re = 1'b0;
        clr = 1'b0;
        @(posedge clk);
        #1;
        // State should not change
        update_expected_flags();
        @(posedge clk);
        #1;
        check_outputs();
        we = 1'b0;
    endtask

    // Task to attempt read when empty (should be ignored)
    task automatic attempt_read_when_empty;
        we = 1'b0;
        re = 1'b1;
        clr = 1'b0;
        @(posedge clk);
        #1;
        // State should not change
        update_expected_flags();
        @(posedge clk);
        #1;
        check_outputs();
        re = 1'b0;
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk = 1'b0;
        rst = 1'b1;
        clr = 1'b0;
        din = {DW{1'b0}};
        we = 1'b0;
        re = 1'b0;

        // Initialize expected state
        init_expected_state();

        // Wait a few clock cycles for initialization
        repeat(2) @(posedge clk);

        // =============================================
        // [REQ_ASYNC_RESET] Test reset
        // =============================================
        $display("Testing reset...");
        apply_reset();
        check_outputs();

        // =============================================
        // [REQ_ASYNC_RESET] Test reset with we asserted
        // =============================================
        $display("Testing reset with we asserted...");
        // First write some data
        do_write(8'hAA);
        // Now assert reset while we is high
        we = 1'b1;
        din = 8'hFF;
        rst = 1'b0;
        @(posedge clk);
        #1;
        rst = 1'b1;
        @(posedge clk);
        #1;
        we = 1'b0;
        // Reset clears pointers and gray bit, but NOT the memory array.
        // dout reflects mem[rp] which retains old data (0xAA at slot 0).
        // Update expected state: pointers and gb reset, memory unchanged.
        expected_wp = 2'b00;
        expected_rp = 2'b00;
        expected_gb = 1'b0;
        expected_full = 1'b0;
        expected_empty = 1'b1;
        // expected_mem[0] still contains 0xAA from previous write
        // expected_dout is not checked when empty, so leave as-is
        // Wait for DUT outputs to settle after reset
        @(posedge clk);
        #1;
        if (empty !== 1'b1) begin
            $fatal(1, "[REQ_ASYNC_RESET] FAIL: empty not asserted after reset with we at time %t", $time);
        end
        if (full !== 1'b0) begin
            $fatal(1, "[REQ_ASYNC_RESET] FAIL: full asserted after reset with we at time %t", $time);
        end
        // Do not check dout when empty - memory contents are not cleared by reset
        check_outputs();

        // =============================================
        // [REQ_ASYNC_RESET] Test reset with re asserted
        // =============================================
        $display("Testing reset with re asserted...");
        // Write data to have something in memory
        do_write(8'hBB);
        re = 1'b1;
        rst = 1'b0;
        @(posedge clk);
        #1;
        rst = 1'b1;
        @(posedge clk);
        #1;
        re = 1'b0;
        // Reset clears pointers and gray bit, memory retains old data
        expected_wp = 2'b00;
        expected_rp = 2'b00;
        expected_gb = 1'b0;
        expected_full = 1'b0;
        expected_empty = 1'b1;
        // expected_mem[0] still contains 0xBB
        @(posedge clk);
        #1;
        if (empty !== 1'b1) begin
            $fatal(1, "[REQ_ASYNC_RESET] FAIL: empty not asserted after reset with re at time %t", $time);
        end
        if (full !== 1'b0) begin
            $fatal(1, "[REQ_ASYNC_RESET] FAIL: full asserted after reset with re at time %t", $time);
        end
        check_outputs();

        // =============================================
        // [REQ_CLEAR_OPERATION] Test clear
        // =============================================
        $display("Testing clear...");
        // Write some data first
        do_write(8'h11);
        do_write(8'h22);
        apply_clear();
        check_outputs();

        // =============================================
        // [REQ_CLEAR_OPERATION] Test clear with we asserted
        // =============================================
        $display("Testing clear with we asserted...");
        do_write(8'h33);
        we = 1'b1;
        din = 8'h44;
        clr = 1'b1;
        @(posedge clk);
        #1;
        clr = 1'b0;
        @(posedge clk);
        #1;
        we = 1'b0;
        // Clear resets pointers and gray bit, memory retains old data
        expected_wp = 2'b00;
        expected_rp = 2'b00;
        expected_gb = 1'b0;
        expected_full = 1'b0;
        expected_empty = 1'b1;
        // expected_mem[0] still contains 0x33
        @(posedge clk);
        #1;
        if (empty !== 1'b1) begin
            $fatal(1, "[REQ_CLEAR_OPERATION] FAIL: empty not asserted after clear with we at time %t", $time);
        end
        if (full !== 1'b0) begin
            $fatal(1, "[REQ_CLEAR_OPERATION] FAIL: full asserted after clear with we at time %t", $time);
        end
        check_outputs();

        // =============================================
        // [REQ_CLEAR_OPERATION] Test clear with re asserted
        // =============================================
        $display("Testing clear with re asserted...");
        do_write(8'h55);
        re = 1'b1;
        clr = 1'b1;
        @(posedge clk);
        #1;
        clr = 1'b0;
        @(posedge clk);
        #1;
        re = 1'b0;
        // Clear resets pointers and gray bit, memory retains old data
        expected_wp = 2'b00;
        expected_rp = 2'b00;
        expected_gb = 1'b0;
        expected_full = 1'b0;
        expected_empty = 1'b1;
        // expected_mem[0] still contains 0x55
        @(posedge clk);
        #1;
        if (empty !== 1'b1) begin
            $fatal(1, "[REQ_CLEAR_OPERATION] FAIL: empty not asserted after clear with re at time %t", $time);
        end
        if (full !== 1'b0) begin
            $fatal(1, "[REQ_CLEAR_OPERATION] FAIL: full asserted after clear with re at time %t", $time);
        end
        check_outputs();

        // =============================================
        // [REQ_WRITE_OPERATION] Test basic write
        // =============================================
        $display("Testing basic write operations...");
        apply_reset();
        // Write to first slot
        do_write(8'hA1);
        // Write to second slot
        do_write(8'hA2);
        // Write to third slot
        do_write(8'hA3);
        // Write to fourth slot (should become full)
        do_write(8'hA4);
        if (full !== 1'b1) begin
            $fatal(1, "[REQ_FULL_FLAG] FAIL: full not asserted after 4 writes at time %t", $time);
        end

        // =============================================
        // [REQ_READ_OPERATION] Test basic read
        // =============================================
        $display("Testing basic read operations...");
        // Read first data
        do_read();
        if (dout !== 8'hA1) begin
            $fatal(1, "[REQ_READ_OPERATION] FAIL: first read data mismatch. Expected %h, got %h at time %t",
                   8'hA1, dout, $time);
        end
        // Read second data
        do_read();
        if (dout !== 8'hA2) begin
            $fatal(1, "[REQ_READ_OPERATION] FAIL: second read data mismatch. Expected %h, got %h at time %t",
                   8'hA2, dout, $time);
        end
        // Read third data
        do_read();
        if (dout !== 8'hA3) begin
            $fatal(1, "[REQ_READ_OPERATION] FAIL: third read data mismatch. Expected %h, got %h at time %t",
                   8'hA3, dout, $time);
        end
        // Read fourth data (should become empty)
        do_read();
        if (dout !== 8'hA4) begin
            $fatal(1, "[REQ_READ_OPERATION] FAIL: fourth read data mismatch. Expected %h, got %h at time %t",
                   8'hA4, dout, $time);
        end
        if (empty !== 1'b1) begin
            $fatal(1, "[REQ_EMPTY_FLAG] FAIL: empty not asserted after reading all data at time %t", $time);
        end

        // =============================================
        // [REQ_WRITE_OPERATION] Test write when empty
        // =============================================
        $display("Testing write when empty...");
        apply_reset();
        do_write(8'hB1);
        if (empty !== 1'b0) begin
            $fatal(1, "[REQ_EMPTY_FLAG] FAIL: empty still asserted after write at time %t", $time);
        end

        // =============================================
        // [REQ_READ_OPERATION] Test read when full
        // =============================================
        $display("Testing read when full...");
        apply_reset();
        do_write(8'hC1);
        do_write(8'hC2);
        do_write(8'hC3);
        do_write(8'hC4);
        // Now full, read one
        do_read();
        if (full !== 1'b0) begin
            $fatal(1, "[REQ_FULL_FLAG] FAIL: full still asserted after read from full at time %t", $time);
        end

        // =============================================
        // [REQ_FULL_FLAG] Test write attempt when full
        // =============================================
        $display("Testing write attempt when full...");
        apply_reset();
        do_write(8'hD1);
        do_write(8'hD2);
        do_write(8'hD3);
        do_write(8'hD4);
        // Now full, attempt another write
        attempt_write_when_full(8'hD5);
        if (full !== 1'b1) begin
            $fatal(1, "[REQ_FULL_FLAG] FAIL: full not asserted after write attempt when full at time %t", $time);
        end
        // Verify data integrity by reading back
        do_read();
        if (dout !== 8'hD1) begin
            $fatal(1, "[REQ_FULL_FLAG] FAIL: data corrupted after write attempt when full. Expected %h, got %h at time %t",
                   8'hD1, dout, $time);
        end

        // =============================================
        // [REQ_EMPTY_FLAG] Test read attempt when empty
        // =============================================
        $display("Testing read attempt when empty...");
        apply_reset();
        attempt_read_when_empty();
        if (empty !== 1'b1) begin
            $fatal(1, "[REQ_EMPTY_FLAG] FAIL: empty not asserted after read attempt when empty at time %t", $time);
        end

        // =============================================
        // [REQ_GRAY_BIT_MANAGEMENT] Test gray bit management
        // =============================================
        $display("Testing gray bit management...");
        apply_reset();
        // Gray bit should be 0 after reset
        // Write 4 times to make full (gray bit should become 1)
        do_write(8'hE1);
        do_write(8'hE2);
        do_write(8'hE3);
        do_write(8'hE4);
        if (full !== 1'b1) begin
            $fatal(1, "[REQ_GRAY_BIT_MANAGEMENT] FAIL: full not set when gray bit should be 1 at time %t", $time);
        end
        // Read to clear gray bit
        do_read();
        if (full !== 1'b0) begin
            $fatal(1, "[REQ_GRAY_BIT_MANAGEMENT] FAIL: full not cleared after read (gray bit should be 0) at time %t", $time);
        end
        // Read remaining to make empty
        do_read();
        do_read();
        do_read();
        if (empty !== 1'b1) begin
            $fatal(1, "[REQ_GRAY_BIT_MANAGEMENT] FAIL: empty not set when gray bit should be 0 at time %t", $time);
        end

        // =============================================
        // Test wrap-around behavior
        // =============================================
        $display("Testing wrap-around behavior...");
        apply_reset();
        // Fill FIFO
        do_write(8'hF1);
        do_write(8'hF2);
        do_write(8'hF3);
        do_write(8'hF4);
        // Read two
        do_read();
        do_read();
        // Write two more (should wrap around)
        do_write(8'hF5);
        do_write(8'hF6);
        // Read all four to verify order
        do_read(); // should be F3
        if (dout !== 8'hF3) begin
            $fatal(1, "FAIL: wrap-around read data mismatch for F3. Expected %h, got %h at time %t",
                   8'hF3, dout, $time);
        end
        do_read(); // should be F4
        if (dout !== 8'hF4) begin
            $fatal(1, "FAIL: wrap-around read data mismatch for F4. Expected %h, got %h at time %t",
                   8'hF4, dout, $time);
        end
        do_read(); // should be F5
        if (dout !== 8'hF5) begin
            $fatal(1, "FAIL: wrap-around read data mismatch for F5. Expected %h, got %h at time %t",
                   8'hF5, dout, $time);
        end
        do_read(); // should be F6
        if (dout !== 8'hF6) begin
            $fatal(1, "FAIL: wrap-around read data mismatch for F6. Expected %h, got %h at time %t",
                   8'hF6, dout, $time);
        end
        if (empty !== 1'b1) begin
            $fatal(1, "FAIL: FIFO not empty after wrap-around test at time %t", $time);
        end

        // =============================================
        // Test simultaneous read and write
        // =============================================
        $display("Testing simultaneous read and write...");
        apply_reset();
        // Write one data
        do_write(8'h11);
        // Now try simultaneous read and write
        din = 8'h22;
        we = 1'b1;
        re = 1'b1;
        @(posedge clk);
        #1;
        // Update expected state: read happens first, then write
        // Since not full and not empty, both should proceed.
        // After write 0x11: wp=1, rp=0, gb=0
        // Read: output 0x11, rp increments to 1, gb cleared (already 0)
        // Write: write 0x22 at wp=1, wp increments to 2, gb stays 0 (wp!=rp)
        expected_dout = expected_mem[expected_rp]; // 0x11
        expected_mem[expected_wp] = din; // write 0x22 at wp=1
        expected_rp = expected_rp + 2'b01; // rp=1
        expected_wp = expected_wp + 2'b01; // wp=2
        expected_gb = 1'b0; // cleared by read
        update_expected_flags();
        @(posedge clk);
        #1;
        check_outputs();
        we = 1'b0;
        re = 1'b0;

        // Verify remaining data
        do_read(); // should be 0x22
        if (dout !== 8'h22) begin
            $fatal(1, "FAIL: simultaneous read/write data mismatch. Expected %h, got %h at time %t",
                   8'h22, dout, $time);
        end

        // =============================================
        // All tests passed
        // =============================================
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
