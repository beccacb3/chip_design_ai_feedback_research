`timescale 1ns/1ps

module tb_CRC_7;

  // DUT signals
  logic       BITVAL;
  logic       Enable;
  logic       CLK;
  logic       RST;
  logic [6:0] CRC;

  // Expected CRC value
  logic [6:0] expected_crc;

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
        $fatal(1, "[REQ_ASYNC_RESET] FAIL: CRC not reset to 0");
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
  task check_crc(input [6:0] expected, input string test_name);
    begin
      if (CRC !== expected) begin
        $fatal(1, "%s FAIL: Expected CRC = %07b, Actual CRC = %07b", test_name, expected, CRC);
      end
    end
  endtask

  // Task to compute expected CRC for one enabled cycle
  task compute_expected(input bit bitval);
    logic inv;
    logic [6:0] next_crc;
    begin
      inv = bitval ^ expected_crc[6];
      next_crc = expected_crc >> 1;
      next_crc[6] = 0;
      next_crc[3] = expected_crc[2] ^ inv;
      next_crc[0] = inv;
      expected_crc = next_crc;
    end
  endtask

  // Main test sequence
  initial begin
    // Initialize signals
    BITVAL = 0;
    Enable = 0;
    RST = 0;
    expected_crc = 7'b0;

    // Wait for initial stabilization
    @(negedge CLK);
    #1;

    // ============================================
    // [REQ_ASYNC_RESET] Tests
    // ============================================
    $display("Testing [REQ_ASYNC_RESET]...");

    // Test 1: Reset asserted with no enable
    apply_reset();
    $display("  Reset with no enable: PASSED");

    // Test 2: Reset asserted with enable high
    RST = 1;
    Enable = 1;
    BITVAL = 1;
    @(negedge CLK);
    #1;
    if (CRC !== 7'b0) begin
      $fatal(1, "[REQ_ASYNC_RESET] FAIL: Reset with enable high did not clear CRC");
    end
    RST = 0;
    @(negedge CLK);
    $display("  Reset with enable high: PASSED");

    // Test 3: Reset asserted with bitval high
    RST = 1;
    Enable = 0;
    BITVAL = 1;
    @(negedge CLK);
    #1;
    if (CRC !== 7'b0) begin
      $fatal(1, "[REQ_ASYNC_RESET] FAIL: Reset with bitval high did not clear CRC");
    end
    RST = 0;
    @(negedge CLK);
    $display("  Reset with bitval high: PASSED");

    // ============================================
    // [REQ_ENABLE_GATING] Tests
    // ============================================
    $display("Testing [REQ_ENABLE_GATING]...");

    // Test 1: Disabled with bitval zero
    apply_reset();
    expected_crc = 7'b0;
    apply_cycle(0, 0);
    check_crc(7'b0, "[REQ_ENABLE_GATING] Disabled with bitval zero");
    $display("  Disabled with bitval zero: PASSED");

    // Test 2: Disabled with bitval one
    apply_cycle(1, 0);
    check_crc(7'b0, "[REQ_ENABLE_GATING] Disabled with bitval one");
    $display("  Disabled with bitval one: PASSED");

    // Test 3: Disabled with nonzero CRC
    // First enable to get nonzero CRC
    apply_cycle(1, 1);
    compute_expected(1);
    check_crc(expected_crc, "[REQ_ENABLE_GATING] Setup nonzero CRC");
    // Now disable
    apply_cycle(0, 0);
    check_crc(expected_crc, "[REQ_ENABLE_GATING] Disabled with nonzero CRC");
    $display("  Disabled with nonzero CRC: PASSED");

    // ============================================
    // [REQ_FEEDBACK_COMPUTATION] Tests
    // ============================================
    $display("Testing [REQ_FEEDBACK_COMPUTATION]...");

    // Test 1: MSB=0, BITVAL=0 -> inv=0
    apply_reset();
    expected_crc = 7'b0;
    apply_cycle(0, 1);
    compute_expected(0);
    check_crc(expected_crc, "[REQ_FEEDBACK_COMPUTATION] MSB=0, BITVAL=0");
    $display("  MSB=0, BITVAL=0: PASSED");

    // Test 2: MSB=0, BITVAL=1 -> inv=1
    apply_reset();
    expected_crc = 7'b0;
    apply_cycle(1, 1);
    compute_expected(1);
    check_crc(expected_crc, "[REQ_FEEDBACK_COMPUTATION] MSB=0, BITVAL=1");
    $display("  MSB=0, BITVAL=1: PASSED");

    // Test 3: MSB=1, BITVAL=0 -> inv=1
    // Set MSB to 1 by shifting in ones
    apply_reset();
    expected_crc = 7'b0;
    apply_cycle(1, 1);
    compute_expected(1);
    apply_cycle(1, 1);
    compute_expected(1);
    apply_cycle(1, 1);
    compute_expected(1);
    apply_cycle(1, 1);
    compute_expected(1);
    apply_cycle(1, 1);
    compute_expected(1);
    apply_cycle(1, 1);
    compute_expected(1);
    apply_cycle(1, 1);
    compute_expected(1);
    // Now MSB should be 1
    if (expected_crc[6] !== 1'b1) begin
      $fatal(1, "[REQ_FEEDBACK_COMPUTATION] FAIL: Could not set MSB to 1");
    end
    apply_cycle(0, 1);
    compute_expected(0);
    check_crc(expected_crc, "[REQ_FEEDBACK_COMPUTATION] MSB=1, BITVAL=0");
    $display("  MSB=1, BITVAL=0: PASSED");

    // Test 4: MSB=1, BITVAL=1 -> inv=0
    apply_cycle(1, 1);
    compute_expected(1);
    check_crc(expected_crc, "[REQ_FEEDBACK_COMPUTATION] MSB=1, BITVAL=1");
    $display("  MSB=1, BITVAL=1: PASSED");

    // ============================================
    // [REQ_SHIFT_OPERATION] Tests
    // ============================================
    $display("Testing [REQ_SHIFT_OPERATION]...");

    // Test 1: Enabled shift with bitval zero
    apply_reset();
    expected_crc = 7'b0;
    apply_cycle(0, 1);
    compute_expected(0);
    check_crc(expected_crc, "[REQ_SHIFT_OPERATION] Enabled shift with bitval zero");
    $display("  Enabled shift with bitval zero: PASSED");

    // Test 2: Enabled shift with bitval one
    apply_cycle(1, 1);
    compute_expected(1);
    check_crc(expected_crc, "[REQ_SHIFT_OPERATION] Enabled shift with bitval one");
    $display("  Enabled shift with bitval one: PASSED");

    // Test 3: Enabled shift with CRC MSB set
    // Set MSB to 1
    apply_reset();
    expected_crc = 7'b0;
    repeat (7) begin
      apply_cycle(1, 1);
      compute_expected(1);
    end
    if (expected_crc[6] !== 1'b1) begin
      $fatal(1, "[REQ_SHIFT_OPERATION] FAIL: Could not set MSB to 1");
    end
    apply_cycle(0, 1);
    compute_expected(0);
    check_crc(expected_crc, "[REQ_SHIFT_OPERATION] Enabled shift with CRC MSB set");
    $display("  Enabled shift with CRC MSB set: PASSED");

    // ============================================
    // [REQ_XOR_FEEDBACK_UPDATE] Tests
    // ============================================
    $display("Testing [REQ_XOR_FEEDBACK_UPDATE]...");

    // Test 1: Enabled feedback zero (inv=0)
    apply_reset();
    expected_crc = 7'b0;
    apply_cycle(0, 1);
    compute_expected(0);
    check_crc(expected_crc, "[REQ_XOR_FEEDBACK_UPDATE] Enabled feedback zero");
    $display("  Enabled feedback zero: PASSED");

    // Test 2: Enabled feedback one (inv=1)
    apply_cycle(1, 1);
    compute_expected(1);
    check_crc(expected_crc, "[REQ_XOR_FEEDBACK_UPDATE] Enabled feedback one");
    $display("  Enabled feedback one: PASSED");

    // Test 3: Enabled feedback one from MSB (MSB=1, BITVAL=0)
    // Set MSB to 1
    apply_reset();
    expected_crc = 7'b0;
    repeat (7) begin
      apply_cycle(1, 1);
      compute_expected(1);
    end
    if (expected_crc[6] !== 1'b1) begin
      $fatal(1, "[REQ_XOR_FEEDBACK_UPDATE] FAIL: Could not set MSB to 1");
    end
    apply_cycle(0, 1);
    compute_expected(0);
    check_crc(expected_crc, "[REQ_XOR_FEEDBACK_UPDATE] Enabled feedback one from MSB");
    $display("  Enabled feedback one from MSB: PASSED");

    // Test 4: Enabled feedback zero from both one (MSB=1, BITVAL=1)
    apply_cycle(1, 1);
    compute_expected(1);
    check_crc(expected_crc, "[REQ_XOR_FEEDBACK_UPDATE] Enabled feedback zero from both one");
    $display("  Enabled feedback zero from both one: PASSED");

    // ============================================
    // Additional comprehensive test: Multiple cycles
    // ============================================
    $display("Testing comprehensive sequence...");
    apply_reset();
    expected_crc = 7'b0;
    // Process a known bit sequence
    logic [7:0] test_data = 8'b10110010;
    for (int i = 0; i < 8; i++) begin
      apply_cycle(test_data[i], 1);
      compute_expected(test_data[i]);
      check_crc(expected_crc, $sformatf("Comprehensive cycle %0d", i));
    end
    $display("  Comprehensive sequence: PASSED");

    // ============================================
    // All tests passed
    // ============================================
    $display("ALL TESTS PASSED");
    $finish;
  end

  // Timeout watchdog
  initial begin
    #1000;
    $fatal(1, "FAIL: Simulation timeout");
  end

endmodule
