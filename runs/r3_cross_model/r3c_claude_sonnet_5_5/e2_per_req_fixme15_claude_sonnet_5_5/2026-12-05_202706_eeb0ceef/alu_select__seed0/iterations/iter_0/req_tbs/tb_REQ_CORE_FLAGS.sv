module tb_REQ_CORE_FLAGS;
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
      if (alu_core_R !== r) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_R mismatch exp %b got %b (RVS=%b%b%b)", r, alu_core_R, r, v, s);
      if (alu_core_V !== v) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_V mismatch exp %b got %b (RVS=%b%b%b)", v, alu_core_V, r, v, s);
      if (alu_core_S !== s) $fatal(1, "FAIL: [REQ_CORE_FLAGS] alu_core_S mismatch exp %b got %b (RVS=%b%b%b)", s, alu_core_S, r, v, s);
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
    $finish;
  end
endmodule
