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
    integer i;
    reg [6:0] crc_before;
    reg [6:0] expected_crc;
    reg inv_expected;
    reg found_msb_one;
    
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
    task apply_reset;
        begin
            RST = 1;
            BITVAL = 0;
            Enable = 0;
            @(negedge CLK);
            RST = 0;
            @(negedge CLK);
        end
    endtask
    
    // Task to check feedback computation
    task check_feedback;
        input bitval_in;
        input [6:0] crc_in;
        input [255:0] scenario;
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
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] %0s: Expected CRC=%07b, got %07b (inv=%b)", 
                       scenario, expected_crc, CRC, inv_expected);
            end
            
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
        found_msb_one = 0;
        
        // Wait for clock
        @(negedge CLK);
        
        // Test 1: feedback_when_msb_zero_bitval_zero
        apply_reset();
        // Now CRC = 0, MSB = 0
        check_feedback(0, 7'b0000000, "feedback_when_msb_zero_bitval_zero");
        
        // Test 2: feedback_when_msb_zero_bitval_one
        // After previous test, CRC should be 0 (since 0^0=0, shift gives 0)
        check_feedback(1, 7'b0000000, "feedback_when_msb_zero_bitval_one");
        
        // Test 3 & 4: Need CRC with MSB=1
        // Find a state with MSB=1 by trying all 7-bit sequences
        apply_reset();
        for (i = 0; i < 128 && !found_msb_one; i = i + 1) begin
            apply_reset();
            // Process 7 bits of the sequence with Enable=1
            Enable = 1;
            BITVAL = (i >> 6) & 1; @(negedge CLK);
            BITVAL = (i >> 5) & 1; @(negedge CLK);
            BITVAL = (i >> 4) & 1; @(negedge CLK);
            BITVAL = (i >> 3) & 1; @(negedge CLK);
            BITVAL = (i >> 2) & 1; @(negedge CLK);
            BITVAL = (i >> 1) & 1; @(negedge CLK);
            BITVAL = i & 1; @(negedge CLK);
            Enable = 0;
            if (CRC[6] === 1'b1) begin
                found_msb_one = 1;
            end
        end
        
        // Check if we found MSB=1
        if (!found_msb_one) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Could not achieve MSB=1 state for testing");
        end
        
        // Test 3: feedback_when_msb_one_bitval_zero
        crc_before = CRC;
        check_feedback(0, crc_before, "feedback_when_msb_one_bitval_zero");
        
        // Test 4: feedback_when_msb_one_bitval_one
        crc_before = CRC;
        check_feedback(1, crc_before, "feedback_when_msb_one_bitval_one");
        
        // Check that we tested all 4 scenarios
        if (test_count < 4) begin
            $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Not all scenarios tested (tested %0d/4)", test_count);
        end
        
        // All tests passed
        $display("PASS: [REQ_FEEDBACK_COMPUTATION]");
        $finish;
    end
    
endmodule
