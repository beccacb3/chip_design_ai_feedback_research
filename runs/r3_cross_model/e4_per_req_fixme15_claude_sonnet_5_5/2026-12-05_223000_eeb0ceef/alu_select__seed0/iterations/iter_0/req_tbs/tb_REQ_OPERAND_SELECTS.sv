module tb_REQ_OPERAND_SELECTS;
  reg [7:0] sel;
  reg [8:0] other;
  wire [7:0] outs;
  wire o_oe, o_shift, o_op2oe, o_resoe, o_op1oe, o_bsoe, o_R, o_V, o_S;

  alu_select dut(
    .ctl_alu_oe(other[0]), .ctl_alu_shift_oe(other[1]), .ctl_alu_op2_oe(other[2]),
    .ctl_alu_res_oe(other[3]), .ctl_alu_op1_oe(other[4]), .ctl_alu_bs_oe(other[5]),
    .ctl_alu_op1_sel_bus(sel[0]), .ctl_alu_op1_sel_low(sel[1]),
    .ctl_alu_op1_sel_zero(sel[2]), .ctl_alu_op2_sel_zero(sel[3]),
    .ctl_alu_op2_sel_bus(sel[4]), .ctl_alu_op2_sel_lq(sel[5]),
    .ctl_alu_sel_op2_neg(sel[6]), .ctl_alu_sel_op2_high(sel[7]),
    .ctl_alu_core_R(other[6]), .ctl_alu_core_V(other[7]), .ctl_alu_core_S(other[8]),
    .alu_oe(o_oe), .alu_shift_oe(o_shift), .alu_op2_oe(o_op2oe),
    .alu_res_oe(o_resoe), .alu_op1_oe(o_op1oe), .alu_bs_oe(o_bsoe),
    .alu_op1_sel_bus(outs[0]), .alu_op1_sel_low(outs[1]),
    .alu_op1_sel_zero(outs[2]), .alu_op2_sel_zero(outs[3]),
    .alu_op2_sel_bus(outs[4]), .alu_op2_sel_lq(outs[5]),
    .alu_sel_op2_neg(outs[6]), .alu_sel_op2_high(outs[7]),
    .alu_core_R(o_R), .alu_core_V(o_V), .alu_core_S(o_S));

  task automatic apply(input [7:0] v, input [8:0] o);
    begin
      sel = v; other = o;
      #5;
      if (outs !== v)
        $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] outs=%b expected=%b (other=%b)", outs, v, o);
    end
  endtask

  integer i;
  initial begin
    sel = 0; other = 0;
    #5;
    apply(8'h00, 9'h000);  // all low
    apply(8'hFF, 9'h000);  // all high, others low
    apply(8'hFF, 9'h1FF);
    apply(8'h00, 9'h1FF);
    apply(8'hAA, 9'h155);  // alternating
    apply(8'h55, 9'h0AA);
    for (i = 0; i < 8; i = i + 1) begin
      apply(8'h01 << i, 9'h000);   // one-hot: each signal 1, others 0
      apply(~(8'h01 << i), 9'h1FF); // one-cold: each signal 0, others 1
    end
    for (i = 0; i < 256; i = i + 1) begin
      apply(i[7:0], ~{i[0], i[7:0]});
    end
    $display("PASS: [REQ_OPERAND_SELECTS]");
    $finish;
  end
endmodule
