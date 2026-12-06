`timescale 1ns / 1ps

module tb_REQ_PHY_ADDRESS_CAPTURE;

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

    // Testbench control signals for mdio bidirectional
    reg        tb_mdio_drive;
    reg        tb_mdio_val;
    wire       mdio_in;
    assign mdio = tb_mdio_drive ? tb_mdio_val : 1'bz;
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

    // Internal DUT signals accessed via hierarchical paths for verification
    wire [4:0]  phy_add     = dut.phy_add;
    wire        phy_add_ok  = dut.phy_add_ok;
    wire [4:0]  cnt_32      = dut.cnt_32;
    wire [16:0] mdio_run    = dut.mdio_run;

    // Clock generation: 10ns period (5ns high, 5ns low)
    always #5 mdc = ~mdc;

    // Flags to capture pulse signals
    reg reg_read_asserted;
    reg reg_write_asserted;

    always @(posedge mdc or posedge reset) begin
        if (reset) begin
            reg_read_asserted  <= 1'b0;
            reg_write_asserted <= 1'b0;
        end else begin
            if (reg_read)  reg_read_asserted  <= 1'b1;
            if (reg_write) reg_write_asserted <= 1'b1;
        end
    end

    // Task: drive MDIO bit during low phase of MDC (away from posedge)
    task drive_mdio_bit(input bit val);
        @(negedge mdc);
        tb_mdio_drive = 1'b1;
        tb_mdio_val   = val;
    endtask

    // Task: release MDIO (high-Z)
    task release_mdio();
        @(negedge mdc);
        tb_mdio_drive = 1'b0;
    endtask

    // Task: send a complete MDIO write frame
    // op=0 for write. Drives preamble, start, op, phy_addr, reg_addr, TA=10, data.
    task send_mdio_write_frame(
        input bit [4:0]  phy_addr_val,
        input bit [4:0]  reg_addr_val,
        input bit [15:0] write_data
    );
        integer i;
        // Preamble: 32 ones
        for (i = 0; i < 32; i++) begin
            drive_mdio_bit(1'b1);
        end
        // Start of frame: 01
        drive_mdio_bit(1'b0);
        drive_mdio_bit(1'b1);
        // Operation code: 01 = write
        drive_mdio_bit(1'b0);
        drive_mdio_bit(1'b1);
        // PHY address (5 bits, MSB first)
        for (i = 4; i >= 0; i--) begin
            drive_mdio_bit(phy_addr_val[i]);
        end
        // Register address (5 bits, MSB first)
        for (i = 4; i >= 0; i--) begin
            drive_mdio_bit(reg_addr_val[i]);
        end
        // Turnaround: 10
        drive_mdio_bit(1'b1);
        drive_mdio_bit(1'b0);
        // Data: 16 bits MSB first
        for (i = 15; i >= 0; i--) begin
            drive_mdio_bit(write_data[i]);
        end
        // Release mdio after frame
        release_mdio();
    endtask

    // Task: send a complete MDIO read frame and capture read data
    // op=1 for read. Drives preamble, start, op, phy_addr, reg_addr,
    // then releases mdio for TA (Z0) and samples 16 bits of read data.
    task send_mdio_read_frame(
        input  bit [4:0]  phy_addr_val,
        input  bit [4:0]  reg_addr_val,
        output bit [15:0] read_data
    );
        integer i;
        // Preamble: 32 ones
        for (i = 0; i < 32; i++) begin
            drive_mdio_bit(1'b1);
        end
        // Start of frame: 01
        drive_mdio_bit(1'b0);
        drive_mdio_bit(1'b1);
        // Operation code: 10 = read
        drive_mdio_bit(1'b1);
        drive_mdio_bit(1'b0);
        // PHY address (5 bits, MSB first)
        for (i = 4; i >= 0; i--) begin
            drive_mdio_bit(phy_addr_val[i]);
        end
        // Register address (5 bits, MSB first)
        for (i = 4; i >= 0; i--) begin
            drive_mdio_bit(reg_addr_val[i]);
        end
        // Turnaround: release mdio for 2 bit times (Z, then slave drives 0)
        // First TA bit: master releases (high-Z)
        release_mdio();
        // Second TA bit: master releases, slave should drive 0
        release_mdio();
        // Now sample 16 bits of read data (MSB first)
        // DUT drives mdio on posedge mdc; we sample at negedge mdc (mid-bit)
        read_data = 0;
        for (i = 15; i >= 0; i--) begin
            @(negedge mdc);
            read_data[i] = mdio_in;
        end
        // Release mdio after frame
        release_mdio();
    endtask

    // Task: apply reset
    task apply_reset();
        @(negedge mdc);
        reset = 1'b1;
        @(negedge mdc);
        reset = 1'b0;
    endtask

    // Task: clear pulse flags
    task clear_pulse_flags();
        @(negedge mdc);
        reg_read_asserted  = 1'b0;
        reg_write_asserted = 1'b0;
    endtask

    // ============================================================
    // Test scenarios
    // ============================================================
    initial begin
        // Initialize
        mdc = 1'b0;
        reset = 1'b0;
        dev_addr = 5'b00000;
        reg_din = 16'h0000;
        tb_mdio_drive = 1'b0;
        tb_mdio_val = 1'b0;

        // Apply reset
        apply_reset();

        // --------------------------------------------------------
        // Scenario: phy_addr_shift
        // Description: Verify that phy_add shift register correctly shifts in bits
        // from mdio during the address phase.
        // --------------------------------------------------------
        begin
            bit [4:0] expected_phy;
            integer i;
            $display("Test: phy_addr_shift");
            apply_reset();
            dev_addr = 5'b10101; // arbitrary

            // Send preamble + start (01) + op (10 for read) + phy_addr
            // Preamble: 32 ones
            for (i = 0; i < 32; i++) drive_mdio_bit(1'b1);
            // Start: 01
            drive_mdio_bit(1'b0);
            drive_mdio_bit(1'b1);
            // Op: 10 (read)
            drive_mdio_bit(1'b1);
            drive_mdio_bit(1'b0);
            // PHY address: 5'b11010 (MSB first)
            expected_phy = 5'b11010;
            for (i = 4; i >= 0; i--) begin
                drive_mdio_bit(expected_phy[i]);
            end
            // After shifting, check phy_add value
            @(posedge mdc);
            @(negedge mdc);
            if (phy_add !== expected_phy) begin
                $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] phy_addr_shift: Expected phy_add=5'b%b, got 5'b%b",
                       expected_phy, phy_add);
            end
            // Release mdio
            release_mdio();
            $display("  phy_addr_shift PASSED");
        end

        // --------------------------------------------------------
        // Scenario: phy_addr_shift_zero
        // Description: Verify shifting of all-zero physical address.
        // --------------------------------------------------------
        begin
            bit [4:0] expected_phy;
            integer i;
            $display("Test: phy_addr_shift_zero");
            apply_reset();
            dev_addr = 5'b00000;

            for (i = 0; i < 32; i++) drive_mdio_bit(1'b1);
            drive_mdio_bit(1'b0);
            drive_mdio_bit(1'b1);
            drive_mdio_bit(1'b1); // read
            drive_mdio_bit(1'b0);
            expected_phy = 5'b00000;
            for (i = 4; i >= 0; i--) begin
                drive_mdio_bit(expected_phy[i]);
            end
            @(posedge mdc);
            @(negedge mdc);
            if (phy_add !== expected_phy) begin
                $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] phy_addr_shift_zero: Expected phy_add=5'b%b, got 5'b%b",
                       expected_phy, phy_add);
            end
            release_mdio();
            $display("  phy_addr_shift_zero PASSED");
        end

        // --------------------------------------------------------
        // Scenario: phy_addr_capture_start
        // Description: Verify that phy_add capture starts at the correct bit position
        // in the frame (after start and op codes).
        // --------------------------------------------------------
        begin
            bit [4:0] expected_phy;
            integer i;
            $display("Test: phy_addr_capture_start");
            apply_reset();
            dev_addr = 5'b11111;

            for (i = 0; i < 32; i++) drive_mdio_bit(1'b1);
            drive_mdio_bit(1'b0);
            drive_mdio_bit(1'b1);
            drive_mdio_bit(1'b0); // write op (01)
            drive_mdio_bit(1'b1);
            expected_phy = 5'b01010;
            for (i = 4; i >= 0; i--) begin
                drive_mdio_bit(expected_phy[i]);
            end
            @(posedge mdc);
            @(negedge mdc);
            if (phy_add !== expected_phy) begin
                $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] phy_addr_capture_start: Expected phy_add=5'b%b, got 5'b%b",
                       expected_phy, phy_add);
            end
            release_mdio();
            $display("  phy_addr_capture_start PASSED");
        end

        // --------------------------------------------------------
        // Scenario: read_address_mismatch
        // Description: When phy_add does not match dev_addr during a read,
        // the module should ignore the frame (no reg_read asserted).
        // --------------------------------------------------------
        begin
            bit [15:0] read_data;
            $display("Test: read_address_mismatch");
            apply_reset();
            clear_pulse_flags();
            dev_addr = 5'b10101; // DUT address
            // Send read frame with mismatched phy_addr
            send_mdio_read_frame(5'b01010, 5'b00000, read_data);
            // After frame, check that reg_read was never asserted
            @(negedge mdc);
            if (reg_read_asserted !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read_address_mismatch: reg_read asserted when address mismatch");
            end
            // Also check that phy_add_ok is 0
            if (phy_add_ok !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read_address_mismatch: phy_add_ok should be 0");
            end
            $display("  read_address_mismatch PASSED");
        end

        // --------------------------------------------------------
        // Scenario: read_address_match
        // Description: When phy_add matches dev_addr during a read,
        // the module should proceed with read operation (reg_read asserted).
        // The read data on mdio comes from the DUT's internal state.
        // We first write a known value to a register, then read it back
        // to verify correct address matching and data path.
        // --------------------------------------------------------
        begin
            bit [15:0] read_data;
            bit [15:0] write_val;
            $display("Test: read_address_match");
            apply_reset();
            clear_pulse_flags();
            dev_addr = 5'b11001;

            // First, write a known value to register 5'b00001
            write_val = 16'hABCD;
            send_mdio_write_frame(5'b11001, 5'b00001, write_val);
            // Wait for frame to complete
            @(negedge mdc);
            @(negedge mdc);

            // Clear flags before read
            clear_pulse_flags();

            // Now read back from the same register
            send_mdio_read_frame(5'b11001, 5'b00001, read_data);

            // Check that reg_read was asserted
            @(negedge mdc);
            if (reg_read_asserted !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read_address_match: reg_read was not asserted when address matched");
            end
            // Check that phy_add_ok is 1
            if (phy_add_ok !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read_address_match: phy_add_ok should be 1");
            end
            // Check that the read data matches what we wrote
            if (read_data !== write_val) begin
                $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read_address_match: Read data mismatch. Expected 16'h%h, got 16'h%h",
                       write_val, read_data);
            end
            $display("  read_address_match PASSED");
        end

        // --------------------------------------------------------
        // Scenario: write_address_mismatch
        // Description: When phy_add does not match dev_addr during a write,
        // the module should ignore the frame (no reg_write asserted).
        // --------------------------------------------------------
        begin
            $display("Test: write_address_mismatch");
            apply_reset();
            clear_pulse_flags();
            dev_addr = 5'b00110;
            // Send write frame with mismatched phy_addr
            send_mdio_write_frame(5'b11000, 5'b00010, 16'h1234);
            @(negedge mdc);
            if (reg_write_asserted !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write_address_mismatch: reg_write asserted when address mismatch");
            end
            if (phy_add_ok !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write_address_mismatch: phy_add_ok should be 0");
            end
            $display("  write_address_mismatch PASSED");
        end

        // --------------------------------------------------------
        // Scenario: write_address_match
        // Description: When phy_add matches dev_addr during a write,
        // the module should proceed with write operation (reg_write asserted).
        // --------------------------------------------------------
        begin
            $display("Test: write_address_match");
            apply_reset();
            clear_pulse_flags();
            dev_addr = 5'b01110;
            // Send write frame with matching phy_addr
            send_mdio_write_frame(5'b01110, 5'b00011, 16'h55AA);
            @(negedge mdc);
            // Check that reg_write was asserted
            if (reg_write_asserted !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write_address_match: reg_write was not asserted when address matched");
            end
            // Check that phy_add_ok is 1
            if (phy_add_ok !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write_address_match: phy_add_ok should be 1");
            end
            $display("  write_address_match PASSED");
        end

        // --------------------------------------------------------
        // Scenario: write_phy_capture_start
        // Description: Verify that during a write operation, the phy_add
        // capture starts at the correct bit position (same as read).
        // --------------------------------------------------------
        begin
            bit [4:0] expected_phy;
            integer i;
            $display("Test: write_phy_capture_start");
            apply_reset();
            dev_addr = 5'b00000;

            // Send write frame and check phy_add after shifting
            for (i = 0; i < 32; i++) drive_mdio_bit(1'b1);
            drive_mdio_bit(1'b0);
            drive_mdio_bit(1'b1);
            drive_mdio_bit(1'b0); // write op (01)
            drive_mdio_bit(1'b1);
            expected_phy = 5'b11100;
            for (i = 4; i >= 0; i--) begin
                drive_mdio_bit(expected_phy[i]);
            end
            @(posedge mdc);
            @(negedge mdc);
            if (phy_add !== expected_phy) begin
                $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write_phy_capture_start: Expected phy_add=5'b%b, got 5'b%b",
                       expected_phy, phy_add);
            end
            release_mdio();
            $display("  write_phy_capture_start PASSED");
        end

        // All tests passed
        $display("PASS: [REQ_PHY_ADDRESS_CAPTURE]");
        $finish;
    end

endmodule
