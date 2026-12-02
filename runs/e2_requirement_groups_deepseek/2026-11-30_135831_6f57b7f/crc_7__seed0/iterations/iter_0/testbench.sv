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

  // Test sequence
  initial begin
    // Initialize signals
    BITVAL = 0;
    Enable = 0;
    RST = 0;
    expected_CRC = 7'b0;

    // Wait for initial reset
    apply_reset();
    check_crc(7'b0, "REQ_ASYNC_RESET reset_asserted");

    // Test [REQ_ASYNC_RESET] - reset with enable high
    apply_cycle(1'b1, 1'b1);
    apply_reset();
    check_crc(7'b0, "REQ_ASYNC_RESET reset_asserted_with_enable");

    // Test [REQ_ASYNC_RESET] - reset with bitval high
    apply_cycle(1'b1, 1'b1);
    apply_reset();
    check_crc(7'b0, "REQ_ASYNC_RESET reset_asserted_with_bitval");

    // Test [REQ_ENABLE_GATING] - disabled with bitval zero
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(1'b0, 1'b0);
    check_crc(expected_CRC, "REQ_ENABLE_GATING disabled_with_bitval_zero");

    // Test [REQ_ENABLE_GATING] - disabled with bitval one
    apply_cycle(1'b1, 1'b0);
    check_crc(expected_CRC, "REQ_ENABLE_GATING disabled_with_bitval_one");

    // Test [REQ_ENABLE_GATING] - disabled with nonzero CRC
    // First create a nonzero CRC
    apply_cycle(1'b1, 1'b1);
    expected_CRC = 7'b0000001; // After first bit with MSB=0, inv=1, CRC[0]=1
    check_crc(expected_CRC, "REQ_ENABLE_GATING setup_nonzero_crc");
    // Now disable
    apply_cycle(1'b0, 1'b0);
    check_crc(expected_CRC, "REQ_ENABLE_GATING disabled_with_nonzero_crc");

    // Test [REQ_FEEDBACK_COMPUTATION] - feedback_when_msb_zero_bitval_zero
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(1'b0, 1'b1);
    // inv = 0 ^ 0 = 0, shift right: CRC[6]=0, CRC[5]=0, CRC[4]=0, CRC[3]=0^0=0, CRC[2]=0, CRC[1]=0, CRC[0]=0
    expected_CRC = 7'b0000000;
    check_crc(expected_CRC, "REQ_FEEDBACK_COMPUTATION feedback_when_msb_zero_bitval_zero");

    // Test [REQ_FEEDBACK_COMPUTATION] - feedback_when_msb_zero_bitval_one
    apply_reset();
    apply_cycle(1'b1, 1'b1);
    // inv = 1 ^ 0 = 1, shift right: CRC[6]=0, CRC[5]=0, CRC[4]=0, CRC[3]=0^1=1, CRC[2]=0, CRC[1]=0, CRC[0]=1
    expected_CRC = 7'b0001001;
    check_crc(expected_CRC, "REQ_FEEDBACK_COMPUTATION feedback_when_msb_zero_bitval_one");

    // Test [REQ_FEEDBACK_COMPUTATION] - feedback_when_msb_one_bitval_zero
    // Need to set MSB to 1 first
    apply_reset();
    // Apply bits to get MSB=1: 7 bits with last bit 1
    apply_cycle(1'b1, 1'b1); // CRC = 0001001
    apply_cycle(1'b0, 1'b1); // inv = 0^0=0, CRC = 0000100
    apply_cycle(1'b0, 1'b1); // inv = 0^0=0, CRC = 0000010
    apply_cycle(1'b0, 1'b1); // inv = 0^0=0, CRC = 0000001
    apply_cycle(1'b0, 1'b1); // inv = 0^0=0, CRC = 0000000
    apply_cycle(1'b0, 1'b1); // inv = 0^0=0, CRC = 0000000
    apply_cycle(1'b1, 1'b1); // inv = 1^0=1, CRC = 0001001
    // Now MSB=0, need to get MSB=1
    // Continue shifting
    apply_cycle(1'b0, 1'b1); // inv = 0^0=0, CRC = 0000100
    apply_cycle(1'b0, 1'b1); // inv = 0^0=0, CRC = 0000010
    apply_cycle(1'b0, 1'b1); // inv = 0^0=0, CRC = 0000001
    apply_cycle(1'b0, 1'b1); // inv = 0^0=0, CRC = 0000000
    apply_cycle(1'b0, 1'b1); // inv = 0^0=0, CRC = 0000000
    apply_cycle(1'b0, 1'b1); // inv = 0^0=0, CRC = 0000000
    apply_cycle(1'b1, 1'b1); // inv = 1^0=1, CRC = 0001001
    // This is getting complex, let's use a simpler approach: set MSB directly by shifting in 1s
    apply_reset();
    // Shift in 7 ones to get MSB=1
    repeat(7) begin
      apply_cycle(1'b1, 1'b1);
    end
    // Now CRC should have MSB=1
    // Let's compute expected: start 0000000
    // bit1: inv=1^0=1 -> 0001001
    // bit2: inv=1^0=1 -> 0010011
    // bit3: inv=1^0=1 -> 0100111
    // bit4: inv=1^0=1 -> 1001111
    // bit5: inv=1^1=0 -> 0100111
    // bit6: inv=1^0=1 -> 1001111
    // bit7: inv=1^1=0 -> 0100111
    expected_CRC = 7'b0100111;
    check_crc(expected_CRC, "REQ_FEEDBACK_COMPUTATION setup_msb_one");
    
    // Now test feedback_when_msb_one_bitval_zero
    apply_cycle(1'b0, 1'b1);
    // inv = 0 ^ 1 = 1, shift right: CRC[6]=0, CRC[5]=1, CRC[4]=0, CRC[3]=0^1=1, CRC[2]=0, CRC[1]=1, CRC[0]=1
    expected_CRC = 7'b0101011;
    check_crc(expected_CRC, "REQ_FEEDBACK_COMPUTATION feedback_when_msb_one_bitval_zero");

    // Test [REQ_FEEDBACK_COMPUTATION] - feedback_when_msb_one_bitval_one
    apply_cycle(1'b1, 1'b1);
    // inv = 1 ^ 1 = 0, shift right: CRC[6]=0, CRC[5]=1, CRC[4]=0, CRC[3]=1^0=1, CRC[2]=0, CRC[1]=1, CRC[0]=0
    expected_CRC = 7'b0101010;
    check_crc(expected_CRC, "REQ_FEEDBACK_COMPUTATION feedback_when_msb_one_bitval_one");

    // Test [REQ_SHIFT_OPERATION] - enabled_shift_with_bitval_zero
    apply_reset();
    expected_CRC = 7'b0;
    apply_cycle(1'b0, 1'b1);
    expected_CRC = 7'b0000000;
    check_crc(expected_CRC, "REQ_SHIFT_OPERATION enabled_shift_with_bitval_zero");

    // Test [REQ_SHIFT_OPERATION] - enabled_shift_with_bitval_one
    apply_reset();
    apply_cycle(1'b1, 1'b1);
    expected_CRC = 7'b0001001;
    check_crc(expected_CRC, "REQ_SHIFT_OPERATION enabled_shift_with_bitval_one");

    // Test [REQ_SHIFT_OPERATION] - enabled_shift_with_crc_msb_set
    // Set MSB to 1
    apply_reset();
    repeat(7) apply_cycle(1'b1, 1'b1);
    expected_CRC = 7'b0100111;
    check_crc(expected_CRC, "REQ_SHIFT_OPERATION setup_msb_set");
    apply_cycle(1'b0, 1'b1);
    expected_CRC = 7'b0101011;
    check_crc(expected_CRC, "REQ_SHIFT_OPERATION enabled_shift_with_crc_msb_set");

    // Test [REQ_XOR_FEEDBACK_UPDATE] - enabled_feedback_zero
    apply_reset();
    apply_cycle(1'b0, 1'b1);
    expected_CRC = 7'b0000000;
    check_crc(expected_CRC, "REQ_XOR_FEEDBACK_UPDATE enabled_feedback_zero");

    // Test [REQ_XOR_FEEDBACK_UPDATE] - enabled_feedback_one
    apply_reset();
    apply_cycle(1'b1, 1'b1);
    expected_CRC = 7'b0001001;
    check_crc(expected_CRC, "REQ_XOR_FEEDBACK_UPDATE enabled_feedback_one");

    // Test [REQ_XOR_FEEDBACK_UPDATE] - enabled_feedback_one_from_msb
    // Set MSB to 1, then bitval=0
    apply_reset();
    repeat(7) apply_cycle(1'b1, 1'b1);
    expected_CRC = 7'b0100111;
    check_crc(expected_CRC, "REQ_XOR_FEEDBACK_UPDATE setup_msb_one");
    apply_cycle(1'b0, 1'b1);
    expected_CRC = 7'b0101011;
    check_crc(expected_CRC, "REQ_XOR_FEEDBACK_UPDATE enabled_feedback_one_from_msb");

    // Test [REQ_XOR_FEEDBACK_UPDATE] - enabled_feedback_zero_from_both_one
    // Set MSB to 1, then bitval=1
    apply_reset();
    repeat(7) apply_cycle(1'b1, 1'b1);
    expected_CRC = 7'b0100111;
    check_crc(expected_CRC, "REQ_XOR_FEEDBACK_UPDATE setup_both_one");
    apply_cycle(1'b1, 1'b1);
    expected_CRC = 7'b0101010;
    check_crc(expected_CRC, "REQ_XOR_FEEDBACK_UPDATE enabled_feedback_zero_from_both_one");

    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
