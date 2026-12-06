module tb_REQ_ENABLE_GATING;
    // No module ports

    // DUT interface signals
    reg        BITVAL;
    reg        Enable;
    reg        CLK;
    reg        RST;
    wire [6:0] CRC;

    // Instantiate the DUT
    CRC_7 dut (
        .BITVAL(BITVAL),
        .Enable(Enable),
        .CLK(CLK),
        .RST(RST),
        .CRC(CRC)
    );

    // Clock generation: 10 time units period
    always #5 CLK = ~CLK;

    // Expected CRC value tracked as module-level variable
    logic [6:0] expected_crc;

    // Task to apply reset and initialize expected CRC
    task automatic apply_reset;
        RST = 1'b1;
        Enable = 1'b0;
        BITVAL = 1'b0;
        @(posedge CLK);
        RST = 1'b0;
        expected_crc = 7'b0000000;
        @(posedge CLK); // Allow one cycle for reset to deassert cleanly
    endtask

    // Task to drive a single bit with enable high and update expected CRC
    task automatic drive_bit_enabled(input logic val);
        logic inv;
        logic [6:0] old_crc;
        BITVAL = val;
        Enable = 1'b1;
        @(posedge CLK);
        // Update expected CRC based on specification:
        // inv = BITVAL ^ CRC[6] (using old CRC before update)
        // CRC shifts right by one: new[6]=inv, new[5]=old[6], new[4]=old[5],
        //   new[3]=old[4]^inv, new[2]=old[3], new[1]=old[2], new[0]=old[1]
        // Old bit 0 is discarded.
        old_crc = expected_crc;
        inv = val ^ old_crc[6];
        expected_crc = {inv, old_crc[6:5], old_crc[4] ^ inv, old_crc[3:1]};
    endtask

    // Task to drive a single bit with enable low (disabled) and check CRC unchanged
    task automatic drive_bit_disabled(input logic val);
        BITVAL = val;
        Enable = 1'b0;
        @(posedge CLK);
        // Check that CRC did not change
        if (CRC !== expected_crc) begin
            $fatal(1, "FAIL: [REQ_ENABLE_GATING] CRC changed when disabled. Expected %b, got %b", expected_crc, CRC);
        end
    endtask

    // Task to check CRC value against expected
    task automatic check_crc;
        if (CRC !== expected_crc) begin
            $fatal(1, "FAIL: [REQ_ENABLE_GATING] CRC mismatch. Expected %b, got %b", expected_crc, CRC);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        CLK = 1'b0;
        RST = 1'b0;
        Enable = 1'b0;
        BITVAL = 1'b0;
        expected_crc = 7'b0000000;

        // Apply reset
        apply_reset();

        // Verify reset value
        check_crc();

        // ------------------------------------------------------------
        // Scenario: disabled_with_bitval_zero
        // Enable low, BITVAL=0, CRC should retain its value
        // First, set up a known non-zero CRC by enabling and driving some bits
        // ------------------------------------------------------------
        $display("Starting disabled_with_bitval_zero test");

        // Drive a few bits to get a non-zero CRC
        drive_bit_enabled(1'b1);
        drive_bit_enabled(1'b0);
        drive_bit_enabled(1'b1);

        // Now disable and drive BITVAL=0, CRC should stay the same
        drive_bit_disabled(1'b0);
        // Drive another disabled cycle with BITVAL=0
        drive_bit_disabled(1'b0);

        $display("disabled_with_bitval_zero PASSED");

        // ------------------------------------------------------------
        // Scenario: disabled_with_bitval_one
        // Enable low, BITVAL=1, CRC should retain its value
        // ------------------------------------------------------------
        $display("Starting disabled_with_bitval_one test");

        // Current expected_crc is non-zero from previous test
        // Disable and drive BITVAL=1
        drive_bit_disabled(1'b1);
        drive_bit_disabled(1'b1);

        $display("disabled_with_bitval_one PASSED");

        // ------------------------------------------------------------
        // Scenario: disabled_with_nonzero_crc
        // Enable low, CRC is non-zero, should retain value
        // This is essentially covered above, but we explicitly test
        // with a known non-zero CRC and multiple disabled cycles
        // ------------------------------------------------------------
        $display("Starting disabled_with_nonzero_crc test");

        // expected_crc is already non-zero from previous operations
        // Disable for several cycles with different BITVAL values
        drive_bit_disabled(1'b0);
        drive_bit_disabled(1'b1);
        drive_bit_disabled(1'b0);
        drive_bit_disabled(1'b1);

        // Re-enable briefly to change CRC, then disable again
        drive_bit_enabled(1'b1);
        drive_bit_enabled(1'b0);

        // Now disable again with non-zero CRC
        drive_bit_disabled(1'b1);
        drive_bit_disabled(1'b0);
        drive_bit_disabled(1'b1);

        $display("disabled_with_nonzero_crc PASSED");

        // ------------------------------------------------------------
        // Additional corner case: Enable gating after reset
        // Reset, then immediately disable and check CRC stays 0
        // ------------------------------------------------------------
        $display("Starting enable_gating_after_reset test");

        apply_reset();
        check_crc();

        // Disabled cycles with CRC=0
        drive_bit_disabled(1'b1);
        drive_bit_disabled(1'b0);
        drive_bit_disabled(1'b1);

        $display("enable_gating_after_reset PASSED");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_ENABLE_GATING]");
        $finish;
    end

endmodule
