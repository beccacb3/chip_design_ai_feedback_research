module tb_REQ_CORE_FLAGS;
  reg r, v, s;
  reg [13:0] other;
  wire o_r, o_v, o_s;

  alu_select dut(
    .ctl_alu_oe(other[0]), .ctl_alu_shift_oe(other[1]), .ctl_alu_op2_oe(other[2]),
    .ctl_alu_res_oe(other[3]), .ctl_alu_op1_oe(other[4]), .ctl_alu_bs_oe(other[5]),
    .ctl_alu_op1_sel_bus(other[6]), .ctl_alu_op1_sel_low(other[7]),
    .ctl_alu_op1_sel_zero(other[8]), .ctl_alu_op2_sel_zero(other[9]),
    .ctl_alu_op2_sel_bus(other[10]), .ctl_alu_op2_sel_lq(other[11]),
    .ctl_alu_sel_op2_neg(other[12]), .ctl_alu_sel_op2_high(other[13]),
    .ctl_alu_core_R(r), .ctl_alu_core_V(v), .ctl_alu_core_S(s),
    .alu_oe(), .alu_shift_oe(), .alu_op2_oe(), .alu_res_oe(), .alu_op1_oe(),
    .alu_bs_oe(), .alu_op1_sel_bus(), .alu_op1_sel_low(), .alu_op1_sel_zero(),
    .alu_op2_sel_zero(), .alu_op2_sel_bus(), .alu_op2_sel_lq(),
    .alu_sel_op2_neg(), .alu_sel_op2_high(),
    .alu_core_R(o_r), .alu_core_V(o_v), .alu_core_S(o_s)
  );

  task apply(input [2:0] f, input [13:0] oth);
    begin
      other = oth;
      {r, v, s} = f;
      #5;
      if (o_r !== f[2]) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_R mismatch for flags %b other %h", f, oth);
      if (o_v !== f[1]) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_V mismatch for flags %b other %h", f, oth);
      if (o_s !== f[0]) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_S mismatch for flags %b other %h", f, oth);
    end
  endtask

  integer i;
  initial begin
    // Exhaustive flag sweep with other inputs low, then high
    for (i = 0; i < 8; i = i + 1) apply(i[2:0], 14'h0000);
    for (i = 0; i < 8; i = i + 1) apply(i[2:0], 14'h3FFF);
    // Alternating other inputs
    for (i = 0; i < 8; i = i + 1) apply(i[2:0], 14'h2AAA);
    for (i = 0; i < 8; i = i + 1) apply(i[2:0], 14'h1555);
    // Transitions: single flag toggles from all-low and all-high
    apply(3'b000, 14'h0);
    apply(3'b100, 14'h0);
    apply(3'b000, 14'h0);
    apply(3'b010, 14'h0);
    apply(3'b000, 14'h0);
    apply(3'b001, 14'h0);
    apply(3'b111, 14'h0);
    apply(3'b011, 14'h0);
    apply(3'b111, 14'h0);
    apply(3'b101, 14'h0);
    apply(3'b111, 14'h0);
    apply(3'b110, 14'h0);
    apply(3'b101, 14'h0);
    apply(3'b010, 14'h0);
    $display("PASS: [REQ_CORE_FLAGS]");
    $finish;
  end
endmodule
