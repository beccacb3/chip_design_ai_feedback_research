`timescale 1ns / 1ps

module tb_REQ_BITWISE_OR;

  // ---------------------------------------------------------------------------
  // Parameters and constants
  // ---------------------------------------------------------------------------
  localparam ADDER_WIDTH = 8;
  localparam CLK_PERIOD   = 10;  // not strictly needed for combinational checks,
                                 // but used for stimulus timing

  // ---------------------------------------------------------------------------
  // DUT signals
  // ---------------------------------------------------------------------------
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

  // ---------------------------------------------------------------------------
  // DUT instantiation
  // ---------------------------------------------------------------------------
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

  // ---------------------------------------------------------------------------
  // Helper function: compute expected bitwise OR
  // ---------------------------------------------------------------------------
  function automatic logic [ADDER_WIDTH-1:0] expected_or(
    input logic [ADDER_WIDTH-1:0] a,
    input logic [ADDER_WIDTH-1:0] b
  );
    expected_or = a | b;
  endfunction

  // ---------------------------------------------------------------------------
  // Check task: compare or_result against expected value
  // ---------------------------------------------------------------------------
  task automatic check_or_result(
    input string        scenario,
    input logic [ADDER_WIDTH-1:0] exp_val
  );
    // Allow a small propagation delay for combinational logic
    #1;
    if (or_result !== exp_val) begin
      $fatal(1, "FAIL: [REQ_BITWISE_OR] Scenario '%s': or_result = %h, expected = %h",
             scenario, or_result, exp_val);
    end
  endtask

  // ---------------------------------------------------------------------------
  // Stimulus task: apply inputs and check or_result
  // ---------------------------------------------------------------------------
  task automatic apply_and_check(
    input string        scenario,
    input logic [ADDER_WIDTH-1:0] x_val,
    input logic [ADDER_WIDTH-1:0] y_val
  );
    logic [ADDER_WIDTH-1:0] exp;
    x <= x_val;
    y <= y_val;
    // Keep other inputs at inactive values; they should not affect or_result
    carry_in <= 1'b0;
    ORsel    <= 1'b0;
    XORsel   <= 1'b0;
    #(CLK_PERIOD);
    exp = expected_or(x_val, y_val);
    check_or_result(scenario, exp);
  endtask

  // ---------------------------------------------------------------------------
  // Main test sequence
  // ---------------------------------------------------------------------------
  initial begin
    // Initialize all inputs to known values
    x        <= '0;
    y        <= '0;
    carry_in <= 1'b0;
    ORsel    <= 1'b0;
    XORsel   <= 1'b0;

    // Wait for initial propagation
    #(CLK_PERIOD);

    // -----------------------------------------------------------------------
    // Scenario: or_operands_nonzero
    // -----------------------------------------------------------------------
    apply_and_check("or_operands_nonzero_a", 8'hA5, 8'h5A);
    apply_and_check("or_operands_nonzero_b", 8'h33, 8'h0F);
    apply_and_check("or_operands_nonzero_c", 8'hF0, 8'h0F);
    apply_and_check("or_operands_nonzero_d", 8'h12, 8'h34);

    // -----------------------------------------------------------------------
    // Scenario: or_operand_zero
    // -----------------------------------------------------------------------
    apply_and_check("or_operand_zero_x_zero", 8'h00, 8'hFF);
    apply_and_check("or_operand_zero_y_zero", 8'hFF, 8'h00);
    apply_and_check("or_operand_zero_both_zero", 8'h00, 8'h00);

    // -----------------------------------------------------------------------
    // Scenario: or_all_ones
    // -----------------------------------------------------------------------
    apply_and_check("or_all_ones_both", 8'hFF, 8'hFF);
    apply_and_check("or_all_ones_x_ones", 8'hFF, 8'h00);
    apply_and_check("or_all_ones_y_ones", 8'h00, 8'hFF);

    // -----------------------------------------------------------------------
    // Additional corner: toggle ORsel and XORsel to ensure they do not
    // corrupt or_result (spec says or_result is purely combinational from x,y)
    // -----------------------------------------------------------------------
    x        <= 8'hA5;
    y        <= 8'h5A;
    carry_in <= 1'b1;
    ORsel    <= 1'b1;
    XORsel   <= 1'b1;
    #(CLK_PERIOD);
    check_or_result("or_sel_toggled", expected_or(8'hA5, 8'h5A));

    // -----------------------------------------------------------------------
    // All checks passed
    // -----------------------------------------------------------------------
    $display("PASS: [REQ_BITWISE_OR]");
    $finish;
  end

endmodule
