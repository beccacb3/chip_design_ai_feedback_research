`timescale 1ns/1ps

module tb_REQ_XOR_FEEDBACK_UPDATE;
    // DUT signals
    reg BITVAL;
    reg Enable;
    reg CLK;
    reg RST;
    wire [6:0] CRC;
    
    // Expected CRC value
    reg [6:0] expected_CRC;
    
    // Clock generation
    initial begin
        CLK = 0;
        forever #5 CLK = ~CLK;
    end
    
    // DUT instantiation
    CRC_7 dut (
        .BITVAL(BITVAL),
        .Enable(Enable),
        .CLK(CLK),
        .RST(RST),
        .CRC(CRC)
    );
    
    // Task to apply one clock cycle with given inputs
    task apply_cycle(input bit bitval, input bit enable, input bit rst);
        begin
            @(negedge CLK);
            BITVAL = bitval;
            Enable = enable;
            RST = rst;
            @(posedge CLK);
            #1; // Sample after settling
        end
    endtask
    
    // Task to check CRC value
    task check_crc(input [6:0] expected, input string scenario);
        begin
            if (CRC !== expected) begin
                $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] %s: Expected CRC = %07b, Actual CRC = %07b", 
                       scenario, expected, CRC);
            end
        end
    endtask
    
    // Task to compute expected CRC update
    task compute_expected(input bit bitval, input bit enable, input bit rst);
        reg inv;
        reg [6:0] next_crc;
        begin
            if (rst) begin
                expected_CRC = 7'b0000000;
            end
            else if (enable) begin
                inv = bitval ^ expected_CRC[6];
                next_crc = expected_CRC >> 1;
                next_crc[3] = expected_CRC[2] ^ inv;
                next_crc[0] = inv;
                expected_CRC = next_crc;
            end
            // If not enabled, expected_CRC remains unchanged
        end
    endtask
    
    // Test sequence
    initial begin
        // Initialize signals
        BITVAL = 0;
        Enable = 0;
        RST = 1;
        expected_CRC = 7'b0000000;
        
        // Reset the DUT
        apply_cycle(0, 0, 1);
        check_crc(7'b0000000, "reset");
        
        // Test scenario: enabled_feedback_zero
        // inv = 0 when BITVAL=0 and CRC[6]=0
        // Start with CRC = 0000000
        apply_cycle(0, 0, 0); // Release reset
        check_crc(7'b0000000, "after reset release");
        
        // Enable with BITVAL=0, CRC[6]=0 -> inv=0
        // Expected: CRC[3] = CRC[2]^0 = 0, CRC[0] = 0
        // CRC becomes 0000000
        apply_cycle(0, 1, 0);
        compute_expected(0, 1, 0);
        check_crc(expected_CRC, "enabled_feedback_zero");
        
        // Test scenario: enabled_feedback_one
        // Need CRC[6]=0 and BITVAL=1 -> inv=1
        // Start from CRC=0000000
        // Expected: CRC[3] = CRC[2]^1 = 1, CRC[0] = 1
        // CRC becomes 0001001
        apply_cycle(1, 1, 0);
        compute_expected(1, 1, 0);
        check_crc(expected_CRC, "enabled_feedback_one");
        
        // Test scenario: enabled_feedback_one_from_msb
        // Need CRC[6]=1 and BITVAL=0 -> inv=1
        // Build up to CRC[6]=1 by applying specific bit patterns
        // Apply bits to shift the 1 to position 6
        // After first cycle: CRC = 0001001 (from previous test)
        // Apply BITVAL=1 to create another 1 at position 0
        apply_cycle(1, 1, 0);
        compute_expected(1, 1, 0);
        check_crc(expected_CRC, "building to MSB step 1");
        
        // Apply zeros to shift the ones toward MSB
        repeat(5) begin
            apply_cycle(0, 1, 0);
            compute_expected(0, 1, 0);
            check_crc(expected_CRC, "building to MSB");
        end
        
        // Now CRC[6] should be 1 (from the earlier 1 at position 0)
        // Apply BITVAL=0 with CRC[6]=1 -> inv=1
        apply_cycle(0, 1, 0);
        compute_expected(0, 1, 0);
        check_crc(expected_CRC, "enabled_feedback_one_from_msb");
        
        // Test scenario: enabled_feedback_zero_from_both_one
        // Need CRC[6]=1 and BITVAL=1 -> inv=0
        // Current state has CRC[6]=1 (from previous test)
        // Apply BITVAL=1 -> inv = 1^1 = 0
        apply_cycle(1, 1, 0);
        compute_expected(1, 1, 0);
        check_crc(expected_CRC, "enabled_feedback_zero_from_both_one");
        
        // Additional test: Enable=0 should maintain state
        apply_cycle(1, 0, 0);
        compute_expected(1, 0, 0);
        check_crc(expected_CRC, "disabled maintains state");
        
        // Test reset while enabled
        apply_cycle(1, 1, 1);
        compute_expected(1, 1, 1);
        check_crc(expected_CRC, "reset while enabled");
        
        // Final check after reset
        apply_cycle(0, 0, 0);
        check_crc(7'b0000000, "after final reset");
        
        $display("PASS: [REQ_XOR_FEEDBACK_UPDATE]");
        $finish;
    end
    
endmodule
