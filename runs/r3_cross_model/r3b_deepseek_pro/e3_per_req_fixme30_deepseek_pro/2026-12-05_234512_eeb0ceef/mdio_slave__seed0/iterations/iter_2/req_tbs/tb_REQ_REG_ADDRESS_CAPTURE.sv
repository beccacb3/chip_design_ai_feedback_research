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
    reg        tb_mdio_drive;
    reg        tb_mdio_val;

    // MDIO is bidirectional: when tb_mdio_drive=1, drive mdio with tb_mdio_val;
    // otherwise, let DUT drive it.
    assign mdio = tb_mdio_drive ? tb_mdio_val : 1'bz;

    // Instantiate DUT
    mdio_slave dut (
        .reset    (reset),
        .mdc      (mdc),
        .mdio     (mdio),
        .dev_addr (dev_addr),
        .reg_addr (reg_addr),
        .reg_read (reg_read),
        .reg_write (reg_write),
        .reg_dout (reg_dout),
        .reg_din  (reg_din)
    );

    // Clock generation: 100 MHz -> 10 ns period
    always #5 mdc = ~mdc;

    // Flags to capture reg_read and reg_write assertions during frame
    reg tb_reg_read_seen;
    reg tb_reg_write_seen;

    // Monitor reg_read and reg_write on every posedge mdc
    always @(posedge mdc) begin
        if (reg_read)
            tb_reg_read_seen <= 1'b1;
        if (reg_write)
            tb_reg_write_seen <= 1'b1;
    end

    // Task: drive a single bit on MDIO
    task drive_mdio_bit(input logic bit_val);
        tb_mdio_drive = 1;
        tb_mdio_val   = bit_val;
        @(negedge mdc);  // change on negedge, sampled by DUT on posedge
    endtask

    // Task: release MDIO bus (for turnaround and read phases)
    task release_mdio();
        tb_mdio_drive = 0;
        tb_mdio_val   = 1'bz;
    endtask

    // Task: wait for a specified number of mdc cycles (using negedge to avoid races)
    task wait_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i++) begin
            @(negedge mdc);
        end
    endtask

    // Task: send a complete MDIO frame and capture reg_read/reg_write assertions
    // op: 1=write, 0=read
    // phy_addr: 5-bit
    // reg_addr_val: 5-bit
    // data: 16-bit (only used for write)
    task send_mdio_frame(
        input logic       op,
        input logic [4:0] phy_addr,
        input logic [4:0] reg_addr_val,
        input logic [15:0] data
    );
        integer i;
        // Clear the seen flags before starting the frame
        tb_reg_read_seen  = 1'b0;
        tb_reg_write_seen = 1'b0;

        // Preamble: 32 ones
        for (i = 0; i < 32; i++) begin
            drive_mdio_bit(1'b1);
        end
        // Start of frame: 01
        drive_mdio_bit(1'b0);
        drive_mdio_bit(1'b1);
        // Opcode: 10=read, 01=write
        if (op) begin
            // Write opcode: 01
            drive_mdio_bit(1'b0);
            drive_mdio_bit(1'b1);
        end else begin
            // Read opcode: 10
            drive_mdio_bit(1'b1);
            drive_mdio_bit(1'b0);
        end
        // PHY address (5 bits, MSB first)
        for (i = 4; i >= 0; i--) begin
            drive_mdio_bit(phy_addr[i]);
        end
        // Register address (5 bits, MSB first)
        for (i = 4; i >= 0; i--) begin
            drive_mdio_bit(reg_addr_val[i]);
        end
        // Turnaround: 2 bits
        if (op) begin
            // Write: TA = 10
            drive_mdio_bit(1'b1);
            drive_mdio_bit(1'b0);
        end else begin
            // Read: TA = Z0
            // Master releases bus for first turnaround bit (Z)
            release_mdio();
            wait_cycles(1);
            // Master releases bus for second turnaround bit (slave drives 0)
            // We must NOT drive here; let the DUT drive the 0
            release_mdio();
            wait_cycles(1);
        end
        // Data: 16 bits, MSB first
        for (i = 15; i >= 0; i--) begin
            if (op) begin
                // Write: master drives data
                drive_mdio_bit(data[i]);
            end else begin
                // Read: slave drives data; master releases bus
                release_mdio();
                wait_cycles(1);
            end
        end
        // Release bus after frame
        release_mdio();
        // Wait a few cycles for DUT to settle and capture any late assertions
        wait_cycles(5);
    endtask

    // Task: apply reset
    task apply_reset();
        reset = 1;
        wait_cycles(5);
        reset = 0;
        wait_cycles(2);
    endtask

    // Task: check reg_addr output matches expected value
    task check_reg_addr(input logic [4:0] expected, input string scenario);
        if (reg_addr !== expected) begin
            $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] %s: reg_addr mismatch. Expected %b, got %b",
                   scenario, expected, reg_addr);
        end
    endtask

    // Task: check that reg_read was asserted during the frame
    task check_reg_read_asserted(input string scenario);
        if (tb_reg_read_seen !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] %s: reg_read not asserted during frame", scenario);
        end
    endtask

    // Task: check that reg_write was asserted during the frame
    task check_reg_write_asserted(input string scenario);
        if (tb_reg_write_seen !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] %s: reg_write not asserted during frame", scenario);
        end
    endtask

    // =========================================================================
    // Test scenarios
    // =========================================================================

    initial begin
        // Initialize
        mdc = 0;
        reset = 0;
        dev_addr = 5'b00001;  // DUT device address
        reg_din = 16'h0000;
        tb_mdio_drive = 0;
        tb_mdio_val = 1'bz;
        tb_reg_read_seen = 1'b0;
        tb_reg_write_seen = 1'b0;

        apply_reset();

        // ---------------------------------------------------------------
        // Scenario: reg_addr_shift
        // Description: Verify that the register address is shifted in
        // bit-by-bit from MDIO and captured correctly.
        // ---------------------------------------------------------------
        begin
            logic [4:0] expected_addr;
            expected_addr = 5'b10101;
            send_mdio_frame(1'b1, dev_addr, expected_addr, 16'h0000);
            check_reg_addr(expected_addr, "reg_addr_shift");
            $display("PASS: reg_addr_shift");
        end

        // ---------------------------------------------------------------
        // Scenario: reg_addr_shift_zero
        // Description: Verify that all-zero register address is captured.
        // ---------------------------------------------------------------
        begin
            logic [4:0] expected_addr;
            expected_addr = 5'b00000;
            send_mdio_frame(1'b1, dev_addr, expected_addr, 16'h0000);
            check_reg_addr(expected_addr, "reg_addr_shift_zero");
            $display("PASS: reg_addr_shift_zero");
        end

        // ---------------------------------------------------------------
        // Scenario: reg_addr_capture_start
        // Description: Verify that the register address capture starts
        // immediately after the PHY address phase.
        // ---------------------------------------------------------------
        begin
            logic [4:0] expected_addr;
            expected_addr = 5'b01010;
            send_mdio_frame(1'b1, dev_addr, expected_addr, 16'h0000);
            check_reg_addr(expected_addr, "reg_addr_capture_start");
            $display("PASS: reg_addr_capture_start");
        end

        // ---------------------------------------------------------------
        // Scenario: write_reg_addr_capture_start
        // Description: Verify register address capture during a write
        // operation.
        // ---------------------------------------------------------------
        begin
            logic [4:0] expected_addr;
            expected_addr = 5'b11100;
            send_mdio_frame(1'b1, dev_addr, expected_addr, 16'hABCD);
            check_reg_addr(expected_addr, "write_reg_addr_capture_start");
            check_reg_write_asserted("write_reg_addr_capture_start");
            $display("PASS: write_reg_addr_capture_start");
        end

        // ---------------------------------------------------------------
        // Scenario: read_register_minimum
        // Description: Verify register address capture for read operation
        // with minimum address (0x00).
        // ---------------------------------------------------------------
        begin
            logic [4:0] expected_addr;
            expected_addr = 5'b00000;
            send_mdio_frame(1'b0, dev_addr, expected_addr, 16'h0000);
            check_reg_addr(expected_addr, "read_register_minimum");
            check_reg_read_asserted("read_register_minimum");
            $display("PASS: read_register_minimum");
        end

        // ---------------------------------------------------------------
        // Scenario: read_register_intermediate
        // Description: Verify register address capture for read operation
        // with intermediate address (0x0A).
        // ---------------------------------------------------------------
        begin
            logic [4:0] expected_addr;
            expected_addr = 5'b01010;
            send_mdio_frame(1'b0, dev_addr, expected_addr, 16'h0000);
            check_reg_addr(expected_addr, "read_register_intermediate");
            check_reg_read_asserted("read_register_intermediate");
            $display("PASS: read_register_intermediate");
        end

        // ---------------------------------------------------------------
        // Scenario: read_register_maximum
        // Description: Verify register address capture for read operation
        // with maximum address (0x1F).
        // ---------------------------------------------------------------
        begin
            logic [4:0] expected_addr;
            expected_addr = 5'b11111;
            send_mdio_frame(1'b0, dev_addr, expected_addr, 16'h0000);
            check_reg_addr(expected_addr, "read_register_maximum");
            check_reg_read_asserted("read_register_maximum");
            $display("PASS: read_register_maximum");
        end

        // ---------------------------------------------------------------
        // Scenario: write_register_minimum
        // Description: Verify register address capture for write operation
        // with minimum address (0x00).
        // ---------------------------------------------------------------
        begin
            logic [4:0] expected_addr;
            expected_addr = 5'b00000;
            send_mdio_frame(1'b1, dev_addr, expected_addr, 16'h0000);
            check_reg_addr(expected_addr, "write_register_minimum");
            check_reg_write_asserted("write_register_minimum");
            $display("PASS: write_register_minimum");
        end

        // ---------------------------------------------------------------
        // Scenario: write_register_intermediate
        // Description: Verify register address capture for write operation
        // with intermediate address (0x0F).
        // ---------------------------------------------------------------
        begin
            logic [4:0] expected_addr;
            expected_addr = 5'b01111;
            send_mdio_frame(1'b1, dev_addr, expected_addr, 16'h0000);
            check_reg_addr(expected_addr, "write_register_intermediate");
            check_reg_write_asserted("write_register_intermediate");
            $display("PASS: write_register_intermediate");
        end

        // ---------------------------------------------------------------
        // Scenario: write_register_maximum
        // Description: Verify register address capture for write operation
        // with maximum address (0x1F).
        // ---------------------------------------------------------------
        begin
            logic [4:0] expected_addr;
            expected_addr = 5'b11111;
            send_mdio_frame(1'b1, dev_addr, expected_addr, 16'h0000);
            check_reg_addr(expected_addr, "write_register_maximum");
            check_reg_write_asserted("write_register_maximum");
            $display("PASS: write_register_maximum");
        end

        // All tests passed
        $display("PASS: [REQ_REG_ADDRESS_CAPTURE]");
        $finish;
    end

endmodule
