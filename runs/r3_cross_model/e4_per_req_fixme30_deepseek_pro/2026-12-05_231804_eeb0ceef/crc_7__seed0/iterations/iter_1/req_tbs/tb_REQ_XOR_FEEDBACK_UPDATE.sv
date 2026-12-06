module tb_REQ_XOR_FEEDBACK_UPDATE;

    // DUT signals
    reg        BITVAL;
    reg        Enable;
    reg        CLK;
    reg        RST;
    wire [6:0] CRC;

    // DUT instantiation
    CRC_7 dut (
        .BITVAL(BITVAL),
        .Enable(Enable),
        .CLK(CLK),
        .RST(RST),
        .CRC(CRC)
    );

    // Clock generation: 10 time units period
    always #5 CLK = ~CLK;

    // Expected CRC tracking
    reg [6:0] expected_crc;

    // Task to apply reset and verify CRC is cleared
    task automatic apply_reset();
        // Assert asynchronous reset
        RST = 1'b1;
        Enable = 1'b0;
        BITVAL = 1'b0;
        // Wait for reset to take effect (asynchronous, so no edge needed)
        #1;
        // Check that CRC is cleared by asynchronous reset
        if (CRC !== 7'b0000000) begin
            $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] After reset, CRC should be 0, got %b", CRC);
        end
        expected_crc = 7'b0000000;
        // Deassert reset away from clock edge
        @(negedge CLK);
        RST = 1'b0;
        // Wait one full cycle with RST low before returning
        @(posedge CLK);
        // Verify CRC remains 0 after reset deassertion
        if (CRC !== 7'b0000000) begin
            $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] After reset deassertion, CRC should remain 0, got %b", CRC);
        end
    endtask

    // Task to apply one enabled cycle with given BITVAL and update expected CRC
    task automatic apply_enabled_cycle(input bit val);
        reg inv;
        reg [6:0] next_crc;

        // Drive inputs away from clock edge (during clock low phase)
        @(negedge CLK);
        BITVAL = val;
        Enable = 1'b1;
        RST = 1'b0;

        // Compute expected next CRC based on specification:
        // inv = BITVAL ^ CRC[6]
        // CRC[3] = CRC[2] ^ inv
        // CRC[0] = inv
        // All other bits shift right:
        // new_CRC[6] = old_CRC[5]
        // new_CRC[5] = old_CRC[4]
        // new_CRC[4] = old_CRC[3]
        // new_CRC[3] = old_CRC[2] ^ inv
        // new_CRC[2] = old_CRC[1]
        // new_CRC[1] = old_CRC[0]
        // new_CRC[0] = inv
        inv = val ^ expected_crc[6];
        next_crc[6] = expected_crc[5];
        next_crc[5] = expected_crc[4];
        next_crc[4] = expected_crc[3];
        next_crc[3] = expected_crc[2] ^ inv;
        next_crc[2] = expected_crc[1];
        next_crc[1] = expected_crc[0];
        next_crc[0] = inv;

        expected_crc = next_crc;

        // Wait for clock edge where DUT samples
        @(posedge CLK);
        // Small delay to allow output to settle
        #1;

        // Check CRC output
        if (CRC !== expected_crc) begin
            $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] After enabled cycle with BITVAL=%b, expected CRC=%b, got %b",
                   val, expected_crc, CRC);
        end
    endtask

    // Task to apply a disabled cycle (Enable=0) and verify CRC holds
    task automatic apply_disabled_cycle(input bit val);
        // Drive inputs away from clock edge
        @(negedge CLK);
        BITVAL = val;
        Enable = 1'b0;
        RST = 1'b0;

        @(posedge CLK);
        #1;

        if (CRC !== expected_crc) begin
            $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] During disabled cycle, CRC changed from %b to %b",
                   expected_crc, CRC);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        CLK = 1'b0;
        RST = 1'b1;
        Enable = 1'b0;
        BITVAL = 1'b0;
        expected_crc = 7'b0000000;

        // Wait for first clock edge with reset asserted
        @(posedge CLK);
        #1;
        // Verify reset cleared CRC
        if (CRC !== 7'b0000000) begin
            $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] Initial reset failed, CRC=%b", CRC);
        end

        // Deassert reset
        @(negedge CLK);
        RST = 1'b0;
        @(posedge CLK);
        #1;

        // Scenario 1: enabled_feedback_zero
        // inv = 0, so BITVAL == CRC[6]. Start from CRC=0, apply BITVAL=0.
        $display("Scenario: enabled_feedback_zero");
        apply_reset();
        // CRC=0, BITVAL=0 => inv=0^0=0
        apply_enabled_cycle(1'b0);
        // Expected: CRC[3]=0^0=0, CRC[0]=0, shift: CRC=0
        if (expected_crc !== 7'b0000000) begin
            $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] enabled_feedback_zero: expected CRC=0, got %b", expected_crc);
        end

        // Scenario 2: enabled_feedback_one
        // inv = 1, so BITVAL != CRC[6]. Start from CRC=0, apply BITVAL=1.
        $display("Scenario: enabled_feedback_one");
        apply_reset();
        apply_enabled_cycle(1'b1);
        // Expected: inv=1^0=1, CRC[3]=0^1=1, CRC[0]=1, shift: CRC=7'b0001001
        if (expected_crc !== 7'b0001001) begin
            $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] enabled_feedback_one: expected CRC=0001001, got %b", expected_crc);
        end

        // Scenario 3: enabled_feedback_one_from_msb
        // inv = 1 from MSB=1 and BITVAL=0. Need CRC[6]=1.
        // Sequence to get MSB=1 from reset: 1, 0, 0, 0 yields CRC=1001000
        $display("Scenario: enabled_feedback_one_from_msb");
        apply_reset();
        apply_enabled_cycle(1'b1); // -> 0001001
        apply_enabled_cycle(1'b0); // -> 0010010
        apply_enabled_cycle(1'b0); // -> 0100100
        apply_enabled_cycle(1'b0); // -> 1001000
        // Now CRC[6]=1, apply BITVAL=0 => inv=0^1=1
        apply_enabled_cycle(1'b0);
        // Expected CRC after this cycle is verified inside apply_enabled_cycle

        // Scenario 4: enabled_feedback_zero_from_both_one
        // inv=0 from BITVAL=1 and CRC[6]=1.
        $display("Scenario: enabled_feedback_zero_from_both_one");
        apply_reset();
        // Get to state with MSB=1 again: 1, 0, 0, 0
        apply_enabled_cycle(1'b1);
        apply_enabled_cycle(1'b0);
        apply_enabled_cycle(1'b0);
        apply_enabled_cycle(1'b0); // CRC=1001000
        // Now apply BITVAL=1, CRC[6]=1 => inv=1^1=0
        apply_enabled_cycle(1'b1);
        // Verified by task

        // Additional corner cases: verify that when Enable=0, CRC holds even if BITVAL changes.
        $display("Scenario: disabled_hold");
        apply_reset();
        apply_enabled_cycle(1'b1); // CRC=0001001
        apply_disabled_cycle(1'b0); // should hold
        apply_disabled_cycle(1'b1); // should hold
        // Verify that after disabled cycles, enabling again continues correctly.
        apply_enabled_cycle(1'b0); // should update from held state
        // Expected: from 0001001, B=0 => inv=0^0=0, new CRC=0010010
        if (expected_crc !== 7'b0010010) begin
            $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] After disable/enable, CRC mismatch, expected %b, got %b",
                   expected_crc, CRC);
        end

        // Verify that reset during operation clears CRC asynchronously.
        $display("Scenario: reset_during_operation");
        apply_reset();
        apply_enabled_cycle(1'b1);
        apply_enabled_cycle(1'b1);
        // Apply asynchronous reset
        RST = 1'b1;
        #1;
        if (CRC !== 7'b0000000) begin
            $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] Asynchronous reset during operation failed, CRC=%b", CRC);
        end
        expected_crc = 7'b0000000;
        // Deassert reset and verify operation resumes correctly
        @(negedge CLK);
        RST = 1'b0;
        @(posedge CLK);
        #1;
        apply_enabled_cycle(1'b1);
        if (expected_crc !== 7'b0001001) begin
            $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] After reset and enable, CRC mismatch, expected %b, got %b",
                   expected_crc, CRC);
        end

        // All checks passed
        $display("PASS: [REQ_XOR_FEEDBACK_UPDATE]");
        $finish;
    end

endmodule
