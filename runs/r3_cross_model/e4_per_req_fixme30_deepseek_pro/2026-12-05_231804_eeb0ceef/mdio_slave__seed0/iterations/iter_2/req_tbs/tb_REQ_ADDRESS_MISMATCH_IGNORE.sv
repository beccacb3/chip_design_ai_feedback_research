`timescale 1ns / 1ps

module tb_REQ_ADDRESS_MISMATCH_IGNORE;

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
    wire       mdio_in;

    // MDIO bidirectional buffer
    assign mdio = tb_mdio_drv ? tb_mdio_out : 1'bz;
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

    // Clock generation: 10ns period (100 MHz)
    always #5 mdc = ~mdc;

    // MDIO protocol constants
    localparam OP_READ  = 2'b10;
    localparam OP_WRITE = 2'b01;

    // Testbench variables
    integer i;
    reg [4:0]  mismatch_phy_addr;
    reg [4:0]  mismatch_reg_addr;
    reg [15:0] mismatch_wr_data;

    // Task: Drive MDIO line idle (high) for specified number of MDC cycles
    task automatic drive_idle(input integer cycles);
        integer j;
        begin
            for (j = 0; j < cycles; j = j + 1) begin
                @(negedge mdc);
                tb_mdio_drv = 1'b1;
                tb_mdio_out = 1'b1;
            end
            // Release bus after idle
            @(negedge mdc);
            tb_mdio_drv = 1'b0;
        end
    endtask

    // Task: Send MDIO frame (32-bit preamble + 2-bit start + 2-bit op + 5-bit phy + 5-bit reg + 2-bit turn + 16-bit data)
    task automatic mdio_send_frame(
        input [1:0] op,
        input [4:0] phy_addr,
        input [4:0] reg_addr_in,
        input [15:0] wr_data,
        input        check_read_data,
        input [15:0] expected_rd_data
    );
        reg [31:0] preamble;
        reg [1:0]  start;
        reg [15:0] captured_data;
        integer    bit_idx;
        begin
            preamble = 32'hFFFFFFFF;
            start    = 2'b01;

            // Drive preamble (32 bits)
            for (bit_idx = 31; bit_idx >= 0; bit_idx = bit_idx - 1) begin
                @(negedge mdc);
                tb_mdio_drv = 1'b1;
                tb_mdio_out = preamble[bit_idx];
            end

            // Drive start-of-frame (2 bits: 01)
            for (bit_idx = 1; bit_idx >= 0; bit_idx = bit_idx - 1) begin
                @(negedge mdc);
                tb_mdio_drv = 1'b1;
                tb_mdio_out = start[bit_idx];
            end

            // Drive opcode (2 bits)
            for (bit_idx = 1; bit_idx >= 0; bit_idx = bit_idx - 1) begin
                @(negedge mdc);
                tb_mdio_drv = 1'b1;
                tb_mdio_out = op[bit_idx];
            end

            // Drive PHY address (5 bits)
            for (bit_idx = 4; bit_idx >= 0; bit_idx = bit_idx - 1) begin
                @(negedge mdc);
                tb_mdio_drv = 1'b1;
                tb_mdio_out = phy_addr[bit_idx];
            end

            // Drive REG address (5 bits)
            for (bit_idx = 4; bit_idx >= 0; bit_idx = bit_idx - 1) begin
                @(negedge mdc);
                tb_mdio_drv = 1'b1;
                tb_mdio_out = reg_addr_in[bit_idx];
            end

            // Turnaround (2 bits)
            if (op == OP_READ) begin
                // Turnaround bit 1: master high-Z
                @(negedge mdc);
                tb_mdio_drv = 1'b0;
                // Turnaround bit 2: slave drives 0 (we just wait)
                @(negedge mdc);
                // Data phase: 16 bits from slave
                captured_data = 0;
                for (bit_idx = 15; bit_idx >= 0; bit_idx = bit_idx - 1) begin
                    @(negedge mdc);
                    captured_data[bit_idx] = mdio_in;
                end
                if (check_read_data) begin
                    if (captured_data !== expected_rd_data) begin
                        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Read data mismatch. Expected 0x%04h, got 0x%04h",
                               expected_rd_data, captured_data);
                    end
                end
            end else begin // OP_WRITE
                // Turnaround bit 1: master drives 1
                @(negedge mdc);
                tb_mdio_drv = 1'b1;
                tb_mdio_out = 1'b1;
                // Turnaround bit 2: master drives 0
                @(negedge mdc);
                tb_mdio_drv = 1'b1;
                tb_mdio_out = 1'b0;
                // Data phase: 16 bits from master
                for (bit_idx = 15; bit_idx >= 0; bit_idx = bit_idx - 1) begin
                    @(negedge mdc);
                    tb_mdio_drv = 1'b1;
                    tb_mdio_out = wr_data[bit_idx];
                end
            end

            // Release bus after frame
            @(negedge mdc);
            tb_mdio_drv = 1'b0;
        end
    endtask

    // Task: Apply reset
    task automatic apply_reset();
        begin
            @(negedge mdc);
            reset = 1'b1;
            @(negedge mdc);
            reset = 1'b0;
            @(negedge mdc);
        end
    endtask

    // Task: Wait for specified number of MDC cycles
    task automatic wait_mdc_cycles(input integer n);
        integer j;
        begin
            for (j = 0; j < n; j = j + 1) begin
                @(negedge mdc);
            end
        end
    endtask

    // Task: Check that no read/write control signals are asserted
    task automatic check_no_control_asserted();
        begin
            if (reg_read !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_read asserted when it should be 0");
            end
            if (reg_write !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_write asserted when it should be 0");
            end
        end
    endtask

    // Task: Send a valid write frame and wait for DUT to return to idle
    task automatic send_valid_write_frame(
        input [4:0] phy_addr,
        input [4:0] reg_addr_val,
        input [15:0] wr_data
    );
        begin
            mdio_send_frame(OP_WRITE, phy_addr, reg_addr_val, wr_data, 0, 16'h0000);
            // Drive idle for sufficient cycles to allow DUT state machine to return to idle
            drive_idle(64);
        end
    endtask

    // Task: Send a valid read frame and check data, with idle before and after
    task automatic send_valid_read_frame(
        input [4:0]  phy_addr,
        input [4:0]  reg_addr_val,
        input [15:0] expected_rd_data
    );
        begin
            mdio_send_frame(OP_READ, phy_addr, reg_addr_val, 16'h0000, 1, expected_rd_data);
            // Drive idle after read to allow DUT to return to idle
            drive_idle(64);
        end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize signals
        mdc          = 1'b0;
        reset        = 1'b0;
        dev_addr     = 5'b00000;
        tb_mdio_drv  = 1'b0;
        tb_mdio_out  = 1'b0;
        reg_din      = 16'h0000;

        // Apply reset
        apply_reset();

        // Drive idle after reset to establish initial line state
        drive_idle(32);

        // Set device address to a known value
        dev_addr = 5'b01010; // 0x0A

        // --------------------------------------------------------------
        // Test 1: PHY address mismatch during WRITE operation
        // --------------------------------------------------------------
        $display("Test 1: PHY address mismatch during WRITE");

        // First, send a valid write to confirm DUT is working
        send_valid_write_frame(dev_addr, 5'h03, 16'hABCD);

        // Now send a write with mismatched PHY address
        mismatch_phy_addr = dev_addr ^ 5'b00001; // different address
        mismatch_reg_addr = 5'h1F;
        mismatch_wr_data  = 16'hFFFF;

        mdio_send_frame(OP_WRITE, mismatch_phy_addr, mismatch_reg_addr, mismatch_wr_data, 0, 16'h0000);

        // Drive idle to allow state machine to settle
        drive_idle(64);

        // Check that no read/write control signals were asserted
        check_no_control_asserted();

        $display("Test 1 PASSED");

        // --------------------------------------------------------------
        // Test 2: PHY address mismatch during READ operation
        // --------------------------------------------------------------
        $display("Test 2: PHY address mismatch during READ");

        // First, send a valid write to confirm DUT is working
        send_valid_write_frame(dev_addr, 5'h07, 16'h1234);

        // Set reg_din to a known value for read (if it were to happen)
        reg_din = 16'h5678;

        // Now send a read with mismatched PHY address
        mismatch_phy_addr = dev_addr ^ 5'b00010; // different address
        mismatch_reg_addr = 5'h15;

        mdio_send_frame(OP_READ, mismatch_phy_addr, mismatch_reg_addr, 16'h0000, 0, 16'h0000);

        // Drive idle to allow state machine to settle
        drive_idle(64);

        // Check that no read/write control signals were asserted
        check_no_control_asserted();

        $display("Test 2 PASSED");

        // --------------------------------------------------------------
        // Test 3: Multiple mismatches in sequence
        // --------------------------------------------------------------
        $display("Test 3: Multiple mismatches in sequence");

        // Send a valid write to confirm DUT is working
        send_valid_write_frame(dev_addr, 5'h0C, 16'hDEAD);

        // Send a mismatched write
        mdio_send_frame(OP_WRITE, dev_addr ^ 5'b00100, 5'h0D, 16'hBEEF, 0, 16'h0000);
        drive_idle(64);
        check_no_control_asserted();

        // Send a mismatched read
        mdio_send_frame(OP_READ, dev_addr ^ 5'b01000, 5'h0E, 16'h0000, 0, 16'h0000);
        drive_idle(64);
        check_no_control_asserted();

        // Send another mismatched write
        mdio_send_frame(OP_WRITE, dev_addr ^ 5'b10000, 5'h0F, 16'hCAFE, 0, 16'h0000);
        drive_idle(64);
        check_no_control_asserted();

        $display("Test 3 PASSED");

        // --------------------------------------------------------------
        // Test 4: Verify that after mismatch, valid frame still works
        // --------------------------------------------------------------
        $display("Test 4: Valid frame after mismatch");

        // Send a valid write after mismatches
        send_valid_write_frame(dev_addr, 5'h10, 16'h55AA);

        // Verify DUT is still operational by checking that a subsequent
        // valid read returns the expected data (reg_din).
        // First set reg_din to a known value
        reg_din = 16'hAA55;

        // Send a valid read to the same register
        send_valid_read_frame(dev_addr, 5'h10, 16'hAA55);

        $display("Test 4 PASSED");

        // --------------------------------------------------------------
        // Test 5: Edge case - all ones PHY address mismatch
        // --------------------------------------------------------------
        $display("Test 5: All ones PHY address mismatch");

        // Set dev_addr to something not all ones
        dev_addr = 5'b00000;

        // Send a valid write to confirm DUT is working
        send_valid_write_frame(dev_addr, 5'h01, 16'h1111);

        // Send write with all ones PHY address (mismatch)
        mdio_send_frame(OP_WRITE, 5'b11111, 5'h02, 16'h2222, 0, 16'h0000);
        drive_idle(64);
        check_no_control_asserted();

        // Send read with all ones PHY address (mismatch)
        mdio_send_frame(OP_READ, 5'b11111, 5'h03, 16'h0000, 0, 16'h0000);
        drive_idle(64);
        check_no_control_asserted();

        $display("Test 5 PASSED");

        // --------------------------------------------------------------
        // Test 6: Edge case - all zeros PHY address mismatch
        // --------------------------------------------------------------
        $display("Test 6: All zeros PHY address mismatch");

        // Set dev_addr to something not all zeros
        dev_addr = 5'b11111;

        // Send a valid write to confirm DUT is working
        send_valid_write_frame(dev_addr, 5'h04, 16'h3333);

        // Send write with all zeros PHY address (mismatch)
        mdio_send_frame(OP_WRITE, 5'b00000, 5'h05, 16'h4444, 0, 16'h0000);
        drive_idle(64);
        check_no_control_asserted();

        // Send read with all zeros PHY address (mismatch)
        mdio_send_frame(OP_READ, 5'b00000, 5'h06, 16'h0000, 0, 16'h0000);
        drive_idle(64);
        check_no_control_asserted();

        $display("Test 6 PASSED");

        // --------------------------------------------------------------
        // All tests passed
        // --------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_ADDRESS_MISMATCH_IGNORE]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #10000000; // 10 ms timeout (increased for idle cycles)
        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Simulation timeout");
    end

endmodule
