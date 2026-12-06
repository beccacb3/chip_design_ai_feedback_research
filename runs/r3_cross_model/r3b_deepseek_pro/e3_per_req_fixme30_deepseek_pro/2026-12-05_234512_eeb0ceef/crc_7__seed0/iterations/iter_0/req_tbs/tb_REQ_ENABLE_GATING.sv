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

    // Task to apply reset
    task automatic apply_reset();
        RST = 1'b1;
        Enable = 1'b0;
        BITVAL = 1'b0;
        @(posedge CLK);
        RST = 1'b0;
        @(posedge CLK); // Allow one cycle for reset to deassert cleanly
    endtask

    // Task to drive a single bit with enable high and update expected CRC
    task automatic drive_bit_enabled(input bit val, inout logic [6:0] expected_crc);
        BITVAL = val;
        Enable = 1'b1;
        @(posedge CLK);
        // Update expected CRC based on specification
        // inv = BITVAL ^ expected_crc[6] (before update)
        // CRC shifts right, CRC[6] gets inv, CRC[3] gets expected_crc[3] ^ inv
        // Note: expected_crc here is the value BEFORE the clock edge
        logic inv;
        inv = val ^ expected_crc[6];
        expected_crc = {inv, expected_crc[6:4], expected_crc[3] ^ inv, expected_crc[2:0]};
    endtask

    // Task to drive a single bit with enable low (disabled) and check CRC unchanged
    task automatic drive_bit_disabled(input bit val, input logic [6:0] expected_crc);
        BITVAL = val;
        Enable = 1'b0;
        @(posedge CLK);
        // Check that CRC did not change
        if (CRC !== expected_crc) begin
            $fatal(1, "FAIL: [REQ_ENABLE_GATING] CRC changed when disabled. Expected %b, got %b", expected_crc, CRC);
        end
    endtask

    // Task to check CRC value against expected
    task automatic check_crc(input logic [6:0] expected_crc);
        if (CRC !== expected_crc) begin
            $fatal(1, "FAIL: [REQ_ENABLE_GATING] CRC mismatch. Expected %b, got %b", expected_crc, CRC);
        end
    endtask

    // Main test sequence
    initial begin
        logic [6:0] expected_crc;

        // Initialize signals
        CLK = 1'b0;
        RST = 1'b0;
        Enable = 1'b0;
        BITVAL = 1'b0;

        // Apply reset
        apply_reset();

        // Verify reset value
        expected_crc = 7'b0000000;
        check_crc(expected_crc);

        // ------------------------------------------------------------
        // Scenario: disabled_with_bitval_zero
        // Enable low, BITVAL=0, CRC should retain its value
        // First, set up a known non-zero CRC by enabling and driving some bits
        // ------------------------------------------------------------
        $display("Starting disabled_with_bitval_zero test");

        // Drive a few bits to get a non-zero CRC
        drive_bit_enabled(1'b1, expected_crc); // CRC becomes non-zero
        drive_bit_enabled(1'b0, expected_crc);
        drive_bit_enabled(1'b1, expected_crc);

        // Now disable and drive BITVAL=0, CRC should stay the same
        drive_bit_disabled(1'b0, expected_crc);
        // Drive another disabled cycle with BITVAL=0
        drive_bit_disabled(1'b0, expected_crc);

        $display("disabled_with_bitval_zero PASSED");

        // ------------------------------------------------------------
        // Scenario: disabled_with_bitval_one
        // Enable low, BITVAL=1, CRC should retain its value
        // ------------------------------------------------------------
        $display("Starting disabled_with_bitval_one test");

        // Current expected_crc is non-zero from previous test
        // Disable and drive BITVAL=1
        drive_bit_disabled(1'b1, expected_crc);
        drive_bit_disabled(1'b1, expected_crc);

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
        drive_bit_disabled(1'b0, expected_crc);
        drive_bit_disabled(1'b1, expected_crc);
        drive_bit_disabled(1'b0, expected_crc);
        drive_bit_disabled(1'b1, expected_crc);

        // Re-enable briefly to change CRC, then disable again
        drive_bit_enabled(1'b1, expected_crc);
        drive_bit_enabled(1'b0, expected_crc);

        // Now disable again with non-zero CRC
        drive_bit_disabled(1'b1, expected_crc);
        drive_bit_disabled(1'b0, expected_crc);
        drive_bit_disabled(1'b1, expected_crc);

        $display("disabled_with_nonzero_crc PASSED");

        // ------------------------------------------------------------
        // Additional corner case: Enable gating after reset
        // Reset, then immediately disable and check CRC stays 0
        // ------------------------------------------------------------
        $display("Starting enable_gating_after_reset test");

        apply_reset();
        expected_crc = 7'b0000000;
        check_crc(expected_crc);

        // Disabled cycles with CRC=0
        drive_bit_disabled(1'b1, expected_crc);
        drive_bit_disabled(1'b0, expected_crc);
        drive_bit_disabled(1'b1, expected_crc);

        $display("enable_gating_after_reset PASSED");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_ENABLE_GATING]");
        $finish;
    end

endmodule
