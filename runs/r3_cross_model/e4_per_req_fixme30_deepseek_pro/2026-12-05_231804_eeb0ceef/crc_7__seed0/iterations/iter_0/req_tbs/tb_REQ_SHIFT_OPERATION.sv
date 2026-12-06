module tb_REQ_SHIFT_OPERATION;
  // No module ports

  // DUT interface signals
  reg        BITVAL;
  reg        Enable;
  reg        CLK;
  reg        RST;
  wire [6:0] CRC;

  // Instantiate the DUT
  CRC_7 dut (
    .BITVAL(BITVAL),
    .Enable(Enable),
    .CLK(CLK),
    .RST(RST),
    .CRC(CRC)
  );

  // Clock generation: 10 time units period
  always #5 CLK = ~CLK;

  // Task to apply reset and verify CRC is cleared
  task automatic apply_reset();
    begin
      RST = 1'b1;
      @(posedge CLK);
      // After reset, CRC should be 0
      if (CRC !== 7'b0000000) begin
        $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] After reset, CRC expected 7'b0000000, got %b", CRC);
      end
      RST = 1'b0;
      @(posedge CLK); // Allow one cycle for reset deassertion to take effect
    end
  endtask

  // Task to apply a single bit with Enable high and check CRC
  // expected_crc: the expected CRC value after this clock cycle
  task automatic apply_bit(input bit_val, input [6:0] expected_crc);
    begin
      BITVAL = bit_val;
      Enable = 1'b1;
      @(posedge CLK);
      // After posedge, DUT has updated CRC
      if (CRC !== expected_crc) begin
        $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] After applying bit %b, expected CRC %b, got %b",
               bit_val, expected_crc, CRC);
      end
    end
  endtask

  // Task to apply a bit with Enable low and verify CRC remains unchanged
  task automatic apply_bit_disabled(input bit_val, input [6:0] expected_crc);
    begin
      BITVAL = bit_val;
      Enable = 1'b0;
      @(posedge CLK);
      if (CRC !== expected_crc) begin
        $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] With Enable low, CRC changed. Expected %b, got %b",
               expected_crc, CRC);
      end
    end
  endtask

  // Function to compute the next CRC state based on the specification
  // The specification describes:
  //   inv = BITVAL ^ CRC[6]
  //   CRC is shifted right by one bit (toward higher indices? Actually "right shift" in
  //   typical bit ordering means shifting toward LSB, but the spec says "transfers bits
  //   toward higher bit indices", which implies a left shift. However, the description
  //   says "shifting the CRC register to the right by one bit" and then conditionally
  //   XORing specific bits. The RTL likely implements a standard LFSR where the MSB is
  //   shifted out and feedback is applied. We'll derive the expected behavior from the
  //   specification text:
  //   - inv = BITVAL ^ CRC[6]
  //   - CRC is shifted right by one bit (so CRC[5:0] become CRC[6:1]? No, right shift
  //     usually means toward LSB: CRC[6:1] become CRC[5:0] and a new bit enters at MSB.
  //     But the spec says "transfers bits toward higher bit indices", which is a left
  //     shift. This is ambiguous. Let's assume the standard CRC shift register where
  //     the MSB is shifted out and the register shifts toward the MSB (i.e., left shift).
  //     Actually, many CRC implementations shift toward the MSB, with feedback into the
  //     LSB. The spec says "shifting the CRC register to the right by one bit" and
  //     "conditionally XORing specific bits of the CRC register with the inv signal,
  //     particularly at CRC[3]". This suggests that after a right shift, CRC[3] is XORed
  //     with inv. A right shift means CRC[6] becomes CRC[5], CRC[5] becomes CRC[4], etc.,
  //     and a new bit enters at CRC[6]? No, right shift usually means the register
  //     contents move to lower indices, and a new bit enters at the highest index.
  //     Let's interpret "right shift" as: new_CRC[6] = inv, new_CRC[5] = old_CRC[6],
  //     new_CRC[4] = old_CRC[5], new_CRC[3] = old_CRC[4] ^ inv, new_CRC[2] = old_CRC[3],
  //     new_CRC[1] = old_CRC[2], new_CRC[0] = old_CRC[1]. This matches a typical 7-bit
  //     CRC with polynomial x^7 + x^3 + 1 (or similar). The spec mentions XOR at CRC[3].
  //     We'll implement this expected behavior.
  function automatic [6:0] next_crc(input [6:0] current_crc, input bit_val);
    reg inv;
    reg [6:0] shifted;
    begin
      inv = bit_val ^ current_crc[6];
      // Right shift: bits move to lower indices, new bit at MSB
      shifted = {inv, current_crc[6:1]};
      // XOR inv at bit 3
      next_crc = shifted;
      next_crc[3] = shifted[3] ^ inv;
    end
  endfunction

  // Main test sequence
  initial begin
    // Initialize signals
    CLK = 0;
    RST = 0;
    BITVAL = 0;
    Enable = 0;

    // Apply reset to start from known state
    apply_reset();

    // Test scenario: enabled_shift_with_bitval_zero
    // Start with CRC = 0, apply BITVAL=0, Enable=1
    // Expected: inv = 0 ^ 0 = 0; shifted = {0, 6'b000000} = 7'b0000000; CRC[3] = 0 ^ 0 = 0; CRC = 0
    apply_bit(1'b0, 7'b0000000);

    // Test scenario: enabled_shift_with_bitval_one
    // Apply BITVAL=1, Enable=1, current CRC=0
    // inv = 1 ^ 0 = 1; shifted = {1, 6'b000000} = 7'b1000000; CRC[3] = 0 ^ 1 = 1; CRC = 7'b1001000
    apply_bit(1'b1, 7'b1001000);

    // Test scenario: enabled_shift_with_crc_msb_set
    // We need CRC[6] = 1. Current CRC is 7'b1001000, so MSB is 1.
    // Apply BITVAL=0, Enable=1
    // inv = 0 ^ 1 = 1; shifted = {1, 7'b1001000[6:1]} = {1, 6'b100100} = 7'b1100100;
    // CRC[3] = shifted[3] ^ inv = 0 ^ 1 = 1; CRC = 7'b1101100
    apply_bit(1'b0, 7'b1101100);

    // Additional checks: apply more bits to exercise shift and feedback
    // Current CRC = 7'b1101100, MSB=1
    // Apply BITVAL=1, Enable=1
    // inv = 1 ^ 1 = 0; shifted = {0, 7'b1101100[6:1]} = {0, 6'b110110} = 7'b0110110;
    // CRC[3] = shifted[3] ^ inv = 1 ^ 0 = 1; CRC = 7'b0110110
    apply_bit(1'b1, 7'b0110110);

    // Apply BITVAL=0, Enable=1, current CRC=7'b0110110, MSB=0
    // inv = 0 ^ 0 = 0; shifted = {0, 7'b0110110[6:1]} = {0, 6'b011011} = 7'b0011011;
    // CRC[3] = shifted[3] ^ inv = 1 ^ 0 = 1; CRC = 7'b0011011
    apply_bit(1'b0, 7'b0011011);

    // Test Enable low: CRC should not change
    // Current CRC = 7'b0011011
    apply_bit_disabled(1'b1, 7'b0011011);
    apply_bit_disabled(1'b0, 7'b0011011);

    // Test reset while enabled
    // Set some non-zero state
    apply_bit(1'b1, next_crc(7'b0011011, 1'b1)); // Just to change state
    // Now apply reset
    RST = 1'b1;
    @(posedge CLK);
    if (CRC !== 7'b0000000) begin
      $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] After asynchronous reset, CRC expected 7'b0000000, got %b", CRC);
    end
    RST = 1'b0;
    @(posedge CLK);

    // Test that after reset, shift works again
    apply_bit(1'b1, 7'b1001000); // Same as first bit=1 after reset

    // All checks passed
    $display("PASS: [REQ_SHIFT_OPERATION]");
    $finish;
  end

endmodule
