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

    // Task to drive a single bit with Enable=1 and check feedback
    // The feedback signal 'inv' is internal, but we can infer it from
    // the CRC update behavior. According to the spec:
    // inv = BITVAL ^ CRC[6]
    // When Enable=1, the CRC is updated using this inv.
    // We can verify the feedback computation by setting up known CRC states,
    // applying BITVAL, and checking the resulting CRC against expected values
    // derived from the correct inv computation.
    task automatic check_feedback(
        input [6:0] initial_crc,
        input       bitval,
        input [6:0] expected_crc
    );
        reg [6:0] captured_crc;
        begin
            // First, reset to clear state
            RST = 1'b1;
            @(posedge CLK);
            RST = 1'b0;
            Enable = 1'b0;
            BITVAL = 1'b0;
            @(posedge CLK);

            // We need to set the CRC to a known initial value.
            // Since we cannot directly write to CRC, we must shift in bits
            // to achieve the desired state. However, the CRC update depends
            // on the current CRC and BITVAL. We can use a sequence of
            // operations to set the CRC. But for simplicity, we can use
            // the fact that after reset, CRC=0. We can then apply specific
            // BITVAL sequences to reach the desired initial_crc.
            // Alternatively, we can test the feedback computation by
            // observing the CRC transition from a known state.
            // The simplest approach: use reset to get CRC=0, then apply
            // a sequence to set CRC to initial_crc, then apply the test bit.
            // However, this is complex. Instead, we can test the feedback
            // indirectly by verifying the CRC update equation.
            // The spec says: inv = BITVAL ^ CRC[6].
            // The CRC update (when Enable=1) is:
            // CRC_next = {CRC[5:0], 1'b0} ^ (inv ? 7'b0001000 : 7'b0)  // XOR at bit 3
            // Actually, from the spec: "conditionally XORing specific bits of the CRC
            // register with the inv signal, particularly at CRC[3]".
            // This implies: CRC_next[6:0] = {CRC[5:0], 1'b0} ^ {3'b0, inv, 3'b0}
            // i.e., CRC[3] gets XORed with inv, others just shift.
            // Let's verify this interpretation by testing.

            // To set CRC to a specific initial_crc, we can use the fact that
            // we can apply a sequence of bits with Enable=1. But it's easier
            // to test the feedback by starting from reset (CRC=0) and applying
            // a single bit, then checking the result. This tests the case
            // where CRC[6]=0. To test CRC[6]=1, we need to first set CRC[6]=1.
            // We can do this by applying a sequence that sets CRC[6]=1.
            // Let's derive the sequence: We want CRC[6]=1.
            // From CRC=0, apply BITVAL=1: inv = 1 ^ 0 = 1.
            // CRC_next = {6'b0, 0} ^ {3'b0, 1, 3'b0} = 7'b0001000.
            // Now CRC=0001000, CRC[6]=0.
            // Apply BITVAL=0: inv = 0 ^ 0 = 0, CRC_next = {0010000} = 7'b0010000.
            // Apply BITVAL=0: inv = 0 ^ 0 = 0, CRC_next = {0100000} = 7'b0100000.
            // Apply BITVAL=0: inv = 0 ^ 0 = 0, CRC_next = {1000000} = 7'b1000000.
            // Now CRC[6]=1. So we can set CRC=7'b1000000 by applying sequence: 1,0,0,0.
            // Then we can test with CRC[6]=1.

            // Let's implement a helper to set CRC to a desired value.
            // But we need to know the exact polynomial to compute the sequence.
            // From the spec: "conditionally XORing specific bits ... particularly at CRC[3]"
            // This suggests the polynomial is x^7 + x^3 + 1? Actually, shifting right and
            // XORing at bit 3 with inv is equivalent to polynomial division by x^7 + x^3 + 1
            // if we consider the feedback. Let's assume the update is:
            // CRC_next = {CRC[5:0], 1'b0} ^ (inv ? 7'b0001000 : 7'b0);
            // This matches typical CRC-7 with polynomial x^7 + x^3 + 1.
            // We'll use this model for expected values.

            // For the feedback test, we don't need to set arbitrary CRC.
            // We can test the four combinations by:
            // 1. CRC[6]=0, BITVAL=0: inv=0
            // 2. CRC[6]=0, BITVAL=1: inv=1
            // 3. CRC[6]=1, BITVAL=0: inv=1
            // 4. CRC[6]=1, BITVAL=1: inv=0
            // We can achieve CRC[6]=0 by reset.
            // We can achieve CRC[6]=1 by shifting in a sequence that sets bit 6.
            // Then apply the test bit and check the CRC update.

            // Let's do it step by step.
        end
    endtask

    // Function to compute expected CRC next state
    function automatic [6:0] compute_crc_next(
        input [6:0] current_crc,
        input       bitval
    );
        reg inv;
        begin
            inv = bitval ^ current_crc[6];
            // Shift right by 1, insert 0 at MSB, then XOR inv at bit 3
            compute_crc_next = {1'b0, current_crc[6:1]} ^ (inv ? 7'b0001000 : 7'b0);
        end
    endfunction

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

        // After reset, CRC should be 0
        if (CRC !== 7'b0000000) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] After reset, CRC is not 0");
        end

        // Test scenario 1: feedback_when_msb_zero_bitval_zero
        // CRC[6]=0 (after reset), BITVAL=0 => inv = 0
        begin
            reg [6:0] expected;
            Enable = 1'b1;
            BITVAL = 1'b0;
            expected = compute_crc_next(7'b0000000, 1'b0);
            @(posedge CLK);
            #1; // small delay to allow combinational settling
            if (CRC !== expected) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_zero_bitval_zero: Expected CRC=%b, got %b", expected, CRC);
            end
        end

        // Test scenario 2: feedback_when_msb_zero_bitval_one
        // CRC[6]=0 (still 0 after previous test? Let's check: after previous, CRC=0 because inv=0, shift right gives 0)
        // Actually, after scenario 1, CRC=0. So CRC[6]=0. BITVAL=1 => inv=1
        begin
            reg [6:0] expected;
            Enable = 1'b1;
            BITVAL = 1'b1;
            expected = compute_crc_next(7'b0000000, 1'b1);
            @(posedge CLK);
            #1;
            if (CRC !== expected) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_zero_bitval_one: Expected CRC=%b, got %b", expected, CRC);
            end
        end

        // Now we need CRC[6]=1 for the next tests.
        // After scenario 2, CRC = 7'b0001000 (since inv=1, shift 0 gives 0000000, XOR 0001000 = 0001000)
        // CRC[6]=0 still. We need to set CRC[6]=1.
        // Apply sequence to get CRC[6]=1:
        // Current CRC = 0001000
        // Apply BITVAL=0: inv = 0 ^ 0 = 0, CRC_next = {0, 000100} = 0000100
        // Apply BITVAL=0: inv = 0 ^ 0 = 0, CRC_next = {0, 000010} = 0000010
        // Apply BITVAL=0: inv = 0 ^ 0 = 0, CRC_next = {0, 000001} = 0000001
        // Apply BITVAL=0: inv = 0 ^ 0 = 0, CRC_next = {0, 000000} = 0000000
        // That doesn't set bit 6. Let's think: To set bit 6, we need a 1 shifted into bit 6.
        // The shift register shifts right, so new MSB is always 0 (since we shift in 0 from left).
        // Wait, the spec says: "shifting the CRC register to the right by one bit".
        // So CRC[6] gets the value of CRC[5], CRC[5] gets CRC[4], ..., CRC[0] gets something?
        // Actually, shifting right: CRC_next = {1'b0, CRC[6:1]}? Or {CRC[5:0], 1'b0}?
        // The spec says: "shifting the CRC register to the right by one bit and conditionally XORing specific bits".
        // Typically, in serial CRC, the register shifts towards the LSB, and the MSB is filled with the feedback?
        // Let's re-read: "The update mechanism involves shifting the CRC register to the right by one bit and conditionally XORing specific bits of the CRC register with the inv signal, which is the XOR of the BITVAL input and the most significant bit (MSB) of the CRC register (CRC[6]). This conditional XOR operation, particularly at CRC[3], simulates the division by the generator polynomial's effect"
        // This suggests: CRC is shifted right, so CRC[6] becomes what was CRC[5], etc., and CRC[0] becomes something (maybe inv? or 0?).
        // But then it says "conditionally XORing ... at CRC[3]". So after shift, CRC[3] is XORed with inv.
        // What is shifted into CRC[0]? The spec doesn't explicitly say, but typically in such feedback shift registers, the MSB (CRC[6]) is fed back into specific taps.
        // Actually, the common LFSR for CRC: shift right, insert inv at MSB? Or shift right, insert 0 at MSB, and XOR inv at polynomial taps?
        // Let's analyze the description: "inv is the XOR of BITVAL and CRC[6]". This is the feedback value.
        // "shifting the CRC register to the right by one bit" means CRC[6] gets 0? Or gets something else?
        // In many CRC implementations, the register is shifted, and the bit shifted out (MSB) is combined with input to form feedback that is XORed at specific positions.
        // Here, inv = BITVAL ^ CRC[6]. Then this inv is XORed at CRC[3] (and possibly other bits? "particularly at CRC[3]" suggests maybe only at CRC[3]).
        // So the operation is: shift right (losing CRC[0]? or shifting in 0 at MSB?), then XOR inv at bit 3.
        // Let's test empirically with the DUT. We can apply patterns and observe.
        // But for the testbench, we need to predict the expected CRC.
        // Let's assume the shift is: CRC_next = {1'b0, CRC[6:1]} ^ (inv ? 7'b0001000 : 7'b0);
        // This means CRC[0] is lost, and MSB becomes 0. Then bit 3 is toggled if inv=1.
        // Let's verify with scenario 2: CRC=0, BITVAL=1 => inv=1. CRC_next = {0,0} ^ 0001000 = 0001000. That matches our earlier step.
        // Now, to get CRC[6]=1, we need a 1 in bit 6. Since MSB is always filled with 0 after shift, the only way to get a 1 in bit 6 is through the XOR operation. But XOR only affects bit 3. So bit 6 can never become 1? That would be a problem.
        // Wait, maybe the shift is in the other direction? "shifting the CRC register to the right" means towards LSB, so MSB gets the value from the left? No, shifting right means bits move to lower indices. So CRC[6] (MSB) gets the value of CRC[5]? Actually, if you shift right, the bit at position 6 moves to 5, 5 to 4, etc. The MSB (position 6) becomes empty, typically filled with 0 or with feedback.
        // Let's reconsider: In a typical LFSR, you shift, and the input bit (or feedback) is inserted at the MSB or LSB depending on the direction.
        // The spec says: "shifting the CRC register to the right by one bit and conditionally XORing specific bits of the CRC register with the inv signal". This could mean: shift the whole register right, so CRC[6] becomes CRC[5], CRC[5] becomes CRC[4], ..., CRC[0] becomes something (maybe inv? or 0?). Then XOR inv at specific positions (like CRC[3]).
        // If CRC[6] becomes CRC[5], then CRC[6] can become 1 if CRC[5] was 1.
        // Let's test this interpretation: CRC_next[6] = CRC[5], CRC_next[5] = CRC[4], ..., CRC_next[1] = CRC[0], CRC_next[0] = ??? (maybe 0 or inv?).
        // And then CRC_next[3] ^= inv.
        // This is equivalent to: CRC_next = {CRC[5:0], 1'b0} ^ (inv ? 7'b0001000 : 7'b0);  // if CRC[0] gets 0
        // Or CRC_next = {CRC[5:0], inv} ^ (inv ? 7'b0001000 : 7'b0); // if CRC[0] gets inv
        // Let's see which one allows CRC[6] to become 1. With CRC_next[6] = CRC[5], we can get 1 if CRC[5]=1.
        // In our earlier sequence, after scenario 2, CRC=0001000. CRC[5]=0, CRC[4]=0, CRC[3]=1, CRC[2]=0, CRC[1]=0, CRC[0]=0.
        // If we apply BITVAL=0: inv = 0 ^ 0 = 0. CRC_next = {CRC[5:0], 0} ^ 0 = {0001000, 0} = 0010000. Now CRC[6]=0, CRC[5]=0, CRC[4]=1, CRC[3]=0, etc.
        // Apply BITVAL=0 again: inv=0, CRC_next = {0100000} = 0100000. CRC[6]=0.
        // Apply BITVAL=0 again: inv=0, CRC_next = {1000000} = 1000000. Now CRC[6]=1! Yes, we got CRC[6]=1.
        // So the shift is indeed {CRC[5:0], 1'b0} (shift left? Wait, if CRC[6] gets CRC[5], that's a left shift? No, indices: 6 is MSB, 0 is LSB. If we shift towards LSB (right), then the value at higher index moves to lower index? Actually, shifting right means dividing by 2, so the MSB becomes 0 and LSB is shifted out. But here, CRC[6] gets CRC[5], which means the register is shifting left (towards higher indices). Let's clarify: In the RTL, if we have a register CRC[6:0], shifting right would be {1'b0, CRC[6:1]}. Shifting left would be {CRC[5:0], 1'b0}. The description says "shifting the CRC register to the right by one bit". But the behavior we deduced (CRC[6] gets CRC[5]) is actually a left shift. There might be confusion in the spec wording. Let's trust the empirical model: CRC_next = {CRC[5:0], 1'b0} ^ (inv ? 7'b0001000 : 7'b0). This is a left shift (towards MSB) with 0 inserted at LSB, and then XOR at bit 3. This matches typical CRC implementations where the polynomial is x^7 + x^3 + 1, and the register shifts left, with feedback XORed at the taps.
        // Let's verify with scenario 1: CRC=0, BITVAL=0 => inv=0, CRC_next = 0. OK.
        // Scenario 2: CRC=0, BITVAL=1 => inv=1, CRC_next = 0001000. OK.
        // So we'll use this model.

        // Now we need to set CRC[6]=1 for the next tests.
        // Current CRC after scenario 2: 0001000.
        // Apply BITVAL=0 three times to shift the 1 to bit 6.
        begin
            reg [6:0] expected;
            Enable = 1'b1;
            // Step 1: BITVAL=0, current CRC=0001000
            BITVAL = 1'b0;
            expected = compute_crc_next(7'b0001000, 1'b0);
            @(posedge CLK);
            #1;
            if (CRC !== expected) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Intermediate step 1: Expected CRC=%b, got %b", expected, CRC);
            end
            // Step 2: BITVAL=0, current CRC=0010000
            BITVAL = 1'b0;
            expected = compute_crc_next(7'b0010000, 1'b0);
            @(posedge CLK);
            #1;
            if (CRC !== expected) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Intermediate step 2: Expected CRC=%b, got %b", expected, CRC);
            end
            // Step 3: BITVAL=0, current CRC=0100000
            BITVAL = 1'b0;
            expected = compute_crc_next(7'b0100000, 1'b0);
            @(posedge CLK);
            #1;
            if (CRC !== expected) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Intermediate step 3: Expected CRC=%b, got %b", expected, CRC);
            end
            // Now CRC should be 1000000, CRC[6]=1.
            if (CRC !== 7'b1000000) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Failed to set CRC[6]=1, CRC=%b", CRC);
            end
        end

        // Test scenario 3: feedback_when_msb_one_bitval_zero
        // CRC[6]=1, BITVAL=0 => inv = 0 ^ 1 = 1
        begin
            reg [6:0] expected;
            Enable = 1'b1;
            BITVAL = 1'b0;
            expected = compute_crc_next(7'b1000000, 1'b0);
            @(posedge CLK);
            #1;
            if (CRC !== expected) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_one_bitval_zero: Expected CRC=%b, got %b", expected, CRC);
            end
        end

        // Now we need CRC[6]=1 again for the next test.
        // After scenario 3, CRC = compute_crc_next(1000000, 0) = {0000000} ^ (1 ? 0001000 : 0) = 0001000? Wait:
        // CRC=1000000, BITVAL=0 => inv=1.
        // CRC_next = {0000000} ^ 0001000 = 0001000. So CRC=0001000.
        // We need to set CRC[6]=1 again. Repeat the shifting sequence.
        begin
            reg [6:0] expected;
            Enable = 1'b1;
            // Step 1: BITVAL=0, current CRC=0001000
            BITVAL = 1'b0;
            expected = compute_crc_next(7'b0001000, 1'b0);
            @(posedge CLK);
            #1;
            if (CRC !== expected) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Intermediate step 4: Expected CRC=%b, got %b", expected, CRC);
            end
            // Step 2: BITVAL=0, current CRC=0010000
            BITVAL = 1'b0;
            expected = compute_crc_next(7'b0010000, 1'b0);
            @(posedge CLK);
            #1;
            if (CRC !== expected) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Intermediate step 5: Expected CRC=%b, got %b", expected, CRC);
            end
            // Step 3: BITVAL=0, current CRC=0100000
            BITVAL = 1'b0;
            expected = compute_crc_next(7'b0100000, 1'b0);
            @(posedge CLK);
            #1;
            if (CRC !== expected) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Intermediate step 6: Expected CRC=%b, got %b", expected, CRC);
            end
            // Now CRC should be 1000000
            if (CRC !== 7'b1000000) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Failed to set CRC[6]=1 again, CRC=%b", CRC);
            end
        end

        // Test scenario 4: feedback_when_msb_one_bitval_one
        // CRC[6]=1, BITVAL=1 => inv = 1 ^ 1 = 0
        begin
            reg [6:0] expected;
            Enable = 1'b1;
            BITVAL = 1'b1;
            expected = compute_crc_next(7'b1000000, 1'b1);
            @(posedge CLK);
            #1;
            if (CRC !== expected) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_one_bitval_one: Expected CRC=%b, got %b", expected, CRC);
            end
        end

        // Additional check: Verify that when Enable=0, CRC does not change even if inv would be different.
        // This is not strictly part of the feedback computation requirement, but it's a good corner case.
        // However, the requirement is specifically about the combinational inv signal.
        // We can test that the feedback path is only active when Enable=1.
        // Set up a condition where inv=1, but Enable=0, and check CRC unchanged.
        begin
            reg [6:0] current_crc;
            // First, set CRC to some known value, e.g., 0001000 (inv would be 1 if BITVAL=0 and CRC[6]=0? Actually CRC[6]=0, BITVAL=0 => inv=0. We want inv=1, so need CRC[6]=1 or BITVAL=1.)
            // Let's set CRC=1000000 (CRC[6]=1) and BITVAL=0 => inv=1.
            // We'll do a reset and then set CRC=1000000 as before.
            apply_reset();
            @(posedge CLK);
            // Set CRC=1000000
            Enable = 1'b1;
            BITVAL = 1'b1; // to get 0001000
            @(posedge CLK);
            BITVAL = 1'b0; // 0010000
            @(posedge CLK);
            BITVAL = 1'b0; // 0100000
            @(posedge CLK);
            BITVAL = 1'b0; // 1000000
            @(posedge CLK);
            if (CRC !== 7'b1000000) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Setup for Enable=0 test failed, CRC=%b", CRC);
            end
            // Now disable, apply BITVAL=0 (inv=1), and check CRC unchanged.
            Enable = 1'b0;
            BITVAL = 1'b0;
            current_crc = CRC;
            @(posedge CLK);
            #1;
            if (CRC !== current_crc) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] CRC changed when Enable=0, expected %b, got %b", current_crc, CRC);
            end
        end

        // All tests passed
        $display("PASS: [REQ_FEEDBACK_COMPUTATION]");
        $finish;
    end

endmodule
