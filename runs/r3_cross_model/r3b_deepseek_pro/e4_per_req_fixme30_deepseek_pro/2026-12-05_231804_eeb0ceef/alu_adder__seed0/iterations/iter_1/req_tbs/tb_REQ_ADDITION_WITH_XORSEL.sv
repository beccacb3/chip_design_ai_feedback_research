module tb_REQ_ADDITION_WITH_XORSEL;

  // DUT parameters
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

  // Internal expected value tracking
  logic [ADDER_WIDTH - 1 :0] expected_xor;
  logic [ADDER_WIDTH - 1 :0] expected_or;
  logic [ADDER_WIDTH - 1 :0] expected_and;
  logic [ADDER_WIDTH - 1 :0] expected_z;
  logic [ADDER_WIDTH     :0] expected_carry;

  // Task to compute expected values based on specification
  function automatic void compute_expected(
    input logic [ADDER_WIDTH-1:0] a,
    input logic [ADDER_WIDTH-1:0] b,
    input logic cin,
    input logic or_sel,
    input logic xor_sel
  );
    logic [ADDER_WIDTH:0] carry_chain;
    integer i;

    // Bitwise operations
    expected_xor = a ^ b;
    expected_or  = a | b;
    expected_and = a & b;

    // Carry chain initialization
    carry_chain[0] = cin;

    // Compute carry chain and z bit by bit
    for (i = 0; i < ADDER_WIDTH; i = i + 1) begin
      // z[i] = XORsel ? (expected_xor[i] ^ carry_chain[i]) : expected_xor[i]
      if (xor_sel)
        expected_z[i] = expected_xor[i] ^ carry_chain[i];
      else
        expected_z[i] = expected_xor[i];

      // carry_out[i+1] = expected_and[i] | (expected_or[i] & carry_chain[i])
      // ORsel influences carry propagation in conjunction with the OR result:
      // When ORsel=1 and expected_or[i]=1, carry is forced to 1 for the next stage.
      // This is equivalent to: carry_chain[i+1] = expected_and[i] | (expected_or[i] & (carry_chain[i] | or_sel))
      // but only when expected_or[i] is 1. The specification says ORsel influences
      // carry propagation "in conjunction with the OR operation results".
      // The correct interpretation: if ORsel=1 and expected_or[i]=1, then carry_chain[i+1]=1.
      // Otherwise, normal carry propagation applies.
      if (or_sel && expected_or[i])
        carry_chain[i+1] = 1'b1;
      else
        carry_chain[i+1] = expected_and[i] | (expected_or[i] & carry_chain[i]);
    end

    expected_carry = carry_chain;
  endfunction

  // Task to apply stimulus and check results
  task automatic check_scenario(
    input string                scenario_name,
    input logic [ADDER_WIDTH-1:0] a,
    input logic [ADDER_WIDTH-1:0] b,
    input logic                cin,
    input logic                or_sel,
    input logic                xor_sel
  );
    // Apply inputs
    x        = a;
    y        = b;
    carry_in = cin;
    ORsel    = or_sel;
    XORsel   = xor_sel;

    // Wait for combinational logic to settle
    #10;

    // Compute expected values
    compute_expected(a, b, cin, or_sel, xor_sel);

    // Check xor_result
    if (xor_result !== expected_xor) begin
      $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] %s: xor_result mismatch. Got %h, expected %h",
             scenario_name, xor_result, expected_xor);
    end

    // Check or_result
    if (or_result !== expected_or) begin
      $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] %s: or_result mismatch. Got %h, expected %h",
             scenario_name, or_result, expected_or);
    end

    // Check and_result
    if (and_result !== expected_and) begin
      $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] %s: and_result mismatch. Got %h, expected %h",
             scenario_name, and_result, expected_and);
    end

    // Check z
    if (z !== expected_z) begin
      $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] %s: z mismatch. Got %h, expected %h",
             scenario_name, z, expected_z);
    end

    // Check carry_out
    if (carry_out !== expected_carry) begin
      $fatal(1, "FAIL: [REQ_ADDITION_WITH_XORSEL] %s: carry_out mismatch. Got %h, expected %h",
             scenario_name, carry_out, expected_carry);
    end
  endtask

  // Test stimulus generation
  initial begin
    // Initialize all inputs to known values
    x        = '0;
    y        = '0;
    carry_in = 1'b0;
    ORsel    = 1'b0;
    XORsel   = 1'b0;

    // Wait for initial reset/setup
    #5;

    // ============================================
    // Scenario 1: xorsel_disabled (XORsel = 0)
    // z should be simply bitwise XOR of x and y
    // ============================================
    check_scenario("xorsel_disabled_zero", 8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
    check_scenario("xorsel_disabled_simple", 8'h55, 8'hAA, 1'b0, 1'b0, 1'b0);
    check_scenario("xorsel_disabled_all_ones", 8'hFF, 8'hFF, 1'b0, 1'b0, 1'b0);
    check_scenario("xorsel_disabled_mixed", 8'hA5, 8'h5A, 1'b0, 1'b0, 1'b0);
    check_scenario("xorsel_disabled_random1", 8'h3C, 8'h96, 1'b0, 1'b0, 1'b0);
    check_scenario("xorsel_disabled_random2", 8'h12, 8'h34, 1'b0, 1'b0, 1'b0);

    // ============================================
    // Scenario 2: xorsel_enabled (XORsel = 1)
    // z should be XOR of bitwise XOR and carry
    // ============================================
    check_scenario("xorsel_enabled_zero_cin0", 8'h00, 8'h00, 1'b0, 1'b0, 1'b1);
    check_scenario("xorsel_enabled_simple_cin0", 8'h55, 8'hAA, 1'b0, 1'b0, 1'b1);
    check_scenario("xorsel_enabled_all_ones_cin0", 8'hFF, 8'hFF, 1'b0, 1'b0, 1'b1);
    check_scenario("xorsel_enabled_mixed_cin0", 8'hA5, 8'h5A, 1'b0, 1'b0, 1'b1);
    check_scenario("xorsel_enabled_random1_cin0", 8'h3C, 8'h96, 1'b0, 1'b0, 1'b1);
    check_scenario("xorsel_enabled_random2_cin0", 8'h12, 8'h34, 1'b0, 1'b0, 1'b1);

    // ============================================
    // Scenario 3: xorsel_disabled_with_carry (XORsel = 0, carry_in = 1)
    // z should still be bitwise XOR, carry_in should not affect z
    // ============================================
    check_scenario("xorsel_disabled_with_carry_zero", 8'h00, 8'h00, 1'b1, 1'b0, 1'b0);
    check_scenario("xorsel_disabled_with_carry_simple", 8'h55, 8'hAA, 1'b1, 1'b0, 1'b0);
    check_scenario("xorsel_disabled_with_carry_all_ones", 8'hFF, 8'hFF, 1'b1, 1'b0, 1'b0);
    check_scenario("xorsel_disabled_with_carry_mixed", 8'hA5, 8'h5A, 1'b1, 1'b0, 1'b0);
    check_scenario("xorsel_disabled_with_carry_random1", 8'h3C, 8'h96, 1'b1, 1'b0, 1'b0);
    check_scenario("xorsel_disabled_with_carry_random2", 8'h12, 8'h34, 1'b1, 1'b0, 1'b0);

    // ============================================
    // Scenario 4: xorsel_enabled_with_carry (XORsel = 1, carry_in = 1)
    // z should be XOR of bitwise XOR and carry chain with carry_in=1
    // ============================================
    check_scenario("xorsel_enabled_with_carry_zero", 8'h00, 8'h00, 1'b1, 1'b0, 1'b1);
    check_scenario("xorsel_enabled_with_carry_simple", 8'h55, 8'hAA, 1'b1, 1'b0, 1'b1);
    check_scenario("xorsel_enabled_with_carry_all_ones", 8'hFF, 8'hFF, 1'b1, 1'b0, 1'b1);
    check_scenario("xorsel_enabled_with_carry_mixed", 8'hA5, 8'h5A, 1'b1, 1'b0, 1'b1);
    check_scenario("xorsel_enabled_with_carry_random1", 8'h3C, 8'h96, 1'b1, 1'b0, 1'b1);
    check_scenario("xorsel_enabled_with_carry_random2", 8'h12, 8'h34, 1'b1, 1'b0, 1'b1);

    // ============================================
    // Corner cases: carry propagation through all bits
    // ============================================
    // Case where carry should propagate through all bits when XORsel=1
    // x=8'hFF, y=8'h00, carry_in=1: expected_xor=8'hFF, carry chain propagates
    check_scenario("xorsel_enabled_carry_propagate_ff_00", 8'hFF, 8'h00, 1'b1, 1'b0, 1'b1);

    // Case where x=8'h00, y=8'hFF, carry_in=1
    check_scenario("xorsel_enabled_carry_propagate_00_ff", 8'h00, 8'hFF, 1'b1, 1'b0, 1'b1);

    // Case with alternating bits to test carry chain
    check_scenario("xorsel_enabled_alternating", 8'hAA, 8'h55, 1'b1, 1'b0, 1'b1);

    // ============================================
    // Corner cases: ORsel variations with XORsel
    // ============================================
    // ORsel=1, XORsel=0
    check_scenario("orsel1_xorsel0", 8'h55, 8'hAA, 1'b0, 1'b1, 1'b0);
    check_scenario("orsel1_xorsel0_cin1", 8'h55, 8'hAA, 1'b1, 1'b1, 1'b0);

    // ORsel=1, XORsel=1
    check_scenario("orsel1_xorsel1", 8'h55, 8'hAA, 1'b0, 1'b1, 1'b1);
    check_scenario("orsel1_xorsel1_cin1", 8'h55, 8'hAA, 1'b1, 1'b1, 1'b1);

    // ============================================
    // Additional corner cases: boundary values
    // ============================================
    // Maximum values
    check_scenario("max_values_xorsel0", 8'hFF, 8'hFF, 1'b0, 1'b0, 1'b0);
    check_scenario("max_values_xorsel1", 8'hFF, 8'hFF, 1'b0, 1'b0, 1'b1);
    check_scenario("max_values_xorsel1_cin1", 8'hFF, 8'hFF, 1'b1, 1'b0, 1'b1);

    // Minimum values
    check_scenario("min_values_xorsel0", 8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
    check_scenario("min_values_xorsel1", 8'h00, 8'h00, 1'b0, 1'b0, 1'b1);
    check_scenario("min_values_xorsel1_cin1", 8'h00, 8'h00, 1'b1, 1'b0, 1'b1);

    // One operand zero, other non-zero
    check_scenario("x_zero_y_nonzero_xorsel0", 8'h00, 8'hA5, 1'b0, 1'b0, 1'b0);
    check_scenario("x_zero_y_nonzero_xorsel1", 8'h00, 8'hA5, 1'b0, 1'b0, 1'b1);
    check_scenario("x_nonzero_y_zero_xorsel0", 8'hA5, 8'h00, 1'b0, 1'b0, 1'b0);
    check_scenario("x_nonzero_y_zero_xorsel1", 8'hA5, 8'h00, 1'b0, 1'b0, 1'b1);

    // ============================================
    // All tests passed
    // ============================================
    $display("PASS: [REQ_ADDITION_WITH_XORSEL]");
    $finish;
  end

endmodule
