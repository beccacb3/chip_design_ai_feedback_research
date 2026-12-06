module tb;
  reg  [16:0] in;
  wire [16:0] out;

  alu_select dut(
    .ctl_alu_oe(in[0]), .ctl_alu_shift_oe(in[1]), .ctl_alu_op2_oe(in[2]),
    .ctl_alu_res_oe(in[3]), .ctl_alu_op1_oe(in[4]), .ctl_alu_bs_oe(in[5]),
    .ctl_alu_op1_sel_bus(in[6]), .ctl_alu_op1_sel_low(in[7]),
    .ctl_alu_op1_sel_zero(in[8]), .ctl_alu_op2_sel_zero(in[9]),
    .ctl_alu_op2_sel_bus(in[10]), .ctl_alu_op2_sel_lq(in[11]),
    .ctl_alu_sel_op2_neg(in[12]), .ctl_alu_sel_op2_high(in[13]),
    .ctl_alu_core_R(in[14]), .ctl_alu_core_V(in[15]), .ctl_alu_core_S(in[16]),
    .alu_oe(out[0]), .alu_shift_oe(out[1]), .alu_op2_oe(out[2]),
    .alu_res_oe(out[3]), .alu_op1_oe(out[4]), .alu_bs_oe(out[5]),
    .alu_op1_sel_bus(out[6]), .alu_op1_sel_low(out[7]),
    .alu_op1_sel_zero(out[8]), .alu_op2_sel_zero(out[9]),
    .alu_op2_sel_bus(out[10]), .alu_op2_sel_lq(out[11]),
    .alu_sel_op2_neg(out[12]), .alu_sel_op2_high(out[13]),
    .alu_core_R(out[14]), .alu_core_V(out[15]), .alu_core_S(out[16])
  );

  integer i;

  task apply(input [16:0] v);
    integer b;
    begin
      in = v;
      #1;
      for (b = 0; b < 17; b = b + 1)
        if (out[b] !== v[b]) begin
          if (b < 6)
            $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] bit %0d pattern %b got %b", b, v, out);
          else if (b < 14)
            $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] bit %0d pattern %b got %b", b, v, out);
          else
            $fatal(1, "FAIL: [REQ_CORE_FLAGS] bit %0d pattern %b got %b", b, v, out);
        end
    end
  endtask

  initial begin
    apply(17'h00000);
    apply(17'h1FFFF);
    apply(17'h0AAAA);
    apply(17'h15555);
    for (i = 0; i < 17; i = i + 1) begin
      apply(17'd1 << i);
      apply(~(17'd1 << i));
    end
    for (i = 0; i < 131072; i = i + 1)
      apply(i[16:0]);
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
