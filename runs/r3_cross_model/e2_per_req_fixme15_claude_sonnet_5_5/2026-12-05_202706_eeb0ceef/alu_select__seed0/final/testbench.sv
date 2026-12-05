`timescale 1ns/1ps

// ===== Requirement Group: REQ_OUTPUT_ENABLES =====
module tb_REQ_OUTPUT_ENABLES;
    reg __req_done = 1'b0;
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] oe mismatch in=%b out=%b", v, oe_out); end
      if (other_out !== o)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] other outputs mismatch in=%b out=%b", o, other_out); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_OPERAND_SELECTS =====
module tb_REQ_OPERAND_SELECTS;
    reg __req_done = 1'b0;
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] sel=%b got=%b", v, o); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_CORE_FLAGS =====
module tb_REQ_CORE_FLAGS;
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

  integer i, k;
  reg [13:0] others;

  task drive_others(input [13:0] o);
    begin
      {ctl_alu_oe, ctl_alu_shift_oe, ctl_alu_op2_oe, ctl_alu_res_oe, ctl_alu_op1_oe, ctl_alu_bs_oe,
       ctl_alu_op1_sel_bus, ctl_alu_op1_sel_low, ctl_alu_op1_sel_zero,
       ctl_alu_op2_sel_zero, ctl_alu_op2_sel_bus, ctl_alu_op2_sel_lq,
       ctl_alu_sel_op2_neg, ctl_alu_sel_op2_high} = o;
    end
  endtask

  task apply_check(input r, input v, input s);
    begin
      ctl_alu_core_R = r; ctl_alu_core_V = v; ctl_alu_core_S = s;
      #5;
      if (alu_core_R !== r) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_R mismatch exp %b got %b (RVS=%b%b%b)", r, alu_core_R, r, v, s); end
      if (alu_core_V !== v) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_V mismatch exp %b got %b (RVS=%b%b%b)", v, alu_core_V, r, v, s); end
      if (alu_core_S !== s) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_S mismatch exp %b got %b (RVS=%b%b%b)", s, alu_core_S, r, v, s); end
    end
  endtask

  initial begin
    drive_others(14'h0);
    // all_low, then single-bit tests
    apply_check(0,0,0);
    apply_check(1,0,0); // R 1
    apply_check(0,0,0); // R 0
    apply_check(0,1,0); // V 1
    apply_check(0,0,0); // V 0
    apply_check(0,0,1); // S 1
    apply_check(0,0,0); // S 0
    apply_check(1,1,1); // all high
    apply_check(1,0,1); // alternating
    apply_check(0,1,0); // alternating inverse
    apply_check(1,1,1);
    apply_check(0,0,0);
    // exhaustive combos with various other-input patterns
    for (k = 0; k < 4; k = k + 1) begin
      case (k)
        0: others = 14'h0000;
        1: others = 14'h3FFF;
        2: others = 14'h2AAA;
        default: others = 14'h1555;
      endcase
      drive_others(others);
      for (i = 0; i < 8; i = i + 1)
        apply_check(i[2], i[1], i[0]);
      for (i = 7; i >= 0; i = i - 1)
        apply_check(i[2], i[1], i[0]);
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
