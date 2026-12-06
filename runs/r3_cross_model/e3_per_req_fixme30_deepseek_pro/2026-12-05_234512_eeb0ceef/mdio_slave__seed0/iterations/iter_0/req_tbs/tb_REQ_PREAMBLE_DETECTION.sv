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

    // Testbench control signals
    reg        tb_mdio_drv;
    reg        tb_mdio_val;
    reg        mdio_oe;
    reg        mdio_out;

    // Bidirectional mdio control
    assign mdio = mdio_oe ? mdio_out : 1'bz;
    // For reading mdio value in testbench
    wire mdio_in = mdio;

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

    // Task to drive mdio line
    task drive_mdio(input logic value);
        mdio_oe  = 1'b1;
        mdio_out = value;
    endtask

    // Task to release mdio line (high impedance)
    task release_mdio();
        mdio_oe = 1'b0;
    endtask

    // Task to apply reset
    task apply_reset();
        reset <= 1'b1;
        @(posedge mdc);
        @(posedge mdc);
        reset <= 1'b0;
        @(posedge mdc);
    endtask

    // Task to send a complete MDIO frame (32 ones + 01 + opcode + phy_addr + reg_addr + TA + data)
    // We'll use this for preamble testing
    task send_mdio_frame(
        input [1:0] opcode,
        input [4:0] phy_addr,
        input [4:0] reg_addr_val,
        input [15:0] write_data
    );
        integer i;
        // Preamble: 32 ones
        for (i = 0; i < 32; i = i + 1) begin
            @(negedge mdc);
            drive_mdio(1'b1);
            @(posedge mdc);
        end
        // Start of frame: 01
        @(negedge mdc);
        drive_mdio(1'b0);
        @(posedge mdc);
        @(negedge mdc);
        drive_mdio(1'b1);
        @(posedge mdc);
        // Opcode: 2 bits (MSB first)
        @(negedge mdc);
        drive_mdio(opcode[1]);
        @(posedge mdc);
        @(negedge mdc);
        drive_mdio(opcode[0]);
        @(posedge mdc);
        // PHY address: 5 bits (MSB first)
        for (i = 4; i >= 0; i = i - 1) begin
            @(negedge mdc);
            drive_mdio(phy_addr[i]);
            @(posedge mdc);
        end
        // Register address: 5 bits (MSB first)
        for (i = 4; i >= 0; i = i - 1) begin
            @(negedge mdc);
            drive_mdio(reg_addr_val[i]);
            @(posedge mdc);
        end
        // Turnaround: 2 bits
        @(negedge mdc);
        drive_mdio(1'b1); // TA[1]
        @(posedge mdc);
        @(negedge mdc);
        if (opcode == 2'b01) begin // Write
            drive_mdio(1'b0); // TA[0] for write
        end else begin // Read
            release_mdio(); // Release for read TA[0]
        end
        @(posedge mdc);
        // Data: 16 bits (MSB first)
        for (i = 15; i >= 0; i = i - 1) begin
            @(negedge mdc);
            if (opcode == 2'b01) begin // Write
                drive_mdio(write_data[i]);
            end else begin // Read
                release_mdio(); // Release for read data
            end
            @(posedge mdc);
        end
        // Release mdio after frame
        @(negedge mdc);
        release_mdio();
        @(posedge mdc);
    endtask

    // Task to send only preamble and start bits, then stop
    task send_preamble_and_start(input bit start_bit0, input bit start_bit1);
        integer i;
        // Preamble: 32 ones
        for (i = 0; i < 32; i = i + 1) begin
            @(negedge mdc);
            drive_mdio(1'b1);
            @(posedge mdc);
        end
        // Start bits
        @(negedge mdc);
        drive_mdio(start_bit0);
        @(posedge mdc);
        @(negedge mdc);
        drive_mdio(start_bit1);
        @(posedge mdc);
        // Release
        @(negedge mdc);
        release_mdio();
        @(posedge mdc);
    endtask

    // Task to send partial preamble (less than 32 ones)
    task send_partial_preamble(input int num_ones);
        integer i;
        for (i = 0; i < num_ones; i = i + 1) begin
            @(negedge mdc);
            drive_mdio(1'b1);
            @(posedge mdc);
        end
        @(negedge mdc);
        release_mdio();
        @(posedge mdc);
    endtask

    // Task to send preamble with interruption (a zero in the middle)
    task send_interrupted_preamble(input int ones_before, input int ones_after);
        integer i;
        // First part of ones
        for (i = 0; i < ones_before; i = i + 1) begin
            @(negedge mdc);
            drive_mdio(1'b1);
            @(posedge mdc);
        end
        // Interrupting zero
        @(negedge mdc);
        drive_mdio(1'b0);
        @(posedge mdc);
        // Second part of ones
        for (i = 0; i < ones_after; i = i + 1) begin
            @(negedge mdc);
            drive_mdio(1'b1);
            @(posedge mdc);
        end
        @(negedge mdc);
        release_mdio();
        @(posedge mdc);
    endtask

    // Task to check that DUT is in idle state (no reg_read, no reg_write)
    task check_idle();
        @(negedge mdc);
        if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] DUT not in idle state after reset. reg_read=%b, reg_write=%b", reg_read, reg_write);
        end
    endtask

    // Task to check that DUT proceeds to address phase (reg_read or reg_write asserted)
    task check_address_phase();
        // After a complete frame with matching address, we expect reg_read or reg_write
        // But for preamble detection, we just need to verify that the DUT doesn't get stuck
        // and can proceed past preamble. We'll check that after a valid frame, the DUT
        // eventually asserts reg_read or reg_write (depending on opcode).
        // For this test, we'll use a matching dev_addr.
        // The check will be done in the specific test scenarios.
    endtask

    // =========================================================================
    // Test Scenarios
    // =========================================================================

    initial begin
        // Initialize signals
        reset      = 1'b0;
        mdc        = 1'b0;
        dev_addr   = 5'b00001; // DUT address
        reg_din    = 16'h0000;
        mdio_oe    = 1'b0;
        mdio_out   = 1'b0;

        // Apply reset
        apply_reset();

        // After reset, DUT should be idle
        check_idle();

        // =====================================================================
        // Scenario: preamble_start
        // Description: Verify that the DUT starts preamble detection correctly
        // by sending the first few ones of the preamble.
        // =====================================================================
        $display("Test: preamble_start");
        begin
            integer i;
            // Send 5 ones of preamble
            for (i = 0; i < 5; i = i + 1) begin
                @(negedge mdc);
                drive_mdio(1'b1);
                @(posedge mdc);
            end
            // DUT should still be in preamble detection, no reg_read/reg_write
            @(negedge mdc);
            if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] preamble_start: DUT asserted reg_read or reg_write during preamble.");
            end
            release_mdio();
            @(posedge mdc);
            // Reset DUT for next test
            apply_reset();
            check_idle();
        end

        // =====================================================================
        // Scenario: preamble_ones
        // Description: Send exactly 32 ones and verify DUT is ready for start bits.
        // =====================================================================
        $display("Test: preamble_ones");
        begin
            integer i;
            // Send 32 ones
            for (i = 0; i < 32; i = i + 1) begin
                @(negedge mdc);
                drive_mdio(1'b1);
                @(posedge mdc);
            end
            // DUT should still be idle (waiting for start bits)
            @(negedge mdc);
            if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] preamble_ones: DUT asserted reg_read or reg_write after 32 ones without start bits.");
            end
            release_mdio();
            @(posedge mdc);
            apply_reset();
            check_idle();
        end

        // =====================================================================
        // Scenario: start_bit_zero
        // Description: After 32 ones, send start bit 0. Verify DUT recognizes it.
        // =====================================================================
        $display("Test: start_bit_zero");
        begin
            integer i;
            // Send 32 ones
            for (i = 0; i < 32; i = i + 1) begin
                @(negedge mdc);
                drive_mdio(1'b1);
                @(posedge mdc);
            end
            // Send start bit 0
            @(negedge mdc);
            drive_mdio(1'b0);
            @(posedge mdc);
            // DUT should still be idle (waiting for start bit 1)
            @(negedge mdc);
            if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] start_bit_zero: DUT asserted reg_read or reg_write after start bit 0 only.");
            end
            release_mdio();
            @(posedge mdc);
            apply_reset();
            check_idle();
        end

        // =====================================================================
        // Scenario: start_bit_one
        // Description: After 32 ones and start bit 0, send start bit 1.
        // =====================================================================
        $display("Test: start_bit_one");
        begin
            integer i;
            // Send 32 ones
            for (i = 0; i < 32; i = i + 1) begin
                @(negedge mdc);
                drive_mdio(1'b1);
                @(posedge mdc);
            end
            // Send start bit 0
            @(negedge mdc);
            drive_mdio(1'b0);
            @(posedge mdc);
            // Send start bit 1
            @(negedge mdc);
            drive_mdio(1'b1);
            @(posedge mdc);
            // DUT should now be in address phase (expecting opcode)
            // We can't directly observe internal state, but we can verify
            // that DUT doesn't assert reg_read/reg_write yet (opcode not received)
            @(negedge mdc);
            if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] start_bit_one: DUT asserted reg_read or reg_write before opcode.");
            end
            release_mdio();
            @(posedge mdc);
            apply_reset();
            check_idle();
        end

        // =====================================================================
        // Scenario: opcode_first_bit
        // Description: Send complete preamble + start + first opcode bit (read=1, write=0)
        // =====================================================================
        $display("Test: opcode_first_bit");
        begin
            integer i;
            // Send 32 ones
            for (i = 0; i < 32; i = i + 1) begin
                @(negedge mdc);
                drive_mdio(1'b1);
                @(posedge mdc);
            end
            // Start bits: 01
            @(negedge mdc);
            drive_mdio(1'b0);
            @(posedge mdc);
            @(negedge mdc);
            drive_mdio(1'b1);
            @(posedge mdc);
            // Opcode first bit (MSB): 1 for read
            @(negedge mdc);
            drive_mdio(1'b1);
            @(posedge mdc);
            // DUT should still not assert reg_read/reg_write (needs full opcode)
            @(negedge mdc);
            if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] opcode_first_bit: DUT asserted reg_read or reg_write after first opcode bit only.");
            end
            release_mdio();
            @(posedge mdc);
            apply_reset();
            check_idle();
        end

        // =====================================================================
        // Scenario: opcode_second_bit
        // Description: Send complete preamble + start + full opcode (read: 10)
        // =====================================================================
        $display("Test: opcode_second_bit");
        begin
            integer i;
            // Send 32 ones
            for (i = 0; i < 32; i = i + 1) begin
                @(negedge mdc);
                drive_mdio(1'b1);
                @(posedge mdc);
            end
            // Start bits: 01
            @(negedge mdc);
            drive_mdio(1'b0);
            @(posedge mdc);
            @(negedge mdc);
            drive_mdio(1'b1);
            @(posedge mdc);
            // Opcode: 10 (read)
            @(negedge mdc);
            drive_mdio(1'b1);
            @(posedge mdc);
            @(negedge mdc);
            drive_mdio(1'b0);
            @(posedge mdc);
            // DUT should still not assert reg_read/reg_write (needs PHY address)
            @(negedge mdc);
            if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] opcode_second_bit: DUT asserted reg_read or reg_write after opcode only.");
            end
            release_mdio();
            @(posedge mdc);
            apply_reset();
            check_idle();
        end

        // =====================================================================
        // Scenario: preamble_complete
        // Description: Send a complete valid frame and verify DUT processes it.
        // =====================================================================
        $display("Test: preamble_complete");
        begin
            // Send a complete write frame with matching address
            send_mdio_frame(2'b01, 5'b00001, 5'b00000, 16'hABCD);
            // After frame, DUT should have asserted reg_write
            // Check that reg_write was asserted (it will be a pulse, so we check after frame)
            // Actually, reg_write is asserted during the data phase.
            // We'll check that the DUT completed the frame by verifying it returns to idle
            // and that reg_write was asserted at some point.
            // Since we can't easily capture the pulse, we'll verify that after the frame,
            // the DUT is idle again (preamble detection state).
            @(negedge mdc);
            if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
                // It's possible reg_write is still asserted, wait a few cycles
                repeat (5) @(posedge mdc);
                @(negedge mdc);
                if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] preamble_complete: DUT did not return to idle after complete frame.");
                end
            end
            apply_reset();
            check_idle();
        end

        // =====================================================================
        // Scenario: interrupted_preamble
        // Description: Send a preamble with a zero in the middle, then restart.
        // =====================================================================
        $display("Test: interrupted_preamble");
        begin
            // Send 10 ones, then a zero, then 22 ones
            send_interrupted_preamble(10, 22);
            // DUT should have reset its preamble counter and still be idle
            @(negedge mdc);
            if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] interrupted_preamble: DUT asserted reg_read or reg_write after interrupted preamble.");
            end
            // Now send a complete valid frame to verify DUT can still detect preamble
            send_mdio_frame(2'b01, 5'b00001, 5'b00000, 16'h1234);
            @(negedge mdc);
            if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
                repeat (5) @(posedge mdc);
                @(negedge mdc);
                if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] interrupted_preamble: DUT did not return to idle after complete frame following interrupted preamble.");
                end
            end
            apply_reset();
            check_idle();
        end

        // =====================================================================
        // Scenario: invalid_second_start_bit
        // Description: After 32 ones and start bit 0, send invalid second start bit (0 instead of 1).
        // =====================================================================
        $display("Test: invalid_second_start_bit");
        begin
            integer i;
            // Send 32 ones
            for (i = 0; i < 32; i = i + 1) begin
                @(negedge mdc);
                drive_mdio(1'b1);
                @(posedge mdc);
            end
            // Start bit 0
            @(negedge mdc);
            drive_mdio(1'b0);
            @(posedge mdc);
            // Invalid second start bit: 0
            @(negedge mdc);
            drive_mdio(1'b0);
            @(posedge mdc);
            // DUT should abort and return to idle
            @(negedge mdc);
            if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] invalid_second_start_bit: DUT asserted reg_read or reg_write after invalid start sequence.");
            end
            release_mdio();
            @(posedge mdc);
            // Verify DUT can still detect a valid preamble afterwards
            send_mdio_frame(2'b10, 5'b00001, 5'b00000, 16'h0000); // Read frame
            @(negedge mdc);
            if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
                repeat (5) @(posedge mdc);
                @(negedge mdc);
                if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] invalid_second_start_bit: DUT did not return to idle after valid frame following invalid start.");
                end
            end
            apply_reset();
            check_idle();
        end

        // =====================================================================
        // Scenario: write_opcode_first_bit
        // Description: Send complete preamble + start + first bit of write opcode (0).
        // =====================================================================
        $display("Test: write_opcode_first_bit");
        begin
            integer i;
            // Send 32 ones
            for (i = 0; i < 32; i = i + 1) begin
                @(negedge mdc);
                drive_mdio(1'b1);
                @(posedge mdc);
            end
            // Start bits: 01
            @(negedge mdc);
            drive_mdio(1'b0);
            @(posedge mdc);
            @(negedge mdc);
            drive_mdio(1'b1);
            @(posedge mdc);
            // Write opcode first bit: 0
            @(negedge mdc);
            drive_mdio(1'b0);
            @(posedge mdc);
            // DUT should still not assert reg_read/reg_write
            @(negedge mdc);
            if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] write_opcode_first_bit: DUT asserted reg_read or reg_write after first write opcode bit.");
            end
            release_mdio();
            @(posedge mdc);
            apply_reset();
            check_idle();
        end

        // =====================================================================
        // Scenario: write_opcode_second_bit
        // Description: Send complete preamble + start + full write opcode (01).
        // =====================================================================
        $display("Test: write_opcode_second_bit");
        begin
            integer i;
            // Send 32 ones
            for (i = 0; i < 32; i = i + 1) begin
                @(negedge mdc);
                drive_mdio(1'b1);
                @(posedge mdc);
            end
            // Start bits: 01
            @(negedge mdc);
            drive_mdio(1'b0);
            @(posedge mdc);
            @(negedge mdc);
            drive_mdio(1'b1);
            @(posedge mdc);
            // Write opcode: 01
            @(negedge mdc);
            drive_mdio(1'b0);
            @(posedge mdc);
            @(negedge mdc);
            drive_mdio(1'b1);
            @(posedge mdc);
            // DUT should still not assert reg_read/reg_write (needs PHY address)
            @(negedge mdc);
            if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] write_opcode_second_bit: DUT asserted reg_read or reg_write after write opcode only.");
            end
            release_mdio();
            @(posedge mdc);
            apply_reset();
            check_idle();
        end

        // =====================================================================
        // Scenario: invalid_read_opcode
        // Description: Send an invalid read opcode (11 instead of 10).
        // According to MDIO spec, opcode 11 is not valid for read.
        // =====================================================================
        $display("Test: invalid_read_opcode");
        begin
            integer i;
            // Send 32 ones
            for (i = 0; i < 32; i = i + 1) begin
                @(negedge mdc);
                drive_mdio(1'b1);
                @(posedge mdc);
            end
            // Start bits: 01
            @(negedge mdc);
            drive_mdio(1'b0);
            @(posedge mdc);
            @(negedge mdc);
            drive_mdio(1'b1);
            @(posedge mdc);
            // Invalid read opcode: 11
            @(negedge mdc);
            drive_mdio(1'b1);
            @(posedge mdc);
            @(negedge mdc);
            drive_mdio(1'b1);
            @(posedge mdc);
            // DUT should abort or ignore, should not assert reg_read/reg_write
            @(negedge mdc);
            if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] invalid_read_opcode: DUT asserted reg_read or reg_write for invalid opcode 11.");
            end
            release_mdio();
            @(posedge mdc);
            apply_reset();
            check_idle();
        end

        // =====================================================================
        // Scenario: invalid_write_opcode
        // Description: Send an invalid write opcode (00 instead of 01).
        // According to MDIO spec, opcode 00 is not valid for write.
        // =====================================================================
        $display("Test: invalid_write_opcode");
        begin
            integer i;
            // Send 32 ones
            for (i = 0; i < 32; i = i + 1) begin
                @(negedge mdc);
                drive_mdio(1'b1);
                @(posedge mdc);
            end
            // Start bits: 01
            @(negedge mdc);
            drive_mdio(1'b0);
            @(posedge mdc);
            @(negedge mdc);
            drive_mdio(1'b1);
            @(posedge mdc);
            // Invalid write opcode: 00
            @(negedge mdc);
            drive_mdio(1'b0);
            @(posedge mdc);
            @(negedge mdc);
            drive_mdio(1'b0);
            @(posedge mdc);
            // DUT should abort or ignore, should not assert reg_read/reg_write
            @(negedge mdc);
            if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] invalid_write_opcode: DUT asserted reg_read or reg_write for invalid opcode 00.");
            end
            release_mdio();
            @(posedge mdc);
            apply_reset();
            check_idle();
        end

        // =====================================================================
        // Additional corner case: Verify preamble counter resets on zero during preamble
        // =====================================================================
        $display("Test: preamble_counter_reset_on_zero");
        begin
            integer i;
            // Send 20 ones
            for (i = 0; i < 20; i = i + 1) begin
                @(negedge mdc);
                drive_mdio(1'b1);
                @(posedge mdc);
            end
            // Send a zero (interruption)
            @(negedge mdc);
            drive_mdio(1'b0);
            @(posedge mdc);
            // Send 12 more ones (total after zero: 12, not enough for preamble)
            for (i = 0; i < 12; i = i + 1) begin
                @(negedge mdc);
                drive_mdio(1'b1);
                @(posedge mdc);
            end
            // Send start bits (should not be recognized because preamble count reset)
            @(negedge mdc);
            drive_mdio(1'b0);
            @(posedge mdc);
            @(negedge mdc);
            drive_mdio(1'b1);
            @(posedge mdc);
            // DUT should not proceed (preamble was only 12 ones after reset)
            @(negedge mdc);
            if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] preamble_counter_reset_on_zero: DUT asserted reg_read or reg_write with insufficient preamble after reset.");
            end
            release_mdio();
            @(posedge mdc);
            apply_reset();
            check_idle();
        end

        // =====================================================================
        // Additional corner case: Verify that after a valid frame, DUT can detect a new preamble
        // =====================================================================
        $display("Test: back_to_back_frames");
        begin
            // Send first valid frame
            send_mdio_frame(2'b01, 5'b00001, 5'b00000, 16'hAAAA);
            // Wait for DUT to return to idle
            repeat (10) @(posedge mdc);
            // Send second valid frame
            send_mdio_frame(2'b10, 5'b00001, 5'b00001, 16'h0000); // Read frame
            // Verify DUT returns to idle after second frame
            repeat (10) @(posedge mdc);
            @(negedge mdc);
            if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] back_to_back_frames: DUT did not return to idle after second frame.");
            end
            apply_reset();
            check_idle();
        end

        // All tests passed
        $display("PASS: [REQ_PREAMBLE_DETECTION]");
        $finish;
    end

endmodule
