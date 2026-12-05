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
    
    // Task to apply one clock cycle with given inputs
    task apply_input;
        input bitval_in;
        input enable_in;
        input rst_in;
        begin
            @(negedge CLK);
            BITVAL = bitval_in;
            Enable = enable_in;
            RST = rst_in;
            @(posedge CLK);
            #1; // Sample after clock edge
        end
    endtask
    
    // Task to check feedback behavior
    // Sets up specific CRC[6] state and BITVAL, then checks inv effect
    task check_feedback;
        input [6:0] initial_crc;
        input bitval_in;
        input [6:0] expected_crc;
        input string scenario_name;
        begin
            // Reset and load initial CRC state
            apply_input(0, 0, 1); // Reset
            apply_input(0, 1, 0); // Enable with bit 0 to shift in initial state
            
            // Load initial CRC value by shifting bits
            // We'll load the initial CRC MSB first
            // For simplicity, we'll use multiple cycles to set CRC
            // Actually, we need to set CRC[6] specifically
            // We'll use a sequence of inputs to set the desired CRC state
            // Since we can't directly set CRC, we'll compute the sequence
            // For this test, we'll use reset then apply specific bit patterns
            // to reach the desired initial CRC
            // This is complex; instead we'll use the fact that after reset,
            // CRC=0, and we can shift in bits to set CRC[6]
            
            // Reset to known state
            apply_input(0, 0, 1);
            
            // Now we need to set CRC to initial_crc
            // We'll shift in bits to achieve this
            // The CRC update is: CRC_next = {inv, CRC[6:1]} ^ (inv ? 7'b0001000 : 0)
            // where inv = BITVAL ^ CRC[6]
            // We'll compute the sequence to reach initial_crc
            // For simplicity, we'll use a loop to set CRC[6] specifically
            // Since we only need CRC[6] for feedback, we can set it directly
            // by shifting in appropriate bits
            
            // Strategy: reset, then apply bits to set CRC[6]
            // After reset, CRC=0. To set CRC[6]=1, we need to shift in a 1
            // when CRC[6] is 0, so inv = BITVAL ^ 0 = BITVAL
            // CRC_next = {BITVAL, 0,0,0,0,0,0} ^ (BITVAL ? 7'b0001000 : 0)
            // If BITVAL=1: CRC_next = 7'b1000000 ^ 7'b0001000 = 7'b1001000
            // If BITVAL=0: CRC_next = 0
            // So to get CRC[6]=1, we need BITVAL=1, then CRC becomes 7'b1001000
            // Then to get CRC[6]=0, we need BITVAL=0, then CRC becomes 0
            // This is getting complex. Instead, we'll use a simpler approach:
            // We'll directly test the combinational feedback by observing
            // the effect on CRC after one clock with known CRC state.
            
            // Since we can't directly set CRC, we'll use the fact that
            // after reset, CRC=0, and we can compute the sequence to reach
            // any desired state. But for this test, we'll focus on the
            // four scenarios by setting up CRC[6] appropriately.
            
            // Scenario setup: We'll use a helper to set CRC to a known value
            // by applying a sequence of bits. For simplicity, we'll use
            // a loop that computes the required input sequence.
            
            // For this testbench, we'll use a simpler method:
            // We'll reset, then apply a single bit to set CRC[6]
            // and then apply the test bit.
            
            // Reset
            apply_input(0, 0, 1);
            
            // Set CRC[6] to desired value
            // If initial_crc[6] == 1, we need to shift in a 1
            // After reset, CRC=0, so CRC[6]=0
            // To set CRC[6]=1, apply BITVAL=1 with Enable=1
            // After that, CRC becomes 7'b1001000 (as computed above)
            // But this also sets other bits. We'll just use this state.
            if (initial_crc[6] == 1) begin
                apply_input(1, 1, 0);
            end else begin
                // CRC[6] is already 0 after reset
                // No need to change
            end
            
            // Now apply the test bit with Enable=1
            // Capture CRC before
            // We'll compute expected based on current CRC and BITVAL
            // But we need to know current CRC exactly
            // Let's just apply the bit and check the result
            // We'll compute expected using the DUT's own logic
            // But we need independent expected calculation
            
            // For feedback test, we'll check that the CRC update matches
            // the expected shift-and-XOR behavior
            // We'll compute expected CRC based on current CRC and BITVAL
            // using the spec: CRC_next = {inv, CRC[6:1]} ^ (inv ? 7'b0001000 : 0)
            // where inv = BITVAL ^ CRC[6]
            
            // Capture current CRC before applying test bit
            // We'll sample at negedge before applying
            @(negedge CLK);
            BITVAL = bitval_in;
            Enable = 1;
            RST = 0;
            // Capture CRC before clock edge
            // We need to sample CRC at this point
            // But CRC is output of DUT, it's stable here
            // We'll store it
            // Actually, we need to sample before the clock edge
            // We'll do it at negedge
            // But we already set inputs at negedge, so CRC is still old
            // We'll sample CRC now
            // However, we need to be careful about races
            // We'll sample at #1 after negedge
            #1;
            // Now CRC is stable (old value)
            // We'll compute expected
            // But we need to know CRC value. We'll use the DUT's current CRC
            // But that's not independent. We'll track expected separately.
            
            // For simplicity, we'll use a different approach:
            // We'll reset, then apply a known sequence to set CRC to a known value
            // Then apply the test bit and check the result.
            
            // Let's use a more controlled method:
            // We'll reset, then apply bits to set CRC to exactly initial_crc
            // This requires computing the input sequence.
            // We'll write a function to compute the sequence.
            
            // Actually, for this test, we can use the fact that
            // after reset, CRC=0. We'll apply a sequence of bits
            // to reach the desired initial_crc. We'll compute the sequence
            // using the CRC algorithm itself.
            
            // Let's implement a function to compute the required input sequence
            // to reach a given CRC state from reset.
            
            // But this is getting too complex. Let's simplify:
            // We'll test the feedback by directly checking the inv signal
            // effect on the CRC update. We'll use the DUT's internal
            // behavior by observing the CRC output after one clock.
            
            // We'll set up the CRC state by applying a known sequence.
            // For the four scenarios, we need CRC[6] = 0 or 1, and BITVAL = 0 or 1.
            // We'll use the following approach:
            // 1. Reset
            // 2. If we need CRC[6]=1, apply BITVAL=1 once (with Enable=1)
            //    This sets CRC to 7'b1001000 (as computed)
            //    If we need CRC[6]=0, keep reset state (CRC=0)
            // 3. Then apply the test BITVAL with Enable=1
            // 4. Check the resulting CRC against expected
            
            // Let's implement this.
            
            // Reset
            apply_input(0, 0, 1);
            
            // Set CRC[6] as needed
            if (initial_crc[6] == 1) begin
                apply_input(1, 1, 0);
                // After this, CRC = 7'b1001000
            end else begin
                // CRC = 0
            end
            
            // Now apply the test bit
            // Capture current CRC before applying
            // We'll sample at negedge
            @(negedge CLK);
            // Now CRC is stable (old value)
            // We'll compute expected based on current CRC and bitval_in
            // But we need to know current CRC. We'll use the known state:
            // If initial_crc[6]==1, CRC = 7'b1001000
            // If initial_crc[6]==0, CRC = 0
            // But this is only true if we haven't applied any other bits.
            // We'll use this.
            
            // Compute expected
            reg [6:0] current_crc;
            reg [6:0] expected_crc_calc;
            reg inv_calc;
            
            if (initial_crc[6] == 1) begin
                current_crc = 7'b1001000;
            end else begin
                current_crc = 7'b0000000;
            end
            
            inv_calc = bitval_in ^ current_crc[6];
            expected_crc_calc = {inv_calc, current_crc[6:1]} ^ (inv_calc ? 7'b0001000 : 7'b0000000);
            
            // Apply the test bit
            BITVAL = bitval_in;
            Enable = 1;
            RST = 0;
            @(posedge CLK);
            #1;
            
            // Check
            if (CRC !== expected_crc_calc) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] %s: expected CRC=%07b, got %07b", scenario_name, expected_crc_calc, CRC);
            end
            
            // Also check that inv was correctly computed by verifying the shift behavior
            // The expected_crc_calc already incorporates inv, so this is sufficient.
            
            test_count = test_count + 1;
        end
    endtask
    
    initial begin
        // Initialize
        test_count = 0;
        BITVAL = 0;
        Enable = 0;
        RST = 1;
        #10;
        
        // Test scenario: feedback_when_msb_zero_bitval_zero
        // CRC[6]=0, BITVAL=0 => inv=0
        check_feedback(7'b0000000, 0, 7'b0000000, "feedback_when_msb_zero_bitval_zero");
        
        // Test scenario: feedback_when_msb_zero_bitval_one
        // CRC[6]=0, BITVAL=1 => inv=1
        // After reset, CRC=0, apply BITVAL=1 => CRC becomes 7'b1001000
        // Then apply BITVAL=1 again? No, we need to test with CRC[6]=0 and BITVAL=1
        // But after applying BITVAL=1 once, CRC[6] becomes 1.
        // So we need to reset and set CRC[6]=0, then apply BITVAL=1
        // But after reset, CRC=0, so CRC[6]=0. We can directly apply BITVAL=1.
        // So scenario: reset, then apply BITVAL=1 with Enable=1
        // Expected: inv = 1^0 = 1, CRC_next = {1, 0,0,0,0,0,0} ^ 7'b0001000 = 7'b1001000
        // We'll test this.
        // But our check_feedback task resets and then optionally sets CRC[6]=1.
        // For this scenario, we need CRC[6]=0, so we don't set it.
        // Then apply BITVAL=1.
        // Let's call check_feedback with initial_crc[6]=0 and bitval_in=1
        // But our task computes current_crc as 0, which is correct.
        check_feedback(7'b0000000, 1, 7'b1001000, "feedback_when_msb_zero_bitval_one");
        
        // Test scenario: feedback_when_msb_one_bitval_zero
        // CRC[6]=1, BITVAL=0 => inv=1
        // We need to set CRC[6]=1 first. After reset, apply BITVAL=1 once.
        // Then CRC becomes 7'b1001000. Then apply BITVAL=0.
        // Expected: inv = 0^1 = 1, CRC_next = {1, 1,0,0,1,0,0} ^ 7'b0001000 = 7'b1100000
        // Let's compute: current_crc = 7'b1001000, inv=1, CRC_next = {1, 1,0,0,1,0,0} = 7'b1100100
        // XOR with 7'b0001000 = 7'b1101100? Wait, let's compute properly.
        // current_crc = 7'b1001000
        // CRC[6:1] = 7'b100100 (bits 6 down to 1)
        // {inv, CRC[6:1]} = {1, 1,0,0,1,0,0} = 7'b1100100
        // XOR with 7'b0001000 = 7'b1101100
        // So expected = 7'b1101100
        // But our task computes expected_crc_calc using the formula, so it should be correct.
        // We'll call check_feedback with initial_crc[6]=1 and bitval_in=0
        check_feedback(7'b1000000, 0, 7'b1101100, "feedback_when_msb_one_bitval_zero");
        
        // Test scenario: feedback_when_msb_one_bitval_one
        // CRC[6]=1, BITVAL=1 => inv=0
        // Set CRC[6]=1 first (apply BITVAL=1 once), then apply BITVAL=1 again
        // current_crc = 7'b1001000, inv = 1^1 = 0
        // CRC_next = {0, 1,0,0,1,0,0} = 7'b0100100
        // XOR with 0 = 7'b0100100
        // Expected = 7'b0100100
        check_feedback(7'b1000000, 1, 7'b0100100, "feedback_when_msb_one_bitval_one");
        
        // All tests passed
        $display("PASS: [REQ_FEEDBACK_COMPUTATION]");
        $finish;
    end
    
endmodule
