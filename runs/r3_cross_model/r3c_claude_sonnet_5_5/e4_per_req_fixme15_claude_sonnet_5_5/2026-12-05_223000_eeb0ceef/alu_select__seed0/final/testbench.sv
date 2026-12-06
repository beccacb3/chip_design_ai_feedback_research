`timescale 1ns/1ps

// ===== Requirement Group: REQ_OUTPUT_ENABLES =====
module tb_REQ_OUTPUT_ENABLES;
    reg __req_done = 1'b0;
  reg ctl_alu_oe, ctl_alu_shift_oe, ctl_alu_op2_oe, ctl_alu_res_oe, ctl_alu_op1_oe, ctl_alu_bs_oe;
  reg [10:0] other;
  wire alu_oe, alu_shift_oe, alu_op2_oe, alu_res_oe, alu_op1_oe, alu_bs_oe;
  wire w_op1_sel_bus, w_op1_sel_low, w_op1_sel_zero, w_op2_sel_zero, w_op2_sel_bus,
       w_op2_sel_lq, w_sel_op2_neg, w_sel_op2_high, w_core_R, w_core_V, w_core_S;

  alu_select dut(
    .ctl_alu_oe(ctl_alu_oe), .ctl_alu_shift_oe(ctl_alu_shift_oe),
    .ctl_alu_op2_oe(ctl_alu_op2_oe), .ctl_alu_res_oe(ctl_alu_res_oe),
    .ctl_alu_op1_oe(ctl_alu_op1_oe), .ctl_alu_bs_oe(ctl_alu_bs_oe),
    .ctl_alu_op1_sel_bus(other[0]), .ctl_alu_op1_sel_low(other[1]),
    .ctl_alu_op1_sel_zero(other[2]), .ctl_alu_op2_sel_zero(other[3]),
    .ctl_alu_op2_sel_bus(other[4]), .ctl_alu_op2_sel_lq(other[5]),
    .ctl_alu_sel_op2_neg(other[6]), .ctl_alu_sel_op2_high(other[7]),
    .ctl_alu_core_R(other[8]), .ctl_alu_core_V(other[9]), .ctl_alu_core_S(other[10]),
    .alu_oe(alu_oe), .alu_shift_oe(alu_shift_oe), .alu_op2_oe(alu_op2_oe),
    .alu_res_oe(alu_res_oe), .alu_op1_oe(alu_op1_oe), .alu_bs_oe(alu_bs_oe),
    .alu_op1_sel_bus(w_op1_sel_bus), .alu_op1_sel_low(w_op1_sel_low),
    .alu_op1_sel_zero(w_op1_sel_zero), .alu_op2_sel_zero(w_op2_sel_zero),
    .alu_op2_sel_bus(w_op2_sel_bus), .alu_op2_sel_lq(w_op2_sel_lq),
    .alu_sel_op2_neg(w_sel_op2_neg), .alu_sel_op2_high(w_sel_op2_high),
    .alu_core_R(w_core_R), .alu_core_V(w_core_V), .alu_core_S(w_core_S));

  // v = {oe, shift_oe, op2_oe, res_oe, op1_oe, bs_oe}
  task apply_check(input [5:0] v);
    begin
      {ctl_alu_oe, ctl_alu_shift_oe, ctl_alu_op2_oe, ctl_alu_res_oe, ctl_alu_op1_oe, ctl_alu_bs_oe} = v;
      #1;
      if (alu_oe !== v[5]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_oe mismatch for %b", v); end
      if (alu_shift_oe !== v[4]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_shift_oe mismatch for %b", v); end
      if (alu_op2_oe !== v[3]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_op2_oe mismatch for %b", v); end
      if (alu_res_oe !== v[2]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_res_oe mismatch for %b", v); end
      if (alu_op1_oe !== v[1]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_op1_oe mismatch for %b", v); end
      if (alu_bs_oe !== v[0]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_ENABLES] alu_bs_oe mismatch for %b", v); end
    end
  endtask

  integer i;
  initial begin
    other = 0;
    apply_check(6'b000000);
    apply_check(6'b111111);
    apply_check(6'b101010);
    apply_check(6'b010101);
    for (i = 0; i < 6; i = i + 1) begin
      apply_check(6'b000000 | (6'b1 << i));
      apply_check(6'b111111 & ~(6'b1 << i));
    end
    for (i = 0; i < 64; i = i + 1) apply_check(i[5:0]);
    // independence from other inputs
    other = 11'h7FF;
    for (i = 0; i < 64; i = i + 1) apply_check(i[5:0]);
    $display("PASS: [REQ_OUTPUT_ENABLES]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_OPERAND_SELECTS =====
module tb_REQ_OPERAND_SELECTS;
    reg __req_done = 1'b0;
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
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OPERAND_SELECTS] outs=%b expected=%b (other=%b)", outs, v, o); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_CORE_FLAGS =====
module tb_REQ_CORE_FLAGS;
    reg __req_done = 1'b0;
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
      if (o_r !== f[2]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_R mismatch for flags %b other %h", f, oth); end
      if (o_v !== f[1]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_V mismatch for flags %b other %h", f, oth); end
      if (o_s !== f[0]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_S mismatch for flags %b other %h", f, oth); end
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
