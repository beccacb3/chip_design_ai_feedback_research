module tb_REQ_OPERAND_SELECTS;
  reg [7:0] sel;
  reg [8:0] oth;
  wire [7:0] o;
  wire a_oe, a_sh, a_o2, a_res, a_o1, a_bs, a_R, a_V, a_S;

  alu_select dut(
    .ctl_alu_oe(oth[0]), .ctl_alu_shift_oe(oth[1]), .ctl_alu_op2_oe(oth[2]),
    .ctl_alu_res_oe(oth[3]), .ctl_alu_op1_oe(oth[4]), .ctl_alu_bs_oe(oth[5]),
    .ctl_alu_op1_sel_bus(sel[0]), .ctl_alu_op1_sel_low(sel[1]),
    .ctl_alu_op1_sel_zero(sel[2]), .ctl_alu_op2_sel_zero(sel[3]),
    .ctl_alu_op2_sel_bus(sel[4]), .ctl_alu_op2_sel_lq(sel[5]),
    .ctl_alu_sel_op2_neg(sel[6]), .ctl_alu_sel_op2_high(sel[7]),
    .ctl_alu_core_R(oth[6]), .ctl_alu_core_V(oth[7]), .ctl_alu_core_S(oth[8]),
    .alu_oe(a_oe), .alu_shift_oe(a_sh), .alu_op2_oe(a_o2), .alu_res_oe(a_res),
    .alu_op1_oe(a_o1), .alu_bs_oe(a_bs),
    .alu_op1_sel_bus(o[0]), .alu_op1_sel_low(o[1]), .alu_op1_sel_zero(o[2]),
    .alu_op2_sel_zero(o[3]), .alu_op2_sel_bus(o[4]), .alu_op2_sel_lq(o[5]),
    .alu_sel_op2_neg(o[6]), .alu_sel_op2_high(o[7]),
    .alu_core_R(a_R), .alu_core_V(a_V), .alu_core_S(a_S));

  integer i;

  task apply(input [7:0] v, input [8:0] ot);
    begin
      sel = v; oth = ot;
      #5;
      if (o !== v)
        $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] sel=%b got=%b", v, o);
    end
  endtask

  initial begin
    sel = 0; oth = 0;
    #1;
    apply(8'h00, 9'h000);
    apply(8'hFF, 9'h1FF);
    apply(8'h00, 9'h1FF);
    apply(8'hFF, 9'h000);
    apply(8'hAA, 9'h155);
    apply(8'h55, 9'h0AA);
    apply(8'hAA, 9'h000);
    apply(8'h55, 9'h1FF);
    for (i = 0; i < 8; i = i + 1) begin
      apply(8'h01 << i, 9'h000);
      apply(8'h01 << i, 9'h1FF);
      apply(~(8'h01 << i), 9'h1FF);
      apply(~(8'h01 << i), 9'h000);
    end
    apply(8'h00, 9'h000);
    $display("PASS: [REQ_OPERAND_SELECTS]");
    $finish;
  end
endmodule
