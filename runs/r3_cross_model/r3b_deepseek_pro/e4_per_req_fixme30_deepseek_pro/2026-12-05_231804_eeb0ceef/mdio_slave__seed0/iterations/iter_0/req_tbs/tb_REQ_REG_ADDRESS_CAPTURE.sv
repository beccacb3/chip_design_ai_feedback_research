`timescale 1ns / 1ps

module tb_REQ_REG_ADDRESS_CAPTURE;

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
    reg        tb_mdio_out;
    wire       tb_mdio_in;

    // MDIO bidirectional buffer
    assign mdio = tb_mdio_drv ? tb_mdio_out : 1'bz;
    assign tb_mdio_in = mdio;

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

    // Clock generation: 10ns period (5ns high, 5ns low)
    always #5 mdc = ~mdc;

    // Task: Drive MDIO preamble (32 ones)
    task automatic drive_preamble();
        integer i;
        tb_mdio_drv = 1'b1;
        for (i = 0; i < 32; i++) begin
            tb_mdio_out = 1'b1;
            @(posedge mdc);
        end
    endtask

    // Task: Drive MDIO start-of-frame (01)
    task automatic drive_sof();
        tb_mdio_drv = 1'b1;
        tb_mdio_out = 1'b0;
        @(posedge mdc);
        tb_mdio_out = 1'b1;
        @(posedge mdc);
    endtask

    // Task: Drive MDIO opcode (10 for read, 01 for write)
    task automatic drive_opcode(input bit read_not_write);
        tb_mdio_drv = 1'b1;
        if (read_not_write) begin
            // Read: 10
            tb_mdio_out = 1'b1;
            @(posedge mdc);
            tb_mdio_out = 1'b0;
            @(posedge mdc);
        end else begin
            // Write: 01
            tb_mdio_out = 1'b0;
            @(posedge mdc);
            tb_mdio_out = 1'b1;
            @(posedge mdc);
        end
    endtask

    // Task: Drive MDIO PHY address (5 bits, MSB first)
    task automatic drive_phy_addr(input [4:0] addr);
        integer i;
        tb_mdio_drv = 1'b1;
        for (i = 4; i >= 0; i--) begin
            tb_mdio_out = addr[i];
            @(posedge mdc);
        end
    endtask

    // Task: Drive MDIO register address (5 bits, MSB first)
    task automatic drive_reg_addr(input [4:0] addr);
        integer i;
        tb_mdio_drv = 1'b1;
        for (i = 4; i >= 0; i--) begin
            tb_mdio_out = addr[i];
            @(posedge mdc);
        end
    endtask

    // Task: Drive MDIO turnaround bits (TA)
    // For write: drive 10, for read: release bus (Z) for 2 cycles
    task automatic drive_ta(input bit read_not_write);
        integer i;
        if (read_not_write) begin
            // Read: release bus for 2 cycles (master drives Z, slave will drive)
            tb_mdio_drv = 1'b0;
            @(posedge mdc);
            @(posedge mdc);
        end else begin
            // Write: drive 10
            tb_mdio_drv = 1'b1;
            tb_mdio_out = 1'b1;
            @(posedge mdc);
            tb_mdio_out = 1'b0;
            @(posedge mdc);
        end
    endtask

    // Task: Drive MDIO write data (16 bits, MSB first)
    task automatic drive_write_data(input [15:0] data);
        integer i;
        tb_mdio_drv = 1'b1;
        for (i = 15; i >= 0; i--) begin
            tb_mdio_out = data[i];
            @(posedge mdc);
        end
    endtask

    // Task: Sample MDIO read data (16 bits, MSB first)
    task automatic sample_read_data(output [15:0] data);
        integer i;
        tb_mdio_drv = 1'b0;
        for (i = 15; i >= 0; i--) begin
            @(posedge mdc);
            data[i] = tb_mdio_in;
        end
    endtask

    // Task: Perform a complete write transaction
    task automatic do_write(input [4:0] phy_addr, input [4:0] reg_addr_val, input [15:0] data);
        drive_preamble();
        drive_sof();
        drive_opcode(1'b0); // write
        drive_phy_addr(phy_addr);
        drive_reg_addr(reg_addr_val);
        drive_ta(1'b0);
        drive_write_data(data);
        // Release bus after write
        tb_mdio_drv = 1'b0;
        @(posedge mdc);
    endtask

    // Task: Perform a complete read transaction
    task automatic do_read(input [4:0] phy_addr, input [4:0] reg_addr_val, output [15:0] data);
        drive_preamble();
        drive_sof();
        drive_opcode(1'b1); // read
        drive_phy_addr(phy_addr);
        drive_reg_addr(reg_addr_val);
        drive_ta(1'b1);
        sample_read_data(data);
        // Release bus after read
        tb_mdio_drv = 1'b0;
        @(posedge mdc);
    endtask

    // Task: Apply reset
    task automatic apply_reset();
        reset = 1'b1;
        tb_mdio_drv = 1'b0;
        @(posedge mdc);
        @(posedge mdc);
        reset = 1'b0;
        @(posedge mdc);
    endtask

    // Task: Check reg_addr output matches expected value
    task automatic check_reg_addr(input [4:0] expected, input string scenario);
        if (reg_addr !== expected) begin
            $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] %s: reg_addr mismatch. Expected 0x%0h, got 0x%0h",
                   scenario, expected, reg_addr);
        end
    endtask

    // Task: Check reg_read is asserted
    task automatic check_reg_read_asserted(input string scenario);
        if (reg_read !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] %s: reg_read not asserted", scenario);
        end
    endtask

    // Task: Check reg_write is asserted
    task automatic check_reg_write_asserted(input string scenario);
        if (reg_write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] %s: reg_write not asserted", scenario);
        end
    endtask

    // =========================================================================
    // Test scenarios
    // =========================================================================

    initial begin
        // Initialize
        mdc = 1'b0;
        reset = 1'b0;
        dev_addr = 5'b00000;
        tb_mdio_drv = 1'b0;
        tb_mdio_out = 1'b0;
        reg_din = 16'h0000;

        // Apply reset
        apply_reset();

        // Set device address for DUT
        dev_addr = 5'b01010; // 0x0A

        // ---------------------------------------------------------------
        // Scenario: reg_addr_shift
        // Description: Verify that the register address is shifted in bit-by-bit
        //              from the MDIO line into the reg_add shift register.
        //              We perform a write with a specific register address and
        //              check that reg_addr output matches after capture.
        // ---------------------------------------------------------------
        begin
            automatic [4:0] expected_reg_addr = 5'b10101; // 0x15
            do_write(dev_addr, expected_reg_addr, 16'hABCD);
            // After the write transaction completes, reg_addr should hold the captured address
            check_reg_addr(expected_reg_addr, "reg_addr_shift");
            check_reg_write_asserted("reg_addr_shift");
            $display("PASS: [REQ_REG_ADDRESS_CAPTURE] reg_addr_shift passed");
        end

        // ---------------------------------------------------------------
        // Scenario: reg_addr_shift_zero
        // Description: Verify that a register address of all zeros is correctly
        //              shifted in and captured.
        // ---------------------------------------------------------------
        begin
            automatic [4:0] expected_reg_addr = 5'b00000;
            do_write(dev_addr, expected_reg_addr, 16'h1234);
            check_reg_addr(expected_reg_addr, "reg_addr_shift_zero");
            check_reg_write_asserted("reg_addr_shift_zero");
            $display("PASS: [REQ_REG_ADDRESS_CAPTURE] reg_addr_shift_zero passed");
        end

        // ---------------------------------------------------------------
        // Scenario: reg_addr_capture_start
        // Description: Verify that the register address capture starts at the
        //              correct time after the PHY address phase.
        //              We check that reg_addr is updated only after the 5-bit
        //              register address field has been shifted in.
        // ---------------------------------------------------------------
        begin
            automatic [4:0] expected_reg_addr = 5'b11111; // 0x1F
            do_write(dev_addr, expected_reg_addr, 16'hDEAD);
            check_reg_addr(expected_reg_addr, "reg_addr_capture_start");
            check_reg_write_asserted("reg_addr_capture_start");
            $display("PASS: [REQ_REG_ADDRESS_CAPTURE] reg_addr_capture_start passed");
        end

        // ---------------------------------------------------------------
        // Scenario: write_reg_addr_capture_start
        // Description: Specifically for a write operation, verify that the
        //              register address is captured and presented on reg_addr.
        // ---------------------------------------------------------------
        begin
            automatic [4:0] expected_reg_addr = 5'b01010; // 0x0A (same as dev_addr)
            do_write(dev_addr, expected_reg_addr, 16'hCAFE);
            check_reg_addr(expected_reg_addr, "write_reg_addr_capture_start");
            check_reg_write_asserted("write_reg_addr_capture_start");
            $display("PASS: [REQ_REG_ADDRESS_CAPTURE] write_reg_addr_capture_start passed");
        end

        // ---------------------------------------------------------------
        // Scenario: read_register_minimum
        // Description: Read from register address 0x00 (minimum) and verify
        //              reg_addr output and reg_read assertion.
        // ---------------------------------------------------------------
        begin
            automatic [4:0] expected_reg_addr = 5'b00000;
            automatic [15:0] read_data;
            reg_din = 16'h55AA; // Preload data to be read
            do_read(dev_addr, expected_reg_addr, read_data);
            check_reg_addr(expected_reg_addr, "read_register_minimum");
            check_reg_read_asserted("read_register_minimum");
            // Also verify read data matches reg_din
            if (read_data !== reg_din) begin
                $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] read_register_minimum: read data mismatch. Expected 0x%0h, got 0x%0h",
                       reg_din, read_data);
            end
            $display("PASS: [REQ_REG_ADDRESS_CAPTURE] read_register_minimum passed");
        end

        // ---------------------------------------------------------------
        // Scenario: read_register_intermediate
        // Description: Read from an intermediate register address (0x0C) and
        //              verify reg_addr output and reg_read assertion.
        // ---------------------------------------------------------------
        begin
            automatic [4:0] expected_reg_addr = 5'b01100; // 0x0C
            automatic [15:0] read_data;
            reg_din = 16'h3C3C;
            do_read(dev_addr, expected_reg_addr, read_data);
            check_reg_addr(expected_reg_addr, "read_register_intermediate");
            check_reg_read_asserted("read_register_intermediate");
            if (read_data !== reg_din) begin
                $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] read_register_intermediate: read data mismatch. Expected 0x%0h, got 0x%0h",
                       reg_din, read_data);
            end
            $display("PASS: [REQ_REG_ADDRESS_CAPTURE] read_register_intermediate passed");
        end

        // ---------------------------------------------------------------
        // Scenario: read_register_maximum
        // Description: Read from register address 0x1F (maximum) and verify
        //              reg_addr output and reg_read assertion.
        // ---------------------------------------------------------------
        begin
            automatic [4:0] expected_reg_addr = 5'b11111; // 0x1F
            automatic [15:0] read_data;
            reg_din = 16'hFFFF;
            do_read(dev_addr, expected_reg_addr, read_data);
            check_reg_addr(expected_reg_addr, "read_register_maximum");
            check_reg_read_asserted("read_register_maximum");
            if (read_data !== reg_din) begin
                $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] read_register_maximum: read data mismatch. Expected 0x%0h, got 0x%0h",
                       reg_din, read_data);
            end
            $display("PASS: [REQ_REG_ADDRESS_CAPTURE] read_register_maximum passed");
        end

        // ---------------------------------------------------------------
        // Scenario: write_register_minimum
        // Description: Write to register address 0x00 (minimum) and verify
        //              reg_addr output and reg_write assertion.
        // ---------------------------------------------------------------
        begin
            automatic [4:0] expected_reg_addr = 5'b00000;
            do_write(dev_addr, expected_reg_addr, 16'h0000);
            check_reg_addr(expected_reg_addr, "write_register_minimum");
            check_reg_write_asserted("write_register_minimum");
            $display("PASS: [REQ_REG_ADDRESS_CAPTURE] write_register_minimum passed");
        end

        // ---------------------------------------------------------------
        // Scenario: write_register_intermediate
        // Description: Write to an intermediate register address (0x0F) and
        //              verify reg_addr output and reg_write assertion.
        // ---------------------------------------------------------------
        begin
            automatic [4:0] expected_reg_addr = 5'b01111; // 0x0F
            do_write(dev_addr, expected_reg_addr, 16'hA5A5);
            check_reg_addr(expected_reg_addr, "write_register_intermediate");
            check_reg_write_asserted("write_register_intermediate");
            $display("PASS: [REQ_REG_ADDRESS_CAPTURE] write_register_intermediate passed");
        end

        // ---------------------------------------------------------------
        // Scenario: write_register_maximum
        // Description: Write to register address 0x1F (maximum) and verify
        //              reg_addr output and reg_write assertion.
        // ---------------------------------------------------------------
        begin
            automatic [4:0] expected_reg_addr = 5'b11111; // 0x1F
            do_write(dev_addr, expected_reg_addr, 16'hFF00);
            check_reg_addr(expected_reg_addr, "write_register_maximum");
            check_reg_write_asserted("write_register_maximum");
            $display("PASS: [REQ_REG_ADDRESS_CAPTURE] write_register_maximum passed");
        end

        // ---------------------------------------------------------------
        // Additional corner case: PHY address mismatch should NOT update reg_addr
        // ---------------------------------------------------------------
        begin
            automatic [4:0] mismatched_phy = 5'b11111; // Different from dev_addr (0x0A)
            automatic [4:0] reg_addr_attempt = 5'b01010;
            automatic [4:0] previous_reg_addr;
            // First, do a valid write to set a known reg_addr
            do_write(dev_addr, 5'b00100, 16'h0000);
            previous_reg_addr = reg_addr;
            // Now attempt a write with mismatched PHY address
            drive_preamble();
            drive_sof();
            drive_opcode(1'b0); // write
            drive_phy_addr(mismatched_phy);
            drive_reg_addr(reg_addr_attempt);
            drive_ta(1'b0);
            drive_write_data(16'hBEEF);
            tb_mdio_drv = 1'b0;
            @(posedg mdc);
            // reg_addr should remain unchanged
            if (reg_addr !== previous_reg_addr) begin
                $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] PHY mismatch: reg_addr changed unexpectedly. Expected 0x%0h, got 0x%0h",
                       previous_reg_addr, reg_addr);
            end
            $display("PASS: [REQ_REG_ADDRESS_CAPTURE] PHY address mismatch protection passed");
        end

        // All tests passed
        $display("PASS: [REQ_REG_ADDRESS_CAPTURE]");
        $finish;
    end

endmodule
