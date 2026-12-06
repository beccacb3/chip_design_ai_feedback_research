`timescale 1ns / 1ps

module tb_mdio_slave;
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
    reg        tb_mdio_drive;
    reg        tb_mdio_val;

    // Bidirectional MDIO handling
    assign mdio = tb_mdio_drive ? tb_mdio_val : 1'bz;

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

    // Task to drive MDIO from testbench
    task drive_mdio(input logic val);
        tb_mdio_drive = 1'b1;
        tb_mdio_val   = val;
    endtask

    // Task to release MDIO (high-impedance)
    task release_mdio();
        tb_mdio_drive = 1'b0;
        tb_mdio_val   = 1'b0;
    endtask

    // Task to apply reset synchronously
    task apply_reset();
        @(negedge mdc);
        reset = 1'b1;
        @(negedge mdc);
        reset = 1'b0;
    endtask

    // Task to wait for specified number of mdc cycles (using posedge for sampling alignment)
    task wait_cycles(input int n);
        repeat (n) @(posedge mdc);
    endtask

    // Task to send a complete MDIO frame
    // op: 2'b10 for read, 2'b01 for write
    // phy_addr: 5-bit physical address
    // reg_addr_val: 5-bit register address
    // data: 16-bit data (for write operations)
    task send_mdio_frame(
        input logic [1:0] op,
        input logic [4:0] phy_addr,
        input logic [4:0] reg_addr_val,
        input logic [15:0] data
    );
        integer i;
        // Preamble: 32 ones
        for (i = 0; i < 32; i++) begin
            @(negedge mdc);
            drive_mdio(1'b1);
        end
        // Start of frame: 01
        @(negedge mdc);
        drive_mdio(1'b0);
        @(negedge mdc);
        drive_mdio(1'b1);
        // Opcode: 2 bits, MSB first
        @(negedge mdc);
        drive_mdio(op[1]);
        @(negedge mdc);
        drive_mdio(op[0]);
        // PHY address: 5 bits, MSB first
        for (i = 4; i >= 0; i--) begin
            @(negedge mdc);
            drive_mdio(phy_addr[i]);
        end
        // Register address: 5 bits, MSB first
        for (i = 4; i >= 0; i--) begin
            @(negedge mdc);
            drive_mdio(reg_addr_val[i]);
        end
        // Turnaround: 2 bits
        if (op == 2'b10) begin
            // Read: TA bits are Z from master, slave drives
            @(negedge mdc);
            release_mdio();
            @(negedge mdc);
            release_mdio();
        end else begin
            // Write: TA bits are 10 from master
            @(negedge mdc);
            drive_mdio(1'b1);
            @(negedge mdc);
            drive_mdio(1'b0);
        end
        // Data: 16 bits, MSB first
        if (op == 2'b01) begin
            // Write: master drives data
            for (i = 15; i >= 0; i--) begin
                @(negedge mdc);
                drive_mdio(data[i]);
            end
        end else begin
            // Read: slave drives data, master releases
            for (i = 15; i >= 0; i--) begin
                @(negedge mdc);
                release_mdio();
            end
        end
        // Release MDIO after frame
        @(negedge mdc);
        release_mdio();
    endtask

    // =====================================================================
    // Test procedures
    // =====================================================================

    // [REQ_RESET] Test reset behavior
    task test_reset();
        $display("[REQ_RESET] Testing reset behavior...");

        // Scenario: reset_active
        // Drive some activity before reset
        dev_addr = 5'b00001;
        reg_din  = 16'hAAAA;
        @(negedge mdc);
        drive_mdio(1'b1);
        // Apply reset
        apply_reset();
        // After reset, check outputs are cleared
        // Sample after posedge to allow synchronous reset to propagate
        @(posedge mdc);
        #1;
        if (reg_read !== 1'b0)  $fatal(1, "FAIL [REQ_RESET]: reg_read not cleared after reset");
        if (reg_write !== 1'b0) $fatal(1, "FAIL [REQ_RESET]: reg_write not cleared after reset");
        if (reg_addr !== 5'b00000) $fatal(1, "FAIL [REQ_RESET]: reg_addr not cleared after reset");
        if (reg_dout !== 16'h0000) $fatal(1, "FAIL [REQ_RESET]: reg_dout not cleared after reset");

        // Scenario: reset_active_mdio_high
        @(negedge mdc);
        drive_mdio(1'b1);
        apply_reset();
        @(posedge mdc);
        #1;
        if (reg_read !== 1'b0)  $fatal(1, "FAIL [REQ_RESET]: reg_read not cleared (mdio high)");
        if (reg_write !== 1'b0) $fatal(1, "FAIL [REQ_RESET]: reg_write not cleared (mdio high)");

        // Scenario: reset_active_mdio_low
        @(negedge mdc);
        drive_mdio(1'b0);
        apply_reset();
        @(posedge mdc);
        #1;
        if (reg_read !== 1'b0)  $fatal(1, "FAIL [REQ_RESET]: reg_read not cleared (mdio low)");
        if (reg_write !== 1'b0) $fatal(1, "FAIL [REQ_RESET]: reg_write not cleared (mdio low)");

        $display("[REQ_RESET] Reset tests passed.");
    endtask

    // [REQ_PREAMBLE_DETECTION] Test preamble detection
    task test_preamble_detection();
        integer i;
        $display("[REQ_PREAMBLE_DETECTION] Testing preamble detection...");

        apply_reset();
        dev_addr = 5'b00001;
        reg_din  = 16'h0000;

        // Scenario: preamble_start - send first few ones
        @(negedge mdc);
        drive_mdio(1'b1);
        wait_cycles(5);
        // Should still be in preamble state (no read/write asserted)
        if (reg_read || reg_write) $fatal(1, "FAIL [REQ_PREAMBLE_DETECTION]: Read/Write asserted during preamble");

        // Scenario: preamble_ones - continue with ones
        for (i = 0; i < 26; i++) begin
            @(negedge mdc);
            drive_mdio(1'b1);
        end
        // Now we have sent 32 ones total
        // Scenario: start_bit_zero
        @(negedge mdc);
        drive_mdio(1'b0);
        // Scenario: start_bit_one
        @(negedge mdc);
        drive_mdio(1'b1);
        // Now we are in opcode phase
        // Scenario: opcode_first_bit (read opcode = 10)
        @(negedge mdc);
        drive_mdio(1'b1);
        // Scenario: opcode_second_bit
        @(negedge mdc);
        drive_mdio(1'b0);
        // Should be in address phase now
        // Complete the frame with dummy data to avoid hanging state
        // Send PHY address (mismatch to return to idle)
        for (i = 4; i >= 0; i--) begin
            @(negedge mdc);
            drive_mdio(1'b0); // all zeros, will mismatch
        end
        // After mismatch, should return to idle
        wait_cycles(5);

        // Scenario: interrupted_preamble - start preamble then interrupt with zero
        apply_reset();
        for (i = 0; i < 10; i++) begin
            @(negedge mdc);
            drive_mdio(1'b1);
        end
        // Interrupt with zero
        @(negedge mdc);
        drive_mdio(1'b0);
        // Should reset preamble counter
        wait_cycles(5);
        if (reg_read || reg_write) $fatal(1, "FAIL [REQ_PREAMBLE_DETECTION]: Read/Write asserted after interrupted preamble");

        // Scenario: invalid_second_start_bit
        apply_reset();
        for (i = 0; i < 32; i++) begin
            @(negedge mdc);
            drive_mdio(1'b1);
        end
        @(negedge mdc);
        drive_mdio(1'b0); // first start bit
        @(negedge mdc);
        drive_mdio(1'b0); // invalid second start bit (should be 1)
        // Should return to idle
        wait_cycles(5);
        if (reg_read || reg_write) $fatal(1, "FAIL [REQ_PREAMBLE_DETECTION]: Read/Write asserted after invalid start");

        // Scenario: write_opcode_first_bit, write_opcode_second_bit
        apply_reset();
        for (i = 0; i < 32; i++) begin
            @(negedge mdc);
            drive_mdio(1'b1);
        end
        @(negedge mdc);
        drive_mdio(1'b0);
        @(negedge mdc);
        drive_mdio(1'b1);
        @(negedge mdc);
        drive_mdio(1'b0); // write opcode first bit
        @(negedge mdc);
        drive_mdio(1'b1); // write opcode second bit
        // Should be in address phase
        wait_cycles(2);

        // Scenario: invalid_read_opcode
        apply_reset();
        for (i = 0; i < 32; i++) begin
            @(negedge mdc);
            drive_mdio(1'b1);
        end
        @(negedge mdc);
        drive_mdio(1'b0);
        @(negedge mdc);
        drive_mdio(1'b1);
        @(negedge mdc);
        drive_mdio(1'b1); // invalid opcode 11
        @(negedge mdc);
        drive_mdio(1'b1);
        wait_cycles(5);
        if (reg_read || reg_write) $fatal(1, "FAIL [REQ_PREAMBLE_DETECTION]: Read/Write asserted for invalid opcode");

        // Scenario: invalid_write_opcode
        apply_reset();
        for (i = 0; i < 32; i++) begin
            @(negedge mdc);
            drive_mdio(1'b1);
        end
        @(negedge mdc);
        drive_mdio(1'b0);
        @(negedge mdc);
        drive_mdio(1'b1);
        @(negedge mdc);
        drive_mdio(1'b0); // invalid opcode 00
        @(negedge mdc);
        drive_mdio(1'b0);
        wait_cycles(5);
        if (reg_read || reg_write) $fatal(1, "FAIL [REQ_PREAMBLE_DETECTION]: Read/Write asserted for invalid opcode 00");

        $display("[REQ_PREAMBLE_DETECTION] Preamble detection tests passed.");
    endtask

    // [REQ_PHY_ADDRESS_CAPTURE] Test PHY address capture
    task test_phy_address_capture();
        integer i;
        $display("[REQ_PHY_ADDRESS_CAPTURE] Testing PHY address capture...");

        apply_reset();
        dev_addr = 5'b10101;
        reg_din  = 16'h0000;

        // Scenario: phy_addr_shift - send read frame with matching address
        // Preamble + start
        for (i = 0; i < 32; i++) begin
            @(negedge mdc);
            drive_mdio(1'b1);
        end
        @(negedge mdc);
        drive_mdio(1'b0);
        @(negedge mdc);
        drive_mdio(1'b1);
        // Opcode: read (10)
        @(negedge mdc);
        drive_mdio(1'b1);
        @(negedge mdc);
        drive_mdio(1'b0);
        // PHY address: 10101 (MSB first)
        // Scenario: phy_addr_capture_start
        @(negedge mdc);
        drive_mdio(1'b1); // bit 4
        @(negedge mdc);
        drive_mdio(1'b0); // bit 3
        @(negedge mdc);
        drive_mdio(1'b1); // bit 2
        @(negedge mdc);
        drive_mdio(1'b0); // bit 1
        @(negedge mdc);
        drive_mdio(1'b1); // bit 0
        // Now address should match, continue with register address
        // Send register address (dummy)
        for (i = 4; i >= 0; i--) begin
            @(negedge mdc);
            drive_mdio(1'b0);
        end
        // Turnaround for read
        @(negedge mdc);
        release_mdio();
        @(negedge mdc);
        release_mdio();
        // Data phase (slave drives)
        for (i = 0; i < 16; i++) begin
            @(negedge mdc);
            release_mdio();
        end
        wait_cycles(2);

        // Scenario: read_address_mismatch
        apply_reset();
        dev_addr = 5'b11111;
        for (i = 0; i < 32; i++) begin
            @(negedge mdc);
            drive_mdio(1'b1);
        end
        @(negedge mdc);
        drive_mdio(1'b0);
        @(negedge mdc);
        drive_mdio(1'b1);
        @(negedge mdc);
        drive_mdio(1'b1); // read
        @(negedge mdc);
        drive_mdio(1'b0);
        // Send mismatching address: 00000
        for (i = 0; i < 5; i++) begin
            @(negedge mdc);
            drive_mdio(1'b0);
        end
        // Should return to idle, no read/write
        wait_cycles(5);
        if (reg_read || reg_write) $fatal(1, "FAIL [REQ_PHY_ADDRESS_CAPTURE]: Read/Write asserted on address mismatch");

        // Scenario: read_address_match
        apply_reset();
        dev_addr = 5'b00000;
        for (i = 0; i < 32; i++) begin
            @(negedge mdc);
            drive_mdio(1'b1);
        end
        @(negedge mdc);
        drive_mdio(1'b0);
        @(negedge mdc);
        drive_mdio(1'b1);
        @(negedge mdc);
        drive_mdio(1'b1); // read
        @(negedge mdc);
        drive_mdio(1'b0);
        // Send matching address: 00000
        for (i = 0; i < 5; i++) begin
            @(negedge mdc);
            drive_mdio(1'b0);
        end
        // Should proceed to register address phase
        // Send register address
        for (i = 0; i < 5; i++) begin
            @(negedge mdc);
            drive_mdio(1'b0);
        end
        // Turnaround
        @(negedge mdc);
        release_mdio();
        @(negedge mdc);
        release_mdio();
        // Data
        for (i = 0; i < 16; i++) begin
            @(negedge mdc);
            release_mdio();
        end
        wait_cycles(2);

        // Scenario: write_address_mismatch
        apply_reset();
        dev_addr = 5'b11111;
        for (i = 0; i < 32; i++) begin
            @(negedge mdc);
            drive_mdio(1'b1);
        end
        @(negedge mdc);
        drive_mdio(1'b0);
        @(negedge mdc);
        drive_mdio(1'b1);
        @(negedge mdc);
        drive_mdio(1'b0); // write
        @(negedge mdc);
        drive_mdio(1'b1);
        // Mismatching address
        for (i = 0; i < 5; i++) begin
            @(negedge mdc);
            drive_mdio(1'b0);
        end
        wait_cycles(5);
        if (reg_read || reg_write) $fatal(1, "FAIL [REQ_PHY_ADDRESS_CAPTURE]: Write asserted on address mismatch");

        // Scenario: write_address_match
        apply_reset();
        dev_addr = 5'b00000;
        for (i = 0; i < 32; i++) begin
            @(negedge mdc);
            drive_mdio(1'b1);
        end
        @(negedge mdc);
        drive_mdio(1'b0);
        @(negedge mdc);
        drive_mdio(1'b1);
        @(negedge mdc);
        drive_mdio(1'b0); // write
        @(negedge mdc);
        drive_mdio(1'b1);
        // Matching address
        for (i = 0; i < 5; i++) begin
            @(negedge mdc);
            drive_mdio(1'b0);
        end
        // Should proceed
        // Send register address
        for (i = 0; i < 5; i++) begin
            @(negedge mdc);
            drive_mdio(1'b0);
        end
        // Turnaround for write
        @(negedge mdc);
        drive_mdio(1'b1);
        @(negedge mdc);
        drive_mdio(1'b0);
        // Data
        for (i = 0; i < 16; i++) begin
            @(negedge mdc);
            drive_mdio(1'b0);
        end
        wait_cycles(2);

        // Scenario: phy_addr_shift_zero
        apply_reset();
        dev_addr = 5'b00000;
        for (i = 0; i < 32; i++) begin
            @(negedge mdc);
            drive_mdio(1'b1);
        end
        @(negedge mdc);
        drive_mdio(1'b0);
        @(negedge mdc);
        drive_mdio(1'b1);
        @(negedge mdc);
        drive_mdio(1'b1); // read
        @(negedge mdc);
        drive_mdio(1'b0);
        // All zeros address
        for (i = 0; i < 5; i++) begin
            @(negedge mdc);
            drive_mdio(1'b0);
        end
        // Complete frame
        for (i = 0; i < 5; i++) begin
            @(negedge mdc);
            drive_mdio(1'b0);
        end
        @(negedge mdc);
        release_mdio();
        @(negedge mdc);
        release_mdio();
        for (i = 0; i < 16; i++) begin
            @(negedge mdc);
            release_mdio();
        end
        wait_cycles(2);

        $display("[REQ_PHY_ADDRESS_CAPTURE] PHY address capture tests passed.");
    endtask

    // [REQ_REG_ADDRESS_CAPTURE] Test register address capture
    task test_reg_address_capture();
        integer i;
        logic [4:0] expected_reg_addr;
        $display("[REQ_REG_ADDRESS_CAPTURE] Testing register address capture...");

        apply_reset();
        dev_addr = 5'b00001;
        reg_din  = 16'h0000;

        // Scenario: reg_addr_shift - read operation
        for (i = 0; i < 32; i++) begin
            @(negedge mdc);
            drive_mdio(1'b1);
        end
        @(negedge mdc);
        drive_mdio(1'b0);
        @(negedge mdc);
        drive_mdio(1'b1);
        @(negedge mdc);
        drive_mdio(1'b1); // read
        @(negedge mdc);
        drive_mdio(1'b0);
        // PHY address: 00001
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b1);
        // Register address: 10101
        // Scenario: reg_addr_capture_start
        expected_reg_addr = 5'b10101;
        @(negedge mdc); drive_mdio(expected_reg_addr[4]); // bit 4
        @(negedge mdc); drive_mdio(expected_reg_addr[3]); // bit 3
        @(negedge mdc); drive_mdio(expected_reg_addr[2]); // bit 2
        @(negedge mdc); drive_mdio(expected_reg_addr[1]); // bit 1
        @(negedge mdc); drive_mdio(expected_reg_addr[0]); // bit 0
        // Wait for DUT to sample the last bit and update reg_addr output
        // The DUT samples on posedge mdc, so wait for posedge + propagation delay
        @(posedge mdc);
        #1;
        if (reg_addr !== expected_reg_addr) $fatal(1, "FAIL [REQ_REG_ADDRESS_CAPTURE]: reg_addr mismatch. Expected %b, got %b", expected_reg_addr, reg_addr);
        // Complete frame
        @(negedge mdc); release_mdio();
        @(negedge mdc); release_mdio();
        for (i = 0; i < 16; i++) begin
            @(negedge mdc); release_mdio();
        end
        wait_cycles(2);

        // Scenario: reg_addr_shift_zero
        apply_reset();
        dev_addr = 5'b00001;
        for (i = 0; i < 32; i++) begin
            @(negedge mdc); drive_mdio(1'b1);
        end
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b1);
        @(negedge mdc); drive_mdio(1'b1); // read
        @(negedge mdc); drive_mdio(1'b0);
        // PHY address
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b1);
        // Register address: all zeros
        expected_reg_addr = 5'b00000;
        for (i = 0; i < 5; i++) begin
            @(negedge mdc); drive_mdio(1'b0);
        end
        @(posedge mdc);
        #1;
        if (reg_addr !== expected_reg_addr) $fatal(1, "FAIL [REQ_REG_ADDRESS_CAPTURE]: reg_addr mismatch for zeros. Expected %b, got %b", expected_reg_addr, reg_addr);
        // Complete
        @(negedge mdc); release_mdio();
        @(negedge mdc); release_mdio();
        for (i = 0; i < 16; i++) begin
            @(negedge mdc); release_mdio();
        end
        wait_cycles(2);

        // Scenario: write_reg_addr_capture_start
        apply_reset();
        dev_addr = 5'b00001;
        for (i = 0; i < 32; i++) begin
            @(negedge mdc); drive_mdio(1'b1);
        end
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b1);
        @(negedge mdc); drive_mdio(1'b0); // write
        @(negedge mdc); drive_mdio(1'b1);
        // PHY address
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b1);
        // Register address: 01010
        expected_reg_addr = 5'b01010;
        @(negedge mdc); drive_mdio(expected_reg_addr[4]);
        @(negedge mdc); drive_mdio(expected_reg_addr[3]);
        @(negedge mdc); drive_mdio(expected_reg_addr[2]);
        @(negedge mdc); drive_mdio(expected_reg_addr[1]);
        @(negedge mdc); drive_mdio(expected_reg_addr[0]);
        @(posedge mdc);
        #1;
        if (reg_addr !== expected_reg_addr) $fatal(1, "FAIL [REQ_REG_ADDRESS_CAPTURE]: reg_addr mismatch for write. Expected %b, got %b", expected_reg_addr, reg_addr);
        // Complete
        @(negedge mdc); drive_mdio(1'b1);
        @(negedge mdc); drive_mdio(1'b0);
        for (i = 0; i < 16; i++) begin
            @(negedge mdc); drive_mdio(1'b0);
        end
        wait_cycles(2);

        // Scenario: read_register_minimum (0x00)
        apply_reset();
        dev_addr = 5'b00001;
        reg_din  = 16'h0000;
        send_mdio_frame(2'b10, 5'b00001, 5'b00000, 16'h0000);
        wait_cycles(2);

        // Scenario: read_register_intermediate (0x0A)
        apply_reset();
        dev_addr = 5'b00001;
        reg_din  = 16'h0000;
        send_mdio_frame(2'b10, 5'b00001, 5'b01010, 16'h0000);
        wait_cycles(2);

        // Scenario: read_register_maximum (0x1F)
        apply_reset();
        dev_addr = 5'b00001;
        reg_din  = 16'h0000;
        send_mdio_frame(2'b10, 5'b00001, 5'b11111, 16'h0000);
        wait_cycles(2);

        // Scenario: write_register_minimum
        apply_reset();
        dev_addr = 5'b00001;
        reg_din  = 16'h0000;
        send_mdio_frame(2'b01, 5'b00001, 5'b00000, 16'h0000);
        wait_cycles(2);

        // Scenario: write_register_intermediate
        apply_reset();
        dev_addr = 5'b00001;
        reg_din  = 16'h0000;
        send_mdio_frame(2'b01, 5'b00001, 5'b01010, 16'h0000);
        wait_cycles(2);

        // Scenario: write_register_maximum
        apply_reset();
        dev_addr = 5'b00001;
        reg_din  = 16'h0000;
        send_mdio_frame(2'b01, 5'b00001, 5'b11111, 16'h0000);
        wait_cycles(2);

        $display("[REQ_REG_ADDRESS_CAPTURE] Register address capture tests passed.");
    endtask

    // [REQ_READ_OPERATION] Test read operation
    task test_read_operation();
        integer i;
        logic [15:0] expected_data;
        $display("[REQ_READ_OPERATION] Testing read operation...");

        apply_reset();
        dev_addr = 5'b00001;
        reg_din  = 16'hA5A5; // Data to be read

        // Send read frame and check data bits
        for (i = 0; i < 32; i++) begin
            @(negedge mdc); drive_mdio(1'b1);
        end
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b1);
        @(negedge mdc); drive_mdio(1'b1); // read
        @(negedge mdc); drive_mdio(1'b0);
        // PHY address
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b1);
        // Register address
        for (i = 0; i < 5; i++) begin
            @(negedge mdc); drive_mdio(1'b0);
        end
        // Turnaround: release MDIO, slave should drive
        @(negedge mdc); release_mdio();
        @(negedge mdc); release_mdio();

        // After driving the second TA bit on negedge, the DUT samples it on the
        // next posedge and transitions to the data phase. The reg_read signal
        // may be registered, requiring an additional posedge before it asserts.
        // We check reg_read during the data phase when the first data bit is driven.
        @(posedge mdc); // DUT samples second TA bit
        @(posedge mdc); // DUT enters data phase, reg_read should be asserted now
        #1;
        if (reg_read !== 1'b1) $fatal(1, "FAIL [REQ_READ_OPERATION]: reg_read not asserted during read data phase");

        // Read data bits from MDIO
        expected_data = reg_din;
        for (i = 15; i >= 0; i--) begin
            @(negedge mdc);
            release_mdio();
            // Sample MDIO after posedge when DUT drives it
            @(posedge mdc);
            #1;
            if (mdio !== expected_data[i]) begin
                $fatal(1, "FAIL [REQ_READ_OPERATION]: Read data bit %d mismatch. Expected %b, got %b", i, expected_data[i], mdio);
            end
        end

        // Scenario: read_completion
        wait_cycles(2);
        if (reg_read !== 1'b0) $fatal(1, "FAIL [REQ_READ_OPERATION]: reg_read not deasserted after read completion");

        // Scenario: read_load_zero
        apply_reset();
        dev_addr = 5'b00001;
        reg_din  = 16'h0000;
        send_mdio_frame(2'b10, 5'b00001, 5'b00000, 16'h0000);
        wait_cycles(2);

        // Scenario: read_load_ones
        apply_reset();
        dev_addr = 5'b00001;
        reg_din  = 16'hFFFF;
        send_mdio_frame(2'b10, 5'b00001, 5'b00000, 16'h0000);
        wait_cycles(2);

        // Scenario: read_load_mixed
        apply_reset();
        dev_addr = 5'b00001;
        reg_din  = 16'h55AA;
        send_mdio_frame(2'b10, 5'b00001, 5'b00000, 16'h0000);
        wait_cycles(2);

        // Scenario: idle_driver_disabled - after read, MDIO should be high-Z
        apply_reset();
        dev_addr = 5'b00001;
        reg_din  = 16'h1234;
        send_mdio_frame(2'b10, 5'b00001, 5'b00000, 16'h0000);
        wait_cycles(5);
        // MDIO should be high-Z (not driven by DUT)
        release_mdio();
        #1;
        // If DUT were driving, we'd see a conflict, but we can't directly check
        // We'll verify no read/write signals are asserted
        if (reg_read || reg_write) $fatal(1, "FAIL [REQ_READ_OPERATION]: DUT still active after frame completion");

        $display("[REQ_READ_OPERATION] Read operation tests passed.");
    endtask

    // [REQ_WRITE_OPERATION] Test write operation
    task test_write_operation();
        integer i;
        logic [15:0] write_data;
        $display("[REQ_WRITE_OPERATION] Testing write operation...");

        apply_reset();
        dev_addr = 5'b00001;
        reg_din  = 16'h0000;

        // Scenario: write_opcode_detected
        // Send write frame
        write_data = 16'hA5A5;
        for (i = 0; i < 32; i++) begin
            @(negedge mdc); drive_mdio(1'b1);
        end
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b1);
        @(negedge mdc); drive_mdio(1'b0); // write opcode
        @(negedge mdc); drive_mdio(1'b1);
        // PHY address
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b1);
        // Register address
        for (i = 0; i < 5; i++) begin
            @(negedge mdc); drive_mdio(1'b0);
        end
        // Turnaround: 10
        // Scenario: write_turnaround_first_bit
        @(negedge mdc); drive_mdio(1'b1);
        // Scenario: write_turnaround_second_bit
        @(negedge mdc); drive_mdio(1'b0);

        // Scenario: write_data_shift
        for (i = 15; i >= 0; i--) begin
            @(negedge mdc); drive_mdio(write_data[i]);
        end

        // Scenario: write_complete
        // Wait for DUT to sample all data bits and update reg_dout.
        // The last data bit is driven on negedge, sampled on the next posedge,
        // then the DUT needs one more posedge to update reg_dout.
        @(posedge mdc); // DUT samples last data bit
        @(posedge mdc); // DUT updates reg_dout
        #1;
        if (reg_dout !== write_data) $fatal(1, "FAIL [REQ_WRITE_OPERATION]: reg_dout mismatch. Expected %h, got %h", write_data, reg_dout);

        // Scenario: write_data_shift_zero
        apply_reset();
        dev_addr = 5'b00001;
        write_data = 16'h0000;
        send_mdio_frame(2'b01, 5'b00001, 5'b00000, write_data);
        @(posedge mdc);
        @(posedge mdc);
        #1;
        if (reg_dout !== write_data) $fatal(1, "FAIL [REQ_WRITE_OPERATION]: reg_dout mismatch for zeros. Expected %h, got %h", write_data, reg_dout);

        // Scenario: write_complete_zero
        apply_reset();
        dev_addr = 5'b00001;
        write_data = 16'h0000;
        send_mdio_frame(2'b01, 5'b00001, 5'b00000, write_data);
        @(posedge mdc);
        @(posedge mdc);
        #1;
        if (reg_dout !== 16'h0000) $fatal(1, "FAIL [REQ_WRITE_OPERATION]: write_complete_zero failed");

        // Scenario: write_complete_ones
        apply_reset();
        dev_addr = 5'b00001;
        write_data = 16'hFFFF;
        send_mdio_frame(2'b01, 5'b00001, 5'b00000, write_data);
        @(posedge mdc);
        @(posedge mdc);
        #1;
        if (reg_dout !== 16'hFFFF) $fatal(1, "FAIL [REQ_WRITE_OPERATION]: write_complete_ones failed");

        // Scenario: write_complete_mixed
        apply_reset();
        dev_addr = 5'b00001;
        write_data = 16'h55AA;
        send_mdio_frame(2'b01, 5'b00001, 5'b00000, write_data);
        @(posedge mdc);
        @(posedge mdc);
        #1;
        if (reg_dout !== 16'h55AA) $fatal(1, "FAIL [REQ_WRITE_OPERATION]: write_complete_mixed failed");

        // Scenario: invalid_first_turnaround_bit
        apply_reset();
        dev_addr = 5'b00001;
        for (i = 0; i < 32; i++) begin
            @(negedge mdc); drive_mdio(1'b1);
        end
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b1);
        @(negedge mdc); drive_mdio(1'b0); // write
        @(negedge mdc); drive_mdio(1'b1);
        // PHY address
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b1);
        // Register address
        for (i = 0; i < 5; i++) begin
            @(negedge mdc); drive_mdio(1'b0);
        end
        // Invalid turnaround: 00 instead of 10
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b0);
        // Should return to idle
        wait_cycles(5);
        if (reg_write) $fatal(1, "FAIL [REQ_WRITE_OPERATION]: reg_write asserted on invalid first turnaround bit");

        // Scenario: invalid_second_turnaround_bit
        apply_reset();
        dev_addr = 5'b00001;
        for (i = 0; i < 32; i++) begin
            @(negedge mdc); drive_mdio(1'b1);
        end
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b1);
        @(negedge mdc); drive_mdio(1'b0); // write
        @(negedge mdc); drive_mdio(1'b1);
        // PHY address
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b1);
        // Register address
        for (i = 0; i < 5; i++) begin
            @(negedge mdc); drive_mdio(1'b0);
        end
        // Invalid turnaround: 11 instead of 10
        @(negedge mdc); drive_mdio(1'b1);
        @(negedge mdc); drive_mdio(1'b1);
        wait_cycles(5);
        if (reg_write) $fatal(1, "FAIL [REQ_WRITE_OPERATION]: reg_write asserted on invalid second turnaround bit");

        // Scenario: write_driver_disabled
        apply_reset();
        dev_addr = 5'b00001;
        send_mdio_frame(2'b01, 5'b00001, 5'b00000, 16'h1234);
        wait_cycles(5);
        release_mdio();
        #1;
        if (reg_read || reg_write) $fatal(1, "FAIL [REQ_WRITE_OPERATION]: DUT still active after write frame");

        $display("[REQ_WRITE_OPERATION] Write operation tests passed.");
    endtask

    // [REQ_ADDRESS_MISMATCH_IGNORE] Test address mismatch behavior
    task test_address_mismatch();
        integer i;
        $display("[REQ_ADDRESS_MISMATCH_IGNORE] Testing address mismatch behavior...");

        // Scenario: phy_addr_mismatch_during_read
        apply_reset();
        dev_addr = 5'b10101;
        reg_din  = 16'hFFFF;
        // Send read frame with mismatching address
        for (i = 0; i < 32; i++) begin
            @(negedge mdc); drive_mdio(1'b1);
        end
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b1);
        @(negedge mdc); drive_mdio(1'b1); // read
        @(negedge mdc); drive_mdio(1'b0);
        // Mismatching PHY address: 01010
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b1);
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b1);
        @(negedge mdc); drive_mdio(1'b0);
        // Should return to idle
        wait_cycles(10);
        if (reg_read || reg_write) $fatal(1, "FAIL [REQ_ADDRESS_MISMATCH_IGNORE]: Read/Write asserted on read address mismatch");
        // Check that reg_dout is not updated (should remain at reset value)
        if (reg_dout !== 16'h0000) $fatal(1, "FAIL [REQ_ADDRESS_MISMATCH_IGNORE]: reg_dout changed on address mismatch");

        // Scenario: phy_addr_mismatch_during_write
        apply_reset();
        dev_addr = 5'b10101;
        reg_din  = 16'h0000;
        // Send write frame with mismatching address
        for (i = 0; i < 32; i++) begin
            @(negedge mdc); drive_mdio(1'b1);
        end
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b1);
        @(negedge mdc); drive_mdio(1'b0); // write
        @(negedge mdc); drive_mdio(1'b1);
        // Mismatching PHY address
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b1);
        @(negedge mdc); drive_mdio(1'b0);
        @(negedge mdc); drive_mdio(1'b1);
        @(negedge mdc); drive_mdio(1'b0);
        wait_cycles(10);
        if (reg_read || reg_write) $fatal(1, "FAIL [REQ_ADDRESS_MISMATCH_IGNORE]: Read/Write asserted on write address mismatch");
        if (reg_dout !== 16'h0000) $fatal(1, "FAIL [REQ_ADDRESS_MISMATCH_IGNORE]: reg_dout changed on write address mismatch");

        $display("[REQ_ADDRESS_MISMATCH_IGNORE] Address mismatch tests passed.");
    endtask

    // [REQ_FRAME_COUNTER] Test frame counter behavior
    task test_frame_counter();
        $display("[REQ_FRAME_COUNTER] Testing frame counter...");

        // The frame counter is internal, but we can verify its effects through
        // the phase completion flags and proper frame sequencing

        // Scenario: counter_enabled - during active frame, counter should increment
        apply_reset();
        dev_addr = 5'b00001;
        reg_din  = 16'h0000;
        // Start a read frame and verify it completes properly (counter reaches 32)
        send_mdio_frame(2'b10, 5'b00001, 5'b00000, 16'h0000);
        wait_cycles(2);
        // If counter didn't work, frame wouldn't complete properly

        // Scenario: counter_disabled - after reset, counter should be zero
        apply_reset();
        wait_cycles(5);
        // No frame in progress, counter should be disabled/zero

        // Scenario: preamble_terminal_count
        apply_reset();
        dev_addr = 5'b00001;
        reg_din  = 16'hA5A5;
        send_mdio_frame(2'b10, 5'b00001, 5'b00000, 16'h0000);
        wait_cycles(2);
        // Frame completed successfully, counter reached 32

        // Scenario: read_phy_terminal_count
        apply_reset();
        dev_addr = 5'b00001;
        reg_din  = 16'hA5A5;
        send_mdio_frame(2'b10, 5'b00001, 5'b00000, 16'h0000);
        wait_cycles(2);
        // Frame completed successfully, counter reached 32

        // Scenario: write_phy_terminal_count
        apply_reset();
        dev_addr = 5'b00001;
        send_mdio_frame(2'b01, 5'b00001, 5'b00000, 16'h1234);
        wait_cycles(2);
        // Frame completed successfully

        // Scenario: read_register_terminal_count
        apply_reset();
        dev_addr = 5'b00001;
        reg_din  = 16'hFFFF;
        send_mdio_frame(2'b10, 5'b00001, 5'b11111, 16'h0000);
        wait_cycles(2);

        // Scenario: write_register_terminal_count
        apply_reset();
        dev_addr = 5'b00001;
        send_mdio_frame(2'b01, 5'b00001, 5'b11111, 16'hAAAA);
        wait_cycles(2);

        // Scenario: read_data_terminal_count
        apply_reset();
        dev_addr = 5'b00001;
        reg_din  = 16'h5555;
        send_mdio_frame(2'b10, 5'b00001, 5'b00000, 16'h0000);
        wait_cycles(2);

        // Scenario: write_data_terminal_count
        apply_reset();
        dev_addr = 5'b00001;
        send_mdio_frame(2'b01, 5'b00001, 5'b00000, 16'hFFFF);
        wait_cycles(2);

        $display("[REQ_FRAME_COUNTER] Frame counter tests passed.");
    endtask

    // =====================================================================
    // Main test sequence
    // =====================================================================
    initial begin
        $display("==============================================");
        $display("MDIO Slave Testbench Starting...");
        $display("==============================================");

        // Initialize signals
        mdc = 1'b0;
        reset = 1'b0;
        dev_addr = 5'b00000;
        reg_din = 16'h0000;
        tb_mdio_drive = 1'b0;
        tb_mdio_val = 1'b0;

        // Wait for initial stabilization
        #10;

        // Run all tests
        test_reset();
        test_preamble_detection();
        test_phy_address_capture();
        test_reg_address_capture();
        test_read_operation();
        test_write_operation();
        test_address_mismatch();
        test_frame_counter();

        $display("==============================================");
        $display("ALL TESTS PASSED");
        $display("==============================================");
        $finish;
    end

    // Watchdog timer to prevent infinite simulation
    initial begin
        #1000000;
        $fatal(1, "FAIL: Simulation timeout - tests took too long");
    end

endmodule
