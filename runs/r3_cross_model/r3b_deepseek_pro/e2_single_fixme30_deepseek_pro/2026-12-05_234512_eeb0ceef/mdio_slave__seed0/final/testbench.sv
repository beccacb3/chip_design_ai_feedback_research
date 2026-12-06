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
    wire       mdio_in;
    wire       mdio_out;

    // Bidirectional MDIO handling
    assign mdio = tb_mdio_drive ? tb_mdio_val : 1'bz;
    assign mdio_in  = mdio;
    assign mdio_out = mdio;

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

    // Clock generation: 2.5 MHz (400ns period)
    localparam CLK_PERIOD = 400;
    initial mdc = 1'b0;
    always #(CLK_PERIOD/2) mdc = ~mdc;

    // Helper tasks
    task automatic drive_mdio(input logic val);
        tb_mdio_drive = 1'b1;
        tb_mdio_val   = val;
    endtask

    task automatic release_mdio();
        tb_mdio_drive = 1'b0;
        tb_mdio_val   = 1'b0;
    endtask

    // Apply reset
    task automatic apply_reset();
        reset = 1'b1;
        release_mdio();
        @(posedge mdc);
        reset = 1'b0;
        @(posedge mdc);
    endtask

    // Send a complete MDIO frame (32 bits after preamble)
    // op: 2'b10 = read, 2'b01 = write
    // For read, after the last register address bit, release MDIO
    // and wait one cycle for DUT to enter turnaround state before sampling.
    task automatic send_frame(
        input [4:0] phy_addr,
        input [4:0] reg_addr_val,
        input [1:0] op,
        input [15:0] write_data,
        input        check_read,
        input [15:0] expected_read_data
    );
        integer i;
        reg [15:0] captured_read;

        // Preamble: 32 ones
        for (i = 0; i < 32; i++) begin
            drive_mdio(1'b1);
            @(posedge mdc);
        end

        // Start of frame: 01
        drive_mdio(1'b0);
        @(posedge mdc);
        drive_mdio(1'b1);
        @(posedge mdc);

        // Opcode: 2 bits
        drive_mdio(op[1]);
        @(posedge mdc);
        drive_mdio(op[0]);
        @(posedge mdc);

        // PHY address: 5 bits, MSB first
        for (i = 4; i >= 0; i--) begin
            drive_mdio(phy_addr[i]);
            @(posedge mdc);
        end

        // Register address: 5 bits, MSB first
        for (i = 4; i >= 0; i--) begin
            drive_mdio(reg_addr_val[i]);
            @(posedge mdc);
        end

        // Turnaround: 2 bits
        if (op == 2'b10) begin
            // Read: master releases MDIO at the start of the turnaround phase.
            // The DUT needs one cycle to enter turnaround state and drive the first bit.
            release_mdio();
            @(posedge mdc); // DUT samples release, transitions to turnaround state

            // Now DUT should be driving the first turnaround bit (0)
            @(posedge mdc); // Sample first turnaround bit after DUT has had a cycle to respond
            if (mdio_out !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] DUT did not drive 0 on first turnaround bit. Got %b", mdio_out);
            end

            // Data phase: 16 bits, MSB first (second turnaround bit is first data bit)
            captured_read = 0;
            for (i = 15; i >= 0; i--) begin
                @(posedge mdc); // Sample data bit
                captured_read[i] = mdio_out;
            end

            if (check_read) begin
                if (captured_read !== expected_read_data) begin
                    $fatal(1, "FAIL: [REQ_READ_OPERATION] Read data mismatch. Expected 0x%04h, got 0x%04h",
                           expected_read_data, captured_read);
                end
            end
        end else begin
            // Write: master drives 10
            drive_mdio(1'b1);
            @(posedge mdc);
            drive_mdio(1'b0);
            @(posedge mdc);

            // Data: 16 bits, MSB first
            for (i = 15; i >= 0; i--) begin
                drive_mdio(write_data[i]);
                @(posedge mdc);
            end
        end

        // Release MDIO after frame
        release_mdio();
        @(posedge mdc);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        tb_mdio_drive = 1'b0;
        tb_mdio_val   = 1'b0;
        dev_addr      = 5'b00000;
        reg_din       = 16'h0000;
        reset         = 1'b0;

        // Apply initial reset
        apply_reset();

        // ============================================
        // [REQ_RESET] Reset tests
        // ============================================
        $display("Running [REQ_RESET] tests...");

        // Test 1: reset_active
        if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] After reset, reg_read or reg_write asserted");
        end

        // Test 2: reset_active_mdio_high
        drive_mdio(1'b1);
        apply_reset();
        if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] After reset with MDIO high, outputs not cleared");
        end

        // Test 3: reset_active_mdio_low
        drive_mdio(1'b0);
        apply_reset();
        if (reg_read !== 1'b0 || reg_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] After reset with MDIO low, outputs not cleared");
        end
        release_mdio();

        // ============================================
        // [REQ_PREAMBLE_DETECTION] Preamble tests
        // ============================================
        $display("Running [REQ_PREAMBLE_DETECTION] tests...");

        // Test: preamble_start - send 32 ones and start pattern, verify module proceeds
        dev_addr = 5'b00001;
        reg_din  = 16'hABCD;
        send_frame(5'b00001, 5'b00000, 2'b10, 16'h0000, 1, 16'hABCD);

        // Test: interrupted_preamble - send less than 32 ones, then start pattern
        apply_reset();
        dev_addr = 5'b00001;
        reg_din  = 16'h1234;
        begin
            integer i;
            for (i = 0; i < 20; i++) begin
                drive_mdio(1'b1);
                @(posedge mdc);
            end
            // Now send start pattern
            drive_mdio(1'b0);
            @(posedge mdc);
            drive_mdio(1'b1);
            @(posedge mdc);
            // Send opcode for read
            drive_mdio(1'b1);
            @(posedge mdc);
            drive_mdio(1'b0);
            @(posedge mdc);
            // Send matching PHY addr
            for (i = 4; i >= 0; i--) begin
                drive_mdio(dev_addr[i]);
                @(posedge mdc);
            end
            // Send reg addr
            for (i = 4; i >= 0; i--) begin
                drive_mdio(1'b0);
                @(posedge mdc);
            end
            // Turnaround: release MDIO at start of turnaround
            release_mdio();
            @(posedge mdc); // DUT samples release
            @(posedge mdc); // TA bit 1 (DUT may or may not drive)
            @(posedge mdc); // TA bit 2 (first data bit)
            // Data phase: DUT should NOT drive because preamble was incomplete
            if (reg_read === 1'b1) begin
                $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] reg_read asserted after incomplete preamble");
            end
        end
        release_mdio();
        apply_reset();

        // Test: invalid_second_start_bit - after 32 ones, send 00 instead of 01
        begin
            integer i;
            for (i = 0; i < 32; i++) begin
                drive_mdio(1'b1);
                @(posedge mdc);
            end
            drive_mdio(1'b0);
            @(posedge mdc);
            drive_mdio(1'b0); // invalid second start bit
            @(posedge mdc);
            // Send opcode, phy addr, etc. - module should ignore
            drive_mdio(1'b1);
            @(posedge mdc);
            drive_mdio(1'b0);
            @(posedge mdc);
            for (i = 4; i >= 0; i--) begin
                drive_mdio(dev_addr[i]);
                @(posedge mdc);
            end
            for (i = 4; i >= 0; i--) begin
                drive_mdio(1'b0);
                @(posedge mdc);
            end
            release_mdio();
            @(posedge mdc);
            @(posedge mdc);
            if (reg_read === 1'b1 || reg_write === 1'b1) begin
                $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Operation started with invalid second start bit");
            end
        end
        release_mdio();
        apply_reset();

        // ============================================
        // [REQ_PHY_ADDRESS_CAPTURE] PHY address tests
        // ============================================
        $display("Running [REQ_PHY_ADDRESS_CAPTURE] tests...");

        // Test: read_address_match
        dev_addr = 5'b01010;
        reg_din  = 16'h55AA;
        send_frame(5'b01010, 5'b00000, 2'b10, 16'h0000, 1, 16'h55AA);

        // Test: read_address_mismatch
        apply_reset();
        dev_addr = 5'b01010;
        reg_din  = 16'hFFFF;
        send_frame(5'b10101, 5'b00000, 2'b10, 16'h0000, 0, 16'h0000);
        if (reg_read === 1'b1) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_read asserted on address mismatch");
        end

        // Test: write_address_match
        apply_reset();
        dev_addr = 5'b11100;
        send_frame(5'b11100, 5'b00001, 2'b01, 16'hBEEF, 0, 16'h0000);
        if (reg_write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write not asserted on write address match");
        end
        if (reg_dout !== 16'hBEEF) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Write data mismatch. Expected 0xBEEF, got 0x%04h", reg_dout);
        end

        // Test: write_address_mismatch
        apply_reset();
        dev_addr = 5'b11100;
        send_frame(5'b00011, 5'b00001, 2'b01, 16'hDEAD, 0, 16'h0000);
        if (reg_write === 1'b1) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_write asserted on write address mismatch");
        end

        // ============================================
        // [REQ_REG_ADDRESS_CAPTURE] Register address tests
        // ============================================
        $display("Running [REQ_REG_ADDRESS_CAPTURE] tests...");

        // Test: read_register_minimum
        apply_reset();
        dev_addr = 5'b00000;
        reg_din  = 16'h0001;
        send_frame(5'b00000, 5'b00000, 2'b10, 16'h0000, 1, 16'h0001);
        if (reg_addr !== 5'b00000) begin
            $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr mismatch for min. Expected 0x00, got 0x%02h", reg_addr);
        end

        // Test: read_register_maximum
        apply_reset();
        dev_addr = 5'b00000;
        reg_din  = 16'h8000;
        send_frame(5'b00000, 5'b11111, 2'b10, 16'h0000, 1, 16'h8000);
        if (reg_addr !== 5'b11111) begin
            $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr mismatch for max. Expected 0x1F, got 0x%02h", reg_addr);
        end

        // Test: read_register_intermediate
        apply_reset();
        dev_addr = 5'b01010;
        reg_din  = 16'h1234;
        send_frame(5'b01010, 5'b01010, 2'b10, 16'h0000, 1, 16'h1234);
        if (reg_addr !== 5'b01010) begin
            $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr mismatch for intermediate. Expected 0x0A, got 0x%02h", reg_addr);
        end

        // Test: write_register_minimum
        apply_reset();
        dev_addr = 5'b00001;
        send_frame(5'b00001, 5'b00000, 2'b01, 16'h0001, 0, 16'h0000);
        if (reg_addr !== 5'b00000) begin
            $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] Write reg_addr mismatch for min. Expected 0x00, got 0x%02h", reg_addr);
        end

        // Test: write_register_maximum
        apply_reset();
        dev_addr = 5'b00001;
        send_frame(5'b00001, 5'b11111, 2'b01, 16'h8000, 0, 16'h0000);
        if (reg_addr !== 5'b11111) begin
            $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] Write reg_addr mismatch for max. Expected 0x1F, got 0x%02h", reg_addr);
        end

        // Test: write_register_intermediate
        apply_reset();
        dev_addr = 5'b10101;
        send_frame(5'b10101, 5'b01100, 2'b01, 16'h5555, 0, 16'h0000);
        if (reg_addr !== 5'b01100) begin
            $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] Write reg_addr mismatch for intermediate. Expected 0x0C, got 0x%02h", reg_addr);
        end

        // ============================================
        // [REQ_READ_OPERATION] Read operation tests
        // ============================================
        $display("Running [REQ_READ_OPERATION] tests...");

        // Test: read_load_zero
        apply_reset();
        dev_addr = 5'b00000;
        reg_din  = 16'h0000;
        send_frame(5'b00000, 5'b00000, 2'b10, 16'h0000, 1, 16'h0000);

        // Test: read_load_ones
        apply_reset();
        dev_addr = 5'b00000;
        reg_din  = 16'hFFFF;
        send_frame(5'b00000, 5'b00000, 2'b10, 16'h0000, 1, 16'hFFFF);

        // Test: read_load_mixed
        apply_reset();
        dev_addr = 5'b00000;
        reg_din  = 16'hA5A5;
        send_frame(5'b00000, 5'b00000, 2'b10, 16'h0000, 1, 16'hA5A5);

        // Test: read_signal_asserted
        apply_reset();
        dev_addr = 5'b00001;
        reg_din  = 16'h0000;
        begin
            integer i;
            // Preamble
            for (i = 0; i < 32; i++) begin
                drive_mdio(1'b1);
                @(posedge mdc);
            end
            // Start
            drive_mdio(1'b0); @(posedge mdc);
            drive_mdio(1'b1); @(posedge mdc);
            // Opcode read
            drive_mdio(1'b1); @(posedge mdc);
            drive_mdio(1'b0); @(posedge mdc);
            // PHY addr
            for (i = 4; i >= 0; i--) begin
                drive_mdio(dev_addr[i]);
                @(posedge mdc);
            end
            // Reg addr
            for (i = 4; i >= 0; i--) begin
                drive_mdio(1'b0);
                @(posedge mdc);
            end
            // Turnaround: release MDIO at start of turnaround
            release_mdio();
            @(posedge mdc); // DUT samples release, transitions to turnaround
            @(posedge mdc); // TA bit 1 (DUT drives 0)
            @(posedge mdc); // TA bit 2 (first data bit)
            // Now reg_read should be asserted
            if (reg_read !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read not asserted during read data phase");
            end
            // Finish frame
            for (i = 14; i >= 0; i--) begin
                @(posedge mdc);
            end
            release_mdio();
            @(posedge mdc);
        end

        // Test: idle_driver_disabled - after read, MDIO should be released
        apply_reset();
        dev_addr = 5'b00000;
        reg_din  = 16'h0000;
        send_frame(5'b00000, 5'b00000, 2'b10, 16'h0000, 1, 16'h0000);
        // After frame, MDIO should be high-Z. Verify by running another frame.
        send_frame(5'b00000, 5'b00000, 2'b10, 16'h0000, 1, 16'h0000);

        // ============================================
        // [REQ_WRITE_OPERATION] Write operation tests
        // ============================================
        $display("Running [REQ_WRITE_OPERATION] tests...");

        // Test: write_complete_zero
        apply_reset();
        dev_addr = 5'b00000;
        send_frame(5'b00000, 5'b00000, 2'b01, 16'h0000, 0, 16'h0000);
        if (reg_write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write not asserted for zero data");
        end
        if (reg_dout !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Write data mismatch for zero. Expected 0x0000, got 0x%04h", reg_dout);
        end

        // Test: write_complete_ones
        apply_reset();
        dev_addr = 5'b00000;
        send_frame(5'b00000, 5'b00000, 2'b01, 16'hFFFF, 0, 16'h0000);
        if (reg_write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write not asserted for ones data");
        end
        if (reg_dout !== 16'hFFFF) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Write data mismatch for ones. Expected 0xFFFF, got 0x%04h", reg_dout);
        end

        // Test: write_complete_mixed
        apply_reset();
        dev_addr = 5'b00000;
        send_frame(5'b00000, 5'b00000, 2'b01, 16'h5A5A, 0, 16'h0000);
        if (reg_write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write not asserted for mixed data");
        end
        if (reg_dout !== 16'h5A5A) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Write data mismatch for mixed. Expected 0x5A5A, got 0x%04h", reg_dout);
        end

        // Test: write_turnaround_first_bit - invalid first turnaround bit (0 instead of 1)
        apply_reset();
        dev_addr = 5'b00001;
        begin
            integer i;
            // Preamble
            for (i = 0; i < 32; i++) begin
                drive_mdio(1'b1);
                @(posedge mdc);
            end
            // Start
            drive_mdio(1'b0); @(posedge mdc);
            drive_mdio(1'b1); @(posedge mdc);
            // Opcode write
            drive_mdio(1'b0); @(posedge mdc);
            drive_mdio(1'b1); @(posedge mdc);
            // PHY addr
            for (i = 4; i >= 0; i--) begin
                drive_mdio(dev_addr[i]);
                @(posedge mdc);
            end
            // Reg addr
            for (i = 4; i >= 0; i--) begin
                drive_mdio(1'b0);
                @(posedge mdc);
            end
            // Invalid first turnaround bit
            drive_mdio(1'b0); @(posedge mdc);
            drive_mdio(1'b0); @(posedge mdc);
            // Data
            for (i = 15; i >= 0; i--) begin
                drive_mdio(1'b0);
                @(posedge mdc);
            end
            release_mdio();
            @(posedge mdc);
            // reg_write should NOT be asserted
            if (reg_write === 1'b1) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write asserted with invalid first turnaround bit");
            end
        end

        // Test: invalid_second_turnaround_bit - invalid second turnaround bit (1 instead of 0)
        apply_reset();
        dev_addr = 5'b00001;
        begin
            integer i;
            // Preamble
            for (i = 0; i < 32; i++) begin
                drive_mdio(1'b1);
                @(posedge mdc);
            end
            // Start
            drive_mdio(1'b0); @(posedge mdc);
            drive_mdio(1'b1); @(posedge mdc);
            // Opcode write
            drive_mdio(1'b0); @(posedge mdc);
            drive_mdio(1'b1); @(posedge mdc);
            // PHY addr
            for (i = 4; i >= 0; i--) begin
                drive_mdio(dev_addr[i]);
                @(posedge mdc);
            end
            // Reg addr
            for (i = 4; i >= 0; i--) begin
                drive_mdio(1'b0);
                @(posedge mdc);
            end
            // Invalid second turnaround bit
            drive_mdio(1'b1); @(posedge mdc);
            drive_mdio(1'b1); @(posedge mdc);
            // Data
            for (i = 15; i >= 0; i--) begin
                drive_mdio(1'b0);
                @(posedge mdc);
            end
            release_mdio();
            @(posedge mdc);
            if (reg_write === 1'b1) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] reg_write asserted with invalid second turnaround bit");
            end
        end

        // ============================================
        // [REQ_FRAME_COUNTER] Frame counter tests
        // ============================================
        $display("Running [REQ_FRAME_COUNTER] tests...");

        // Test: counter_enabled - full frame completes
        apply_reset();
        dev_addr = 5'b00000;
        reg_din  = 16'h0000;
        send_frame(5'b00000, 5'b00000, 2'b10, 16'h0000, 1, 16'h0000);

        apply_reset();
        send_frame(5'b00000, 5'b00000, 2'b01, 16'h0000, 0, 16'h0000);

        // Test: counter_disabled - after reset, no counting
        apply_reset();
        @(posedge mdc);
        @(posedge mdc);
        if (reg_read === 1'b1 || reg_write === 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Spurious operation without frame");
        end

        // ============================================
        // [REQ_ADDRESS_MISMATCH_IGNORE] Additional tests
        // ============================================
        $display("Running [REQ_ADDRESS_MISMATCH_IGNORE] additional tests...");

        // Test: mismatch then new frame - ensure module can recover
        apply_reset();
        dev_addr = 5'b00001;
        // Send mismatched frame
        send_frame(5'b00000, 5'b00000, 2'b10, 16'h0000, 0, 16'h0000);
        // Send matched frame
        reg_din = 16'hBEEF;
        send_frame(5'b00001, 5'b00000, 2'b10, 16'h0000, 1, 16'hBEEF);

        // ============================================
        // Corner cases
        // ============================================
        $display("Running corner case tests...");

        // Back-to-back frames
        apply_reset();
        dev_addr = 5'b00010;
        reg_din  = 16'h1111;
        send_frame(5'b00010, 5'b00000, 2'b10, 16'h0000, 1, 16'h1111);
        reg_din  = 16'h2222;
        send_frame(5'b00010, 5'b00001, 2'b10, 16'h0000, 1, 16'h2222);
        send_frame(5'b00010, 5'b00010, 2'b01, 16'h3333, 0, 16'h0000);
        if (reg_dout !== 16'h3333) begin
            $fatal(1, "FAIL: Back-to-back write data mismatch. Expected 0x3333, got 0x%04h", reg_dout);
        end

        // Read after write
        apply_reset();
        dev_addr = 5'b00011;
        send_frame(5'b00011, 5'b00011, 2'b01, 16'hDEAD, 0, 16'h0000);
        reg_din = 16'hBEEF;
        send_frame(5'b00011, 5'b00011, 2'b10, 16'h0000, 1, 16'hBEEF);

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #10000000; // 10ms timeout
        $fatal(1, "FAIL: Timeout - tests did not complete");
    end

endmodule
