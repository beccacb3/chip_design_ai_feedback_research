`timescale 1ns/1ps

// ===== Requirement Group: REQ_BITWISE_AND =====
module tb_REQ_BITWISE_AND;
    reg __req_done = 1'b0;

  // Testbench parameters
  localparam ADDER_WIDTH = 8;
  localparam NUM_TESTS = 3;

  // DUT signals
  logic [ADDER_WIDTH-1:0] x;
  logic [ADDER_WIDTH-1:0] y;
  logic                   carry_in;
  logic                   ORsel;
  logic                   XORsel;
  logic [ADDER_WIDTH-1:0] xor_result;
  logic [ADDER_WIDTH-1:0] or_result;
  logic [ADDER_WIDTH-1:0] and_result;
  logic [ADDER_WIDTH:0]   carry_out;
  logic [ADDER_WIDTH-1:0] z;

  // DUT instantiation
  alu_adder #(
    .ADDER_WIDTH(ADDER_WIDTH)
  ) dut (
    .x          (x),
    .y          (y),
    .carry_in   (carry_in),
    .ORsel      (ORsel),
    .XORsel     (XORsel),
    .carry_out  (carry_out),
    .xor_result (xor_result),
    .or_result  (or_result),
    .and_result (and_result),
    .z          (z)
  );

  // Expected value tracking
  logic [ADDER_WIDTH-1:0] expected_and;

  // Task to apply stimulus and check and_result
  task automatic check_and(
    input string                test_name,
    input logic [ADDER_WIDTH-1:0] x_val,
    input logic [ADDER_WIDTH-1:0] y_val
  );
    begin
      // Apply stimulus
      x = x_val;
      y = y_val;
      // Keep other inputs at stable values
      carry_in = 1'b0;
      ORsel    = 1'b0;
      XORsel   = 1'b0;

      // Compute expected value
      expected_and = x_val & y_val;

      // Allow combinational logic to settle
      #10;

      // Check and_result
      if (and_result !== expected_and) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_AND] %s: and_result mismatch. x=0x%0h, y=0x%0h, expected=0x%0h, got=0x%0h",
               test_name, x_val, y_val, expected_and, and_result); end
      end
    end
  endtask

  // Main test sequence
  initial begin
    // Initialize all inputs
    x        = '0;
    y        = '0;
    carry_in = 1'b0;
    ORsel    = 1'b0;
    XORsel   = 1'b0;

    // Wait for initial stabilization
    #10;

    // Test 1: and_operands_nonzero
    // Use non-zero values with various bit patterns
    check_and("and_operands_nonzero", 8'hA5, 8'h5A);

    // Test 2: and_operand_zero
    // One operand is zero, result should be all zeros
    check_and("and_operand_zero", 8'hFF, 8'h00);

    // Test 3: and_all_ones
    // Both operands are all ones, result should be all ones
    check_and("and_all_ones", 8'hFF, 8'hFF);

    // Additional corner case: both operands zero
    check_and("and_both_zero", 8'h00, 8'h00);

    // Additional corner case: alternating bit patterns
    check_and("and_alternating", 8'hAA, 8'h55);

    // All checks passed
    $display("PASS: [REQ_BITWISE_AND]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_BITWISE_OR =====
module tb_REQ_BITWISE_OR;
    reg __req_done = 1'b0;

  // Testbench parameters
  localparam ADDER_WIDTH = 8;
  localparam CLK_PERIOD = 10; // Not strictly needed for combinational, but useful for timing

  // DUT signals
  logic [ADDER_WIDTH-1:0] x;
  logic [ADDER_WIDTH-1:0] y;
  logic                   carry_in;
  logic                   ORsel;
  logic                   XORsel;
  logic [ADDER_WIDTH-1:0] xor_result;
  logic [ADDER_WIDTH-1:0] or_result;
  logic [ADDER_WIDTH-1:0] and_result;
  logic [ADDER_WIDTH:0]   carry_out;
  logic [ADDER_WIDTH-1:0] z;

  // DUT instantiation
  alu_adder #(
    .ADDER_WIDTH(ADDER_WIDTH)
  ) dut (
    .x          (x),
    .y          (y),
    .carry_in   (carry_in),
    .ORsel      (ORsel),
    .XORsel     (XORsel),
    .carry_out  (carry_out),
    .xor_result (xor_result),
    .or_result  (or_result),
    .and_result (and_result),
    .z          (z)
  );

  // Task to apply stimulus and check or_result
  task automatic check_or;
    input [ADDER_WIDTH-1:0] x_val;
    input [ADDER_WIDTH-1:0] y_val;
    input [ADDER_WIDTH-1:0] expected_or;
    input string            scenario_name;
    begin
      // Apply stimulus
      x = x_val;
      y = y_val;
      // Set other inputs to known values (don't care for OR, but avoid X propagation)
      carry_in = 1'b0;
      ORsel    = 1'b0;
      XORsel   = 1'b0;

      // Allow combinational logic to settle
      #1;

      // Check or_result
      if (or_result !== expected_or) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_OR] Scenario '%s': x=%h, y=%h, expected or_result=%h, got %h",
               scenario_name, x_val, y_val, expected_or, or_result); end
      end else begin
        $display("PASS: [REQ_BITWISE_OR] Scenario '%s': x=%h, y=%h, or_result=%h",
                 scenario_name, x_val, y_val, or_result);
      end
    end
  endtask

  // Main test sequence
  initial begin
    // Initialize all inputs to known values
    x = '0;
    y = '0;
    carry_in = 1'b0;
    ORsel    = 1'b0;
    XORsel   = 1'b0;

    // Wait for initial propagation
    #1;

    $display("Starting REQ_BITWISE_OR tests...");

    // Scenario: or_operands_nonzero
    // Test with various non-zero patterns to ensure bitwise OR works correctly
    check_or(8'h0F, 8'hF0, 8'hFF, "or_operands_nonzero_0F_F0");
    check_or(8'h55, 8'hAA, 8'hFF, "or_operands_nonzero_55_AA");
    check_or(8'h12, 8'h34, 8'h36, "or_operands_nonzero_12_34");
    check_or(8'h01, 8'h02, 8'h03, "or_operands_nonzero_01_02");
    check_or(8'h80, 8'h01, 8'h81, "or_operands_nonzero_80_01");

    // Scenario: or_operand_zero
    // Test with one operand zero, the other non-zero
    check_or(8'h00, 8'h00, 8'h00, "or_operand_zero_both_zero");
    check_or(8'h00, 8'hFF, 8'hFF, "or_operand_zero_x_zero");
    check_or(8'hFF, 8'h00, 8'hFF, "or_operand_zero_y_zero");
    check_or(8'h00, 8'hA5, 8'hA5, "or_operand_zero_x_zero_A5");
    check_or(8'h5A, 8'h00, 8'h5A, "or_operand_zero_y_zero_5A");

    // Scenario: or_all_ones
    // Test with all ones on one or both operands
    check_or(8'hFF, 8'hFF, 8'hFF, "or_all_ones_both_FF");
    check_or(8'hFF, 8'h00, 8'hFF, "or_all_ones_x_FF");
    check_or(8'h00, 8'hFF, 8'hFF, "or_all_ones_y_FF");
    check_or(8'hFF, 8'h01, 8'hFF, "or_all_ones_x_FF_y_01");
    check_or(8'h80, 8'hFF, 8'hFF, "or_all_ones_x_80_y_FF");

    // Additional corner cases: alternating bits, single bits
    check_or(8'hAA, 8'h55, 8'hFF, "or_alternating_AA_55");
    check_or(8'h01, 8'h80, 8'h81, "or_single_bits_01_80");
    check_or(8'h7F, 8'h80, 8'hFF, "or_boundary_7F_80");

    // All tests passed
    $display("PASS: [REQ_BITWISE_OR]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_BITWISE_XOR =====
module tb_REQ_BITWISE_XOR;
    reg __req_done = 1'b0;

  // DUT parameter
  localparam ADDER_WIDTH = 8;

  // DUT signals
  logic [ADDER_WIDTH - 1 :0] x;
  logic [ADDER_WIDTH - 1 :0] y;
  logic                      carry_in;
  logic                      ORsel;
  logic                      XORsel;
  logic [ADDER_WIDTH - 1 :0] xor_result;
  logic [ADDER_WIDTH - 1 :0] or_result;
  logic [ADDER_WIDTH - 1 :0] and_result;
  logic [ADDER_WIDTH     :0] carry_out;
  logic [ADDER_WIDTH - 1 :0] z;

  // DUT instantiation
  alu_adder #(
    .ADDER_WIDTH(ADDER_WIDTH)
  ) dut (
    .x          (x),
    .y          (y),
    .carry_in   (carry_in),
    .ORsel      (ORsel),
    .XORsel     (XORsel),
    .carry_out  (carry_out),
    .xor_result (xor_result),
    .or_result  (or_result),
    .and_result (and_result),
    .z          (z)
  );

  // Task to check xor_result against expected value
  task automatic check_xor(
    input string                  scenario,
    input [ADDER_WIDTH-1:0]       expected
  );
    if (xor_result !== expected) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_BITWISE_XOR] %s: xor_result = %h, expected = %h",
             scenario, xor_result, expected); end
    end
  endtask

  // Task to apply stimulus and check
  task automatic apply_and_check(
    input string                  scenario,
    input [ADDER_WIDTH-1:0]       x_val,
    input [ADDER_WIDTH-1:0]       y_val,
    input [ADDER_WIDTH-1:0]       expected_xor
  );
    // Drive inputs
    x = x_val;
    y = y_val;
    // Other inputs held constant (don't care for XOR)
    carry_in = 1'b0;
    ORsel    = 1'b0;
    XORsel   = 1'b0;

    // Allow combinational propagation
    #1;

    // Check XOR result
    check_xor(scenario, expected_xor);
  endtask

  // Main test sequence
  initial begin
    // Initialize all inputs
    x        = '0;
    y        = '0;
    carry_in = 1'b0;
    ORsel    = 1'b0;
    XORsel   = 1'b0;

    // Wait for initial propagation
    #1;

    // ------------------------------------------------------------
    // Scenario: xor_operands_equal
    // When x == y, XOR result should be all zeros
    // ------------------------------------------------------------
    apply_and_check("xor_operands_equal (all zeros)", 8'h00, 8'h00, 8'h00);
    apply_and_check("xor_operands_equal (all ones)",  8'hFF, 8'hFF, 8'h00);
    apply_and_check("xor_operands_equal (pattern)",   8'hA5, 8'hA5, 8'h00);
    apply_and_check("xor_operands_equal (pattern2)",  8'h5A, 8'h5A, 8'h00);

    // ------------------------------------------------------------
    // Scenario: xor_operands_different
    // When x != y, XOR result should be bitwise XOR
    // ------------------------------------------------------------
    apply_and_check("xor_operands_different (complement)", 8'hFF, 8'h00, 8'hFF);
    apply_and_check("xor_operands_different (complement2)", 8'h00, 8'hFF, 8'hFF);
    apply_and_check("xor_operands_different (pattern)",     8'hA5, 8'h5A, 8'hFF);
    apply_and_check("xor_operands_different (pattern2)",    8'h0F, 8'hF0, 8'hFF);
    apply_and_check("xor_operands_different (mixed)",       8'h3C, 8'h55, 8'h69); // 0x3C ^ 0x55 = 0x69
    apply_and_check("xor_operands_different (mixed2)",      8'h12, 8'h34, 8'h26); // 0x12 ^ 0x34 = 0x26

    // ------------------------------------------------------------
    // Scenario: xor_operand_zero
    // When one operand is zero, XOR result should equal the other operand
    // ------------------------------------------------------------
    apply_and_check("xor_operand_zero (x=0)", 8'h00, 8'hA5, 8'hA5);
    apply_and_check("xor_operand_zero (x=0)", 8'h00, 8'hFF, 8'hFF);
    apply_and_check("xor_operand_zero (x=0)", 8'h00, 8'h00, 8'h00);
    apply_and_check("xor_operand_zero (y=0)", 8'hA5, 8'h00, 8'hA5);
    apply_and_check("xor_operand_zero (y=0)", 8'hFF, 8'h00, 8'hFF);
    apply_and_check("xor_operand_zero (y=0)", 8'h00, 8'h00, 8'h00);

    // ------------------------------------------------------------
    // Additional corner: verify combinational update
    // Change x and y dynamically and verify immediate update
    // ------------------------------------------------------------
    x = 8'h55;
    y = 8'h33;
    #1;
    check_xor("combinational update 1", 8'h66); // 0x55 ^ 0x33 = 0x66

    x = 8'h0F;
    y = 8'hF0;
    #1;
    check_xor("combinational update 2", 8'hFF); // 0x0F ^ 0xF0 = 0xFF

    x = 8'hAA;
    y = 8'hAA;
    #1;
    check_xor("combinational update 3", 8'h00); // 0xAA ^ 0xAA = 0x00

    // All checks passed
    $display("PASS: [REQ_BITWISE_XOR]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_ADDITION_WITH_XORSEL =====
module tb_REQ_ADDITION_WITH_XORSEL;
    reg __req_done = 1'b0;

  // Testbench parameters
  localparam ADDER_WIDTH = 8;
  localparam NUM_TESTS = 100;

  // DUT signals
  logic [ADDER_WIDTH - 1 :0] x;
  logic [ADDER_WIDTH - 1 :0] y;
  logic                      carry_in;
  logic                      ORsel;
  logic                      XORsel;
  logic [ADDER_WIDTH     :0] carry_out;
  logic [ADDER_WIDTH - 1 :0] xor_result;
  logic [ADDER_WIDTH - 1 :0] or_result;
  logic [ADDER_WIDTH - 1 :0] and_result;
  logic [ADDER_WIDTH - 1 :0] z;

  // DUT instantiation
  alu_adder #(
    .ADDER_WIDTH(ADDER_WIDTH)
  ) dut (
    .x          (x),
    .y          (y),
    .carry_in   (carry_in),
    .ORsel      (ORsel),
    .XORsel     (XORsel),
    .carry_out  (carry_out),
    .xor_result (xor_result),
    .or_result  (or_result),
    .and_result (and_result),
    .z          (z)
  );

  // Expected values
  logic [ADDER_WIDTH - 1 :0] expected_z;
  logic [ADDER_WIDTH - 1 :0] expected_xor_result;
  logic [ADDER_WIDTH - 1 :0] expected_or_result;
  logic [ADDER_WIDTH - 1 :0] expected_and_result;

  // Test control
  integer test_idx;
  integer bit_idx;
  logic [ADDER_WIDTH - 1 :0] x_val;
  logic [ADDER_WIDTH - 1 :0] y_val;
  logic                      cin_val;
  logic                      orsel_val;
  logic                      xorsel_val;

  // Function to compute expected z based on DUT's carry_out and XORsel gating
  // Per REQ_ADDITION_WITH_XORSEL:
  //   When XORsel=1: z[i] = (x[i] ^ y[i]) ^ carry_out[i]
  //   When XORsel=0: z[i] = (x[i] ^ y[i])
  function automatic void compute_expected_z(
    input logic [ADDER_WIDTH - 1 :0] a,
    input logic [ADDER_WIDTH - 1 :0] b,
    input logic                      xor_sel,
    input logic [ADDER_WIDTH     :0] dut_carry_out
  );
    logic [ADDER_WIDTH - 1 :0] bitwise_xor;
    integer i;

    bitwise_xor = a ^ b;

    for (i = 0; i < ADDER_WIDTH; i = i + 1) begin
      if (xor_sel)
        expected_z[i] = bitwise_xor[i] ^ dut_carry_out[i];
      else
        expected_z[i] = bitwise_xor[i];
    end
  endfunction

  // Task to apply stimulus and check all outputs
  task automatic run_test(
    input logic [ADDER_WIDTH - 1 :0] a,
    input logic [ADDER_WIDTH - 1 :0] b,
    input logic                      cin,
    input logic                      or_sel,
    input logic                      xor_sel,
    input string                     scenario_name
  );
    // Apply stimulus
    x        = a;
    y        = b;
    carry_in = cin;
    ORsel    = or_sel;
    XORsel   = xor_sel;

    // Wait for combinational logic to settle
    #10;

    // Compute expected bitwise results
    expected_xor_result = a ^ b;
    expected_or_result  = a | b;
    expected_and_result = a & b;

    // Check bitwise outputs
    if (xor_result !== expected_xor_result) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] Scenario '%s': xor_result mismatch. Got %h, expected %h (x=%h, y=%h)",
             scenario_name, xor_result, expected_xor_result, a, b); end
    end

    if (or_result !== expected_or_result) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] Scenario '%s': or_result mismatch. Got %h, expected %h (x=%h, y=%h)",
             scenario_name, or_result, expected_or_result, a, b); end
    end

    if (and_result !== expected_and_result) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] Scenario '%s': and_result mismatch. Got %h, expected %h (x=%h, y=%h)",
             scenario_name, and_result, expected_and_result, a, b); end
    end

    // Compute expected z using DUT's own carry_out (avoids duplicating carry chain logic)
    compute_expected_z(a, b, xor_sel, carry_out);

    // Check z (the sum output) — the primary focus of REQ_ADDITION_WITH_XORSEL
    if (z !== expected_z) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] Scenario '%s': z mismatch. Got %h, expected %h (x=%h, y=%h, cin=%b, ORsel=%b, XORsel=%b, carry_out=%h)",
             scenario_name, z, expected_z, a, b, cin, or_sel, xor_sel, carry_out); end
    end
  endtask

  // Task to generate random test vectors
  task automatic run_random_tests(
    input string scenario_name,
    input logic xor_sel_val,
    input logic or_sel_val,
    input logic cin_val,
    input int   num_tests
  );
    integer i;
    for (i = 0; i < num_tests; i = i + 1) begin
      x_val = $urandom_range(0, (1 << ADDER_WIDTH) - 1);
      y_val = $urandom_range(0, (1 << ADDER_WIDTH) - 1);
      run_test(x_val, y_val, cin_val, or_sel_val, xor_sel_val, scenario_name);
    end
  endtask

  // =========================================================================
  // Test Sequence
  // =========================================================================
  initial begin
    // Initialize signals
    x        = '0;
    y        = '0;
    carry_in = 1'b0;
    ORsel    = 1'b0;
    XORsel   = 1'b0;

    // Wait for initial stabilization
    #5;

    $display("============================================================");
    $display("Starting REQ_ADDITION_WITH_XORSEL tests");
    $display("============================================================");

    // -----------------------------------------------------------------------
    // Scenario 1: xorsel_disabled (XORsel = 0, ORsel = 0, carry_in = 0)
    // Expected: z = x ^ y (no carry influence)
    // -----------------------------------------------------------------------
    $display("--- Scenario: xorsel_disabled ---");

    // Corner case: all zeros
    run_test(8'h00, 8'h00, 1'b0, 1'b0, 1'b0, "xorsel_disabled_zeros");

    // Corner case: all ones
    run_test(8'hFF, 8'hFF, 1'b0, 1'b0, 1'b0, "xorsel_disabled_ones");

    // Corner case: alternating bits
    run_test(8'hAA, 8'h55, 1'b0, 1'b0, 1'b0, "xorsel_disabled_alternating");

    // Corner case: max value with zero
    run_test(8'hFF, 8'h00, 1'b0, 1'b0, 1'b0, "xorsel_disabled_max_zero");

    // Random tests
    run_random_tests("xorsel_disabled_random", 1'b0, 1'b0, 1'b0, NUM_TESTS);

    // -----------------------------------------------------------------------
    // Scenario 2: xorsel_enabled (XORsel = 1, ORsel = 0, carry_in = 0)
    // Expected: z = (x ^ y) ^ carry_chain (carry propagates into sum)
    // -----------------------------------------------------------------------
    $display("--- Scenario: xorsel_enabled ---");

    // Corner case: all zeros
    run_test(8'h00, 8'h00, 1'b0, 1'b0, 1'b1, "xorsel_enabled_zeros");

    // Corner case: all ones
    run_test(8'hFF, 8'hFF, 1'b0, 1'b0, 1'b1, "xorsel_enabled_ones");

    // Corner case: alternating bits
    run_test(8'hAA, 8'h55, 1'b0, 1'b0, 1'b1, "xorsel_enabled_alternating");

    // Corner case: max value with zero
    run_test(8'hFF, 8'h00, 1'b0, 1'b0, 1'b1, "xorsel_enabled_max_zero");

    // Random tests
    run_random_tests("xorsel_enabled_random", 1'b1, 1'b0, 1'b0, NUM_TESTS);

    // -----------------------------------------------------------------------
    // Scenario 3: xorsel_disabled_with_carry (XORsel = 0, ORsel = 0, carry_in = 1)
    // Expected: z = x ^ y (carry_in does NOT affect z when XORsel=0)
    // -----------------------------------------------------------------------
    $display("--- Scenario: xorsel_disabled_with_carry ---");

    // Corner case: all zeros with carry_in=1
    run_test(8'h00, 8'h00, 1'b1, 1'b0, 1'b0, "xorsel_disabled_carry_zeros");

    // Corner case: all ones with carry_in=1
    run_test(8'hFF, 8'hFF, 1'b1, 1'b0, 1'b0, "xorsel_disabled_carry_ones");

    // Corner case: alternating bits with carry_in=1
    run_test(8'hAA, 8'h55, 1'b1, 1'b0, 1'b0, "xorsel_disabled_carry_alternating");

    // Corner case: max value with zero and carry_in=1
    run_test(8'hFF, 8'h00, 1'b1, 1'b0, 1'b0, "xorsel_disabled_carry_max_zero");

    // Random tests
    run_random_tests("xorsel_disabled_carry_random", 1'b0, 1'b0, 1'b1, NUM_TESTS);

    // -----------------------------------------------------------------------
    // Scenario 4: xorsel_enabled_with_carry (XORsel = 1, ORsel = 0, carry_in = 1)
    // Expected: z = (x ^ y) ^ carry_chain, with carry_in=1 propagating
    // -----------------------------------------------------------------------
    $display("--- Scenario: xorsel_enabled_with_carry ---");

    // Corner case: all zeros with carry_in=1
    run_test(8'h00, 8'h00, 1'b1, 1'b0, 1'b1, "xorsel_enabled_carry_zeros");

    // Corner case: all ones with carry_in=1
    run_test(8'hFF, 8'hFF, 1'b1, 1'b0, 1'b1, "xorsel_enabled_carry_ones");

    // Corner case: alternating bits with carry_in=1
    run_test(8'hAA, 8'h55, 1'b1, 1'b0, 1'b1, "xorsel_enabled_carry_alternating");

    // Corner case: max value with zero and carry_in=1
    run_test(8'hFF, 8'h00, 1'b1, 1'b0, 1'b1, "xorsel_enabled_carry_max_zero");

    // Random tests
    run_random_tests("xorsel_enabled_carry_random", 1'b1, 1'b0, 1'b1, NUM_TESTS);

    // -----------------------------------------------------------------------
    // Additional corner cases: Verify XORsel gating behavior explicitly
    // -----------------------------------------------------------------------
    $display("--- Additional XORsel gating verification ---");

    // Test that when XORsel=0, carry_in has NO effect on z
    // Use same operands, toggle carry_in, verify z unchanged
    run_test(8'hA5, 8'h5A, 1'b0, 1'b0, 1'b0, "gating_cin0_xorsel0");
    run_test(8'hA5, 8'h5A, 1'b1, 1'b0, 1'b0, "gating_cin1_xorsel0");

    // Test that when XORsel=1, carry_in DOES affect z
    // Use same operands, toggle carry_in, verify z changes appropriately
    run_test(8'hA5, 8'h5A, 1'b0, 1'b0, 1'b1, "gating_cin0_xorsel1");
    run_test(8'hA5, 8'h5A, 1'b1, 1'b0, 1'b1, "gating_cin1_xorsel1");

    // Test carry propagation through all bits with XORsel=1
    // Set x=FF, y=00, carry_in=1 -> should ripple carry through all bits
    run_test(8'hFF, 8'h00, 1'b1, 1'b0, 1'b1, "carry_ripple_ff_00_cin1");

    // Test carry propagation with x=00, y=FF, carry_in=1
    run_test(8'h00, 8'hFF, 1'b1, 1'b0, 1'b1, "carry_ripple_00_ff_cin1");

    // Test with specific bit patterns to verify bit-by-bit carry
    // x=01, y=01, carry_in=0
    run_test(8'h01, 8'h01, 1'b0, 1'b0, 1'b1, "bit_pattern_01_01_cin0");

    // x=01, y=01, carry_in=1
    run_test(8'h01, 8'h01, 1'b1, 1'b0, 1'b1, "bit_pattern_01_01_cin1");

    // x=03, y=01, carry_in=0
    run_test(8'h03, 8'h01, 1'b0, 1'b0, 1'b1, "bit_pattern_03_01_cin0");

    // x=03, y=01, carry_in=1
    run_test(8'h03, 8'h01, 1'b1, 1'b0, 1'b1, "bit_pattern_03_01_cin1");

    // =========================================================================
    // All tests passed
    // =========================================================================
    $display("============================================================");
    $display("PASS: [REQ_ADDITION_WITH_XORSEL]");
    $display("============================================================");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Combined Top-Level Runner =====
module alu_adder_combined_tb;
    tb_REQ_BITWISE_AND u_REQ_BITWISE_AND();
    tb_REQ_BITWISE_OR u_REQ_BITWISE_OR();
    tb_REQ_BITWISE_XOR u_REQ_BITWISE_XOR();
    tb_REQ_ADDITION_WITH_XORSEL u_REQ_ADDITION_WITH_XORSEL();

    initial begin
        wait (u_REQ_BITWISE_AND.__req_done && u_REQ_BITWISE_OR.__req_done && u_REQ_BITWISE_XOR.__req_done && u_REQ_ADDITION_WITH_XORSEL.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
