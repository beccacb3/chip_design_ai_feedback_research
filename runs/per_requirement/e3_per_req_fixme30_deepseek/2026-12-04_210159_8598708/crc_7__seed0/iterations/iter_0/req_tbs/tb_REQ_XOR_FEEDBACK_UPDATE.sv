module tb_REQ_XOR_FEEDBACK_UPDATE;
    // DUT signals
    logic BITVAL;
    logic Enable;
    logic CLK;
    logic RST;
    logic [6:0] CRC;
    
    // Clock period
    localparam TIME_PERIOD = 10;
    
    // DUT instantiation
    CRC_7 dut (
        .BITVAL(BITVAL),
        .Enable(Enable),
        .CLK(CLK),
        .RST(RST),
        .CRC(CRC)
    );
    
    // Task to apply one clock cycle
    task apply_cycle();
        #(TIME_PERIOD/2);
        CLK = 1;
        #(TIME_PERIOD/2);
        CLK = 0;
    endtask
    
    // Task to initialize DUT
    task init_dut();
        BITVAL = 0;
        Enable = 0;
        CLK = 0;
        RST = 1;
        #(TIME_PERIOD);
        RST = 0;
        #(TIME_PERIOD);
    endtask
    
    // Task to set CRC register to specific value via reset and cycles
    task set_crc(input [6:0] value);
        // Reset first
        RST = 1;
        #(TIME_PERIOD);
        RST = 0;
        #(TIME_PERIOD);
        
        // Load value by shifting in bits (MSB first)
        for (int i = 6; i >= 0; i--) begin
            BITVAL = value[i];
            Enable = 1;
            apply_cycle();
        end
        Enable = 0;
    endtask
    
    // Task to check CRC value
    task check_crc(input [6:0] expected, input string scenario);
        if (CRC !== expected) begin
            $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] %s: Expected CRC = %07b, got %07b", scenario, expected, CRC);
        end
    endtask
    
    // Test scenario: enabled_feedback_zero
    // inv = 0 when BITVAL=0 and CRC[6]=0
    task test_enabled_feedback_zero();
        string scenario = "enabled_feedback_zero";
        
        // Set CRC to 0x00 (CRC[6]=0)
        set_crc(7'b0000000);
        
        // Apply BITVAL=0, Enable=1
        BITVAL = 0;
        Enable = 1;
        apply_cycle();
        Enable = 0;
        
        // Expected: CRC[3] = CRC[2] XOR inv = 0 XOR 0 = 0
        //           CRC[0] = inv = 0
        //           Other bits shift right: CRC[6]=0, CRC[5]=0, CRC[4]=0, CRC[2]=0, CRC[1]=0
        //           Result: 0000000
        check_crc(7'b0000000, scenario);
    endtask
    
    // Test scenario: enabled_feedback_one
    // inv = 1 when BITVAL=1 and CRC[6]=0
    task test_enabled_feedback_one();
        string scenario = "enabled_feedback_one";
        
        // Set CRC to 0x00 (CRC[6]=0)
        set_crc(7'b0000000);
        
        // Apply BITVAL=1, Enable=1
        BITVAL = 1;
        Enable = 1;
        apply_cycle();
        Enable = 0;
        
        // Expected: inv = 1
        //           CRC[3] = CRC[2] XOR inv = 0 XOR 1 = 1
        //           CRC[0] = inv = 1
        //           Other bits shift right: CRC[6]=0, CRC[5]=0, CRC[4]=0, CRC[2]=0, CRC[1]=0
        //           Result: 0001001
        check_crc(7'b0001001, scenario);
    endtask
    
    // Test scenario: enabled_feedback_one_from_msb
    // inv = 1 when BITVAL=0 and CRC[6]=1
    task test_enabled_feedback_one_from_msb();
        string scenario = "enabled_feedback_one_from_msb";
        
        // Set CRC to 0x40 (CRC[6]=1)
        set_crc(7'b1000000);
        
        // Apply BITVAL=0, Enable=1
        BITVAL = 0;
        Enable = 1;
        apply_cycle();
        Enable = 0;
        
        // Expected: inv = 0 XOR 1 = 1
        //           CRC[3] = CRC[2] XOR inv = 0 XOR 1 = 1
        //           CRC[0] = inv = 1
        //           Other bits shift right: CRC[6]=0, CRC[5]=0, CRC[4]=0, CRC[2]=0, CRC[1]=0
        //           Result: 0001001
        check_crc(7'b0001001, scenario);
    endtask
    
    // Test scenario: enabled_feedback_zero_from_both_one
    // inv = 0 when BITVAL=1 and CRC[6]=1
    task test_enabled_feedback_zero_from_both_one();
        string scenario = "enabled_feedback_zero_from_both_one";
        
        // Set CRC to 0x40 (CRC[6]=1)
        set_crc(7'b1000000);
        
        // Apply BITVAL=1, Enable=1
        BITVAL = 1;
        Enable = 1;
        apply_cycle();
        Enable = 0;
        
        // Expected: inv = 1 XOR 1 = 0
        //           CRC[3] = CRC[2] XOR inv = 0 XOR 0 = 0
        //           CRC[0] = inv = 0
        //           Other bits shift right: CRC[6]=0, CRC[5]=0, CRC[4]=0, CRC[2]=0, CRC[1]=0
        //           Result: 0000000
        check_crc(7'b0000000, scenario);
    endtask
    
    // Main test flow
    initial begin
        init_dut();
        
        // Run all test scenarios
        test_enabled_feedback_zero();
        test_enabled_feedback_one();
        test_enabled_feedback_one_from_msb();
        test_enabled_feedback_zero_from_both_one();
        
        // All tests passed
        $display("PASS: [REQ_XOR_FEEDBACK_UPDATE]");
        $finish;
    end
    
endmodule
