module tb_REQ_ENABLE_GATING;
    // DUT signals
    logic BITVAL;
    logic Enable;
    logic CLK;
    logic RST;
    logic [6:0] CRC;
    
    // Testbench control
    integer test_count = 0;
    
    // Instantiate DUT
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
    
    // Task to apply one clock edge with given inputs
    task apply_clock_edge(input bit bitval, input bit enable, input bit rst);
        // Drive inputs away from clock edge
        BITVAL = bitval;
        Enable = enable;
        RST = rst;
        // Wait for rising edge
        @(posedge CLK);
        // Sample after edge settles
        #1;
    endtask
    
    // Task to initialize DUT to known state
    task init_dut();
        // Reset the DUT
        apply_clock_edge(0, 0, 1);
        // Verify reset
        if (CRC !== 7'b0000000) begin
            $fatal(1, "FAIL: [REQ_ENABLE_GATING] Reset did not clear CRC");
        end
        // Deassert reset
        apply_clock_edge(0, 0, 0);
    endtask
    
    // Task to check CRC value
    task check_crc(input [6:0] expected, input string check_name);
        if (CRC !== expected) begin
            $fatal(1, "FAIL: [REQ_ENABLE_GATING] %s - Expected CRC=0x%02h, got CRC=0x%02h", 
                   check_name, expected, CRC);
        end
    endtask
    
    // Test 1: Disabled with bitval zero, CRC should remain zero
    task test_disabled_with_bitval_zero();
        // Initialize
        init_dut();
        
        // Apply disabled clock with bitval=0
        apply_clock_edge(0, 0, 0);
        check_crc(7'b0000000, "disabled_with_bitval_zero - initial");
        
        // Apply multiple disabled clocks with bitval=0
        repeat (5) begin
            apply_clock_edge(0, 0, 0);
            check_crc(7'b0000000, "disabled_with_bitval_zero - repeated");
        end
        
        $display("  [REQ_ENABLE_GATING] disabled_with_bitval_zero passed");
    endtask
    
    // Test 2: Disabled with bitval one, CRC should remain zero
    task test_disabled_with_bitval_one();
        // Initialize
        init_dut();
        
        // Apply disabled clock with bitval=1
        apply_clock_edge(1, 0, 0);
        check_crc(7'b0000000, "disabled_with_bitval_one - initial");
        
        // Apply multiple disabled clocks with bitval=1
        repeat (5) begin
            apply_clock_edge(1, 0, 0);
            check_crc(7'b0000000, "disabled_with_bitval_one - repeated");
        end
        
        $display("  [REQ_ENABLE_GATING] disabled_with_bitval_one passed");
    endtask
    
    // Test 3: Disabled with nonzero CRC, CRC should be preserved
    task test_disabled_with_nonzero_crc();
        logic [6:0] expected_crc;
        
        // Initialize
        init_dut();
        
        // First, enable and feed bits to create a nonzero CRC
        // Feed pattern: 1,0,1,1,0,1,0 (7 bits)
        apply_clock_edge(1, 1, 0);  // bit 1
        apply_clock_edge(0, 1, 0);  // bit 0
        apply_clock_edge(1, 1, 0);  // bit 1
        apply_clock_edge(1, 1, 0);  // bit 1
        apply_clock_edge(0, 1, 0);  // bit 0
        apply_clock_edge(1, 1, 0);  // bit 1
        apply_clock_edge(0, 1, 0);  // bit 0
        
        // Capture the current CRC value
        expected_crc = CRC;
        
        // Verify we have a nonzero CRC
        if (expected_crc == 7'b0000000) begin
            $fatal(1, "FAIL: [REQ_ENABLE_GATING] Test setup failed - CRC is zero after enabled operations");
        end
        
        // Now disable and apply various inputs, CRC should remain unchanged
        // Disabled with bitval=0
        apply_clock_edge(0, 0, 0);
        check_crc(expected_crc, "disabled_with_nonzero_crc - bitval=0");
        
        // Disabled with bitval=1
        apply_clock_edge(1, 0, 0);
        check_crc(expected_crc, "disabled_with_nonzero_crc - bitval=1");
        
        // Multiple disabled clocks with alternating bitvals
        repeat (5) begin
            apply_clock_edge(0, 0, 0);
            check_crc(expected_crc, "disabled_with_nonzero_crc - repeated bitval=0");
            apply_clock_edge(1, 0, 0);
            check_crc(expected_crc, "disabled_with_nonzero_crc - repeated bitval=1");
        end
        
        // Verify that re-enabling continues from preserved state
        // Apply one enabled bit and verify CRC changes from preserved state
        apply_clock_edge(1, 1, 0);
        // Expected: shift right, inv = 1 XOR CRC[6], XOR at bit 3
        // We'll just verify it changed from the preserved value
        if (CRC == expected_crc) begin
            $fatal(1, "FAIL: [REQ_ENABLE_GATING] disabled_with_nonzero_crc - CRC did not change when re-enabled");
        end
        
        $display("  [REQ_ENABLE_GATING] disabled_with_nonzero_crc passed");
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_ENABLE_GATING tests...");
        
        // Run all tests
        test_disabled_with_bitval_zero();
        test_disabled_with_bitval_one();
        test_disabled_with_nonzero_crc();
        
        // All tests passed
        $display("PASS: [REQ_ENABLE_GATING]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_ENABLE_GATING] Testbench timeout");
    end

endmodule
