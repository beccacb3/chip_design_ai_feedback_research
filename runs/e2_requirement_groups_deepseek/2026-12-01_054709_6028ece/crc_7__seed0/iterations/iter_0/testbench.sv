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

  // Test sequence
  initial begin
    // Initialize signals
    BITVAL = 0;
    Enable = 0;
    RST = 0;
    expected_CRC = 7'b0;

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
    expected_CRC = 7'b0000001; // After first bit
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
    expected_CRC = 7'b0000001;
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
    // inv = 0 ^ 0 = 0
    // CRC[6:1] = CRC[5:0], CRC[0] = inv = 0
    expected_CRC = 7'b0000000;
    check_crc(expected_CRC, "[REQ_FEEDBACK_COMPUTATION] feedback_when_msb_zero_bitval_zero");

    // Scenario: feedback_when_msb_zero_bitval_one
    apply_reset();
    apply_cycle(1'b1, 1'b1);
    // inv = 1 ^ 0 = 1
    // CRC[6:1] = CRC[5:0] = 0, CRC[0] = 1
    expected_CRC = 7'b0000001;
    check_crc(expected_CRC, "[REQ_FEEDBACK_COMPUTATION] feedback_when_msb_zero_bitval_one");

    // Scenario: feedback_when_msb_one_bitval_zero
    // Set MSB to 1
    apply_reset();
    apply_cycle(1'b1, 1'b1); // CRC = 0000001
    apply_cycle(1'b1, 1'b1); // CRC = 0000011
    apply_cycle(1'b1, 1'b1); // CRC = 0000111
    apply_cycle(1'b1, 1'b1); // CRC = 0001111
    apply_cycle(1'b1, 1'b1); // CRC = 0011111
    apply_cycle(1'b1, 1'b1); // CRC = 0111111
    apply_cycle(1'b1, 1'b1); // CRC = 1111111
    expected_CRC = 7'b1111111;
    check_crc(expected_CRC, "[REQ_FEEDBACK_COMPUTATION] setup_msb_one");

    apply_cycle(1'b0, 1'b1);
    // inv = 0 ^ 1 = 1
    // CRC[6:1] = CRC[5:0] = 111111, CRC[0] = inv = 1
    // CRC[3] = CRC[2] ^ inv = 1 ^ 1 = 0
    expected_CRC = 7'b1111011;
    check_crc(expected_CRC, "[REQ_FEEDBACK_COMPUTATION] feedback_when_msb_one_bitval_zero");

    // Scenario: feedback_when_msb_one_bitval_one
    apply_reset();
    // Set MSB to 1
    apply_cycle(1'b1, 1'b1);
    apply_cycle(1'b1, 1'b1);
    apply_cycle(1'b1, 1'b1);
    apply_cycle(1'b1, 1'b1);
    apply_cycle(1'b1, 1'b1);
    apply_cycle(1'b1, 1'b1);
    apply_cycle(1'b1, 1'b1);
    expected_CRC = 7'b1111111;
    check_crc(expected_CRC, "[REQ_FEEDBACK_COMPUTATION] setup_msb_one_2");

    apply_cycle(1'b1, 1'b1);
    // inv = 1 ^ 1 = 0
    // CRC[6:1] = CRC[5:0] = 111111, CRC[0] = inv = 0
    // CRC[3] = CRC[2] ^ inv = 1 ^ 0 = 1
    expected_CRC = 7'b1111110;
    check_crc(expected_CRC, "[REQ_FEEDBACK_COMPUTATION] feedback_when_msb_one_bitval_one");

    // ============================================
    // Test [REQ_SHIFT_OPERATION]
    // ============================================
    $display("Testing [REQ_SHIFT_OPERATION]...");

    // Scenario: enabled_shift_with_bitval_zero
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(1'b0, 1'b1);
    expected_CRC = 7'b0000000;
    check_crc(expected_CRC, "[REQ_SHIFT_OPERATION] enabled_shift_with_bitval_zero");

    // Scenario: enabled_shift_with_bitval_one
    apply_reset();
    apply_cycle(1'b1, 1'b1);
    expected_CRC = 7'b0000001;
    check_crc(expected_CRC, "[REQ_SHIFT_OPERATION] enabled_shift_with_bitval_one");

    // Scenario: enabled_shift_with_crc_msb_set
    // Set MSB to 1
    apply_reset();
    apply_cycle(1'b1, 1'b1);
    apply_cycle(1'b1, 1'b1);
    apply_cycle(1'b1, 1'b1);
    apply_cycle(1'b1, 1'b1);
    apply_cycle(1'b1, 1'b1);
    apply_cycle(1'b1, 1'b1);
    apply_cycle(1'b1, 1'b1);
    expected_CRC = 7'b1111111;
    check_crc(expected_CRC, "[REQ_SHIFT_OPERATION] setup_msb_set");

    apply_cycle(1'b0, 1'b1);
    // inv = 0 ^ 1 = 1
    // CRC[6:1] = CRC[5:0] = 111111, CRC[0] = inv = 1
    // CRC[3] = CRC[2] ^ inv = 1 ^ 1 = 0
    expected_CRC = 7'b1111011;
    check_crc(expected_CRC, "[REQ_SHIFT_OPERATION] enabled_shift_with_crc_msb_set");

    // ============================================
    // Test [REQ_XOR_FEEDBACK_UPDATE]
    // ============================================
    $display("Testing [REQ_XOR_FEEDBACK_UPDATE]...");

    // Scenario: enabled_feedback_zero
    apply_reset();
    apply_cycle(1'b0, 1'b1);
    // inv = 0 ^ 0 = 0
    // CRC[3] = CRC[2] ^ 0 = 0, CRC[0] = 0
    expected_CRC = 7'b0000000;
    check_crc(expected_CRC, "[REQ_XOR_FEEDBACK_UPDATE] enabled_feedback_zero");

    // Scenario: enabled_feedback_one
    apply_reset();
    apply_cycle(1'b1, 1'b1);
    // inv = 1 ^ 0 = 1
    // CRC[3] = CRC[2] ^ 1 = 0 ^ 1 = 1, CRC[0] = 1
    expected_CRC = 7'b0001001;
    check_crc(expected_CRC, "[REQ_XOR_FEEDBACK_UPDATE] enabled_feedback_one");

    // Scenario: enabled_feedback_one_from_msb
    apply_reset();
    // Set MSB to 1
    apply_cycle(1'b1, 1'b1);
    apply_cycle(1'b1, 1'b1);
    apply_cycle(1'b1, 1'b1);
    apply_cycle(1'b1, 1'b1);
    apply_cycle(1'b1, 1'b1);
    apply_cycle(1'b1, 1'b1);
    apply_cycle(1'b1, 1'b1);
    expected_CRC = 7'b1111111;
    check_crc(expected_CRC, "[REQ_XOR_FEEDBACK_UPDATE] setup_msb_one");

    apply_cycle(1'b0, 1'b1);
    // inv = 0 ^ 1 = 1
    // CRC[3] = CRC[2] ^ 1 = 1 ^ 1 = 0, CRC[0] = 1
    expected_CRC = 7'b1111011;
    check_crc(expected_CRC, "[REQ_XOR_FEEDBACK_UPDATE] enabled_feedback_one_from_msb");

    // Scenario: enabled_feedback_zero_from_both_one
    apply_reset();
    // Set MSB to 1
    apply_cycle(1'b1, 1'b1);
    apply_cycle(1'b1, 1'b1);
    apply_cycle(1'b1, 1'b1);
    apply_cycle(1'b1, 1'b1);
    apply_cycle(1'b1, 1'b1);
    apply_cycle(1'b1, 1'b1);
    apply_cycle(1'b1, 1'b1);
    expected_CRC = 7'b1111111;
    check_crc(expected_CRC, "[REQ_XOR_FEEDBACK_UPDATE] setup_both_one");

    apply_cycle(1'b1, 1'b1);
    // inv = 1 ^ 1 = 0
    // CRC[3] = CRC[2] ^ 0 = 1, CRC[0] = 0
    expected_CRC = 7'b1111110;
    check_crc(expected_CRC, "[REQ_XOR_FEEDBACK_UPDATE] enabled_feedback_zero_from_both_one");

    // ============================================
    // Additional comprehensive test
    // ============================================
    $display("Running additional comprehensive test...");

    // Test a sequence of bits
    apply_reset();
    expected_CRC = 7'b0;

    // Process bits: 1, 0, 1, 1, 0, 1, 0, 1
    // Manually compute expected CRC
    // Start: 0000000
    // Bit 1: inv = 1^0=1, CRC = 0001001
    apply_cycle(1'b1, 1'b1);
    expected_CRC = 7'b0001001;
    check_crc(expected_CRC, "comprehensive bit1");

    // Bit 0: inv = 0^0=0, CRC = 0010010
    apply_cycle(1'b0, 1'b1);
    expected_CRC = 7'b0010010;
    check_crc(expected_CRC, "comprehensive bit2");

    // Bit 1: inv = 1^0=1, CRC = 0100101
    apply_cycle(1'b1, 1'b1);
    expected_CRC = 7'b0100101;
    check_crc(expected_CRC, "comprehensive bit3");

    // Bit 1: inv = 1^0=1, CRC = 1001011
    apply_cycle(1'b1, 1'b1);
    expected_CRC = 7'b1001011;
    check_crc(expected_CRC, "comprehensive bit4");

    // Bit 0: inv = 0^1=1, CRC = 0010111
    apply_cycle(1'b0, 1'b1);
    expected_CRC = 7'b0010111;
    check_crc(expected_CRC, "comprehensive bit5");

    // Bit 1: inv = 1^0=1, CRC = 0101111
    apply_cycle(1'b1, 1'b1);
    expected_CRC = 7'b0101111;
    check_crc(expected_CRC, "comprehensive bit6");

    // Bit 0: inv = 0^0=0, CRC = 1011110
    apply_cycle(1'b0, 1'b1);
    expected_CRC = 7'b1011110;
    check_crc(expected_CRC, "comprehensive bit7");

    // Bit 1: inv = 1^1=0, CRC = 0111100
    apply_cycle(1'b1, 1'b1);
    expected_CRC = 7'b0111100;
    check_crc(expected_CRC, "comprehensive bit8");

    // Test enable gating in middle of sequence
    apply_cycle(1'b1, 1'b0);
    check_crc(expected_CRC, "comprehensive enable_gate");

    // Continue with enable
    apply_cycle(1'b1, 1'b1);
    // inv = 1^0=1, CRC = 1111001
    expected_CRC = 7'b1111001;
    check_crc(expected_CRC, "comprehensive bit9");

    // Test reset in middle
    apply_reset();
    expected_CRC = 7'b0;
    check_crc(expected_CRC, "comprehensive reset_middle");

    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
