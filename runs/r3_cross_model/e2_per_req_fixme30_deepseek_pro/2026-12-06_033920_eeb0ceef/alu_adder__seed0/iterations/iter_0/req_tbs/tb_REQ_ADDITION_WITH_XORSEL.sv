module tb_REQ_ADDITION_WITH_XORSEL;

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
  logic [ADDER_WIDTH - 1 :0] expected_xor;
  logic [ADDER_WIDTH - 1 :0] expected_or;
  logic [ADDER_WIDTH - 1 :0] expected_and;
  logic [ADDER_WIDTH     :0] expected_carry;

  // Test control
  integer test_idx;
  integer bit_idx;
  logic [ADDER_WIDTH - 1 :0] x_val;
  logic [ADDER_WIDTH - 1 :0] y_val;
  logic                      cin_val;
  logic                      orsel_val;
  logic                      xorsel_val;

  // Function to compute expected results
  function automatic void compute_expected(
    input logic [ADDER_WIDTH - 1 :0] a,
    input logic [ADDER_WIDTH - 1 :0] b,
    input logic                      cin,
    input logic                      or_sel,
    input logic                      xor_sel
  );
    logic [ADDER_WIDTH - 1 :0] bitwise_xor;
    logic [ADDER_WIDTH - 1 :0] bitwise_or;
    logic [ADDER_WIDTH - 1 :0] bitwise_and;
    logic [ADDER_WIDTH     :0] carry_chain;
    logic [ADDER_WIDTH - 1 :0] sum_result;
    integer i;

    // Compute bitwise operations
    bitwise_xor = a ^ b;
    bitwise_or  = a | b;
    bitwise_and = a & b;

    // Compute carry chain and sum
    carry_chain[0] = cin;
    for (i = 0; i < ADDER_WIDTH; i = i + 1) begin
      // Sum bit: XOR of bitwise XOR and carry, gated by XORsel
      if (xor_sel)
        sum_result[i] = bitwise_xor[i] ^ carry_chain[i];
      else
        sum_result[i] = bitwise_xor[i];

      // Next carry: depends on ORsel
      if (or_sel)
        carry_chain[i+1] = bitwise_and[i] | (bitwise_or[i] & carry_chain[i]);
      else
        carry_chain[i+1] = bitwise_and[i] | (bitwise_xor[i] & carry_chain[i]);
    end

    // Assign expected outputs
    expected_xor   = bitwise_xor;
    expected_or    = bitwise_or;
    expected_and   = bitwise_and;
    expected_carry = carry_chain;
    expected_z     = sum_result;
  endfunction

  // Task to apply stimulus and check results
  task automatic run_test(
    input logic [ADDER_WIDTH - 1 :0] a,
    input logic [ADDER_WIDTH - 1 :0] b,
    input logic                      cin,
    input logic                      or_sel,
    input logic                      xor_sel,
    input string                     scenario_name
  );
    // Apply stimulus
    x       = a;
    y       = b;
    carry_in = cin;
    ORsel   = or_sel;
    XORsel  = xor_sel;

    // Wait for combinational logic to settle
    #10;

    // Compute expected values
    compute_expected(a, b, cin, or_sel, xor_sel);

    // Check xor_result
    if (xor_result !== expected_xor) begin
      $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] Scenario '%s': xor_result mismatch. Got %h, expected %h (x=%h, y=%h)",
             scenario_name, xor_result, expected_xor, a, b);
    end

    // Check or_result
    if (or_result !== expected_or) begin
      $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] Scenario '%s': or_result mismatch. Got %h, expected %h (x=%h, y=%h)",
             scenario_name, or_result, expected_or, a, b);
    end

    // Check and_result
    if (and_result !== expected_and) begin
      $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] Scenario '%s': and_result mismatch. Got %h, expected %h (x=%h, y=%h)",
             scenario_name, and_result, expected_and, a, b);
    end

    // Check carry_out
    if (carry_out !== expected_carry) begin
      $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] Scenario '%s': carry_out mismatch. Got %h, expected %h (x=%h, y=%h, cin=%b, ORsel=%b, XORsel=%b)",
             scenario_name, carry_out, expected_carry, a, b, cin, or_sel, xor_sel);
    end

    // Check z (the sum output)
    if (z !== expected_z) begin
      $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] Scenario '%s': z mismatch. Got %h, expected %h (x=%h, y=%h, cin=%b, ORsel=%b, XORsel=%b)",
             scenario_name, z, expected_z, a, b, cin, or_sel, xor_sel);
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
    // x=01, y=01, carry_in=0 -> sum should be 02 (with XORsel=1)
    run_test(8'h01, 8'h01, 1'b0, 1'b0, 1'b1, "bit_pattern_01_01_cin0");

    // x=01, y=01, carry_in=1 -> sum should be 03 (with XORsel=1)
    run_test(8'h01, 8'h01, 1'b1, 1'b0, 1'b1, "bit_pattern_01_01_cin1");

    // x=03, y=01, carry_in=0 -> sum should be 02 (with XORsel=1)
    run_test(8'h03, 8'h01, 1'b0, 1'b0, 1'b1, "bit_pattern_03_01_cin0");

    // x=03, y=01, carry_in=1 -> sum should be 03 (with XORsel=1)
    run_test(8'h03, 8'h01, 1'b1, 1'b0, 1'b1, "bit_pattern_03_01_cin1");

    // =========================================================================
    // All tests passed
    // =========================================================================
    $display("============================================================");
    $display("PASS: [REQ_ADDITION_WITH_XORSEL]");
    $display("============================================================");
    $finish;
  end

endmodule
