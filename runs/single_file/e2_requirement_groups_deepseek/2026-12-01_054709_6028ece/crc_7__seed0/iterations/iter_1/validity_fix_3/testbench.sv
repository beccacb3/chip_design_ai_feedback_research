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

  // Test bits for comprehensive test
  logic [7:0] test_bits;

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
        $fatal(1, "[REQ_ASYNC_RESET] FAIL: CRC not reset to 0, got %07b", CRC);
      end
      RST = 0;
      @(negedge CLK);
    end
  endtask

  // Task to apply one clock cycle with given inputs
  task apply_cycle(input bit bitval, input bit enable);
    begin
      BITVAL = bitval;
      Enable = enable;
      @(negedge CLK);
      #1;
    end
  endtask

  // Task to check CRC value
  task check_crc(input logic [6:0] expected, input string test_name);
    begin
      if (CRC !== expected) begin
        $fatal(1, "%s FAIL: Expected %07b, got %07b", test_name, expected, CRC);
      end
    end
  endtask

  // Function to compute expected CRC after one cycle
  // Correct right-shift implementation per specification
  function automatic logic [6:0] compute_next_crc(
    input logic [6:0] current_crc,
    input bit bitval
  );
    logic inv;
    logic [6:0] next_crc;
    begin
      inv = bitval ^ current_crc[6];
      // Right shift: bits move toward higher indices
      next_crc[6] = inv;
      next_crc[5] = current_crc[6];
      next_crc[4] = current_crc[5];
      next_crc[3] = current_crc[2] ^ inv;
      next_crc[2] = current_crc[3];
      next_crc[1] = current_crc[2];
      next_crc[0] = inv;
      compute_next_crc = next_crc;
    end
  endfunction

  // Task to set MSB of CRC to 1 by shifting in 1s
  task set_msb_one();
    int i;
    bit msb_set;
    begin
      i = 0;
      msb_set = 0;
      while (i < 7 && !msb_set) begin
        apply_cycle(1'b1, 1'b1);
        expected_CRC = compute_next_crc(expected_CRC, 1'b1);
        check_crc(expected_CRC, $sformatf("[REQ_SHIFT_OPERATION] set_msb_one step %0d", i));
        if (CRC[6] == 1'b1) begin
          msb_set = 1;
        end
        i = i + 1;
      end
      if (CRC[6] !== 1'b1) begin
        $fatal(1, "[REQ_SHIFT_OPERATION] set_msb_one FAIL: MSB not set after 7 cycles");
      end
    end
  endtask

  // Test sequence
  initial begin
    // Initialize signals
    BITVAL = 0;
    Enable = 0;
    RST = 0;
    expected_CRC = 7'b0;
    test_bits = 8'b10110101;

    // Wait for initial stabilization
    @(negedge CLK);
    #1;

    // ============================================
    // Test [REQ_ASYNC_RESET]
    // ============================================
    $display("Testing [REQ_ASYNC_RESET]...");

    // Scenario: reset_asserted
    apply_reset();
    check_crc(7'b0, "[REQ_ASYNC_RESET] reset_asserted");

    // Scenario: reset_asserted_with_enable
    RST = 1;
    Enable = 1;
    BITVAL = 1;
    @(negedge CLK);
    #1;
    check_crc(7'b0, "[REQ_ASYNC_RESET] reset_asserted_with_enable");
    RST = 0;
    @(negedge CLK);

    // Scenario: reset_asserted_with_bitval
    // First set some non-zero CRC
    apply_cycle(1'b1, 1'b1);
    expected_CRC = compute_next_crc(7'b0, 1'b1);
    check_crc(expected_CRC, "[REQ_ASYNC_RESET] setup");

    RST = 1;
    BITVAL = 1;
    Enable = 1;
    @(negedge CLK);
    #1;
    check_crc(7'b0, "[REQ_ASYNC_RESET] reset_asserted_with_bitval");
    RST = 0;
    @(negedge CLK);

    // ============================================
    // Test [REQ_ENABLE_GATING]
    // ============================================
    $display("Testing [REQ_ENABLE_GATING]...");

    // Scenario: disabled_with_bitval_zero
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(1'b0, 1'b0);
    check_crc(expected_CRC, "[REQ_ENABLE_GATING] disabled_with_bitval_zero");

    // Scenario: disabled_with_bitval_one
    apply_cycle(1'b1, 1'b0);
    check_crc(expected_CRC, "[REQ_ENABLE_GATING] disabled_with_bitval_one");

    // Scenario: disabled_with_nonzero_crc
    // First create non-zero CRC
    apply_cycle(1'b1, 1'b1);
    expected_CRC = compute_next_crc(expected_CRC, 1'b1);
    check_crc(expected_CRC, "[REQ_ENABLE_GATING] setup_nonzero");

    // Now disable
    apply_cycle(1'b1, 1'b0);
    check_crc(expected_CRC, "[REQ_ENABLE_GATING] disabled_with_nonzero_crc");

    // ============================================
    // Test [REQ_FEEDBACK_COMPUTATION]
    // ============================================
    $display("Testing [REQ_FEEDBACK_COMPUTATION]...");

    // Scenario: feedback_when_msb_zero_bitval_zero
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(1'b0, 1'b1);
    expected_CRC = compute_next_crc(expected_CRC, 1'b0);
    check_crc(expected_CRC, "[REQ_FEEDBACK_COMPUTATION] feedback_when_msb_zero_bitval_zero");

    // Scenario: feedback_when_msb_zero_bitval_one
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(1'b1, 1'b1);
    expected_CRC = compute_next_crc(expected_CRC, 1'b1);
    check_crc(expected_CRC, "[REQ_FEEDBACK_COMPUTATION] feedback_when_msb_zero_bitval_one");

    // Scenario: feedback_when_msb_one_bitval_zero
    apply_reset();
    expected_CRC = 7'b0;
    set_msb_one();
    check_crc(expected_CRC, "[REQ_FEEDBACK_COMPUTATION] setup_msb_one");

    apply_cycle(1'b0, 1'b1);
    expected_CRC = compute_next_crc(expected_CRC, 1'b0);
    check_crc(expected_CRC, "[REQ_FEEDBACK_COMPUTATION] feedback_when_msb_one_bitval_zero");

    // Scenario: feedback_when_msb_one_bitval_one
    apply_reset();
    expected_CRC = 7'b0;
    set_msb_one();
    check_crc(expected_CRC, "[REQ_FEEDBACK_COMPUTATION] setup_msb_one_2");

    apply_cycle(1'b1, 1'b1);
    expected_CRC = compute_next_crc(expected_CRC, 1'b1);
    check_crc(expected_CRC, "[REQ_FEEDBACK_COMPUTATION] feedback_when_msb_one_bitval_one");

    // ============================================
    // Test [REQ_SHIFT_OPERATION]
    // ============================================
    $display("Testing [REQ_SHIFT_OPERATION]...");

    // Scenario: enabled_shift_with_bitval_zero
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(1'b0, 1'b1);
    expected_CRC = compute_next_crc(expected_CRC, 1'b0);
    check_crc(expected_CRC, "[REQ_SHIFT_OPERATION] enabled_shift_with_bitval_zero");

    // Scenario: enabled_shift_with_bitval_one
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(1'b1, 1'b1);
    expected_CRC = compute_next_crc(expected_CRC, 1'b1);
    check_crc(expected_CRC, "[REQ_SHIFT_OPERATION] enabled_shift_with_bitval_one");

    // Scenario: enabled_shift_with_crc_msb_set
    apply_reset();
    expected_CRC = 7'b0;
    set_msb_one();
    check_crc(expected_CRC, "[REQ_SHIFT_OPERATION] setup_msb_set");

    apply_cycle(1'b0, 1'b1);
    expected_CRC = compute_next_crc(expected_CRC, 1'b0);
    check_crc(expected_CRC, "[REQ_SHIFT_OPERATION] enabled_shift_with_crc_msb_set");

    // ============================================
    // Test [REQ_XOR_FEEDBACK_UPDATE]
    // ============================================
    $display("Testing [REQ_XOR_FEEDBACK_UPDATE]...");

    // Scenario: enabled_feedback_zero
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(1'b0, 1'b1);
    expected_CRC = compute_next_crc(expected_CRC, 1'b0);
    check_crc(expected_CRC, "[REQ_XOR_FEEDBACK_UPDATE] enabled_feedback_zero");

    // Scenario: enabled_feedback_one
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(1'b1, 1'b1);
    expected_CRC = compute_next_crc(expected_CRC, 1'b1);
    check_crc(expected_CRC, "[REQ_XOR_FEEDBACK_UPDATE] enabled_feedback_one");

    // Scenario: enabled_feedback_one_from_msb
    apply_reset();
    expected_CRC = 7'b0;
    set_msb_one();
    check_crc(expected_CRC, "[REQ_XOR_FEEDBACK_UPDATE] setup_msb_one");

    apply_cycle(1'b0, 1'b1);
    expected_CRC = compute_next_crc(expected_CRC, 1'b0);
    check_crc(expected_CRC, "[REQ_XOR_FEEDBACK_UPDATE] enabled_feedback_one_from_msb");

    // Scenario: enabled_feedback_zero_from_both_one
    apply_reset();
    expected_CRC = 7'b0;
    set_msb_one();
    check_crc(expected_CRC, "[REQ_XOR_FEEDBACK_UPDATE] setup_both_one");

    apply_cycle(1'b1, 1'b1);
    expected_CRC = compute_next_crc(expected_CRC, 1'b1);
    check_crc(expected_CRC, "[REQ_XOR_FEEDBACK_UPDATE] enabled_feedback_zero_from_both_one");

    // ============================================
    // Additional comprehensive test
    // ============================================
    $display("Running additional comprehensive test...");

    // Test a sequence of bits
    apply_reset();
    expected_CRC = 7'b0;

    // Process bits: 1, 0, 1, 1, 0, 1, 0, 1
    for (int i = 0; i < 8; i++) begin
      apply_cycle(test_bits[i], 1'b1);
      expected_CRC = compute_next_crc(expected_CRC, test_bits[i]);
      check_crc(expected_CRC, $sformatf("comprehensive bit%0d", i+1));
    end

    // Test enable gating in middle of sequence
    apply_cycle(1'b1, 1'b0);
    check_crc(expected_CRC, "comprehensive enable_gate");

    // Continue with enable
    apply_cycle(1'b1, 1'b1);
    expected_CRC = compute_next_crc(expected_CRC, 1'b1);
    check_crc(expected_CRC, "comprehensive bit9");

    // Test reset in middle
    apply_reset();
    expected_CRC = 7'b0;
    check_crc(expected_CRC, "comprehensive reset_middle");

    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
