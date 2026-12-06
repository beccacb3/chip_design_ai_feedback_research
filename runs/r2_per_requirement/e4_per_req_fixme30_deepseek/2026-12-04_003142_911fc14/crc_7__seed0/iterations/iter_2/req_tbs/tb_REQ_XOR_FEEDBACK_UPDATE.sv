`timescale 1ns/1ps

module tb_REQ_XOR_FEEDBACK_UPDATE;
    reg BITVAL;
    reg Enable;
    reg CLK;
    reg RST;
    wire [6:0] CRC;
    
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
    
    // Task to compute expected CRC based on current state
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
        end
    endtask
    
    // Task to apply stimulus and check
    task apply_and_check(input bit bitval, input bit enable, input bit rst, 
                         input string scenario);
        begin
            // Compute expected BEFORE applying stimulus
            compute_expected(bitval, enable, rst);
            
            // Apply stimulus at negedge
            @(negedge CLK);
            BITVAL = bitval;
            Enable = enable;
            RST = rst;
            
            // Wait for posedge and sample after settling
            @(posedge CLK);
            #1;
            
            // Check result
            if (CRC !== expected_CRC) begin
                $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] %s: Expected CRC = %07b, Actual CRC = %07b", 
                       scenario, expected_CRC, CRC);
            end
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
        apply_and_check(0, 0, 1, "reset");
        
        // Test scenario: enabled_feedback_zero
        // inv = 0 when BITVAL=0 and CRC[6]=0
        apply_and_check(0, 0, 0, "after reset release");
        apply_and_check(0, 1, 0, "enabled_feedback_zero");
        
        // Test scenario: enabled_feedback_one
        // inv = 1 when BITVAL=1 and CRC[6]=0
        apply_and_check(1, 1, 0, "enabled_feedback_one");
        
        // Test scenario: enabled_feedback_one_from_msb
        // Build up to CRC[6]=1 by shifting the 1 to MSB
        // After enabled_feedback_one, CRC = 0001001
        // Apply bits to shift the 1 toward MSB
        apply_and_check(0, 1, 0, "building to MSB step 1");
        apply_and_check(0, 1, 0, "building to MSB step 2");
        apply_and_check(0, 1, 0, "building to MSB step 3");
        apply_and_check(0, 1, 0, "building to MSB step 4");
        apply_and_check(0, 1, 0, "building to MSB step 5");
        apply_and_check(0, 1, 0, "building to MSB step 6");
        
        // Now CRC[6] should be 1
        // Apply BITVAL=0 with CRC[6]=1 -> inv=1
        apply_and_check(0, 1, 0, "enabled_feedback_one_from_msb");
        
        // Test scenario: enabled_feedback_zero_from_both_one
        // Need CRC[6]=1 and BITVAL=1 -> inv=0
        apply_and_check(1, 1, 0, "enabled_feedback_zero_from_both_one");
        
        // Additional test: Enable=0 should maintain state
        apply_and_check(1, 0, 0, "disabled maintains state");
        
        // Test reset while enabled
        apply_and_check(1, 1, 1, "reset while enabled");
        
        // Final check after reset
        apply_and_check(0, 0, 0, "after final reset");
        
        $display("PASS: [REQ_XOR_FEEDBACK_UPDATE]");
        $finish;
    end
    
endmodule
