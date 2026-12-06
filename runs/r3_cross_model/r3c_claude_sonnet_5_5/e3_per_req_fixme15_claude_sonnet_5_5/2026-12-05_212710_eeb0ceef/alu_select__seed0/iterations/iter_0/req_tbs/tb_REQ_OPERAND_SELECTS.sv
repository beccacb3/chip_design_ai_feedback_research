module tb_REQ_OPERAND_SELECTS;
  reg ctl_alu_oe, ctl_alu_shift_oe, ctl_alu_op2_oe, ctl_alu_res_oe, ctl_alu_op1_oe, ctl_alu_bs_oe;
  reg ctl_alu_op1_sel_bus, ctl_alu_op1_sel_low, ctl_alu_op1_sel_zero;
  reg ctl_alu_op2_sel_zero, ctl_alu_op2_sel_bus, ctl_alu_op2_sel_lq;
  reg ctl_alu_sel_op2_neg, ctl_alu_sel_op2_high;
  reg ctl_alu_core_R, ctl_alu_core_V, ctl_alu_core_S;
  wire alu_oe, alu_shift_oe, alu_op2_oe, alu_res_oe, alu_op1_oe, alu_bs_oe;
  wire alu_op1_sel_bus, alu_op1_sel_low, alu_op1_sel_zero;
  wire alu_op2_sel_zero, alu_op2_sel_bus, alu_op2_sel_lq;
  wire alu_sel_op2_neg, alu_sel_op2_high;
  wire alu_core_R, alu_core_V, alu_core_S;

  alu_select dut(.*);

  reg [7:0] v;
  reg [7:0] o;
  integer i;
  integer k;

  task apply(input [7:0] val);
    begin
      v = val;
      {ctl_alu_op1_sel_bus, ctl_alu_op1_sel_low, ctl_alu_op1_sel_zero,
       ctl_alu_op2_sel_zero, ctl_alu_op2_sel_bus, ctl_alu_op2_sel_lq,
       ctl_alu_sel_op2_neg, ctl_alu_sel_op2_high} = val;
      #5;
      o = {alu_op1_sel_bus, alu_op1_sel_low, alu_op1_sel_zero,
           alu_op2_sel_zero, alu_op2_sel_bus, alu_op2_sel_lq,
           alu_sel_op2_neg, alu_sel_op2_high};
      if (o !== val)
        $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] mismatch in=%b out=%b", val, o);
    end
  endtask

  task setother(input [8:0] p);
    begin
      {ctl_alu_oe, ctl_alu_shift_oe, ctl_alu_op2_oe, ctl_alu_res_oe, ctl_alu_op1_oe,
       ctl_alu_bs_oe, ctl_alu_core_R, ctl_alu_core_V, ctl_alu_core_S} = p;
    end
  endtask

  initial begin
    setother(9'h000);
    apply(8'h00);
    apply(8'hFF);
    apply(8'hAA);
    apply(8'h55);
    // each bit 1 alone, and 0 alone
    for (i = 0; i < 8; i = i + 1) begin
      apply(8'h01 << i);
      apply(~(8'h01 << i));
    end
    // independence from other controls
    for (k = 0; k < 2; k = k + 1) begin
      setother(k ? 9'h1FF : 9'h000);
      for (i = 0; i < 256; i = i + 1) apply(i[7:0]);
    end
    setother(9'h155);
    apply(8'h00); apply(8'hFF); apply(8'hAA); apply(8'h55);
    $display("PASS: [REQ_OPERAND_SELECTS]");
    $finish;
  end
endmodule
