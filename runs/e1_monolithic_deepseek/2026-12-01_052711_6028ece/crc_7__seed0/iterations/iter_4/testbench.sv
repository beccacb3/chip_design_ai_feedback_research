`timescale 1ns/1ps

module tb_CRC_7;

  // DUT signals
  reg BITVAL;
  reg Enable;
  reg CLK;
  reg RST;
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
  task apply_reset;
    begin
      RST = 1;
      BITVAL = 0;
      Enable = 0;
      @(negedge CLK);
      RST = 0;
      @(negedge CLK);
    end
  endtask

  // Task to check CRC value
  task check_crc(input [6:0] expected, input string test_name);
    begin
      @(negedge CLK);
      if (CRC !== expected) begin
        $display("FAIL: %s - Expected CRC = %07b, Actual CRC = %07b", test_name, expected, CRC);
        $fatal(1, "FAIL: %s", test_name);
      end
    end
  endtask

  // Task to process one bit
  task process_bit(input bit_val, input enable);
    begin
      @(negedge CLK);
      BITVAL = bit_val;
      Enable = enable;
      @(posedge CLK);
      #1;
    end
  endtask

  // Task to compute expected CRC for one bit (right-shift implementation)
  function [6:0] compute_expected_crc(input [6:0] current_crc, input bit_val);
    reg inv;
    reg [6:0] next_crc;
    begin
      inv = bit_val ^ current_crc[6];
      next_crc = current_crc >> 1;
      if (inv) begin
        next_crc[3] = next_crc[3] ^ 1;
        next_crc[0] = next_crc[0] ^ 1;  // Additional XOR at bit 0
      end
      compute_expected_crc = next_crc;
    end
  endfunction

  // Main test sequence
  initial begin
    reg bit_val;
    reg enable_val;
    
    // Initialize signals
    BITVAL = 0;
    Enable = 0;
    RST = 0;
    expected_CRC = 7'b0000000;

    // Test 1: Reset behavior
    apply_reset();
    check_crc(7'b0000000, "Reset test");

    // Test 2: Single bit with Enable=1
    apply_reset();
    expected_CRC = 7'b0000000;
    process_bit(1'b1, 1'b1);
    expected_CRC = compute_expected_crc(expected_CRC, 1'b1);
    check_crc(expected_CRC, "Single bit 1 test");

    // Test 3: Single bit with Enable=0 (should not change)
    apply_reset();
    expected_CRC = 7'b0000000;
    process_bit(1'b1, 1'b0);
    check_crc(7'b0000000, "Enable=0 no change test");

    // Test 4: Multiple bits sequence
    apply_reset();
    expected_CRC = 7'b0000000;
    process_bit(1'b1, 1'b1);
    expected_CRC = compute_expected_crc(expected_CRC, 1'b1);
    process_bit(1'b0, 1'b1);
    expected_CRC = compute_expected_crc(expected_CRC, 1'b0);
    process_bit(1'b1, 1'b1);
    expected_CRC = compute_expected_crc(expected_CRC, 1'b1);
    process_bit(1'b1, 1'b1);
    expected_CRC = compute_expected_crc(expected_CRC, 1'b1);
    check_crc(expected_CRC, "Multiple bits test");

    // Test 5: Reset during operation
    apply_reset();
    expected_CRC = 7'b0000000;
    process_bit(1'b1, 1'b1);
    expected_CRC = compute_expected_crc(expected_CRC, 1'b1);
    process_bit(1'b0, 1'b1);
    expected_CRC = compute_expected_crc(expected_CRC, 1'b0);
    // Apply reset
    RST = 1;
    @(negedge CLK);
    RST = 0;
    expected_CRC = 7'b0000000;
    check_crc(7'b0000000, "Reset during operation test");

    // Test 6: Enable toggling
    apply_reset();
    expected_CRC = 7'b0000000;
    process_bit(1'b1, 1'b1);
    expected_CRC = compute_expected_crc(expected_CRC, 1'b1);
    process_bit(1'b1, 1'b0); // Disabled, should not change
    check_crc(expected_CRC, "Enable toggle test");
    process_bit(1'b0, 1'b1);
    expected_CRC = compute_expected_crc(expected_CRC, 1'b0);
    check_crc(expected_CRC, "Enable re-enabled test");

    // Test 7: All ones sequence
    apply_reset();
    expected_CRC = 7'b0000000;
    for (int i = 0; i < 7; i++) begin
      process_bit(1'b1, 1'b1);
      expected_CRC = compute_expected_crc(expected_CRC, 1'b1);
    end
    check_crc(expected_CRC, "All ones test");

    // Test 8: All zeros sequence
    apply_reset();
    expected_CRC = 7'b0000000;
    for (int i = 0; i < 7; i++) begin
      process_bit(1'b0, 1'b1);
      expected_CRC = compute_expected_crc(expected_CRC, 1'b0);
    end
    check_crc(expected_CRC, "All zeros test");

    // Test 9: Alternating bits
    apply_reset();
    expected_CRC = 7'b0000000;
    for (int i = 0; i < 8; i++) begin
      process_bit(i % 2, 1'b1);
      expected_CRC = compute_expected_crc(expected_CRC, i % 2);
    end
    check_crc(expected_CRC, "Alternating bits test");

    // Test 10: Long sequence with random pattern
    apply_reset();
    expected_CRC = 7'b0000000;
    for (int i = 0; i < 20; i++) begin
      bit_val = $random % 2;
      process_bit(bit_val, 1'b1);
      expected_CRC = compute_expected_crc(expected_CRC, bit_val);
    end
    check_crc(expected_CRC, "Random sequence test");

    // Test 11: Enable=0 with reset
    apply_reset();
    expected_CRC = 7'b0000000;
    process_bit(1'b1, 1'b0);
    check_crc(7'b0000000, "Enable=0 with reset test");

    // Test 12: Reset while Enable=1
    apply_reset();
    expected_CRC = 7'b0000000;
    process_bit(1'b1, 1'b1);
    expected_CRC = compute_expected_crc(expected_CRC, 1'b1);
    RST = 1;
    @(negedge CLK);
    RST = 0;
    expected_CRC = 7'b0000000;
    check_crc(7'b0000000, "Reset while Enable=1 test");

    // Test 13: Continuous operation with enable toggling
    apply_reset();
    expected_CRC = 7'b0000000;
    for (int i = 0; i < 10; i++) begin
      bit_val = $random % 2;
      enable_val = (i % 3 == 0) ? 1'b0 : 1'b1;
      process_bit(bit_val, enable_val);
      if (enable_val) begin
        expected_CRC = compute_expected_crc(expected_CRC, bit_val);
      end
    end
    check_crc(expected_CRC, "Continuous operation with enable toggling test");

    // Test 14: Verify CRC after reset without any processing
    apply_reset();
    check_crc(7'b0000000, "CRC after reset test");

    // Test 15: Edge case - Enable=1, BITVAL=0, CRC=0
    apply_reset();
    expected_CRC = 7'b0000000;
    process_bit(1'b0, 1'b1);
    expected_CRC = compute_expected_crc(expected_CRC, 1'b0);
    check_crc(expected_CRC, "Zero bit with zero CRC test");

    // Test 16: Edge case - Enable=1, BITVAL=1, CRC=0
    apply_reset();
    expected_CRC = 7'b0000000;
    process_bit(1'b1, 1'b1);
    expected_CRC = compute_expected_crc(expected_CRC, 1'b1);
    check_crc(expected_CRC, "One bit with zero CRC test");

    // Test 17: Edge case - Enable=1, BITVAL=0, CRC=all ones
    apply_reset();
    expected_CRC = 7'b0000000;
    for (int i = 0; i < 7; i++) begin
      process_bit(1'b1, 1'b1);
      expected_CRC = compute_expected_crc(expected_CRC, 1'b1);
    end
    process_bit(1'b0, 1'b1);
    expected_CRC = compute_expected_crc(expected_CRC, 1'b0);
    check_crc(expected_CRC, "Zero bit with all ones CRC test");

    // Test 18: Edge case - Enable=1, BITVAL=1, CRC=all ones
    apply_reset();
    expected_CRC = 7'b0000000;
    for (int i = 0; i < 7; i++) begin
      process_bit(1'b1, 1'b1);
      expected_CRC = compute_expected_crc(expected_CRC, 1'b1);
    end
    process_bit(1'b1, 1'b1);
    expected_CRC = compute_expected_crc(expected_CRC, 1'b1);
    check_crc(expected_CRC, "One bit with all ones CRC test");

    // Test 19: Verify no change when Enable=0 for multiple cycles
    apply_reset();
    expected_CRC = 7'b0000000;
    process_bit(1'b1, 1'b1);
    expected_CRC = compute_expected_crc(expected_CRC, 1'b1);
    for (int i = 0; i < 5; i++) begin
      process_bit(1'b1, 1'b0);
    end
    check_crc(expected_CRC, "No change with Enable=0 for multiple cycles test");

    // Test 20: Reset asynchronously
    apply_reset();
    expected_CRC = 7'b0000000;
    process_bit(1'b1, 1'b1);
    expected_CRC = compute_expected_crc(expected_CRC, 1'b1);
    // Apply reset asynchronously (not aligned to clock)
    RST = 1;
    #3;
    RST = 0;
    @(negedge CLK);
    expected_CRC = 7'b0000000;
    check_crc(7'b0000000, "Asynchronous reset test");

    $display("ALL TESTS PASSED");
    $finish;
  end

  // Monitor for unexpected changes - sample at negedge to avoid race
  always @(negedge CLK) begin
    if (!RST && Enable && (CRC !== expected_CRC)) begin
      $display("FAIL: Unexpected CRC change at time %0t", $time);
      $fatal(1, "FAIL: Unexpected CRC change");
    end
  end

endmodule
