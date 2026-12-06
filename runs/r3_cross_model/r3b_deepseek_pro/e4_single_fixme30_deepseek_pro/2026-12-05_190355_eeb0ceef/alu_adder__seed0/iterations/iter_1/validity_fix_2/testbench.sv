// Self-checking testbench for alu_adder module
// Tests all requirement groups: REQ_BITWISE_AND, REQ_BITWISE_OR, REQ_BITWISE_XOR,
// REQ_CARRY_IN_INIT, REQ_ADDITION_WITH_XORSEL, REQ_CARRY_PROPAGATION_WITH_ORSEL
//
// The specification describes carry_out and z as register arrays, implying
// sequential (clocked) behavior. This testbench provides a clock and applies
// stimulus on one edge, sampling outputs on the opposite edge to avoid races.

`timescale 1ns / 1ps

module alu_adder_tb;

  // DUT parameters
  localparam ADDER_WIDTH = 8;

  // Testbench clock and control
  logic clk;
  logic rst_n;

  // DUT signals
  logic [ADDER_WIDTH - 1 :0] x;
  logic [ADDER_WIDTH - 1 :0] y;
  logic                      carry_in;
  logic                      ORsel;
  logic                      XORsel;
  wire  [ADDER_WIDTH - 1 :0] xor_result;
  wire  [ADDER_WIDTH - 1 :0] or_result;
  wire  [ADDER_WIDTH - 1 :0] and_result;
  wire  [ADDER_WIDTH     :0] carry_out;
  wire  [ADDER_WIDTH - 1 :0] z;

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

  // Clock generation: 10ns period (100 MHz)
  initial begin
    clk = 1'b0;
    forever #5 clk = ~clk;
  end

  // Expected value computation functions
  function automatic logic [ADDER_WIDTH-1:0] expected_and(input logic [ADDER_WIDTH-1:0] a, b);
    return a & b;
  endfunction

  function automatic logic [ADDER_WIDTH-1:0] expected_or(input logic [ADDER_WIDTH-1:0] a, b);
    return a | b;
  endfunction

  function automatic logic [ADDER_WIDTH-1:0] expected_xor(input logic [ADDER_WIDTH-1:0] a, b);
    return a ^ b;
  endfunction

  // Compute expected z and carry_out based on specification
  task automatic compute_expected(
    input  logic [ADDER_WIDTH-1:0] a,
    input  logic [ADDER_WIDTH-1:0] b,
    input  logic                   cin,
    input  logic                   or_sel,
    input  logic                   xor_sel,
    output logic [ADDER_WIDTH-1:0] exp_z,
    output logic [ADDER_WIDTH:0]   exp_carry
  );
    logic [ADDER_WIDTH-1:0] xor_ab;
    logic [ADDER_WIDTH-1:0] and_ab;
    logic [ADDER_WIDTH-1:0] or_ab;
    logic [ADDER_WIDTH:0]   carry_chain;
    integer i;

    xor_ab = a ^ b;
    and_ab = a & b;
    or_ab  = a | b;

    // carry_out[0] = carry_in (REQ_CARRY_IN_INIT)
    carry_chain[0] = cin;

    // Bit-by-bit computation
    for (i = 0; i < ADDER_WIDTH; i = i + 1) begin
      // Compute z[i] based on XORsel (REQ_ADDITION_WITH_XORSEL)
      if (xor_sel)
        exp_z[i] = xor_ab[i] ^ carry_chain[i];
      else
        exp_z[i] = xor_ab[i];

      // Compute next carry based on ORsel (REQ_CARRY_PROPAGATION_WITH_ORSEL)
      if (or_sel)
        carry_chain[i+1] = or_ab[i];
      else
        carry_chain[i+1] = and_ab[i] | (or_ab[i] & carry_chain[i]);
    end

    exp_carry = carry_chain;
  endtask

  // Check and report task for bitwise results
  task automatic check_result(
    input string check_name,
    input string req_id,
    input logic [ADDER_WIDTH-1:0] actual,
    input logic [ADDER_WIDTH-1:0] expected
  );
    if (actual !== expected) begin
      $fatal(1, "FAIL [%s] %s: actual=%h expected=%h", req_id, check_name, actual, expected);
    end
  endtask

  // Check and report task for carry_out
  task automatic check_carry_out(
    input string check_name,
    input string req_id,
    input logic [ADDER_WIDTH:0] actual,
    input logic [ADDER_WIDTH:0] expected
  );
    if (actual !== expected) begin
      $fatal(1, "FAIL [%s] %s: actual=%h expected=%h", req_id, check_name, actual, expected);
    end
  endtask

  // Apply stimulus on negedge, then wait one full clock cycle for registered
  // outputs to update. Sampling is done on the following negedge.
  task automatic apply_stimulus(
    input logic [ADDER_WIDTH-1:0] x_val,
    input logic [ADDER_WIDTH-1:0] y_val,
    input logic                   cin_val,
    input logic                   or_sel_val,
    input logic                   xor_sel_val
  );
    @(negedge clk);
    x        = x_val;
    y        = y_val;
    carry_in = cin_val;
    ORsel    = or_sel_val;
    XORsel   = xor_sel_val;
    // Wait one full clock cycle for registered outputs to settle
    @(negedge clk);
  endtask

  // Test procedures
  initial begin
    logic [ADDER_WIDTH-1:0] exp_z;
    logic [ADDER_WIDTH:0]   exp_carry;
    logic [ADDER_WIDTH-1:0] exp_and;
    logic [ADDER_WIDTH-1:0] exp_or;
    logic [ADDER_WIDTH-1:0] exp_xor;

    $display("Starting alu_adder testbench...");

    // Initialize inputs
    x        = '0;
    y        = '0;
    carry_in = 1'b0;
    ORsel    = 1'b0;
    XORsel   = 1'b0;

    // Wait for a few clock cycles to ensure DUT is out of any initial state
    repeat (3) @(negedge clk);

    // =============================================
    // REQ_BITWISE_AND tests
    // =============================================
    $display("Testing REQ_BITWISE_AND...");

    // and_operands_nonzero
    apply_stimulus(8'h55, 8'hAA, 1'b0, 1'b0, 1'b0);
    exp_and = expected_and(8'h55, 8'hAA);
    check_result("and_operands_nonzero", "REQ_BITWISE_AND", and_result, exp_and);

    // and_operand_zero
    apply_stimulus(8'h00, 8'hFF, 1'b0, 1'b0, 1'b0);
    exp_and = expected_and(8'h00, 8'hFF);
    check_result("and_operand_zero", "REQ_BITWISE_AND", and_result, exp_and);

    // and_all_ones
    apply_stimulus(8'hFF, 8'hFF, 1'b0, 1'b0, 1'b0);
    exp_and = expected_and(8'hFF, 8'hFF);
    check_result("and_all_ones", "REQ_BITWISE_AND", and_result, exp_and);

    // =============================================
    // REQ_BITWISE_OR tests
    // =============================================
    $display("Testing REQ_BITWISE_OR...");

    // or_operands_nonzero
    apply_stimulus(8'h55, 8'hAA, 1'b0, 1'b0, 1'b0);
    exp_or = expected_or(8'h55, 8'hAA);
    check_result("or_operands_nonzero", "REQ_BITWISE_OR", or_result, exp_or);

    // or_operand_zero
    apply_stimulus(8'h00, 8'hFF, 1'b0, 1'b0, 1'b0);
    exp_or = expected_or(8'h00, 8'hFF);
    check_result("or_operand_zero", "REQ_BITWISE_OR", or_result, exp_or);

    // or_all_ones
    apply_stimulus(8'hFF, 8'h00, 1'b0, 1'b0, 1'b0);
    exp_or = expected_or(8'hFF, 8'h00);
    check_result("or_all_ones", "REQ_BITWISE_OR", or_result, exp_or);

    // =============================================
    // REQ_BITWISE_XOR tests
    // =============================================
    $display("Testing REQ_BITWISE_XOR...");

    // xor_operands_equal
    apply_stimulus(8'hAA, 8'hAA, 1'b0, 1'b0, 1'b0);
    exp_xor = expected_xor(8'hAA, 8'hAA);
    check_result("xor_operands_equal", "REQ_BITWISE_XOR", xor_result, exp_xor);

    // xor_operands_different
    apply_stimulus(8'h55, 8'hAA, 1'b0, 1'b0, 1'b0);
    exp_xor = expected_xor(8'h55, 8'hAA);
    check_result("xor_operands_different", "REQ_BITWISE_XOR", xor_result, exp_xor);

    // xor_operand_zero
    apply_stimulus(8'h00, 8'hFF, 1'b0, 1'b0, 1'b0);
    exp_xor = expected_xor(8'h00, 8'hFF);
    check_result("xor_operand_zero", "REQ_BITWISE_XOR", xor_result, exp_xor);

    // =============================================
    // REQ_CARRY_IN_INIT tests
    // =============================================
    $display("Testing REQ_CARRY_IN_INIT...");

    // carry_in_zero
    apply_stimulus(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
    compute_expected(8'h00, 8'h00, 1'b0, 1'b0, 1'b0, exp_z, exp_carry);
    if (carry_out[0] !== 1'b0) begin
      $fatal(1, "FAIL [REQ_CARRY_IN_INIT] carry_in_zero: LSB of carry_out should be 0, got %b", carry_out[0]);
    end

    // carry_in_one
    apply_stimulus(8'h00, 8'h00, 1'b1, 1'b0, 1'b0);
    compute_expected(8'h00, 8'h00, 1'b1, 1'b0, 1'b0, exp_z, exp_carry);
    if (carry_out[0] !== 1'b1) begin
      $fatal(1, "FAIL [REQ_CARRY_IN_INIT] carry_in_one: LSB of carry_out should be 1, got %b", carry_out[0]);
    end

    // =============================================
    // REQ_ADDITION_WITH_XORSEL tests
    // =============================================
    $display("Testing REQ_ADDITION_WITH_XORSEL...");

    // xorsel_disabled (XORsel=0): z should be x ^ y
    apply_stimulus(8'h55, 8'hAA, 1'b0, 1'b0, 1'b0);
    compute_expected(8'h55, 8'hAA, 1'b0, 1'b0, 1'b0, exp_z, exp_carry);
    check_result("xorsel_disabled", "REQ_ADDITION_WITH_XORSEL", z, exp_z);

    // xorsel_enabled (XORsel=1): z should be (x^y) ^ carry_chain
    apply_stimulus(8'h55, 8'hAA, 1'b0, 1'b0, 1'b1);
    compute_expected(8'h55, 8'hAA, 1'b0, 1'b0, 1'b1, exp_z, exp_carry);
    check_result("xorsel_enabled", "REQ_ADDITION_WITH_XORSEL", z, exp_z);

    // xorsel_disabled_with_carry (carry should not affect z)
    apply_stimulus(8'h55, 8'hAA, 1'b1, 1'b0, 1'b0);
    compute_expected(8'h55, 8'hAA, 1'b1, 1'b0, 1'b0, exp_z, exp_carry);
    check_result("xorsel_disabled_with_carry", "REQ_ADDITION_WITH_XORSEL", z, exp_z);

    // xorsel_enabled_with_carry (carry should affect z)
    apply_stimulus(8'h55, 8'hAA, 1'b1, 1'b0, 1'b1);
    compute_expected(8'h55, 8'hAA, 1'b1, 1'b0, 1'b1, exp_z, exp_carry);
    check_result("xorsel_enabled_with_carry", "REQ_ADDITION_WITH_XORSEL", z, exp_z);

    // =============================================
    // REQ_CARRY_PROPAGATION_WITH_ORSEL tests
    // =============================================
    $display("Testing REQ_CARRY_PROPAGATION_WITH_ORSEL...");

    // normal_carry_generate: both bits 1, carry should generate
    apply_stimulus(8'hFF, 8'hFF, 1'b0, 1'b0, 1'b1);
    compute_expected(8'hFF, 8'hFF, 1'b0, 1'b0, 1'b1, exp_z, exp_carry);
    check_carry_out("normal_carry_generate", "REQ_CARRY_PROPAGATION_WITH_ORSEL", carry_out, exp_carry);

    // normal_carry_propagate: one bit 1, carry_in=1, carry should propagate
    apply_stimulus(8'hFF, 8'h00, 1'b1, 1'b0, 1'b1);
    compute_expected(8'hFF, 8'h00, 1'b1, 1'b0, 1'b1, exp_z, exp_carry);
    check_carry_out("normal_carry_propagate", "REQ_CARRY_PROPAGATION_WITH_ORSEL", carry_out, exp_carry);

    // normal_carry_kill: both bits 0, carry should be killed
    apply_stimulus(8'h00, 8'h00, 1'b1, 1'b0, 1'b1);
    compute_expected(8'h00, 8'h00, 1'b1, 1'b0, 1'b1, exp_z, exp_carry);
    check_carry_out("normal_carry_kill", "REQ_CARRY_PROPAGATION_WITH_ORSEL", carry_out, exp_carry);

    // or_mode_nonzero: ORsel=1, carry should be bitwise OR
    apply_stimulus(8'h55, 8'hAA, 1'b0, 1'b1, 1'b1);
    compute_expected(8'h55, 8'hAA, 1'b0, 1'b1, 1'b1, exp_z, exp_carry);
    check_carry_out("or_mode_nonzero", "REQ_CARRY_PROPAGATION_WITH_ORSEL", carry_out, exp_carry);

    // or_mode_zero: ORsel=1 with zero operands
    apply_stimulus(8'h00, 8'h00, 1'b0, 1'b1, 1'b1);
    compute_expected(8'h00, 8'h00, 1'b0, 1'b1, 1'b1, exp_z, exp_carry);
    check_carry_out("or_mode_zero", "REQ_CARRY_PROPAGATION_WITH_ORSEL", carry_out, exp_carry);

    // or_mode_without_incoming_carry: ORsel=1, carry_in should not affect carry chain
    apply_stimulus(8'h00, 8'h00, 1'b1, 1'b1, 1'b1);
    compute_expected(8'h00, 8'h00, 1'b1, 1'b1, 1'b1, exp_z, exp_carry);
    check_carry_out("or_mode_without_incoming_carry", "REQ_CARRY_PROPAGATION_WITH_ORSEL", carry_out, exp_carry);

    // Additional comprehensive test: full addition with carry propagation
    apply_stimulus(8'h01, 8'h01, 1'b0, 1'b0, 1'b1);
    compute_expected(8'h01, 8'h01, 1'b0, 1'b0, 1'b1, exp_z, exp_carry);
    check_result("full_add_no_carry_in", "REQ_ADDITION_WITH_XORSEL", z, exp_z);
    check_carry_out("full_add_no_carry_in_cout", "REQ_CARRY_PROPAGATION_WITH_ORSEL", carry_out, exp_carry);

    // Test with maximum values
    apply_stimulus(8'hFF, 8'h01, 1'b0, 1'b0, 1'b1);
    compute_expected(8'hFF, 8'h01, 1'b0, 1'b0, 1'b1, exp_z, exp_carry);
    check_result("max_plus_one", "REQ_ADDITION_WITH_XORSEL", z, exp_z);
    check_carry_out("max_plus_one_cout", "REQ_CARRY_PROPAGATION_WITH_ORSEL", carry_out, exp_carry);

    // Test ORsel and XORsel combinations
    apply_stimulus(8'h33, 8'h0F, 1'b1, 1'b1, 1'b0);
    compute_expected(8'h33, 8'h0F, 1'b1, 1'b1, 1'b0, exp_z, exp_carry);
    check_result("orsel_xorsel_combo", "REQ_ADDITION_WITH_XORSEL", z, exp_z);
    check_carry_out("orsel_xorsel_combo_cout", "REQ_CARRY_PROPAGATION_WITH_ORSEL", carry_out, exp_carry);

    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
