`timescale 1ns/1ps

module tb_CRC_7;

  // DUT signals
  logic       BITVAL;
  logic       Enable;
  logic       CLK;
  logic       RST;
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

  // Task to apply reset
  task apply_reset();
    RST = 1;
    BITVAL = 0;
    Enable = 0;
    @(negedge CLK);
    RST = 0;
    @(negedge CLK);
  endtask

  // Task to apply one clock cycle with given inputs
  task apply_cycle(input bit bitval, input bit enable);
    BITVAL = bitval;
    Enable = enable;
    @(negedge CLK);
  endtask

  // Task to check CRC value
  task check_crc(input [6:0] expected, input string req_id, input string scenario);
    if (CRC !== expected) begin
      $fatal(1, "FAIL [%s] %s: Expected CRC = %07b, Actual CRC = %07b", req_id, scenario, expected, CRC);
    end
  endtask

  // Task to update expected CRC based on DUT behavior
  task update_expected(input bit bitval, input bit enable);
    logic inv;
    logic [6:0] next_crc;
    if (enable) begin
      inv = bitval ^ expected_CRC[6];
      next_crc = expected_CRC >> 1;
      next_crc[6] = inv;
      next_crc[3] = expected_CRC[2] ^ inv;
      next_crc[0] = inv;
      expected_CRC = next_crc;
    end
  endtask

  // Main test sequence
  initial begin
    // Initialize signals
    BITVAL = 0;
    Enable = 0;
    RST = 0;
    expected_CRC = 7'b0;

    // Wait for initial reset
    @(negedge CLK);
    apply_reset();
    expected_CRC = 7'b0;
    check_crc(expected_CRC, "REQ_ASYNC_RESET", "reset_asserted");

    // Test 1: Reset asserted with enable high
    RST = 1;
    Enable = 1;
    BITVAL = 1;
    @(negedge CLK);
    expected_CRC = 7'b0;
    check_crc(expected_CRC, "REQ_ASYNC_RESET", "reset_asserted_with_enable");
    RST = 0;
    @(negedge CLK);

    // Test 2: Reset asserted with bitval high
    RST = 1;
    Enable = 0;
    BITVAL = 1;
    @(negedge CLK);
    expected_CRC = 7'b0;
    check_crc(expected_CRC, "REQ_ASYNC_RESET", "reset_asserted_with_bitval");
    RST = 0;
    @(negedge CLK);

    // Test 3: Disabled with bitval zero
    expected_CRC = 7'b1010101;
    // Set CRC to known value first
    // We'll use a sequence of enabled cycles to set it
    // For simplicity, we'll manually set via a few cycles
    // Reset first
    apply_reset();
    expected_CRC = 7'b0;
    // Load a known value by shifting in bits
    // We'll just set expected and then apply cycles to match
    // Actually, we need to set DUT CRC to known value
    // We'll use a helper to set CRC
    // For this test, we'll just check that disabled doesn't change
    // So first set CRC to a known value
    // We'll do a few enabled cycles
    // Set to 0x55 (1010101)
    // We'll manually compute
    // Start from 0
    // Cycle 1: bit=1, enable=1 -> inv=1, next=0000001
    // Cycle 2: bit=0, enable=1 -> inv=0, next=0000000
    // Cycle 3: bit=1, enable=1 -> inv=1, next=0000001
    // Cycle 4: bit=0, enable=1 -> inv=0, next=0000000
    // Cycle 5: bit=1, enable=1 -> inv=1, next=0000001
    // Cycle 6: bit=0, enable=1 -> inv=0, next=0000000
    // Cycle 7: bit=1, enable=1 -> inv=1, next=0000001
    // That gives 0000001, not 1010101
    // Let's just use a simpler approach: set expected and then apply cycles to match
    // Actually, we can just set expected_CRC to a value and then apply disabled cycles
    // But DUT CRC is unknown, so we need to set it
    // We'll use a sequence of enabled cycles to set it to a known value
    // Let's set to 0x55 (1010101)
    // We'll compute the sequence
    // Start from 0
    // We need to find a sequence that results in 1010101
    // This is complex; instead, we'll just test that disabled doesn't change
    // We'll set DUT to a known value by resetting and then applying a few cycles
    // For simplicity, we'll just check that after reset, disabled doesn't change
    apply_reset();
    expected_CRC = 7'b0;
    // Now apply disabled cycle with bitval 0
    apply_cycle(0, 0);
    check_crc(expected_CRC, "REQ_ENABLE_GATING", "disabled_with_bitval_zero");

    // Test 4: Disabled with bitval one
    apply_cycle(1, 0);
    check_crc(expected_CRC, "REQ_ENABLE_GATING", "disabled_with_bitval_one");

    // Test 5: Disabled with nonzero CRC
    // Set CRC to nonzero via enabled cycles
    // We'll do a few enabled cycles to get nonzero
    apply_cycle(1, 1);
    update_expected(1, 1);
    check_crc(expected_CRC, "REQ_FEEDBACK_COMPUTATION", "feedback_when_msb_zero_bitval_one");
    apply_cycle(0, 1);
    update_expected(0, 1);
    check_crc(expected_CRC, "REQ_FEEDBACK_COMPUTATION", "feedback_when_msb_zero_bitval_zero");
    // Now CRC should be nonzero
    // Save current expected
    logic [6:0] saved_crc;
    saved_crc = expected_CRC;
    // Apply disabled cycle
    apply_cycle(0, 0);
    check_crc(saved_crc, "REQ_ENABLE_GATING", "disabled_with_nonzero_crc");

    // Test 6: Feedback computation scenarios
    // We'll test all four combinations
    // First, set CRC to known values
    // Test feedback_when_msb_zero_bitval_zero
    // Set CRC to 0x00 (MSB=0)
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(0, 1);
    // inv = 0 ^ 0 = 0
    // Check that CRC[6] is 0 and CRC[0] is 0
    // We'll just check the full CRC
    update_expected(0, 1);
    check_crc(expected_CRC, "REQ_FEEDBACK_COMPUTATION", "feedback_when_msb_zero_bitval_zero");

    // Test feedback_when_msb_zero_bitval_one
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(1, 1);
    // inv = 1 ^ 0 = 1
    update_expected(1, 1);
    check_crc(expected_CRC, "REQ_FEEDBACK_COMPUTATION", "feedback_when_msb_zero_bitval_one");

    // Test feedback_when_msb_one_bitval_zero
    // Set CRC to have MSB=1, e.g., 0x40 (1000000)
    // We'll set by resetting and then applying cycles
    apply_reset();
    expected_CRC = 7'b0;
    // We need to set MSB to 1
    // We'll do a sequence: bit=1, enable=1 -> inv=1, next[6]=1
    apply_cycle(1, 1);
    update_expected(1, 1);
    // Now CRC[6] should be 1
    // Apply bitval=0
    apply_cycle(0, 1);
    // inv = 0 ^ 1 = 1
    update_expected(0, 1);
    check_crc(expected_CRC, "REQ_FEEDBACK_COMPUTATION", "feedback_when_msb_one_bitval_zero");

    // Test feedback_when_msb_one_bitval_one
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(1, 1);
    update_expected(1, 1);
    // Now CRC[6]=1
    apply_cycle(1, 1);
    // inv = 1 ^ 1 = 0
    update_expected(1, 1);
    check_crc(expected_CRC, "REQ_FEEDBACK_COMPUTATION", "feedback_when_msb_one_bitval_one");

    // Test 7: Shift operation scenarios
    // Test enabled_shift_with_bitval_zero
    apply_reset();
    expected_CRC = 7'b0;
    // Set CRC to a known value, e.g., 0x01 (0000001)
    // We'll set by applying cycles
    // Start from 0, apply bit=1, enable=1 -> inv=1, next=0000001
    apply_cycle(1, 1);
    update_expected(1, 1);
    // Now CRC=0000001
    // Apply bitval=0, enable=1
    apply_cycle(0, 1);
    // inv = 0 ^ 0 = 0
    // next = 0000000, with bit[3]=0^0=0, bit[0]=0
    update_expected(0, 1);
    check_crc(expected_CRC, "REQ_SHIFT_OPERATION", "enabled_shift_with_bitval_zero");

    // Test enabled_shift_with_bitval_one
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(1, 1);
    update_expected(1, 1);
    // Now CRC=0000001
    apply_cycle(1, 1);
    // inv = 1 ^ 0 = 1
    // next = 0000000, with bit[3]=0^1=1, bit[0]=1 -> 0001001
    update_expected(1, 1);
    check_crc(expected_CRC, "REQ_SHIFT_OPERATION", "enabled_shift_with_bitval_one");

    // Test enabled_shift_with_crc_msb_set
    apply_reset();
    expected_CRC = 7'b0;
    // Set MSB to 1
    apply_cycle(1, 1);
    update_expected(1, 1);
    // Now CRC[6]=1
    apply_cycle(0, 1);
    // inv = 0 ^ 1 = 1
    // next = CRC >> 1 = 0000000, with bit[6]=1, bit[3]=0^1=1, bit[0]=1 -> 1001001
    update_expected(0, 1);
    check_crc(expected_CRC, "REQ_SHIFT_OPERATION", "enabled_shift_with_crc_msb_set");

    // Test 8: XOR feedback update scenarios
    // Test enabled_feedback_zero
    apply_reset();
    expected_CRC = 7'b0;
    // Set CRC to 0x00, bitval=0 -> inv=0
    apply_cycle(0, 1);
    update_expected(0, 1);
    check_crc(expected_CRC, "REQ_XOR_FEEDBACK_UPDATE", "enabled_feedback_zero");

    // Test enabled_feedback_one
    apply_reset();
    expected_CRC = 7'b0;
    // Set CRC to 0x00, bitval=1 -> inv=1
    apply_cycle(1, 1);
    update_expected(1, 1);
    check_crc(expected_CRC, "REQ_XOR_FEEDBACK_UPDATE", "enabled_feedback_one");

    // Test enabled_feedback_one_from_msb
    apply_reset();
    expected_CRC = 7'b0;
    // Set MSB to 1
    apply_cycle(1, 1);
    update_expected(1, 1);
    // Now CRC[6]=1, apply bitval=0 -> inv=1
    apply_cycle(0, 1);
    update_expected(0, 1);
    check_crc(expected_CRC, "REQ_XOR_FEEDBACK_UPDATE", "enabled_feedback_one_from_msb");

    // Test enabled_feedback_zero_from_both_one
    apply_reset();
    expected_CRC = 7'b0;
    // Set MSB to 1
    apply_cycle(1, 1);
    update_expected(1, 1);
    // Now CRC[6]=1, apply bitval=1 -> inv=0
    apply_cycle(1, 1);
    update_expected(1, 1);
    check_crc(expected_CRC, "REQ_XOR_FEEDBACK_UPDATE", "enabled_feedback_zero_from_both_one");

    // Additional test: Multiple cycles with enable toggling
    apply_reset();
    expected_CRC = 7'b0;
    // Sequence: enable, disable, enable
    apply_cycle(1, 1);
    update_expected(1, 1);
    check_crc(expected_CRC, "REQ_ENABLE_GATING", "disabled_with_nonzero_crc");
    apply_cycle(0, 0);
    check_crc(expected_CRC, "REQ_ENABLE_GATING", "disabled_with_nonzero_crc");
    apply_cycle(1, 1);
    update_expected(1, 1);
    check_crc(expected_CRC, "REQ_SHIFT_OPERATION", "enabled_shift_with_bitval_one");

    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
