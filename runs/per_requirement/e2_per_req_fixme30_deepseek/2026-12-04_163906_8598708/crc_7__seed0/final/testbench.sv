`timescale 1ns/1ps

// ===== Requirement Group: REQ_ASYNC_RESET =====
module tb_REQ_ASYNC_RESET;
    reg __req_done = 1'b0;
    // DUT signals
    logic       BITVAL;
    logic       Enable;
    logic       CLK;
    logic       RST;
    logic [6:0] CRC;
    
    // Clock period
    localparam CLK_PERIOD = 10;
    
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
        forever #(CLK_PERIOD/2) CLK = ~CLK;
    end
    
    // Task to check reset behavior
    task automatic check_reset_asserted(
        input logic enable_val,
        input logic bitval_val,
        input string scenario
    );
        // Apply stimulus with reset asserted
        RST = 1;
        Enable = enable_val;
        BITVAL = bitval_val;
        
        // Wait for a rising edge while reset is asserted
        @(posedge CLK);
        #1;
        
        // Check CRC is cleared during reset
        if (CRC !== 7'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: CRC = %07b, expected 0000000 during reset", scenario, CRC); end
        end
        
        // Wait additional cycles to ensure reset remains effective
        repeat (2) @(posedge CLK);
        #1;
        
        if (CRC !== 7'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s (after cycles): CRC = %07b, expected 0000000", scenario, CRC); end
        end
    endtask
    
    // Task to check reset deassertion behavior
    task automatic check_reset_deasserted(
        input logic enable_val,
        input logic bitval_val,
        input string scenario
    );
        // Deassert reset
        RST = 0;
        Enable = enable_val;
        BITVAL = bitval_val;
        
        // Wait for a rising edge
        @(posedge CLK);
        #1;
        
        // After reset deassertion, CRC should be 0 (initial state)
        if (CRC !== 7'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: CRC not cleared after reset deassertion: %07b", scenario, CRC); end
        end
    endtask
    
    // Test sequence
    initial begin
        // Initialize signals
        BITVAL = 0;
        Enable = 0;
        RST = 0;
        
        // Wait for initial clock edge
        @(posedge CLK);
        #1;
        
        // Scenario 1: reset_asserted - basic reset with no enable
        $display("Testing reset_asserted...");
        check_reset_asserted(1'b0, 1'b0, "reset_asserted");
        check_reset_deasserted(1'b0, 1'b0, "reset_asserted");
        
        // Scenario 2: reset_asserted_with_enable - reset with enable high
        $display("Testing reset_asserted_with_enable...");
        check_reset_asserted(1'b1, 1'b0, "reset_asserted_with_enable");
        check_reset_deasserted(1'b0, 1'b0, "reset_asserted_with_enable");
        
        // Scenario 3: reset_asserted_with_bitval - reset with bitval high
        $display("Testing reset_asserted_with_bitval...");
        check_reset_asserted(1'b0, 1'b1, "reset_asserted_with_bitval");
        check_reset_deasserted(1'b0, 1'b0, "reset_asserted_with_bitval");
        
        // Scenario 4: reset with both enable and bitval high
        $display("Testing reset_asserted_with_enable_and_bitval...");
        check_reset_asserted(1'b1, 1'b1, "reset_asserted_with_enable_and_bitval");
        check_reset_deasserted(1'b0, 1'b0, "reset_asserted_with_enable_and_bitval");
        
        // Test asynchronous reset: assert reset between clock edges
        $display("Testing asynchronous reset assertion...");
        RST = 0;
        Enable = 1;
        BITVAL = 1;
        
        // Let CRC compute some value first
        repeat (3) @(posedge CLK);
        #1;
        
        // Assert reset asynchronously (between clock edges)
        #(CLK_PERIOD/4);
        RST = 1;
        #1;
        
        // Check CRC is immediately cleared
        if (CRC !== 7'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] Asynchronous reset not effective: CRC = %07b", CRC); end
        end
        
        // Wait for next clock edge and verify still cleared
        @(posedge CLK);
        #1;
        if (CRC !== 7'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] CRC not cleared after async reset + clock edge: %07b", CRC); end
        end
        
        // Deassert reset with no enable/bitval to verify clean state
        RST = 0;
        Enable = 0;
        BITVAL = 0;
        @(posedge CLK);
        #1;
        
        // Final check: after all resets, CRC should be 0
        if (CRC !== 7'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] Final CRC check failed: %07b", CRC); end
        end
        
        // All tests passed
        $display("PASS: [REQ_ASYNC_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_ENABLE_GATING =====
module tb_REQ_ENABLE_GATING;
    reg __req_done = 1'b0;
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENABLE_GATING] Reset did not clear CRC"); end
        end
        // Deassert reset
        apply_clock_edge(0, 0, 0);
    endtask
    
    // Task to check CRC value
    task check_crc(input [6:0] expected, input string check_name);
        if (CRC !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENABLE_GATING] %s - Expected CRC=0x%02h, got CRC=0x%02h", 
                   check_name, expected, CRC); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENABLE_GATING] Test setup failed - CRC is zero after enabled operations"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENABLE_GATING] disabled_with_nonzero_crc - CRC did not change when re-enabled"); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENABLE_GATING] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_SHIFT_OPERATION =====
module tb_REQ_SHIFT_OPERATION;
    reg __req_done = 1'b0;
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
    
    // Task to apply one clock edge with given inputs
    task automatic apply_clock_edge(input bit bitval, input bit enable, input bit rst);
        // Drive inputs before clock edge
        BITVAL = bitval;
        Enable = enable;
        RST = rst;
        // Wait for rising edge
        @(posedge CLK);
        // Sample after edge settles
        #1;
    endtask
    
    // Task to check CRC value
    task automatic check_crc(input logic [6:0] expected, input string scenario);
        if (CRC !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] %s: Expected CRC = %07b, got %07b", scenario, expected, CRC); end
        end
    endtask
    
    // Task to compute expected CRC after shift
    // RTL shifts toward higher bit indices (left shift in Verilog notation)
    // Feedback goes into bit 0, and bit 3 is XORed with inv
    task automatic compute_expected(input bit bitval, input logic [6:0] current_crc, output logic [6:0] next_crc);
        logic inv;
        inv = bitval ^ current_crc[6];
        next_crc = current_crc << 1;  // Shift toward higher bit indices
        next_crc[0] = inv;            // Feedback into LSB
        if (inv) begin
            next_crc[3] = next_crc[3] ^ 1'b1;  // Polynomial tap at bit 3
        end
    endtask
    
    // Main test sequence
    initial begin
        logic [6:0] temp_crc;
        
        // Initialize signals
        BITVAL = 0;
        Enable = 0;
        RST = 1;
        expected_CRC = 7'b0000000;
        
        // Apply reset
        apply_clock_edge(0, 0, 1);
        check_crc(7'b0000000, "Reset");
        
        // Test 1: enabled_shift_with_bitval_zero
        // Start from reset state, shift with bitval=0
        RST = 0;
        apply_clock_edge(0, 0, 0); // Disable first, ensure no shift
        check_crc(7'b0000000, "Disabled no shift");
        
        // Enable with bitval=0, CRC=0
        expected_CRC = 7'b0000000;
        apply_clock_edge(0, 1, 0);
        compute_expected(0, expected_CRC, temp_crc);
        expected_CRC = temp_crc;
        check_crc(expected_CRC, "enabled_shift_with_bitval_zero");
        
        // Test 2: enabled_shift_with_bitval_one
        // Now shift with bitval=1
        apply_clock_edge(1, 1, 0);
        compute_expected(1, expected_CRC, temp_crc);
        expected_CRC = temp_crc;
        check_crc(expected_CRC, "enabled_shift_with_bitval_one");
        
        // Test 3: enabled_shift_with_crc_msb_set
        // Set up a state where MSB is set
        // From current state, shift with bitval=1 until MSB is set
        // We'll do a few shifts to ensure MSB gets set
        for (int i = 0; i < 7; i++) begin
            apply_clock_edge(1, 1, 0);
            compute_expected(1, expected_CRC, temp_crc);
            expected_CRC = temp_crc;
            check_crc(expected_CRC, "enabled_shift_with_crc_msb_set setup");
        end
        
        // Now MSB should be set, test shift with bitval=0
        if (expected_CRC[6] !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] Setup failed: MSB not set"); end
        end
        
        // Shift with bitval=0 when MSB is set
        apply_clock_edge(0, 1, 0);
        compute_expected(0, expected_CRC, temp_crc);
        expected_CRC = temp_crc;
        check_crc(expected_CRC, "enabled_shift_with_crc_msb_set");
        
        // Additional test: verify enable=0 maintains state
        apply_clock_edge(1, 0, 0);
        check_crc(expected_CRC, "Disabled maintains state");
        
        // Additional test: verify reset overrides enable
        apply_clock_edge(1, 1, 1);
        check_crc(7'b0000000, "Reset overrides enable");
        
        // All tests passed
        $display("PASS: [REQ_SHIFT_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] Simulation timeout"); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module crc_7_combined_tb;
    tb_REQ_ASYNC_RESET u_REQ_ASYNC_RESET();
    tb_REQ_ENABLE_GATING u_REQ_ENABLE_GATING();
    tb_REQ_SHIFT_OPERATION u_REQ_SHIFT_OPERATION();

    initial begin
        wait (u_REQ_ASYNC_RESET.__req_done && u_REQ_ENABLE_GATING.__req_done && u_REQ_SHIFT_OPERATION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
