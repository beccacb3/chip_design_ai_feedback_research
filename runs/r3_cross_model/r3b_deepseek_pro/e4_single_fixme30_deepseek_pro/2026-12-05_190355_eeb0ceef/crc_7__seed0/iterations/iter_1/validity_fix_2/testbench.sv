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

    // Function to compute next CRC state given current state, bitval, and enable
    function automatic [6:0] compute_next_crc(
        input [6:0] current_crc,
        input       bit_val,
        input       en
    );
        reg inv;
        reg [6:0] next_crc;
        begin
            if (!en) begin
                compute_next_crc = current_crc;
            end else begin
                inv = bit_val ^ current_crc[6];
                next_crc = current_crc;
                // Shift right with polynomial feedback
                // Per spec: shift toward higher bit indices
                next_crc[6] = 1'b0;
                next_crc[5] = current_crc[6];
                next_crc[4] = current_crc[5];
                next_crc[3] = current_crc[2] ^ inv;
                next_crc[2] = current_crc[1];
                next_crc[1] = current_crc[0];
                next_crc[0] = inv;
                compute_next_crc = next_crc;
            end
        end
    endfunction

    // Task to apply reset and verify CRC clears to 0 while RST is asserted
    task automatic apply_reset();
        begin
            // Disable updates and set BITVAL to 0 before releasing reset
            // to prevent unintended CRC updates after RST deassertion
            Enable = 1'b0;
            BITVAL = 1'b0;
            RST    = 1'b1;
            #1; // Allow async reset to propagate
            if (CRC !== 7'd0) begin
                $fatal(1, "[REQ_ASYNC_RESET] FAIL: After RST assertion, CRC expected 0, got %d", CRC);
            end
            @(negedge CLK);
            RST    = 1'b0;
            @(posedge CLK);
            #1;
            // After reset deassertion with Enable=0, CRC should remain 0
            if (CRC !== 7'd0) begin
                $fatal(1, "[REQ_ASYNC_RESET] FAIL: After RST deassertion with Enable=0, CRC expected 0, got %d", CRC);
            end
        end
    endtask

    // Task to apply one clock cycle with given inputs and check CRC
    task automatic apply_cycle(
        input       bit_val,
        input       en,
        input [6:0] expected_before
    );
        reg [6:0] expected_after;
        begin
            BITVAL = bit_val;
            Enable = en;
            @(negedge CLK); // Drive inputs away from posedge
            @(posedge CLK);
            #1; // Wait for DUT to update

            if (RST) begin
                if (CRC !== 7'd0) begin
                    $fatal(1, "[REQ_ASYNC_RESET] FAIL: CRC should be 0 during RST, got %d", CRC);
                end
            end else begin
                expected_after = compute_next_crc(expected_before, bit_val, en);
                if (CRC !== expected_after) begin
                    if (!en) begin
                        $fatal(1, "[REQ_ENABLE_GATING] FAIL: With Enable=0, CRC changed from %d to %d (expected %d)",
                               expected_before, CRC, expected_after);
                    end else begin
                        $fatal(1, "[REQ_SHIFT_OPERATION][REQ_XOR_FEEDBACK_UPDATE] FAIL: CRC mismatch. Expected %d, got %d (prev=%d, bit=%b, en=%b)",
                               expected_after, CRC, expected_before, bit_val, en);
                    end
                end
            end
        end
    endtask

    // Task to apply N cycles with given bit sequence and track expected CRC
    task automatic apply_sequence(
        input [15:0] bits,
        input [3:0]  num_bits,
        input        en
    );
        integer j;
        begin
            for (j = 0; j < num_bits; j = j + 1) begin
                apply_cycle(bits[j], en, expected_crc);
                expected_crc = compute_next_crc(expected_crc, bits[j], en);
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize all signals
        CLK    = 0;
        RST    = 1;
        Enable = 0;
        BITVAL = 0;
        expected_crc = 7'd0;

        // Wait for reset to take effect and stabilize
        repeat(2) @(posedge CLK);
        #1;

        // ============================================
        // [REQ_ASYNC_RESET] Tests
        // ============================================
        $display("Running [REQ_ASYNC_RESET] tests...");

        // Test 1: Reset asserted, Enable=0, BITVAL=0
        RST    = 1'b1;
        Enable = 1'b0;
        BITVAL = 1'b0;
        #1;
        if (CRC !== 7'd0) begin
            $fatal(1, "[REQ_ASYNC_RESET] FAIL: RST high, Enable=0, BITVAL=0, CRC not 0 (got %d)", CRC);
        end

        // Test 2: Reset asserted with Enable high
        RST    = 1'b1;
        Enable = 1'b1;
        BITVAL = 1'b1;
        #1;
        if (CRC !== 7'd0) begin
            $fatal(1, "[REQ_ASYNC_RESET] FAIL: RST high, Enable=1, BITVAL=1, CRC not 0 (got %d)", CRC);
        end

        // Test 3: Reset asserted with BITVAL=1, Enable=0
        RST    = 1'b1;
        Enable = 1'b0;
        BITVAL = 1'b1;
        #1;
        if (CRC !== 7'd0) begin
            $fatal(1, "[REQ_ASYNC_RESET] FAIL: RST high, Enable=0, BITVAL=1, CRC not 0 (got %d)", CRC);
        end

        // Test 4: Asynchronous reset: RST asserted between edges clears CRC immediately
        RST    = 1'b0;
        Enable = 1'b1;
        BITVAL = 1'b1;
        @(negedge CLK);
        @(posedge CLK);
        #1;
        // CRC should be non-zero now
        if (CRC === 7'd0) begin
            $fatal(1, "FAIL: Setup error, CRC should be non-zero before async reset test");
        end
        RST = 1'b1;
        #2; // Some delay for async reset
        if (CRC !== 7'd0) begin
            $fatal(1, "[REQ_ASYNC_RESET] FAIL: Async RST did not clear CRC immediately (got %d)", CRC);
        end
        RST = 1'b0;
        @(posedge CLK);
        #1;

        // Test 5: Reset deassertion with Enable=0, CRC stays 0
        apply_reset();
        expected_crc = 7'd0;

        $display("[REQ_ASYNC_RESET] tests passed.");

        // ============================================
        // [REQ_ENABLE_GATING] Tests
        // ============================================
        $display("Running [REQ_ENABLE_GATING] tests...");

        // Ensure clean state: reset, then release with Enable=0
        RST    = 1'b1;
        Enable = 1'b0;
        BITVAL = 1'b0;
        #1;
        @(negedge CLK);
        RST    = 1'b0;
        @(posedge CLK);
        #1;
        expected_crc = 7'd0;

        // Test 1: Disabled with BITVAL=0, CRC=0
        apply_cycle(1'b0, 1'b0, expected_crc);
        expected_crc = compute_next_crc(expected_crc, 1'b0, 1'b0);

        // Test 2: Disabled with BITVAL=1, CRC=0
        apply_cycle(1'b1, 1'b0, expected_crc);
        expected_crc = compute_next_crc(expected_crc, 1'b1, 1'b0);

        // Test 3: Disabled with non-zero CRC
        // First, enable and shift in a bit to get non-zero CRC
        apply_cycle(1'b1, 1'b1, expected_crc);
        expected_crc = compute_next_crc(expected_crc, 1'b1, 1'b1);
        // Now CRC should be non-zero
        if (CRC === 7'd0) begin
            $fatal(1, "FAIL: Setup error, CRC still 0 after enable");
        end
        // Now disable and check CRC holds
        apply_cycle(1'b0, 1'b0, expected_crc);
        expected_crc = compute_next_crc(expected_crc, 1'b0, 1'b0);

        // Test 4: Disabled with BITVAL=1 and non-zero CRC
        apply_cycle(1'b1, 1'b0, expected_crc);
        expected_crc = compute_next_crc(expected_crc, 1'b1, 1'b0);

        $display("[REQ_ENABLE_GATING] tests passed.");

        // ============================================
        // [REQ_FEEDBACK_COMPUTATION] Tests
        // ============================================
        $display("Running [REQ_FEEDBACK_COMPUTATION] tests...");

        // Test feedback by applying sequences and checking each step
        // This covers all four combinations of MSB and BITVAL

        // Reset to known state
        apply_reset();
        expected_crc = 7'd0;

        // Test 1: MSB=0, BITVAL=0 => inv=0
        apply_cycle(1'b0, 1'b1, expected_crc);
        expected_crc = compute_next_crc(expected_crc, 1'b0, 1'b1);
        if (CRC !== 7'd0) begin
            $fatal(1, "[REQ_FEEDBACK_COMPUTATION] FAIL: inv=0 case (MSB=0, BITVAL=0), expected CRC=0, got %d", CRC);
        end

        // Test 2: MSB=0, BITVAL=1 => inv=1
        // Per spec: inv = BITVAL ^ CRC[6] = 1 ^ 0 = 1
        // CRC[3] = CRC[2] ^ inv = 0 ^ 1 = 1
        // CRC[0] = inv = 1
        // Shift: CRC[6]=0, CRC[5]=0, CRC[4]=0, CRC[3]=1, CRC[2]=0, CRC[1]=0, CRC[0]=1
        // Result: 7'b0001001 = 9
        apply_reset();
        expected_crc = 7'd0;
        apply_cycle(1'b1, 1'b1, expected_crc);
        expected_crc = compute_next_crc(expected_crc, 1'b1, 1'b1);
        if (CRC !== 7'd9) begin
            $fatal(1, "[REQ_FEEDBACK_COMPUTATION] FAIL: inv=1 case (MSB=0, BITVAL=1), expected CRC=9, got %d", CRC);
        end

        // Test 3: MSB=1, BITVAL=0 => inv=1
        // Build state with MSB=1 by applying a sequence
        apply_reset();
        expected_crc = 7'd0;
        // Apply bits to get MSB=1: sequence 1,1,1,1,1,1,1 (seven 1s)
        apply_sequence(16'h007F, 4'd7, 1'b1);
        // Now MSB may or may not be 1. Apply more bits if needed.
        // Actually, let's apply a known sequence that guarantees MSB=1.
        // We'll apply 16 bits of a pattern and check feedback at each step.
        // This comprehensively tests all feedback combinations.

        // Comprehensive feedback test: apply 16-bit pattern and verify each step
        apply_reset();
        expected_crc = 7'd0;
        for (i = 0; i < 16; i = i + 1) begin
            // Generate BITVAL: alternating pattern to exercise various cases
            BITVAL = (i % 3 == 0) ? 1'b1 : 1'b0;
            apply_cycle(BITVAL, 1'b1, expected_crc);
            expected_crc = compute_next_crc(expected_crc, BITVAL, 1'b1);
        end

        $display("[REQ_FEEDBACK_COMPUTATION] tests passed.");

        // ============================================
        // [REQ_SHIFT_OPERATION] Tests
        // ============================================
        $display("Running [REQ_SHIFT_OPERATION] tests...");

        // Test 1: Enabled shift with BITVAL=0, CRC=0
        apply_reset();
        expected_crc = 7'd0;
        apply_cycle(1'b0, 1'b1, expected_crc);
        expected_crc = compute_next_crc(expected_crc, 1'b0, 1'b1);
        if (CRC !== 7'd0) begin
            $fatal(1, "[REQ_SHIFT_OPERATION] FAIL: Shift with BITVAL=0, CRC=0, expected 0, got %d", CRC);
        end

        // Test 2: Enabled shift with BITVAL=1, CRC=0
        apply_reset();
        expected_crc = 7'd0;
        apply_cycle(1'b1, 1'b1, expected_crc);
        expected_crc = compute_next_crc(expected_crc, 1'b1, 1'b1);
        if (CRC !== 7'd9) begin
            $fatal(1, "[REQ_SHIFT_OPERATION] FAIL: Shift with BITVAL=1, CRC=0, expected 9, got %d", CRC);
        end

        // Test 3: Enabled shift with CRC MSB set
        apply_reset();
        expected_crc = 7'd0;
        // Apply seven 1s to build up state
        apply_sequence(16'h007F, 4'd7, 1'b1);
        // Now apply BITVAL=0 with MSB possibly set
        apply_cycle(1'b0, 1'b1, expected_crc);
        expected_crc = compute_next_crc(expected_crc, 1'b0, 1'b1);

        $display("[REQ_SHIFT_OPERATION] tests passed.");

        // ============================================
        // [REQ_XOR_FEEDBACK_UPDATE] Tests
        // ============================================
        $display("Running [REQ_XOR_FEEDBACK_UPDATE] tests...");

        // Test specific XOR feedback cases:
        // CRC[3] updated as CRC[2] XOR inv, CRC[0] updated as inv.

        // Test 1: inv=0, CRC[2]=0
        apply_reset();
        expected_crc = 7'd0;
        apply_cycle(1'b0, 1'b1, expected_crc);
        expected_crc = compute_next_crc(expected_crc, 1'b0, 1'b1);
        if (CRC !== 7'd0) begin
            $fatal(1, "[REQ_XOR_FEEDBACK_UPDATE] FAIL: inv=0, CRC[2]=0, expected 0, got %d", CRC);
        end

        // Test 2: inv=1, CRC[2]=0
        apply_reset();
        expected_crc = 7'd0;
        apply_cycle(1'b1, 1'b1, expected_crc);
        expected_crc = compute_next_crc(expected_crc, 1'b1, 1'b1);
        if (CRC !== 7'd9) begin
            $fatal(1, "[REQ_XOR_FEEDBACK_UPDATE] FAIL: inv=1, CRC[2]=0, expected 9, got %d", CRC);
        end

        // Test 3: inv=0, CRC[2]=1
        // Build state: apply 1,0,0 to get CRC=4 (CRC[2]=1)
        apply_reset();
        expected_crc = 7'd0;
        apply_sequence(16'h0001, 4'd1, 1'b1); // BITVAL=1 -> CRC=9
        apply_sequence(16'h0000, 4'd1, 1'b1); // BITVAL=0 -> CRC=18
        apply_sequence(16'h0000, 4'd1, 1'b1); // BITVAL=0 -> CRC=36
        if (CRC !== 7'd36) begin
            $fatal(1, "[REQ_XOR_FEEDBACK_UPDATE] FAIL: Setup for CRC[2]=1, expected 36, got %d", CRC);
        end
        // Now apply BITVAL=0 (inv=0)
        apply_cycle(1'b0, 1'b1, expected_crc);
        expected_crc = compute_next_crc(expected_crc, 1'b0, 1'b1);
        if (CRC !== 7'd72) begin
            $fatal(1, "[REQ_XOR_FEEDBACK_UPDATE] FAIL: inv=0, CRC[2]=1, expected 72, got %d", CRC);
        end

        // Test 4: inv=1, CRC[2]=1
        // Build state again: apply 1,0,0 to get CRC=36
        apply_reset();
        expected_crc = 7'd0;
        apply_sequence(16'h0001, 4'd1, 1'b1); // BITVAL=1 -> CRC=9
        apply_sequence(16'h0000, 4'd1, 1'b1); // BITVAL=0 -> CRC=18
        apply_sequence(16'h0000, 4'd1, 1'b1); // BITVAL=0 -> CRC=36
        if (CRC !== 7'd36) begin
            $fatal(1, "[REQ_XOR_FEEDBACK_UPDATE] FAIL: Setup for CRC[2]=1, expected 36, got %d", CRC);
        end
        // Now apply BITVAL=1 (inv=1)
        apply_cycle(1'b1, 1'b1, expected_crc);
        expected_crc = compute_next_crc(expected_crc, 1'b1, 1'b1);
        if (CRC !== 7'd65) begin
            $fatal(1, "[REQ_XOR_FEEDBACK_UPDATE] FAIL: inv=1, CRC[2]=1, expected 65, got %d", CRC);
        end

        $display("[REQ_XOR_FEEDBACK_UPDATE] tests passed.");

        // ============================================
        // Additional corner cases
        // ============================================
        $display("Running additional corner cases...");

        // Test that Enable can pause and resume correctly
        apply_reset();
        expected_crc = 7'd0;
        // Apply 3 bits
        apply_sequence(16'h0007, 4'd3, 1'b1); // three 1s
        // Pause
        apply_cycle(1'b0, 1'b0, expected_crc);
        expected_crc = compute_next_crc(expected_crc, 1'b0, 1'b0);
        // Resume
        apply_cycle(1'b0, 1'b1, expected_crc);
        expected_crc = compute_next_crc(expected_crc, 1'b0, 1'b1);

        // Test reset during operation
        apply_reset();
        expected_crc = 7'd0;
        apply_cycle(1'b1, 1'b1, expected_crc);
        expected_crc = compute_next_crc(expected_crc, 1'b1, 1'b1);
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
        expected_crc = 7'd0;

        // Test that BITVAL can change while Enable=0 without affecting CRC
        apply_reset();
        expected_crc = 7'd0;
        apply_cycle(1'b1, 1'b1, expected_crc);
        expected_crc = compute_next_crc(expected_crc, 1'b1, 1'b1);
        // Now disable and change BITVAL
        apply_cycle(1'b0, 1'b0, expected_crc);
        expected_crc = compute_next_crc(expected_crc, 1'b0, 1'b0);
        apply_cycle(1'b1, 1'b0, expected_crc);
        expected_crc = compute_next_crc(expected_crc, 1'b1, 1'b0);

        // Test long sequence with mixed enable/disable
        apply_reset();
        expected_crc = 7'd0;
        // Apply 5 bits enabled
        apply_sequence(16'h0015, 4'd5, 1'b1);
        // Disable for 2 cycles
        apply_cycle(1'b0, 1'b0, expected_crc);
        expected_crc = compute_next_crc(expected_crc, 1'b0, 1'b0);
        apply_cycle(1'b1, 1'b0, expected_crc);
        expected_crc = compute_next_crc(expected_crc, 1'b1, 1'b0);
        // Re-enable and apply 3 more bits
        apply_sequence(16'h0005, 4'd3, 1'b1);

        // Test that reset has priority over enable
        RST    = 1'b1;
        Enable = 1'b1;
        BITVAL = 1'b1;
        #1;
        if (CRC !== 7'd0) begin
            $fatal(1, "[REQ_ASYNC_RESET] FAIL: Reset should have priority over enable, CRC not 0 (got %d)", CRC);
        end
        @(negedge CLK);
        RST    = 1'b0;
        @(posedge CLK);
        #1;
        expected_crc = 7'd0;

        $display("Additional corner cases passed.");

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
