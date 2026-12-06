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
        RST = 1'b1;
        Enable = 1'b0;
        BITVAL = 1'b0;
        @(posedge CLK);
        // After reset, CRC should be 0
        if (CRC !== 7'b0000000) begin
            $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] After reset, CRC should be 0, got %b", CRC);
        end
        expected_crc = 7'b0000000;
        RST = 1'b0;
        @(posedge CLK);
    endtask

    // Task to apply one enabled cycle with given BITVAL and update expected CRC
    task automatic apply_enabled_cycle(input bit val);
        reg inv;
        reg [6:0] next_crc;

        BITVAL = val;
        Enable = 1'b1;
        RST = 1'b0;

        // Compute expected next CRC based on specification:
        // inv = BITVAL ^ CRC[6]
        // CRC[3] = CRC[2] ^ inv
        // CRC[0] = inv
        // All other bits shift right: CRC[6] <- CRC[5], CRC[5] <- CRC[4],
        // CRC[4] <- CRC[3] (old CRC[3] before update? No, the spec says
        // CRC[3] is updated as CRC[2] XOR inv, and CRC[0] is updated as inv.
        // The shift is right by one bit, so:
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

        @(posedge CLK);

        // Check CRC output
        if (CRC !== expected_crc) begin
            $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] After enabled cycle with BITVAL=%b, expected CRC=%b, got %b",
                   val, expected_crc, CRC);
        end
    endtask

    // Task to apply a disabled cycle (Enable=0) and verify CRC holds
    task automatic apply_disabled_cycle(input bit val);
        BITVAL = val;
        Enable = 1'b0;
        RST = 1'b0;
        @(posedge CLK);
        if (CRC !== expected_crc) begin
            $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] During disabled cycle, CRC changed from %b to %b",
                   expected_crc, CRC);
        end
    endtask

    // Task to set CRC state directly via enabled cycles
    // We'll use a sequence of enabled cycles to reach a desired state
    task automatic set_crc_state(input [6:0] target);
        integer i;
        // We need to find a sequence of BITVALs to reach target from current expected_crc.
        // Since we can control BITVAL each cycle, we can reverse the CRC update equation.
        // Given current CRC (C) and desired next CRC (N), we need BITVAL such that:
        // inv = BITVAL ^ C[6]
        // N[0] = inv  => inv = N[0]
        // So BITVAL = N[0] ^ C[6]
        // Then N[3] must equal C[2] ^ inv = C[2] ^ N[0]
        // This imposes a constraint: N[3] must equal C[2] ^ N[0] for the transition to be possible.
        // If not, we need multiple cycles. We'll use a simple approach: apply reset, then
        // apply a sequence of bits that yields the target CRC.
        // For simplicity, we'll just apply a known sequence to reach target, or we can
        // compute a sequence offline. Since we only need a few specific states for the
        // scenarios, we'll hardcode sequences or use a helper.

        // We'll use a brute-force approach: from current state, try both BITVAL=0 and 1,
        // see which one gets us closer to target, but that's complex.
        // Instead, we'll just reset and apply a precomputed sequence for each needed state.
        // For the scenarios, we need:
        // - enabled_feedback_zero: inv=0, so BITVAL == CRC[6]. We can start from reset (CRC=0),
        //   then apply BITVAL=0 (since CRC[6]=0, inv=0). That gives CRC=0 again.
        // - enabled_feedback_one: inv=1, so BITVAL != CRC[6]. From reset, apply BITVAL=1
        //   (CRC[6]=0, inv=1). New CRC: CRC[6:0] = {0,0,0,0,0,0,1}? Let's compute:
        //   old CRC=0, inv=1, new CRC[6]=0, [5]=0, [4]=0, [3]=0^1=1, [2]=0, [1]=0, [0]=1 => 7'b0001001.
        // - enabled_feedback_one_from_msb: inv=1 from MSB=1. Need CRC[6]=1, BITVAL=0.
        //   To get CRC[6]=1, we need to shift a 1 into MSB. From reset, apply sequence to get MSB=1.
        // - enabled_feedback_zero_from_both_one: inv=0 from BITVAL=1 and CRC[6]=1.
        //   Need CRC[6]=1, BITVAL=1.

        // We'll implement a generic sequence applier that finds a path, but for simplicity,
        // we'll just apply a reset and then a specific sequence of bits to reach the desired state.
        // Since the state space is only 128, we can precompute sequences for the needed states.
        // We'll define a helper task that applies a given bit sequence.
        apply_reset();
        // Now apply the provided sequence
        for (i = 0; i < $size(target); i++) begin
            // We'll just apply bits from a precomputed array, but we need to pass the sequence.
            // Instead, we'll handle each scenario separately in the test.
        end
    endtask

    // Task to apply a sequence of enabled cycles
    task automatic apply_sequence(input int len, input bit seq[]);
        int i;
        for (i = 0; i < len; i++) begin
            apply_enabled_cycle(seq[i]);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        CLK = 1'b0;
        RST = 1'b1;
        Enable = 1'b0;
        BITVAL = 1'b0;
        expected_crc = 7'b0000000;

        // Apply reset and check
        @(posedge CLK);
        if (CRC !== 7'b0000000) begin
            $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] Initial reset failed, CRC=%b", CRC);
        end
        RST = 1'b0;
        @(posedge CLK);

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
        // To get CRC[6]=1, we can apply a sequence. From reset, apply BITVAL=1 gives CRC=0001001.
        // Then apply BITVAL=0: inv = 0 ^ CRC[6]=0 => inv=0, CRC becomes {0,0,0,0,1,0,0}? Let's compute:
        // old CRC=0001001, inv=0, new CRC[6]=0, [5]=0, [4]=0, [3]=1^0=1, [2]=0, [1]=0, [0]=0 => 0001000.
        // Not MSB=1. We need a sequence that sets MSB=1. Let's find one:
        // From reset, apply BITVAL=1: CRC=0001001.
        // Apply BITVAL=1: inv=1^0=1, new CRC[6]=0, [5]=0, [4]=0, [3]=0^1=1, [2]=0, [1]=0, [0]=1 => 0001001 again? Wait:
        // old CRC=0001001, CRC[6]=0, inv=1^0=1, new CRC[6]=0, [5]=0, [4]=0, [3]=1^1=0, [2]=0, [1]=0, [0]=1 => 0000001.
        // Apply BITVAL=1: inv=1^0=1, new CRC[6]=0, [5]=0, [4]=0, [3]=0^1=1, [2]=0, [1]=0, [0]=1 => 0001001.
        // This oscillates. We need a different approach.
        // Let's compute a sequence manually:
        // We want CRC[6]=1. The MSB comes from previous CRC[5]. So we need CRC[5]=1 before the cycle.
        // CRC[5] comes from previous CRC[4], etc. So we need to shift a 1 into the register.
        // The only way to get a 1 into the register is via inv=1 setting CRC[0]=1, then shifting it up.
        // To get CRC[6]=1, we need 6 shifts after setting CRC[0]=1.
        // From reset, apply BITVAL=1: CRC=0001001 (CRC[0]=1, CRC[3]=1).
        // Apply BITVAL=0: inv=0^0=0, CRC=0001000 (shift right, CRC[3]=1^0=1, CRC[0]=0).
        // Apply BITVAL=0: inv=0^0=0, CRC=0000100.
        // Apply BITVAL=0: inv=0^0=0, CRC=0000010.
        // Apply BITVAL=0: inv=0^0=0, CRC=0000001.
        // Apply BITVAL=0: inv=0^0=0, CRC=0000000 (CRC[3]=0^0=0).
        // That loses the 1. We need to preserve the 1 as it shifts through CRC[3].
        // The XOR at CRC[3] can corrupt the shifting 1. We need to ensure CRC[2] ^ inv = desired CRC[3].
        // This is getting complicated. Let's use a known sequence that yields a specific CRC with MSB=1.
        // We can compute offline: We want a state where CRC[6]=1. Let's pick CRC=7'b1000000.
        // To get there from reset, we can work backwards.
        // Given next state N, previous state P and BITVAL B satisfy:
        // N[0] = B ^ P[6]  => B = N[0] ^ P[6]
        // N[3] = P[2] ^ N[0]
        // N[6] = P[5]
        // N[5] = P[4]
        // N[4] = P[3]
        // N[2] = P[1]
        // N[1] = P[0]
        // So P[5]=N[6], P[4]=N[5], P[3]=N[4], P[1]=N[2], P[0]=N[1].
        // P[2] = N[3] ^ N[0]
        // P[6] is free? Actually P[6] is not constrained by N except through B.
        // So we can choose P[6] arbitrarily and then B = N[0] ^ P[6].
        // This means from any state P, we can reach any state N in one step by choosing B appropriately,
        // provided we can set P[6] to satisfy the equation? Wait, P[6] is part of the current state,
        // we don't choose it; it's given. So for a given P, we can only reach N if N[0] ^ P[6] gives a valid B,
        // and N[3] must equal P[2] ^ N[0]. The latter is a constraint: P[2] must equal N[3] ^ N[0].
        // So not all transitions are possible in one step.
        // We can use multiple steps. Let's just find a sequence by simulation in our mind or use a precomputed one.
        // Alternatively, we can just apply a sequence that we know works from the polynomial properties.
        // The polynomial is x^7 + x^3 + 1? Actually, the feedback at CRC[3] and CRC[0] with inv suggests
        // polynomial x^7 + x^3 + 1? Wait, standard CRC-7 polynomial is x^7 + x^3 + 1.
        // The update: CRC[3] = CRC[2] ^ inv, CRC[0] = inv, and shift right means the register is
        // shifted towards LSB, with MSB filled from the left? Actually, shifting right means
        // the register content moves to lower indices, and the new MSB (CRC[6]) gets the old CRC[5].
        // This is a right-shifting implementation. The polynomial divisor is applied when inv=1,
        // which corresponds to subtracting (XORing) the polynomial from the shifted data.
        // The polynomial is likely x^7 + x^3 + 1, but the implementation details may vary.
        // For our test, we just need to verify the specified behavior, not the polynomial itself.
        // We can just apply a sequence of bits and check the CRC against our expected model.
        // To get a state with MSB=1, we can apply a sequence that we compute on the fly.
        // Let's write a loop that tries to find a sequence, but that's overkill.
        // Instead, we'll just apply a known sequence: from reset, apply 7 bits of 1's? Let's simulate:
        // Reset: 0000000
        // B=1: inv=1, CRC=0001001
        // B=1: inv=1^0=1, CRC[6]=0, [5]=0, [4]=0, [3]=1^1=0, [2]=0, [1]=0, [0]=1 => 0000001
        // B=1: inv=1^0=1, CRC[6]=0, [5]=0, [4]=0, [3]=0^1=1, [2]=0, [1]=0, [0]=1 => 0001001
        // B=1: inv=1^0=1, CRC=0000001
        // It oscillates. Let's try B=0 after first step:
        // After B=1: 0001001
        // B=0: inv=0^0=0, CRC[6]=0, [5]=0, [4]=0, [3]=1^0=1, [2]=0, [1]=0, [0]=0 => 0001000
        // B=0: inv=0^0=0, CRC=0000100
        // B=0: inv=0^0=0, CRC=0000010
        // B=0: inv=0^0=0, CRC=0000001
        // B=0: inv=0^0=0, CRC=0000000
        // B=1: inv=1^0=1, CRC=0001001
        // We see that the 1 at CRC[3] shifts to CRC[2] then CRC[1] then CRC[0] then out.
        // To get MSB=1, we need a 1 to travel from CRC[0] to CRC[6] without being corrupted.
        // The corruption happens at CRC[3] when inv=1. If we keep inv=0 while the 1 is at CRC[2] (so that CRC[3] gets CRC[2]^0 = CRC[2]), then the 1 passes through CRC[3] safely.
        // So we need inv=0 when the 1 is at CRC[2] (i.e., when old CRC[2]=1, we need inv=0 so new CRC[3]=1).
        // inv = B ^ CRC[6]. So we need B = CRC[6] when CRC[2]=1.
        // Let's try to get a 1 into the register and shift it with inv=0.
        // Start: reset
        // B=1: CRC=0001001 (inv=1, sets CRC[0]=1, CRC[3]=1)
        // Now CRC[2]=0, CRC[1]=0, CRC[0]=1.
        // We want to shift the 1 at CRC[0] to CRC[1] without corrupting the 1 at CRC[3]? Actually we want to eventually get a 1 at CRC[6].
        // Let's just apply B such that inv=0 for the next few cycles.
        // CRC=0001001, CRC[6]=0, so for inv=0 we need B=0.
        // B=0: inv=0, new CRC: CRC[6]=0, [5]=0, [4]=0, [3]=1^0=1, [2]=0, [1]=0, [0]=0 => 0001000
        // B=0: inv=0, new CRC: 0000100
        // B=0: inv=0, new CRC: 0000010
        // B=0: inv=0, new CRC: 0000001
        // B=0: inv=0, new CRC: 0000000 (the 1 at CRC[0] shifts out, and CRC[3] becomes 0^0=0)
        // The 1 at CRC[3] shifted to CRC[2], CRC[1], CRC[0], then out. It never reached CRC[6] because when it was at CRC[5]? Wait, CRC[5] gets old CRC[4]. The 1 was at CRC[3], then CRC[4] gets old CRC[3]=1, so after first B=0, CRC[4]=1. Then next cycle, CRC[5]=old CRC[4]=1, CRC[6]=old CRC[5]=0. Then next, CRC[6]=old CRC[5]=1. Let's trace carefully:
        // State after B=1: CRC = 0001001 (bits: 6=0,5=0,4=0,3=1,2=0,1=0,0=1)
        // B=0: inv=0, new CRC:
        //   CRC[6] = old[5] = 0
        //   CRC[5] = old[4] = 0
        //   CRC[4] = old[3] = 1
        //   CRC[3] = old[2] ^ inv = 0 ^ 0 = 0
        //   CRC[2] = old[1] = 0
        //   CRC[1] = old[0] = 1
        //   CRC[0] = inv = 0
        //   => 0010010? Wait: bits: 6=0,5=0,4=1,3=0,2=0,1=1,0=0 => 0010010 (binary 010010? Let's write 7 bits: 0 0 1 0 0 1 0 = 7'b0010010)
        // I made a mistake earlier. Let's recompute with a proper model.
        // We'll just use the apply_enabled_cycle task which correctly models the expected CRC.
        // So we can just apply a sequence of bits and let the expected_crc update automatically.
        // To get a state with MSB=1, we can just apply a sequence that we know will produce it.
        // Let's just apply a sequence of 1's and 0's until we see MSB=1 in expected_crc.
        // We'll do this in the testbench by looping and checking expected_crc[6].
        // But we need to write the test now. We'll just apply a precomputed sequence.
        // From reset, apply: 1, 0, 0, 0, 0, 0, 0? Let's simulate with our model:
        // We'll do it in the testbench by calling apply_enabled_cycle repeatedly and checking.
        // For the testbench code, we can just write a loop that applies cycles until expected_crc[6]==1.
        // But we need to know the sequence to apply for the scenario. We can just apply a specific sequence
        // that we compute offline. Let's compute manually using the expected model:
        // Reset: 0000000
        // B=1: inv=1, CRC=0001001
        // B=0: inv=0, CRC=0010010
        // B=0: inv=0, CRC=0100100
        // B=0: inv=0, CRC=1001000  -> MSB=1 achieved!
        // So sequence: 1, 0, 0, 0 gives CRC=1001000.
        // Now from this state, we want enabled_feedback_one_from_msb: inv=1 from MSB=1 and BITVAL=0.
        // So we need BITVAL=0, and current CRC[6]=1, so inv = 0 ^ 1 = 1.
        // Apply B=0: expected inv=1, new CRC:
        // old CRC=1001000 (6=1,5=0,4=0,3=1,2=0,1=0,0=0)
        // inv=1
        // new CRC[6]=0, [5]=0, [4]=1, [3]=0^1=1, [2]=0, [1]=0, [0]=1 => 0010011? Let's compute: 6=0,5=0,4=1,3=1,2=0,1=0,0=1 => 0011001? Wait: 4=old[3]=1, 3=old[2]^inv=0^1=1, so bits: 0,0,1,1,0,0,1 = 7'b0011001.
        // We'll just use the apply_enabled_cycle task to do this.

        $display("Scenario: enabled_feedback_one_from_msb");
        apply_reset();
        // Apply sequence to get MSB=1: 1, 0, 0, 0
        apply_enabled_cycle(1'b1); // -> 0001001
        apply_enabled_cycle(1'b0); // -> 0010010
        apply_enabled_cycle(1'b0); // -> 0100100
        apply_enabled_cycle(1'b0); // -> 1001000
        // Now CRC[6]=1, apply BITVAL=0 => inv=1
        apply_enabled_cycle(1'b0);
        // Expected CRC after this cycle is already checked by apply_enabled_cycle
        // We can also verify that inv was 1 by checking the resulting CRC properties?
        // The check inside apply_enabled_cycle verifies the full CRC.

        // Scenario 4: enabled_feedback_zero_from_both_one
        // inv=0 from BITVAL=1 and CRC[6]=1.
        // Need CRC[6]=1, BITVAL=1.
        $display("Scenario: enabled_feedback_zero_from_both_one");
        apply_reset();
        // Get to state with MSB=1 again: 1, 0, 0, 0
        apply_enabled_cycle(1'b1);
        apply_enabled_cycle(1'b0);
        apply_enabled_cycle(1'b0);
        apply_enabled_cycle(1'b0); // CRC=1001000
        // Now apply BITVAL=1, CRC[6]=1 => inv=1^1=0
        apply_enabled_cycle(1'b1);
        // Checked by task.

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
            $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] After disable/enable, CRC mismatch");
        end

        // Verify that reset during operation clears CRC.
        $display("Scenario: reset_during_operation");
        apply_reset();
        apply_enabled_cycle(1'b1);
        apply_enabled_cycle(1'b1);
        // Now apply reset asynchronously? The spec says asynchronous reset.
        // We'll apply reset high, then check on next clock edge.
        RST = 1'b1;
        @(posedge CLK);
        if (CRC !== 7'b0000000) begin
            $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] Reset during operation failed, CRC=%b", CRC);
        end
        expected_crc = 7'b0000000;
        RST = 1'b0;
        @(posedge CLK);

        // Verify that after reset, we can start a new computation.
        apply_enabled_cycle(1'b1);
        if (expected_crc !== 7'b0001001) begin
            $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] After reset and enable, CRC mismatch");
        end

        // All checks passed
        $display("PASS: [REQ_XOR_FEEDBACK_UPDATE]");
        $finish;
    end

endmodule
