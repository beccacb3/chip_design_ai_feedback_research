module tb;
  reg  [16:0] in;
  wire [16:0] out;

  alu_select dut(
    .ctl_alu_oe(in[16]), .ctl_alu_shift_oe(in[15]), .ctl_alu_op2_oe(in[14]),
    .ctl_alu_res_oe(in[13]), .ctl_alu_op1_oe(in[12]), .ctl_alu_bs_oe(in[11]),
    .ctl_alu_op1_sel_bus(in[10]), .ctl_alu_op1_sel_low(in[9]),
    .ctl_alu_op1_sel_zero(in[8]), .ctl_alu_op2_sel_zero(in[7]),
    .ctl_alu_op2_sel_bus(in[6]), .ctl_alu_op2_sel_lq(in[5]),
    .ctl_alu_sel_op2_neg(in[4]), .ctl_alu_sel_op2_high(in[3]),
    .ctl_alu_core_R(in[2]), .ctl_alu_core_V(in[1]), .ctl_alu_core_S(in[0]),
    .alu_oe(out[16]), .alu_shift_oe(out[15]), .alu_op2_oe(out[14]),
    .alu_res_oe(out[13]), .alu_op1_oe(out[12]), .alu_bs_oe(out[11]),
    .alu_op1_sel_bus(out[10]), .alu_op1_sel_low(out[9]),
    .alu_op1_sel_zero(out[8]), .alu_op2_sel_zero(out[7]),
    .alu_op2_sel_bus(out[6]), .alu_op2_sel_lq(out[5]),
    .alu_sel_op2_neg(out[4]), .alu_sel_op2_high(out[3]),
    .alu_core_R(out[2]), .alu_core_V(out[1]), .alu_core_S(out[0])
  );

  task apply(input [16:0] v);
    reg [5:0] eo, ei;
    reg [7:0] so, si;
    reg [2:0] co, ci;
    begin
      in = v;
      #5;
      eo = out[16:11]; ei = v[16:11];
      so = out[10:3];  si = v[10:3];
      co = out[2:0];   ci = v[2:0];
      if (eo !== ei) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] in=%b out=%b", v, out);
      if (so !== si) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] in=%b out=%b", v, out);
      if (co !== ci) $fatal(1, "FAIL: [REQ_CORE_FLAGS] in=%b out=%b", v, out);
    end
  endtask

  integer i;
  initial begin
    apply(17'h00000);
    apply(17'h1FFFF);
    apply(17'h0AAAA);
    apply(17'h15555);
    for (i = 0; i < 17; i = i + 1) begin
      apply(17'h00000);
      apply(17'h00001 << i);
      apply(17'h1FFFF);
      apply(~(17'h00001 << i));
    end
    for (i = 0; i < 300; i = i + 1)
      apply($random);
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
