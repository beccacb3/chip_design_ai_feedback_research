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
    reg        tb_mdio_out;
    wire       tb_mdio_in;

    // Bidirectional MDIO control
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

    // Clock generation: 10ns period (100 MHz)
    always #5 mdc = ~mdc;

    // Task: Generate MDIO preamble (32 ones)
    task automatic send_preamble();
        integer i;
        tb_mdio_drv = 1'b1;
        for (i = 0; i < 32; i = i + 1) begin
            tb_mdio_out = 1'b1;
            @(posedge mdc);
        end
    endtask

    // Task: Send start-of-frame (01)
    task automatic send_sof();
        tb_mdio_drv = 1'b1;
        tb_mdio_out = 1'b0;
        @(posedge mdc);
        tb_mdio_out = 1'b1;
        @(posedge mdc);
    endtask

    // Task: Send opcode (01 for write, 10 for read)
    task automatic send_opcode(input [1:0] op);
        tb_mdio_drv = 1'b1;
        tb_mdio_out = op[1];
        @(posedge mdc);
        tb_mdio_out = op[0];
        @(posedge mdc);
    endtask

    // Task: Send 5-bit address (MSB first)
    task automatic send_5bit(input [4:0] addr);
        integer i;
        tb_mdio_drv = 1'b1;
        for (i = 4; i >= 0; i = i - 1) begin
            tb_mdio_out = addr[i];
            @(posedge mdc);
        end
    endtask

    // Task: Send 16-bit data (MSB first)
    task automatic send_16bit(input [15:0] data);
        integer i;
        tb_mdio_drv = 1'b1;
        for (i = 15; i >= 0; i = i - 1) begin
            tb_mdio_out = data[i];
            @(posedge mdc);
        end
    endtask

    // Task: Release MDIO bus (high-Z)
    task automatic release_mdio();
        tb_mdio_drv = 1'b0;
    endtask

    // Task: Drive turnaround bits (Z0 for write)
    task automatic drive_turnaround_write();
        // First bit: high-Z (slave checks for Z)
        release_mdio();
        @(posedge mdc);
        // Second bit: drive 0
        tb_mdio_drv = 1'b1;
        tb_mdio_out = 1'b0;
        @(posedge mdc);
    endtask

    // Task: Wait for reg_write assertion with timeout
    task automatic wait_reg_write_asserted(input integer timeout_cycles);
        integer cnt;
        cnt = 0;
        while (reg_write !== 1'b1 && cnt < timeout_cycles) begin
            @(posedge mdc);
            cnt = cnt + 1;
        end
        if (reg_write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write not asserted within %0d cycles after write operation",
                   timeout_cycles);
        end
    endtask

    // Task: Perform complete write operation
    task automatic do_write(
        input [4:0] phy_addr,
        input [4:0] reg_addr_val,
        input [15:0] write_data
    );
        send_preamble();
        send_sof();
        send_opcode(2'b01);          // Write opcode
        send_5bit(phy_addr);
        send_5bit(reg_addr_val);
        drive_turnaround_write();
        send_16bit(write_data);
        // Release MDIO after data
        release_mdio();
        // Wait for DUT to process and assert reg_write
        // The DUT needs time to complete internal state transitions
        // after the last data bit. 64 cycles provides ample margin.
        wait_reg_write_asserted(64);
    endtask

    // Task: Apply reset
    task automatic apply_reset();
        reset = 1'b1;
        @(posedge mdc);
        @(posedge mdc);
        reset = 1'b0;
        @(posedge mdc);
    endtask

    // Task: Check reg_write assertion and data
    task automatic check_write_complete(
        input [15:0] expected_data,
        input [4:0]  expected_reg_addr
    );
        // Check reg_write is asserted
        if (reg_write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write not asserted after write operation");
        end

        // Check reg_dout matches expected data
        if (reg_dout !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_dout mismatch. Expected: 0x%04h, Got: 0x%04h",
                   expected_data, reg_dout);
        end

        // Check reg_addr matches expected register address
        if (reg_addr !== expected_reg_addr) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_addr mismatch. Expected: 0x%02h, Got: 0x%02h",
                   expected_reg_addr, reg_addr);
        end

        // Check reg_read is NOT asserted during write
        if (reg_read !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_read asserted during write operation");
        end
    endtask

    // Task: Wait for specific number of MDC cycles
    task automatic wait_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i = i + 1) begin
            @(posedge mdc);
        end
    endtask

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        // Initialize signals
        reset = 1'b0;
        mdc = 1'b0;
        dev_addr = 5'b00001;  // Default device address
        reg_din = 16'h0000;
        tb_mdio_drv = 1'b0;
        tb_mdio_out = 1'b0;

        // Apply reset
        apply_reset();

        // ============================================================
        // Test 1: write_opcode_detected
        // Verify that a write opcode (01) is recognized and write
        // operation proceeds.
        // ============================================================
        $display("Test 1: write_opcode_detected");
        dev_addr = 5'b00001;
        do_write(5'b00001, 5'b00010, 16'hABCD);
        check_write_complete(16'hABCD, 5'b00010);
        $display("  PASSED");

        // ============================================================
        // Test 2: write_data_shift
        // Verify that data is shifted in MSB first correctly.
        // ============================================================
        $display("Test 2: write_data_shift");
        apply_reset();
        dev_addr = 5'b00001;
        do_write(5'b00001, 5'b00011, 16'h55AA);
        check_write_complete(16'h55AA, 5'b00011);
        $display("  PASSED");

        // ============================================================
        // Test 3: write_data_shift_zero
        // Verify all-zero data is captured correctly.
        // ============================================================
        $display("Test 3: write_data_shift_zero");
        apply_reset();
        dev_addr = 5'b00001;
        do_write(5'b00001, 5'b00100, 16'h0000);
        check_write_complete(16'h0000, 5'b00100);
        $display("  PASSED");

        // ============================================================
        // Test 4: write_complete
        // Verify that after complete data word is received, reg_write
        // is asserted and data is on reg_dout.
        // ============================================================
        $display("Test 4: write_complete");
        apply_reset();
        dev_addr = 5'b00001;
        do_write(5'b00001, 5'b00101, 16'h1234);
        check_write_complete(16'h1234, 5'b00101);
        $display("  PASSED");

        // ============================================================
        // Test 5: write_signal_asserted
        // Verify reg_write is asserted exactly when write completes.
        // ============================================================
        $display("Test 5: write_signal_asserted");
        apply_reset();
        dev_addr = 5'b00001;

        // Start write operation but check before completion
        send_preamble();
        send_sof();
        send_opcode(2'b01);
        send_5bit(5'b00001);
        send_5bit(5'b00110);
        drive_turnaround_write();

        // Send first 15 bits of data
        tb_mdio_drv = 1'b1;
        for (int i = 15; i > 0; i = i - 1) begin
            tb_mdio_out = 1'b1;
            @(posedge mdc);
        end

        // Before last bit, reg_write should NOT be asserted
        if (reg_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write asserted before write completion");
        end

        // Send last bit
        tb_mdio_out = 1'b0;
        @(posedge mdc);
        release_mdio();

        // Wait for reg_write assertion
        wait_reg_write_asserted(64);

        // Now reg_write should be asserted
        if (reg_write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write not asserted after write completion");
        end
        $display("  PASSED");

        // ============================================================
        // Test 6: write_turnaround_first_bit
        // Verify first turnaround bit is high-Z (slave checks for Z).
        // ============================================================
        $display("Test 6: write_turnaround_first_bit");
        apply_reset();
        dev_addr = 5'b00001;

        send_preamble();
        send_sof();
        send_opcode(2'b01);
        send_5bit(5'b00001);
        send_5bit(5'b00111);

        // First turnaround bit: release bus (high-Z)
        release_mdio();
        @(posedge mdc);

        // Second turnaround bit: drive 0
        tb_mdio_drv = 1'b1;
        tb_mdio_out = 1'b0;
        @(posedge mdc);

        // Send data
        send_16bit(16'hBEEF);
        release_mdio();

        wait_reg_write_asserted(64);
        check_write_complete(16'hBEEF, 5'b00111);
        $display("  PASSED");

        // ============================================================
        // Test 7: write_turnaround_second_bit
        // Verify second turnaround bit is 0 for write.
        // ============================================================
        $display("Test 7: write_turnaround_second_bit");
        apply_reset();
        dev_addr = 5'b00001;

        send_preamble();
        send_sof();
        send_opcode(2'b01);
        send_5bit(5'b00001);
        send_5bit(5'b01000);

        // First turnaround bit: high-Z
        release_mdio();
        @(posedge mdc);

        // Second turnaround bit: drive 0
        tb_mdio_drv = 1'b1;
        tb_mdio_out = 1'b0;
        @(posedge mdc);

        send_16bit(16'hCAFE);
        release_mdio();

        wait_reg_write_asserted(64);
        check_write_complete(16'hCAFE, 5'b01000);
        $display("  PASSED");

        // ============================================================
        // Test 8: invalid_first_turnaround_bit
        // Verify that if first turnaround bit is not high-Z, the
        // write operation is aborted (reg_write not asserted).
        // ============================================================
        $display("Test 8: invalid_first_turnaround_bit");
        apply_reset();
        dev_addr = 5'b00001;

        send_preamble();
        send_sof();
        send_opcode(2'b01);
        send_5bit(5'b00001);
        send_5bit(5'b01001);

        // First turnaround bit: drive 0 instead of high-Z (invalid)
        tb_mdio_drv = 1'b1;
        tb_mdio_out = 1'b0;
        @(posedge mdc);

        // Second turnaround bit: drive 0
        tb_mdio_out = 1'b0;
        @(posedge mdc);

        // Send data (should be ignored)
        send_16bit(16'hDEAD);
        release_mdio();

        // Wait sufficient cycles for any potential state machine processing
        wait_cycles(64);

        // reg_write should NOT be asserted
        if (reg_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write asserted with invalid first turnaround bit");
        end
        $display("  PASSED");

        // ============================================================
        // Test 9: invalid_second_turnaround_bit
        // Verify that if second turnaround bit is not 0, the write
        // operation is aborted.
        // ============================================================
        $display("Test 9: invalid_second_turnaround_bit");
        apply_reset();
        dev_addr = 5'b00001;

        send_preamble();
        send_sof();
        send_opcode(2'b01);
        send_5bit(5'b00001);
        send_5bit(5'b01010);

        // First turnaround bit: high-Z (valid)
        release_mdio();
        @(posedge mdc);

        // Second turnaround bit: drive 1 instead of 0 (invalid)
        tb_mdio_drv = 1'b1;
        tb_mdio_out = 1'b1;
        @(posedge mdc);

        // Send data (should be ignored)
        send_16bit(16'hBADD);
        release_mdio();

        // Wait sufficient cycles for any potential state machine processing
        wait_cycles(64);

        // reg_write should NOT be asserted
        if (reg_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write asserted with invalid second turnaround bit");
        end
        $display("  PASSED");

        // ============================================================
        // Test 10: write_complete_zero
        // Verify all-zero data write completion.
        // ============================================================
        $display("Test 10: write_complete_zero");
        apply_reset();
        dev_addr = 5'b00001;
        do_write(5'b00001, 5'b01011, 16'h0000);
        check_write_complete(16'h0000, 5'b01011);
        $display("  PASSED");

        // ============================================================
        // Test 11: write_complete_ones
        // Verify all-ones data write completion.
        // ============================================================
        $display("Test 11: write_complete_ones");
        apply_reset();
        dev_addr = 5'b00001;
        do_write(5'b00001, 5'b01100, 16'hFFFF);
        check_write_complete(16'hFFFF, 5'b01100);
        $display("  PASSED");

        // ============================================================
        // Test 12: write_complete_mixed
        // Verify mixed pattern data write completion.
        // ============================================================
        $display("Test 12: write_complete_mixed");
        apply_reset();
        dev_addr = 5'b00001;
        do_write(5'b00001, 5'b01101, 16'hA5A5);
        check_write_complete(16'hA5A5, 5'b01101);
        $display("  PASSED");

        // ============================================================
        // Test 13: write_driver_disabled
        // Verify that after write completion, the MDIO driver is
        // disabled (high-Z) and does not interfere with bus.
        // ============================================================
        $display("Test 13: write_driver_disabled");
        apply_reset();
        dev_addr = 5'b00001;

        do_write(5'b00001, 5'b01110, 16'h9876);

        // After write, check that DUT is not driving MDIO
        // by driving a weak value and checking it can be overridden
        release_mdio();
        wait_cycles(5);

        // Drive MDIO from testbench and check no contention
        tb_mdio_drv = 1'b1;
        tb_mdio_out = 1'b1;
        @(posedge mdc);

        // If DUT is driving, we'd see X or contention
        // Just verify we can read back our driven value
        if (tb_mdio_in !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] MDIO bus contention detected after write");
        end

        tb_mdio_out = 1'b0;
        @(posedge mdc);
        if (tb_mdio_in !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] MDIO bus contention detected after write");
        end

        release_mdio();
        $display("  PASSED");

        // ============================================================
        // Test 14: Address mismatch - write should be ignored
        // ============================================================
        $display("Test 14: Address mismatch during write");
        apply_reset();
        dev_addr = 5'b00001;

        // Send write to different address
        send_preamble();
        send_sof();
        send_opcode(2'b01);
        send_5bit(5'b00010);  // Different PHY address
        send_5bit(5'b01111);
        drive_turnaround_write();
        send_16bit(16'hCCCC);
        release_mdio();

        // Wait sufficient cycles for any potential state machine processing
        wait_cycles(64);

        // reg_write should NOT be asserted
        if (reg_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write asserted for mismatched address");
        end
        $display("  PASSED");

        // ============================================================
        // All tests passed
        // ============================================================
        $display("PASS: [REQ_WRITE_OPERATION]");
        $finish;
    end

endmodule
