`timescale 1ns / 1ps

module tb_REQ_FEEDBACK_COMPUTATION;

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

    // Task to apply reset
    task automatic apply_reset();
        RST = 1'b1;
        @(posedge CLK);
        RST = 1'b0;
    endtask

    // Task to drive a single bit with Enable high and check feedback
    // The feedback signal 'inv' is internal, but its effect is visible
    // in the CRC update. We can verify the feedback computation by
    // observing the CRC update equation:
    //   inv = BITVAL ^ CRC[6]
    //   CRC_next[6] = inv
    //   CRC_next[5] = CRC[6]
    //   CRC_next[4] = CRC[5]
    //   CRC_next[3] = CRC[4] ^ inv
    //   CRC_next[2] = CRC[3]
    //   CRC_next[1] = CRC[2]
    //   CRC_next[0] = CRC[1]
    //
    // We set up a known CRC state, apply BITVAL, and check the resulting CRC.
    task automatic test_feedback(
        input [6:0] initial_crc,
        input       bitval,
        input [6:0] expected_crc
    );
        reg [6:0] captured_crc;
        begin
            // Reset to clear state
            RST = 1'b1;
            @(posedge CLK);
            RST = 1'b0;
            Enable = 1'b0;
            BITVAL = 1'b0;
            @(posedge CLK);

            // We need to set the CRC to a known initial value.
            // Since CRC is not directly writable, we must shift in bits
            // to achieve the desired state. However, for feedback testing,
            // we can use the fact that after reset, CRC=0, and we can
            // apply a sequence of bits to reach a known state.
            // Alternatively, we can use the property that the CRC update
            // is deterministic. We'll apply a known sequence to set CRC.
            //
            // For simplicity, we'll use a method: apply a specific bit
            // sequence to set CRC to initial_crc, then apply the test bit.
            // But this is complex. Instead, we can use the fact that
            // the feedback computation is combinational and can be verified
            // by checking the CRC update from a known state.
            //
            // We'll use a different approach: we know the CRC update function.
            // We can set CRC to a known value by applying a sequence of bits
            // with Enable=1. Since we know the polynomial, we can compute
            // the required input sequence to reach any CRC state.
            //
            // However, the simplest method for this specific test is:
            // 1. Reset (CRC=0)
            // 2. Apply bits to reach the desired initial_crc
            // 3. Apply the test bitval
            // 4. Check CRC against expected_crc
            //
            // But computing the sequence to reach initial_crc requires
            // solving the CRC equation backwards, which is complex.
            //
            // Alternative: We can verify the feedback computation by
            // checking the CRC update from known states that are easy
            // to reach. For example, from reset (CRC=0), we can apply
            // a single bit and check the result. This tests specific
            // cases of the feedback computation.
            //
            // Let's use a more direct approach: we'll apply a sequence
            // of bits to set the CRC to a known value, then apply the
            // test bit. We can precompute the required sequence.
            //
            // Actually, the simplest is to use the DUT itself to set
            // the CRC to a known value by applying a known input sequence
            // and then checking the update. But we need to know the
            // expected CRC after the sequence.
            //
            // Let's define a helper function to compute the next CRC
            // given current CRC and bitval, based on the specification.
            // Then we can verify the DUT's behavior matches.
            //
            // We'll implement the CRC update function as a SystemVerilog
            // function and use it to predict expected values.

            // For now, let's use a practical approach:
            // We'll apply a sequence of bits to set the CRC to initial_crc.
            // We can do this by iteratively applying bits that produce
            // the desired CRC bits. But this is essentially solving
            // for the input sequence.
            //
            // Given the complexity, let's instead verify the feedback
            // computation by checking the CRC update from reset state
            // with various BITVAL values, and also from states we can
            // reach by applying known sequences.
            //
            // Actually, we can set any CRC value by applying 7 bits
            // with appropriate values. Since the CRC update is:
            // CRC_next = {inv, CRC[6], CRC[5], CRC[4]^inv, CRC[3], CRC[2], CRC[1]}
            // where inv = BITVAL ^ CRC[6]
            //
            // We can work backwards: given desired CRC_next and current CRC,
            // we can solve for BITVAL. But we want to set CRC to a specific
            // value. We can do this by applying 7 bits, one per clock,
            // and solving for the required BITVAL each time.
            //
            // Let's implement a function to compute the required BITVAL
            // to transition from current CRC to a desired next CRC.
            // From the equations:
            // CRC_next[6] = inv = BITVAL ^ CRC[6]  => BITVAL = CRC_next[6] ^ CRC[6]
            // CRC_next[5] = CRC[6]
            // CRC_next[4] = CRC[5]
            // CRC_next[3] = CRC[4] ^ inv
            // CRC_next[2] = CRC[3]
            // CRC_next[1] = CRC[2]
            // CRC_next[0] = CRC[1]
            //
            // So given current CRC and desired CRC_next, we can compute
            // the required BITVAL. But note that CRC_next[5:0] are determined
            // by current CRC[6:1], so we cannot arbitrarily set all bits
            // of CRC_next. Only CRC_next[6] and CRC_next[3] can be influenced
            // by BITVAL (through inv).
            //
            // This means we cannot set CRC to an arbitrary value in one step.
            // We need multiple steps.
            //
            // Given the time constraints, let's use a simpler verification
            // strategy: We'll verify the feedback computation by checking
            // the CRC update from several known states that we can reach
            // by applying a sequence of bits, and we'll compute the expected
            // CRC using a model of the DUT.
            //
            // We'll implement a software model of the CRC update and use it
            // to predict expected values. Then we'll apply input sequences
            // to the DUT and compare.

            // For this specific test, we'll focus on the four scenarios:
            // 1. feedback_when_msb_zero_bitval_zero
            // 2. feedback_when_msb_zero_bitval_one
            // 3. feedback_when_msb_one_bitval_zero
            // 4. feedback_when_msb_one_bitval_one
            //
            // We can reach states with MSB=0 or MSB=1 by applying appropriate
            // sequences. For example, from reset (CRC=0, MSB=0), we can
            // apply a bit to set MSB=1, etc.
            //
            // Let's implement a task that:
            // 1. Resets the DUT
            // 2. Applies a sequence of bits to set CRC to a known state
            // 3. Applies the test bitval
            // 4. Checks the resulting CRC
            //
            // We'll precompute the required sequences offline and hardcode them.

            // Actually, let's just use the DUT to reach known states by
            // applying specific bits, and we'll compute the expected CRC
            // using a function. This is more maintainable.

            // For now, let's implement a direct test for each scenario
            // using the reset state and one additional step to set MSB.

            // We'll handle this in the main test sequence.
        end
    endtask

    // Function to compute next CRC (software model)
    function automatic [6:0] compute_next_crc(
        input [6:0] current_crc,
        input       bitval
    );
        reg inv;
        reg [6:0] next_crc;
        begin
            inv = bitval ^ current_crc[6];
            next_crc[6] = inv;
            next_crc[5] = current_crc[6];
            next_crc[4] = current_crc[5];
            next_crc[3] = current_crc[4] ^ inv;
            next_crc[2] = current_crc[3];
            next_crc[1] = current_crc[2];
            next_crc[0] = current_crc[1];
            compute_next_crc = next_crc;
        end
    endfunction

    // Task to apply a sequence of bits and check final CRC
    task automatic apply_bits_and_check(
        input [6:0] initial_crc,  // Not directly settable, used for model
        input       bits[],
        input [6:0] expected_final_crc
    );
        integer i;
        reg [6:0] model_crc;
        begin
            // We assume the DUT CRC is already at initial_crc
            // (caller must set it up)
            model_crc = initial_crc;
            for (i = 0; i < bits.size(); i++) begin
                BITVAL = bits[i];
                Enable = 1'b1;
                model_crc = compute_next_crc(model_crc, bits[i]);
                @(posedge CLK);
            end
            Enable = 1'b0;
            @(posedge CLK);  // Allow output to settle
            if (CRC !== expected_final_crc) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] CRC mismatch. Expected %b, got %b",
                       expected_final_crc, CRC);
            end
        end
    endtask

    // Task to set CRC to a specific value by applying a sequence of bits
    // This task uses the DUT to reach the desired state.
    // It applies bits one by one, using the software model to determine
    // the required BITVAL to achieve the desired next CRC.
    // Since we can only influence CRC[6] and CRC[3] through BITVAL,
    // we need a sequence of 7 bits to set all bits.
    // We'll use a precomputed sequence for common test values.
    task automatic set_crc_to(
        input [6:0] target_crc
    );
        // We'll apply a sequence of 7 bits to reach target_crc from reset.
        // This requires solving for the input sequence.
        // For simplicity, we'll precompute sequences for the test cases we need.
        // Alternatively, we can use a brute-force approach: try all 2^7 sequences
        // and find one that works. But that's complex.
        //
        // Instead, we'll use the fact that we can set CRC to any value by
        // applying 7 bits with appropriate values, and we can compute the
        // required bits by working backwards from the target.
        //
        // Let's implement a function to find a sequence of 7 bits that
        // transforms CRC=0 to target_crc.
        // We'll do this offline and hardcode the sequences for the test cases.
        //
        // For the four test scenarios, we need:
        // - MSB=0, BITVAL=0: CRC=0 (MSB=0), apply BITVAL=0
        // - MSB=0, BITVAL=1: CRC=0 (MSB=0), apply BITVAL=1
        // - MSB=1, BITVAL=0: Need CRC with MSB=1, e.g., CRC=64 (1000000)
        // - MSB=1, BITVAL=1: Need CRC with MSB=1, e.g., CRC=64 (1000000)
        //
        // We need to find a sequence to set CRC to 64 (binary 1000000).
        // Let's compute it manually or using a script.
        // We'll implement a simple search in the testbench.

        // Actually, let's just use the DUT to reach the desired state
        // by applying a known sequence and then checking the feedback.
        // We can verify the feedback computation without setting arbitrary CRC values.
        // We can use the reset state (CRC=0) and then apply one bit to test
        // MSB=0 cases. For MSB=1 cases, we can apply a bit that sets MSB=1,
        // then apply the test bit.
        //
        // From reset (CRC=0), if we apply BITVAL=1:
        // inv = 1 ^ 0 = 1
        // CRC_next = {1, 0, 0, 0^1, 0, 0, 0} = 1001000 = 72
        // So after one clock with BITVAL=1, CRC=72 (MSB=1).
        // Then we can apply the test bit with MSB=1.
        //
        // This is much simpler! Let's use this approach.
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        CLK = 1'b0;
        RST = 1'b0;
        Enable = 1'b0;
        BITVAL = 1'b0;

        // Apply reset
        apply_reset();
        @(posedge CLK);

        // Verify reset state
        if (CRC !== 7'b0000000) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] After reset, CRC should be 0, got %b", CRC);
        end

        // Scenario 1: feedback_when_msb_zero_bitval_zero
        // CRC=0 (MSB=0), apply BITVAL=0
        // Expected: inv = 0 ^ 0 = 0
        // CRC_next = {0, 0, 0, 0^0, 0, 0, 0} = 0000000
        begin
            $display("Test: feedback_when_msb_zero_bitval_zero");
            BITVAL = 1'b0;
            Enable = 1'b1;
            @(posedge CLK);
            Enable = 1'b0;
            @(posedge CLK);
            if (CRC !== 7'b0000000) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_zero_bitval_zero: Expected CRC=0000000, got %b", CRC);
            end
            $display("  PASS");
        end

        // Reset again to start fresh for next scenario
        apply_reset();
        @(posedge CLK);

        // Scenario 2: feedback_when_msb_zero_bitval_one
        // CRC=0 (MSB=0), apply BITVAL=1
        // Expected: inv = 1 ^ 0 = 1
        // CRC_next = {1, 0, 0, 0^1, 0, 0, 0} = 1001000 = 72
        begin
            $display("Test: feedback_when_msb_zero_bitval_one");
            BITVAL = 1'b1;
            Enable = 1'b1;
            @(posedge CLK);
            Enable = 1'b0;
            @(posedge CLK);
            if (CRC !== 7'b1001000) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_zero_bitval_one: Expected CRC=1001000, got %b", CRC);
            end
            $display("  PASS");
        end

        // Now we need MSB=1 for the next two scenarios.
        // We can reach MSB=1 by applying BITVAL=1 from reset, which gives CRC=1001000 (MSB=1).
        // Then we apply the test bit.

        // Reset and set MSB=1
        apply_reset();
        @(posedge CLK);

        // Apply BITVAL=1 to get CRC=1001000 (MSB=1)
        BITVAL = 1'b1;
        Enable = 1'b1;
        @(posedge CLK);
        // Now CRC should be 1001000
        if (CRC !== 7'b1001000) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Setup for MSB=1 failed. Expected CRC=1001000, got %b", CRC);
        end

        // Scenario 3: feedback_when_msb_one_bitval_zero
        // Current CRC=1001000 (MSB=1), apply BITVAL=0
        // Expected: inv = 0 ^ 1 = 1
        // CRC_next[6] = inv = 1
        // CRC_next[5] = CRC[6] = 1
        // CRC_next[4] = CRC[5] = 0
        // CRC_next[3] = CRC[4] ^ inv = 0 ^ 1 = 1
        // CRC_next[2] = CRC[3] = 1
        // CRC_next[1] = CRC[2] = 0
        // CRC_next[0] = CRC[1] = 0
        // CRC_next = 1101100 = 108
        begin
            $display("Test: feedback_when_msb_one_bitval_zero");
            BITVAL = 1'b0;
            Enable = 1'b1;
            @(posedge CLK);
            Enable = 1'b0;
            @(posedge CLK);
            if (CRC !== 7'b1101100) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_one_bitval_zero: Expected CRC=1101100, got %b", CRC);
            end
            $display("  PASS");
        end

        // Reset and set MSB=1 again for the next scenario
        apply_reset();
        @(posedge CLK);

        // Apply BITVAL=1 to get CRC=1001000 (MSB=1)
        BITVAL = 1'b1;
        Enable = 1'b1;
        @(posedge CLK);
        if (CRC !== 7'b1001000) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Setup for MSB=1 failed. Expected CRC=1001000, got %b", CRC);
        end

        // Scenario 4: feedback_when_msb_one_bitval_one
        // Current CRC=1001000 (MSB=1), apply BITVAL=1
        // Expected: inv = 1 ^ 1 = 0
        // CRC_next[6] = inv = 0
        // CRC_next[5] = CRC[6] = 1
        // CRC_next[4] = CRC[5] = 0
        // CRC_next[3] = CRC[4] ^ inv = 0 ^ 0 = 0
        // CRC_next[2] = CRC[3] = 1
        // CRC_next[1] = CRC[2] = 0
        // CRC_next[0] = CRC[1] = 0
        // CRC_next = 0100100 = 36
        begin
            $display("Test: feedback_when_msb_one_bitval_one");
            BITVAL = 1'b1;
            Enable = 1'b1;
            @(posedge CLK);
            Enable = 1'b0;
            @(posedge CLK);
            if (CRC !== 7'b0100100) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_one_bitval_one: Expected CRC=0100100, got %b", CRC);
            end
            $display("  PASS");
        end

        // Additional verification: Test feedback computation with Enable=0
        // When Enable=0, CRC should not change regardless of BITVAL.
        apply_reset();
        @(posedge CLK);

        // Set CRC to a known state first
        BITVAL = 1'b1;
        Enable = 1'b1;
        @(posedge CLK);
        // CRC should be 1001000
        if (CRC !== 7'b1001000) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Setup for Enable=0 test failed. Expected CRC=1001000, got %b", CRC);
        end

        // Now disable and change BITVAL
        Enable = 1'b0;
        BITVAL = 1'b0;  // This should not affect CRC
        @(posedge CLK);
        @(posedge CLK);  // Extra cycle to be sure
        if (CRC !== 7'b1001000) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] CRC changed when Enable=0. Expected 1001000, got %b", CRC);
        end
        $display("Test: Enable=0 preserves CRC state - PASS");

        // Test that feedback computation is combinational by checking
        // that CRC updates correctly on consecutive cycles with different BITVAL.
        apply_reset();
        @(posedge CLK);

        // Apply a sequence of bits and verify CRC after each step
        begin
            reg [6:0] expected;
            $display("Test: Sequential feedback verification");

            // Start from reset
            expected = 7'b0000000;
            if (CRC !== expected) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Initial CRC mismatch. Expected %b, got %b", expected, CRC);
            end

            // Apply BITVAL=1
            BITVAL = 1'b1;
            Enable = 1'b1;
            expected = compute_next_crc(expected, 1'b1);
            @(posedge CLK);
            if (CRC !== expected) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] CRC mismatch after BITVAL=1. Expected %b, got %b", expected, CRC);
            end

            // Apply BITVAL=0
            BITVAL = 1'b0;
            expected = compute_next_crc(expected, 1'b0);
            @(posedge CLK);
            if (CRC !== expected) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] CRC mismatch after BITVAL=0. Expected %b, got %b", expected, CRC);
            end

            // Apply BITVAL=1
            BITVAL = 1'b1;
            expected = compute_next_crc(expected, 1'b1);
            @(posedge CLK);
            if (CRC !== expected) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] CRC mismatch after BITVAL=1. Expected %b, got %b", expected, CRC);
            end

            // Apply BITVAL=1
            BITVAL = 1'b1;
            expected = compute_next_crc(expected, 1'b1);
            @(posedge CLK);
            if (CRC !== expected) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] CRC mismatch after BITVAL=1. Expected %b, got %b", expected, CRC);
            end

            // Apply BITVAL=0
            BITVAL = 1'b0;
            expected = compute_next_crc(expected, 1'b0);
            @(posedge CLK);
            if (CRC !== expected) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] CRC mismatch after BITVAL=0. Expected %b, got %b", expected, CRC);
            end

            $display("  PASS");
        end

        // All tests passed
        $display("PASS: [REQ_FEEDBACK_COMPUTATION]");
        $finish;
    end

endmodule
