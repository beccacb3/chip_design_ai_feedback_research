module alu_select_tb;

  // Inputs
  reg ctl_alu_oe;
  reg ctl_alu_shift_oe;
  reg ctl_alu_op2_oe;
  reg ctl_alu_res_oe;
  reg ctl_alu_op1_oe;
  reg ctl_alu_bs_oe;
  reg ctl_alu_op1_sel_bus;
  reg ctl_alu_op1_sel_low;
  reg ctl_alu_op1_sel_zero;
  reg ctl_alu_op2_sel_zero;
  reg ctl_alu_op2_sel_bus;
  reg ctl_alu_op2_sel_lq;
  reg ctl_alu_sel_op2_neg;
  reg ctl_alu_sel_op2_high;
  reg ctl_alu_core_R;
  reg ctl_alu_core_V;
  reg ctl_alu_core_S;

  // Outputs
  wire alu_oe;
  wire alu_shift_oe;
  wire alu_op2_oe;
  wire alu_res_oe;
  wire alu_op1_oe;
  wire alu_bs_oe;
  wire alu_op1_sel_bus;
  wire alu_op1_sel_low;
  wire alu_op1_sel_zero;
  wire alu_op2_sel_zero;
  wire alu_op2_sel_bus;
  wire alu_op2_sel_lq;
  wire alu_sel_op2_neg;
  wire alu_sel_op2_high;
  wire alu_core_R;
  wire alu_core_V;
  wire alu_core_S;

  // Instantiate the Unit Under Test (UUT)
  alu_select uut (
    .ctl_alu_oe(ctl_alu_oe),
    .ctl_alu_shift_oe(ctl_alu_shift_oe),
    .ctl_alu_op2_oe(ctl_alu_op2_oe),
    .ctl_alu_res_oe(ctl_alu_res_oe),
    .ctl_alu_op1_oe(ctl_alu_op1_oe),
    .ctl_alu_bs_oe(ctl_alu_bs_oe),
    .ctl_alu_op1_sel_bus(ctl_alu_op1_sel_bus),
    .ctl_alu_op1_sel_low(ctl_alu_op1_sel_low),
    .ctl_alu_op1_sel_zero(ctl_alu_op1_sel_zero),
    .ctl_alu_op2_sel_zero(ctl_alu_op2_sel_zero),
    .ctl_alu_op2_sel_bus(ctl_alu_op2_sel_bus),
    .ctl_alu_op2_sel_lq(ctl_alu_op2_sel_lq),
    .ctl_alu_sel_op2_neg(ctl_alu_sel_op2_neg),
    .ctl_alu_sel_op2_high(ctl_alu_sel_op2_high),
    .ctl_alu_core_R(ctl_alu_core_R),
    .ctl_alu_core_V(ctl_alu_core_V),
    .ctl_alu_core_S(ctl_alu_core_S),
    .alu_oe(alu_oe),
    .alu_shift_oe(alu_shift_oe),
    .alu_op2_oe(alu_op2_oe),
    .alu_res_oe(alu_res_oe),
    .alu_op1_oe(alu_op1_oe),
    .alu_bs_oe(alu_bs_oe),
    .alu_op1_sel_bus(alu_op1_sel_bus),
    .alu_op1_sel_low(alu_op1_sel_low),
    .alu_op1_sel_zero(alu_op1_sel_zero),
    .alu_op2_sel_zero(alu_op2_sel_zero),
    .alu_op2_sel_bus(alu_op2_sel_bus),
    .alu_op2_sel_lq(alu_op2_sel_lq),
    .alu_sel_op2_neg(alu_sel_op2_neg),
    .alu_sel_op2_high(alu_sel_op2_high),
    .alu_core_R(alu_core_R),
    .alu_core_V(alu_core_V),
    .alu_core_S(alu_core_S)
  );

  initial begin
    // Test case: oe_all_low [REQ_OUTPUT_ENABLES]
    ctl_alu_oe = 0;
    ctl_alu_shift_oe = 0;
    ctl_alu_op2_oe = 0;
    ctl_alu_res_oe = 0;
    ctl_alu_op1_oe = 0;
    ctl_alu_bs_oe = 0;
    #10;
    if (alu_oe !== 0 || alu_shift_oe !== 0 || alu_op2_oe !== 0 || alu_res_oe !== 0 || alu_op1_oe !== 0 || alu_bs_oe !== 0) begin
      $fatal(1, "FAIL: Output enables not all low [REQ_OUTPUT_ENABLES]");
    end

    // Test case: oe_all_high [REQ_OUTPUT_ENABLES]
    ctl_alu_oe = 1;
    ctl_alu_shift_oe = 1;
    ctl_alu_op2_oe = 1;
    ctl_alu_res_oe = 1;
    ctl_alu_op1_oe = 1;
    ctl_alu_bs_oe = 1;
    #10;
    if (alu_oe !== 1 || alu_shift_oe !== 1 || alu_op2_oe !== 1 || alu_res_oe !== 1 || alu_op1_oe !== 1 || alu_bs_oe !== 1) begin
      $fatal(1, "FAIL: Output enables not all high [REQ_OUTPUT_ENABLES]");
    end

    // Test case: op1_bus_sel [REQ_OPERAND_SELECTS]
    ctl_alu_op1_sel_bus = 1;
    ctl_alu_op1_sel_low = 0;
    ctl_alu_op1_sel_zero = 0;
    #10;
    if (alu_op1_sel_bus !== 1 || alu_op1_sel_low !== 0 || alu_op1_sel_zero !== 0) begin
      $fatal(1, "FAIL: Operand 1 bus select failed [REQ_OPERAND_SELECTS]");
    end

    // Test case: op1_low_sel [REQ_OPERAND_SELECTS]
    ctl_alu_op1_sel_bus = 0;
    ctl_alu_op1_sel_low = 1;
    ctl_alu_op1_sel_zero = 0;
    #10;
    if (alu_op1_sel_bus !== 0 || alu_op1_sel_low !== 1 || alu_op1_sel_zero !== 0) begin
      $fatal(1, "FAIL: Operand 1 low select failed [REQ_OPERAND_SELECTS]");
    end

    // Test case: op1_zero_sel [REQ_OPERAND_SELECTS]
    ctl_alu_op1_sel_bus = 0;
    ctl_alu_op1_sel_low = 0;
    ctl_alu_op1_sel_zero = 1;
    #10;
    if (alu_op1_sel_bus !== 0 || alu_op1_sel_low !== 0 || alu_op1_sel_zero !== 1) begin
      $fatal(1, "FAIL: Operand 1 zero select failed [REQ_OPERAND_SELECTS]");
    end

    // Test case: op2_zero_sel [REQ_OPERAND_SELECTS]
    ctl_alu_op2_sel_zero = 1;
    ctl_alu_op2_sel_bus = 0;
    ctl_alu_op2_sel_lq = 0;
    #10;
    if (alu_op2_sel_zero !== 1 || alu_op2_sel_bus !== 0 || alu_op2_sel_lq !== 0) begin
      $fatal(1, "FAIL: Operand 2 zero select failed [REQ_OPERAND_SELECTS]");
    end

    // Test case: op2_bus_sel [REQ_OPERAND_SELECTS]
    ctl_alu_op2_sel_zero = 0;
    ctl_alu_op2_sel_bus = 1;
    ctl_alu_op2_sel_lq = 0;
    #10;
    if (alu_op2_sel_zero !== 0 || alu_op2_sel_bus !== 1 || alu_op2_sel_lq !== 0) begin
      $fatal(1, "FAIL: Operand 2 bus select failed [REQ_OPERAND_SELECTS]");
    end

    // Test case: op2_lq_sel [REQ_OPERAND_SELECTS]
    ctl_alu_op2_sel_zero = 0;
    ctl_alu_op2_sel_bus = 0;
    ctl_alu_op2_sel_lq = 1;
    #10;
    if (alu_op2_sel_zero !== 0 || alu_op2_sel_bus !== 0 || alu_op2_sel_lq !== 1) begin
      $fatal(1, "FAIL: Operand 2 lq select failed [REQ_OPERAND_SELECTS]");
    end

    // Test case: op2_neg_high [REQ_OPERAND_SELECTS]
    ctl_alu_sel_op2_neg = 1;
    ctl_alu_sel_op2_high = 1;
    #10;
    if (alu_sel_op2_neg !== 1 || alu_sel_op2_high !== 1) begin
      $fatal(1, "FAIL: Operand 2 neg/high select failed [REQ_OPERAND_SELECTS]");
    end

    // Test case: core_flags_high [REQ_CORE_FLAGS]
    ctl_alu_core_R = 1;
    ctl_alu_core_V = 1;
    ctl_alu_core_S = 1;
    #10;
    if (alu_core_R !== 1 || alu_core_V !== 1 || alu_core_S !== 1) begin
      $fatal(1, "FAIL: Core flags not all high [REQ_CORE_FLAGS]");
    end

    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
