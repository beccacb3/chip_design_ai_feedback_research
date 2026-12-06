// Testbench for mdio_slave: REQ_WRITE_OPERATION
// Verifies write opcode detection, data shifting, turnaround bits,
// write completion, and reg_write assertion.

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

    // Testbench control
    reg        tb_mdio_drv;
    reg        tb_mdio_val;
    wire       mdio_in;
    reg  [15:0] expected_reg_dout;
    reg  [4:0]  expected_reg_addr;
    reg         write_in_progress;
    integer     bit_idx;
    integer     test_num;

    // MDIO bidirectional control
    assign mdio = tb_mdio_drv ? tb_mdio_val : 1'bz;
    assign mdio_in = mdio;

    // DUT instantiation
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

    // Clock generation: 100 MHz (10 ns period)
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

    // Task: Send a complete MDIO write frame
    // Parameters: phy_addr, reg_addr, write_data
    task send_write_frame(
        input [4:0]  phy_addr,
        input [4:0]  reg_addr_val,
        input [15:0] write_data
    );
        integer i;
        begin
            // Preamble: 32 ones
            for (i = 0; i < 32; i = i + 1) begin
                @(negedge mdc);
                drive_mdio(1'b1);
            end

            // Start of frame: 01
            @(negedge mdc);
            drive_mdio(1'b0);
            @(negedge mdc);
            drive_mdio(1'b1);

            // Opcode: 01 (write)
            @(negedge mdc);
            drive_mdio(1'b0);
            @(negedge mdc);
            drive_mdio(1'b1);

            // PHY address: 5 bits, MSB first
            for (i = 4; i >= 0; i = i - 1) begin
                @(negedge mdc);
                drive_mdio(phy_addr[i]);
            end

            // Register address: 5 bits, MSB first
            for (i = 4; i >= 0; i = i - 1) begin
                @(negedge mdc);
                drive_mdio(reg_addr_val[i]);
            end

            // Turnaround: 10
            @(negedge mdc);
            drive_mdio(1'b1);
            @(negedge mdc);
            drive_mdio(1'b0);

            // Data: 16 bits, MSB first
            for (i = 15; i >= 0; i = i - 1) begin
                @(negedge mdc);
                drive_mdio(write_data[i]);
            end

            // Release MDIO after frame
            @(negedge mdc);
            release_mdio();
        end
    endtask

    // Task: Apply reset
    task apply_reset();
        begin
            @(negedge mdc);
            reset = 1'b1;
            @(negedge mdc);
            reset = 1'b0;
            release_mdio();
        end
    endtask

    // Task: Check write completion and signals
    task check_write_complete(
        input [4:0]  exp_reg_addr,
        input [15:0] exp_data
    );
        begin
            // Wait for reg_write assertion
            // After the last data bit is shifted in (at negedge mdc),
            // the DUT should assert reg_write on the next posedge or shortly after.
            // We'll wait a few cycles and check.
            repeat (2) @(posedge mdc);

            if (reg_write !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write not asserted after write frame. Test: %0d", test_num);
            end

            if (reg_addr !== exp_reg_addr) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_addr mismatch. Expected: %0d, Got: %0d. Test: %0d",
                       exp_reg_addr, reg_addr, test_num);
            end

            if (reg_dout !== exp_data) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_dout mismatch. Expected: 0x%h, Got: 0x%h. Test: %0d",
                       exp_data, reg_dout, test_num);
            end

            if (reg_read !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_read asserted during write operation. Test: %0d", test_num);
            end

            $display("Write operation verified: reg_addr=%0d, reg_dout=0x%h", reg_addr, reg_dout);
        end
    endtask

    // Task: Send a write frame with invalid turnaround bits and verify no write
    task send_invalid_turnaround_frame(
        input [4:0]  phy_addr,
        input [4:0]  reg_addr_val,
        input [15:0] write_data,
        input        ta_bit1,
        input        ta_bit2
    );
        integer i;
        begin
            // Preamble: 32 ones
            for (i = 0; i < 32; i = i + 1) begin
                @(negedge mdc);
                drive_mdio(1'b1);
            end

            // Start of frame: 01
            @(negedge mdc);
            drive_mdio(1'b0);
            @(negedge mdc);
            drive_mdio(1'b1);

            // Opcode: 01 (write)
            @(negedge mdc);
            drive_mdio(1'b0);
            @(negedge mdc);
            drive_mdio(1'b1);

            // PHY address
            for (i = 4; i >= 0; i = i - 1) begin
                @(negedge mdc);
                drive_mdio(phy_addr[i]);
            end

            // Register address
            for (i = 4; i >= 0; i = i - 1) begin
                @(negedge mdc);
                drive_mdio(reg_addr_val[i]);
            end

            // Turnaround: invalid bits
            @(negedge mdc);
            drive_mdio(ta_bit1);
            @(negedge mdc);
            drive_mdio(ta_bit2);

            // Data
            for (i = 15; i >= 0; i = i - 1) begin
                @(negedge mdc);
                drive_mdio(write_data[i]);
            end

            @(negedge mdc);
            release_mdio();
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        mdc = 1'b0;
        reset = 1'b0;
        dev_addr = 5'b00001;  // DUT device address
        reg_din = 16'h0000;
        tb_mdio_drv = 1'b0;
        tb_mdio_val = 1'b0;
        test_num = 0;
        write_in_progress = 0;

        // Apply reset
        apply_reset();

        // Verify reset state: reg_write should be low
        @(posedge mdc);
        if (reg_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write asserted after reset.");
        end

        // ============================================
        // Test 1: Basic write operation (write_opcode_detected, write_data_shift, write_complete, write_signal_asserted)
        // ============================================
        test_num = 1;
        $display("Test %0d: Basic write operation", test_num);
        send_write_frame(dev_addr, 5'h0A, 16'hABCD);
        check_write_complete(5'h0A, 16'hABCD);

        // ============================================
        // Test 2: Write data with all zeros (write_data_shift_zero, write_complete_zero)
        // ============================================
        test_num = 2;
        $display("Test %0d: Write all zeros", test_num);
        send_write_frame(dev_addr, 5'h00, 16'h0000);
        check_write_complete(5'h00, 16'h0000);

        // ============================================
        // Test 3: Write data with all ones (write_complete_ones)
        // ============================================
        test_num = 3;
        $display("Test %0d: Write all ones", test_num);
        send_write_frame(dev_addr, 5'h1F, 16'hFFFF);
        check_write_complete(5'h1F, 16'hFFFF);

        // ============================================
        // Test 4: Write to different register address
        // ============================================
        test_num = 4;
        $display("Test %0d: Write to different register", test_num);
        send_write_frame(dev_addr, 5'h15, 16'h1234);
        check_write_complete(5'h15, 16'h1234);

        // ============================================
        // Test 5: Write with different PHY address (should be ignored)
        // ============================================
        test_num = 5;
        $display("Test %0d: Write with mismatched PHY address", test_num);
        begin
            // Send frame with wrong PHY address
            send_write_frame(5'h02, 5'h0B, 16'hDEAD);
            // Wait and verify reg_write is NOT asserted
            repeat (5) @(posedge mdc);
            if (reg_write === 1'b1) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write asserted for mismatched PHY address. Test: %0d", test_num);
            end
            $display("Write correctly ignored for mismatched PHY address");
        end

        // ============================================
        // Test 6: Invalid first turnaround bit (write_turnaround_first_bit, invalid_first_turnaround_bit)
        // ============================================
        test_num = 6;
        $display("Test %0d: Invalid first turnaround bit (0 instead of 1)", test_num);
        send_invalid_turnaround_frame(dev_addr, 5'h0C, 16'hBEEF, 1'b0, 1'b0);
        repeat (5) @(posedge mdc);
        if (reg_write === 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write asserted with invalid first turnaround bit. Test: %0d", test_num);
        end
        $display("Write correctly suppressed for invalid first turnaround bit");

        // ============================================
        // Test 7: Invalid second turnaround bit (write_turnaround_second_bit, invalid_second_turnaround_bit)
        // ============================================
        test_num = 7;
        $display("Test %0d: Invalid second turnaround bit (1 instead of 0)", test_num);
        send_invalid_turnaround_frame(dev_addr, 5'h0D, 16'hCAFE, 1'b1, 1'b1);
        repeat (5) @(posedge mdc);
        if (reg_write === 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write asserted with invalid second turnaround bit. Test: %0d", test_num);
        end
        $display("Write correctly suppressed for invalid second turnaround bit");

        // ============================================
        // Test 8: Both turnaround bits invalid
        // ============================================
        test_num = 8;
        $display("Test %0d: Both turnaround bits invalid (00)", test_num);
        send_invalid_turnaround_frame(dev_addr, 5'h0E, 16'hF00D, 1'b0, 1'b0);
        repeat (5) @(posedge mdc);
        if (reg_write === 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write asserted with both turnaround bits invalid. Test: %0d", test_num);
        end
        $display("Write correctly suppressed for both turnaround bits invalid");

        // ============================================
        // Test 9: Write after reset again to ensure state machine recovers
        // ============================================
        test_num = 9;
        $display("Test %0d: Write after reset", test_num);
        apply_reset();
        send_write_frame(dev_addr, 5'h10, 16'h55AA);
        check_write_complete(5'h10, 16'h55AA);

        // ============================================
        // Test 10: Consecutive writes
        // ============================================
        test_num = 10;
        $display("Test %0d: Consecutive writes", test_num);
        send_write_frame(dev_addr, 5'h01, 16'h1111);
        check_write_complete(5'h01, 16'h1111);
        send_write_frame(dev_addr, 5'h02, 16'h2222);
        check_write_complete(5'h02, 16'h2222);
        send_write_frame(dev_addr, 5'h03, 16'h3333);
        check_write_complete(5'h03, 16'h3333);

        // All tests passed
        $display("PASS: [REQ_WRITE_OPERATION]");
        $finish;
    end

endmodule
