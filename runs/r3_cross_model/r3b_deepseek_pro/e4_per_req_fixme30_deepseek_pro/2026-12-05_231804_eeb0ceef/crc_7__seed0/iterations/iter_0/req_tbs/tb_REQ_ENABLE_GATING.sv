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
        .BITVAL (BITVAL),
        .Enable (Enable),
        .CLK    (CLK),
        .RST    (RST),
        .CRC    (CRC)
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
        @(posedge CLK);
    endtask

    // Task to drive a single bit with enable high and update expected CRC
    task automatic drive_bit_enabled(
        input logic bit_in,
        ref logic [6:0] expected_crc
    );
        BITVAL = bit_in;
        Enable = 1'b1;
        @(posedge CLK);
        // Update expected CRC according to the specification:
        // inv = BITVAL ^ CRC[6]
        // CRC shifts right by 1, CRC[6] becomes inv, CRC[3] becomes CRC[3] ^ inv
        logic inv;
        inv = bit_in ^ expected_crc[6];
        expected_crc = {inv, expected_crc[6:4], expected_crc[3] ^ inv, expected_crc[2:1]};
    endtask

    // Task to drive a single bit with enable low (disabled) and verify CRC unchanged
    task automatic drive_bit_disabled(
        input logic bit_in,
        input logic [6:0] expected_crc
    );
        BITVAL = bit_in;
        Enable = 1'b0;
        @(posedge CLK);
        // Check that CRC did not change
        if (CRC !== expected_crc) begin
            $fatal(1, "FAIL: [REQ_ENABLE_GATING] CRC changed while disabled. Expected %b, got %b",
                   expected_crc, CRC);
        end
    endtask

    // Task to check CRC against expected value
    task automatic check_crc(
        input logic [6:0] expected_crc,
        input string context
    );
        if (CRC !== expected_crc) begin
            $fatal(1, "FAIL: [REQ_ENABLE_GATING] CRC mismatch in %s. Expected %b, got %b",
                   context, expected_crc, CRC);
        end
    endtask

    // Main test sequence
    initial begin
        logic [6:0] expected_crc;
        string test_name;

        // Initialize clock
        CLK = 1'b0;

        // Apply reset
        apply_reset();

        // Verify reset value
        expected_crc = 7'b0000000;
        check_crc(expected_crc, "after reset");

        // ------------------------------------------------------------
        // Scenario: disabled_with_bitval_zero
        // ------------------------------------------------------------
        test_name = "disabled_with_bitval_zero";
        $display("Running %s", test_name);

        // First, establish a known non-zero CRC by enabling and sending some bits
        // Send pattern: 1, 0, 1, 1 to get a non-zero CRC
        drive_bit_enabled(1'b1, expected_crc);
        drive_bit_enabled(1'b0, expected_crc);
        drive_bit_enabled(1'b1, expected_crc);
        drive_bit_enabled(1'b1, expected_crc);

        // Now disable and drive BITVAL=0, CRC should remain unchanged
        drive_bit_disabled(1'b0, expected_crc);
        drive_bit_disabled(1'b0, expected_crc);
        drive_bit_disabled(1'b0, expected_crc);

        // Re-enable and verify CRC continues from preserved state
        drive_bit_enabled(1'b0, expected_crc);
        check_crc(expected_crc, test_name);

        $display("PASS: %s", test_name);

        // ------------------------------------------------------------
        // Scenario: disabled_with_bitval_one
        // ------------------------------------------------------------
        test_name = "disabled_with_bitval_one";
        $display("Running %s", test_name);

        // Reset and start fresh
        apply_reset();
        expected_crc = 7'b0000000;

        // Establish a known non-zero CRC
        drive_bit_enabled(1'b1, expected_crc);
        drive_bit_enabled(1'b1, expected_crc);
        drive_bit_enabled(1'b0, expected_crc);

        // Disable and drive BITVAL=1, CRC should remain unchanged
        drive_bit_disabled(1'b1, expected_crc);
        drive_bit_disabled(1'b1, expected_crc);
        drive_bit_disabled(1'b1, expected_crc);

        // Re-enable and verify CRC continues from preserved state
        drive_bit_enabled(1'b0, expected_crc);
        check_crc(expected_crc, test_name);

        $display("PASS: %s", test_name);

        // ------------------------------------------------------------
        // Scenario: disabled_with_nonzero_crc
        // ------------------------------------------------------------
        test_name = "disabled_with_nonzero_crc";
        $display("Running %s", test_name);

        // Reset and start fresh
        apply_reset();
        expected_crc = 7'b0000000;

        // Build a specific non-zero CRC value
        // Send a sequence that yields a known non-zero CRC
        drive_bit_enabled(1'b1, expected_crc);
        drive_bit_enabled(1'b0, expected_crc);
        drive_bit_enabled(1'b1, expected_crc);
        drive_bit_enabled(1'b0, expected_crc);
        drive_bit_enabled(1'b1, expected_crc);

        // Verify CRC is non-zero
        if (expected_crc == 7'b0000000) begin
            $fatal(1, "FAIL: [REQ_ENABLE_GATING] Test setup error: expected_crc is zero in %s", test_name);
        end

        // Disable for multiple cycles with varying BITVAL
        drive_bit_disabled(1'b0, expected_crc);
        drive_bit_disabled(1'b1, expected_crc);
        drive_bit_disabled(1'b0, expected_crc);
        drive_bit_disabled(1'b1, expected_crc);
        drive_bit_disabled(1'b1, expected_crc);

        // Verify CRC still matches expected (unchanged)
        check_crc(expected_crc, {test_name, " after disabled cycles"});

        // Re-enable and continue
        drive_bit_enabled(1'b0, expected_crc);
        drive_bit_enabled(1'b1, expected_crc);
        check_crc(expected_crc, {test_name, " after re-enable"});

        $display("PASS: %s", test_name);

        // ------------------------------------------------------------
        // Additional corner: disable immediately after reset (CRC=0)
        // ------------------------------------------------------------
        test_name = "disabled_after_reset_zero_crc";
        $display("Running %s", test_name);

        apply_reset();
        expected_crc = 7'b0000000;

        // Disable with BITVAL=1, CRC should stay 0
        drive_bit_disabled(1'b1, expected_crc);
        drive_bit_disabled(1'b0, expected_crc);
        check_crc(expected_crc, test_name);

        $display("PASS: %s", test_name);

        // ------------------------------------------------------------
        // Additional corner: toggle enable multiple times
        // ------------------------------------------------------------
        test_name = "toggle_enable_multiple_times";
        $display("Running %s", test_name);

        apply_reset();
        expected_crc = 7'b0000000;

        // Enable, send bit
        drive_bit_enabled(1'b1, expected_crc);
        // Disable
        drive_bit_disabled(1'b0, expected_crc);
        // Enable, send bit
        drive_bit_enabled(1'b0, expected_crc);
        // Disable
        drive_bit_disabled(1'b1, expected_crc);
        // Enable, send bit
        drive_bit_enabled(1'b1, expected_crc);
        // Disable
        drive_bit_disabled(1'b0, expected_crc);
        // Final check
        check_crc(expected_crc, test_name);

        $display("PASS: %s", test_name);

        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_ENABLE_GATING]");
        $finish;
    end

endmodule
