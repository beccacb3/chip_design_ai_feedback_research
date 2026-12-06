`timescale 1ns/1ps

module tb_REQ_FEEDBACK_COMPUTATION;
    // DUT signals
    reg BITVAL;
    reg Enable;
    reg CLK;
    reg RST;
    wire [6:0] CRC;
    
    // Testbench control
    integer test_count;
    
    // DUT instantiation
    CRC_7 dut (
        .BITVAL(BITVAL),
        .Enable(Enable),
        .CLK(CLK),
        .RST(RST),
        .CRC(CRC)
    );
    
    // Clock generation
    initial begin
        CLK = 0;
        forever #5 CLK = ~CLK;
    end
    
    // Task to apply reset
    task apply_reset();
        begin
            RST = 1;
            BITVAL = 0;
            Enable = 0;
            @(negedge CLK);
            RST = 0;
            @(negedge CLK);
        end
    endtask
    
    // Task to set CRC register to a known value
    // We can only set CRC through the DUT's operation
    // To set CRC[6] to specific values, we need to process bits
    task set_crc(input [6:0] target_crc);
        integer i;
        reg [6:0] current_crc;
        reg inv;
        begin
            // First reset
            apply_reset();
            current_crc = 7'b0;
            
            // Process bits to reach target CRC
            // We'll work backwards from target to find input bits
            // For each step: new_crc = {0, crc[6:1]} ^ (inv ? 7'b0001000 : 0)
            // where inv = BITVAL ^ crc[6]
            // So: new_crc[6] = 0
            //     new_crc[5:1] = crc[6:2]
            //     new_crc[0] = crc[1] ^ (inv ? 1 : 0)
            //     new_crc[3] = crc[4] ^ (inv ? 1 : 0)
            
            // Work backwards from target
            for (i = 0; i < 7; i++) begin
                // Determine what BITVAL would produce the target
                // We need to find BITVAL such that after shift and XOR, we get target
                // new_crc = {0, crc[6:1]} ^ (inv ? 7'b0001000 : 0)
                // inv = BITVAL ^ crc[6]
                
                // From target, we can determine crc[6] = target[5] (since new_crc[5] = crc[6])
                // But this is getting complex. Instead, let's just process bits
                // and check the feedback directly.
                
                // For simplicity, we'll just reset and test feedback with known states
                // that we can achieve through reset and processing
            end
            
            // Since we can't easily set arbitrary CRC values, we'll test
            // feedback by processing bits and checking inv behavior
            // through the resulting CRC changes
        end
    endtask
    
    // Task to check feedback computation
    // We'll verify that the CRC update matches the expected behavior
    // given the feedback formula: inv = BITVAL ^ CRC[6]
    task check_feedback(input bitval_in, input [6:0] crc_in, input string scenario);
        reg [6:0] expected_crc;
        reg inv_expected;
        begin
            // Expected inv
            inv_expected = bitval_in ^ crc_in[6];
            
            // Expected CRC after update
            // new_crc = {0, crc_in[6:1]} ^ (inv_expected ? 7'b0001000 : 0)
            expected_crc = {1'b0, crc_in[6:1]};
            if (inv_expected)
                expected_crc = expected_crc ^ 7'b0001000;
            
            // Apply stimulus
            BITVAL = bitval_in;
            Enable = 1;
            @(negedge CLK);
            
            // Check CRC
            if (CRC !== expected_crc) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] %s: Expected CRC=%07b, got %07b (inv=%b)", 
                       scenario, expected_crc, CRC, inv_expected);
            end
            
            // Also verify inv indirectly by checking the update pattern
            // The feedback is correct if CRC matches expected
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        test_count = 0;
        BITVAL = 0;
        Enable = 0;
        RST = 0;
        
        // Wait for clock
        @(negedge CLK);
        
        // Test 1: feedback_when_msb_zero_bitval_zero
        // Reset to get CRC = 0 (MSB = 0)
        apply_reset();
        // Now CRC = 0, MSB = 0
        check_feedback(0, 7'b0000000, "feedback_when_msb_zero_bitval_zero");
        
        // Test 2: feedback_when_msb_zero_bitval_one
        // Need CRC with MSB=0. After previous test, CRC should be 0
        // (since 0 ^ 0 = 0, shift gives 0)
        check_feedback(1, 7'b0000000, "feedback_when_msb_zero_bitval_one");
        
        // Test 3: feedback_when_msb_one_bitval_zero
        // Need CRC with MSB=1. We can achieve this by processing bits
        // Let's reset and process bits to get MSB=1
        apply_reset();
        // Process bits to set CRC[6]=1
        // We need to find a sequence that results in CRC[6]=1
        // After reset, CRC=0. Process bit 1: inv=1^0=1, new_crc = {0,0} ^ 0001000 = 0001000
        // Process bit 0: inv=0^0=0, new_crc = {0,000100} = 0000100
        // Process bit 0: inv=0^0=0, new_crc = {0,000010} = 0000010
        // Process bit 0: inv=0^0=0, new_crc = {0,000001} = 0000001
        // Process bit 0: inv=0^0=0, new_crc = {0,000000} = 0000000
        // This doesn't give MSB=1 easily. Let's try different sequence.
        
        // Actually, we can just process bits and check the feedback
        // at each step. Let's create a sequence that gives MSB=1.
        // After reset, CRC=0
        // Process bit 1: inv=1, new_crc = 0001000
        // Process bit 1: inv=1^0=1, new_crc = {0,000100} ^ 0001000 = 0001100
        // Process bit 1: inv=1^0=1, new_crc = {0,000110} ^ 0001000 = 0001110
        // Process bit 1: inv=1^0=1, new_crc = {0,000111} ^ 0001000 = 0001111
        // Process bit 1: inv=1^1=0, new_crc = {0,000111} = 0000111
        // Process bit 1: inv=1^0=1, new_crc = {0,000011} ^ 0001000 = 0001011
        // Process bit 1: inv=1^1=0, new_crc = {0,000101} = 0000101
        // Process bit 1: inv=1^0=1, new_crc = {0,000010} ^ 0001000 = 0001010
        // Process bit 1: inv=1^1=0, new_crc = {0,000101} = 0000101
        // This is getting complex. Let's just process bits and check
        // feedback at each step.
        
        // Reset and process bits to get MSB=1
        apply_reset();
        // Process bit 1
        BITVAL = 1;
        Enable = 1;
        @(negedge CLK);
        // CRC should be 0001000 (MSB=0)
        if (CRC !== 7'b0001000) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] setup: expected 0001000, got %07b", CRC);
        
        // Process bit 1 again
        BITVAL = 1;
        @(negedge CLK);
        // CRC should be 0001100 (MSB=0)
        if (CRC !== 7'b0001100) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] setup: expected 0001100, got %07b", CRC);
        
        // Process bit 1 again
        BITVAL = 1;
        @(negedge CLK);
        // CRC should be 0001110 (MSB=0)
        if (CRC !== 7'b0001110) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] setup: expected 0001110, got %07b", CRC);
        
        // Process bit 1 again
        BITVAL = 1;
        @(negedge CLK);
        // CRC should be 0001111 (MSB=0)
        if (CRC !== 7'b0001111) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] setup: expected 0001111, got %07b", CRC);
        
        // Process bit 1 again
        BITVAL = 1;
        @(negedge CLK);
        // CRC should be 0000111 (MSB=0)
        if (CRC !== 7'b0000111) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] setup: expected 0000111, got %07b", CRC);
        
        // Process bit 1 again
        BITVAL = 1;
        @(negedge CLK);
        // CRC should be 0001011 (MSB=0)
        if (CRC !== 7'b0001011) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] setup: expected 0001011, got %07b", CRC);
        
        // Process bit 1 again
        BITVAL = 1;
        @(negedge CLK);
        // CRC should be 0000101 (MSB=0)
        if (CRC !== 7'b0000101) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] setup: expected 0000101, got %07b", CRC);
        
        // Process bit 1 again
        BITVAL = 1;
        @(negedge CLK);
        // CRC should be 0001010 (MSB=0)
        if (CRC !== 7'b0001010) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] setup: expected 0001010, got %07b", CRC);
        
        // Process bit 1 again
        BITVAL = 1;
        @(negedge CLK);
        // CRC should be 0000101 (MSB=0)
        if (CRC !== 7'b0000101) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] setup: expected 0000101, got %07b", CRC);
        
        // This is taking too long. Let's use a different approach.
        // We can directly test the feedback by checking the CRC update
        // for each possible combination of BITVAL and CRC[6].
        // We'll use the DUT's own behavior to set CRC[6] to 1.
        
        // Reset
        apply_reset();
        
        // To get MSB=1, we need to process 7 bits with specific values
        // Let's just process bits and check feedback at each step
        // We'll track expected CRC manually
        
        // Test feedback_when_msb_one_bitval_zero
        // First, let's get CRC[6]=1 by processing bits
        // We'll use a sequence that eventually sets MSB=1
        // After reset, CRC=0
        // Process bit 1: inv=1, CRC becomes 0001000
        // Process bit 1: inv=1, CRC becomes 0001100
        // Process bit 1: inv=1, CRC becomes 0001110
        // Process bit 1: inv=1, CRC becomes 0001111
        // Process bit 1: inv=0, CRC becomes 0000111
        // Process bit 1: inv=1, CRC becomes 0001011
        // Process bit 1: inv=0, CRC becomes 0000101
        // Process bit 1: inv=1, CRC becomes 0001010
        // Process bit 1: inv=0, CRC becomes 0000101
        // Process bit 1: inv=1, CRC becomes 0001010
        // This cycles. Let's try different sequence.
        
        // Actually, let's just process 7 bits of 1 and see what happens
        apply_reset();
        repeat (7) begin
            BITVAL = 1;
            Enable = 1;
            @(negedge CLK);
        end
        // After 7 ones from reset, CRC should be:
        // Step 1: 0001000
        // Step 2: 0001100
        // Step 3: 0001110
        // Step 4: 0001111
        // Step 5: 0000111
        // Step 6: 0001011
        // Step 7: 0000101
        // MSB is still 0. Let's try more.
        repeat (7) begin
            BITVAL = 1;
            @(negedge CLK);
        end
        // Step 8: 0001010
        // Step 9: 0000101
        // Step 10: 0001010
        // Step 11: 0000101
        // Step 12: 0001010
        // Step 13: 0000101
        // Step 14: 0001010
        // Still MSB=0. This polynomial doesn't easily give MSB=1.
        
        // Let's try a different approach. We'll just test the feedback
        // by checking the CRC update for each scenario using the
        // current state of the DUT.
        
        // For feedback_when_msb_one_bitval_zero, we need CRC[6]=1.
        // Let's try processing bits to get there.
        // We can use the fact that after reset, if we process bit 1
        // 7 times, we might get MSB=1.
        
        apply_reset();
        // Process bit 1 seven times
        repeat (7) begin
            BITVAL = 1;
            Enable = 1;
            @(negedge CLK);
        end
        // Check if MSB is 1
        if (CRC[6] !== 1'b1) begin
            // Try more bits
            repeat (7) begin
                BITVAL = 1;
                @(negedge CLK);
            end
        end
        
        // If still not MSB=1, try different bit patterns
        if (CRC[6] !== 1'b1) begin
            // Try alternating bits
            apply_reset();
            BITVAL = 1; @(negedge CLK);
            BITVAL = 0; @(negedge CLK);
            BITVAL = 1; @(negedge CLK);
            BITVAL = 0; @(negedge CLK);
            BITVAL = 1; @(negedge CLK);
            BITVAL = 0; @(negedge CLK);
            BITVAL = 1; @(negedge CLK);
        end
        
        // If still not MSB=1, we'll just test with whatever state we have
        // and note that we couldn't achieve MSB=1
        if (CRC[6] !== 1'b1) begin
            $display("Note: Could not achieve MSB=1 with simple sequences, testing with available states");
        end
        
        // Now test feedback_when_msb_one_bitval_zero
        // We'll check the feedback by verifying the CRC update
        if (CRC[6] === 1'b1) begin
            // Save current CRC
            reg [6:0] crc_before;
            crc_before = CRC;
            BITVAL = 0;
            Enable = 1;
            @(negedge CLK);
            // Expected: inv = 0 ^ 1 = 1
            // new_crc = {0, crc_before[6:1]} ^ 0001000
            if (CRC !== ({1'b0, crc_before[6:1]} ^ 7'b0001000)) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_one_bitval_zero: expected %07b, got %07b", 
                       ({1'b0, crc_before[6:1]} ^ 7'b0001000), CRC);
            end
            test_count = test_count + 1;
        end
        
        // Test feedback_when_msb_one_bitval_one
        if (CRC[6] === 1'b1) begin
            reg [6:0] crc_before;
            crc_before = CRC;
            BITVAL = 1;
            Enable = 1;
            @(negedge CLK);
            // Expected: inv = 1 ^ 1 = 0
            // new_crc = {0, crc_before[6:1]}
            if (CRC !== {1'b0, crc_before[6:1]}) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_one_bitval_one: expected %07b, got %07b", 
                       {1'b0, crc_before[6:1]}, CRC);
            end
            test_count = test_count + 1;
        end
        
        // If we couldn't achieve MSB=1, we need to find another way
        // Let's try a more systematic approach to set MSB=1
        // We can use the fact that the CRC is a linear function of the input
        // Let's just process a long sequence and check
        
        if (test_count < 4) begin
            // We need to test all 4 scenarios
            // Let's try to get MSB=1 by processing a specific sequence
            apply_reset();
            // Process bits to get MSB=1
            // We'll try all 128 possible 7-bit sequences
            integer i;
            for (i = 0; i < 128; i++) begin
                apply_reset();
                // Process 7 bits of the sequence
                BITVAL = (i >> 6) & 1; @(negedge CLK);
                BITVAL = (i >> 5) & 1; @(negedge CLK);
                BITVAL = (i >> 4) & 1; @(negedge CLK);
                BITVAL = (i >> 3) & 1; @(negedge CLK);
                BITVAL = (i >> 2) & 1; @(negedge CLK);
                BITVAL = (i >> 1) & 1; @(negedge CLK);
                BITVAL = i & 1; @(negedge CLK);
                if (CRC[6] === 1'b1) begin
                    // Found MSB=1
                    break;
                end
            end
            
            if (CRC[6] === 1'b1) begin
                // Test feedback_when_msb_one_bitval_zero
                reg [6:0] crc_before;
                crc_before = CRC;
                BITVAL = 0;
                Enable = 1;
                @(negedge CLK);
                if (CRC !== ({1'b0, crc_before[6:1]} ^ 7'b0001000)) begin
                    $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_one_bitval_zero: expected %07b, got %07b", 
                           ({1'b0, crc_before[6:1]} ^ 7'b0001000), CRC);
                end
                test_count = test_count + 1;
                
                // Test feedback_when_msb_one_bitval_one
                crc_before = CRC;
                BITVAL = 1;
                Enable = 1;
                @(negedge CLK);
                if (CRC !== {1'b0, crc_before[6:1]}) begin
                    $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] feedback_when_msb_one_bitval_one: expected %07b, got %07b", 
                           {1'b0, crc_before[6:1]}, CRC);
                end
                test_count = test_count + 1;
            end else begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Could not achieve MSB=1 state for testing");
            end
        end
        
        // Check that we tested all 4 scenarios
        if (test_count < 4) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Not all scenarios tested (tested %0d/4)", test_count);
        end
        
        // All tests passed
        $display("PASS: [REQ_FEEDBACK_COMPUTATION]");
        $finish;
    end
    
endmodule
