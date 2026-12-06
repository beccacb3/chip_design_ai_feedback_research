module tb_REQ_CARRY_PROPAGATION_WITH_ORSEL;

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

  // Internal expected values
  logic [ADDER_WIDTH - 1 :0] exp_xor;
  logic [ADDER_WIDTH - 1 :0] exp_or;
  logic [ADDER_WIDTH - 1 :0] exp_and;
  logic [ADDER_WIDTH     :0] exp_carry;
  logic [ADDER_WIDTH - 1 :0] exp_z;

  // Task to compute expected values based on specification
  function automatic void compute_expected(
    input logic [ADDER_WIDTH-1:0] a,
    input logic [ADDER_WIDTH-1:0] b,
    input logic cin,
    input logic or_sel,
    input logic xor_sel
  );
    logic [ADDER_WIDTH-1:0] xor_val, or_val, and_val;
    logic [ADDER_WIDTH:0]   carry_val;
    logic [ADDER_WIDTH-1:0] z_val;
    integer i;

    xor_val = a ^ b;
    or_val  = a | b;
    and_val = a & b;

    if (or_sel == 1'b1) begin
      // OR mode: entire carry chain is driven by operand OR bits.
      // carry_out[0] is the OR of the LSB operand bits.
      carry_val[0] = or_val[0];
      for (i = 0; i < ADDER_WIDTH; i = i + 1) begin
        carry_val[i+1] = or_val[i];
      end
    end else begin
      // Normal mode: standard carry recurrence.
      // carry_out[0] equals carry_in.
      carry_val[0] = cin;
      for (i = 0; i < ADDER_WIDTH; i = i + 1) begin
        carry_val[i+1] = and_val[i] | (carry_val[i] & or_val[i]);
      end
    end

    // Compute z bit based on XORsel
    for (i = 0; i < ADDER_WIDTH; i = i + 1) begin
      if (xor_sel == 1'b1) begin
        z_val[i] = xor_val[i] ^ carry_val[i];
      end else begin
        z_val[i] = xor_val[i];
      end
    end

    exp_xor   = xor_val;
    exp_or    = or_val;
    exp_and   = and_val;
    exp_carry = carry_val;
    exp_z     = z_val;
  endfunction

  // Task to apply stimulus and check results
  task automatic check_scenario(
    input string                        scenario_name,
    input logic [ADDER_WIDTH-1:0]       a,
    input logic [ADDER_WIDTH-1:0]       b,
    input logic                         cin,
    input logic                         or_sel,
    input logic                         xor_sel
  );
    // Apply inputs
    x        = a;
    y        = b;
    carry_in = cin;
    ORsel    = or_sel;
    XORsel   = xor_sel;

    // Allow combinational logic to settle
    #1;

    // Compute expected values
    compute_expected(a, b, cin, or_sel, xor_sel);

    // Check xor_result
    if (xor_result !== exp_xor) begin
      $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] Scenario '%s': xor_result mismatch. Got %b, expected %b",
             scenario_name, xor_result, exp_xor);
    end

    // Check or_result
    if (or_result !== exp_or) begin
      $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] Scenario '%s': or_result mismatch. Got %b, expected %b",
             scenario_name, or_result, exp_or);
    end

    // Check and_result
    if (and_result !== exp_and) begin
      $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] Scenario '%s': and_result mismatch. Got %b, expected %b",
             scenario_name, and_result, exp_and);
    end

    // Check carry_out
    if (carry_out !== exp_carry) begin
      $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] Scenario '%s': carry_out mismatch. Got %b, expected %b",
             scenario_name, carry_out, exp_carry);
    end

    // Check z
    if (z !== exp_z) begin
      $fatal(1, "FAIL: [REQ_CARRY_PROPAGATION_WITH_ORSEL] Scenario '%s': z mismatch. Got %b, expected %b",
             scenario_name, z, exp_z);
    end
  endtask

  // Main test sequence
  initial begin
    // Initialize inputs to known values
    x        = '0;
    y        = '0;
    carry_in = 1'b0;
    ORsel    = 1'b0;
    XORsel   = 1'b0;
    #1;

    // ============================================================
    // Scenario: normal_carry_generate
    // ORsel = 0, standard carry recurrence
    // Use operands that generate carry: 1+1 with carry_in=0
    // ============================================================
    check_scenario("normal_carry_generate",
                   8'b00000001,  // x
                   8'b00000001,  // y
                   1'b0,         // carry_in
                   1'b0,         // ORsel = 0 (normal mode)
                   1'b1);        // XORsel = 1 (include carry in z)

    // ============================================================
    // Scenario: normal_carry_propagate
    // ORsel = 0, standard carry recurrence
    // Use operands that propagate carry: 1+0 with carry_in=1
    // ============================================================
    check_scenario("normal_carry_propagate",
                   8'b00000001,  // x
                   8'b00000000,  // y
                   1'b1,         // carry_in
                   1'b0,         // ORsel = 0 (normal mode)
                   1'b1);        // XORsel = 1

    // ============================================================
    // Scenario: normal_carry_kill
    // ORsel = 0, standard carry recurrence
    // Use operands that kill carry: 0+0 with carry_in=1
    // ============================================================
    check_scenario("normal_carry_kill",
                   8'b00000000,  // x
                   8'b00000000,  // y
                   1'b1,         // carry_in
                   1'b0,         // ORsel = 0 (normal mode)
                   1'b1);        // XORsel = 1

    // ============================================================
    // Scenario: or_mode_nonzero
    // ORsel = 1, next carry = OR of operand bits
    // Use operands with non-zero OR result
    // ============================================================
    check_scenario("or_mode_nonzero",
                   8'b10101010,  // x
                   8'b01010101,  // y
                   1'b0,         // carry_in
                   1'b1,         // ORsel = 1 (OR mode)
                   1'b1);        // XORsel = 1

    // ============================================================
    // Scenario: or_mode_zero
    // ORsel = 1, next carry = OR of operand bits
    // Use operands with zero OR result (both zero)
    // ============================================================
    check_scenario("or_mode_zero",
                   8'b00000000,  // x
                   8'b00000000,  // y
                   1'b1,         // carry_in
                   1'b1,         // ORsel = 1 (OR mode)
                   1'b1);        // XORsel = 1

    // ============================================================
    // Scenario: or_mode_without_incoming_carry
    // ORsel = 1, next carry = OR of operand bits
    // Verify carry propagation with carry_in=0
    // ============================================================
    check_scenario("or_mode_without_incoming_carry",
                   8'b11110000,  // x
                   8'b00001111,  // y
                   1'b0,         // carry_in = 0
                   1'b1,         // ORsel = 1 (OR mode)
                   1'b1);        // XORsel = 1

    // ============================================================
    // Scenario: or_mode_with_incoming_carry_ignored
    // ORsel = 1, next carry = OR of operand bits
    // Verify that carry_in does not affect subsequent carry bits
    // carry_out[0] = or_val[0], carry_out[i+1] = or_val[i]
    // ============================================================
    check_scenario("or_mode_with_incoming_carry_ignored",
                   8'b11110000,  // x
                   8'b00001111,  // y
                   1'b1,         // carry_in = 1 (ignored in OR mode)
                   1'b1,         // ORsel = 1 (OR mode)
                   1'b1);        // XORsel = 1

    // ============================================================
    // Additional corner case: normal mode with XORsel=0
    // ============================================================
    check_scenario("normal_mode_xorsel_zero",
                   8'b10101010,  // x
                   8'b01010101,  // y
                   1'b1,         // carry_in
                   1'b0,         // ORsel = 0 (normal mode)
                   1'b0);        // XORsel = 0 (z = xor_result without carry)

    // ============================================================
    // Additional corner case: OR mode with XORsel=0
    // ============================================================
    check_scenario("or_mode_xorsel_zero",
                   8'b10101010,  // x
                   8'b01010101,  // y
                   1'b1,         // carry_in
                   1'b1,         // ORsel = 1 (OR mode)
                   1'b0);        // XORsel = 0 (z = xor_result without carry)

    // All checks passed
    $display("PASS: [REQ_CARRY_PROPAGATION_WITH_ORSEL]");
    $finish;
  end

endmodule
