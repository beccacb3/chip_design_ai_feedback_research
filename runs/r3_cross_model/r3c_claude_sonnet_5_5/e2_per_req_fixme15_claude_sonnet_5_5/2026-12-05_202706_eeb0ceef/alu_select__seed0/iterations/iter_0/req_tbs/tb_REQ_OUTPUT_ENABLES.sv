module tb_REQ_OUTPUT_ENABLES;
  reg  [5:0] oe_in;
  reg  [10:0] other_in;
  wire [5:0] oe_out;
  wire [10:0] other_out;

  alu_select dut(
    .ctl_alu_oe(oe_in[0]),
    .ctl_alu_shift_oe(oe_in[1]),
    .ctl_alu_op2_oe(oe_in[2]),
    .ctl_alu_res_oe(oe_in[3]),
    .ctl_alu_op1_oe(oe_in[4]),
    .ctl_alu_bs_oe(oe_in[5]),
    .ctl_alu_op1_sel_bus(other_in[0]),
    .ctl_alu_op1_sel_low(other_in[1]),
    .ctl_alu_op1_sel_zero(other_in[2]),
    .ctl_alu_op2_sel_zero(other_in[3]),
    .ctl_alu_op2_sel_bus(other_in[4]),
    .ctl_alu_op2_sel_lq(other_in[5]),
    .ctl_alu_sel_op2_neg(other_in[6]),
    .ctl_alu_sel_op2_high(other_in[7]),
    .ctl_alu_core_R(other_in[8]),
    .ctl_alu_core_V(other_in[9]),
    .ctl_alu_core_S(other_in[10]),
    .alu_oe(oe_out[0]),
    .alu_shift_oe(oe_out[1]),
    .alu_op2_oe(oe_out[2]),
    .alu_res_oe(oe_out[3]),
    .alu_op1_oe(oe_out[4]),
    .alu_bs_oe(oe_out[5]),
    .alu_op1_sel_bus(other_out[0]),
    .alu_op1_sel_low(other_out[1]),
    .alu_op1_sel_zero(other_out[2]),
    .alu_op2_sel_zero(other_out[3]),
    .alu_op2_sel_bus(other_out[4]),
    .alu_op2_sel_lq(other_out[5]),
    .alu_sel_op2_neg(other_out[6]),
    .alu_sel_op2_high(other_out[7]),
    .alu_core_R(other_out[8]),
    .alu_core_V(other_out[9]),
    .alu_core_S(other_out[10])
  );

  integer i;

  task check(input [5:0] v, input [10:0] o);
    begin
      oe_in = v;
      other_in = o;
      #5;
      if (oe_out !== v)
        $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] oe mismatch in=%b out=%b", v, oe_out);
      if (other_out !== o)
        $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] other outputs mismatch in=%b out=%b", o, other_out);
    end
  endtask

  initial begin
    // all low, all high, alternating
    check(6'b000000, 11'h000);
    check(6'b111111, 11'h000);
    check(6'b010101, 11'h000);
    check(6'b101010, 11'h000);
    check(6'b000000, 11'h000);
    // each bit individually 1 then 0 (from all-ones)
    for (i = 0; i < 6; i = i + 1) begin
      check(6'b1 << i, 11'h000);
      check(~(6'b1 << i), 11'h7FF);
    end
    // exhaustive with other inputs varied
    for (i = 0; i < 64; i = i + 1) begin
      check(i[5:0], 11'h000);
      check(i[5:0], 11'h7FF);
      check(i[5:0], {i[4:0], i[5:0]} ^ 11'h2AA);
    end
    check(6'b000000, 11'h000);
    $display("PASS: [REQ_OUTPUT_ENABLES]");
    $finish;
  end
endmodule
