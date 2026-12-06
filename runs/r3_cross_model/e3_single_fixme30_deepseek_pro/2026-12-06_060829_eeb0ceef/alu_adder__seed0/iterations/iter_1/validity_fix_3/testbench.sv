// Self-checking testbench for alu_adder module
// Tests all behaviors and corner cases per specification

module tb_alu_adder;

  // DUT parameters
  parameter ADDER_WIDTH = 8;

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

  // Task to compute expected carry chain and sum
  // Based on specification:
  //   carry[0] = carry_in
  //   When ORsel=0: carry[i+1] = XandY[i] | (XxorY[i] & carry[i])  (standard full-adder carry)
  //   When ORsel=1: carry[i+1] = XorY[i]
  //   When XORsel=1: z[i] = XxorY[i] ^ carry[i]
  //   When XORsel=0: z[i] = XxorY[i]
  task automatic compute_expected(
    input  [ADDER_WIDTH-1:0] a,
    input  [ADDER_WIDTH-1:0] b,
    input                    cin,
    input                    or_sel,
    input                    xor_sel,
    output [ADDER_WIDTH-1:0] sum,
    output [ADDER_WIDTH:0]   cout
  );
    logic [ADDER_WIDTH-1:0] xor_ab;
    logic [ADDER_WIDTH-1:0] and_ab;
    logic [ADDER_WIDTH-1:0] or_ab;
    logic [ADDER_WIDTH:0]   carry;
    integer i;

    xor_ab = a ^ b;
    and_ab = a & b;
    or_ab  = a | b;

    carry[0] = cin;

    for (i = 0; i < ADDER_WIDTH; i = i + 1) begin
      // Compute sum bit based on XORsel
      if (xor_sel == 1'b1)
        sum[i] = xor_ab[i] ^ carry[i];
      else
        sum[i] = xor_ab[i];

      // Compute next carry bit based on ORsel
      if (or_sel == 1'b1)
        carry[i+1] = or_ab[i];
      else
        // Standard full-adder carry: G + P·Cin where G=AND, P=XOR
        carry[i+1] = and_ab[i] | (xor_ab[i] & carry[i]);
    end

    cout = carry;
  endtask

  // Task to apply stimulus and check results
  task automatic check_operation(
    input [ADDER_WIDTH-1:0] a,
    input [ADDER_WIDTH-1:0] b,
    input                   cin,
    input                   or_sel,
    input                   xor_sel,
    input string            test_name
  );
    logic [ADDER_WIDTH-1:0] expected_z;
    logic [ADDER_WIDTH:0]   expected_carry;
    logic [ADDER_WIDTH-1:0] exp_xor;
    logic [ADDER_WIDTH-1:0] exp_or;
    logic [ADDER_WIDTH-1:0] exp_and;

    // Apply stimulus
    x        = a;
    y        = b;
    carry_in = cin;
    ORsel    = or_sel;
    XORsel   = xor_sel;

    // Allow combinational logic to settle
    #1;

    // Compute expected bitwise results
    exp_xor = a ^ b;
    exp_or  = a | b;
    exp_and = a & b;

    // Compute expected carry chain and sum
    compute_expected(a, b, cin, or_sel, xor_sel, expected_z, expected_carry);

    // Check bitwise XOR result [REQ_BITWISE_XOR]
    if (xor_result !== exp_xor) begin
      $fatal(1, "FAIL [REQ_BITWISE_XOR]: %s - xor_result mismatch. Got %h, expected %h",
             test_name, xor_result, exp_xor);
    end

    // Check bitwise OR result [REQ_BITWISE_OR]
    if (or_result !== exp_or) begin
      $fatal(1, "FAIL [REQ_BITWISE_OR]: %s - or_result mismatch. Got %h, expected %h",
             test_name, or_result, exp_or);
    end

    // Check bitwise AND result [REQ_BITWISE_AND]
    if (and_result !== exp_and) begin
      $fatal(1, "FAIL [REQ_BITWISE_AND]: %s - and_result mismatch. Got %h, expected %h",
             test_name, and_result, exp_and);
    end

    // Check carry_out [REQ_CARRY_IN_INIT] [REQ_CARRY_PROPAGATION_WITH_ORSEL]
    if (carry_out !== expected_carry) begin
      $fatal(1, "FAIL [REQ_CARRY_PROPAGATION_WITH_ORSEL]: %s - carry_out mismatch. Got %h, expected %h",
             test_name, carry_out, expected_carry);
    end

    // Check sum z [REQ_ADDITION_WITH_XORSEL]
    if (z !== expected_z) begin
      $fatal(1, "FAIL [REQ_ADDITION_WITH_XORSEL]: %s - z mismatch. Got %h, expected %h",
             test_name, z, expected_z);
    end
  endtask

  // Test stimulus generation
  initial begin
    // Initialize inputs
    x        = '0;
    y        = '0;
    carry_in = 1'b0;
    ORsel    = 1'b0;
    XORsel   = 1'b0;
    #1;

    // ============================================
    // [REQ_BITWISE_AND] Tests
    // ============================================
    // and_operands_nonzero
    check_operation(8'hA5, 8'h5A, 1'b0, 1'b0, 1'b0, "AND_nonzero");
    // and_operand_zero
    check_operation(8'h00, 8'hFF, 1'b0, 1'b0, 1'b0, "AND_zero");
    // and_all_ones
    check_operation(8'hFF, 8'hFF, 1'b0, 1'b0, 1'b0, "AND_all_ones");

    // ============================================
    // [REQ_BITWISE_OR] Tests
    // ============================================
    // or_operands_nonzero
    check_operation(8'hA5, 8'h5A, 1'b0, 1'b0, 1'b0, "OR_nonzero");
    // or_operand_zero
    check_operation(8'h00, 8'hFF, 1'b0, 1'b0, 1'b0, "OR_zero");
    // or_all_ones
    check_operation(8'hFF, 8'h00, 1'b0, 1'b0, 1'b0, "OR_all_ones");

    // ============================================
    // [REQ_BITWISE_XOR] Tests
    // ============================================
    // xor_operands_equal
    check_operation(8'hA5, 8'hA5, 1'b0, 1'b0, 1'b0, "XOR_equal");
    // xor_operands_different
    check_operation(8'hA5, 8'h5A, 1'b0, 1'b0, 1'b0, "XOR_different");
    // xor_operand_zero
    check_operation(8'h00, 8'hFF, 1'b0, 1'b0, 1'b0, "XOR_zero");

    // ============================================
    // [REQ_CARRY_IN_INIT] Tests
    // ============================================
    // carry_in_zero
    check_operation(8'h01, 8'h01, 1'b0, 1'b0, 1'b1, "CARRY_IN_zero");
    // carry_in_one
    check_operation(8'h01, 8'h01, 1'b1, 1'b0, 1'b1, "CARRY_IN_one");

    // ============================================
    // [REQ_ADDITION_WITH_XORSEL] Tests
    // ============================================
    // xorsel_enabled (XORsel=1, carry_in=0)
    check_operation(8'h03, 8'h05, 1'b0, 1'b0, 1'b1, "XORSEL_enabled");
    // xorsel_disabled (XORsel=0, carry_in=0)
    check_operation(8'h03, 8'h05, 1'b0, 1'b0, 1'b0, "XORSEL_disabled");
    // xorsel_enabled_with_carry (XORsel=1, carry_in=1)
    check_operation(8'h03, 8'h05, 1'b1, 1'b0, 1'b1, "XORSEL_enabled_carry");
    // xorsel_disabled_with_carry (XORsel=0, carry_in=1)
    check_operation(8'h03, 8'h05, 1'b1, 1'b0, 1'b0, "XORSEL_disabled_carry");

    // ============================================
    // [REQ_CARRY_PROPAGATION_WITH_ORSEL] Tests
    // ============================================
    // normal_carry_generate (ORsel=0, XORsel=1, carry_in=0)
    // 0xFF + 0x01 should generate carry through all bits
    check_operation(8'hFF, 8'h01, 1'b0, 1'b0, 1'b1, "CARRY_generate");

    // normal_carry_propagate (ORsel=0, XORsel=1, carry_in=1)
    // 0xAA + 0x55 = 0xFF, with carry_in=1 should propagate
    check_operation(8'hAA, 8'h55, 1'b1, 1'b0, 1'b1, "CARRY_propagate");

    // normal_carry_kill (ORsel=0, XORsel=1, carry_in=1)
    // 0x00 + 0x00 with carry_in=1, no carry generation
    check_operation(8'h00, 8'h00, 1'b1, 1'b0, 1'b1, "CARRY_kill");

    // or_mode_nonzero (ORsel=1, XORsel=1)
    check_operation(8'hA5, 8'h5A, 1'b0, 1'b1, 1'b1, "OR_mode_nonzero");

    // or_mode_zero (ORsel=1, XORsel=1, zero operands)
    check_operation(8'h00, 8'h00, 1'b0, 1'b1, 1'b1, "OR_mode_zero");

    // or_mode_without_incoming_carry (ORsel=1, XORsel=1, carry_in=1)
    // In OR mode, carry propagation ignores incoming carry
    check_operation(8'h00, 8'h00, 1'b1, 1'b1, 1'b1, "OR_mode_no_carry");

    // Additional corner cases
    // Maximum values with carry
    check_operation(8'hFF, 8'hFF, 1'b1, 1'b0, 1'b1, "MAX_vals_carry");

    // Alternating bits
    check_operation(8'h55, 8'hAA, 1'b0, 1'b0, 1'b1, "ALT_bits");

    // Single bit operations
    check_operation(8'h01, 8'h01, 1'b0, 1'b0, 1'b1, "SINGLE_bit");

    // OR mode with all ones
    check_operation(8'hFF, 8'hFF, 1'b0, 1'b1, 1'b1, "OR_mode_all_ones");

    // XORsel=0, ORsel=1 combination
    check_operation(8'hA5, 8'h5A, 1'b0, 1'b1, 1'b0, "XOR0_OR1");

    // XORsel=1, ORsel=0 with zero carry
    check_operation(8'h12, 8'h34, 1'b0, 1'b0, 1'b1, "XOR1_OR0_nocarry");

    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
