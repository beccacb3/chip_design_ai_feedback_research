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

  // Function to compute the next CRC state based on the specification
  // The specification describes:
  //   inv = BITVAL ^ CRC[6]
  //   CRC is shifted right by one bit (bits move toward higher indices, i.e., toward MSB)
  //   Right shift toward higher indices means:
  //     new_CRC[6] = old_CRC[5]
  //     new_CRC[5] = old_CRC[4]
  //     new_CRC[4] = old_CRC[3]
  //     new_CRC[3] = old_CRC[2] ^ inv
  //     new_CRC[2] = old_CRC[1]
  //     new_CRC[1] = old_CRC[0]
  //     new_CRC[0] = inv
  function automatic [6:0] next_crc(input [6:0] current_crc, input bit_val);
    reg inv;
    reg [6:0] shifted;
    begin
      inv = bit_val ^ current_crc[6];
      // Right shift toward higher indices: bits move from lower to higher positions
      // LSB gets inv, all other bits shift up by one
      shifted = {current_crc[5:0], inv};
      // XOR inv at bit 3
      next_crc = shifted;
      next_crc[3] = shifted[3] ^ inv;
    end
  endfunction

  // Task to apply reset asynchronously and verify CRC is cleared
  task automatic apply_reset();
    begin
      // Assert reset asynchronously
      RST = 1'b1;
      // Wait a small amount of time for reset to propagate (asynchronous)
      #1;
      // Check that CRC is cleared while reset is active
      if (CRC !== 7'b0000000) begin
        $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] After reset asserted, CRC expected 7'b0000000, got %b", CRC);
      end
      // Deassert reset away from clock edge to avoid races
      RST = 1'b0;
      // Wait for one clock cycle with Enable low to stabilize after reset
      Enable = 1'b0;
      BITVAL = 1'b0;
      @(posedge CLK);
      // After reset deassertion and one clock, CRC should still be 0
      if (CRC !== 7'b0000000) begin
        $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] After reset deasserted, CRC expected 7'b0000000, got %b", CRC);
      end
    end
  endtask

  // Task to apply a single bit with Enable high and check CRC
  // expected_crc: the expected CRC value after this clock cycle
  task automatic apply_bit(input bit_val, input [6:0] expected_crc);
    begin
      // Drive stimulus before the clock edge to avoid races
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
    // inv = 0 ^ 0 = 0; shifted = {6'b000000, 0} = 7'b0000000; CRC[3] = 0 ^ 0 = 0; CRC = 0
    apply_bit(1'b0, 7'b0000000);

    // Test scenario: enabled_shift_with_bitval_one
    // Apply BITVAL=1, Enable=1, current CRC=0
    // inv = 1 ^ 0 = 1; shifted = {6'b000000, 1} = 7'b0000001; CRC[3] = 0 ^ 1 = 1; CRC = 7'b0001001
    apply_bit(1'b1, 7'b0001001);

    // Test scenario: enabled_shift_with_crc_msb_set
    // We need CRC[6] = 1. Current CRC is 7'b0001001, MSB is 0.
    // Apply more bits to get MSB set.
    // Current CRC = 7'b0001001
    // Apply BITVAL=1: inv = 1 ^ 0 = 1; shifted = {6'b001001, 1} = 7'b0010011; CRC[3] = 0 ^ 1 = 1; CRC = 7'b0011011
    apply_bit(1'b1, 7'b0011011);
    // Current CRC = 7'b0011011
    // Apply BITVAL=1: inv = 1 ^ 0 = 1; shifted = {6'b011011, 1} = 7'b0110111; CRC[3] = 0 ^ 1 = 1; CRC = 7'b0111111
    apply_bit(1'b1, 7'b0111111);
    // Current CRC = 7'b0111111
    // Apply BITVAL=1: inv = 1 ^ 0 = 1; shifted = {6'b111111, 1} = 7'b1111111; CRC[3] = 1 ^ 1 = 0; CRC = 7'b1101111
    apply_bit(1'b1, 7'b1101111);
    // Current CRC = 7'b1101111, MSB=1
    // Now test with MSB set: apply BITVAL=0
    // inv = 0 ^ 1 = 1; shifted = {6'b101111, 1} = 7'b1011111; CRC[3] = 1 ^ 1 = 0; CRC = 7'b1001111
    apply_bit(1'b0, 7'b1001111);

    // Additional checks: apply more bits to exercise shift and feedback
    // Current CRC = 7'b1001111, MSB=1
    // Apply BITVAL=1, Enable=1
    // inv = 1 ^ 1 = 0; shifted = {6'b001111, 0} = 7'b0011110; CRC[3] = 1 ^ 0 = 1; CRC = 7'b0011110
    apply_bit(1'b1, 7'b0011110);

    // Apply BITVAL=0, Enable=1, current CRC=7'b0011110, MSB=0
    // inv = 0 ^ 0 = 0; shifted = {6'b011110, 0} = 7'b0111100; CRC[3] = 1 ^ 0 = 1; CRC = 7'b0111100
    apply_bit(1'b0, 7'b0111100);

    // Test Enable low: CRC should not change
    // Current CRC = 7'b0111100
    apply_bit_disabled(1'b1, 7'b0111100);
    apply_bit_disabled(1'b0, 7'b0111100);

    // Test reset while enabled
    // Set some non-zero state first
    apply_bit(1'b1, next_crc(7'b0111100, 1'b1));
    // Now apply reset asynchronously
    RST = 1'b1;
    #1; // Allow asynchronous reset to propagate
    if (CRC !== 7'b0000000) begin
      $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] After asynchronous reset, CRC expected 7'b0000000, got %b", CRC);
    end
    RST = 1'b0;
    // Wait one clock with Enable low to stabilize
    Enable = 1'b0;
    BITVAL = 1'b0;
    @(posedge CLK);

    // Test that after reset, shift works again
    apply_bit(1'b1, 7'b0001001); // Same as first bit=1 after reset

    // All checks passed
    $display("PASS: [REQ_SHIFT_OPERATION]");
    $finish;
  end

endmodule
