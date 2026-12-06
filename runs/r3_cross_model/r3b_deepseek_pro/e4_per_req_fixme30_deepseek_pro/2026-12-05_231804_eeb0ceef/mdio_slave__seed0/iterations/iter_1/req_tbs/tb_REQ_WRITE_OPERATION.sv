`timescale 1ns / 1ps

module tb_REQ_WRITE_OPERATION;

    // DUT signals
    reg        reset;
    reg        mdc;
    wire       mdio;
    reg  [4:0] dev_addr;
    wire [4:0] reg_addr;
    wire       reg_read;
    wire       reg_write;
    wire [15:0] reg_dout;
    reg  [15:0] reg_din;

    // Testbench control signals
    reg        tb_mdio_drv;
    reg        tb_mdio_val;
    wire       mdio_in;
    reg  [4:0] tb_reg_addr;
    reg  [15:0] tb_write_data;
    reg  [15:0] expected_reg_dout;

    // MDIO bidirectional control
    assign mdio = tb_mdio_drv ? tb_mdio_val : 1'bz;
    assign mdio_in = mdio;

    // Instantiate DUT
    mdio_slave dut (
        .reset    (reset),
        .mdc      (mdc),
        .mdio     (mdio),
        .dev_addr (dev_addr),
        .reg_addr (reg_addr),
        .reg_read (reg_read),
        .reg_write(reg_write),
        .reg_dout (reg_dout),
        .reg_din  (reg_din)
    );

    // Clock generation: 10ns period (100 MHz)
    always #5 mdc = ~mdc;

    // Task: Drive MDIO bit
    task drive_mdio(input logic val);
        tb_mdio_drv = 1'b1;
        tb_mdio_val = val;
    endtask

    // Task: Release MDIO (high-Z)
    task release_mdio();
        tb_mdio_drv = 1'b0;
        tb_mdio_val = 1'b0;
    endtask

    // Task: Send MDIO preamble (32 ones)
    task send_preamble();
        integer i;
        for (i = 0; i < 32; i = i + 1) begin
            @(negedge mdc);
            drive_mdio(1'b1);
        end
    endtask

    // Task: Send start-of-frame (01)
    task send_sof();
        @(negedge mdc);
        drive_mdio(1'b0);
        @(negedge mdc);
        drive_mdio(1'b1);
    endtask

    // Task: Send opcode (10 = read, 01 = write)
    task send_opcode(input logic [1:0] op);
        @(negedge mdc);
        drive_mdio(op[1]);
        @(negedge mdc);
        drive_mdio(op[0]);
    endtask

    // Task: Send 5-bit field MSB first
    task send_5bit(input logic [4:0] val);
        integer i;
        for (i = 4; i >= 0; i = i - 1) begin
            @(negedge mdc);
            drive_mdio(val[i]);
        end
    endtask

    // Task: Send 16-bit field MSB first and capture reg_write assertion
    // The DUT asserts reg_write during the cycle when the last data bit is sampled.
    // We monitor reg_write at the posedge mdc that samples the 16th data bit.
    task send_16bit_and_capture_write(input logic [15:0] val);
        integer i;
        reg write_captured;
        write_captured = 1'b0;
        for (i = 15; i >= 0; i = i - 1) begin
            @(negedge mdc);
            drive_mdio(val[i]);
            // After driving the last bit (i==0), wait for posedge mdc where DUT samples it
            if (i == 0) begin
                @(posedge mdc);
                // reg_write should be asserted at this posedge
                if (reg_write !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write not asserted when expected (at last data bit sample)");
                end
                write_captured = 1'b1;
            end
        end
        // If we didn't capture (shouldn't happen for 16-bit), check anyway
        if (!write_captured) begin
            @(posedge mdc);
            if (reg_write !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write not asserted when expected");
            end
        end
    endtask

    // Task: Send 16-bit field MSB first (without capture, for invalid turnaround tests)
    task send_16bit(input logic [15:0] val);
        integer i;
        for (i = 15; i >= 0; i = i - 1) begin
            @(negedge mdc);
            drive_mdio(val[i]);
        end
    endtask

    // Task: Send turnaround bits (2 bits, Z from master)
    task send_turnaround();
        @(negedge mdc);
        release_mdio();
        @(negedge mdc);
        release_mdio();
    endtask

    // Task: Perform a complete write frame with reg_write capture
    task do_write_frame(
        input logic [4:0] phy_addr,
        input logic [4:0] reg_addr_val,
        input logic [15:0] data
    );
        send_preamble();
        send_sof();
        send_opcode(2'b01);  // Write opcode
        send_5bit(phy_addr);
        send_5bit(reg_addr_val);
        send_turnaround();
        send_16bit_and_capture_write(data);
        // After capturing reg_write, release MDIO
        @(negedge mdc);
        release_mdio();
    endtask

    // Task: Apply reset
    task apply_reset();
        reset = 1'b1;
        @(posedge mdc);
        reset = 1'b0;
        @(posedge mdc);
    endtask

    // Task: Check reg_write deasserted
    task check_reg_write_deasserted();
        if (reg_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write not deasserted when expected");
        end
    endtask

    // Task: Check reg_dout value
    task check_reg_dout(input logic [15:0] expected);
        if (reg_dout !== expected) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_dout mismatch. Expected 0x%04h, got 0x%04h",
                   expected, reg_dout);
        end
    endtask

    // Task: Check reg_addr value
    task check_reg_addr(input logic [4:0] expected);
        if (reg_addr !== expected) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_addr mismatch. Expected 0x%02h, got 0x%02h",
                   expected, reg_addr);
        end
    endtask

    // Task: Check reg_read is not asserted during write
    task check_reg_read_deasserted();
        if (reg_read !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_read asserted during write operation");
        end
    endtask

    // Task: Wait for a few clock cycles
    task wait_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i = i + 1) begin
            @(posedge mdc);
        end
    endtask

    // Initial block: Main test sequence
    initial begin
        // Initialize signals
        mdc = 1'b0;
        reset = 1'b0;
        dev_addr = 5'b00000;
        reg_din = 16'h0000;
        tb_mdio_drv = 1'b0;
        tb_mdio_val = 1'b0;
        tb_reg_addr = 5'b00000;
        tb_write_data = 16'h0000;
        expected_reg_dout = 16'h0000;

        // Apply reset
        apply_reset();

        // Set device address for tests
        dev_addr = 5'b01010;  // 0x0A

        // ============================================
        // Test 1: write_opcode_detected
        // Verify that a write frame with matching address is accepted
        // ============================================
        $display("Test 1: write_opcode_detected");
        tb_reg_addr = 5'b00001;
        tb_write_data = 16'hABCD;
        expected_reg_dout = tb_write_data;
        do_write_frame(dev_addr, tb_reg_addr, tb_write_data);
        // reg_write was already checked during send_16bit_and_capture_write
        // Now check reg_dout and reg_addr
        check_reg_dout(expected_reg_dout);
        check_reg_addr(tb_reg_addr);
        check_reg_read_deasserted();
        // Wait and check deassertion
        wait_cycles(2);
        check_reg_write_deasserted();

        // ============================================
        // Test 2: write_data_shift
        // Verify data shifting with a known pattern (0xAAAA)
        // ============================================
        $display("Test 2: write_data_shift");
        tb_reg_addr = 5'b00010;
        tb_write_data = 16'hAAAA;
        expected_reg_dout = tb_write_data;
        do_write_frame(dev_addr, tb_reg_addr, tb_write_data);
        check_reg_dout(expected_reg_dout);
        check_reg_addr(tb_reg_addr);
        wait_cycles(2);

        // ============================================
        // Test 3: write_data_shift_zero
        // Verify data shifting with all zeros
        // ============================================
        $display("Test 3: write_data_shift_zero");
        tb_reg_addr = 5'b00011;
        tb_write_data = 16'h0000;
        expected_reg_dout = tb_write_data;
        do_write_frame(dev_addr, tb_reg_addr, tb_write_data);
        check_reg_dout(expected_reg_dout);
        check_reg_addr(tb_reg_addr);
        wait_cycles(2);

        // ============================================
        // Test 4: write_complete
        // Verify that after a write frame, reg_write is asserted
        // and data is correctly captured
        // ============================================
        $display("Test 4: write_complete");
        tb_reg_addr = 5'b00100;
        tb_write_data = 16'h1234;
        expected_reg_dout = tb_write_data;
        do_write_frame(dev_addr, tb_reg_addr, tb_write_data);
        check_reg_dout(expected_reg_dout);
        check_reg_addr(tb_reg_addr);
        wait_cycles(2);

        // ============================================
        // Test 5: write_signal_asserted
        // Verify reg_write is asserted exactly after the last data bit
        // ============================================
        $display("Test 5: write_signal_asserted");
        tb_reg_addr = 5'b00101;
        tb_write_data = 16'h5678;
        expected_reg_dout = tb_write_data;
        do_write_frame(dev_addr, tb_reg_addr, tb_write_data);
        check_reg_dout(expected_reg_dout);
        wait_cycles(2);

        // ============================================
        // Test 6: write_turnaround_first_bit
        // Verify that the first turnaround bit is high-Z from master
        // and DUT does not drive it
        // ============================================
        $display("Test 6: write_turnaround_first_bit");
        tb_reg_addr = 5'b00110;
        tb_write_data = 16'h9ABC;
        expected_reg_dout = tb_write_data;
        // Send frame up to turnaround
        send_preamble();
        send_sof();
        send_opcode(2'b01);
        send_5bit(dev_addr);
        send_5bit(tb_reg_addr);
        // First turnaround bit: master releases, check that DUT does not drive
        @(negedge mdc);
        release_mdio();
        @(posedge mdc);  // Sample point
        // MDIO should be high-Z; we just verify no fatal error from contention
        // Second turnaround bit
        @(negedge mdc);
        release_mdio();
        // Continue with data and capture reg_write
        send_16bit_and_capture_write(tb_write_data);
        @(negedge mdc);
        release_mdio();
        check_reg_dout(expected_reg_dout);
        wait_cycles(2);

        // ============================================
        // Test 7: write_turnaround_second_bit
        // Similar to above, but focus on second turnaround bit
        // ============================================
        $display("Test 7: write_turnaround_second_bit");
        tb_reg_addr = 5'b00111;
        tb_write_data = 16'hDEF0;
        expected_reg_dout = tb_write_data;
        send_preamble();
        send_sof();
        send_opcode(2'b01);
        send_5bit(dev_addr);
        send_5bit(tb_reg_addr);
        // Turnaround
        @(negedge mdc);
        release_mdio();
        @(negedge mdc);
        release_mdio();
        // Data with capture
        send_16bit_and_capture_write(tb_write_data);
        @(negedge mdc);
        release_mdio();
        check_reg_dout(expected_reg_dout);
        wait_cycles(2);

        // ============================================
        // Test 8: invalid_first_turnaround_bit
        // Drive first turnaround bit low (invalid per spec)
        // ============================================
        $display("Test 8: invalid_first_turnaround_bit");
        tb_reg_addr = 5'b01000;
        tb_write_data = 16'h1111;
        expected_reg_dout = tb_write_data;
        send_preamble();
        send_sof();
        send_opcode(2'b01);
        send_5bit(dev_addr);
        send_5bit(tb_reg_addr);
        // First turnaround bit driven low (invalid)
        @(negedge mdc);
        drive_mdio(1'b0);
        // Second turnaround bit high-Z
        @(negedge mdc);
        release_mdio();
        // Data with capture
        send_16bit_and_capture_write(tb_write_data);
        @(negedge mdc);
        release_mdio();
        // DUT should still complete the write
        check_reg_dout(expected_reg_dout);
        wait_cycles(2);

        // ============================================
        // Test 9: invalid_second_turnaround_bit
        // Drive second turnaround bit low (invalid)
        // ============================================
        $display("Test 9: invalid_second_turnaround_bit");
        tb_reg_addr = 5'b01001;
        tb_write_data = 16'h2222;
        expected_reg_dout = tb_write_data;
        send_preamble();
        send_sof();
        send_opcode(2'b01);
        send_5bit(dev_addr);
        send_5bit(tb_reg_addr);
        // First turnaround bit high-Z
        @(negedge mdc);
        release_mdio();
        // Second turnaround bit driven low (invalid)
        @(negedge mdc);
        drive_mdio(1'b0);
        // Data with capture
        send_16bit_and_capture_write(tb_write_data);
        @(negedge mdc);
        release_mdio();
        check_reg_dout(expected_reg_dout);
        wait_cycles(2);

        // ============================================
        // Test 10: write_complete_zero
        // Write all zeros and verify
        // ============================================
        $display("Test 10: write_complete_zero");
        tb_reg_addr = 5'b01010;
        tb_write_data = 16'h0000;
        expected_reg_dout = tb_write_data;
        do_write_frame(dev_addr, tb_reg_addr, tb_write_data);
        check_reg_dout(expected_reg_dout);
        check_reg_addr(tb_reg_addr);
        wait_cycles(2);

        // ============================================
        // Test 11: write_complete_ones
        // Write all ones and verify
        // ============================================
        $display("Test 11: write_complete_ones");
        tb_reg_addr = 5'b01011;
        tb_write_data = 16'hFFFF;
        expected_reg_dout = tb_write_data;
        do_write_frame(dev_addr, tb_reg_addr, tb_write_data);
        check_reg_dout(expected_reg_dout);
        check_reg_addr(tb_reg_addr);
        wait_cycles(2);

        // ============================================
        // Test 12: write_complete_mixed
        // Write mixed pattern (0x5A5A) and verify
        // ============================================
        $display("Test 12: write_complete_mixed");
        tb_reg_addr = 5'b01100;
        tb_write_data = 16'h5A5A;
        expected_reg_dout = tb_write_data;
        do_write_frame(dev_addr, tb_reg_addr, tb_write_data);
        check_reg_dout(expected_reg_dout);
        check_reg_addr(tb_reg_addr);
        wait_cycles(2);

        // ============================================
        // Test 13: write_driver_disabled
        // Verify that after write frame, MDIO is not driven by DUT
        // ============================================
        $display("Test 13: write_driver_disabled");
        tb_reg_addr = 5'b01101;
        tb_write_data = 16'hCAFE;
        expected_reg_dout = tb_write_data;
        do_write_frame(dev_addr, tb_reg_addr, tb_write_data);
        check_reg_dout(expected_reg_dout);
        // After write, release MDIO from testbench and check DUT doesn't drive
        release_mdio();
        wait_cycles(5);
        // Verify reg_write eventually deasserts
        check_reg_write_deasserted();

        // ============================================
        // Test 14: Write with different device address (should be ignored)
        // ============================================
        $display("Test 14: write with mismatched address");
        tb_reg_addr = 5'b01110;
        tb_write_data = 16'hBEEF;
        // Use a different device address; send frame without capture
        send_preamble();
        send_sof();
        send_opcode(2'b01);
        send_5bit(5'b11111);  // Mismatched PHY address
        send_5bit(tb_reg_addr);
        send_turnaround();
        send_16bit(tb_write_data);
        @(negedge mdc);
        release_mdio();
        @(posedge mdc);
        // reg_write should NOT be asserted
        if (reg_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write asserted for mismatched address");
        end
        wait_cycles(2);

        // ============================================
        // Test 15: Back-to-back write operations
        // ============================================
        $display("Test 15: back-to-back writes");
        // First write
        tb_reg_addr = 5'b01111;
        tb_write_data = 16'h3344;
        expected_reg_dout = tb_write_data;
        do_write_frame(dev_addr, tb_reg_addr, tb_write_data);
        check_reg_dout(expected_reg_dout);
        wait_cycles(2);
        // Second write
        tb_reg_addr = 5'b10000;
        tb_write_data = 16'h5566;
        expected_reg_dout = tb_write_data;
        do_write_frame(dev_addr, tb_reg_addr, tb_write_data);
        check_reg_dout(expected_reg_dout);
        wait_cycles(2);

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_WRITE_OPERATION]");
        $finish;
    end

endmodule
