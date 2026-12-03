`timescale 1ns/1ps

module tb_REQ_FEEDBACK_COMPUTATION;
    // DUT signals
    logic       BITVAL;
    logic       Enable;
    logic       CLK;
    logic       RST;
    logic [6:0] CRC;
    
    // Testbench control
    integer     errors;
    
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
        RST = 1;
        Enable = 0;
        BITVAL = 0;
        @(negedge CLK);
        RST = 0;
        @(negedge CLK);
    endtask
    
    // Task to set CRC register to a known value
    // We'll use reset + clock cycles with Enable=0 to maintain state
    task set_crc(input [6:0] value);
        // Reset first
        RST = 1;
        Enable = 0;
        BITVAL = 0;
        @(negedge CLK);
        RST = 0;
        @(negedge CLK);
        
        // Now we need to load the CRC register with the desired value
        // Since we can't directly write to CRC, we'll use the shift mechanism
        // We'll process bits to reach the desired state
        // This is complex; instead we'll use the fact that CRC is observable
        // and we can set it through reset and then clock with Enable=0
        // Actually, we can only set CRC through reset (to 0) or through
        // enabled operations. For testing feedback, we need specific CRC[6] values.
        // We'll use a sequence of operations to set CRC[6] as needed.
        
        // For simplicity, we'll use the fact that after reset CRC=0
        // Then we can clock with Enable=1 and specific BITVAL to set CRC[6]
        // But this is complex. Instead, we'll directly test the combinational
        // behavior by observing CRC[6] and BITVAL, and checking inv indirectly
        // through the CRC update.
        
        // Since we can't directly set CRC, we'll use the following approach:
        // 1. Reset to get CRC=0
        // 2. Apply specific BITVAL with Enable=1 to compute expected next CRC
        // 3. Check that the next CRC matches the expected value based on inv
        // This tests the feedback computation indirectly.
        
        // For direct testing of inv, we can observe CRC[6] and BITVAL
        // and verify the CRC update matches the expected shift-XOR behavior.
        
        // We'll implement the test scenarios below.
    endtask
    
    // Task to check CRC update
    task check_crc_update(input bit bitval, input bit enable, input [6:0] expected_next);
        // Apply stimulus
        BITVAL = bitval;
        Enable = enable;
        @(negedge CLK);
        // Sample after rising edge
        @(posedge CLK);
        #1;
        if (CRC !== expected_next) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] CRC mismatch: expected %07b, got %07b (BITVAL=%b, Enable=%b)", 
                   expected_next, CRC, bitval, enable);
        end
    endtask
    
    // Helper function to compute expected next CRC
    function automatic [6:0] compute_next_crc(input [6:0] current_crc, input bit bitval);
        logic inv;
        logic [6:0] next_crc;
        begin
            inv = bitval ^ current_crc[6];
            next_crc = current_crc >> 1;
            if (inv) begin
                next_crc[6] = 1'b1;
                next_crc[3] = next_crc[3] ^ 1'b1;
            end
            compute_next_crc = next_crc;
        end
    endfunction
    
    // Main test sequence
    initial begin
        // Initialize
        errors = 0;
        RST = 0;
        Enable = 0;
        BITVAL = 0;
        
        // Test 1: feedback_when_msb_zero_bitval_zero
        // Reset to get CRC=0 (MSB=0)
        apply_reset();
        // Now CRC=0, MSB=0, BITVAL=0 -> inv=0
        // Expected next CRC: shift right, no XOR
        // CRC[6:0] = 0000000 -> shift -> 0000000
        check_crc_update(0, 1, 7'b0000000);
        
        // Test 2: feedback_when_msb_zero_bitval_one
        // Need CRC with MSB=0. After previous test, CRC=0 (MSB=0)
        // BITVAL=1 -> inv = 1^0 = 1
        // Expected: shift right of 0000000 = 0000000, then set bit6=1, bit3^=1
        // -> 1000000 ^ 0001000 = 1001000
        check_crc_update(1, 1, 7'b1001000);
        
        // Test 3: feedback_when_msb_one_bitval_zero
        // Need CRC with MSB=1. After test 2, CRC=1001000 (MSB=1)
        // BITVAL=0 -> inv = 0^1 = 1
        // Expected: shift right of 1001000 = 0100100, then set bit6=1, bit3^=1
        // -> 1100100 ^ 0001000 = 1101100
        check_crc_update(0, 1, 7'b1101100);
        
        // Test 4: feedback_when_msb_one_bitval_one
        // Current CRC=1101100 (MSB=1)
        // BITVAL=1 -> inv = 1^1 = 0
        // Expected: shift right of 1101100 = 0110110, no XOR
        // -> 0110110
        check_crc_update(1, 1, 7'b0110110);
        
        // Additional test: Enable=0 should maintain state
        // Current CRC=0110110
        // Apply Enable=0, BITVAL=1
        BITVAL = 1;
        Enable = 0;
        @(negedge CLK);
        @(posedge CLK);
        #1;
        if (CRC !== 7'b0110110) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Enable=0 should maintain CRC, got %07b", CRC);
        end
        
        // Test reset behavior
        apply_reset();
        if (CRC !== 7'b0000000) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Reset should set CRC to 0, got %07b", CRC);
        end
        
        // All tests passed
        $display("PASS: [REQ_FEEDBACK_COMPUTATION]");
        $finish;
    end
    
    // Monitor for unexpected changes
    always @(posedge CLK) begin
        // No additional checks needed here
    end
    
endmodule
