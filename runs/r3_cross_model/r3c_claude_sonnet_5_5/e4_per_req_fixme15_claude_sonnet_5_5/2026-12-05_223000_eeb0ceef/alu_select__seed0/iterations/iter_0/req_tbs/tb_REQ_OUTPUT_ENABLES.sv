module tb_REQ_OUTPUT_ENABLES;
  reg ctl_alu_oe, ctl_alu_shift_oe, ctl_alu_op2_oe, ctl_alu_res_oe, ctl_alu_op1_oe, ctl_alu_bs_oe;
  reg [10:0] other;
  wire alu_oe, alu_shift_oe, alu_op2_oe, alu_res_oe, alu_op1_oe, alu_bs_oe;
  wire w_op1_sel_bus, w_op1_sel_low, w_op1_sel_zero, w_op2_sel_zero, w_op2_sel_bus,
       w_op2_sel_lq, w_sel_op2_neg, w_sel_op2_high, w_core_R, w_core_V, w_core_S;

  alu_select dut(
    .ctl_alu_oe(ctl_alu_oe), .ctl_alu_shift_oe(ctl_alu_shift_oe),
    .ctl_alu_op2_oe(ctl_alu_op2_oe), .ctl_alu_res_oe(ctl_alu_res_oe),
    .ctl_alu_op1_oe(ctl_alu_op1_oe), .ctl_alu_bs_oe(ctl_alu_bs_oe),
    .ctl_alu_op1_sel_bus(other[0]), .ctl_alu_op1_sel_low(other[1]),
    .ctl_alu_op1_sel_zero(other[2]), .ctl_alu_op2_sel_zero(other[3]),
    .ctl_alu_op2_sel_bus(other[4]), .ctl_alu_op2_sel_lq(other[5]),
    .ctl_alu_sel_op2_neg(other[6]), .ctl_alu_sel_op2_high(other[7]),
    .ctl_alu_core_R(other[8]), .ctl_alu_core_V(other[9]), .ctl_alu_core_S(other[10]),
    .alu_oe(alu_oe), .alu_shift_oe(alu_shift_oe), .alu_op2_oe(alu_op2_oe),
    .alu_res_oe(alu_res_oe), .alu_op1_oe(alu_op1_oe), .alu_bs_oe(alu_bs_oe),
    .alu_op1_sel_bus(w_op1_sel_bus), .alu_op1_sel_low(w_op1_sel_low),
    .alu_op1_sel_zero(w_op1_sel_zero), .alu_op2_sel_zero(w_op2_sel_zero),
    .alu_op2_sel_bus(w_op2_sel_bus), .alu_op2_sel_lq(w_op2_sel_lq),
    .alu_sel_op2_neg(w_sel_op2_neg), .alu_sel_op2_high(w_sel_op2_high),
    .alu_core_R(w_core_R), .alu_core_V(w_core_V), .alu_core_S(w_core_S));

  // v = {oe, shift_oe, op2_oe, res_oe, op1_oe, bs_oe}
  task apply_check(input [5:0] v);
    begin
      {ctl_alu_oe, ctl_alu_shift_oe, ctl_alu_op2_oe, ctl_alu_res_oe, ctl_alu_op1_oe, ctl_alu_bs_oe} = v;
      #1;
      if (alu_oe !== v[5]) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_oe mismatch for %b", v);
      if (alu_shift_oe !== v[4]) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_shift_oe mismatch for %b", v);
      if (alu_op2_oe !== v[3]) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_op2_oe mismatch for %b", v);
      if (alu_res_oe !== v[2]) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_res_oe mismatch for %b", v);
      if (alu_op1_oe !== v[1]) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_op1_oe mismatch for %b", v);
      if (alu_bs_oe !== v[0]) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_bs_oe mismatch for %b", v);
    end
  endtask

  integer i;
  initial begin
    other = 0;
    apply_check(6'b000000);
    apply_check(6'b111111);
    apply_check(6'b101010);
    apply_check(6'b010101);
    for (i = 0; i < 6; i = i + 1) begin
      apply_check(6'b000000 | (6'b1 << i));
      apply_check(6'b111111 & ~(6'b1 << i));
    end
    for (i = 0; i < 64; i = i + 1) apply_check(i[5:0]);
    // independence from other inputs
    other = 11'h7FF;
    for (i = 0; i < 64; i = i + 1) apply_check(i[5:0]);
    $display("PASS: [REQ_OUTPUT_ENABLES]");
    $finish;
  end
endmodule
