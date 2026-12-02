`timescale 1ns/1ps

module tb_CRC_7;

  // DUT signals
  reg        BITVAL;
  reg        Enable;
  reg        CLK;
  reg        RST;
  wire [6:0] CRC;

  // Expected CRC value
  reg [6:0] expected_crc;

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
    begin
      RST = 1;
      BITVAL = 0;
      Enable = 0;
      @(negedge CLK);
      #1;
      if (CRC !== 7'b0) begin
        $fatal(1, "[REQ_ASYNC_RESET] FAIL: CRC not reset to 0 after reset");
      end
      RST = 0;
      @(negedge CLK);
      expected_crc = 7'b0;
    end
  endtask

  // Task to apply one clock cycle with given inputs
  task apply_cycle(input bit bitval, input bit enable);
    begin
      @(negedge CLK);
      BITVAL = bitval;
      Enable = enable;
      @(negedge CLK);
      #1;
      // Update expected CRC after the cycle
      if (enable) begin
        compute_expected(bitval);
      end
    end
  endtask

  // Task to check CRC value
  task check_crc(input [6:0] expected, input string test_name);
    begin
      if (CRC !== expected) begin
        $fatal(1, "%s FAIL: Expected CRC = %07b, Actual CRC = %07b", test_name, expected, CRC);
      end
    end
  endtask

  // Task to compute expected CRC for one cycle
  task compute_expected(input bit bitval);
    reg inv;
    reg [6:0] next_crc;
    begin
      inv = bitval ^ expected_crc[6];
      next_crc = {expected_crc[5:0], 1'b0}; // right shift (toward higher indices)
      next_crc[3] = expected_crc[2] ^ inv;
      next_crc[0] = inv;
      expected_crc = next_crc;
    end
  endtask

  // Task to set CRC to a specific value using enabled cycles
  // This task drives the DUT through a sequence of bits to reach the target
  task set_crc(input [6:0] target);
    reg [6:0] current;
    reg [6:0] next_state;
    reg inv;
    integer i;
    begin
      // Reset first
      apply_reset();
      current = 7'b0;
      expected_crc = 7'b0;
      
      // Find a bit sequence that reaches the target
      // We'll search backwards from target to find the input bit
      // that would have produced it
      for (i = 0; i < 128; i++) begin
        // Try to find a bit that transitions from some state to target
        // For simplicity, we'll just apply bits and check if we reach target
        // This is a brute-force approach for test setup
        if (current == target) break;
        
        // Try bit 0
        inv = 0 ^ current[6];
        next_state = {current[5:0], 1'b0};
        next_state[3] = current[2] ^ inv;
        next_state[0] = inv;
        
        if (next_state == target) begin
          apply_cycle(0, 1);
          current = next_state;
          break;
        end
        
        // Try bit 1
        inv = 1 ^ current[6];
        next_state = {current[5:0], 1'b0};
        next_state[3] = current[2] ^ inv;
        next_state[0] = inv;
        
        if (next_state == target) begin
          apply_cycle(1, 1);
          current = next_state;
          break;
        end
        
        // If neither works, just apply bit 0 and continue
        apply_cycle(0, 1);
        current = next_state;
      end
      
      if (current != target) begin
        $fatal(1, "set_crc: Could not reach target CRC %07b", target);
      end
    end
  endtask

  // Main test sequence
  initial begin
    // Initialize signals
    BITVAL = 0;
    Enable = 0;
    RST = 0;
    expected_crc = 7'b0;

    // Test 1: Reset asserted
    apply_reset();
    $display("[REQ_ASYNC_RESET] Reset test passed");

    // Test 2: Reset asserted with enable high
    RST = 1;
    Enable = 1;
    BITVAL = 1;
    @(negedge CLK);
    #1;
    if (CRC !== 7'b0) begin
      $fatal(1, "[REQ_ASYNC_RESET] FAIL: Reset with enable high did not clear CRC");
    end
    RST = 0;
    @(negedge CLK);
    expected_crc = 7'b0;
    $display("[REQ_ASYNC_RESET] Reset with enable test passed");

    // Test 3: Reset asserted with bitval high
    RST = 1;
    Enable = 0;
    BITVAL = 1;
    @(negedge CLK);
    #1;
    if (CRC !== 7'b0) begin
      $fatal(1, "[REQ_ASYNC_RESET] FAIL: Reset with bitval high did not clear CRC");
    end
    RST = 0;
    @(negedge CLK);
    expected_crc = 7'b0;
    $display("[REQ_ASYNC_RESET] Reset with bitval test passed");

    // Test 4: Enable low with bitval 0, CRC stays same
    apply_reset();
    apply_cycle(0, 0);
    check_crc(7'b0000000, "[REQ_ENABLE_GATING] Disabled with bitval 0");
    $display("[REQ_ENABLE_GATING] Disabled with bitval 0 test passed");

    // Test 5: Enable low with bitval 1, CRC stays same
    apply_reset();
    apply_cycle(1, 0);
    check_crc(7'b0000000, "[REQ_ENABLE_GATING] Disabled with bitval 1");
    $display("[REQ_ENABLE_GATING] Disabled with bitval 1 test passed");

    // Test 6: Enable low with nonzero CRC, CRC stays same
    apply_reset();
    apply_cycle(1, 1); // CRC becomes 0000001
    check_crc(7'b0000001, "[REQ_ENABLE_GATING] Setup for nonzero CRC");
    expected_crc = 7'b0000001; // Sync expected with actual
    apply_cycle(0, 0); // Disabled, should stay
    check_crc(expected_crc, "[REQ_ENABLE_GATING] Disabled with nonzero CRC");
    $display("[REQ_ENABLE_GATING] Disabled with nonzero CRC test passed");

    // Test 7: Feedback when MSB=0, bitval=0
    apply_reset();
    apply_cycle(0, 1); // inv = 0^0 = 0, CRC stays 0000000
    check_crc(7'b0000000, "[REQ_FEEDBACK_COMPUTATION] MSB=0, bitval=0");
    $display("[REQ_FEEDBACK_COMPUTATION] MSB=0, bitval=0 test passed");

    // Test 8: Feedback when MSB=0, bitval=1
    apply_reset();
    apply_cycle(1, 1); // inv = 1^0 = 1, CRC becomes 0000001
    check_crc(7'b0000001, "[REQ_FEEDBACK_COMPUTATION] MSB=0, bitval=1");
    $display("[REQ_FEEDBACK_COMPUTATION] MSB=0, bitval=1 test passed");

    // Test 9: Feedback when MSB=1, bitval=0
    set_crc(7'b1000000);
    apply_cycle(0, 1); // inv = 0^1 = 1, CRC becomes 0100001
    check_crc(7'b0100001, "[REQ_FEEDBACK_COMPUTATION] MSB=1, bitval=0");
    $display("[REQ_FEEDBACK_COMPUTATION] MSB=1, bitval=0 test passed");

    // Test 10: Feedback when MSB=1, bitval=1
    set_crc(7'b1000000);
    apply_cycle(1, 1); // inv = 1^1 = 0, CRC becomes 0100000
    check_crc(7'b0100000, "[REQ_FEEDBACK_COMPUTATION] MSB=1, bitval=1");
    $display("[REQ_FEEDBACK_COMPUTATION] MSB=1, bitval=1 test passed");

    // Test 11: Shift with bitval 0
    set_crc(7'b0000001);
    apply_cycle(0, 1); // inv = 0^0 = 0, CRC becomes 0000000
    check_crc(7'b0000000, "[REQ_SHIFT_OPERATION] Shift with bitval 0");
    $display("[REQ_SHIFT_OPERATION] Shift with bitval 0 test passed");

    // Test 12: Shift with bitval 1
    apply_reset();
    apply_cycle(1, 1); // inv = 1^0 = 1, CRC becomes 0000001
    check_crc(7'b0000001, "[REQ_SHIFT_OPERATION] Shift with bitval 1");
    $display("[REQ_SHIFT_OPERATION] Shift with bitval 1 test passed");

    // Test 13: Shift with CRC MSB set
    set_crc(7'b1000000);
    apply_cycle(0, 1); // inv = 0^1 = 1, CRC becomes 0100001
    check_crc(7'b0100001, "[REQ_SHIFT_OPERATION] Shift with CRC MSB set");
    $display("[REQ_SHIFT_OPERATION] Shift with CRC MSB set test passed");

    // Test 14: Feedback zero (inv=0)
    apply_reset();
    apply_cycle(0, 1); // inv = 0^0 = 0, CRC stays 0000000
    check_crc(7'b0000000, "[REQ_XOR_FEEDBACK_UPDATE] Feedback zero");
    $display("[REQ_XOR_FEEDBACK_UPDATE] Feedback zero test passed");

    // Test 15: Feedback one (inv=1)
    apply_reset();
    apply_cycle(1, 1); // inv = 1^0 = 1, CRC becomes 0000001
    check_crc(7'b0000001, "[REQ_XOR_FEEDBACK_UPDATE] Feedback one");
    $display("[REQ_XOR_FEEDBACK_UPDATE] Feedback one test passed");

    // Test 16: Feedback one from MSB
    set_crc(7'b1000000);
    apply_cycle(0, 1); // inv = 0^1 = 1, CRC becomes 0100001
    check_crc(7'b0100001, "[REQ_XOR_FEEDBACK_UPDATE] Feedback one from MSB");
    $display("[REQ_XOR_FEEDBACK_UPDATE] Feedback one from MSB test passed");

    // Test 17: Feedback zero from both one
    set_crc(7'b1000000);
    apply_cycle(1, 1); // inv = 1^1 = 0, CRC becomes 0100000
    check_crc(7'b0100000, "[REQ_XOR_FEEDBACK_UPDATE] Feedback zero from both one");
    $display("[REQ_XOR_FEEDBACK_UPDATE] Feedback zero from both one test passed");

    // Additional test: Multiple cycles to verify continuous operation
    apply_reset();
    apply_cycle(1, 1); // CRC = 0000001
    apply_cycle(0, 1); // CRC = 0000000
    apply_cycle(1, 1); // CRC = 0000001
    apply_cycle(1, 1); // CRC = 0000011
    check_crc(7'b0000011, "Multiple cycles test");
    $display("Multiple cycles test passed");

    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
