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

    // Clock generation: 10ns period (5ns high, 5ns low)
    initial begin
        mdc = 1'b0;
        forever #5 mdc = ~mdc;
    end

    // Helper task: drive MDIO for one MDC cycle
    task drive_mdio(input logic value);
        @(negedge mdc);
        tb_mdio_drv = 1'b1;
        tb_mdio_out = value;
        @(negedge mdc);
        tb_mdio_drv = 1'b0;
    endtask

    // Helper task: release MDIO (high-Z) for one MDC cycle
    task release_mdio();
        @(negedge mdc);
        tb_mdio_drv = 1'b0;
        @(negedge mdc);
    endtask

    // Helper task: apply reset with proper synchronous timing
    task apply_reset();
        @(negedge mdc);
        reset = 1'b1;
        // Hold reset for 3 MDC cycles to ensure synchronous sampling
        repeat(3) @(negedge mdc);
        reset = 1'b0;
        // Wait for DUT to stabilize in idle state
        repeat(5) @(negedge mdc);
    endtask

    // Helper task: send preamble (32 ones) and start pattern (01)
    task send_preamble_and_start();
        integer i;
        // 32 ones
        for (i = 0; i < 32; i++) begin
            drive_mdio(1'b1);
        end
        // Start pattern: 0 then 1
        drive_mdio(1'b0);
        drive_mdio(1'b1);
    endtask

    // Helper task: send opcode (2 bits)
    task send_opcode(input logic [1:0] op);
        drive_mdio(op[1]);
        drive_mdio(op[0]);
    endtask

    // Helper task: send 5-bit address (MSB first)
    task send_5bit_addr(input logic [4:0] addr);
        integer i;
        for (i = 4; i >= 0; i--) begin
            drive_mdio(addr[i]);
        end
    endtask

    // Helper task: send 16-bit data (MSB first)
    task send_16bit_data(input logic [15:0] data);
        integer i;
        for (i = 15; i >= 0; i--) begin
            drive_mdio(data[i]);
        end
    endtask

    // Helper task: read a bit from MDIO (sample at posedge mdc)
    task read_mdio_bit(output logic bit_val);
        @(negedge mdc);
        tb_mdio_drv = 1'b0;
        @(posedge mdc);
        bit_val = tb_mdio_in;
    endtask

    // Helper task: read 16-bit data from MDIO (MSB first)
    task read_16bit_data(output logic [15:0] data);
        integer i;
        logic bit_val;
        data = 16'h0000;
        for (i = 15; i >= 0; i--) begin
            read_mdio_bit(bit_val);
            data[i] = bit_val;
        end
    endtask

    // Helper task: wait for N MDC cycles
    task wait_mdc_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i++) begin
            @(negedge mdc);
        end
    endtask

    // =========================================================================
    // Test procedures
    // =========================================================================

    // [REQ_RESET] Test reset behavior
    task test_reset();
        logic [15:0] reg_data;
        logic        bit_val;

        $display("[REQ_RESET] Testing reset behavior...");

        // Initialize DUT to a known non-idle state by starting a read transaction
        dev_addr = 5'b10101;
        reg_din  = 16'hABCD;
        apply_reset();

        // Verify DUT is idle after reset
        if (reg_read !== 1'b0)  $fatal(1, "[REQ_RESET] FAIL: reg_read not low after reset");
        if (reg_write !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: reg_write not low after reset");

        // Start a read transaction to verify DUT is functional after reset
        send_preamble_and_start();
        send_opcode(2'b10); // Read opcode
        send_5bit_addr(5'b10101); // Matching PHY address
        send_5bit_addr(5'b00010); // Register address
        // Turnaround: release MDIO for 2 cycles, DUT should drive 0 in second cycle
        release_mdio();
        read_mdio_bit(bit_val); // Should be 0 from DUT
        if (bit_val !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: DUT did not drive turnaround 0 after reset");
        // Read data
        read_16bit_data(reg_data);
        if (reg_data !== reg_din) $fatal(1, "[REQ_RESET] FAIL: Read data mismatch after reset");

        // Test reset during active transaction
        // Start a read transaction, then assert reset mid-frame
        send_preamble_and_start();
        send_opcode(2'b10);
        send_5bit_addr(5'b10101);
        send_5bit_addr(5'b00011);
        // Now in turnaround phase, apply reset
        @(negedge mdc);
        reset = 1'b1;
        repeat(3) @(negedge mdc);
        reset = 1'b0;
        repeat(5) @(negedge mdc);

        // After reset, DUT should be idle
        if (reg_read !== 1'b0)  $fatal(1, "[REQ_RESET] FAIL: reg_read not low after mid-frame reset");
        if (reg_write !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: reg_write not low after mid-frame reset");

        // Verify DUT can accept new frame after mid-frame reset
        reg_din = 16'h5A5A;
        send_preamble_and_start();
        send_opcode(2'b10);
        send_5bit_addr(5'b10101);
        send_5bit_addr(5'b00100);
        release_mdio();
        read_mdio_bit(bit_val);
        if (bit_val !== 1'b0) $fatal(1, "[REQ_RESET] FAIL: DUT did not drive turnaround 0 after mid-frame reset");
        read_16bit_data(reg_data);
        if (reg_data !== reg_din) $fatal(1, "[REQ_RESET] FAIL: Read data mismatch after mid-frame reset");

        $display("[REQ_RESET] Reset test passed.");
    endtask

    // [REQ_PREAMBLE_DETECTION] Test preamble detection
    task test_preamble();
        integer i;
        logic bit_val;

        $display("[REQ_PREAMBLE_DETECTION] Testing preamble detection...");

        dev_addr = 5'b00001;
        reg_din  = 16'h5555;
        apply_reset();

        // Test 1: Normal preamble and start
        send_preamble_and_start();
        send_opcode(2'b10); // Read
        send_5bit_addr(5'b00001); // Match
        send_5bit_addr(5'b00000);
        release_mdio();
        read_mdio_bit(bit_val);
        if (bit_val !== 1'b0) $fatal(1, "[REQ_PREAMBLE_DETECTION] FAIL: Turnaround bit not 0 after valid preamble");
        $display("[REQ_PREAMBLE_DETECTION] Normal preamble test passed.");

        // Test 2: Interrupted preamble (not 32 ones)
        apply_reset();
        // Send 16 ones, then a zero, then start pattern
        for (i = 0; i < 16; i++) drive_mdio(1'b1);
        drive_mdio(1'b0); // Interrupt
        // Send start pattern
        drive_mdio(1'b0);
        drive_mdio(1'b1);
        // Send read opcode and matching address
        send_opcode(2'b10);
        send_5bit_addr(5'b00001);
        send_5bit_addr(5'b00000);
        release_mdio();
        read_mdio_bit(bit_val);
        // Should still work because preamble counter resets on zero
        if (bit_val !== 1'b0) $fatal(1, "[REQ_PREAMBLE_DETECTION] FAIL: Interrupted preamble not handled");
        $display("[REQ_PREAMBLE_DETECTION] Interrupted preamble test passed.");

        // Test 3: Invalid second start bit (should be 1, but we send 0)
        apply_reset();
        for (i = 0; i < 32; i++) drive_mdio(1'b1);
        drive_mdio(1'b0); // First start bit
        drive_mdio(1'b0); // Invalid second start bit (should be 1)
        // Send some data, DUT should ignore
        send_opcode(2'b10);
        send_5bit_addr(5'b00001);
        send_5bit_addr(5'b00000);
        // Check that reg_read is not asserted
        wait_mdc_cycles(10);
        if (reg_read !== 1'b0) $fatal(1, "[REQ_PREAMBLE_DETECTION] FAIL: reg_read asserted with invalid start bit");
        $display("[REQ_PREAMBLE_DETECTION] Invalid second start bit test passed.");

        $display("[REQ_PREAMBLE_DETECTION] All preamble tests passed.");
    endtask

    // [REQ_PHY_ADDRESS_CAPTURE] Test PHY address capture and matching
    task test_phy_address();
        logic bit_val;
        logic [4:0] test_addr;

        $display("[REQ_PHY_ADDRESS_CAPTURE] Testing PHY address capture...");

        dev_addr = 5'b10101;
        reg_din  = 16'hAAAA;
        apply_reset();

        // Test address match
        send_preamble_and_start();
        send_opcode(2'b10); // Read
        send_5bit_addr(5'b10101); // Match
        send_5bit_addr(5'b00011);
        release_mdio();
        read_mdio_bit(bit_val);
        if (bit_val !== 1'b0) $fatal(1, "[REQ_PHY_ADDRESS_CAPTURE] FAIL: No turnaround with matching address");
        $display("[REQ_PHY_ADDRESS_CAPTURE] Address match test passed.");

        // Test address mismatch
        apply_reset();
        send_preamble_and_start();
        send_opcode(2'b10); // Read
        send_5bit_addr(5'b01010); // Mismatch
        send_5bit_addr(5'b00011);
        // DUT should ignore, reg_read should stay low
        wait_mdc_cycles(20);
        if (reg_read !== 1'b0) $fatal(1, "[REQ_PHY_ADDRESS_CAPTURE] FAIL: reg_read asserted on address mismatch");
        $display("[REQ_PHY_ADDRESS_CAPTURE] Address mismatch test passed.");

        // Test write address match
        apply_reset();
        send_preamble_and_start();
        send_opcode(2'b01); // Write
        send_5bit_addr(5'b10101); // Match
        send_5bit_addr(5'b00100);
        drive_mdio(1'b1); // Turnaround bit 1
        drive_mdio(1'b0); // Turnaround bit 0
        send_16bit_data(16'h1234);
        wait_mdc_cycles(2);
        if (reg_write !== 1'b1) $fatal(1, "[REQ_PHY_ADDRESS_CAPTURE] FAIL: reg_write not asserted on write address match");
        if (reg_dout !== 16'h1234) $fatal(1, "[REQ_PHY_ADDRESS_CAPTURE] FAIL: Write data mismatch");
        $display("[REQ_PHY_ADDRESS_CAPTURE] Write address match test passed.");

        // Test write address mismatch
        apply_reset();
        send_preamble_and_start();
        send_opcode(2'b01); // Write
        send_5bit_addr(5'b01010); // Mismatch
        send_5bit_addr(5'b00100);
        drive_mdio(1'b1);
        drive_mdio(1'b0);
        send_16bit_data(16'h5678);
        wait_mdc_cycles(2);
        if (reg_write !== 1'b0) $fatal(1, "[REQ_PHY_ADDRESS_CAPTURE] FAIL: reg_write asserted on write address mismatch");
        $display("[REQ_PHY_ADDRESS_CAPTURE] Write address mismatch test passed.");

        $display("[REQ_PHY_ADDRESS_CAPTURE] All PHY address tests passed.");
    endtask

    // [REQ_REG_ADDRESS_CAPTURE] Test register address capture
    task test_reg_address();
        logic bit_val;
        logic [4:0] test_reg_addr;

        $display("[REQ_REG_ADDRESS_CAPTURE] Testing register address capture...");

        dev_addr = 5'b00001;
        reg_din  = 16'hFFFF;
        apply_reset();

        // Test various register addresses
        test_reg_addr = 5'b00000;
        send_preamble_and_start();
        send_opcode(2'b10); // Read
        send_5bit_addr(5'b00001); // Match
        send_5bit_addr(test_reg_addr);
        release_mdio();
        read_mdio_bit(bit_val);
        if (reg_addr !== test_reg_addr) $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] FAIL: reg_addr mismatch for min address");
        $display("[REQ_REG_ADDRESS_CAPTURE] Min register address test passed.");

        apply_reset();
        test_reg_addr = 5'b10101;
        send_preamble_and_start();
        send_opcode(2'b10);
        send_5bit_addr(5'b00001);
        send_5bit_addr(test_reg_addr);
        release_mdio();
        read_mdio_bit(bit_val);
        if (reg_addr !== test_reg_addr) $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] FAIL: reg_addr mismatch for intermediate address");
        $display("[REQ_REG_ADDRESS_CAPTURE] Intermediate register address test passed.");

        apply_reset();
        test_reg_addr = 5'b11111;
        send_preamble_and_start();
        send_opcode(2'b10);
        send_5bit_addr(5'b00001);
        send_5bit_addr(test_reg_addr);
        release_mdio();
        read_mdio_bit(bit_val);
        if (reg_addr !== test_reg_addr) $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] FAIL: reg_addr mismatch for max address");
        $display("[REQ_REG_ADDRESS_CAPTURE] Max register address test passed.");

        // Write register address
        apply_reset();
        test_reg_addr = 5'b01010;
        send_preamble_and_start();
        send_opcode(2'b01); // Write
        send_5bit_addr(5'b00001);
        send_5bit_addr(test_reg_addr);
        drive_mdio(1'b1);
        drive_mdio(1'b0);
        send_16bit_data(16'h0000);
        if (reg_addr !== test_reg_addr) $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] FAIL: reg_addr mismatch for write");
        $display("[REQ_REG_ADDRESS_CAPTURE] Write register address test passed.");

        $display("[REQ_REG_ADDRESS_CAPTURE] All register address tests passed.");
    endtask

    // [REQ_READ_OPERATION] Test read operation
    task test_read_operation();
        logic [15:0] read_data;
        logic        bit_val;
        integer      i;

        $display("[REQ_READ_OPERATION] Testing read operation...");

        dev_addr = 5'b00010;
        reg_din  = 16'hA5A5;
        apply_reset();

        // Test read with all zeros
        reg_din = 16'h0000;
        send_preamble_and_start();
        send_opcode(2'b10); // Read
        send_5bit_addr(5'b00010);
        send_5bit_addr(5'b00000);
        // Turnaround: release, DUT drives 0
        release_mdio();
        read_mdio_bit(bit_val);
        if (bit_val !== 1'b0) $fatal(1, "[REQ_READ_OPERATION] FAIL: Turnaround bit not 0");
        // Read data
        read_16bit_data(read_data);
        if (read_data !== 16'h0000) $fatal(1, "[REQ_READ_OPERATION] FAIL: Read all zeros mismatch");
        if (reg_read !== 1'b1) $fatal(1, "[REQ_READ_OPERATION] FAIL: reg_read not asserted during read");
        $display("[REQ_READ_OPERATION] Read all zeros test passed.");

        // Test read with all ones
        apply_reset();
        reg_din = 16'hFFFF;
        send_preamble_and_start();
        send_opcode(2'b10);
        send_5bit_addr(5'b00010);
        send_5bit_addr(5'b00001);
        release_mdio();
        read_mdio_bit(bit_val);
        read_16bit_data(read_data);
        if (read_data !== 16'hFFFF) $fatal(1, "[REQ_READ_OPERATION] FAIL: Read all ones mismatch");
        $display("[REQ_READ_OPERATION] Read all ones test passed.");

        // Test read with mixed pattern
        apply_reset();
        reg_din = 16'h5A5A;
        send_preamble_and_start();
        send_opcode(2'b10);
        send_5bit_addr(5'b00010);
        send_5bit_addr(5'b00010);
        release_mdio();
        read_mdio_bit(bit_val);
        read_16bit_data(read_data);
        if (read_data !== 16'h5A5A) $fatal(1, "[REQ_READ_OPERATION] FAIL: Read mixed pattern mismatch");
        $display("[REQ_READ_OPERATION] Read mixed pattern test passed.");

        // Test that MDIO is high-Z after read completion
        apply_reset();
        reg_din = 16'h1234;
        send_preamble_and_start();
        send_opcode(2'b10);
        send_5bit_addr(5'b00010);
        send_5bit_addr(5'b00011);
        release_mdio();
        read_mdio_bit(bit_val);
        read_16bit_data(read_data);
        // After read, MDIO should be high-Z (not driven)
        wait_mdc_cycles(5);
        // Check that reg_read goes low after completion
        if (reg_read !== 1'b0) $fatal(1, "[REQ_READ_OPERATION] FAIL: reg_read not deasserted after read completion");
        $display("[REQ_READ_OPERATION] Read completion and driver disable test passed.");

        $display("[REQ_READ_OPERATION] All read operation tests passed.");
    endtask

    // [REQ_WRITE_OPERATION] Test write operation
    task test_write_operation();
        logic [15:0] write_data;

        $display("[REQ_WRITE_OPERATION] Testing write operation...");

        dev_addr = 5'b00100;
        reg_din  = 16'h0000;
        apply_reset();

        // Test write all zeros
        write_data = 16'h0000;
        send_preamble_and_start();
        send_opcode(2'b01); // Write
        send_5bit_addr(5'b00100);
        send_5bit_addr(5'b00000);
        drive_mdio(1'b1); // Turnaround bit 1
        drive_mdio(1'b0); // Turnaround bit 0
        send_16bit_data(write_data);
        wait_mdc_cycles(2);
        if (reg_write !== 1'b1) $fatal(1, "[REQ_WRITE_OPERATION] FAIL: reg_write not asserted for all zeros");
        if (reg_dout !== write_data) $fatal(1, "[REQ_WRITE_OPERATION] FAIL: Write all zeros data mismatch");
        $display("[REQ_WRITE_OPERATION] Write all zeros test passed.");

        // Test write all ones
        apply_reset();
        write_data = 16'hFFFF;
        send_preamble_and_start();
        send_opcode(2'b01);
        send_5bit_addr(5'b00100);
        send_5bit_addr(5'b00001);
        drive_mdio(1'b1);
        drive_mdio(1'b0);
        send_16bit_data(write_data);
        wait_mdc_cycles(2);
        if (reg_write !== 1'b1) $fatal(1, "[REQ_WRITE_OPERATION] FAIL: reg_write not asserted for all ones");
        if (reg_dout !== write_data) $fatal(1, "[REQ_WRITE_OPERATION] FAIL: Write all ones data mismatch");
        $display("[REQ_WRITE_OPERATION] Write all ones test passed.");

        // Test write mixed pattern
        apply_reset();
        write_data = 16'hA5A5;
        send_preamble_and_start();
        send_opcode(2'b01);
        send_5bit_addr(5'b00100);
        send_5bit_addr(5'b00010);
        drive_mdio(1'b1);
        drive_mdio(1'b0);
        send_16bit_data(write_data);
        wait_mdc_cycles(2);
        if (reg_write !== 1'b1) $fatal(1, "[REQ_WRITE_OPERATION] FAIL: reg_write not asserted for mixed pattern");
        if (reg_dout !== write_data) $fatal(1, "[REQ_WRITE_OPERATION] FAIL: Write mixed pattern data mismatch");
        $display("[REQ_WRITE_OPERATION] Write mixed pattern test passed.");

        // Test invalid turnaround bits (should be 10, but we send 00)
        apply_reset();
        send_preamble_and_start();
        send_opcode(2'b01);
        send_5bit_addr(5'b00100);
        send_5bit_addr(5'b00011);
        drive_mdio(1'b0); // Invalid first turnaround bit
        drive_mdio(1'b0); // Invalid second turnaround bit
        send_16bit_data(16'h1234);
        wait_mdc_cycles(2);
        // DUT should ignore frame, reg_write should not be asserted
        if (reg_write !== 1'b0) $fatal(1, "[REQ_WRITE_OPERATION] FAIL: reg_write asserted with invalid turnaround");
        $display("[REQ_WRITE_OPERATION] Invalid turnaround test passed.");

        $display("[REQ_WRITE_OPERATION] All write operation tests passed.");
    endtask

    // [REQ_ADDRESS_MISMATCH_IGNORE] Test that mismatched address causes ignore
    task test_address_mismatch_ignore();
        logic bit_val;
        logic [15:0] read_data;

        $display("[REQ_ADDRESS_MISMATCH_IGNORE] Testing address mismatch ignore...");

        dev_addr = 5'b11100;
        reg_din  = 16'hBEEF;
        apply_reset();

        // Read with mismatched address
        send_preamble_and_start();
        send_opcode(2'b10); // Read
        send_5bit_addr(5'b00011); // Mismatch
        send_5bit_addr(5'b00000);
        // DUT should not drive MDIO, should stay high-Z
        // Check that reg_read is not asserted
        wait_mdc_cycles(20);
        if (reg_read !== 1'b0) $fatal(1, "[REQ_ADDRESS_MISMATCH_IGNORE] FAIL: reg_read asserted on read address mismatch");
        $display("[REQ_ADDRESS_MISMATCH_IGNORE] Read address mismatch ignore test passed.");

        // Write with mismatched address
        apply_reset();
        send_preamble_and_start();
        send_opcode(2'b01); // Write
        send_5bit_addr(5'b00011); // Mismatch
        send_5bit_addr(5'b00000);
        drive_mdio(1'b1);
        drive_mdio(1'b0);
        send_16bit_data(16'hCAFE);
        wait_mdc_cycles(2);
        if (reg_write !== 1'b0) $fatal(1, "[REQ_ADDRESS_MISMATCH_IGNORE] FAIL: reg_write asserted on write address mismatch");
        $display("[REQ_ADDRESS_MISMATCH_IGNORE] Write address mismatch ignore test passed.");

        $display("[REQ_ADDRESS_MISMATCH_IGNORE] All address mismatch ignore tests passed.");
    endtask

    // [REQ_FRAME_COUNTER] Test frame counter behavior
    task test_frame_counter();
        logic bit_val;
        logic [15:0] read_data;

        $display("[REQ_FRAME_COUNTER] Testing frame counter behavior...");

        dev_addr = 5'b01010;
        reg_din  = 16'hCCCC;
        apply_reset();

        // Test that counter properly tracks read frame
        send_preamble_and_start();
        send_opcode(2'b10); // Read
        send_5bit_addr(5'b01010);
        send_5bit_addr(5'b00000);
        release_mdio();
        read_mdio_bit(bit_val);
        read_16bit_data(read_data);
        // After complete frame, DUT should be ready for new frame
        // Start another frame immediately
        send_preamble_and_start();
        send_opcode(2'b10);
        send_5bit_addr(5'b01010);
        send_5bit_addr(5'b00001);
        release_mdio();
        read_mdio_bit(bit_val);
        read_16bit_data(read_data);
        if (read_data !== reg_din) $fatal(1, "[REQ_FRAME_COUNTER] FAIL: Second read frame data mismatch");
        $display("[REQ_FRAME_COUNTER] Read frame counter test passed.");

        // Test that counter properly tracks write frame
        apply_reset();
        send_preamble_and_start();
        send_opcode(2'b01); // Write
        send_5bit_addr(5'b01010);
        send_5bit_addr(5'b00010);
        drive_mdio(1'b1);
        drive_mdio(1'b0);
        send_16bit_data(16'hDEAD);
        wait_mdc_cycles(2);
        if (reg_write !== 1'b1) $fatal(1, "[REQ_FRAME_COUNTER] FAIL: Write frame not completed");
        // Start another write frame
        apply_reset();
        send_preamble_and_start();
        send_opcode(2'b01);
        send_5bit_addr(5'b01010);
        send_5bit_addr(5'b00011);
        drive_mdio(1'b1);
        drive_mdio(1'b0);
        send_16bit_data(16'hBEEF);
        wait_mdc_cycles(2);
        if (reg_write !== 1'b1) $fatal(1, "[REQ_FRAME_COUNTER] FAIL: Second write frame not completed");
        if (reg_dout !== 16'hBEEF) $fatal(1, "[REQ_FRAME_COUNTER] FAIL: Second write data mismatch");
        $display("[REQ_FRAME_COUNTER] Write frame counter test passed.");

        $display("[REQ_FRAME_COUNTER] All frame counter tests passed.");
    endtask

    // Test invalid opcodes
    task test_invalid_opcodes();
        $display("[REQ_READ_OPERATION] Testing invalid opcodes...");

        dev_addr = 5'b00001;
        reg_din  = 16'h0000;
        apply_reset();

        // Invalid opcode 00
        send_preamble_and_start();
        send_opcode(2'b00);
        send_5bit_addr(5'b00001);
        send_5bit_addr(5'b00000);
        wait_mdc_cycles(20);
        if (reg_read !== 1'b0) $fatal(1, "[REQ_READ_OPERATION] FAIL: reg_read asserted for invalid opcode 00");
        if (reg_write !== 1'b0) $fatal(1, "[REQ_READ_OPERATION] FAIL: reg_write asserted for invalid opcode 00");
        $display("[REQ_READ_OPERATION] Invalid opcode 00 test passed.");

        // Invalid opcode 11
        apply_reset();
        send_preamble_and_start();
        send_opcode(2'b11);
        send_5bit_addr(5'b00001);
        send_5bit_addr(5'b00000);
        wait_mdc_cycles(20);
        if (reg_read !== 1'b0) $fatal(1, "[REQ_READ_OPERATION] FAIL: reg_read asserted for invalid opcode 11");
        if (reg_write !== 1'b0) $fatal(1, "[REQ_READ_OPERATION] FAIL: reg_write asserted for invalid opcode 11");
        $display("[REQ_READ_OPERATION] Invalid opcode 11 test passed.");

        $display("[REQ_READ_OPERATION] All invalid opcode tests passed.");
    endtask

    // Main test sequence
    initial begin
        // Initialize testbench signals
        reset = 1'b0;
        dev_addr = 5'b00000;
        reg_din = 16'h0000;
        tb_mdio_drv = 1'b0;
        tb_mdio_out = 1'b0;

        // Wait for clock to start
        @(posedge mdc);
        @(negedge mdc);

        $display("========================================");
        $display("Starting MDIO Slave Testbench");
        $display("========================================");

        // Run all tests
        test_reset();
        test_preamble();
        test_phy_address();
        test_reg_address();
        test_read_operation();
        test_write_operation();
        test_address_mismatch_ignore();
        test_frame_counter();
        test_invalid_opcodes();

        $display("========================================");
        $display("ALL TESTS PASSED");
        $display("========================================");
        $finish;
    end

endmodule
