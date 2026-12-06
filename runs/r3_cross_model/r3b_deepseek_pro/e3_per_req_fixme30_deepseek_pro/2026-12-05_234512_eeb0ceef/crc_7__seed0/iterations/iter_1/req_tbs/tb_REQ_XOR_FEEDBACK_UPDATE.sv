module tb_REQ_XOR_FEEDBACK_UPDATE;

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

    // Expected CRC state (maintained by testbench)
    reg [6:0] expected_crc;

    // Task to apply reset
    task automatic apply_reset();
        RST = 1'b1;
        @(negedge CLK);
        RST = 1'b0;
        expected_crc = 7'h00;
        @(negedge CLK);
    endtask

    // Task to drive a single bit with Enable high and check result
    // Drives stimulus on negedge to avoid races with posedge sampling
    task automatic drive_bit_and_check(input bit val, input [6:0] prev_crc);
        reg inv;
        reg [6:0] computed_next;
        reg [6:0] shifted;

        // Compute expected next CRC based on specification
        inv = val ^ prev_crc[6];
        shifted = {prev_crc[5:0], 1'b0}; // shift right by 1 (logical)
        computed_next = shifted;
        computed_next[3] = prev_crc[2] ^ inv;
        computed_next[0] = inv;

        // Drive stimulus on negedge to ensure stability before posedge
        @(negedge CLK);
        BITVAL = val;
        Enable = 1'b1;

        // Wait for posedge where DUT samples
        @(posedge CLK);

        // Check CRC output after posedge
        if (CRC !== computed_next) begin
            $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] Mismatch after driving BITVAL=%b with prev_crc=0x%02x. Expected 0x%02x, got 0x%02x",
                   val, prev_crc, computed_next, CRC);
        end

        // Update expected CRC
        expected_crc = computed_next;
    endtask

    // Task to drive a single bit with Enable low and check that CRC holds
    task automatic drive_bit_disabled(input bit val);
        @(negedge CLK);
        BITVAL = val;
        Enable = 1'b0;
        @(posedge CLK);
        if (CRC !== expected_crc) begin
            $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] CRC changed when Enable=0. Expected 0x%02x, got 0x%02x",
                   expected_crc, CRC);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        CLK = 1'b0;
        RST = 1'b0;
        BITVAL = 1'b0;
        Enable = 1'b0;
        expected_crc = 7'h00;

        // Apply reset
        apply_reset();

        // Verify reset state
        if (CRC !== 7'h00) begin
            $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] After reset, CRC not zero. Got 0x%02x", CRC);
        end

        // ============================================
        // Scenario: enabled_feedback_zero
        // Description: When inv=0, CRC[3] gets CRC[2]^0 = CRC[2], CRC[0] gets 0.
        // We need a state where inv=0, i.e., BITVAL == CRC[6].
        // Start from reset (CRC=0x00). Drive BITVAL=1 to get non-zero state.
        // prev=0x00, inv=1^0=1, next: shift->0x00, CRC[3]=0^1=1, CRC[0]=1 => 0x09
        // ============================================
        drive_bit_and_check(1'b1, expected_crc); // CRC becomes 0x09

        // Now CRC=0x09 (7'b0001001). CRC[6]=0, CRC[2]=0.
        // Drive BITVAL=0 (so inv = 0 ^ 0 = 0).
        // Expected: shift right -> {0x09[5:0], 1'b0} = 7'b0010010 = 0x12.
        // CRC[3] = prev[2] ^ inv = 0 ^ 0 = 0.
        // CRC[0] = inv = 0.
        // New CRC = 7'b0010010 = 0x12.
        // This is enabled_feedback_zero scenario: inv=0, CRC[3] gets CRC[2], CRC[0] gets 0.
        drive_bit_and_check(1'b0, expected_crc); // CRC becomes 0x12

        // ============================================
        // Scenario: enabled_feedback_one
        // Description: When inv=1, CRC[3] gets CRC[2]^1, CRC[0] gets 1.
        // We need inv=1, i.e., BITVAL != CRC[6].
        // Current CRC=0x12 (7'b0010010). CRC[6]=0, CRC[2]=1.
        // Drive BITVAL=1 (inv = 1 ^ 0 = 1).
        // Expected: shift right -> {0x12[5:0], 1'b0} = 7'b0100100 = 0x24.
        // CRC[3] = prev[2] ^ inv = 1 ^ 1 = 0.
        // CRC[0] = inv = 1.
        // New CRC = 7'b0100101 = 0x25.
        drive_bit_and_check(1'b1, expected_crc); // CRC becomes 0x25

        // ============================================
        // Scenario: enabled_feedback_one_from_msb
        // Description: When CRC[6]=1 and BITVAL=0, inv=1. Tests feedback when MSB is 1.
        // We need a state with CRC[6]=1.
        // Current CRC=0x25 (7'b0100101). CRC[6]=0, CRC[5]=1.
        // Drive BITVAL=0. inv = 0 ^ 0 = 0.
        // Next: shift -> {0x25[5:0], 1'b0} = 7'b1001010 = 0x4A. CRC[6] becomes old CRC[5]=1.
        // CRC[3] = prev[2] ^ inv = 0 ^ 0 = 0.
        // CRC[0] = inv = 0.
        // New CRC = 0x4A (7'b1001010).
        drive_bit_and_check(1'b0, expected_crc); // CRC becomes 0x4A

        // Now CRC=0x4A (7'b1001010). CRC[6]=1, CRC[2]=0.
        // Scenario: enabled_feedback_one_from_msb: BITVAL=0, so inv = 0 ^ 1 = 1.
        // Expected: shift right -> {0x4A[5:0], 1'b0} = 7'b0010100 = 0x14.
        // CRC[3] = prev[2] ^ inv = 0 ^ 1 = 1.
        // CRC[0] = inv = 1.
        // New CRC = 7'b0010111 = 0x17.
        drive_bit_and_check(1'b0, expected_crc); // CRC becomes 0x17

        // ============================================
        // Scenario: enabled_feedback_zero_from_both_one
        // Description: When both BITVAL=1 and CRC[6]=1, inv=0. Tests feedback when both are 1.
        // Current CRC=0x17 (7'b0010111). CRC[6]=0.
        // We need CRC[6]=1 again. Let's get there.
        // Drive BITVAL=1. inv = 1 ^ 0 = 1.
        // Next: shift -> {0x17[5:0], 1'b0} = 7'b0101110 = 0x2E.
        // CRC[3] = prev[2] ^ inv = 1 ^ 1 = 0.
        // CRC[0] = inv = 1.
        // New CRC = 7'b0101111 = 0x2F. CRC[6]=0 still.
        drive_bit_and_check(1'b1, expected_crc); // CRC becomes 0x2F

        // Drive BITVAL=0. inv = 0 ^ 0 = 0.
        // Next: shift -> {0x2F[5:0], 1'b0} = 7'b1011110 = 0x5E. CRC[6]=1.
        // CRC[3] = prev[2] ^ inv = 1 ^ 0 = 1.
        // CRC[0] = inv = 0.
        // New CRC = 7'b1011110 = 0x5E.
        drive_bit_and_check(1'b0, expected_crc); // CRC becomes 0x5E

        // Now CRC=0x5E (7'b1011110). CRC[6]=1, CRC[2]=1.
        // Scenario: enabled_feedback_zero_from_both_one: BITVAL=1, so inv = 1 ^ 1 = 0.
        // Expected: shift right -> {0x5E[5:0], 1'b0} = 7'b0111100 = 0x3C.
        // CRC[3] = prev[2] ^ inv = 1 ^ 0 = 1.
        // CRC[0] = inv = 0.
        // New CRC = 7'b0111100 = 0x3C.
        drive_bit_and_check(1'b1, expected_crc); // CRC becomes 0x3C

        // =============================================
        // Additional corner case: Verify Enable=0 holds state
        // =============================================
        // Current CRC=0x3C. Drive a few bits with Enable=0, CRC should not change.
        drive_bit_disabled(1'b0);
        drive_bit_disabled(1'b1);
        drive_bit_disabled(1'b0);

        // =============================================
        // Additional corner case: Reset during operation
        // =============================================
        // Apply reset asynchronously
        @(negede CLK);
        RST = 1'b1;
        #1; // small delay to allow async reset to propagate
        if (CRC !== 7'h00) begin
            $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] After async reset assertion, CRC not zero. Got 0x%02x", CRC);
        end
        RST = 1'b0;
        expected_crc = 7'h00;
        @(negede CLK);

        // Verify that after reset, normal operation resumes
        // Drive a bit and check
        drive_bit_and_check(1'b1, expected_crc); // CRC becomes 0x09 again

        // ============================================
        // Test complete
        // ============================================
        $display("PASS: [REQ_XOR_FEEDBACK_UPDATE]");
        $finish;
    end

endmodule
