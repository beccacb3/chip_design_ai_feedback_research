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
    .BITVAL (BITVAL),
    .Enable (Enable),
    .CLK    (CLK),
    .RST    (RST),
    .CRC    (CRC)
  );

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

  // Task to process one bit
  task process_bit(input bit bit_val, input bit enable);
    begin
      BITVAL = bit_val;
      Enable = enable;
      @(negedge CLK);
    end
  endtask

  // Task to check CRC value
  task check_crc(input logic [6:0] expected, input string test_name);
    begin
      @(negedge CLK);
      if (CRC !== expected) begin
        $fatal(1, "FAIL: %s - Expected CRC = %07b, Actual CRC = %07b", test_name, expected, CRC);
      end
    end
  endtask

  // Task to compute expected CRC for one bit
  // Based on specification: shift right, set MSB to inv, XOR bit 3 with inv
  task update_expected(input bit bit_val);
    logic inv;
    logic [6:0] temp_crc;
    begin
      inv = bit_val ^ expected_CRC[6];
      // Shift right first
      temp_crc = expected_CRC >> 1;
      // Set MSB to inv
      temp_crc[6] = inv;
      // XOR bit 3 with inv after shifting
      if (inv) begin
        temp_crc[3] = temp_crc[3] ^ 1;
      end
      expected_CRC = temp_crc;
    end
  endtask

  // Main test sequence
  initial begin
    // Initialize signals
    BITVAL = 0;
    Enable = 0;
    RST = 0;
    expected_CRC = 7'b0;

    // Test 1: Reset behavior
    apply_reset();
    check_crc(7'b0, "Reset test");

    // Test 2: Process single bit with Enable=1
    apply_reset();
    expected_CRC = 7'b0;
    process_bit(1'b1, 1'b1);
    update_expected(1'b1);
    check_crc(expected_CRC, "Single bit 1");

    // Test 3: Process multiple bits
    apply_reset();
    expected_CRC = 7'b0;
    process_bit(1'b1, 1'b1);
    update_expected(1'b1);
    process_bit(1'b0, 1'b1);
    update_expected(1'b0);
    process_bit(1'b1, 1'b1);
    update_expected(1'b1);
    check_crc(expected_CRC, "Multiple bits");

    // Test 4: Enable=0 should not change CRC
    apply_reset();
    expected_CRC = 7'b0;
    process_bit(1'b1, 1'b1);
    update_expected(1'b1);
    check_crc(expected_CRC, "Enable high first bit");
    process_bit(1'b1, 1'b0); // Enable low
    check_crc(expected_CRC, "Enable low no change");

    // Test 5: Reset during operation
    apply_reset();
    expected_CRC = 7'b0;
    process_bit(1'b1, 1'b1);
    update_expected(1'b1);
    check_crc(expected_CRC, "Before reset");
    RST = 1;
    @(negedge CLK);
    RST = 0;
    expected_CRC = 7'b0;
    check_crc(expected_CRC, "Reset during operation");

    // Test 6: All ones sequence
    apply_reset();
    expected_CRC = 7'b0;
    for (int i = 0; i < 7; i++) begin
      process_bit(1'b1, 1'b1);
      update_expected(1'b1);
    end
    check_crc(expected_CRC, "All ones 7 bits");

    // Test 7: All zeros sequence
    apply_reset();
    expected_CRC = 7'b0;
    for (int i = 0; i < 7; i++) begin
      process_bit(1'b0, 1'b1);
      update_expected(1'b0);
    end
    check_crc(expected_CRC, "All zeros 7 bits");

    // Test 8: Alternating pattern
    apply_reset();
    expected_CRC = 7'b0;
    for (int i = 0; i < 8; i++) begin
      process_bit(i % 2, 1'b1);
      update_expected(i % 2);
    end
    check_crc(expected_CRC, "Alternating pattern");

    // Test 9: Long sequence to check overflow behavior
    apply_reset();
    expected_CRC = 7'b0;
    for (int i = 0; i < 20; i++) begin
      process_bit(i[0], 1'b1);
      update_expected(i[0]);
    end
    check_crc(expected_CRC, "Long sequence");

    // Test 10: Enable toggling
    apply_reset();
    expected_CRC = 7'b0;
    process_bit(1'b1, 1'b1);
    update_expected(1'b1);
    process_bit(1'b0, 1'b0); // Disabled
    process_bit(1'b1, 1'b1);
    update_expected(1'b1);
    check_crc(expected_CRC, "Enable toggling");

    // Test 11: Reset asynchronously
    apply_reset();
    expected_CRC = 7'b0;
    process_bit(1'b1, 1'b1);
    update_expected(1'b1);
    // Assert reset asynchronously
    RST = 1;
    #1; // Small delay to ensure async reset
    RST = 0;
    expected_CRC = 7'b0;
    check_crc(expected_CRC, "Async reset");

    // Test 12: Check CRC after reset with Enable high
    apply_reset();
    expected_CRC = 7'b0;
    process_bit(1'b1, 1'b1);
    update_expected(1'b1);
    check_crc(expected_CRC, "After reset with enable");

    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
  end

  // Monitor for unexpected changes
  always @(posedge CLK) begin
    if (RST) begin
      if (CRC !== 7'b0) begin
        $fatal(1, "FAIL: CRC not reset during reset");
      end
    end
  end

endmodule
