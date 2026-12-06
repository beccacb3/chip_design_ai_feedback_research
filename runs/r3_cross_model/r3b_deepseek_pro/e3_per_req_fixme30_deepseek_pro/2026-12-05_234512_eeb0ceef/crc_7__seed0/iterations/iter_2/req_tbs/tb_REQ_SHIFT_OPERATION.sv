module tb_REQ_SHIFT_OPERATION;

    // DUT signals
    reg        BITVAL;
    reg        Enable;
    reg        CLK;
    reg        RST;
    wire [6:0] CRC;

    // DUT instantiation
    CRC_7 dut (
        .BITVAL (BITVAL),
        .Enable (Enable),
        .CLK    (CLK),
        .RST    (RST),
        .CRC    (CRC)
    );

    // Clock generation: 10 time units period
    always #5 CLK = ~CLK;

    // Expected CRC tracking
    reg [6:0] expected_crc;

    // Task to apply reset and verify CRC clears
    task automatic apply_reset;
        RST = 1'b1;
        @(negedge CLK);
        RST = 1'b0;
        @(posedge CLK);
        #1;
        expected_crc = 7'h00;
        if (CRC !== expected_crc) begin
            $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] After reset, CRC expected 0, got %b", CRC);
        end
    endtask

    // Task to apply one enabled cycle with given bitval and update expected CRC
    // The DUT performs a right shift: bits move toward lower indices.
    // CRC[6] gets inv, CRC[5] gets old CRC[6], ..., CRC[3] gets old CRC[4] ^ inv, ...
    task automatic apply_enabled_cycle(input bit val);
        bit inv;
        reg [6:0] old_crc;
        BITVAL = val;
        Enable = 1'b1;
        @(negedge CLK);
        // Save old CRC before posedge updates it
        old_crc = expected_crc;
        // inv = BITVAL ^ CRC[6] (old CRC[6])
        inv = val ^ old_crc[6];
        // Right shift: bits move toward lower indices
        // CRC[6] <= inv
        // CRC[5] <= old CRC[6]
        // CRC[4] <= old CRC[5]
        // CRC[3] <= old CRC[4] ^ inv
        // CRC[2] <= old CRC[3]
        // CRC[1] <= old CRC[2]
        // CRC[0] <= old CRC[1]
        expected_crc[6] = inv;
        expected_crc[5] = old_crc[6];
        expected_crc[4] = old_crc[5];
        expected_crc[3] = old_crc[4] ^ inv;
        expected_crc[2] = old_crc[3];
        expected_crc[1] = old_crc[2];
        expected_crc[0] = old_crc[1];
        @(posedge CLK);
        #1;
        if (CRC !== expected_crc) begin
            $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] After enabled cycle with BITVAL=%b, CRC expected %b, got %b",
                   val, expected_crc, CRC);
        end
    endtask

    // Task to apply one disabled cycle (Enable=0) and verify CRC unchanged
    task automatic apply_disabled_cycle(input bit val);
        BITVAL = val;
        Enable = 1'b0;
        @(negedge CLK);
        @(posedge CLK);
        #1;
        if (CRC !== expected_crc) begin
            $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] After disabled cycle, CRC changed from %b to %b",
                   expected_crc, CRC);
        end
    endtask

    // Task to run a sequence of enabled cycles and check final CRC
    task automatic run_sequence(input bit [7:0] bits, input int num_bits);
        int i;
        for (i = 0; i < num_bits; i++) begin
            apply_enabled_cycle(bits[i]);
        end
    endtask

    // Main test procedure
    initial begin
        // Declare all local variables before any procedural statements
        reg [6:0] saved_crc;
        int i;

        // Initialize signals
        CLK    = 1'b0;
        RST    = 1'b0;
        BITVAL = 1'b0;
        Enable = 1'b0;
        expected_crc = 7'h00;

        // Apply reset to start from known state
        apply_reset();

        // ------------------------------------------------------------
        // Scenario 1: enabled_shift_with_bitval_zero
        // Feed a sequence of zeros and verify shift behavior
        // ------------------------------------------------------------
        $display("Test: enabled_shift_with_bitval_zero");
        // After reset, CRC=0. Feed 8 zeros.
        run_sequence(8'b00000000, 8);
        // Expected CRC after 8 zeros: all zeros remain zero
        if (CRC !== 7'h00) begin
            $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] After 8 zero bits, CRC expected 0, got %b", CRC);
        end

        // Reset and test with non-zero initial CRC by feeding ones first
        apply_reset();
        // Feed a single 1 to set some bits
        apply_enabled_cycle(1'b1);
        // Now feed zeros and verify shift with inv = 0 ^ CRC[6]
        // inv = CRC[6], so feedback depends on MSB
        for (i = 0; i < 7; i++) begin
            apply_enabled_cycle(1'b0);
        end
        // After 7 zeros, the original 1 should have shifted out
        // and CRC should be all zeros again (since inv=0 when MSB=0)
        if (CRC !== 7'h00) begin
            $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] After shifting out the 1 with zeros, CRC expected 0, got %b", CRC);
        end

        // ------------------------------------------------------------
        // Scenario 2: enabled_shift_with_bitval_one
        // Feed a sequence of ones and verify shift behavior
        // ------------------------------------------------------------
        $display("Test: enabled_shift_with_bitval_one");
        apply_reset();
        // Feed 8 ones
        run_sequence(8'b11111111, 8);
        // Expected CRC after 8 ones can be computed step by step
        // We already track expected_crc, so just check it matches
        if (CRC !== expected_crc) begin
            $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] After 8 one bits, CRC mismatch: expected %b, got %b",
                   expected_crc, CRC);
        end

        // ------------------------------------------------------------
        // Scenario 3: enabled_shift_with_crc_msb_set
        // Specifically test when CRC[6] is set and observe feedback
        // ------------------------------------------------------------
        $display("Test: enabled_shift_with_crc_msb_set");
        apply_reset();
        // Feed bits to set CRC[6] high. With polynomial feedback,
        // feeding a 1 when CRC=0 sets CRC[6]=1 (inv=1^0=1)
        apply_enabled_cycle(1'b1);
        // Now CRC[6] should be 1. Verify
        if (CRC[6] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] Expected CRC[6] to be set after first 1, got %b", CRC);
        end
        // Now feed a 0 while CRC[6]=1. inv = 0 ^ 1 = 1
        // This should cause XOR at CRC[3] position
        apply_enabled_cycle(1'b0);
        // Verify CRC updated correctly
        if (CRC !== expected_crc) begin
            $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] After feeding 0 with CRC[6]=1, CRC mismatch: expected %b, got %b",
                   expected_crc, CRC);
        end

        // Additional corner: feed 1 while CRC[6]=1, inv = 1^1 = 0
        // First set CRC[6]=1 again
        apply_reset();
        apply_enabled_cycle(1'b1);  // CRC[6]=1
        apply_enabled_cycle(1'b1);  // inv=1^1=0, no XOR at CRC[3]
        if (CRC !== expected_crc) begin
            $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] After feeding 1 with CRC[6]=1, CRC mismatch: expected %b, got %b",
                   expected_crc, CRC);
        end

        // ------------------------------------------------------------
        // Additional checks: disable behavior during shift
        // ------------------------------------------------------------
        $display("Test: disable during shift preserves state");
        apply_reset();
        apply_enabled_cycle(1'b1);
        // Save state
        saved_crc = CRC;
        // Apply disabled cycle
        apply_disabled_cycle(1'b0);
        if (CRC !== saved_crc) begin
            $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] Disable did not preserve CRC state");
        end
        // Apply another disabled cycle with different BITVAL
        apply_disabled_cycle(1'b1);
        if (CRC !== saved_crc) begin
            $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] Disable with BITVAL=1 altered CRC state");
        end

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_SHIFT_OPERATION]");
        $finish;
    end

endmodule
