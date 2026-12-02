`timescale 1ns/1ps

module tb_CRC_7;

  // DUT signals
  reg        BITVAL;
  reg        Enable;
  reg        CLK;
  reg        RST;
  wire [6:0] CRC;

  // Expected CRC value
  reg [6:0] expected_CRC;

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

  // Task to apply one clock cycle with given inputs
  task apply_cycle(input bit bitval, input bit enable);
    begin
      @(negedge CLK);
      BITVAL = bitval;
      Enable = enable;
      @(negedge CLK);
    end
  endtask

  // Task to check CRC value
  task check_crc(input [6:0] expected, input string test_name);
    begin
      @(negedge CLK);
      if (CRC !== expected) begin
        $fatal(1, "FAIL [%s]: Expected CRC = %07b, Actual CRC = %07b", test_name, expected, CRC);
      end
    end
  endtask

  // Function to compute expected CRC after one enabled cycle
  // Corrected: right shift (toward higher bit indices) per specification
  function [6:0] compute_next_crc(input [6:0] current_crc, input bit bitval);
    reg inv;
    begin
      inv = bitval ^ current_crc[6];
      compute_next_crc[0] = current_crc[1];
      compute_next_crc[1] = current_crc[2];
      compute_next_crc[2] = current_crc[3];
      compute_next_crc[3] = current_crc[4] ^ inv;
      compute_next_crc[4] = current_crc[5];
      compute_next_crc[5] = current_crc[6];
      compute_next_crc[6] = inv;
    end
  endfunction

  // Test sequence
  initial begin
    // Initialize signals
    BITVAL = 0;
    Enable = 0;
    RST = 0;
    expected_CRC = 7'b0;

    // Test [REQ_ASYNC_RESET] - reset_asserted
    apply_reset();
    check_crc(7'b0, "REQ_ASYNC_RESET reset_asserted");

    // Test [REQ_ASYNC_RESET] - reset_asserted_with_enable
    apply_cycle(1'b1, 1'b1);
    apply_reset();
    check_crc(7'b0, "REQ_ASYNC_RESET reset_asserted_with_enable");

    // Test [REQ_ASYNC_RESET] - reset_asserted_with_bitval
    apply_cycle(1'b1, 1'b1);
    apply_reset();
    check_crc(7'b0, "REQ_ASYNC_RESET reset_asserted_with_bitval");

    // Test [REQ_ENABLE_GATING] - disabled_with_bitval_zero
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(1'b0, 1'b0);
    check_crc(expected_CRC, "REQ_ENABLE_GATING disabled_with_bitval_zero");

    // Test [REQ_ENABLE_GATING] - disabled_with_bitval_one
    apply_cycle(1'b1, 1'b0);
    check_crc(expected_CRC, "REQ_ENABLE_GATING disabled_with_bitval_one");

    // Test [REQ_ENABLE_GATING] - disabled_with_nonzero_crc
    // First create a nonzero CRC
    apply_cycle(1'b1, 1'b1);
    expected_CRC = compute_next_crc(7'b0, 1'b1); // 0000011
    check_crc(expected_CRC, "REQ_ENABLE_GATING setup_nonzero_crc");
    // Now disable
    apply_cycle(1'b0, 1'b0);
    check_crc(expected_CRC, "REQ_ENABLE_GATING disabled_with_nonzero_crc");

    // Test [REQ_FEEDBACK_COMPUTATION] - feedback_when_msb_zero_bitval_zero
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(1'b0, 1'b1);
    expected_CRC = compute_next_crc(7'b0, 1'b0); // 0000000
    check_crc(expected_CRC, "REQ_FEEDBACK_COMPUTATION feedback_when_msb_zero_bitval_zero");

    // Test [REQ_FEEDBACK_COMPUTATION] - feedback_when_msb_zero_bitval_one
    apply_reset();
    apply_cycle(1'b1, 1'b1);
    expected_CRC = compute_next_crc(7'b0, 1'b1); // 0000011
    check_crc(expected_CRC, "REQ_FEEDBACK_COMPUTATION feedback_when_msb_zero_bitval_one");

    // Test [REQ_FEEDBACK_COMPUTATION] - feedback_when_msb_one_bitval_zero
    // Set MSB to 1 by shifting in 7 ones
    apply_reset();
    expected_CRC = 7'b0;
    repeat(7) begin
      apply_cycle(1'b1, 1'b1);
      expected_CRC = compute_next_crc(expected_CRC, 1'b1);
    end
    check_crc(expected_CRC, "REQ_FEEDBACK_COMPUTATION setup_msb_one");
    
    // Now test feedback_when_msb_one_bitval_zero
    apply_cycle(1'b0, 1'b1);
    expected_CRC = compute_next_crc(expected_CRC, 1'b0);
    check_crc(expected_CRC, "REQ_FEEDBACK_COMPUTATION feedback_when_msb_one_bitval_zero");

    // Test [REQ_FEEDBACK_COMPUTATION] - feedback_when_msb_one_bitval_one
    apply_cycle(1'b1, 1'b1);
    expected_CRC = compute_next_crc(expected_CRC, 1'b1);
    check_crc(expected_CRC, "REQ_FEEDBACK_COMPUTATION feedback_when_msb_one_bitval_one");

    // Test [REQ_SHIFT_OPERATION] - enabled_shift_with_bitval_zero
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(1'b0, 1'b1);
    expected_CRC = compute_next_crc(7'b0, 1'b0); // 0000000
    check_crc(expected_CRC, "REQ_SHIFT_OPERATION enabled_shift_with_bitval_zero");

    // Test [REQ_SHIFT_OPERATION] - enabled_shift_with_bitval_one
    apply_reset();
    apply_cycle(1'b1, 1'b1);
    expected_CRC = compute_next_crc(7'b0, 1'b1); // 0000011
    check_crc(expected_CRC, "REQ_SHIFT_OPERATION enabled_shift_with_bitval_one");

    // Test [REQ_SHIFT_OPERATION] - enabled_shift_with_crc_msb_set
    // Set MSB to 1
    apply_reset();
    expected_CRC = 7'b0;
    repeat(7) begin
      apply_cycle(1'b1, 1'b1);
      expected_CRC = compute_next_crc(expected_CRC, 1'b1);
    end
    check_crc(expected_CRC, "REQ_SHIFT_OPERATION setup_msb_set");
    apply_cycle(1'b0, 1'b1);
    expected_CRC = compute_next_crc(expected_CRC, 1'b0);
    check_crc(expected_CRC, "REQ_SHIFT_OPERATION enabled_shift_with_crc_msb_set");

    // Test [REQ_XOR_FEEDBACK_UPDATE] - enabled_feedback_zero
    apply_reset();
    apply_cycle(1'b0, 1'b1);
    expected_CRC = compute_next_crc(7'b0, 1'b0); // 0000000
    check_crc(expected_CRC, "REQ_XOR_FEEDBACK_UPDATE enabled_feedback_zero");

    // Test [REQ_XOR_FEEDBACK_UPDATE] - enabled_feedback_one
    apply_reset();
    apply_cycle(1'b1, 1'b1);
    expected_CRC = compute_next_crc(7'b0, 1'b1); // 0000011
    check_crc(expected_CRC, "REQ_XOR_FEEDBACK_UPDATE enabled_feedback_one");

    // Test [REQ_XOR_FEEDBACK_UPDATE] - enabled_feedback_one_from_msb
    // Set MSB to 1, then bitval=0
    apply_reset();
    expected_CRC = 7'b0;
    repeat(7) begin
      apply_cycle(1'b1, 1'b1);
      expected_CRC = compute_next_crc(expected_CRC, 1'b1);
    end
    check_crc(expected_CRC, "REQ_XOR_FEEDBACK_UPDATE setup_msb_one");
    apply_cycle(1'b0, 1'b1);
    expected_CRC = compute_next_crc(expected_CRC, 1'b0);
    check_crc(expected_CRC, "REQ_XOR_FEEDBACK_UPDATE enabled_feedback_one_from_msb");

    // Test [REQ_XOR_FEEDBACK_UPDATE] - enabled_feedback_zero_from_both_one
    // Set MSB to 1, then bitval=1
    apply_reset();
    expected_CRC = 7'b0;
    repeat(7) begin
      apply_cycle(1'b1, 1'b1);
      expected_CRC = compute_next_crc(expected_CRC, 1'b1);
    end
    check_crc(expected_CRC, "REQ_XOR_FEEDBACK_UPDATE setup_both_one");
    apply_cycle(1'b1, 1'b1);
    expected_CRC = compute_next_crc(expected_CRC, 1'b1);
    check_crc(expected_CRC, "REQ_XOR_FEEDBACK_UPDATE enabled_feedback_zero_from_both_one");

    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
