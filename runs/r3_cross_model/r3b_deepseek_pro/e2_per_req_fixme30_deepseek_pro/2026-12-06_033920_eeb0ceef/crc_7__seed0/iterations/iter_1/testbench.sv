`timescale 1ns/1ps

// ===== Requirement Group: REQ_ENABLE_GATING =====
module tb_REQ_ENABLE_GATING;
    reg __req_done = 1'b0;
    // No module ports

    // DUT interface signals
    reg        BITVAL;
    reg        Enable;
    reg        CLK;
    reg        RST;
    wire [6:0] CRC;

    // Local variable for capturing CRC values across scenarios
    logic [6:0] captured_crc;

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

    // Task to apply reset and release it
    task automatic apply_reset;
        RST    = 1'b1;
        Enable = 1'b0;
        BITVAL = 1'b0;
        @(negedge CLK);
        @(negedge CLK);
        RST    = 1'b0;
        @(negedge CLK);
    endtask

    // Task to run a single clock cycle with given inputs
    // Drives inputs on negedge to avoid races with DUT sampling on posedge
    task automatic run_cycle(input bit val, input bit en);
        @(negedge CLK);
        BITVAL = val;
        Enable = en;
    endtask

    // Task to check CRC value after a posedge has occurred
    task automatic check_crc(input [6:0] expected, input string scenario);
        // Wait for posedge so DUT has sampled and updated
        @(posedge CLK);
        if (CRC !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENABLE_GATING] %s: Expected CRC=0x%h, Got CRC=0x%h",
                   scenario, expected, CRC); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        CLK    = 1'b0;
        RST    = 1'b1;
        Enable = 1'b0;
        BITVAL = 1'b0;

        // Apply reset and release
        apply_reset();

        // Verify reset value is zero (sample after posedge)
        @(posedge CLK);
        if (CRC !== 7'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENABLE_GATING] After reset: Expected CRC=0x00, Got CRC=0x%h", CRC); end
        end

        // ------------------------------------------------------------
        // Scenario: disabled_with_bitval_zero
        // Enable low, BITVAL=0, CRC should retain its value
        // ------------------------------------------------------------
        begin
            // First, set a known non-zero CRC state by enabling and feeding a 1
            run_cycle(1'b1, 1'b1);  // Enable high, BITVAL=1
            @(posedge CLK);
            captured_crc = CRC;

            // Now disable and apply BITVAL=0 for multiple cycles
            run_cycle(1'b0, 1'b0);
            check_crc(captured_crc, "disabled_with_bitval_zero - cycle 1");
            run_cycle(1'b0, 1'b0);
            check_crc(captured_crc, "disabled_with_bitval_zero - cycle 2");
            run_cycle(1'b0, 1'b0);
            check_crc(captured_crc, "disabled_with_bitval_zero - cycle 3");
        end

        // ------------------------------------------------------------
        // Scenario: disabled_with_bitval_one
        // Enable low, BITVAL=1, CRC should retain its value
        // ------------------------------------------------------------
        begin
            // Reset to start fresh
            apply_reset();

            // Enable and feed a single 1 to get non-zero CRC
            run_cycle(1'b1, 1'b1);
            @(posedge CLK);
            captured_crc = CRC;

            // Now disable and apply BITVAL=1 for multiple cycles
            run_cycle(1'b1, 1'b0);
            check_crc(captured_crc, "disabled_with_bitval_one - cycle 1");
            run_cycle(1'b1, 1'b0);
            check_crc(captured_crc, "disabled_with_bitval_one - cycle 2");
            run_cycle(1'b1, 1'b0);
            check_crc(captured_crc, "disabled_with_bitval_one - cycle 3");
        end

        // ------------------------------------------------------------
        // Scenario: disabled_with_nonzero_crc
        // Enable low, CRC already non-zero from previous operations,
        // should retain its value regardless of BITVAL toggling
        // ------------------------------------------------------------
        begin
            // Reset to start fresh
            apply_reset();

            // Feed a sequence of bits to get a non-zero CRC
            // Feed 0x55 (01010101) MSB first: 0,1,0,1,0,1,0,1
            run_cycle(1'b0, 1'b1);
            run_cycle(1'b1, 1'b1);
            run_cycle(1'b0, 1'b1);
            run_cycle(1'b1, 1'b1);
            run_cycle(1'b0, 1'b1);
            run_cycle(1'b1, 1'b1);
            run_cycle(1'b0, 1'b1);
            run_cycle(1'b1, 1'b1);

            // Capture the non-zero CRC
            @(posedge CLK);
            captured_crc = CRC;

            // Now disable and toggle BITVAL, CRC should remain unchanged
            run_cycle(1'b0, 1'b0);
            check_crc(captured_crc, "disabled_with_nonzero_crc - BITVAL=0");
            run_cycle(1'b1, 1'b0);
            check_crc(captured_crc, "disabled_with_nonzero_crc - BITVAL=1");
            run_cycle(1'b0, 1'b0);
            check_crc(captured_crc, "disabled_with_nonzero_crc - BITVAL=0 again");
            run_cycle(1'b1, 1'b0);
            check_crc(captured_crc, "disabled_with_nonzero_crc - BITVAL=1 again");

            // Re-enable to verify CRC can still update after being disabled
            run_cycle(1'b0, 1'b1);
            @(posedge CLK);
            if (CRC === captured_crc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENABLE_GATING] disabled_with_nonzero_crc: CRC did not update after re-enabling"); end
            end
        end

        // All checks passed
        $display("PASS: [REQ_ENABLE_GATING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_FEEDBACK_COMPUTATION =====
module tb_REQ_FEEDBACK_COMPUTATION;
    reg __req_done = 1'b0;

    // DUT signals
    reg        BITVAL;
    reg        Enable;
    reg        CLK;
    reg        RST;
    wire [6:0] CRC;

    // Instantiate DUT
    CRC_7 dut (
        .BITVAL (BITVAL),
        .Enable (Enable),
        .CLK    (CLK),
        .RST    (RST),
        .CRC    (CRC)
    );

    // Clock generation: 10ns period
    always #5 CLK = ~CLK;

    // Task to apply reset and wait for deassertion
    task automatic apply_reset();
        RST = 1'b1;
        @(posedge CLK);
        #1;  // Allow reset to propagate
        RST = 1'b0;
        @(posedge CLK);
        #1;  // Allow deassertion to settle
    endtask

    // Task to drive a single bit with enable high, wait for update, and sample CRC
    task automatic drive_and_sample(
        input       bitval_in,
        input       enable_in,
        output reg [6:0] sampled_crc
    );
        begin
            BITVAL = bitval_in;
            Enable = enable_in;
            @(posedge CLK);
            #1;  // Allow DUT non-blocking assignments to settle
            sampled_crc = CRC;
        end
    endtask

    // Main test sequence
    initial begin
        reg [6:0] captured_crc;

        // Initialize signals
        CLK    = 1'b0;
        RST    = 1'b0;
        Enable = 1'b0;
        BITVAL = 1'b0;

        // Wait for clock stabilization
        #2;

        // Apply reset first
        apply_reset();

        // Verify reset value: CRC should be 0
        captured_crc = CRC;
        if (captured_crc !== 7'b0000000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] After reset, expected CRC=7'b0000000, got %b", captured_crc); end
        end

        // ---------------------------------------------------------------
        // Test scenario: feedback_when_msb_zero_bitval_zero
        // CRC[6]=0 (after reset), BITVAL=0 -> inv = 0 ^ 0 = 0
        // CRC_next = {inv, CRC[6], CRC[5], CRC[4]^inv, CRC[3], CRC[2], CRC[1]}
        //          = {0, 0, 0, 0^0, 0, 0, 0} = 7'b0000000
        // ---------------------------------------------------------------
        drive_and_sample(1'b0, 1'b1, captured_crc);
        if (captured_crc !== 7'b0000000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_zero_bitval_zero: Expected CRC=7'b0000000, got %b", captured_crc); end
        end

        // ---------------------------------------------------------------
        // Test scenario: feedback_when_msb_zero_bitval_one
        // CRC[6]=0 (still 0 from previous), BITVAL=1 -> inv = 1 ^ 0 = 1
        // CRC_next = {1, 0, 0, 0^1, 0, 0, 0} = 7'b1001000
        // ---------------------------------------------------------------
        drive_and_sample(1'b1, 1'b1, captured_crc);
        if (captured_crc !== 7'b1001000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_zero_bitval_one: Expected CRC=7'b1001000, got %b", captured_crc); end
        end

        // Now CRC = 7'b1001000, so CRC[6]=1

        // ---------------------------------------------------------------
        // Test scenario: feedback_when_msb_one_bitval_zero
        // CRC[6]=1, BITVAL=0 -> inv = 0 ^ 1 = 1
        // CRC = 7'b1001000
        // CRC_next = {inv, CRC[6], CRC[5], CRC[4]^inv, CRC[3], CRC[2], CRC[1]}
        //          = {1, 1, 0, 0^1, 1, 0, 0} = 7'b1101100
        // ---------------------------------------------------------------
        drive_and_sample(1'b0, 1'b1, captured_crc);
        if (captured_crc !== 7'b1101100) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_one_bitval_zero: Expected CRC=7'b1101100, got %b", captured_crc); end
        end

        // Now CRC = 7'b1101100, CRC[6]=1

        // ---------------------------------------------------------------
        // Test scenario: feedback_when_msb_one_bitval_one
        // CRC[6]=1, BITVAL=1 -> inv = 1 ^ 1 = 0
        // CRC_next = {0, CRC[6], CRC[5], CRC[4]^0, CRC[3], CRC[2], CRC[1]}
        //          = {0, 1, 1, 0, 1, 1, 0} = 7'b0110110
        // ---------------------------------------------------------------
        drive_and_sample(1'b1, 1'b1, captured_crc);
        if (captured_crc !== 7'b0110110) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_one_bitval_one: Expected CRC=7'b0110110, got %b", captured_crc); end
        end

        // ---------------------------------------------------------------
        // Additional check: Enable=0 should hold state
        // CRC = 7'b0110110, apply BITVAL=1 with Enable=0
        // CRC should remain unchanged
        // ---------------------------------------------------------------
        drive_and_sample(1'b1, 1'b0, captured_crc);
        if (captured_crc !== 7'b0110110) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Enable low should hold state, but CRC changed from 7'b0110110 to %b", captured_crc); end
        end

        // ---------------------------------------------------------------
        // Additional check: Re-enable and verify feedback continues
        // CRC = 7'b0110110, CRC[6]=0, BITVAL=0 -> inv = 0 ^ 0 = 0
        // CRC_next = {0, 1, 1, 0^0, 1, 1, 0} = 7'b0110110 (no change)
        // ---------------------------------------------------------------
        drive_and_sample(1'b0, 1'b1, captured_crc);
        if (captured_crc !== 7'b0110110) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Re-enabled feedback with inv=0: Expected CRC=7'b0110110, got %b", captured_crc); end
        end

        // All tests passed
        $display("PASS: [REQ_FEEDBACK_COMPUTATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_SHIFT_OPERATION =====
module tb_REQ_SHIFT_OPERATION;
    reg __req_done = 1'b0;
    // DUT signals
    reg        BITVAL;
    reg        Enable;
    reg        CLK;
    reg        RST;
    wire [6:0] CRC;

    // Expected CRC tracking
    reg [6:0] expected_crc;

    // Clock generation
    always #5 CLK = ~CLK;

    // DUT instantiation
    CRC_7 dut (
        .BITVAL (BITVAL),
        .Enable (Enable),
        .CLK    (CLK),
        .RST    (RST),
        .CRC    (CRC)
    );

    // Task to apply reset and verify CRC clears
    task automatic apply_reset;
        RST = 1'b1;
        @(posedge CLK);
        #1; // small delay to allow reset to propagate
        if (CRC !== 7'b0000000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] After reset, CRC should be 0, got %b", CRC); end
        end
        expected_crc = 7'b0000000;
        RST = 1'b0;
        @(posedge CLK);
        #1;
    endtask

    // Task to apply one enabled cycle with given bitval and update expected CRC
    task automatic apply_enabled_bit(input logic bit_val);
        reg [6:0] new_crc;
        logic     inv;

        BITVAL = bit_val;
        Enable = 1'b1;
        @(posedge CLK);
        #1;

        // Compute expected CRC using the RTL algorithm:
        // inv = BITVAL ^ CRC[6]
        // new_CRC[6] = inv
        // new_CRC[5] = CRC[6]
        // new_CRC[4] = CRC[5]
        // new_CRC[3] = CRC[4] ^ inv
        // new_CRC[2] = CRC[3]
        // new_CRC[1] = CRC[2]
        // new_CRC[0] = CRC[1]
        inv = bit_val ^ expected_crc[6];
        new_crc[6] = inv;
        new_crc[5] = expected_crc[6];
        new_crc[4] = expected_crc[5];
        new_crc[3] = expected_crc[4] ^ inv;
        new_crc[2] = expected_crc[3];
        new_crc[1] = expected_crc[2];
        new_crc[0] = expected_crc[1];
        expected_crc = new_crc;

        // Check DUT output
        if (CRC !== expected_crc) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] CRC mismatch. Expected %b, got %b", expected_crc, CRC); end
        end
    endtask

    // Task to verify that when Enable is low, CRC does not change
    task automatic check_disabled_hold(input logic bit_val);
        reg [6:0] crc_before;
        BITVAL = bit_val;
        Enable = 1'b0;
        crc_before = CRC;
        @(posedge CLK);
        #1;
        if (CRC !== crc_before) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] CRC changed when Enable was low. Before: %b, After: %b", crc_before, CRC); end
        end
        // expected_crc should not change
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        CLK    = 1'b0;
        RST    = 1'b0;
        BITVAL = 1'b0;
        Enable = 1'b0;
        expected_crc = 7'b0000000;

        // Apply reset to start from known state
        apply_reset;

        // ------------------------------------------------------------
        // Scenario: enabled_shift_with_bitval_zero
        // Description: When reset is inactive and Enable is asserted,
        // the CRC state shifts with polynomial feedback. Test with BITVAL=0.
        // ------------------------------------------------------------
        $display("Test: enabled_shift_with_bitval_zero");
        // Apply several bits with BITVAL=0
        repeat (10) begin
            apply_enabled_bit(1'b0);
        end

        // ------------------------------------------------------------
        // Scenario: enabled_shift_with_bitval_one
        // Description: Test shift operation with BITVAL=1.
        // ------------------------------------------------------------
        $display("Test: enabled_shift_with_bitval_one");
        // Apply several bits with BITVAL=1
        repeat (10) begin
            apply_enabled_bit(1'b1);
        end

        // ------------------------------------------------------------
        // Scenario: enabled_shift_with_crc_msb_set
        // Description: Test shift operation when CRC[6] (MSB) is set.
        // This exercises the inv signal and the XOR at CRC[3].
        // ------------------------------------------------------------
        $display("Test: enabled_shift_with_crc_msb_set");
        // First, reset to clear state
        apply_reset;
        // Apply a sequence that sets CRC[6]. We need to find a bit sequence
        // that results in CRC[6]=1. Let's apply a known pattern.
        // After reset, CRC=0. Apply BITVAL=1:
        // inv = 1 ^ 0 = 1
        // new_CRC = {1, 0, 0, 0^1, 0, 0, 0} = 7'b1001000
        apply_enabled_bit(1'b1);
        // Now CRC[6]=1. Apply another bit with BITVAL=0 to test shift with MSB set.
        // inv = 0 ^ 1 = 1
        // new_CRC = {1, 1, 0, 0^1, 0, 0, 0} = 7'b1101000
        apply_enabled_bit(1'b0);
        // Apply more bits to exercise the feedback path thoroughly
        repeat (8) begin
            apply_enabled_bit(1'b0);
        end

        // ------------------------------------------------------------
        // Additional corner case: Verify that Enable low holds state
        // ------------------------------------------------------------
        $display("Test: disabled_hold_state");
        apply_reset;
        // Apply a few enabled bits to get a non-zero CRC
        apply_enabled_bit(1'b1);
        apply_enabled_bit(1'b0);
        apply_enabled_bit(1'b1);
        // Now disable and apply several clocks with different BITVAL
        check_disabled_hold(1'b0);
        check_disabled_hold(1'b1);
        check_disabled_hold(1'b0);

        // ------------------------------------------------------------
        // Additional corner case: Reset during operation
        // ------------------------------------------------------------
        $display("Test: reset_during_operation");
        apply_reset;
        apply_enabled_bit(1'b1);
        apply_enabled_bit(1'b1);
        // Apply reset
        apply_reset;
        // Verify CRC is 0 and can continue operation
        apply_enabled_bit(1'b0);
        apply_enabled_bit(1'b1);

        // All tests passed
        $display("PASS: [REQ_SHIFT_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_XOR_FEEDBACK_UPDATE =====
module tb_REQ_XOR_FEEDBACK_UPDATE;
    reg __req_done = 1'b0;

    // DUT signals
    reg        BITVAL;
    reg        Enable;
    reg        CLK;
    reg        RST;
    wire [6:0] CRC;

    // Testbench local variables
    reg [6:0]  expected_crc;
    integer    test_num;
    reg        inv_expected;

    // Instantiate the DUT
    CRC_7 u_dut (
        .BITVAL(BITVAL),
        .Enable(Enable),
        .CLK(CLK),
        .RST(RST),
        .CRC(CRC)
    );

    // Clock generation: 10ns period (5ns high, 5ns low)
    always #5 CLK = ~CLK;

    // Task to apply reset and initialize state
    task automatic apply_reset;
        begin
            RST = 1'b1;
            Enable = 1'b0;
            BITVAL = 1'b0;
            @(posedge CLK);
            // After reset, CRC should be 0
            expected_crc = 7'h00;
            if (CRC !== expected_crc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] After reset, CRC=0x%0h, expected 0x%0h", CRC, expected_crc); end
            end
            RST = 1'b0;
            @(posedge CLK);
        end
    endtask

    // Task to apply one enabled cycle with given BITVAL and check result
    task automatic apply_enabled_cycle(input bit bitval_in);
        reg [6:0] next_crc;
        begin
            // Compute expected inv and next CRC before clock edge
            inv_expected = bitval_in ^ expected_crc[6];
            // CRC[3] = CRC[2] ^ inv
            // CRC[0] = inv
            // All other bits shift right: CRC[6] <= CRC[5], CRC[5] <= CRC[4],
            // CRC[4] <= CRC[3], CRC[2] <= CRC[1], CRC[1] <= CRC[0]
            next_crc[6] = expected_crc[5];
            next_crc[5] = expected_crc[4];
            next_crc[4] = expected_crc[3];
            next_crc[3] = expected_crc[2] ^ inv_expected;
            next_crc[2] = expected_crc[1];
            next_crc[1] = expected_crc[0];
            next_crc[0] = inv_expected;
            expected_crc = next_crc;

            // Drive inputs away from clock edge
            BITVAL = bitval_in;
            Enable = 1'b1;
            @(posedge CLK);

            // Check CRC output after clock edge
            if (CRC !== expected_crc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] After enabled cycle with BITVAL=%0b, CRC=0x%0h, expected 0x%0h", bitval_in, CRC, expected_crc); end
            end
        end
    endtask

    // Task to apply a disabled cycle (Enable=0) and verify CRC is unchanged
    task automatic apply_disabled_cycle(input bit bitval_in);
        begin
            BITVAL = bitval_in;
            Enable = 1'b0;
            @(posedge CLK);
            if (CRC !== expected_crc) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] After disabled cycle, CRC changed to 0x%0h, expected unchanged 0x%0h", CRC, expected_crc); end
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        CLK = 1'b0;
        RST = 1'b0;
        Enable = 1'b0;
        BITVAL = 1'b0;
        expected_crc = 7'h00;
        test_num = 0;

        // Wait for initial stabilization
        #2;

        // Apply reset to start from known state
        apply_reset();

        // ============================================
        // Test Scenario 1: enabled_feedback_zero
        // Description: When inv=0 (BITVAL=0 and CRC[6]=0), verify that
        // CRC[3] = CRC[2] XOR 0 = CRC[2], and CRC[0] = 0.
        // ============================================
        $display("Starting Test: enabled_feedback_zero");
        test_num = 1;

        // Start from reset state: CRC = 0x00, so CRC[6]=0
        // Apply BITVAL=0 => inv = 0 ^ 0 = 0
        // Expected: CRC shifts right, CRC[3]=CRC[2]^0=0, CRC[0]=0
        // New CRC = {0,0,0,0,0,0,0} = 0x00
        apply_enabled_cycle(1'b0);

        // Now CRC is still 0x00. Let's set a non-zero state to better test.
        // Apply BITVAL=1 with CRC[6]=0 => inv = 1 ^ 0 = 1
        // Expected: CRC = {0,0,0,0^1,0,0,1} = {0,0,0,1,0,0,1} = 0x09
        apply_enabled_cycle(1'b1);
        // Now CRC = 0x09 (binary 0001001), so CRC[6]=0, CRC[2]=0

        // Now apply BITVAL=0 with CRC[6]=0 => inv = 0 ^ 0 = 0
        // Expected: CRC[3] = CRC[2] ^ 0 = 0 ^ 0 = 0
        // CRC[0] = 0
        // New CRC = {CRC[5],CRC[4],CRC[3],CRC[2]^0,CRC[1],CRC[0],0}
        // = {0,0,0,0,1,0,0} = 0x04
        apply_enabled_cycle(1'b0);

        $display("PASS: enabled_feedback_zero");

        // ============================================
        // Test Scenario 2: enabled_feedback_one
        // Description: When inv=1 (BITVAL=1 and CRC[6]=0), verify that
        // CRC[3] = CRC[2] XOR 1, and CRC[0] = 1.
        // ============================================
        $display("Starting Test: enabled_feedback_one");
        test_num = 2;

        // Reset and set up a known state
        apply_reset();
        // CRC = 0x00, CRC[6]=0, CRC[2]=0
        // Apply BITVAL=1 => inv = 1 ^ 0 = 1
        // Expected: CRC[3] = 0 ^ 1 = 1, CRC[0] = 1
        // New CRC = {0,0,0,1,0,0,1} = 0x09
        apply_enabled_cycle(1'b1);

        // Now CRC = 0x09 (0001001), CRC[6]=0, CRC[2]=0
        // Apply BITVAL=1 again => inv = 1 ^ 0 = 1
        // Expected: CRC[3] = CRC[2] ^ 1 = 0 ^ 1 = 1
        // CRC[0] = 1
        // New CRC = {CRC[5],CRC[4],CRC[3],CRC[2]^1,CRC[1],CRC[0],1}
        // = {0,0,0,1,1,0,1} = 0x0D
        apply_enabled_cycle(1'b1);

        $display("PASS: enabled_feedback_one");

        // ============================================
        // Test Scenario 3: enabled_feedback_one_from_msb
        // Description: When inv=1 because BITVAL=0 and CRC[6]=1,
        // verify that CRC[3] = CRC[2] XOR 1, and CRC[0] = 1.
        // ============================================
        $display("Starting Test: enabled_feedback_one_from_msb");
        test_num = 3;

        // We need to reach a state where CRC[6]=1.
        // Start from reset, apply sequence to set CRC[6]=1.
        apply_reset();
        // Apply BITVAL=1 repeatedly to build up to CRC[6]=1.
        // Cycle 1: BITVAL=1, CRC=0x00 => inv=1, new CRC = {0,0,0,1,0,0,1} = 0x09
        apply_enabled_cycle(1'b1);
        // Cycle 2: BITVAL=1, CRC=0x09 => inv=1^0=1, new CRC = {0,0,0,1,1,0,1} = 0x0D
        apply_enabled_cycle(1'b1);
        // Cycle 3: BITVAL=1, CRC=0x0D = 7'b000_1101
        //   CRC[6]=0, CRC[5]=0, CRC[4]=0, CRC[3]=1, CRC[2]=1, CRC[1]=0, CRC[0]=1
        //   inv = 1 ^ 0 = 1
        //   CRC[3] = CRC[2] ^ 1 = 1 ^ 1 = 0
        //   CRC[0] = 1
        //   New CRC = {0,0,1,0,0,1,1} = 7'b001_0011 = 0x13
        apply_enabled_cycle(1'b1);
        // Cycle 4: BITVAL=1, CRC=0x13 = 7'b001_0011
        //   CRC[6]=0, CRC[5]=0, CRC[4]=1, CRC[3]=0, CRC[2]=0, CRC[1]=1, CRC[0]=1
        //   inv = 1 ^ 0 = 1
        //   CRC[3] = CRC[2] ^ 1 = 0 ^ 1 = 1
        //   CRC[0] = 1
        //   New CRC = {0,1,0,1,1,1,1} = 7'b010_1111 = 0x2F
        apply_enabled_cycle(1'b1);
        // Cycle 5: BITVAL=1, CRC=0x2F = 7'b010_1111
        //   CRC[6]=0, CRC[5]=1, CRC[4]=0, CRC[3]=1, CRC[2]=1, CRC[1]=1, CRC[0]=1
        //   inv = 1 ^ 0 = 1
        //   CRC[3] = CRC[2] ^ 1 = 1 ^ 1 = 0
        //   CRC[0] = 1
        //   New CRC = {1,0,1,0,1,1,1} = 7'b101_0111 = 0x57
        apply_enabled_cycle(1'b1);
        // Now CRC = 0x57 = 7'b101_0111, so CRC[6]=1. Good!

        // Now test enabled_feedback_one_from_msb:
        // CRC[6]=1, we apply BITVAL=0 => inv = 0 ^ 1 = 1
        // Expected: CRC[3] = CRC[2] ^ 1, CRC[0] = 1
        // CRC = 0x57 = 7'b101_0111
        // CRC[6]=1, CRC[5]=0, CRC[4]=1, CRC[3]=0, CRC[2]=1, CRC[1]=1, CRC[0]=1
        // inv = 0 ^ 1 = 1
        // CRC[3] = CRC[2] ^ 1 = 1 ^ 1 = 0
        // CRC[0] = 1
        // New CRC = {CRC[5],CRC[4],CRC[3],CRC[2]^1,CRC[1],CRC[0],1}
        // = {0,1,0,0,1,1,1} = 7'b010_0111 = 0x27
        apply_enabled_cycle(1'b0);

        $display("PASS: enabled_feedback_one_from_msb");

        // ============================================
        // Test Scenario 4: enabled_feedback_zero_from_both_one
        // Description: When inv=0 because BITVAL=1 and CRC[6]=1,
        // verify that CRC[3] = CRC[2] XOR 0 = CRC[2], and CRC[0] = 0.
        // ============================================
        $display("Starting Test: enabled_feedback_zero_from_both_one");
        test_num = 4;

        // We need CRC[6]=1 again. Let's set it up.
        apply_reset();
        // Use the same sequence as before to get CRC[6]=1
        apply_enabled_cycle(1'b1); // CRC=0x09
        apply_enabled_cycle(1'b1); // CRC=0x0D
        apply_enabled_cycle(1'b1); // CRC=0x13
        apply_enabled_cycle(1'b1); // CRC=0x2F
        apply_enabled_cycle(1'b1); // CRC=0x57, CRC[6]=1

        // Now test enabled_feedback_zero_from_both_one:
        // CRC[6]=1, we apply BITVAL=1 => inv = 1 ^ 1 = 0
        // Expected: CRC[3] = CRC[2] ^ 0 = CRC[2], CRC[0] = 0
        // CRC = 0x57 = 7'b101_0111
        // CRC[6]=1, CRC[5]=0, CRC[4]=1, CRC[3]=0, CRC[2]=1, CRC[1]=1, CRC[0]=1
        // inv = 1 ^ 1 = 0
        // CRC[3] = CRC[2] ^ 0 = 1 ^ 0 = 1
        // CRC[0] = 0
        // New CRC = {CRC[5],CRC[4],CRC[3],CRC[2]^0,CRC[1],CRC[0],0}
        // = {0,1,0,1,1,1,0} = 7'b010_1110 = 0x2E
        apply_enabled_cycle(1'b1);

        $display("PASS: enabled_feedback_zero_from_both_one");

        // ============================================
        // Additional corner case: Verify that Enable=0 preserves state
        // ============================================
        $display("Starting Test: disable_preserves_state");
        test_num = 5;

        apply_reset();
        // Set a known state
        apply_enabled_cycle(1'b1); // CRC=0x09
        apply_enabled_cycle(1'b0); // CRC=0x04

        // Now disable and apply some BITVAL, CRC should not change
        apply_disabled_cycle(1'b1);
        apply_disabled_cycle(1'b0);
        apply_disabled_cycle(1'b1);

        // Re-enable and verify state is still correct
        apply_enabled_cycle(1'b0);

        $display("PASS: disable_preserves_state");

        // ============================================
        // Additional corner case: Verify reset during operation
        // ============================================
        $display("Starting Test: reset_during_operation");
        test_num = 6;

        apply_reset();
        // Set a non-zero state
        apply_enabled_cycle(1'b1);
        apply_enabled_cycle(1'b1);

        // Apply reset
        RST = 1'b1;
        @(posedge CLK);
        expected_crc = 7'h00;
        if (CRC !== expected_crc) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] After reset during operation, CRC=0x%0h, expected 0x%0h", CRC, expected_crc); end
        end
        RST = 1'b0;
        @(posedge CLK);

        $display("PASS: reset_during_operation");

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_XOR_FEEDBACK_UPDATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module crc_7_combined_tb;
    tb_REQ_ENABLE_GATING u_REQ_ENABLE_GATING();
    tb_REQ_FEEDBACK_COMPUTATION u_REQ_FEEDBACK_COMPUTATION();
    tb_REQ_SHIFT_OPERATION u_REQ_SHIFT_OPERATION();
    tb_REQ_XOR_FEEDBACK_UPDATE u_REQ_XOR_FEEDBACK_UPDATE();

    initial begin
        wait (u_REQ_ENABLE_GATING.__req_done && u_REQ_FEEDBACK_COMPUTATION.__req_done && u_REQ_SHIFT_OPERATION.__req_done && u_REQ_XOR_FEEDBACK_UPDATE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
