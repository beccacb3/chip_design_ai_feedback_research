module tb_REQ_XOR_FEEDBACK_UPDATE;
    // DUT signals
    logic BITVAL;
    logic Enable;
    logic CLK;
    logic RST;
    logic [6:0] CRC;
    
    // Expected CRC value
    logic [6:0] expected_CRC;
    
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
    task check_crc(input logic [6:0] expected, input string scenario);
        begin
            if (CRC !== expected) begin
                $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] %s: Expected CRC=%07b, got %07b", scenario, expected, CRC);
            end
        end
    endtask
    
    // Task to drive CRC to a specific value through legal operations
    // This shifts bits in from the MSB side
    task drive_crc_to(input logic [6:0] target);
        int i;
        begin
            // Reset first
            @(negedge CLK);
            RST = 1;
            Enable = 0;
            BITVAL = 0;
            @(posedge CLK);
            #1;
            RST = 0;
            
            // Shift in bits from MSB to LSB
            // Each cycle: new_CRC[6] = inv, new_CRC[5:0] = old_CRC[6:1]
            // To set CRC to target, we need to feed bits such that
            // after 7 cycles, CRC = target
            for (i = 6; i >= 0; i--) begin
                // The bit we feed determines the MSB of next state
                // We need to work backwards: the last bit fed becomes CRC[0]
                // So feed bits from target[0] to target[6] in order
                apply_cycle(target[i], 1, 0);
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
        @(negedge CLK);
        RST = 1;
        @(posedge CLK);
        #1;
        check_crc(7'b0000000, "reset");
        
        // Release reset
        @(negedge CLK);
        RST = 0;
        Enable = 0;
        @(posedge CLK);
        #1;
        check_crc(7'b0000000, "after reset release");
        
        // Scenario: enabled_feedback_zero
        // CRC=0, BITVAL=0, Enable=1
        // inv = 0^0 = 0
        // New CRC: shift right, CRC[3]=CRC[2]^inv=0, CRC[0]=inv=0
        // Expected: 0000000
        apply_cycle(0, 1, 0);
        expected_CRC = 7'b0000000;
        check_crc(expected_CRC, "enabled_feedback_zero");
        
        // Scenario: enabled_feedback_one
        // Drive CRC to 0000001, then apply BITVAL=0
        // inv = 0^0 = 0
        // New CRC: shift right, CRC[3]=CRC[2]^inv=0, CRC[0]=inv=0
        // Expected: 0000000
        drive_crc_to(7'b0000001);
        check_crc(7'b0000001, "drive to 0000001");
        apply_cycle(0, 1, 0);
        expected_CRC = 7'b0000000;
        check_crc(expected_CRC, "enabled_feedback_one");
        
        // Scenario: enabled_feedback_one_from_msb
        // Drive CRC to 1000000, then apply BITVAL=0
        // inv = 0^1 = 1
        // New CRC: shift right, CRC[3]=CRC[2]^inv=0^1=1, CRC[0]=inv=1
        // Expected: 0001001
        drive_crc_to(7'b1000000);
        check_crc(7'b1000000, "drive to 1000000");
        apply_cycle(0, 1, 0);
        expected_CRC = 7'b0001001;
        check_crc(expected_CRC, "enabled_feedback_one_from_msb");
        
        // Scenario: enabled_feedback_zero_from_both_one
        // Drive CRC to 1000000, then apply BITVAL=1
        // inv = 1^1 = 0
        // New CRC: shift right, CRC[3]=CRC[2]^inv=0^0=0, CRC[0]=inv=0
        // Expected: 0000000
        drive_crc_to(7'b1000000);
        check_crc(7'b1000000, "drive to 1000000 again");
        apply_cycle(1, 1, 0);
        expected_CRC = 7'b0000000;
        check_crc(expected_CRC, "enabled_feedback_zero_from_both_one");
        
        // Additional check: Enable=0 maintains state
        // Drive CRC to 0001001, then disable
        drive_crc_to(7'b0001001);
        check_crc(7'b0001001, "drive to 0001001");
        
        // Now disable and check state maintained
        apply_cycle(1, 0, 0);
        check_crc(7'b0001001, "disabled maintains state");
        
        // Check reset overrides enable
        apply_cycle(1, 1, 1);
        expected_CRC = 7'b0000000;
        check_crc(expected_CRC, "reset overrides enable");
        
        $display("PASS: [REQ_XOR_FEEDBACK_UPDATE]");
        $finish;
    end
    
endmodule
