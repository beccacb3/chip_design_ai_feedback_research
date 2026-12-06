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
            RST = 1'b1;
            @(negedge CLK); // Apply away from edge
            RST = 1'b0;
            @(posedge CLK);
            #1; // Allow for any delta delays
            if (CRC !== 7'd0) begin
                $fatal(1, "[REQ_ASYNC_RESET] FAIL: After RST assertion, CRC expected 0, got %d", CRC);
            end
        end
    endtask

    // Task to apply a single bit with enable and check
    task automatic apply_bit(input bit_val, input en);
        reg [6:0] prev_crc;
        reg       inv;
        reg [6:0] new_crc;
        begin
            prev_crc = CRC;
            BITVAL = bit_val;
            Enable = en;
            @(negedge CLK); // Drive inputs away from posedge
            @(posedge CLK);
            #1; // Wait for DUT to update

            if (RST) begin
                // If reset is high, CRC should be 0
                if (CRC !== 7'd0) begin
                    $fatal(1, "[REQ_ASYNC_RESET] FAIL: CRC should be 0 during RST, got %d", CRC);
                end
            end else if (!en) begin
                // Enable low: CRC should retain previous value
                if (CRC !== prev_crc) begin
                    $fatal(1, "[REQ_ENABLE_GATING] FAIL: With Enable=0, CRC changed from %d to %d", prev_crc, CRC);
                end
            end else begin
                // Enable high: compute expected CRC
                inv = bit_val ^ prev_crc[6];
                new_crc = prev_crc;
                // Shift right: CRC[6] becomes 0? Actually specification says shift right.
                // Let's derive from RTL behavior: CRC[6] <= 1'b0? No, from description:
                // "shifting the CRC register to the right by one bit and conditionally XORing specific bits"
                // The RTL likely does: CRC <= {1'b0, CRC[6:1]} with XOR at CRC[3] and CRC[0].
                // But specification says: CRC[3] updated as CRC[2] XOR inv, CRC[0] as inv.
                // This implies: CRC[6] <= 0, CRC[5] <= CRC[6], CRC[4] <= CRC[5], CRC[3] <= CRC[2] ^ inv,
                // CRC[2] <= CRC[1], CRC[1] <= CRC[0], CRC[0] <= inv.
                // Let's implement that.
                new_crc[6] = 1'b0;
                new_crc[5] = prev_crc[6];
                new_crc[4] = prev_crc[5];
                new_crc[3] = prev_crc[2] ^ inv;
                new_crc[2] = prev_crc[1];
                new_crc[1] = prev_crc[0];
                new_crc[0] = inv;

                if (CRC !== new_crc) begin
                    $fatal(1, "[REQ_SHIFT_OPERATION][REQ_XOR_FEEDBACK_UPDATE] FAIL: CRC mismatch. Expected %d, got %d", new_crc, CRC);
                end
            end
        end
    endtask

    // Task to check feedback computation combinatorially
    task automatic check_feedback(input bit_val, input [6:0] crc_state);
        reg expected_inv;
        begin
            // Set up state
            RST = 1'b0;
            Enable = 1'b0; // Disable to prevent update
            BITVAL = bit_val;
            // We need to set CRC to crc_state. We can do this by applying reset then shifting in bits.
            // But easier: we can just apply a sequence to get desired state, then check inv indirectly
            // by observing CRC update when Enable=1.
            // However, specification says inv is combinational: inv = BITVAL ^ CRC[6].
            // We can check this by setting CRC to a known state, then applying Enable=1 and BITVAL,
            // and verifying the update matches inv.
            // But we need to set CRC to arbitrary state. We'll do it via a sequence.
            // For simplicity, we'll use a helper task to load CRC.
        end
    endtask

    // Task to load a specific CRC value by shifting in bits
    task automatic load_crc(input [6:0] target);
        integer k;
        reg [6:0] current;
        begin
            // Reset first
            RST = 1'b1;
            @(negedge CLK);
            RST = 1'b0;
            @(posedge CLK);
            #1;
            // Now CRC is 0. We need to find a sequence of bits to get target.
            // Since CRC is linear, we can compute the required input bits.
            // But for simplicity, we'll just apply a known sequence that yields target.
            // Actually, we can just apply bits and let the CRC evolve, then check.
            // For feedback testing, we'll use a different approach: apply bits and check inv via update.
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        CLK = 0;
        RST = 1;
        Enable = 0;
        BITVAL = 0;
        expected_crc = 7'd0;
        test_num = 0;

        // Wait a few cycles
        repeat(2) @(posedge CLK);

        // ============================================
        // [REQ_ASYNC_RESET] Tests
        // ============================================
        $display("Running [REQ_ASYNC_RESET] tests...");

        // Test 1: Reset asserted
        RST = 1'b1;
        Enable = 1'b0;
        BITVAL = 1'b0;
        @(negedge CLK);
        @(posedge CLK);
        #1;
        if (CRC !== 7'd0) begin
            $fatal(1, "[REQ_ASYNC_RESET] FAIL: After RST, CRC not 0 (got %d)", CRC);
        end

        // Test 2: Reset asserted with Enable high
        RST = 1'b1;
        Enable = 1'b1;
        BITVAL = 1'b1;
        @(negedge CLK);
        @(posedge CLK);
        #1;
        if (CRC !== 7'd0) begin
            $fatal(1, "[REQ_ASYNC_RESET] FAIL: RST with Enable=1, CRC not 0 (got %d)", CRC);
        end

        // Test 3: Reset asserted with BITVAL=1
        RST = 1'b1;
        Enable = 1'b0;
        BITVAL = 1'b1;
        @(negedge CLK);
        @(posedge CLK);
        #1;
        if (CRC !== 7'd0) begin
            $fatal(1, "[REQ_ASYNC_RESET] FAIL: RST with BITVAL=1, CRC not 0 (got %d)", CRC);
        end

        // Test 4: Asynchronous reset: RST asserted between edges
        RST = 1'b0;
        Enable = 1'b1;
        BITVAL = 1'b1;
        @(negedge CLK);
        @(posedge CLK); // CRC updates
        #1;
        // Now assert RST asynchronously
        RST = 1'b1;
        #2; // Some delay
        if (CRC !== 7'd0) begin
            $fatal(1, "[REQ_ASYNC_RESET] FAIL: Async RST did not clear CRC immediately (got %d)", CRC);
        end
        RST = 1'b0;
        @(posedge CLK);
        #1;

        $display("[REQ_ASYNC_RESET] tests passed.");

        // ============================================
        // [REQ_ENABLE_GATING] Tests
        // ============================================
        $display("Running [REQ_ENABLE_GATING] tests...");

        // Reset to known state
        RST = 1'b1;
        @(negedge CLK);
        RST = 1'b0;
        @(posedge CLK);
        #1;

        // Test 1: Disabled with BITVAL=0, CRC=0
        Enable = 1'b0;
        BITVAL = 1'b0;
        @(negedge CLK);
        @(posedge CLK);
        #1;
        if (CRC !== 7'd0) begin
            $fatal(1, "[REQ_ENABLE_GATING] FAIL: Disabled, CRC changed from 0 to %d", CRC);
        end

        // Test 2: Disabled with BITVAL=1, CRC=0
        BITVAL = 1'b1;
        @(negedge CLK);
        @(posedge CLK);
        #1;
        if (CRC !== 7'd0) begin
            $fatal(1, "[REQ_ENABLE_GATING] FAIL: Disabled with BITVAL=1, CRC changed from 0 to %d", CRC);
        end

        // Test 3: Disabled with non-zero CRC
        // First, enable and shift in some bits to get non-zero CRC
        Enable = 1'b1;
        BITVAL = 1'b1;
        @(negedge CLK);
        @(posedge CLK);
        #1;
        // Now CRC should be non-zero (inv=1^0=1, CRC becomes {0,0,0,0,0,0,1} = 1)
        if (CRC === 7'd0) begin
            $fatal(1, "FAIL: Setup error, CRC still 0 after enable");
        end
        // Now disable
        Enable = 1'b0;
        BITVAL = 1'b0;
        @(negedge CLK);
        @(posedge CLK);
        #1;
        if (CRC !== 7'd1) begin
            $fatal(1, "[REQ_ENABLE_GATING] FAIL: Disabled with non-zero CRC, value changed from 1 to %d", CRC);
        end

        // Test 4: Disabled with BITVAL=1 and non-zero CRC
        BITVAL = 1'b1;
        @(negedge CLK);
        @(posedge CLK);
        #1;
        if (CRC !== 7'd1) begin
            $fatal(1, "[REQ_ENABLE_GATING] FAIL: Disabled with BITVAL=1, non-zero CRC changed from 1 to %d", CRC);
        end

        $display("[REQ_ENABLE_GATING] tests passed.");

        // ============================================
        // [REQ_FEEDBACK_COMPUTATION] Tests
        // ============================================
        $display("Running [REQ_FEEDBACK_COMPUTATION] tests...");

        // We'll test feedback by setting up known CRC states and BITVAL,
        // then enabling and checking the update, which depends on inv.
        // inv = BITVAL ^ CRC[6].

        // Helper: We'll use a sequence to set CRC to a desired value.
        // Since we can't directly write CRC, we'll apply a known sequence
        // that results in the desired CRC, then check feedback.

        // Test 1: MSB=0, BITVAL=0 => inv=0
        // Start from reset (CRC=0), MSB=0. Apply BITVAL=0 with enable.
        RST = 1'b1;
        @(negedge CLK);
        RST = 1'b0;
        @(posedge CLK);
        #1;
        // CRC=0, MSB=0
        Enable = 1'b1;
        BITVAL = 1'b0;
        @(negedge CLK);
        @(posedge CLK);
        #1;
        // Expected: inv=0, CRC becomes {0,0,0,0,0,0,0} = 0
        if (CRC !== 7'd0) begin
            $fatal(1, "[REQ_FEEDBACK_COMPUTATION] FAIL: inv=0 case, expected CRC=0, got %d", CRC);
        end

        // Test 2: MSB=0, BITVAL=1 => inv=1
        RST = 1'b1;
        @(negedge CLK);
        RST = 1'b0;
        @(posedge CLK);
        #1;
        Enable = 1'b1;
        BITVAL = 1'b1;
        @(negedge CLK);
        @(posedge CLK);
        #1;
        // Expected: inv=1, CRC becomes {0,0,0,0,0,0,1} = 1
        if (CRC !== 7'd1) begin
            $fatal(1, "[REQ_FEEDBACK_COMPUTATION] FAIL: inv=1 case, expected CRC=1, got %d", CRC);
        end

        // Test 3: MSB=1, BITVAL=0 => inv=1
        // Need CRC with MSB=1. Let's shift in bits to get MSB=1.
        // From CRC=1 (0000001), shift in more bits.
        // We'll apply a sequence: after reset, apply BITVAL=1 (CRC=1), then BITVAL=0.
        // CRC=1: MSB=0. Apply BITVAL=0: inv=0, CRC becomes {0,0,0,0,0,0,0}? No, shift: CRC[6]=0, CRC[5]=CRC[6]=0,... CRC[0]=inv=0 => 0.
        // Better: apply BITVAL=1 repeatedly to get MSB=1.
        // Let's compute: start 0, apply 1 -> 1 (0000001)
        // apply 1: inv=1^0=1, CRC = {0,0,0,0,0,0,1}? Wait, shift: CRC[6]=0, CRC[5]=CRC[6]=0, CRC[4]=0, CRC[3]=CRC[2]^inv=0^1=1, CRC[2]=CRC[1]=0, CRC[1]=CRC[0]=0, CRC[0]=inv=1 => 0001001? That's 9.
        // Let's just simulate with expected model.
        // We'll write a function to compute expected CRC after N bits.
        // For now, we'll use a known sequence to get MSB=1.
        // Actually, we can just apply many bits until MSB becomes 1, then test.
        // But simpler: we can test feedback by observing that when MSB=1 and BITVAL=0, inv=1, so CRC[0] becomes 1.
        // We'll build up state step by step with expected tracking.

        // Let's do a systematic test: apply a sequence of bits and check each step.
        // This covers all feedback cases.
        RST = 1'b1;
        @(negedge CLK);
        RST = 1'b0;
        @(posedge CLK);
        #1;
        expected_crc = 7'd0;
        Enable = 1'b1;

        // Apply 16 bits of a pattern and check each step
        for (i = 0; i < 16; i = i + 1) begin
            // Generate BITVAL: alternating pattern to exercise various cases
            BITVAL = (i % 3 == 0) ? 1'b1 : 1'b0;
            @(negedge CLK);
            @(posedge CLK);
            #1;
            // Compute expected
            inv_expected = BITVAL ^ expected_crc[6];
            expected_crc = {1'b0, expected_crc[6:1]};
            expected_crc[3] = expected_crc[3] ^ inv_expected; // CRC[3] is CRC[2]^inv, but we already shifted, so it's old CRC[2]^inv
            // Actually, careful: after shift, CRC[3] holds old CRC[2], then we XOR with inv.
            // So expected_crc[3] = old_CRC[2] ^ inv.
            // We already did shift: expected_crc = {0, old[6:1]}, so expected_crc[3] = old[2].
            // Then we XOR: expected_crc[3] = expected_crc[3] ^ inv.
            expected_crc[3] = expected_crc[3] ^ inv_expected;
            expected_crc[0] = inv_expected; // CRC[0] gets inv directly
            if (CRC !== expected_crc) begin
                $fatal(1, "[REQ_FEEDBACK_COMPUTATION] FAIL: Step %0d, BITVAL=%b, expected CRC=%d, got %d",
                       i, BITVAL, expected_crc, CRC);
            end
        end

        $display("[REQ_FEEDBACK_COMPUTATION] tests passed.");

        // ============================================
        // [REQ_SHIFT_OPERATION] Tests
        // ============================================
        $display("Running [REQ_SHIFT_OPERATION] tests...");

        // Test shift operation explicitly: when enabled, CRC shifts right.
        // We already tested this in feedback tests, but we'll add specific cases.

        // Test 1: Enabled shift with BITVAL=0, CRC=0
        RST = 1'b1;
        @(negedge CLK);
        RST = 1'b0;
        @(posedge CLK);
        #1;
        Enable = 1'b1;
        BITVAL = 1'b0;
        @(negedge CLK);
        @(posedge CLK);
        #1;
        // CRC should remain 0
        if (CRC !== 7'd0) begin
            $fatal(1, "[REQ_SHIFT_OPERATION] FAIL: Shift with BITVAL=0, CRC=0, expected 0, got %d", CRC);
        end

        // Test 2: Enabled shift with BITVAL=1, CRC=0
        RST = 1'b1;
        @(negedge CLK);
        RST = 1'b0;
        @(posedge CLK);
        #1;
        Enable = 1'b1;
        BITVAL = 1'b1;
        @(negedge CLK);
        @(posedge CLK);
        #1;
        // Expected: inv=1, CRC becomes {0,0,0,0,0,0,1} = 1
        if (CRC !== 7'd1) begin
            $fatal(1, "[REQ_SHIFT_OPERATION] FAIL: Shift with BITVAL=1, CRC=0, expected 1, got %d", CRC);
        end

        // Test 3: Enabled shift with CRC MSB set
        // We need CRC with MSB=1. Let's build it.
        RST = 1'b1;
        @(negedge CLK);
        RST = 1'b0;
        @(posedge CLK);
        #1;
        expected_crc = 7'd0;
        Enable = 1'b1;
        // Apply bits until MSB becomes 1
        // We'll apply a specific sequence: 1,1,1,1,1,1,1 (seven 1s)
        for (i = 0; i < 7; i = i + 1) begin
            BITVAL = 1'b1;
            @(negedge CLK);
            @(posedge CLK);
            #1;
            inv_expected = 1'b1 ^ expected_crc[6];
            expected_crc = {1'b0, expected_crc[6:1]};
            expected_crc[3] = expected_crc[3] ^ inv_expected;
            expected_crc[0] = inv_expected;
        end
        // Now CRC should have some value, possibly MSB=1
        // Check that shift occurred correctly
        if (CRC !== expected_crc) begin
            $fatal(1, "[REQ_SHIFT_OPERATION] FAIL: After shifting 7 ones, expected %d, got %d", expected_crc, CRC);
        end
        // Now apply one more bit with BITVAL=0 to see shift with MSB=1
        BITVAL = 1'b0;
        @(negedge CLK);
        @(posedge CLK);
        #1;
        inv_expected = 1'b0 ^ expected_crc[6];
        expected_crc = {1'b0, expected_crc[6:1]};
        expected_crc[3] = expected_crc[3] ^ inv_expected;
        expected_crc[0] = inv_expected;
        if (CRC !== expected_crc) begin
            $fatal(1, "[REQ_SHIFT_OPERATION] FAIL: Shift with MSB=1, BITVAL=0, expected %d, got %d", expected_crc, CRC);
        end

        $display("[REQ_SHIFT_OPERATION] tests passed.");

        // ============================================
        // [REQ_XOR_FEEDBACK_UPDATE] Tests
        // ============================================
        $display("Running [REQ_XOR_FEEDBACK_UPDATE] tests...");

        // Test specific XOR feedback cases:
        // CRC[3] updated as CRC[2] XOR inv, CRC[0] updated as inv.

        // Test 1: enabled_feedback_zero (inv=0)
        RST = 1'b1;
        @(negedge CLK);
        RST = 1'b0;
        @(posedge CLK);
        #1;
        // Set CRC to a state where CRC[2] is 1, then apply inv=0.
        // We need to get CRC[2]=1. Let's build state.
        // Start from 0, apply bits to get desired CRC.
        // We'll use a known sequence: apply 1, then 0, then 1...
        // Actually, we can just apply a sequence and check the XOR feedback by verifying the update.
        // We'll do a comprehensive test: apply all 128 possible CRC states? Not possible directly.
        // Instead, we'll test the four combinations of CRC[2] and inv.

        // To set arbitrary CRC, we can use the fact that CRC is linear and we can compute the input sequence.
        // But for simplicity, we'll just apply random bits and check each step, which covers all cases eventually.
        // We already did that in feedback test. Let's add explicit corner cases.

        // Case: inv=0, CRC[2]=0
        // Start from reset, apply BITVAL=0 (inv=0), CRC[2]=0.
        RST = 1'b1;
        @(negedge CLK);
        RST = 1'b0;
        @(posedge CLK);
        #1;
        Enable = 1'b1;
        BITVAL = 1'b0;
        @(negedge CLK);
        @(posedge CLK);
        #1;
        // Expected: CRC=0
        if (CRC !== 7'd0) begin
            $fatal(1, "[REQ_XOR_FEEDBACK_UPDATE] FAIL: inv=0, CRC[2]=0, expected 0, got %d", CRC);
        end

        // Case: inv=1, CRC[2]=0
        RST = 1'b1;
        @(negedge CLK);
        RST = 1'b0;
        @(posedge CLK);
        #1;
        Enable = 1'b1;
        BITVAL = 1'b1;
        @(negedge CLK);
        @(posedge CLK);
        #1;
        // Expected: inv=1, CRC[2]=0, so CRC[3] = 0^1=1, CRC[0]=1 => 0001001? Wait, shift: old CRC=0.
        // new CRC: {0,0,0,0,0,0,0} -> CRC[3]=0^1=1, CRC[0]=1 => 0001001 = 9? No, bits: CRC[6:0] = {0,0,0,1,0,0,1} = 9.
        if (CRC !== 7'd9) begin
            $fatal(1, "[REQ_XOR_FEEDBACK_UPDATE] FAIL: inv=1, CRC[2]=0, expected 9, got %d", CRC);
        end

        // Case: inv=0, CRC[2]=1
        // Need CRC[2]=1. Let's build state: from reset, apply BITVAL=1 (CRC=1), then BITVAL=1 again.
        // After first 1: CRC=1 (0000001). CRC[2]=0.
        // Apply second 1: inv=1^0=1, old CRC=1 (0000001). Shift: {0,0,0,0,0,0,0}? Wait, old CRC[6:0]=0000001.
        // Shift right: {0, old[6:1]} = {0,0,0,0,0,0,0}. Then CRC[3]=old[2]^inv = 0^1=1, CRC[0]=inv=1 => 0001001 = 9.
        // CRC[2] is now old[1]=0. Still 0.
        // Apply third 1: inv=1^0=1 (since CRC[6]=0). old CRC=9 (0001001). Shift: {0,0,0,0,1,0,0}? old[6:1]=0001000? 9 binary: 0001001, bits 6:1 = 0001000? Actually 9 = 0001001, so bits 6:1 = 0001000? Let's index: CRC[6]=0, CRC[5]=0, CRC[4]=0, CRC[3]=1, CRC[2]=0, CRC[1]=0, CRC[0]=1.
        // Shift: new CRC[6]=0, CRC[5]=old[6]=0, CRC[4]=old[5]=0, CRC[3]=old[4]=0, CRC[2]=old[3]=1, CRC[1]=old[2]=0, CRC[0]=old[1]=0? Wait, shift right means each bit moves to higher index? "shifting the CRC register to the right by one bit" usually means towards LSB, but the RTL transfers bits toward higher bit indices? Specification says: "The specification calls this a right shift; the RTL transfers bits toward higher bit indices." That's confusing. Let's stick to the update equations: CRC[3] <= CRC[2] XOR inv, CRC[0] <= inv. And shift: CRC[6] <= 0, CRC[5] <= CRC[6], CRC[4] <= CRC[5], CRC[3] <= CRC[2]^inv, CRC[2] <= CRC[1], CRC[1] <= CRC[0], CRC[0] <= inv. This is a right shift (towards LSB) with feedback at CRC[3] and CRC[0]. So bits move from higher index to lower index? Actually, if CRC[5] <= CRC[6], that's moving bit 6 to bit 5, which is a left shift? No, index 6 is MSB, index 0 is LSB. CRC[5] <= CRC[6] means MSB moves to next lower bit, which is a right shift (towards LSB). So it's a right shift: each bit moves to the next lower index. So CRC[6] gets 0, CRC[5] gets old CRC[6], CRC[4] gets old CRC[5], CRC[3] gets old CRC[4]? But specification says CRC[3] gets CRC[2] XOR inv. That means the shift is not a simple shift; it's a shift with XOR at specific positions. So the data path is: CRC[6] <= 0, CRC[5] <= CRC[6], CRC[4] <= CRC[5], CRC[3] <= CRC[2] ^ inv, CRC[2] <= CRC[1], CRC[1] <= CRC[0], CRC[0] <= inv. This is a right shift (indices decrease), but CRC[3] is taken from CRC[2] XOR inv instead of CRC[4]. So it's a linear feedback shift register.

        // Let's just use the update equations as given.
        // We'll test by applying sequences and checking with the model.

        // We already have a comprehensive test in the feedback section that checks every step.
        // Let's add explicit tests for the four combinations of inv and CRC[2].

        // To set CRC[2]=1, we can apply a sequence that yields that.
        // Let's compute: start 0.
        // Apply BITVAL=1: inv=1, CRC = {0,0,0,0^1=1,0,0,1} = 9 (0001001). CRC[2]=0.
        // Apply BITVAL=0: inv=0^0=0, old CRC=9. Shift: CRC[6]=0, CRC[5]=old[6]=0, CRC[4]=old[5]=0, CRC[3]=old[2]^0=0, CRC[2]=old[1]=0, CRC[1]=old[0]=1, CRC[0]=0 => 0000010 = 2. CRC[2]=0.
        // Apply BITVAL=0: inv=0^0=0, old=2 (0000010). Shift: CRC[6]=0, CRC[5]=0, CRC[4]=0, CRC[3]=old[2]^0=0, CRC[2]=old[1]=1, CRC[1]=old[0]=0, CRC[0]=0 => 0000100 = 4. CRC[2]=1.
        // So after sequence 1,0,0 we get CRC=4, CRC[2]=1.
        // Now apply BITVAL=0 with inv=0: expected inv=0^0=0, old=4 (0000100). Shift: CRC[6]=0, CRC[5]=0, CRC[4]=0, CRC[3]=old[2]^0=1, CRC[2]=old[1]=0, CRC[1]=old[0]=0, CRC[0]=0 => 0001000 = 8.
        // Let's test this.

        RST = 1'b1;
        @(negedge CLK);
        RST = 1'b0;
        @(posedge CLK);
        #1;
        Enable = 1'b1;
        // Apply 1
        BITVAL = 1'b1; @(negedge CLK); @(posedge CLK); #1;
        // Apply 0
        BITVAL = 1'b0; @(negedge CLK); @(posedge CLK); #1;
        // Apply 0
        BITVAL = 1'b0; @(negedge CLK); @(posedge CLK); #1;
        if (CRC !== 7'd4) begin
            $fatal(1, "[REQ_XOR_FEEDBACK_UPDATE] FAIL: Setup for CRC[2]=1, expected 4, got %d", CRC);
        end
        // Now apply BITVAL=0 (inv=0)
        BITVAL = 1'b0; @(negedge CLK); @(posedge CLK); #1;
        if (CRC !== 7'd8) begin
            $fatal(1, "[REQ_XOR_FEEDBACK_UPDATE] FAIL: inv=0, CRC[2]=1, expected 8, got %d", CRC);
        end

        // Case: inv=1, CRC[2]=1
        // From CRC=4, apply BITVAL=1 (inv=1^0=1)
        RST = 1'b1;
        @(negedge CLK);
        RST = 1'b0;
        @(posedge CLK);
        #1;
        Enable = 1'b1;
        BITVAL = 1'b1; @(negedge CLK); @(posedge CLK); #1; // CRC=9
        BITVAL = 1'b0; @(negedge CLK); @(posedge CLK); #1; // CRC=2
        BITVAL = 1'b0; @(negedge CLK); @(posedge CLK); #1; // CRC=4
        // Now CRC=4, CRC[2]=1. Apply BITVAL=1 (inv=1^0=1)
        BITVAL = 1'b1; @(negedge CLK); @(posedge CLK); #1;
        // Expected: old=4 (0000100), inv=1. Shift: CRC[6]=0, CRC[5]=0, CRC[4]=0, CRC[3]=old[2]^1=1^1=0, CRC[2]=old[1]=0, CRC[1]=old[0]=0, CRC[0]=1 => 0000001 = 1.
        if (CRC !== 7'd1) begin
            $fatal(1, "[REQ_XOR_FEEDBACK_UPDATE] FAIL: inv=1, CRC[2]=1, expected 1, got %d", CRC);
        end

        $display("[REQ_XOR_FEEDBACK_UPDATE] tests passed.");

        // ============================================
        // Additional corner cases
        // ============================================
        $display("Running additional corner cases...");

        // Test that Enable can pause and resume correctly
        RST = 1'b1;
        @(negedge CLK);
        RST = 1'b0;
        @(posedge CLK);
        #1;
        expected_crc = 7'd0;
        Enable = 1'b1;
        // Apply 3 bits
        for (i = 0; i < 3; i = i + 1) begin
            BITVAL = 1'b1;
            @(negedge CLK);
            @(posedge CLK);
            #1;
            inv_expected = BITVAL ^ expected_crc[6];
            expected_crc = {1'b0, expected_crc[6:1]};
            expected_crc[3] = expected_crc[3] ^ inv_expected;
            expected_crc[0] = inv_expected;
        end
        // Pause
        Enable = 1'b0;
        @(negedge CLK);
        @(posedge CLK);
        #1;
        if (CRC !== expected_crc) begin
            $fatal(1, "FAIL: After pause, CRC changed");
        end
        // Resume
        Enable = 1'b1;
        BITVAL = 1'b0;
        @(negedge CLK);
        @(posedge CLK);
        #1;
        inv_expected = BITVAL ^ expected_crc[6];
        expected_crc = {1'b0, expected_crc[6:1]};
        expected_crc[3] = expected_crc[3] ^ inv_expected;
        expected_crc[0] = inv_expected;
        if (CRC !== expected_crc) begin
            $fatal(1, "FAIL: After resume, CRC mismatch");
        end

        // Test reset during operation
        RST = 1'b1;
        @(negedge CLK);
        RST = 1'b0;
        @(posedge CLK);
        #1;
        Enable = 1'b1;
        BITVAL = 1'b1;
        @(negedge CLK);
        @(posedge CLK);
        #1;
        // CRC should be non-zero
        if (CRC === 7'd0) begin
            $fatal(1, "FAIL: CRC should be non-zero after enable");
        end
        // Assert reset asynchronously
        RST = 1'b1;
        #2;
        if (CRC !== 7'd0) begin
            $fatal(1, "[REQ_ASYNC_RESET] FAIL: Async reset during operation did not clear CRC");
        end
        RST = 1'b0;
        @(posedge CLK);
        #1;

        // Test that BITVAL can change while Enable=0 without affecting CRC
        RST = 1'b1;
        @(negedge CLK);
        RST = 1'b0;
        @(posedge CLK);
        #1;
        Enable = 1'b1;
        BITVAL = 1'b1;
        @(negedge CLK);
        @(posedge CLK);
        #1;
        expected_crc = CRC;
        Enable = 1'b0;
        BITVAL = 1'b0;
        @(negedge CLK);
        @(posedge CLK);
        #1;
        if (CRC !== expected_crc) begin
            $fatal(1, "[REQ_ENABLE_GATING] FAIL: CRC changed when disabled, even with BITVAL change");
        end
        BITVAL = 1'b1;
        @(negedge CLK);
        @(posedge CLK);
        #1;
        if (CRC !== expected_crc) begin
            $fatal(1, "[REQ_ENABLE_GATING] FAIL: CRC changed when disabled with BITVAL=1");
        end

        $display("Additional corner cases passed.");

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
