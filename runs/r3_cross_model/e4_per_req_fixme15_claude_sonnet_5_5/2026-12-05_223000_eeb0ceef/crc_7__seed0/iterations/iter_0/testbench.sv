`timescale 1ns/1ps

// ===== Requirement Group: REQ_FEEDBACK_COMPUTATION =====
module tb_REQ_FEEDBACK_COMPUTATION;
    reg __req_done = 1'b0;
  reg BITVAL, Enable, CLK, RST;
  wire [6:0] CRC;
  reg [6:0] exp;
  integer i;
  integer cov [0:3];

  CRC_7 dut(.BITVAL(BITVAL), .Enable(Enable), .CLK(CLK), .RST(RST), .CRC(CRC));

  initial CLK = 0;
  always #5 CLK = ~CLK;

  function [6:0] nxt(input [6:0] c, input b);
    reg inv;
    begin
      inv = b ^ c[6];
      nxt = {c[5:3], c[2] ^ inv, c[1], c[0], inv};
    end
  endfunction

  task step(input b);
    begin
      @(negedge CLK);
      BITVAL = b; Enable = 1; RST = 0;
      cov[{exp[6], b}] = cov[{exp[6], b}] + 1;
      exp = nxt(exp, b);
      @(posedge CLK);
      #1;
      if (CRC !== exp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] CRC=%b expected=%b", CRC, exp); end
    end
  endtask

  task do_reset;
    begin
      @(negedge CLK);
      RST = 1; Enable = 0; BITVAL = 0;
      #1;
      if (CRC !== 7'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] reset did not clear"); end
      @(negedge CLK);
      RST = 0;
      exp = 0;
    end
  endtask

  task hold_check(input b);
    begin
      @(negedge CLK);
      BITVAL = b; Enable = 0; RST = 0;
      @(posedge CLK);
      #1;
      if (CRC !== exp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] state changed while disabled"); end
    end
  endtask

  initial begin
    BITVAL = 0; Enable = 0; RST = 0;
    for (i = 0; i < 4; i = i + 1) cov[i] = 0;
    do_reset;
    // MSB=0 cases
    step(0);
    step(1);
    // MSB=1 cases: reset, feed 1 then zeros
    do_reset;
    step(1);
    for (i = 0; i < 5; i = i + 1) step(0);
    step(0);            // MSB now 1
    step(0);            // MSB=1, bit=0
    hold_check(1);
    do_reset;
    step(1);
    for (i = 0; i < 6; i = i + 1) step(0);
    step(1);            // MSB=1, bit=1
    // all four combinations, from various states
    for (i = 0; i < 300; i = i + 1) step($random);
    for (i = 0; i < 4; i = i + 1)
      if (cov[i] == 0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] scenario %0d not covered", i); end
    $display("PASS: [REQ_FEEDBACK_COMPUTATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_SHIFT_OPERATION =====
module tb_REQ_SHIFT_OPERATION;
    reg __req_done = 1'b0;
  reg BITVAL, Enable, CLK, RST;
  wire [6:0] CRC;
  reg [6:0] model;
  integer i;
  reg cov0, cov1, covm;

  CRC_7 dut(.BITVAL(BITVAL), .Enable(Enable), .CLK(CLK), .RST(RST), .CRC(CRC));

  initial CLK = 0;
  always #5 CLK = ~CLK;

  function [6:0] nxt(input [6:0] c, input b);
    reg inv;
    reg [6:0] n;
    begin
      inv = b ^ c[6];
      n = {c[5:0], 1'b0};
      n[3] = c[2] ^ inv;
      n[0] = inv;
      nxt = n;
    end
  endfunction

  task step(input b, input en);
    begin
      @(negedge CLK);
      BITVAL = b; Enable = en; RST = 0;
      if (en) begin
        if (b == 0 && !model[6]) cov0 = 1;
        if (b == 1 && !model[6]) cov1 = 1;
        if (model[6]) covm = 1;
        model = nxt(model, b);
      end
      @(posedge CLK);
      #1;
      if (CRC !== model)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] CRC=%b expected=%b (bit=%b en=%b)", CRC, model, b, en); end
    end
  endtask

  initial begin
    cov0 = 0; cov1 = 0; covm = 0;
    BITVAL = 0; Enable = 0; RST = 1;
    #2;
    if (CRC !== 7'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] async reset failed"); end
    @(negedge CLK);
    @(negedge CLK);
    RST = 0;
    model = 0;
    // zero bit on zero state
    step(0, 1);
    // single one, then zeros to walk it through the register
    step(1, 1);
    for (i = 0; i < 10; i = i + 1) step(0, 1);
    // ones to reach MSB set
    for (i = 0; i < 10; i = i + 1) step(1, 1);
    // hold check
    step(1, 0);
    step(0, 0);
    // reset then random
    @(negedge CLK);
    RST = 1; #1;
    if (CRC !== 7'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] reset not clearing"); end
    model = 0;
    @(negedge CLK);
    RST = 0;
    for (i = 0; i < 300; i = i + 1) step($random, ($random % 4) != 0);
    if (!cov0 || !cov1 || !covm)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] scenario coverage incomplete"); end
    $display("PASS: [REQ_SHIFT_OPERATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module crc_7_combined_tb;
    tb_REQ_FEEDBACK_COMPUTATION u_REQ_FEEDBACK_COMPUTATION();
    tb_REQ_SHIFT_OPERATION u_REQ_SHIFT_OPERATION();

    initial begin
        wait (u_REQ_FEEDBACK_COMPUTATION.__req_done && u_REQ_SHIFT_OPERATION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
