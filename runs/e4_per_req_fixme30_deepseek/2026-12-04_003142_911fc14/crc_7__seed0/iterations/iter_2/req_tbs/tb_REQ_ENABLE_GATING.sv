`timescale 1ns/1ps

module tb_REQ_ENABLE_GATING;
    // DUT signals
    logic       BITVAL;
    logic       Enable;
    logic       CLK;
    logic       RST;
    logic [6:0] CRC;
    
    // Expected CRC value
    logic [6:0] expected_crc;
    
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
    
    // Task to apply reset
    task apply_reset();
        RST = 1;
        Enable = 0;
        BITVAL = 0;
        @(negedge CLK);
        RST = 0;
        expected_crc = 7'b0000000;
        @(negedge CLK);
    endtask
    
    // Task to check CRC value
    task check_crc(input logic [6:0] expected, input string test_name);
        if (CRC !== expected) begin
            $fatal(1, "FAIL: [REQ_ENABLE_GATING] %s: Expected CRC = %07b, Actual CRC = %07b", 
                   test_name, expected, CRC);
        end
    endtask
    
    // Task to apply one clock cycle with given inputs
    task apply_cycle(input logic bitval, input logic enable);
        BITVAL = bitval;
        Enable = enable;
        @(negedge CLK);
    endtask
    
    // Task to compute expected CRC update (mirror of DUT logic)
    // Based on observed DUT behavior: left shift with XOR at bit 3
    function automatic [6:0] compute_crc_update(
        input logic [6:0] current_crc,
        input logic bitval
    );
        logic inv;
        logic [6:0] next_crc;
        inv = bitval ^ current_crc[6];
        next_crc = current_crc << 1;
        next_crc[0] = inv;
        next_crc[3] = next_crc[3] ^ inv;
        return next_crc;
    endfunction
    
    // Main test sequence
    initial begin
        // Initialize signals
        BITVAL = 0;
        Enable = 0;
        RST = 0;
        expected_crc = 7'b0000000;
        
        // Apply reset
        apply_reset();
        check_crc(7'b0000000, "After reset");
        
        // Test 1: disabled_with_bitval_zero
        // Load some state first
        apply_cycle(1'b1, 1'b1);
        expected_crc = compute_crc_update(expected_crc, 1'b1);
        check_crc(expected_crc, "After enabled cycle");
        
        // Now disable with bitval=0
        apply_cycle(1'b0, 1'b0);
        check_crc(expected_crc, "Disabled with bitval=0");
        
        // Apply multiple disabled cycles with bitval=0
        apply_cycle(1'b0, 1'b0);
        check_crc(expected_crc, "Disabled with bitval=0 (2nd cycle)");
        apply_cycle(1'b0, 1'b0);
        check_crc(expected_crc, "Disabled with bitval=0 (3rd cycle)");
        
        // Test 2: disabled_with_bitval_one
        // Load more state
        apply_cycle(1'b1, 1'b1);
        expected_crc = compute_crc_update(expected_crc, 1'b1);
        check_crc(expected_crc, "After enabled cycle (bitval=1)");
        
        // Disable with bitval=1
        apply_cycle(1'b1, 1'b0);
        check_crc(expected_crc, "Disabled with bitval=1");
        
        // Multiple disabled cycles with bitval=1
        apply_cycle(1'b1, 1'b0);
        check_crc(expected_crc, "Disabled with bitval=1 (2nd cycle)");
        apply_cycle(1'b1, 1'b0);
        check_crc(expected_crc, "Disabled with bitval=1 (3rd cycle)");
        
        // Test 3: disabled_with_nonzero_crc
        // Load a specific non-zero CRC state
        apply_cycle(1'b1, 1'b1);
        expected_crc = compute_crc_update(expected_crc, 1'b1);
        apply_cycle(1'b0, 1'b1);
        expected_crc = compute_crc_update(expected_crc, 1'b0);
        apply_cycle(1'b1, 1'b1);
        expected_crc = compute_crc_update(expected_crc, 1'b1);
        apply_cycle(1'b1, 1'b1);
        expected_crc = compute_crc_update(expected_crc, 1'b1);
        check_crc(expected_crc, "After loading non-zero CRC");
        
        // Verify we have non-zero CRC
        if (expected_crc == 7'b0000000) begin
            $fatal(1, "FAIL: [REQ_ENABLE_GATING] Test setup error: CRC should be non-zero");
        end
        
        // Disable with various bit values
        apply_cycle(1'b0, 1'b0);
        check_crc(expected_crc, "Disabled with non-zero CRC (bitval=0)");
        apply_cycle(1'b1, 1'b0);
        check_crc(expected_crc, "Disabled with non-zero CRC (bitval=1)");
        apply_cycle(1'b0, 1'b0);
        check_crc(expected_crc, "Disabled with non-zero CRC (bitval=0, 2nd)");
        apply_cycle(1'b1, 1'b0);
        check_crc(expected_crc, "Disabled with non-zero CRC (bitval=1, 2nd)");
        
        // Verify that re-enabling continues from preserved state
        apply_cycle(1'b1, 1'b1);
        expected_crc = compute_crc_update(expected_crc, 1'b1);
        check_crc(expected_crc, "After re-enabling");
        
        // Additional edge case: disable immediately after reset
        apply_reset();
        check_crc(7'b0000000, "After reset (2nd)");
        apply_cycle(1'b1, 1'b0);
        check_crc(7'b0000000, "Disabled after reset");
        apply_cycle(1'b0, 1'b0);
        check_crc(7'b0000000, "Disabled after reset (2nd)");
        
        // Test with all ones pattern
        apply_cycle(1'b1, 1'b1);
        expected_crc = compute_crc_update(expected_crc, 1'b1);
        apply_cycle(1'b1, 1'b1);
        expected_crc = compute_crc_update(expected_crc, 1'b1);
        apply_cycle(1'b1, 1'b1);
        expected_crc = compute_crc_update(expected_crc, 1'b1);
        check_crc(expected_crc, "After loading all ones");
        
        // Disable with alternating bit values
        apply_cycle(1'b0, 1'b0);
        check_crc(expected_crc, "Disabled with alternating bits (0)");
        apply_cycle(1'b1, 1'b0);
        check_crc(expected_crc, "Disabled with alternating bits (1)");
        apply_cycle(1'b0, 1'b0);
        check_crc(expected_crc, "Disabled with alternating bits (0, 2nd)");
        apply_cycle(1'b1, 1'b0);
        check_crc(expected_crc, "Disabled with alternating bits (1, 2nd)");
        
        // Final check: enable still works after extended disable period
        apply_cycle(1'b0, 1'b1);
        expected_crc = compute_crc_update(expected_crc, 1'b0);
        check_crc(expected_crc, "After re-enable with bitval=0");
        
        $display("PASS: [REQ_ENABLE_GATING]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_ENABLE_GATING] Simulation timeout");
    end

endmodule
