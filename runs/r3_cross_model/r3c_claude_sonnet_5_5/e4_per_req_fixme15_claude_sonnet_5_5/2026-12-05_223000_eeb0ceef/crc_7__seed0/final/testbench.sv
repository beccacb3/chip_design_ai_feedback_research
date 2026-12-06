`timescale 1ns/1ps

// ===== Requirement Group: REQ_ASYNC_RESET =====
module tb_REQ_ASYNC_RESET;
    reg __req_done = 1'b0;
  reg BITVAL, Enable, CLK, RST;
  wire [6:0] CRC;

  CRC_7 dut(.BITVAL(BITVAL), .Enable(Enable), .CLK(CLK), .RST(RST), .CRC(CRC));

  initial CLK = 0;
  always #5 CLK = ~CLK;

  task check_zero(input [255:0] what);
    begin
      if (CRC !== 7'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] CRC not zero: %0s, CRC=%b", what, CRC); end
    end
  endtask

  // Reset via legal operation, then load nonzero state. Ends just after a negedge.
  task load_state;
    begin
      @(negedge CLK);
      RST = 1; Enable = 0; BITVAL = 0;
      #1 check_zero("initial reset");
      @(negedge CLK);
      check_zero("initial reset held over clock");
      RST = 0; Enable = 1; BITVAL = 1;
      @(negedge CLK);
      if (^CRC === 1'bx || CRC === 7'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] could not load nonzero state, CRC=%b", CRC); end
    end
  endtask

  // Async reset mid-cycle with given enable/bitval
  task do_reset(input en, input bv, input [255:0] what);
    begin
      load_state;
      #1;
      Enable = en; BITVAL = bv;
      #1;
      RST = 1;
      #1;
      check_zero(what);               // cleared before any clock edge
      @(negedge CLK);
      check_zero(what);               // held across posedge
      @(negedge CLK);
      check_zero(what);
      #1 RST = 0;                     // release away from the clock edge
      #1 check_zero(what);
      Enable = 0;
      @(negedge CLK);
      check_zero(what);               // stays zero with Enable low
    end
  endtask

  integer k;
  initial begin
    RST = 1; Enable = 0; BITVAL = 0;
    #1 check_zero("power-up reset");
    do_reset(0, 0, "reset_asserted");
    do_reset(0, 1, "reset_asserted bitval1");
    do_reset(1, 0, "reset_asserted_with_enable bitval0");
    do_reset(1, 1, "reset_asserted_with_enable bitval1");
    do_reset(1, 1, "reset_asserted_with_bitval");
    // Toggling bitval while reset is held with Enable high
    load_state;
    #2 RST = 1; Enable = 1;
    #1 check_zero("toggling bitval async");
    for (k = 0; k < 4; k = k + 1) begin
      BITVAL = ~BITVAL;
      @(negedge CLK);
      check_zero("toggling bitval");
    end
    RST = 0;
    // Resume after reset: computation works from zero
    BITVAL = 1; Enable = 1;
    @(negedge CLK);
    if (^CRC === 1'bx || CRC === 7'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] no operation after reset release"); end
    $display("PASS: [REQ_ASYNC_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_ENABLE_GATING =====
module tb_REQ_ENABLE_GATING;
    reg __req_done = 1'b0;
  reg BITVAL = 0, Enable = 0, CLK = 0, RST = 0;
  wire [6:0] CRC;
  reg [6:0] snap, refcrc;
  integer k;
  reg [15:0] seq;

  CRC_7 dut(.BITVAL(BITVAL), .Enable(Enable), .CLK(CLK), .RST(RST), .CRC(CRC));

  always #5 CLK = ~CLK;

  // One clock cycle: drive just after a negedge, return at next negedge
  task cycle(input b, input en);
    begin
      BITVAL = b; Enable = en;
      @(negedge CLK);
    end
  endtask

  task do_reset;
    begin
      RST = 1; Enable = 0; BITVAL = 0;
      @(negedge CLK);
      RST = 0;
      @(negedge CLK);
    end
  endtask

  task hold_check(input b, input integer n);
    integer j;
    begin
      snap = CRC;
      if (^snap === 1'bx)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENABLE_GATING] CRC unknown before hold"); end
      for (j = 0; j < n; j = j + 1) begin
        cycle(b, 0);
        if (CRC !== snap)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENABLE_GATING] CRC changed while disabled, bit=%b", b); end
      end
    end
  endtask

  task load_seq(input [15:0] s, input gaps);
    integer j;
    begin
      for (j = 0; j < 16; j = j + 1) begin
        cycle(s[j], 1);
        if (gaps) begin
          hold_check(~s[j], 2);
          hold_check(s[j], 1);
        end
      end
    end
  endtask

  initial begin
    @(negedge CLK);
    // disabled with CRC = 0, BITVAL 0 and 1
    do_reset;
    if (CRC !== 7'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENABLE_GATING] reset state not zero"); end
    hold_check(0, 3);
    hold_check(1, 3);
    if (CRC !== 7'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENABLE_GATING] zero CRC not held"); end

    // single 1 bit gives nonzero CRC; hold with both bit values
    do_reset;
    cycle(1, 1);
    if (CRC === 7'd0 || ^CRC === 1'bx)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENABLE_GATING] CRC not nonzero after enabled 1 bit"); end
    hold_check(0, 4);
    hold_check(1, 4);

    // nonzero CRC from longer sequences, disabled with both bit values
    for (k = 0; k < 8; k = k + 1) begin
      do_reset;
      seq = 16'hA5C3 ^ (k * 16'h1111);
      load_seq(seq, 0);
      hold_check(0, 4);
      hold_check(1, 4);
    end

    // reference run vs run with disabled gaps must match
    seq = 16'h3D96;
    do_reset;
    load_seq(seq, 0);
    refcrc = CRC;
    do_reset;
    load_seq(seq, 1);
    if (CRC !== refcrc)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENABLE_GATING] disabled gaps altered final CRC"); end

    // continuation after hold matches uninterrupted run
    do_reset;
    load_seq(seq, 0);
    cycle(1, 1); cycle(0, 1); cycle(1, 1); cycle(1, 1);
    refcrc = CRC;
    do_reset;
    load_seq(seq, 0);
    hold_check(1, 3);
    hold_check(0, 3);
    cycle(1, 1); cycle(0, 1); cycle(1, 1); cycle(1, 1);
    if (CRC !== refcrc)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENABLE_GATING] continuation after hold differs from uninterrupted run"); end

    $display("PASS: [REQ_ENABLE_GATING]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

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

// ===== Requirement Group: REQ_XOR_FEEDBACK_UPDATE =====
module tb_REQ_XOR_FEEDBACK_UPDATE;
    reg __req_done = 1'b0;
  reg BITVAL, Enable, CLK, RST;
  wire [6:0] CRC;
  reg [6:0] exp;
  integer i;
  reg inv;

  CRC_7 dut(.BITVAL(BITVAL), .Enable(Enable), .CLK(CLK), .RST(RST), .CRC(CRC));

  initial CLK = 0;
  always #5 CLK = ~CLK;

  task chk(input [255:0] name);
    begin
      if (CRC !== exp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] %0s: got %b exp %b", name, CRC, exp); end
    end
  endtask

  // Apply one input at negedge, update model, check after posedge
  task step(input b, input en, input [255:0] name);
    begin
      @(negedge CLK);
      BITVAL = b; Enable = en; RST = 0;
      inv = b ^ exp[6];
      if (en) exp = {exp[5:3], exp[2]^inv, exp[1:0], inv};
      @(posedge CLK);
      #1;
      chk(name);
    end
  endtask

  task do_reset;
    begin
      @(negedge CLK);
      RST = 1; Enable = 0; BITVAL = 0;
      @(posedge CLK);
      #1;
      exp = 0;
      chk("reset");
      @(negedge CLK);
      RST = 0;
    end
  endtask

  // Reset, load a 1, shift zeros until MSB (model) is 1
  task load_msb;
    integer k;
    begin
      do_reset;
      step(1, 1, "load1");
      k = 0;
      while (exp[6] !== 1'b1 && k < 20) begin
        step(0, 1, "shift_to_msb");
        k = k + 1;
      end
      if (exp[6] !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] could not set MSB in model"); end
    end
  endtask

  initial begin
    RST = 0; Enable = 0; BITVAL = 0; exp = 0;
    do_reset;
    // feedback zero (MSB=0, BITVAL=0)
    step(0, 1, "feedback_zero");
    step(0, 1, "feedback_zero2");
    // feedback one from BITVAL
    step(1, 1, "feedback_one");
    step(1, 1, "feedback_one_b");
    step(0, 1, "feedback_zero_with_state");
    // feedback one from MSB (BITVAL=0, MSB=1)
    load_msb;
    step(0, 1, "one_from_msb");
    step(0, 1, "one_from_msb2");
    // feedback zero from both one (BITVAL=1, MSB=1)
    load_msb;
    step(1, 1, "zero_from_both_one");
    step(1, 1, "zero_from_both_one_b");
    // hold when disabled
    step(1, 0, "hold1");
    step(0, 0, "hold0");
    // random with enable mix
    for (i = 0; i < 300; i = i + 1)
      step($random, ($random & 3) != 0, "random");
    do_reset;
    for (i = 0; i < 300; i = i + 1)
      step($random, 1, "random_en");
    $display("PASS: [REQ_XOR_FEEDBACK_UPDATE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module crc_7_combined_tb;
    tb_REQ_ASYNC_RESET u_REQ_ASYNC_RESET();
    tb_REQ_ENABLE_GATING u_REQ_ENABLE_GATING();
    tb_REQ_FEEDBACK_COMPUTATION u_REQ_FEEDBACK_COMPUTATION();
    tb_REQ_SHIFT_OPERATION u_REQ_SHIFT_OPERATION();
    tb_REQ_XOR_FEEDBACK_UPDATE u_REQ_XOR_FEEDBACK_UPDATE();

    initial begin
        wait (u_REQ_ASYNC_RESET.__req_done && u_REQ_ENABLE_GATING.__req_done && u_REQ_FEEDBACK_COMPUTATION.__req_done && u_REQ_SHIFT_OPERATION.__req_done && u_REQ_XOR_FEEDBACK_UPDATE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
