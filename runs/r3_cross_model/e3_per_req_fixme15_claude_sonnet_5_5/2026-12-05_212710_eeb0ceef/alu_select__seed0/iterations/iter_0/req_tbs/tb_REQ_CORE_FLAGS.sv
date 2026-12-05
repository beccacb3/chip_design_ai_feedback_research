module tb_REQ_CORE_FLAGS;
  reg [16:0] ctl;
  wire [16:0] outv;

  alu_select dut(
    .ctl_alu_oe(ctl[16]), .ctl_alu_shift_oe(ctl[15]), .ctl_alu_op2_oe(ctl[14]),
    .ctl_alu_res_oe(ctl[13]), .ctl_alu_op1_oe(ctl[12]), .ctl_alu_bs_oe(ctl[11]),
    .ctl_alu_op1_sel_bus(ctl[10]), .ctl_alu_op1_sel_low(ctl[9]),
    .ctl_alu_op1_sel_zero(ctl[8]), .ctl_alu_op2_sel_zero(ctl[7]),
    .ctl_alu_op2_sel_bus(ctl[6]), .ctl_alu_op2_sel_lq(ctl[5]),
    .ctl_alu_sel_op2_neg(ctl[4]), .ctl_alu_sel_op2_high(ctl[3]),
    .ctl_alu_core_R(ctl[2]), .ctl_alu_core_V(ctl[1]), .ctl_alu_core_S(ctl[0]),
    .alu_oe(outv[16]), .alu_shift_oe(outv[15]), .alu_op2_oe(outv[14]),
    .alu_res_oe(outv[13]), .alu_op1_oe(outv[12]), .alu_bs_oe(outv[11]),
    .alu_op1_sel_bus(outv[10]), .alu_op1_sel_low(outv[9]),
    .alu_op1_sel_zero(outv[8]), .alu_op2_sel_zero(outv[7]),
    .alu_op2_sel_bus(outv[6]), .alu_op2_sel_lq(outv[5]),
    .alu_sel_op2_neg(outv[4]), .alu_sel_op2_high(outv[3]),
    .alu_core_R(outv[2]), .alu_core_V(outv[1]), .alu_core_S(outv[0])
  );

  reg [13:0] pats [0:3];
  integer p, c, k;
  reg [2:0] prev;

  task apply(input [13:0] hi, input [2:0] core);
    begin
      ctl = {hi, core};
      #5;
      if (outv[2] !== core[2]) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_R mismatch core=%b hi=%h", core, hi);
      if (outv[1] !== core[1]) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_V mismatch core=%b hi=%h", core, hi);
      if (outv[0] !== core[0]) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_S mismatch core=%b hi=%h", core, hi);
    end
  endtask

  initial begin
    pats[0] = 14'h0000;
    pats[1] = 14'h3FFF;
    pats[2] = 14'h2AAA;
    pats[3] = 14'h1555;
    for (p = 0; p < 4; p = p + 1)
      for (c = 0; c < 8; c = c + 1)
        apply(pats[p], c[2:0]);
    // single-bit toggles from both bases: no crosstalk
    for (k = 0; k < 3; k = k + 1) begin
      prev = 3'b000;
      apply(pats[0], prev);
      prev[k] = 1'b1;
      apply(pats[0], prev);
      prev = 3'b111;
      apply(pats[1], prev);
      prev[k] = 1'b0;
      apply(pats[1], prev);
    end
    $display("PASS: [REQ_CORE_FLAGS]");
    $finish;
  end
endmodule
