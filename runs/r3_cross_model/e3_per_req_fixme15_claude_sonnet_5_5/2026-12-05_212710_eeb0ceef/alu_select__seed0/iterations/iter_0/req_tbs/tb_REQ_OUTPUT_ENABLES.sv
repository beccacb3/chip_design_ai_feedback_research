module tb_REQ_OUTPUT_ENABLES;
  reg [5:0]  en;
  reg [10:0] oth;
  wire [5:0] oen;
  wire [10:0] ooth;

  alu_select dut(
    .ctl_alu_oe(en[5]), .ctl_alu_shift_oe(en[4]), .ctl_alu_op2_oe(en[3]),
    .ctl_alu_res_oe(en[2]), .ctl_alu_op1_oe(en[1]), .ctl_alu_bs_oe(en[0]),
    .ctl_alu_op1_sel_bus(oth[10]), .ctl_alu_op1_sel_low(oth[9]),
    .ctl_alu_op1_sel_zero(oth[8]), .ctl_alu_op2_sel_zero(oth[7]),
    .ctl_alu_op2_sel_bus(oth[6]), .ctl_alu_op2_sel_lq(oth[5]),
    .ctl_alu_sel_op2_neg(oth[4]), .ctl_alu_sel_op2_high(oth[3]),
    .ctl_alu_core_R(oth[2]), .ctl_alu_core_V(oth[1]), .ctl_alu_core_S(oth[0]),
    .alu_oe(oen[5]), .alu_shift_oe(oen[4]), .alu_op2_oe(oen[3]),
    .alu_res_oe(oen[2]), .alu_op1_oe(oen[1]), .alu_bs_oe(oen[0]),
    .alu_op1_sel_bus(ooth[10]), .alu_op1_sel_low(ooth[9]),
    .alu_op1_sel_zero(ooth[8]), .alu_op2_sel_zero(ooth[7]),
    .alu_op2_sel_bus(ooth[6]), .alu_op2_sel_lq(ooth[5]),
    .alu_sel_op2_neg(ooth[4]), .alu_sel_op2_high(ooth[3]),
    .alu_core_R(ooth[2]), .alu_core_V(ooth[1]), .alu_core_S(ooth[0])
  );

  task automatic apply(input [5:0] e, input [10:0] o);
    begin
      en = e; oth = o;
      #1;
      if (oen !== e)
        $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] enables in=%b out=%b", e, oen);
      if (ooth !== o)
        $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] other outputs changed in=%b out=%b", o, ooth);
    end
  endtask

  integer i, k;
  reg [5:0] e;
  initial begin
    en = 0; oth = 0;
    #1;
    // directed: single bits 1 and 0 (walking)
    for (i = 0; i < 6; i = i + 1) begin
      apply(6'b1 << i, 11'h0);
      apply(~(6'b1 << i), 11'h0);
      apply(6'b1 << i, 11'h7FF);
      apply(~(6'b1 << i), 11'h7FF);
    end
    apply(6'b000000, 0);
    apply(6'b111111, 0);
    apply(6'b101010, 0);
    apply(6'b010101, 0);
    // exhaustive with other inputs low/high/patterns
    for (k = 0; k < 4; k = k + 1)
      for (i = 0; i < 64; i = i + 1) begin
        e = i;
        case (k)
          0: apply(e, 11'h000);
          1: apply(e, 11'h7FF);
          2: apply(e, 11'h2AA);
          default: apply(e, 11'h555);
        endcase
      end
    $display("PASS: [REQ_OUTPUT_ENABLES]");
    $finish;
  end
endmodule
