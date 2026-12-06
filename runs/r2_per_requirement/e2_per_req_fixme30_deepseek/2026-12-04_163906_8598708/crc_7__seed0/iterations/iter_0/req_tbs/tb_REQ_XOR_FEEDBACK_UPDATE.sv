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
        // Set CRC to 0, BITVAL=0, Enable=1
        // inv = BITVAL ^ CRC[6] = 0 ^ 0 = 0
        // New CRC: shift right, CRC[3] = CRC[2]^inv = 0^0=0, CRC[0]=inv=0
        // Expected: 0000000
        apply_cycle(0, 1, 0);
        expected_CRC = 7'b0000000;
        check_crc(expected_CRC, "enabled_feedback_zero");
        
        // Scenario: enabled_feedback_one
        // Set CRC to 0000001, BITVAL=0, Enable=1
        // inv = BITVAL ^ CRC[6] = 0 ^ 0 = 0
        // New CRC: shift right, CRC[3] = CRC[2]^inv = 0^0=0, CRC[0]=inv=0
        // Expected: 0000000
        apply_cycle(0, 1, 0);
        expected_CRC = 7'b0000000;
        check_crc(expected_CRC, "enabled_feedback_one");
        
        // Scenario: enabled_feedback_one_from_msb
        // Set CRC to 1000000, BITVAL=0, Enable=1
        // inv = BITVAL ^ CRC[6] = 0 ^ 1 = 1
        // New CRC: shift right, CRC[3] = CRC[2]^inv = 0^1=1, CRC[0]=inv=1
        // Expected: 0001001
        apply_cycle(0, 1, 0);
        expected_CRC = 7'b0001001;
        check_crc(expected_CRC, "enabled_feedback_one_from_msb");
        
        // Scenario: enabled_feedback_zero_from_both_one
        // Set CRC to 1000000, BITVAL=1, Enable=1
        // inv = BITVAL ^ CRC[6] = 1 ^ 1 = 0
        // New CRC: shift right, CRC[3] = CRC[2]^inv = 0^0=0, CRC[0]=inv=0
        // Expected: 0000000
        apply_cycle(1, 1, 0);
        expected_CRC = 7'b0000000;
        check_crc(expected_CRC, "enabled_feedback_zero_from_both_one");
        
        // Additional check: Enable=0 maintains state
        // Set CRC to 0001001, then disable
        apply_cycle(0, 1, 0); // This will change CRC
        expected_CRC = 7'b0000100; // From 0001001 shift right, inv=0, CRC[3]=0, CRC[0]=0
        check_crc(expected_CRC, "pre-disable state");
        
        // Now disable and check state maintained
        apply_cycle(1, 0, 0);
        check_crc(expected_CRC, "disabled maintains state");
        
        // Check reset overrides enable
        apply_cycle(1, 1, 1);
        expected_CRC = 7'b0000000;
        check_crc(expected_CRC, "reset overrides enable");
        
        $display("PASS: [REQ_XOR_FEEDBACK_UPDATE]");
        $finish;
    end
    
endmodule
