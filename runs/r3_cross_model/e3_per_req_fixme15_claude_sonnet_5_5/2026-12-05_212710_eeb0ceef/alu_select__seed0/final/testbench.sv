`timescale 1ns/1ps

// ===== Requirement Group: REQ_OUTPUT_ENABLES =====
module tb_REQ_OUTPUT_ENABLES;
    reg __req_done = 1'b0;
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] enables in=%b out=%b", e, oen); end
      if (ooth !== o)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] other outputs changed in=%b out=%b", o, ooth); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_OPERAND_SELECTS =====
module tb_REQ_OPERAND_SELECTS;
    reg __req_done = 1'b0;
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] mismatch in=%b out=%b", val, o); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_CORE_FLAGS =====
module tb_REQ_CORE_FLAGS;
    reg __req_done = 1'b0;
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
      if (outv[2] !== core[2]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_R mismatch core=%b hi=%h", core, hi); end
      if (outv[1] !== core[1]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_V mismatch core=%b hi=%h", core, hi); end
      if (outv[0] !== core[0]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_S mismatch core=%b hi=%h", core, hi); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module alu_select_combined_tb;
    tb_REQ_OUTPUT_ENABLES u_REQ_OUTPUT_ENABLES();
    tb_REQ_OPERAND_SELECTS u_REQ_OPERAND_SELECTS();
    tb_REQ_CORE_FLAGS u_REQ_CORE_FLAGS();

    initial begin
        wait (u_REQ_OUTPUT_ENABLES.__req_done && u_REQ_OPERAND_SELECTS.__req_done && u_REQ_CORE_FLAGS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
