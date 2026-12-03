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
  logic [6:0] saved_crc;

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
  task apply_reset;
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
  // The DUT shifts toward higher bit indices (left shift in binary)
  task update_expected(input bit bitval, input bit enable);
    logic inv;
    logic [6:0] next_crc;
    if (enable) begin
      inv = bitval ^ expected_CRC[6];
      next_crc = expected_CRC << 1;  // Shift toward higher bit indices
      next_crc[0] = inv;             // LSB gets feedback
      next_crc[3] = expected_CRC[2] ^ inv;  // Polynomial tap at bit 3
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
    saved_crc = 7'b0;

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
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(0, 0);
    check_crc(expected_CRC, "REQ_ENABLE_GATING", "disabled_with_bitval_zero");

    // Test 4: Disabled with bitval one
    apply_cycle(1, 0);
    check_crc(expected_CRC, "REQ_ENABLE_GATING", "disabled_with_bitval_one");

    // Test 5: Disabled with nonzero CRC
    apply_cycle(1, 1);
    update_expected(1, 1);
    check_crc(expected_CRC, "REQ_FEEDBACK_COMPUTATION", "feedback_when_msb_zero_bitval_one");
    apply_cycle(0, 1);
    update_expected(0, 1);
    check_crc(expected_CRC, "REQ_FEEDBACK_COMPUTATION", "feedback_when_msb_zero_bitval_zero");
    saved_crc = expected_CRC;
    apply_cycle(0, 0);
    check_crc(saved_crc, "REQ_ENABLE_GATING", "disabled_with_nonzero_crc");

    // Test 6: Feedback computation scenarios
    // Test feedback_when_msb_zero_bitval_zero
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(0, 1);
    update_expected(0, 1);
    check_crc(expected_CRC, "REQ_FEEDBACK_COMPUTATION", "feedback_when_msb_zero_bitval_zero");

    // Test feedback_when_msb_zero_bitval_one
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(1, 1);
    update_expected(1, 1);
    check_crc(expected_CRC, "REQ_FEEDBACK_COMPUTATION", "feedback_when_msb_zero_bitval_one");

    // Test feedback_when_msb_one_bitval_zero
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(1, 1);
    update_expected(1, 1);
    apply_cycle(0, 1);
    update_expected(0, 1);
    check_crc(expected_CRC, "REQ_FEEDBACK_COMPUTATION", "feedback_when_msb_one_bitval_zero");

    // Test feedback_when_msb_one_bitval_one
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(1, 1);
    update_expected(1, 1);
    apply_cycle(1, 1);
    update_expected(1, 1);
    check_crc(expected_CRC, "REQ_FEEDBACK_COMPUTATION", "feedback_when_msb_one_bitval_one");

    // Test 7: Shift operation scenarios
    // Test enabled_shift_with_bitval_zero
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(1, 1);
    update_expected(1, 1);
    apply_cycle(0, 1);
    update_expected(0, 1);
    check_crc(expected_CRC, "REQ_SHIFT_OPERATION", "enabled_shift_with_bitval_zero");

    // Test enabled_shift_with_bitval_one
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(1, 1);
    update_expected(1, 1);
    apply_cycle(1, 1);
    update_expected(1, 1);
    check_crc(expected_CRC, "REQ_SHIFT_OPERATION", "enabled_shift_with_bitval_one");

    // Test enabled_shift_with_crc_msb_set
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(1, 1);
    update_expected(1, 1);
    apply_cycle(0, 1);
    update_expected(0, 1);
    check_crc(expected_CRC, "REQ_SHIFT_OPERATION", "enabled_shift_with_crc_msb_set");

    // Test 8: XOR feedback update scenarios
    // Test enabled_feedback_zero
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(0, 1);
    update_expected(0, 1);
    check_crc(expected_CRC, "REQ_XOR_FEEDBACK_UPDATE", "enabled_feedback_zero");

    // Test enabled_feedback_one
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(1, 1);
    update_expected(1, 1);
    check_crc(expected_CRC, "REQ_XOR_FEEDBACK_UPDATE", "enabled_feedback_one");

    // Test enabled_feedback_one_from_msb
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(1, 1);
    update_expected(1, 1);
    apply_cycle(0, 1);
    update_expected(0, 1);
    check_crc(expected_CRC, "REQ_XOR_FEEDBACK_UPDATE", "enabled_feedback_one_from_msb");

    // Test enabled_feedback_zero_from_both_one
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(1, 1);
    update_expected(1, 1);
    apply_cycle(1, 1);
    update_expected(1, 1);
    check_crc(expected_CRC, "REQ_XOR_FEEDBACK_UPDATE", "enabled_feedback_zero_from_both_one");

    // Additional test: Multiple cycles with enable toggling
    apply_reset();
    expected_CRC = 7'b0;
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
