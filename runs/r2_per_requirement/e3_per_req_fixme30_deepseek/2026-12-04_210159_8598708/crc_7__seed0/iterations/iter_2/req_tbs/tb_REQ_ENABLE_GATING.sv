`timescale 1ns/1ps

module tb_REQ_ENABLE_GATING;
    // DUT signals
    reg BITVAL;
    reg Enable;
    reg CLK;
    reg RST;
    wire [6:0] CRC;
    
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
    
    // Task to apply reset
    task apply_reset();
        begin
            RST = 1;
            BITVAL = 0;
            Enable = 0;
            @(negedge CLK);
            RST = 0;
            @(negedge CLK);
        end
    endtask
    
    // Task to check CRC value
    task check_crc(input [6:0] expected, input string scenario);
        begin
            @(negedge CLK);
            if (CRC !== expected) begin
                $fatal(1, "FAIL: [REQ_ENABLE_GATING] %s: Expected CRC=%07b, got %07b", scenario, expected, CRC);
            end
        end
    endtask
    
    // Task to apply one clock with given inputs
    task apply_input(input bit bitval, input bit enable);
        begin
            @(negedge CLK);
            BITVAL = bitval;
            Enable = enable;
            @(posedge CLK);
        end
    endtask
    
    // Function to compute expected CRC after one enabled bit
    function [6:0] compute_next_crc(input [6:0] current_crc, input bit bitval);
        reg inv;
        reg [6:0] shifted;
        begin
            inv = bitval ^ current_crc[6];
            shifted = current_crc >> 1;
            if (inv)
                compute_next_crc = shifted ^ 7'b0001000; // polynomial feedback at bit 3 only
            else
                compute_next_crc = shifted;
        end
    endfunction
    
    // Test procedure
    initial begin
        reg [6:0] expected_crc;
        
        // Initialize signals
        BITVAL = 0;
        Enable = 0;
        RST = 0;
        
        // Test 1: disabled_with_bitval_zero
        // Reset to known state
        apply_reset();
        // Verify reset value
        check_crc(7'b0000000, "reset");
        expected_crc = 7'b0000000;
        
        // Enable and process one bit to get non-zero CRC
        apply_input(1'b1, 1'b1);
        expected_crc = compute_next_crc(expected_crc, 1'b1);
        check_crc(expected_crc, "after first bit");
        
        // Now disable with bitval=0, CRC should not change
        apply_input(1'b0, 1'b0);
        check_crc(expected_crc, "disabled_with_bitval_zero");
        
        // Test 2: disabled_with_bitval_one
        // Process another bit while enabled to change CRC
        apply_input(1'b1, 1'b1);
        expected_crc = compute_next_crc(expected_crc, 1'b1);
        check_crc(expected_crc, "after second bit");
        
        // Disable with bitval=1, CRC should not change
        apply_input(1'b1, 1'b0);
        check_crc(expected_crc, "disabled_with_bitval_one");
        
        // Test 3: disabled_with_nonzero_crc
        // Process more bits to get a more complex CRC value
        apply_input(1'b1, 1'b1);
        expected_crc = compute_next_crc(expected_crc, 1'b1);
        check_crc(expected_crc, "after third bit");
        apply_input(1'b0, 1'b1);
        expected_crc = compute_next_crc(expected_crc, 1'b0);
        check_crc(expected_crc, "after fourth bit");
        apply_input(1'b1, 1'b1);
        expected_crc = compute_next_crc(expected_crc, 1'b1);
        check_crc(expected_crc, "after fifth bit");
        apply_input(1'b0, 1'b1);
        expected_crc = compute_next_crc(expected_crc, 1'b0);
        check_crc(expected_crc, "after sixth bit");
        apply_input(1'b1, 1'b1);
        expected_crc = compute_next_crc(expected_crc, 1'b1);
        check_crc(expected_crc, "after seventh bit");
        
        // Now disable with non-zero CRC, bitval=0
        apply_input(1'b0, 1'b0);
        check_crc(expected_crc, "disabled_with_nonzero_crc bitval0");
        
        // Disable with non-zero CRC, bitval=1
        apply_input(1'b1, 1'b0);
        check_crc(expected_crc, "disabled_with_nonzero_crc bitval1");
        
        // Verify that re-enabling continues from preserved state
        apply_input(1'b1, 1'b1);
        expected_crc = compute_next_crc(expected_crc, 1'b1);
        check_crc(expected_crc, "re-enabled after disable");
        
        // All tests passed
        $display("PASS: [REQ_ENABLE_GATING]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_ENABLE_GATING] Simulation timeout");
    end

endmodule
