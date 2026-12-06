`timescale 1ns / 1ps

module tb_REQ_PREAMBLE_DETECTION;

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

    // Testbench control signals for mdio bidirectional line
    reg        mdio_drive;
    reg        mdio_out;
    wire       mdio_in;

    assign mdio = mdio_drive ? mdio_out : 1'bz;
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

    // Clock generation: 10ns period (5ns high, 5ns low)
    always #5 mdc = ~mdc;

    // Task to drive a single bit on MDIO
    // Drive on negedge so data is stable before posedge sampling edge
    task drive_mdio_bit(input bit val);
    begin
        @(negedge mdc);
        mdio_drive = 1'b1;
        mdio_out  = val;
    end
    endtask

    // Task to release MDIO (high-Z)
    task release_mdio();
    begin
        @(negedge mdc);
        mdio_drive = 1'b0;
    end
    endtask

    // Task to apply reset
    task apply_reset();
    begin
        @(negedge mdc);
        reset <= 1'b1;
        mdio_drive <= 1'b0;
        @(negedge mdc);
        reset <= 1'b0;
    end
    endtask

    // Task to send a complete MDIO frame and check operation
    // op: 2'b10 = read, 2'b01 = write
    // For write: checks reg_write is asserted during data phase
    // For read: checks reg_read is asserted during data phase
    task send_mdio_frame_and_check(
        input [1:0] op,
        input [4:0] phy_addr,
        input [4:0] reg_addr_val,
        input [15:0] write_data
    );
        integer i;
        reg operation_detected;
    begin
        operation_detected = 1'b0;

        // Preamble: 32 ones
        for (i = 0; i < 32; i = i + 1) begin
            drive_mdio_bit(1'b1);
        end
        // Start of frame: 01
        drive_mdio_bit(1'b0);
        drive_mdio_bit(1'b1);
        // Opcode: 2 bits
        drive_mdio_bit(op[1]);
        drive_mdio_bit(op[0]);
        // PHY address: 5 bits, MSB first
        for (i = 4; i >= 0; i = i - 1) begin
            drive_mdio_bit(phy_addr[i]);
        end
        // Register address: 5 bits, MSB first
        for (i = 4; i >= 0; i = i - 1) begin
            drive_mdio_bit(reg_addr_val[i]);
        end
        // Turnaround: 2 bits
        if (op == 2'b01) begin // write
            drive_mdio_bit(1'b1);
            drive_mdio_bit(1'b0);
        end else begin // read
            // Release for TA bits (slave will drive)
            release_mdio();
            release_mdio();
        end
        // Data: 16 bits, MSB first
        if (op == 2'b01) begin // write
            for (i = 15; i >= 0; i = i - 1) begin
                drive_mdio_bit(write_data[i]);
            end
        end else begin // read
            // For read, release and let slave drive
            for (i = 0; i < 16; i = i + 1) begin
                release_mdio();
            end
        end
        // Release MDIO after frame
        release_mdio();

        // Wait a few cycles for DUT to process, then check operation flags
        repeat(3) @(negedge mdc);

        // Check operation was detected
        if (op == 2'b01) begin
            if (reg_write !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Write operation not detected. reg_write was never asserted.");
            end
        end else begin
            if (reg_read !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Read operation not detected. reg_read was never asserted.");
            end
        end
    end
    endtask

    // Task to send only preamble and start, then optionally more bits
    task send_preamble_and_start();
        integer i;
    begin
        // 32 ones
        for (i = 0; i < 32; i = i + 1) begin
            drive_mdio_bit(1'b1);
        end
        // start: 01
        drive_mdio_bit(1'b0);
        drive_mdio_bit(1'b1);
    end
    endtask

    // Task to send N ones on MDIO
    task send_ones(input integer n);
        integer i;
    begin
        for (i = 0; i < n; i = i + 1) begin
            drive_mdio_bit(1'b1);
        end
    end
    endtask

    // Task to send a single zero
    task send_zero();
    begin
        drive_mdio_bit(1'b0);
    end
    endtask

    // Task to send a single one
    task send_one();
    begin
        drive_mdio_bit(1'b1);
    end
    endtask

    // Task to check that DUT is in idle state (no reg_read, reg_write asserted)
    task check_idle();
    begin
        @(negedge mdc);
        if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] DUT not in idle state after reset or incomplete frame. reg_read=%b, reg_write=%b", reg_read, reg_write);
        end
    end
    endtask

    // Task to check that DUT does NOT proceed to address phase (remains idle)
    // This checks after sending an invalid frame that no operation is detected
    task check_no_operation_during_frame(
        input [4:0] phy_addr,
        input [4:0] reg_addr_val
    );
        integer i;
    begin
        // Send remaining frame bits after preamble+start+opcode (already sent by caller)
        // PHY address: 5 bits
        for (i = 4; i >= 0; i = i - 1) begin
            drive_mdio_bit(phy_addr[i]);
        end
        // Register address: 5 bits
        for (i = 4; i >= 0; i = i - 1) begin
            drive_mdio_bit(reg_addr_val[i]);
        end
        // TA: write TA
        drive_mdio_bit(1'b1);
        drive_mdio_bit(1'b0);
        // Data: 16 bits
        for (i = 15; i >= 0; i = i - 1) begin
            drive_mdio_bit(1'b0);
        end
        release_mdio();

        // Wait a few cycles then check no operation
        repeat(3) @(negedge mdc);

        if (reg_read === 1'b1 || reg_write === 1'b1) begin
            $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Unexpected operation detected during invalid frame. reg_read=%b, reg_write=%b", reg_read, reg_write);
        end
    end
    endtask

    // Task to complete a write frame after preamble+start+opcode and check operation
    task complete_write_frame_and_check(
        input [4:0] phy_addr,
        input [4:0] reg_addr_val
    );
        integer i;
    begin
        // PHY address: 5 bits
        for (i = 4; i >= 0; i = i - 1) begin
            drive_mdio_bit(phy_addr[i]);
        end
        // Register address: 5 bits
        for (i = 4; i >= 0; i = i - 1) begin
            drive_mdio_bit(reg_addr_val[i]);
        end
        // TA: write TA
        drive_mdio_bit(1'b1);
        drive_mdio_bit(1'b0);
        // Data: 16 bits
        for (i = 15; i >= 0; i = i - 1) begin
            drive_mdio_bit(1'b0);
        end
        release_mdio();

        // Wait and check
        repeat(3) @(negedge mdc);
        if (reg_write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Write operation not detected. reg_write was never asserted.");
        end
    end
    endtask

    // Task to complete a read frame after preamble+start+opcode and check operation
    task complete_read_frame_and_check(
        input [4:0] phy_addr,
        input [4:0] reg_addr_val
    );
        integer i;
    begin
        // PHY address: 5 bits
        for (i = 4; i >= 0; i = i - 1) begin
            drive_mdio_bit(phy_addr[i]);
        end
        // Register address: 5 bits
        for (i = 4; i >= 0; i = i - 1) begin
            drive_mdio_bit(reg_addr_val[i]);
        end
        // TA: release for read
        release_mdio();
        release_mdio();
        // Data: release 16 bits
        for (i = 0; i < 16; i = i + 1) begin
            release_mdio();
        end
        release_mdio();

        // Wait and check
        repeat(3) @(negedge mdc);
        if (reg_read !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Read operation not detected. reg_read was never asserted.");
        end
    end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        mdc = 1'b0;
        reset = 1'b0;
        dev_addr = 5'b00001; // DUT address
        reg_din = 16'h0000;
        mdio_drive = 1'b0;
        mdio_out = 1'b0;

        // Apply reset
        apply_reset();
        check_idle();

        // ============================================
        // Scenario: preamble_start
        // Description: Verify that after reset, the module is ready to detect preamble.
        // We'll send a complete frame and check operation.
        // ============================================
        $display("Test: preamble_start");
        send_mdio_frame_and_check(2'b01, dev_addr, 5'b00000, 16'h1234); // write op
        // Reset again to clear state
        apply_reset();
        check_idle();

        // =============================================
        // Scenario: preamble_ones
        // Description: Send 32 ones (preamble) and verify module tracks them.
        // =============================================
        $display("Test: preamble_ones");
        send_preamble_and_start();
        // Continue with opcode and rest of frame
        // opcode: write (01)
        drive_mdio_bit(1'b0); // op[1]
        drive_mdio_bit(1'b1); // op[0]
        complete_write_frame_and_check(dev_addr, 5'b00000);
        apply_reset();
        check_idle();

        // ============================================
        // Scenario: start_bit_zero
        // Description: Verify detection of start bit zero after preamble.
        // ============================================
        $display("Test: start_bit_zero");
        send_ones(32);
        send_zero(); // start bit 0
        // Now send start bit 1 and rest
        send_one();
        // opcode write
        drive_mdio_bit(1'b0);
        drive_mdio_bit(1'b1);
        complete_write_frame_and_check(dev_addr, 5'b00000);
        apply_reset();
        check_idle();

        // =============================================
        // Scenario: start_bit_one
        // Description: Verify detection of second start bit (1) after first start bit (0).
        // =============================================
        $display("Test: start_bit_one");
        send_ones(32);
        send_zero();
        send_one();
        // opcode write
        drive_mdio_bit(1'b0);
        drive_mdio_bit(1'b1);
        complete_write_frame_and_check(dev_addr, 5'b00000);
        apply_reset();
        check_idle();

        // =============================================
        // Scenario: opcode_first_bit
        // Description: Verify detection of first opcode bit after start sequence.
        // =============================================
        $display("Test: opcode_first_bit");
        send_preamble_and_start();
        // opcode first bit = 0 (write)
        drive_mdio_bit(1'b0);
        // second bit = 1
        drive_mdio_bit(1'b1);
        complete_write_frame_and_check(dev_addr, 5'b00000);
        apply_reset();
        check_idle();

        // =============================================
        // Scenario: opcode_second_bit
        // Description: Verify detection of second opcode bit.
        // We'll send read opcode (10) and check reg_read.
        // =============================================
        $display("Test: opcode_second_bit");
        send_preamble_and_start();
        // opcode read = 10
        drive_mdio_bit(1'b1);
        drive_mdio_bit(1'b0);
        complete_read_frame_and_check(dev_addr, 5'b00000);
        apply_reset();
        check_idle();

        // ============================================
        // Scenario: preamble_complete
        // Description: Verify that after complete preamble and start, module proceeds to address phase.
        // ============================================
        $display("Test: preamble_complete");
        send_mdio_frame_and_check(2'b01, dev_addr, 5'b00000, 16'hABCD);
        apply_reset();
        check_idle();

        // ============================================
        // Scenario: interrupted_preamble
        // Description: Send less than 32 ones, then start pattern. Module should not proceed.
        // ============================================
        $display("Test: interrupted_preamble");
        send_ones(16); // only 16 ones
        // Now send start pattern 01
        send_zero();
        send_one();
        // Send opcode write
        drive_mdio_bit(1'b0);
        drive_mdio_bit(1'b1);
        // Complete frame and check no operation
        check_no_operation_during_frame(dev_addr, 5'b00000);
        apply_reset();
        check_idle();

        // ============================================
        // Scenario: invalid_second_start_bit
        // Description: After 32 ones and first start bit 0, send 0 instead of 1 for second start bit.
        // Module should not proceed.
        // ============================================
        $display("Test: invalid_second_start_bit");
        send_ones(32);
        send_zero(); // first start bit
        send_zero(); // invalid second start bit (should be 1)
        // Send opcode write
        drive_mdio_bit(1'b0);
        drive_mdio_bit(1'b1);
        // Complete frame and check no operation
        check_no_operation_during_frame(dev_addr, 5'b00000);
        apply_reset();
        check_idle();

        // ============================================
        // Scenario: write_opcode_first_bit
        // Description: Verify write opcode first bit (0) is detected correctly.
        // ============================================
        $display("Test: write_opcode_first_bit");
        send_preamble_and_start();
        // write opcode: 01
        drive_mdio_bit(1'b0); // first bit
        drive_mdio_bit(1'b1); // second bit
        complete_write_frame_and_check(dev_addr, 5'b00000);
        apply_reset();
        check_idle();

        // ============================================
        // Scenario: write_opcode_second_bit
        // Description: Verify write opcode second bit (1) is detected correctly.
        // ============================================
        $display("Test: write_opcode_second_bit");
        send_preamble_and_start();
        // write opcode: 01
        drive_mdio_bit(1'b0);
        drive_mdio_bit(1'b1); // second bit
        complete_write_frame_and_check(dev_addr, 5'b00000);
        apply_reset();
        check_idle();

        // ============================================
        // Scenario: invalid_read_opcode
        // Description: Send an invalid read opcode (00) and verify module does not proceed.
        // Valid read opcode is 10. 00 is invalid.
        // =============================================
        $display("Test: invalid_read_opcode");
        send_preamble_and_start();
        // opcode 00 (invalid)
        drive_mdio_bit(1'b0);
        drive_mdio_bit(1'b0);
        // Complete frame and check no operation
        check_no_operation_during_frame(dev_addr, 5'b00000);
        apply_reset();
        check_idle();

        // ============================================
        // Scenario: invalid_write_opcode
        // Description: Send an invalid write opcode (11) and verify module does not proceed.
        // Valid write opcode is 01. 11 is invalid.
        // ============================================
        $display("Test: invalid_write_opcode");
        send_preamble_and_start();
        // opcode 11 (invalid)
        drive_mdio_bit(1'b1);
        drive_mdio_bit(1'b1);
        // Complete frame and check no operation
        check_no_operation_during_frame(dev_addr, 5'b00000);
        apply_reset();
        check_idle();

        // All tests passed
        $display("PASS: [REQ_PREAMBLE_DETECTION]");
        $finish;
    end

endmodule
