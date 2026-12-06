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
    
    // Task to check feedback behavior
    // Sets up CRC[6] to desired value, then applies BITVAL and checks inv effect
    task check_feedback(input bit msb_value, input bit bitval_value, input string scenario);
        logic [6:0] expected_crc;
        logic       expected_inv;
        logic [6:0] crc_before;
        logic [6:0] crc_after;
        
        begin
            // Reset DUT
            apply_cycle(0, 0, 1);
            
            // Set CRC[6] to desired value by shifting in bits
            // First, set all bits to 0, then set bit 6
            // We'll load CRC[6] by shifting in 7 bits with appropriate values
            // To set CRC[6]=msb_value, we need to shift in 7 bits where the last bit
            // shifted in becomes CRC[6] after 7 shifts
            // Actually, let's just set CRC[6] directly by shifting in 7 bits
            // where the first bit shifted in ends up in CRC[0], second in CRC[1], etc.
            // So to set CRC[6], we need to shift in 7 bits, with the 7th bit being msb_value
            // and all others 0
            for (int i = 0; i < 7; i++) begin
                if (i == 6)
                    apply_cycle(msb_value, 1, 0);
                else
                    apply_cycle(0, 1, 0);
            end
            
            // Capture CRC before applying BITVAL
            crc_before = CRC;
            
            // Apply BITVAL with enable high
            apply_cycle(bitval_value, 1, 0);
            
            // Capture CRC after
            crc_after = CRC;
            
            // Compute expected inv = BITVAL ^ CRC[6]_before
            expected_inv = bitval_value ^ crc_before[6];
            
            // Compute expected CRC after shift
            // Shift right by 1: CRC[0] = inv, CRC[1] = old CRC[0], CRC[2] = old CRC[1],
            // CRC[3] = old CRC[2] ^ inv, CRC[4] = old CRC[3], CRC[5] = old CRC[4],
            // CRC[6] = old CRC[5]
            expected_crc[0] = expected_inv;
            expected_crc[1] = crc_before[0];
            expected_crc[2] = crc_before[1];
            expected_crc[3] = crc_before[2] ^ expected_inv;
            expected_crc[4] = crc_before[3];
            expected_crc[5] = crc_before[4];
            expected_crc[6] = crc_before[5];
            
            // Check CRC matches expected
            if (crc_after !== expected_crc) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] %s: CRC mismatch. Expected %07b, got %07b (inv=%b, crc_before=%07b)", 
                       scenario, expected_crc, crc_after, expected_inv, crc_before);
            end
            
            // Also verify inv indirectly by checking CRC[0] equals inv
            if (crc_after[0] !== expected_inv) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] %s: inv not correctly reflected in CRC[0]. Expected %b, got %b", 
                       scenario, expected_inv, crc_after[0]);
            end
            
            // Check CRC[3] XOR condition
            if (crc_after[3] !== (crc_before[2] ^ expected_inv)) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] %s: CRC[3] XOR condition incorrect. Expected %b, got %b", 
                       scenario, (crc_before[2] ^ expected_inv), crc_after[3]);
            end
            
            $display("INFO: [REQ_FEEDBACK_COMPUTATION] %s passed (inv=%b)", scenario, expected_inv);
        end
    endtask
    
    // Main test sequence
    initial begin
        errors = 0;
        
        // Initialize signals
        BITVAL = 0;
        Enable = 0;
        RST = 1;
        #10;
        
        // Test scenario: feedback_when_msb_zero_bitval_zero
        check_feedback(0, 0, "feedback_when_msb_zero_bitval_zero");
        
        // Test scenario: feedback_when_msb_zero_bitval_one
        check_feedback(0, 1, "feedback_when_msb_zero_bitval_one");
        
        // Test scenario: feedback_when_msb_one_bitval_zero
        check_feedback(1, 0, "feedback_when_msb_one_bitval_zero");
        
        // Test scenario: feedback_when_msb_one_bitval_one
        check_feedback(1, 1, "feedback_when_msb_one_bitval_one");
        
        // Additional check: verify Enable=0 maintains state
        begin
            logic [6:0] crc_before;
            logic [6:0] crc_after;
            
            // Reset and set known state
            apply_cycle(0, 0, 1);
            for (int i = 0; i < 7; i++) begin
                apply_cycle(1, 1, 0);
            end
            crc_before = CRC;
            
            // Apply cycle with Enable=0
            apply_cycle(1, 0, 0);
            crc_after = CRC;
            
            if (crc_after !== crc_before) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Enable=0 should maintain state. Expected %07b, got %07b", 
                       crc_before, crc_after);
            end
        end
        
        // Additional check: verify reset works
        begin
            apply_cycle(1, 1, 0);
            apply_cycle(1, 1, 0);
            apply_cycle(0, 0, 1);
            if (CRC !== 7'b0) begin
                $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Reset should clear CRC. Expected 0000000, got %07b", CRC);
            end
        end
        
        // All tests passed
        $display("PASS: [REQ_FEEDBACK_COMPUTATION]");
        $finish;
    end
    
endmodule
