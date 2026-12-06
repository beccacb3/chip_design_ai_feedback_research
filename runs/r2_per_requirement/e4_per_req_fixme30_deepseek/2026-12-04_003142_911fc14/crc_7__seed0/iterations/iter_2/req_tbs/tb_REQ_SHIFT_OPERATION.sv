`timescale 1ns/1ps

module tb_REQ_SHIFT_OPERATION;
    // DUT signals
    logic BITVAL;
    logic Enable;
    logic CLK;
    logic RST;
    logic [6:0] CRC;
    
    // Expected CRC value
    logic [6:0] expected_crc;
    logic [6:0] saved_crc;
    
    // Clock generation
    initial CLK = 0;
    always #5 CLK = ~CLK;
    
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
                $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] %s: Expected CRC = %07b, Actual CRC = %07b", 
                       scenario, expected, CRC);
            end
        end
    endtask
    
    // Task to compute expected CRC shift (toward higher bit indices)
    task compute_expected(input bit bitval);
        begin
            logic inv;
            logic [6:0] shifted;
            inv = bitval ^ expected_crc[6];
            // Shift toward higher bit indices: CRC[6] gets CRC[5], CRC[5] gets CRC[4], etc.
            shifted = {1'b0, expected_crc[6:1]};
            expected_crc = shifted;
            if (inv) begin
                expected_crc[3] = expected_crc[3] ^ 1'b1;
            end
        end
    endtask
    
    // Task to reset DUT
    task reset_dut();
        begin
            @(negedge CLK);
            RST = 1;
            Enable = 0;
            BITVAL = 0;
            @(posedge CLK);
            #1;
            check_crc(7'b0000000, "Reset check");
            @(negedge CLK);
            RST = 0;
        end
    endtask
    
    // Test sequence
    initial begin
        // Initialize signals
        BITVAL = 0;
        Enable = 0;
        RST = 1;
        expected_crc = 7'b0000000;
        
        // Reset the DUT
        reset_dut();
        
        // Test 1: enabled_shift_with_bitval_zero
        // Set initial state to 7'b0000001 by shifting in a 1
        Enable = 1;
        BITVAL = 1;
        expected_crc = 7'b0000000;
        @(posedge CLK);
        #1;
        compute_expected(1'b1);
        check_crc(expected_crc, "Setup state for test 1");
        
        // Now test shift with bitval=0
        // Current state: 7'b0000001 (after first bit)
        // inv = 0 ^ 0 = 0, shift toward higher indices: 7'b0000000
        apply_cycle(1'b0, 1'b1, 1'b0);
        compute_expected(1'b0);
        check_crc(expected_crc, "enabled_shift_with_bitval_zero");
        
        // Test 2: enabled_shift_with_bitval_one
        // Current state: 7'b0000000
        // inv = 1 ^ 0 = 1, shift: 7'b0000000, XOR bit 3: 7'b0001000
        apply_cycle(1'b1, 1'b1, 1'b0);
        compute_expected(1'b1);
        check_crc(expected_crc, "enabled_shift_with_bitval_one");
        
        // Test 3: enabled_shift_with_crc_msb_set
        // Reset and build state 7'b1000000
        reset_dut();
        Enable = 1;
        expected_crc = 7'b0000000;
        
        // Shift in 1 followed by 6 zeros to get 7'b1000000
        BITVAL = 1;
        @(posedge CLK);
        #1;
        compute_expected(1'b1);
        check_crc(expected_crc, "Build MSB state step 1");
        
        // Next 6 bits: 0
        repeat (6) begin
            apply_cycle(1'b0, 1'b1, 1'b0);
            compute_expected(1'b0);
            check_crc(expected_crc, "Build MSB state");
        end
        
        // Now test shift with MSB set
        // inv = 0 ^ 1 = 1, shift: 7'b0100000, XOR bit 3: 7'b0101000
        apply_cycle(1'b0, 1'b1, 1'b0);
        compute_expected(1'b0);
        check_crc(expected_crc, "enabled_shift_with_crc_msb_set");
        
        // Test disabled state maintains CRC
        saved_crc = CRC;
        apply_cycle(1'b1, 1'b0, 1'b0);
        check_crc(saved_crc, "Disabled state maintains CRC");
        
        // Test reset during operation
        apply_cycle(1'b1, 1'b1, 1'b1);
        check_crc(7'b0000000, "Reset during operation");
        
        // Test multiple shifts with alternating bits
        reset_dut();
        Enable = 1;
        expected_crc = 7'b0000000;
        
        // Shift in pattern: 1,0,1,0,1,0,1
        BITVAL = 1;
        @(posedge CLK);
        #1;
        compute_expected(1'b1);
        check_crc(expected_crc, "Pattern test bit 1");
        
        apply_cycle(1'b0, 1'b1, 1'b0);
        compute_expected(1'b0);
        check_crc(expected_crc, "Pattern test bit 2");
        
        apply_cycle(1'b1, 1'b1, 1'b0);
        compute_expected(1'b1);
        check_crc(expected_crc, "Pattern test bit 3");
        
        apply_cycle(1'b0, 1'b1, 1'b0);
        compute_expected(1'b0);
        check_crc(expected_crc, "Pattern test bit 4");
        
        apply_cycle(1'b1, 1'b1, 1'b0);
        compute_expected(1'b1);
        check_crc(expected_crc, "Pattern test bit 5");
        
        apply_cycle(1'b0, 1'b1, 1'b0);
        compute_expected(1'b0);
        check_crc(expected_crc, "Pattern test bit 6");
        
        apply_cycle(1'b1, 1'b1, 1'b0);
        compute_expected(1'b1);
        check_crc(expected_crc, "Pattern test bit 7");
        
        // Test all ones
        reset_dut();
        Enable = 1;
        expected_crc = 7'b0000000;
        
        repeat (7) begin
            apply_cycle(1'b1, 1'b1, 1'b0);
            compute_expected(1'b1);
            check_crc(expected_crc, "All ones test");
        end
        
        // Test all zeros
        reset_dut();
        Enable = 1;
        expected_crc = 7'b0000000;
        
        repeat (7) begin
            apply_cycle(1'b0, 1'b1, 1'b0);
            compute_expected(1'b0);
            check_crc(expected_crc, "All zeros test");
        end
        
        // Test enable toggling
        reset_dut();
        Enable = 1;
        expected_crc = 7'b0000000;
        
        // Shift with enable
        apply_cycle(1'b1, 1'b1, 1'b0);
        compute_expected(1'b1);
        check_crc(expected_crc, "Enable toggle shift 1");
        
        // Disable
        saved_crc = CRC;
        apply_cycle(1'b0, 1'b0, 1'b0);
        check_crc(saved_crc, "Enable toggle disabled");
        
        // Re-enable
        apply_cycle(1'b0, 1'b1, 1'b0);
        compute_expected(1'b0);
        check_crc(expected_crc, "Enable toggle re-enabled");
        
        $display("PASS: [REQ_SHIFT_OPERATION]");
        $finish;
    end
    
endmodule
