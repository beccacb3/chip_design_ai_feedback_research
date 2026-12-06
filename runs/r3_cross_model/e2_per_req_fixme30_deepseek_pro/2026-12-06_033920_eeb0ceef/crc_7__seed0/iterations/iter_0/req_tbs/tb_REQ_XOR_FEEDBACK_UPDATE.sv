`timescale 1ns / 1ps

module tb_REQ_XOR_FEEDBACK_UPDATE;

    // DUT signals
    reg        BITVAL;
    reg        Enable;
    reg        CLK;
    reg        RST;
    wire [6:0] CRC;

    // Testbench local variables
    reg [6:0]  expected_crc;
    integer    test_num;
    integer    cycle;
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
    task automatic apply_reset();
        begin
            RST = 1'b1;
            Enable = 1'b0;
            BITVAL = 1'b0;
            @(posedge CLK);
            // After reset, CRC should be 0
            expected_crc = 7'h00;
            if (CRC !== expected_crc) begin
                $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] After reset, CRC=0x%0h, expected 0x%0h", CRC, expected_crc);
            end
            RST = 1'b0;
            @(posedge CLK);
        end
    endtask

    // Task to apply one enabled cycle with given BITVAL and check result
    task automatic apply_enabled_cycle(input bit bitval_in);
        begin
            // Compute expected inv and next CRC before clock edge
            inv_expected = bitval_in ^ expected_crc[6];
            // CRC[3] = CRC[2] ^ inv
            // CRC[0] = inv
            // All other bits shift right: CRC[6] <= CRC[5], CRC[5] <= CRC[4], CRC[4] <= CRC[3], CRC[2] <= CRC[1], CRC[1] <= CRC[0]
            expected_crc = {expected_crc[5], expected_crc[4], expected_crc[3], (expected_crc[2] ^ inv_expected), expected_crc[1], expected_crc[0], inv_expected};

            // Drive inputs away from clock edge
            BITVAL = bitval_in;
            Enable = 1'b1;
            @(posedge CLK);

            // Check CRC output after clock edge
            if (CRC !== expected_crc) begin
                $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] After enabled cycle with BITVAL=%0b, CRC=0x%0h, expected 0x%0h", bitval_in, CRC, expected_crc);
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
                $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] After disabled cycle, CRC changed to 0x%0h, expected unchanged 0x%0h", CRC, expected_crc);
            end
        end
    endtask

    // Task to set specific CRC state by applying a sequence of enabled cycles
    // This allows us to reach any desired internal state for corner case testing
    task automatic set_crc_state(input [6:0] target_crc);
        integer i;
        reg [6:0] current_state;
        reg       next_bit;
        begin
            // We need to find a sequence of BITVAL inputs that leads to target_crc
            // Since CRC is a shift register with feedback, we can work backwards
            // But simpler: just apply reset and then feed bits until we match
            // For our test purposes, we'll use a known approach:
            // We can set the CRC by applying specific BITVAL sequences
            // However, to keep it simple and deterministic, we'll use a brute-force
            // method: apply reset, then feed a sequence of bits that we compute
            // to achieve the desired state.
            
            // First reset
            apply_reset();
            
            // If target is 0, we're done
            if (target_crc == 7'h00) return;
            
            // Otherwise, we need to find a sequence. Since the CRC polynomial
            // is not fully specified (only CRC[3] and CRC[0] feedback are described),
            // we'll use a different approach: we'll apply cycles and track expected_crc
            // until we reach the target. But we need to know what BITVAL to apply.
            // 
            // Actually, we can work backwards: given current CRC and desired next CRC,
            // we can solve for BITVAL.
            // From the update equations:
            // next_CRC[6] = CRC[5]
            // next_CRC[5] = CRC[4]
            // next_CRC[4] = CRC[3]
            // next_CRC[3] = CRC[2] ^ inv
            // next_CRC[2] = CRC[1]
            // next_CRC[1] = CRC[0]
            // next_CRC[0] = inv
            // where inv = BITVAL ^ CRC[6]
            //
            // So inv = next_CRC[0]
            // BITVAL = inv ^ CRC[6] = next_CRC[0] ^ CRC[6]
            //
            // We can iterate backwards from target to 0, but that's complex.
            // Instead, we'll just apply a known sequence to reach specific states
            // that we need for testing.
            
            // For the test scenarios, we need specific CRC states.
            // We'll implement a simple state search or use direct manipulation
            // by applying cycles with computed BITVAL.
            
            // Let's use a forward approach: we'll try different BITVAL sequences
            // For now, we'll use a simple method: apply cycles with BITVAL=0
            // until we reach a state where we can then apply specific bits.
            // This is not ideal, so let's implement a proper state setter.
            
            // Better approach: we can set any state by applying 7 cycles
            // with appropriate BITVAL values, working from MSB to LSB.
            // But the feedback makes this nonlinear.
            
            // For the specific test scenarios, we'll set states manually
            // using the apply_enabled_cycle task with known sequences.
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
        cycle = 0;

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
        // CRC = 0x00
        // To get CRC[6]=1, we need to shift a 1 into the MSB position.
        // After 6 shifts, the bit we apply will be at CRC[6].
        // Let's apply 6 cycles with BITVAL=0 to shift in zeros, then
        // apply BITVAL=1 to get a 1 at CRC[0], then shift 5 more times.
        // Actually, simpler: apply BITVAL=1, then 5 more cycles with BITVAL=0
        // to shift that 1 to position CRC[6].
        
        // Cycle 1: BITVAL=1, CRC=0x00 => inv=1, new CRC=0x09 (0001001)
        apply_enabled_cycle(1'b1);
        // Cycle 2: BITVAL=0, CRC=0x09 => inv=0, new CRC=0x04 (0000100)
        apply_enabled_cycle(1'b0);
        // Cycle 3: BITVAL=0, CRC=0x04 => inv=0, new CRC=0x02 (0000010)
        apply_enabled_cycle(1'b0);
        // Cycle 4: BITVAL=0, CRC=0x02 => inv=0, new CRC=0x01 (0000001)
        apply_enabled_cycle(1'b0);
        // Cycle 5: BITVAL=0, CRC=0x01 => inv=0, new CRC=0x00 (0000000) -- wait, CRC[6]=0, CRC[0]=1, so inv=0^0=0, CRC[3]=0^0=0, CRC[0]=0, new CRC = {0,0,0,0,0,1,0} = 0x02? Let me recalculate.
        // Actually, let me trace carefully:
        // After cycle 1: CRC = 0x09 = 7'b000_1001
        // After cycle 2: BITVAL=0, CRC[6]=0 => inv=0
        //   CRC[3] = CRC[2]^0 = 0^0 = 0
        //   CRC[0] = 0
        //   New CRC = {CRC[5],CRC[4],CRC[3],CRC[2]^0,CRC[1],CRC[0],0}
        //   = {0,0,0,0,1,0,0} = 7'b000_0100 = 0x04
        // After cycle 3: BITVAL=0, CRC=0x04, CRC[6]=0 => inv=0
        //   CRC[3] = CRC[2]^0 = 1^0 = 1
        //   CRC[0] = 0
        //   New CRC = {0,0,0,1,0,0,0} = 7'b000_1000 = 0x08
        // After cycle 4: BITVAL=0, CRC=0x08, CRC[6]=0 => inv=0
        //   CRC[3] = CRC[2]^0 = 0^0 = 0
        //   CRC[0] = 0
        //   New CRC = {0,0,0,0,0,0,0} = 0x00
        // Hmm, that didn't work as expected. Let me try a different sequence.
        
        // Let's reset and try a different approach.
        apply_reset();
        // We want CRC[6]=1. Let's apply BITVAL=1 repeatedly.
        // Cycle 1: BITVAL=1, CRC=0x00 => inv=1, new CRC = {0,0,0,0^1,0,0,1} = {0,0,0,1,0,0,1} = 0x09
        apply_enabled_cycle(1'b1);
        // Cycle 2: BITVAL=1, CRC=0x09 => inv=1^0=1, new CRC = {0,0,0,0^1,1,0,1} = {0,0,0,1,1,0,1} = 0x0D
        apply_enabled_cycle(1'b1);
        // Cycle 3: BITVAL=1, CRC=0x0D => inv=1^0=1, new CRC = {0,0,0,0^1,1,0,1}? Wait, CRC=0x0D = 7'b000_1101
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
            $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] After reset during operation, CRC=0x%0h, expected 0x%0h", CRC, expected_crc);
        end
        RST = 1'b0;
        @(posedge CLK);
        
        $display("PASS: reset_during_operation");

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_XOR_FEEDBACK_UPDATE]");
        $finish;
    end

endmodule
