`timescale 1ns/1ps

module tb_CRC_7;

    // DUT signals
    reg        BITVAL;
    reg        Enable;
    reg        CLK;
    reg        RST;
    wire [6:0] CRC;

    // Expected CRC value
    reg [6:0] expected_crc;

    // Clock generation
    initial CLK = 0;
    always #5 CLK = ~CLK;

    // DUT instantiation
    CRC_7 dut (
        .BITVAL(BITVAL),
        .Enable(Enable),
        .CLK(CLK),
        .RST(RST),
        .CRC(CRC)
    );

    // Task to apply reset
    task apply_reset();
        begin
            RST = 1;
            BITVAL = 0;
            Enable = 0;
            @(negedge CLK);
            #1;
            if (CRC !== 7'b0) begin
                $fatal(1, "[REQ_ASYNC_RESET] FAIL: CRC not cleared to 0 after reset");
            end
            RST = 0;
            @(negedge CLK);
        end
    endtask

    // Task to apply one clock cycle with given inputs
    task apply_cycle(input bit bitval, input bit enable);
        begin
            @(negedge CLK);
            BITVAL = bitval;
            Enable = enable;
            @(negedge CLK);
            #1;
        end
    endtask

    // Task to check CRC value
    task check_crc(input [6:0] expected, input string test_name);
        begin
            if (CRC !== expected) begin
                $fatal(1, "%s FAIL: Expected CRC = %07b, Actual CRC = %07b", test_name, expected, CRC);
            end
        end
    endtask

    // Task to compute expected CRC for one enabled cycle
    task compute_expected(input bit bitval);
        reg inv;
        reg [6:0] next_crc;
        begin
            inv = bitval ^ expected_crc[6];
            next_crc = expected_crc >> 1;
            next_crc[3] = expected_crc[2] ^ inv;
            next_crc[0] = inv;
            expected_crc = next_crc;
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        BITVAL = 0;
        Enable = 0;
        RST = 0;
        expected_crc = 7'b0;

        // Wait for initial stabilization
        @(negedge CLK);

        // ========== [REQ_ASYNC_RESET] Tests ==========
        $display("Testing [REQ_ASYNC_RESET]...");
        
        // Test 1: Reset asserted with no enable
        apply_reset();
        $display("  [REQ_ASYNC_RESET] reset_asserted: PASS");

        // Test 2: Reset asserted with enable high
        RST = 1;
        Enable = 1;
        BITVAL = 1;
        @(negedge CLK);
        #1;
        if (CRC !== 7'b0) begin
            $fatal(1, "[REQ_ASYNC_RESET] reset_asserted_with_enable: FAIL: CRC not cleared");
        end
        $display("  [REQ_ASYNC_RESET] reset_asserted_with_enable: PASS");
        RST = 0;
        Enable = 0;
        @(negedge CLK);

        // Test 3: Reset asserted with bitval high
        RST = 1;
        BITVAL = 1;
        Enable = 0;
        @(negedge CLK);
        #1;
        if (CRC !== 7'b0) begin
            $fatal(1, "[REQ_ASYNC_RESET] reset_asserted_with_bitval: FAIL: CRC not cleared");
        end
        $display("  [REQ_ASYNC_RESET] reset_asserted_with_bitval: PASS");
        RST = 0;
        @(negedge CLK);

        // ========== [REQ_ENABLE_GATING] Tests ==========
        $display("Testing [REQ_ENABLE_GATING]...");

        // Test 1: Disabled with bitval zero
        apply_reset();
        expected_crc = 7'b0;
        apply_cycle(0, 0);
        check_crc(7'b0, "[REQ_ENABLE_GATING] disabled_with_bitval_zero");
        $display("  [REQ_ENABLE_GATING] disabled_with_bitval_zero: PASS");

        // Test 2: Disabled with bitval one
        apply_cycle(1, 0);
        check_crc(7'b0, "[REQ_ENABLE_GATING] disabled_with_bitval_one");
        $display("  [REQ_ENABLE_GATING] disabled_with_bitval_one: PASS");

        // Test 3: Disabled with nonzero CRC
        // First create a nonzero CRC
        apply_cycle(1, 1);
        expected_crc = 7'b0;
        compute_expected(1);
        check_crc(expected_crc, "[REQ_ENABLE_GATING] setup_nonzero_crc");
        // Now disable
        apply_cycle(0, 0);
        check_crc(expected_crc, "[REQ_ENABLE_GATING] disabled_with_nonzero_crc");
        $display("  [REQ_ENABLE_GATING] disabled_with_nonzero_crc: PASS");

        // ========== [REQ_FEEDBACK_COMPUTATION] Tests ==========
        $display("Testing [REQ_FEEDBACK_COMPUTATION]...");

        // Test 1: MSB zero, bitval zero
        apply_reset();
        expected_crc = 7'b0;
        apply_cycle(0, 1);
        // inv = 0 ^ 0 = 0
        compute_expected(0);
        check_crc(expected_crc, "[REQ_FEEDBACK_COMPUTATION] feedback_when_msb_zero_bitval_zero");
        $display("  [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_zero_bitval_zero: PASS");

        // Test 2: MSB zero, bitval one
        apply_reset();
        expected_crc = 7'b0;
        apply_cycle(1, 1);
        // inv = 1 ^ 0 = 1
        compute_expected(1);
        check_crc(expected_crc, "[REQ_FEEDBACK_COMPUTATION] feedback_when_msb_zero_bitval_one");
        $display("  [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_zero_bitval_one: PASS");

        // Test 3: MSB one, bitval zero
        // Create CRC with MSB set
        apply_reset();
        expected_crc = 7'b0;
        // Shift in bits to get MSB set
        apply_cycle(1, 1);
        compute_expected(1);
        apply_cycle(1, 1);
        compute_expected(1);
        apply_cycle(1, 1);
        compute_expected(1);
        apply_cycle(1, 1);
        compute_expected(1);
        apply_cycle(1, 1);
        compute_expected(1);
        apply_cycle(1, 1);
        compute_expected(1);
        apply_cycle(1, 1);
        compute_expected(1);
        // Now MSB should be set
        if (expected_crc[6] !== 1'b1) begin
            $fatal(1, "[REQ_FEEDBACK_COMPUTATION] setup_msb_set: FAIL: MSB not set");
        end
        apply_cycle(0, 1);
        // inv = 0 ^ 1 = 1
        compute_expected(0);
        check_crc(expected_crc, "[REQ_FEEDBACK_COMPUTATION] feedback_when_msb_one_bitval_zero");
        $display("  [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_one_bitval_zero: PASS");

        // Test 4: MSB one, bitval one
        apply_cycle(1, 1);
        // inv = 1 ^ 1 = 0
        compute_expected(1);
        check_crc(expected_crc, "[REQ_FEEDBACK_COMPUTATION] feedback_when_msb_one_bitval_one");
        $display("  [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_one_bitval_one: PASS");

        // ========== [REQ_SHIFT_OPERATION] Tests ==========
        $display("Testing [REQ_SHIFT_OPERATION]...");

        // Test 1: Enabled shift with bitval zero
        apply_reset();
        expected_crc = 7'b0;
        apply_cycle(0, 1);
        compute_expected(0);
        check_crc(expected_crc, "[REQ_SHIFT_OPERATION] enabled_shift_with_bitval_zero");
        $display("  [REQ_SHIFT_OPERATION] enabled_shift_with_bitval_zero: PASS");

        // Test 2: Enabled shift with bitval one
        apply_reset();
        expected_crc = 7'b0;
        apply_cycle(1, 1);
        compute_expected(1);
        check_crc(expected_crc, "[REQ_SHIFT_OPERATION] enabled_shift_with_bitval_one");
        $display("  [REQ_SHIFT_OPERATION] enabled_shift_with_bitval_one: PASS");

        // Test 3: Enabled shift with CRC MSB set
        // Create CRC with MSB set
        apply_reset();
        expected_crc = 7'b0;
        // Shift in bits to get MSB set
        repeat(7) begin
            apply_cycle(1, 1);
            compute_expected(1);
        end
        if (expected_crc[6] !== 1'b1) begin
            $fatal(1, "[REQ_SHIFT_OPERATION] setup_msb_set: FAIL: MSB not set");
        end
        apply_cycle(0, 1);
        compute_expected(0);
        check_crc(expected_crc, "[REQ_SHIFT_OPERATION] enabled_shift_with_crc_msb_set");
        $display("  [REQ_SHIFT_OPERATION] enabled_shift_with_crc_msb_set: PASS");

        // ========== [REQ_XOR_FEEDBACK_UPDATE] Tests ==========
        $display("Testing [REQ_XOR_FEEDBACK_UPDATE]...");

        // Test 1: Enabled feedback zero (inv = 0)
        apply_reset();
        expected_crc = 7'b0;
        apply_cycle(0, 1);
        // inv = 0 ^ 0 = 0
        compute_expected(0);
        check_crc(expected_crc, "[REQ_XOR_FEEDBACK_UPDATE] enabled_feedback_zero");
        $display("  [REQ_XOR_FEEDBACK_UPDATE] enabled_feedback_zero: PASS");

        // Test 2: Enabled feedback one (inv = 1)
        apply_reset();
        expected_crc = 7'b0;
        apply_cycle(1, 1);
        // inv = 1 ^ 0 = 1
        compute_expected(1);
        check_crc(expected_crc, "[REQ_XOR_FEEDBACK_UPDATE] enabled_feedback_one");
        $display("  [REQ_XOR_FEEDBACK_UPDATE] enabled_feedback_one: PASS");

        // Test 3: Enabled feedback one from MSB
        // Create CRC with MSB set
        apply_reset();
        expected_crc = 7'b0;
        repeat(7) begin
            apply_cycle(1, 1);
            compute_expected(1);
        end
        if (expected_crc[6] !== 1'b1) begin
            $fatal(1, "[REQ_XOR_FEEDBACK_UPDATE] setup_msb_set: FAIL: MSB not set");
        end
        apply_cycle(0, 1);
        // inv = 0 ^ 1 = 1
        compute_expected(0);
        check_crc(expected_crc, "[REQ_XOR_FEEDBACK_UPDATE] enabled_feedback_one_from_msb");
        $display("  [REQ_XOR_FEEDBACK_UPDATE] enabled_feedback_one_from_msb: PASS");

        // Test 4: Enabled feedback zero from both one
        apply_cycle(1, 1);
        // inv = 1 ^ 1 = 0
        compute_expected(1);
        check_crc(expected_crc, "[REQ_XOR_FEEDBACK_UPDATE] enabled_feedback_zero_from_both_one");
        $display("  [REQ_XOR_FEEDBACK_UPDATE] enabled_feedback_zero_from_both_one: PASS");

        // ========== Additional edge case tests ==========
        $display("Testing additional edge cases...");

        // Test: Multiple cycles with mixed inputs
        apply_reset();
        expected_crc = 7'b0;
        // Process a sequence of bits
        apply_cycle(1, 1);
        compute_expected(1);
        apply_cycle(0, 1);
        compute_expected(0);
        apply_cycle(1, 1);
        compute_expected(1);
        apply_cycle(1, 1);
        compute_expected(1);
        apply_cycle(0, 1);
        compute_expected(0);
        check_crc(expected_crc, "mixed_sequence_test");
        $display("  mixed_sequence_test: PASS");

        // Test: Enable toggling preserves state
        apply_reset();
        expected_crc = 7'b0;
        apply_cycle(1, 1);
        compute_expected(1);
        apply_cycle(0, 0); // Disable
        check_crc(expected_crc, "enable_toggle_disable");
        apply_cycle(1, 1);
        compute_expected(1);
        check_crc(expected_crc, "enable_toggle_enable");
        $display("  enable_toggle_test: PASS");

        // Test: Reset during operation
        apply_reset();
        expected_crc = 7'b0;
        apply_cycle(1, 1);
        compute_expected(1);
        apply_reset();
        expected_crc = 7'b0;
        check_crc(expected_crc, "reset_during_operation");
        $display("  reset_during_operation: PASS");

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: Simulation timeout");
    end

endmodule
