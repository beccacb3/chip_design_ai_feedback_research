`timescale 1ns / 1ps

module tb_REQ_READ_OPERATION;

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

    // Clock generation: 10ns period (5ns high, 5ns low)
    always #5 mdc = ~mdc;

    // Task to drive MDIO from testbench
    task drive_mdio;
        input logic val;
        begin
            tb_mdio_drive = 1'b1;
            tb_mdio_val   = val;
        end
    endtask

    // Task to release MDIO (high-Z)
    task release_mdio;
        begin
            tb_mdio_drive = 1'b0;
            tb_mdio_val   = 1'b0;
        end
    endtask

    // Task to send a complete MDIO frame preamble + start + op + phy_addr + reg_addr + TA + data
    // op: 2'b10 = read, 2'b01 = write
    // For read operations, after TA we release bus and let DUT drive
    task send_mdio_frame;
        input [1:0]  op;
        input [4:0]  phy_addr;
        input [4:0]  reg_addr_val;
        input [15:0] write_data;
        integer i;
        begin
            // Preamble: 32 ones
            for (i = 0; i < 32; i++) begin
                @(negedge mdc);
                drive_mdio(1'b1);
            end
            // Start of frame: 2'b01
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
                // Read: TA bits are Z, then 0 driven by slave
                // Master drives high-Z for both TA bits
                @(negedge mdc);
                release_mdio();
                @(negedge mdc);
                release_mdio();
            end else begin
                // Write: TA bits are 1, 0
                @(negedge mdc);
                drive_mdio(1'b1);
                @(negedge mdc);
                drive_mdio(1'b0);
                // Data: 16 bits, MSB first
                for (i = 15; i >= 0; i--) begin
                    @(negedge mdc);
                    drive_mdio(write_data[i]);
                end
            end
        end
    endtask

    // Task to apply reset
    task apply_reset;
        begin
            reset <= 1'b1;
            @(posedge mdc);
            @(negedge mdc);
            reset <= 1'b0;
            @(negedge mdc);
        end
    endtask

    // Task to wait for N mdc cycles
    task wait_cycles;
        input int n;
        begin
            repeat (n) @(negedge mdc);
        end
    endtask

    // Task to check MDIO value at specific time
    task check_mdio_value;
        input logic expected;
        input string reason;
        begin
            @(negedge mdc);
            #1; // small delay to allow DUT to settle
            if (mdio_out !== expected) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - Expected mdio=%b, got %b", reason, expected, mdio_out);
            end
        end
    endtask

    // Task to check reg_read assertion
    task check_reg_read;
        input logic expected;
        input string reason;
        begin
            if (reg_read !== expected) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - Expected reg_read=%b, got %b", reason, expected, reg_read);
            end
        end
    endtask

    // Task to check reg_write is not asserted during read
    task check_reg_write_not_asserted;
        input string reason;
        begin
            if (reg_write !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - reg_write should be 0 during read, got %b", reason, reg_write);
            end
        end
    endtask

    // Task to check reg_addr matches expected
    task check_reg_addr;
        input [4:0] expected;
        input string reason;
        begin
            if (reg_addr !== expected) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - Expected reg_addr=%h, got %h", reason, expected, reg_addr);
            end
        end
    endtask

    // Task to check reg_dout matches expected
    task check_reg_dout;
        input [15:0] expected;
        input string reason;
        begin
            if (reg_dout !== expected) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - Expected reg_dout=%h, got %h", reason, expected, reg_dout);
            end
        end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Local variables - all declared before procedural statements
        integer i;
        string  reason_str;

        // Initialize signals
        mdc           = 1'b0;
        reset         = 1'b0;
        dev_addr      = 5'b00000;
        reg_din       = 16'h0000;
        tb_mdio_drive = 1'b0;
        tb_mdio_val   = 1'b0;

        // Apply reset
        apply_reset();

        // Set device address for DUT
        dev_addr = 5'b10101; // 21

        // ---------------------------------------------------------------
        // Test 1: read_opcode_second_bit
        // Verify that the second bit of opcode is correctly recognized as read (op=10)
        // ---------------------------------------------------------------
        begin
            reg_din = 16'hAAAA;
            // Send read frame to phy_addr=21, reg_addr=0
            send_mdio_frame(2'b10, 5'b10101, 5'b00000, 16'h0000);
            // After TA, DUT should drive MDIO with reg_din data
            // Check first data bit (MSB of reg_din = 1)
            reason_str = "read_opcode_second_bit: MSB should be 1";
            check_mdio_value(1'b1, reason_str);
            // Complete the rest of the read data
            for (i = 14; i >= 0; i--) begin
                reason_str = "read_opcode_second_bit: data bit ";
                reason_str = {reason_str, $sformatf("%0d", i)};
                check_mdio_value(reg_din[i], reason_str);
            end
            // After data phase, check reg_read was asserted
            // (We'll check reg_read in dedicated test)
            wait_cycles(5);
        end

        // ---------------------------------------------------------------
        // Test 2: read_turnaround_high
        // During TA, master drives high-Z; DUT should not drive first TA bit
        // but should drive second TA bit low (turnaround)
        // ---------------------------------------------------------------
        begin
            reg_din = 16'hFFFF;
            // Send preamble + start + op=10 + phy_addr + reg_addr
            // We'll manually control TA to observe behavior
            // Preamble: 32 ones
            for (i = 0; i < 32; i++) begin
                @(negedge mdc);
                drive_mdio(1'b1);
            end
            // Start: 01
            @(negedge mdc);
            drive_mdio(1'b0);
            @(negedge mdc);
            drive_mdio(1'b1);
            // Opcode: 10
            @(negedge mdc);
            drive_mdio(1'b1);
            @(negedge mdc);
            drive_mdio(1'b0);
            // PHY addr: 10101
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc);
                drive_mdio(5'b10101[i]);
            end
            // REG addr: 00001
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc);
                drive_mdio(5'b00001[i]);
            end
            // TA bit 1: master high-Z
            @(negedge mdc);
            release_mdio();
            #1;
            // DUT should not drive here (or drive high-Z). We just check that bus is not driven low by DUT
            // Actually spec says DUT drives second TA bit low. First TA bit is high-Z from both sides.
            // We'll just ensure no fatal error from contention.
            // TA bit 2: master high-Z, DUT should drive 0
            @(negedge mdc);
            release_mdio();
            #1;
            if (mdio_out !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] read_turnaround_high: DUT should drive TA bit 2 low, got %b", mdio_out);
            end
            // Complete data phase
            for (i = 15; i >= 0; i--) begin
                @(negedge mdc);
                #1;
                if (mdio_out !== reg_din[i]) begin
                    reason_str = "read_turnaround_high: data bit ";
                    reason_str = {reason_str, $sformatf("%0d", i), " mismatch"};
                    $fatal(1, "FAIL: [REQ_READ_OPERATION] %s", reason_str);
                end
            end
            wait_cycles(5);
        end

        // ---------------------------------------------------------------
        // Test 3: read_turnaround_invalid
        // If master drives TA bits incorrectly (e.g., drives 1 during TA),
        // DUT should still function or at least not lock up.
        // We'll test by driving TA bit 1 low (violating protocol) and see if DUT recovers.
        // ---------------------------------------------------------------
        begin
            apply_reset();
            dev_addr = 5'b10101;
            reg_din = 16'h1234;
            // Preamble
            for (i = 0; i < 32; i++) begin
                @(negedge mdc);
                drive_mdio(1'b1);
            end
            // Start
            @(negedge mdc); drive_mdio(1'b0);
            @(negedge mdc); drive_mdio(1'b1);
            // Opcode 10
            @(negedge mdc); drive_mdio(1'b1);
            @(negedge mdc); drive_mdio(1'b0);
            // PHY addr
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc); drive_mdio(5'b10101[i]);
            end
            // REG addr
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc); drive_mdio(5'b00010[i]);
            end
            // TA: master incorrectly drives 1, then 0
            @(negedge mdc); drive_mdio(1'b1);
            @(negedge mdc); drive_mdio(1'b0);
            // Release for data phase
            release_mdio();
            // DUT may or may not drive correctly; we just ensure no infinite lockup
            // Wait and then apply reset to recover
            wait_cycles(20);
            apply_reset();
            // If we reach here without hang, test passes
        end

        // ---------------------------------------------------------------
        // Test 4: read_turnaround_drive_zero
        // Verify DUT drives TA bit 2 low
        // ---------------------------------------------------------------
        begin
            reg_din = 16'h0000;
            // Preamble
            for (i = 0; i < 32; i++) begin
                @(negedge mdc); drive_mdio(1'b1);
            end
            // Start
            @(negedge mdc); drive_mdio(1'b0);
            @(negedge mdc); drive_mdio(1'b1);
            // Opcode 10
            @(negedge mdc); drive_mdio(1'b1);
            @(negedge mdc); drive_mdio(1'b0);
            // PHY addr
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc); drive_mdio(5'b10101[i]);
            end
            // REG addr
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc); drive_mdio(5'b00011[i]);
            end
            // TA bit 1: release
            @(negedge mdc); release_mdio();
            // TA bit 2: DUT should drive 0
            @(negedge mdc);
            #1;
            if (mdio_out !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] read_turnaround_drive_zero: DUT should drive TA2=0, got %b", mdio_out);
            end
            // Complete data
            for (i = 15; i >= 0; i--) begin
                @(negedge mdc);
                #1;
                if (mdio_out !== reg_din[i]) begin
                    reason_str = "read_turnaround_drive_zero: data bit ";
                    reason_str = {reason_str, $sformatf("%0d", i), " mismatch"};
                    $fatal(1, "FAIL: [REQ_READ_OPERATION] %s", reason_str);
                end
            end
            wait_cycles(5);
        end

        // ---------------------------------------------------------------
        // Test 5: read_load_zero
        // Load reg_din with all zeros and verify DUT outputs zeros
        // ---------------------------------------------------------------
        begin
            reg_din = 16'h0000;
            send_mdio_frame(2'b10, 5'b10101, 5'b00100, 16'h0000);
            // Check all data bits are 0
            for (i = 15; i >= 0; i--) begin
                reason_str = "read_load_zero: bit ";
                reason_str = {reason_str, $sformatf("%0d", i), " should be 0"};
                check_mdio_value(1'b0, reason_str);
            end
            wait_cycles(5);
        end

        // ---------------------------------------------------------------
        // Test 6: read_load_ones
        // Load reg_din with all ones and verify DUT outputs ones
        // ---------------------------------------------------------------
        begin
            reg_din = 16'hFFFF;
            send_mdio_frame(2'b10, 5'b10101, 5'b00101, 16'h0000);
            for (i = 15; i >= 0; i--) begin
                reason_str = "read_load_ones: bit ";
                reason_str = {reason_str, $sformatf("%0d", i), " should be 1"};
                check_mdio_value(1'b1, reason_str);
            end
            wait_cycles(5);
        end

        // ---------------------------------------------------------------
        // Test 7: read_load_mixed
        // Load reg_din with mixed pattern (0xAA55) and verify
        // ---------------------------------------------------------------
        begin
            reg_din = 16'hAA55; // 1010_1010_0101_0101
            send_mdio_frame(2'b10, 5'b10101, 5'b00110, 16'h0000);
            for (i = 15; i >= 0; i--) begin
                reason_str = "read_load_mixed: bit ";
                reason_str = {reason_str, $sformatf("%0d", i), " mismatch"};
                check_mdio_value(reg_din[i], reason_str);
            end
            wait_cycles(5);
        end

        // ---------------------------------------------------------------
        // Test 8: read_data_bit_one
        // Specifically check a single bit '1' in data stream
        // ---------------------------------------------------------------
        begin
            reg_din = 16'h8000; // MSB=1, rest=0
            send_mdio_frame(2'b10, 5'b10101, 5'b00111, 16'h0000);
            reason_str = "read_data_bit_one: MSB should be 1";
            check_mdio_value(1'b1, reason_str);
            for (i = 14; i >= 0; i--) begin
                reason_str = "read_data_bit_one: bit ";
                reason_str = {reason_str, $sformatf("%0d", i), " should be 0"};
                check_mdio_value(1'b0, reason_str);
            end
            wait_cycles(5);
        end

        // ---------------------------------------------------------------
        // Test 9: read_data_bit_zero
        // Specifically check a single bit '0' in data stream
        // ---------------------------------------------------------------
        begin
            reg_din = 16'h7FFF; // MSB=0, rest=1
            send_mdio_frame(2'b10, 5'b10101, 5'b01000, 16'h0000);
            reason_str = "read_data_bit_zero: MSB should be 0";
            check_mdio_value(1'b0, reason_str);
            for (i = 14; i >= 0; i--) begin
                reason_str = "read_data_bit_zero: bit ";
                reason_str = {reason_str, $sformatf("%0d", i), " should be 1"};
                check_mdio_value(1'b1, reason_str);
            end
            wait_cycles(5);
        end

        // ---------------------------------------------------------------
        // Test 10: read_signal_asserted
        // Verify reg_read is asserted during data output phase
        // ---------------------------------------------------------------
        begin
            reg_din = 16'h5555;
            // Preamble
            for (i = 0; i < 32; i++) begin
                @(negedge mdc); drive_mdio(1'b1);
            end
            // Start
            @(negedge mdc); drive_mdio(1'b0);
            @(negedge mdc); drive_mdio(1'b1);
            // Opcode 10
            @(negedge mdc); drive_mdio(1'b1);
            @(negedge mdc); drive_mdio(1'b0);
            // PHY addr
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc); drive_mdio(5'b10101[i]);
            end
            // REG addr
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc); drive_mdio(5'b01010[i]);
            end
            // TA
            @(negedge mdc); release_mdio();
            @(negedge mdc); release_mdio();
            // Data phase: reg_read should be asserted
            #1;
            reason_str = "read_signal_asserted: reg_read should be high during data phase";
            check_reg_read(1'b1, reason_str);
            // Check it stays asserted for all 16 bits
            for (i = 15; i >= 0; i--) begin
                @(negedge mdc);
                #1;
                reason_str = "read_signal_asserted: reg_read should be high at bit ";
                reason_str = {reason_str, $sformatf("%0d", i)};
                check_reg_read(1'b1, reason_str);
                if (mdio_out !== reg_din[i]) begin
                    reason_str = "read_signal_asserted: data bit ";
                    reason_str = {reason_str, $sformatf("%0d", i), " mismatch"};
                    $fatal(1, "FAIL: [REQ_READ_OPERATION] %s", reason_str);
                end
            end
            // After data phase, reg_read should deassert
            @(negedge mdc);
            #1;
            reason_str = "read_signal_asserted: reg_read should be low after data phase";
            check_reg_read(1'b0, reason_str);
            wait_cycles(5);
        end

        // ---------------------------------------------------------------
        // Test 11: read_completion
        // Verify that after read operation completes, module returns to idle
        // and can accept another operation
        // ---------------------------------------------------------------
        begin
            // First read
            reg_din = 16'hBEEF;
            send_mdio_frame(2'b10, 5'b10101, 5'b01011, 16'h0000);
            for (i = 15; i >= 0; i--) begin
                reason_str = "read_completion: first read bit ";
                reason_str = {reason_str, $sformatf("%0d", i)};
                check_mdio_value(reg_din[i], reason_str);
            end
            wait_cycles(10);
            // Second read with different data
            reg_din = 16'hDEAD;
            send_mdio_frame(2'b10, 5'b10101, 5'b01100, 16'h0000);
            for (i = 15; i >= 0; i--) begin
                reason_str = "read_completion: second read bit ";
                reason_str = {reason_str, $sformatf("%0d", i)};
                check_mdio_value(reg_din[i], reason_str);
            end
            wait_cycles(5);
        end

        // ---------------------------------------------------------------
        // Test 12: idle_driver_disabled
        // Verify that when idle (no operation), DUT does not drive MDIO
        // ---------------------------------------------------------------
        begin
            // Ensure we are idle after previous tests
            wait_cycles(20);
            // Release MDIO from testbench
            release_mdio();
            // Wait a few cycles and check MDIO is high-Z (pulled up externally? We'll check that DUT doesn't drive low)
            // We'll drive MDIO high externally via weak pull-up emulation and see if DUT overrides
            // Actually, we can just check that mdio_out is not being driven by DUT.
            // Since we have no internal access to DUT's oe, we'll check that if we drive MDIO high,
            // DUT doesn't pull it low.
            @(negedge mdc);
            drive_mdio(1'b1);
            @(negedge mdc);
            #1;
            if (mdio_out !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] idle_driver_disabled: DUT should not drive MDIO low when idle");
            end
            // Drive MDIO low and check DUT doesn't pull high
            @(negedge mdc);
            drive_mdio(1'b0);
            @(negedge mdc);
            #1;
            if (mdio_out !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] idle_driver_disabled: DUT should not drive MDIO high when idle");
            end
            release_mdio();
            wait_cycles(5);
        end

        // ---------------------------------------------------------------
        // Additional checks: reg_write should never be asserted during read
        // ---------------------------------------------------------------
        begin
            reg_din = 16'hCAFE;
            // Preamble
            for (i = 0; i < 32; i++) begin
                @(negedge mdc); drive_mdio(1'b1);
            end
            // Start
            @(negedge mdc); drive_mdio(1'b0);
            @(negedge mdc); drive_mdio(1'b1);
            // Opcode 10
            @(negedge mdc); drive_mdio(1'b1);
            @(negedge mdc); drive_mdio(1'b0);
            // PHY addr
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc); drive_mdio(5'b10101[i]);
            end
            // REG addr
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc); drive_mdio(5'b01101[i]);
            end
            // TA
            @(negedge mdc); release_mdio();
            @(negedge mdc); release_mdio();
            // Data phase: check reg_write is 0
            for (i = 15; i >= 0; i--) begin
                @(negedge mdc);
                #1;
                reason_str = "reg_write should be 0 during read data bit ";
                reason_str = {reason_str, $sformatf("%0d", i)};
                check_reg_write_not_asserted(reason_str);
            end
            wait_cycles(5);
        end

        // ---------------------------------------------------------------
        // Check reg_addr output matches requested register address
        // ---------------------------------------------------------------
        begin
            reg_din = 16'h0000;
            // Send read to reg_addr = 5'b11111
            send_mdio_frame(2'b10, 5'b10101, 5'b11111, 16'h0000);
            // After address phase, reg_addr should be 5'b11111
            // We'll check after TA
            @(negedge mdc); // TA1
            @(negedge mdc); // TA2
            #1;
            reason_str = "reg_addr should be 0x1F";
            check_reg_addr(5'b11111, reason_str);
            // Complete data
            for (i = 15; i >= 0; i--) begin
                @(negedge mdc);
                #1;
                if (mdio_out !== reg_din[i]) begin
                    reason_str = "reg_addr check: data bit ";
                    reason_str = {reason_str, $sformatf("%0d", i), " mismatch"};
                    $fatal(1, "FAIL: [REQ_READ_OPERATION] %s", reason_str);
                end
            end
            wait_cycles(5);
        end

        // ---------------------------------------------------------------
        // Check reg_dout output matches reg_din during read
        // ---------------------------------------------------------------
        begin
            reg_din = 16'h9876;
            send_mdio_frame(2'b10, 5'b10101, 5'b10000, 16'h0000);
            // After TA, check reg_dout
            @(negedge mdc); // TA1
            @(negedge mdc); // TA2
            #1;
            reason_str = "reg_dout should match reg_din";
            check_reg_dout(16'h9876, reason_str);
            // Complete data
            for (i = 15; i >= 0; i--) begin
                @(negedge mdc);
                #1;
                if (mdio_out !== reg_din[i]) begin
                    reason_str = "reg_dout check: data bit ";
                    reason_str = {reason_str, $sformatf("%0d", i), " mismatch"};
                    $fatal(1, "FAIL: [REQ_READ_OPERATION] %s", reason_str);
                end
            end
            wait_cycles(5);
        end

        // All tests passed
        $display("PASS: [REQ_READ_OPERATION]");
        $finish;
    end

endmodule
