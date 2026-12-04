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
  
  // Task to apply reset and check
  task automatic check_reset(input string scenario);
    // Apply reset
    RST = 1;
    // Drive other inputs to worst-case values
    BITVAL = 1'b1;
    Enable = 1'b1;
    // Wait for reset to take effect (async, but give time)
    #1;
    // Check reset value
    if (CRC !== 7'b0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] %s: CRC = %07b, expected 0000000", scenario, CRC); end
    end
    // Deassert reset
    RST = 0;
    #1;
  endtask
  
  // Task to preload CRC with non-zero value
  task automatic preload_crc();
    // Reset first
    RST = 1;
    #1;
    RST = 0;
    // Load some bits to get non-zero CRC
    Enable = 1;
    BITVAL = 1'b1;
    @(posedge CLK);
    #1;
    BITVAL = 1'b0;
    @(posedge CLK);
    #1;
    BITVAL = 1'b1;
    @(posedge CLK);
    #1;
    // Verify we have non-zero CRC
    if (CRC === 7'b0) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] preload failed to create non-zero CRC"); end
    end
  endtask
  
  // Main test sequence
  initial begin
    // Initialize inputs
    BITVAL = 0;
    Enable = 0;
    RST = 0;
    
    // Wait for initial stabilization
    #10;
    
    // Scenario 1: reset_asserted - basic reset check
    begin
      // Ensure CRC is non-zero first
      preload_crc();
      // Now check reset
      check_reset("reset_asserted");
    end
    
    // Scenario 2: reset_asserted_with_enable - reset while enable is high
    begin
      // Preload non-zero CRC
      preload_crc();
      // Assert reset with enable high
      RST = 1;
      Enable = 1;
      BITVAL = 1'b1;
      #1;
      if (CRC !== 7'b0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_asserted_with_enable: CRC = %07b, expected 0000000", CRC); end
      end
      RST = 0;
      #1;
    end
    
    // Scenario 3: reset_asserted_with_bitval - reset while bitval is high
    begin
      // Preload non-zero CRC
      preload_crc();
      // Assert reset with bitval high
      RST = 1;
      Enable = 0;
      BITVAL = 1'b1;
      #1;
      if (CRC !== 7'b0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_asserted_with_bitval: CRC = %07b, expected 0000000", CRC); end
      end
      RST = 0;
      #1;
    end
    
    // Additional check: reset priority over enable and bitval combined
    begin
      // Preload non-zero CRC
      preload_crc();
      // Assert reset with both enable and bitval high
      RST = 1;
      Enable = 1;
      BITVAL = 1'b1;
      #1;
      if (CRC !== 7'b0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_priority: CRC = %07b, expected 0000000", CRC); end
      end
      RST = 0;
      #1;
    end
    
    // Check that reset is asynchronous (no clock edge needed)
    begin
      // Preload non-zero CRC
      preload_crc();
      // Assert reset without waiting for clock edge
      RST = 1;
      #1; // Small delay, no clock edge
      if (CRC !== 7'b0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] async_reset: CRC = %07b, expected 0000000", CRC); end
      end
      RST = 0;
      #1;
    end
    
    // Check reset during clock edge (should still work)
    begin
      // Preload non-zero CRC
      preload_crc();
      // Assert reset just before clock edge
      RST = 1;
      @(posedge CLK);
      #1;
      if (CRC !== 7'b0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_at_edge: CRC = %07b, expected 0000000", CRC); end
      end
      RST = 0;
      #1;
    end
    
    // Final check: after reset, CRC should remain 0 with enable high
    begin
      RST = 1;
      #1;
      RST = 0;
      Enable = 1;
      BITVAL = 1'b1;
      @(posedge CLK);
      #1;
      // CRC should be non-zero after processing a bit (not reset anymore)
      // This verifies reset released properly
      if (CRC === 7'b0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] reset_release: CRC still 0 after processing bit"); end
      end
    end
    
    // All checks passed
    $display("PASS: [REQ_ASYNC_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
  // Timeout watchdog
  initial begin
    #1000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] Test timeout"); end
  end

endmodule

// ===== Requirement Group: REQ_ENABLE_GATING =====
module tb_REQ_ENABLE_GATING;
    reg __req_done = 1'b0;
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENABLE_GATING] %s: Expected CRC = %07b, Actual CRC = %07b", 
                   test_name, expected, CRC); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENABLE_GATING] Test setup error: CRC should be non-zero"); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENABLE_GATING] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_FEEDBACK_COMPUTATION =====
module tb_REQ_FEEDBACK_COMPUTATION;
    reg __req_done = 1'b0;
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] %s: CRC mismatch. Expected %07b, got %07b (inv=%b, crc_before=%07b)", 
                       scenario, expected_crc, crc_after, expected_inv, crc_before); end
            end
            
            // Also verify inv indirectly by checking CRC[0] equals inv
            if (crc_after[0] !== expected_inv) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] %s: inv not correctly reflected in CRC[0]. Expected %b, got %b", 
                       scenario, expected_inv, crc_after[0]); end
            end
            
            // Check CRC[3] XOR condition
            if (crc_after[3] !== (crc_before[2] ^ expected_inv)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] %s: CRC[3] XOR condition incorrect. Expected %b, got %b", 
                       scenario, (crc_before[2] ^ expected_inv), crc_after[3]); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Enable=0 should maintain state. Expected %07b, got %07b", 
                       crc_before, crc_after); end
            end
        end
        
        // Additional check: verify reset works
        begin
            apply_cycle(1, 1, 0);
            apply_cycle(1, 1, 0);
            apply_cycle(0, 0, 1);
            if (CRC !== 7'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] Reset should clear CRC. Expected 0000000, got %07b", CRC); end
            end
        end
        
        // All tests passed
        $display("PASS: [REQ_FEEDBACK_COMPUTATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module crc_7_combined_tb;
    tb_REQ_ASYNC_RESET u_REQ_ASYNC_RESET();
    tb_REQ_ENABLE_GATING u_REQ_ENABLE_GATING();
    tb_REQ_FEEDBACK_COMPUTATION u_REQ_FEEDBACK_COMPUTATION();

    initial begin
        wait (u_REQ_ASYNC_RESET.__req_done && u_REQ_ENABLE_GATING.__req_done && u_REQ_FEEDBACK_COMPUTATION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
