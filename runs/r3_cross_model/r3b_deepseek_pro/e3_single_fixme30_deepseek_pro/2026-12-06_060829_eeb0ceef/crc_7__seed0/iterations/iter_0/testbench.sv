`timescale 1ns / 1ps

module tb_CRC_7;
    // DUT signals
    reg        BITVAL;
    reg        Enable;
    reg        CLK;
    reg        RST;
    wire [6:0] CRC;

    // Testbench variables
    reg [6:0]  expected_crc;
    reg        inv_expected;
    integer    test_num;
    integer    i;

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

    // Task to apply reset and check
    task automatic check_reset();
        begin
            // [REQ_ASYNC_RESET] reset_asserted
            RST = 1'b1;
            #1; // small delay for async reset propagation
            if (CRC !== 7'b0000000) begin
                $fatal(1, "FAIL [REQ_ASYNC_RESET]: After RST asserted, CRC should be 0, got %b", CRC);
            end
            expected_crc = 7'b0000000;
        end
    endtask

    // Task to release reset
    task automatic release_reset();
        begin
            RST = 1'b0;
            #1;
        end
    endtask

    // Task to apply a clock cycle with given inputs and check results
    // This task drives inputs, waits for posedge, then checks outputs
    task automatic apply_cycle(
        input bit bitval_in,
        input bit enable_in,
        input bit check_enable
    );
        reg [6:0] prev_crc;
        reg       inv_calc;
        begin
            // Drive inputs before clock edge
            BITVAL = bitval_in;
            Enable = enable_in;
            prev_crc = expected_crc;

            // Wait for rising edge
            @(posedge CLK);
            #1; // allow DUT to settle

            // Update expected CRC based on specification
            if (RST) begin
                expected_crc = 7'b0000000;
            end else if (Enable) begin
                // inv = BITVAL ^ CRC[6]
                inv_calc = bitval_in ^ prev_crc[6];
                // Shift right: new CRC[6:1] = old CRC[5:0]
                // new CRC[0] = inv
                // new CRC[3] = old CRC[2] ^ inv
                expected_crc[6:1] = prev_crc[5:0];
                expected_crc[0] = inv_calc;
                expected_crc[3] = prev_crc[2] ^ inv_calc;
            end else begin
                // Enable low: CRC retains value
                expected_crc = prev_crc;
            end

            // Check if required
            if (check_enable) begin
                if (CRC !== expected_crc) begin
                    $fatal(1, "FAIL: CRC mismatch. Expected %b, got %b", expected_crc, CRC);
                end
            end
        end
    endtask

    // Task to apply multiple cycles with same enable, checking each
    task automatic apply_sequence(
        input bit [7:0] bitstream,
        input bit       enable_val,
        input integer   num_bits
    );
        integer j;
        begin
            for (j = 0; j < num_bits; j = j + 1) begin
                apply_cycle(bitstream[j], enable_val, 1'b1);
            end
        end
    endtask

    // Task to verify feedback computation combinational behavior
    task automatic check_feedback_comb(
        input bit bitval_in,
        input bit [6:0] crc_state
    );
        reg expected_inv;
        begin
            // Force CRC state by applying reset then specific sequence?
            // We'll set up state via DUT operations, then check inv indirectly
            // through CRC update behavior.
            // For direct combinational check, we can observe CRC update
            // after one cycle with known state.
            // This is covered in sequential tests.
            // Here we just document the expected inv value.
            expected_inv = bitval_in ^ crc_state[6];
            // This will be verified in apply_cycle when we check CRC update.
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        CLK = 1'b0;
        RST = 1'b0;
        BITVAL = 1'b0;
        Enable = 1'b0;
        expected_crc = 7'b0000000;
        test_num = 0;

        // Apply reset initially to establish known state
        #10;
        RST = 1'b1;
        #10;
        RST = 1'b0;
        #10;

        // ============================================
        // [REQ_ASYNC_RESET] Tests
        // ============================================
        $display("Running [REQ_ASYNC_RESET] tests...");

        // Test 1: reset_asserted - RST high clears CRC
        // First, get a non-zero CRC
        Enable = 1'b1;
        BITVAL = 1'b1;
        apply_cycle(1'b1, 1'b1, 1'b1); // CRC becomes non-zero
        apply_cycle(1'b1, 1'b1, 1'b1); // CRC becomes non-zero
        // Now assert reset asynchronously
        RST = 1'b1;
        #1;
        if (CRC !== 7'b0000000) begin
            $fatal(1, "FAIL [REQ_ASYNC_RESET] reset_asserted: CRC not cleared to 0, got %b", CRC);
        end
        expected_crc = 7'b0000000;
        RST = 1'b0;
        #10;

        // Test 2: reset_asserted_with_enable - RST high with Enable high
        Enable = 1'b1;
        BITVAL = 1'b1;
        apply_cycle(1'b1, 1'b1, 1'b1); // non-zero CRC
        RST = 1'b1;
        #1;
        if (CRC !== 7'b0000000) begin
            $fatal(1, "FAIL [REQ_ASYNC_RESET] reset_asserted_with_enable: CRC not cleared, got %b", CRC);
        end
        expected_crc = 7'b0000000;
        RST = 1'b0;
        #10;

        // Test 3: reset_asserted_with_bitval - RST high with BITVAL=1
        Enable = 1'b1;
        BITVAL = 1'b1;
        apply_cycle(1'b1, 1'b1, 1'b1); // non-zero CRC
        BITVAL = 1'b1;
        RST = 1'b1;
        #1;
        if (CRC !== 7'b0000000) begin
            $fatal(1, "FAIL [REQ_ASYNC_RESET] reset_asserted_with_bitval: CRC not cleared, got %b", CRC);
        end
        expected_crc = 7'b0000000;
        RST = 1'b0;
        #10;

        $display("[REQ_ASYNC_RESET] tests passed.");

        // ============================================
        // [REQ_ENABLE_GATING] Tests
        // ============================================
        $display("Running [REQ_ENABLE_GATING] tests...");

        // Test 4: disabled_with_bitval_zero
        // First establish non-zero CRC
        RST = 1'b1; #10; RST = 1'b0; #10;
        apply_cycle(1'b1, 1'b1, 1'b1); // non-zero CRC
        // Now disable and apply BITVAL=0
        apply_cycle(1'b0, 1'b0, 1'b1); // CRC should retain
        // Check that CRC didn't change
        // Already checked in apply_cycle

        // Test 5: disabled_with_bitval_one
        apply_cycle(1'b1, 1'b0, 1'b1); // CRC should retain

        // Test 6: disabled_with_nonzero_crc
        // Already have non-zero CRC, disable and check retention
        apply_cycle(1'b0, 1'b0, 1'b1);
        apply_cycle(1'b1, 1'b0, 1'b1);

        $display("[REQ_ENABLE_GATING] tests passed.");

        // ============================================
        // [REQ_FEEDBACK_COMPUTATION] Tests
        // ============================================
        $display("Running [REQ_FEEDBACK_COMPUTATION] tests...");

        // Test 7: feedback_when_msb_zero_bitval_zero
        RST = 1'b1; #10; RST = 1'b0; #10;
        // CRC=0, MSB=0, BITVAL=0 => inv=0
        apply_cycle(1'b0, 1'b1, 1'b1);
        // Expected: CRC shifts right, CRC[0]=0, CRC[3]=CRC[2]^0
        // Since CRC was 0, new CRC should be 0
        if (CRC !== 7'b0000000) begin
            $fatal(1, "FAIL [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_zero_bitval_zero: Expected 0, got %b", CRC);
        end

        // Test 8: feedback_when_msb_zero_bitval_one
        // CRC=0, MSB=0, BITVAL=1 => inv=1
        apply_cycle(1'b1, 1'b1, 1'b1);
        // Expected: CRC[6:1]=0, CRC[0]=1, CRC[3]=0^1=1 => 7'b0001001
        if (CRC !== 7'b0001001) begin
            $fatal(1, "FAIL [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_zero_bitval_one: Expected 7'b0001001, got %b", CRC);
        end

        // Test 9: feedback_when_msb_one_bitval_zero
        // Need CRC[6]=1. Let's build state.
        RST = 1'b1; #10; RST = 1'b0; #10;
        // Apply sequence to get MSB=1
        // Start with BITVAL=1 to get CRC[0]=1, then shift to MSB
        apply_cycle(1'b1, 1'b1, 1'b1); // CRC = 7'b0001001
        apply_cycle(1'b0, 1'b1, 1'b1); // shift: CRC[6]=0, CRC[5:1]=000100, CRC[0]=inv=0^0=0, CRC[3]=CRC[2]^0=0 => 7'b0000100
        apply_cycle(1'b0, 1'b1, 1'b1); // shift: CRC[6]=0, CRC[5:1]=000010, CRC[0]=0, CRC[3]=0 => 7'b0000010
        apply_cycle(1'b0, 1'b1, 1'b1); // shift: CRC[6]=0, CRC[5:1]=000001, CRC[0]=0, CRC[3]=0 => 7'b0000001
        apply_cycle(1'b0, 1'b1, 1'b1); // shift: CRC[6]=0, CRC[5:1]=000000, CRC[0]=0, CRC[3]=0 => 7'b0000000
        // Need a different approach: apply BITVAL=1 multiple times to get MSB=1
        RST = 1'b1; #10; RST = 1'b0; #10;
        apply_cycle(1'b1, 1'b1, 1'b1); // CRC=7'b0001001
        apply_cycle(1'b1, 1'b1, 1'b1); // CRC[6]=0, CRC[5:1]=000100, CRC[0]=inv=1^0=1, CRC[3]=CRC[2]^1=0^1=1 => 7'b0001011
        apply_cycle(1'b1, 1'b1, 1'b1); // CRC[6]=0, CRC[5:1]=000101, CRC[0]=inv=1^0=1, CRC[3]=CRC[2]^1=1^1=0 => 7'b0001101
        apply_cycle(1'b1, 1'b1, 1'b1); // CRC[6]=0, CRC[5:1]=000110, CRC[0]=inv=1^0=1, CRC[3]=CRC[2]^1=1^1=0 => 7'b0001110
        apply_cycle(1'b1, 1'b1, 1'b1); // CRC[6]=0, CRC[5:1]=000111, CRC[0]=inv=1^0=1, CRC[3]=CRC[2]^1=1^1=0 => 7'b0001111
        apply_cycle(1'b1, 1'b1, 1'b1); // CRC[6]=0, CRC[5:1]=000111, CRC[0]=inv=1^0=1, CRC[3]=CRC[2]^1=1^1=0 => 7'b0001111 (wait, need to recalc)
        // Let's just build MSB=1 by shifting a 1 into MSB position
        RST = 1'b1; #10; RST = 1'b0; #10;
        // Apply 1, then shift 6 times with 0 to move it to MSB
        apply_cycle(1'b1, 1'b1, 1'b1); // CRC[0]=1
        // Now shift 6 times with BITVAL=0
        for (i = 0; i < 6; i = i + 1) begin
            apply_cycle(1'b0, 1'b1, 1'b1);
        end
        // Now CRC[6] should be 1 (the original 1 shifted to MSB)
        // Check MSB=1, BITVAL=0 => inv = 0 ^ 1 = 1
        apply_cycle(1'b0, 1'b1, 1'b1);
        // Expected: CRC[6:1] = old CRC[5:0], CRC[0]=1, CRC[3]=old CRC[2]^1
        // This is checked by apply_cycle

        // Test 10: feedback_when_msb_one_bitval_one
        // Need MSB=1 again
        RST = 1'b1; #10; RST = 1'b0; #10;
        apply_cycle(1'b1, 1'b1, 1'b1);
        for (i = 0; i < 6; i = i + 1) begin
            apply_cycle(1'b0, 1'b1, 1'b1);
        end
        // Now MSB=1, apply BITVAL=1 => inv = 1 ^ 1 = 0
        apply_cycle(1'b1, 1'b1, 1'b1);
        // Expected: CRC[0]=0, CRC[3]=old CRC[2]^0

        $display("[REQ_FEEDBACK_COMPUTATION] tests passed.");

        // ============================================
        // [REQ_SHIFT_OPERATION] Tests
        // ============================================
        $display("Running [REQ_SHIFT_OPERATION] tests...");

        // Test 11: enabled_shift_with_bitval_zero
        RST = 1'b1; #10; RST = 1'b0; #10;
        // Set known state: apply 1 to get CRC[0]=1
        apply_cycle(1'b1, 1'b1, 1'b1); // CRC=7'b0001001
        // Now shift with BITVAL=0
        apply_cycle(1'b0, 1'b1, 1'b1);
        // Check that bits shifted right: old CRC[5:0] -> new CRC[6:1]
        // Old CRC was 0001001, so new CRC[6:1] = 000100, CRC[0]=inv=0^0=0, CRC[3]=old CRC[2]^0=0
        // Expected: 7'b0000100
        if (CRC !== 7'b0000100) begin
            $fatal(1, "FAIL [REQ_SHIFT_OPERATION] enabled_shift_with_bitval_zero: Expected 7'b0000100, got %b", CRC);
        end

        // Test 12: enabled_shift_with_bitval_one
        RST = 1'b1; #10; RST = 1'b0; #10;
        apply_cycle(1'b1, 1'b1, 1'b1); // CRC=7'b0001001
        apply_cycle(1'b1, 1'b1, 1'b1); // shift with BITVAL=1
        // Old CRC: 0001001, new CRC[6:1]=000100, CRC[0]=inv=1^0=1, CRC[3]=old CRC[2]^1=0^1=1
        // Expected: 7'b0001011
        if (CRC !== 7'b0001011) begin
            $fatal(1, "FAIL [REQ_SHIFT_OPERATION] enabled_shift_with_bitval_one: Expected 7'b0001011, got %b", CRC);
        end

        // Test 13: enabled_shift_with_crc_msb_set
        RST = 1'b1; #10; RST = 1'b0; #10;
        // Build state with MSB=1
        apply_cycle(1'b1, 1'b1, 1'b1);
        for (i = 0; i < 6; i = i + 1) begin
            apply_cycle(1'b0, 1'b1, 1'b1);
        end
        // Now CRC has MSB=1, apply BITVAL=0
        apply_cycle(1'b0, 1'b1, 1'b1);
        // Check shift: old CRC[5:0] -> new CRC[6:1], CRC[0]=inv=0^1=1, CRC[3]=old CRC[2]^1
        // This is verified by apply_cycle

        $display("[REQ_SHIFT_OPERATION] tests passed.");

        // ============================================
        // [REQ_XOR_FEEDBACK_UPDATE] Tests
        // ============================================
        $display("Running [REQ_XOR_FEEDBACK_UPDATE] tests...");

        // Test 14: enabled_feedback_zero
        RST = 1'b1; #10; RST = 1'b0; #10;
        // Set state where inv=0: CRC=0, BITVAL=0
        apply_cycle(1'b0, 1'b1, 1'b1);
        // Expected: CRC[0]=0, CRC[3]=CRC[2]^0=0
        if (CRC !== 7'b0000000) begin
            $fatal(1, "FAIL [REQ_XOR_FEEDBACK_UPDATE] enabled_feedback_zero: Expected 0, got %b", CRC);
        end

        // Test 15: enabled_feedback_one
        RST = 1'b1; #10; RST = 1'b0; #10;
        // Set state where inv=1: CRC=0, BITVAL=1
        apply_cycle(1'b1, 1'b1, 1'b1);
        // Expected: CRC[0]=1, CRC[3]=0^1=1 => 7'b0001001
        if (CRC !== 7'b0001001) begin
            $fatal(1, "FAIL [REQ_XOR_FEEDBACK_UPDATE] enabled_feedback_one: Expected 7'b0001001, got %b", CRC);
        end

        // Test 16: enabled_feedback_one_from_msb
        // Need MSB=1, BITVAL=0 => inv=1
        RST = 1'b1; #10; RST = 1'b0; #10;
        apply_cycle(1'b1, 1'b1, 1'b1);
        for (i = 0; i < 6; i = i + 1) begin
            apply_cycle(1'b0, 1'b1, 1'b1);
        end
        // Now MSB=1, apply BITVAL=0 => inv=1
        apply_cycle(1'b0, 1'b1, 1'b1);
        // Expected: CRC[0]=1, CRC[3]=old CRC[2]^1
        // This is verified by apply_cycle

        // Test 17: enabled_feedback_zero_from_both_one
        // Need MSB=1, BITVAL=1 => inv=0
        RST = 1'b1; #10; RST = 1'b0; #10;
        apply_cycle(1'b1, 1'b1, 1'b1);
        for (i = 0; i < 6; i = i + 1) begin
            apply_cycle(1'b0, 1'b1, 1'b1);
        end
        // Now MSB=1, apply BITVAL=1 => inv=0
        apply_cycle(1'b1, 1'b1, 1'b1);
        // Expected: CRC[0]=0, CRC[3]=old CRC[2]^0
        // This is verified by apply_cycle

        $display("[REQ_XOR_FEEDBACK_UPDATE] tests passed.");

        // ============================================
        // Additional corner cases
        // ============================================
        $display("Running additional corner case tests...");

        // Test reset during enable low
        RST = 1'b1; #10; RST = 1'b0; #10;
        apply_cycle(1'b1, 1'b1, 1'b1); // non-zero CRC
        Enable = 1'b0;
        #5;
        RST = 1'b1;
        #1;
        if (CRC !== 7'b0000000) begin
            $fatal(1, "FAIL: Reset during enable low did not clear CRC");
        end
        expected_crc = 7'b0000000;
        RST = 1'b0;
        #10;

        // Test continuous operation with alternating bits
        RST = 1'b1; #10; RST = 1'b0; #10;
        for (i = 0; i < 20; i = i + 1) begin
            apply_cycle(i[0], 1'b1, 1'b1);
        end

        // Test enable toggling
        RST = 1'b1; #10; RST = 1'b0; #10;
        apply_cycle(1'b1, 1'b1, 1'b1);
        apply_cycle(1'b0, 1'b0, 1'b1); // retain
        apply_cycle(1'b1, 1'b0, 1'b1); // retain
        apply_cycle(1'b0, 1'b1, 1'b1); // update
        apply_cycle(1'b1, 1'b1, 1'b1); // update

        // Test that reset has priority over enable
        RST = 1'b1; #10; RST = 1'b0; #10;
        apply_cycle(1'b1, 1'b1, 1'b1); // non-zero
        Enable = 1'b1;
        BITVAL = 1'b1;
        #2;
        RST = 1'b1;
        #1;
        if (CRC !== 7'b0000000) begin
            $fatal(1, "FAIL: Reset did not have priority over enable");
        end
        expected_crc = 7'b0000000;
        RST = 1'b0;
        #10;

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
