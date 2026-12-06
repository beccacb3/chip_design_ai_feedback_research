`timescale 1ns/1ps

// ===== Requirement Group: REQ_ASYNC_RESET =====
module tb_REQ_ASYNC_RESET;
    reg __req_done = 1'b0;
  reg BITVAL = 0, Enable = 0, CLK = 0, RST = 0;
  wire [6:0] CRC;
  integer i, j;

  CRC_7 dut(.BITVAL(BITVAL), .Enable(Enable), .CLK(CLK), .RST(RST), .CRC(CRC));

  task automatic load_state;
    begin
      RST = 1; #3; RST = 0; #2;
      Enable = 1; BITVAL = 1;
      repeat (5) begin
        #5 CLK = 1; #5 CLK = 0;
      end
      #1;
      if (CRC === 7'b0 || ^CRC === 1'bx)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] could not load nonzero state"); end
    end
  endtask

  task automatic chk0(input [255:0] msg);
    begin
      if (CRC !== 7'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] CRC not zero: %0s, got %b", msg, CRC); end
    end
  endtask

  initial begin
    // reset_asserted: async, no clock edge
    load_state;
    Enable = 0; BITVAL = 0; #2;
    RST = 1; #1;
    chk0("async reset no clock");
    #5 RST = 0;

    // reset_asserted_with_enable
    load_state;
    Enable = 1; BITVAL = 0; #2;
    RST = 1; #1;
    chk0("async reset with enable");
    repeat (3) begin
      #5 CLK = 1; #1; chk0("enable, clock during reset"); #4 CLK = 0;
    end
    RST = 0;

    // reset_asserted_with_bitval
    load_state;
    Enable = 0; BITVAL = 1; #2;
    RST = 1; #1;
    chk0("async reset with bitval");
    RST = 0;

    // all combos held in reset across clocks
    for (i = 0; i < 4; i = i + 1) begin
      load_state;
      Enable = i[0]; BITVAL = i[1]; #2;
      RST = 1; #1;
      chk0("combo reset");
      for (j = 0; j < 3; j = j + 1) begin
        #5 CLK = 1; #1; chk0("combo clocked in reset"); #4 CLK = 0;
        BITVAL = ~BITVAL;
      end
      RST = 0; #1;
    end

    $display("PASS: [REQ_ASYNC_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_ENABLE_GATING =====
module tb_REQ_ENABLE_GATING;
    reg __req_done = 1'b0;
  reg BITVAL, Enable, CLK, RST;
  wire [6:0] CRC;
  reg [6:0] snap;
  integer i;

  CRC_7 dut(.BITVAL(BITVAL), .Enable(Enable), .CLK(CLK), .RST(RST), .CRC(CRC));

  initial CLK = 0;
  always #5 CLK = ~CLK;

  task step(input b, input en);
    begin
      @(negedge CLK);
      BITVAL = b; Enable = en;
      @(posedge CLK);
      #1;
    end
  endtask

  task hold_check(input b, input integer n, input toggle);
    integer k;
    reg bb;
    begin
      snap = CRC;
      bb = b;
      for (k = 0; k < n; k = k + 1) begin
        step(bb, 1'b0);
        if (CRC !== snap)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENABLE_GATING] CRC changed while disabled (bit=%b) exp=%b got=%b", bb, snap, CRC); end
        if (toggle) bb = ~bb;
      end
    end
  endtask

  task load(input [7:0] pat);
    integer k;
    begin
      for (k = 0; k < 8; k = k + 1)
        step(pat[k], 1'b1);
    end
  endtask

  initial begin
    BITVAL = 0; Enable = 0; RST = 1;
    @(negedge CLK);
    @(posedge CLK); #1;
    if (CRC !== 7'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENABLE_GATING] reset did not clear CRC"); end
    @(negedge CLK);
    RST = 0;

    // zero CRC held while disabled
    hold_check(1'b0, 3, 0);
    hold_check(1'b1, 3, 0);

    // nonzero state
    load(8'hB5);
    if (CRC === 7'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENABLE_GATING] could not reach nonzero CRC"); end
    hold_check(1'b0, 5, 0);
    hold_check(1'b1, 5, 0);
    hold_check(1'b0, 8, 1);

    // continuation after disable: state preserved then updates
    snap = CRC;
    step(1'b1, 1'b1);
    if (CRC === snap)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENABLE_GATING] CRC did not update after re-enable"); end

    // second nonzero state
    load(8'h2D);
    if (CRC === 7'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENABLE_GATING] second state zero"); end
    hold_check(1'b1, 6, 0);
    hold_check(1'b0, 6, 1);

    $display("PASS: [REQ_ENABLE_GATING]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_FEEDBACK_COMPUTATION =====
module tb_REQ_FEEDBACK_COMPUTATION;
    reg __req_done = 1'b0;
  reg BITVAL=0, Enable=0, CLK=0, RST=0;
  wire [6:0] CRC;
  reg [6:0] m;
  integer cov[0:3];
  integer i, t;

  CRC_7 dut(.BITVAL(BITVAL), .Enable(Enable), .CLK(CLK), .RST(RST), .CRC(CRC));

  always #5 CLK = ~CLK;

  task step(input b, input en);
    reg inv;
    begin
      @(negedge CLK);
      BITVAL = b; Enable = en;
      inv = b ^ m[6];
      if (en) begin
        cov[{m[6], b}] = cov[{m[6], b}] + 1;
        m = {m[5:0], 1'b0} ^ (inv ? 7'b0001001 : 7'b0);
      end
      @(posedge CLK);
      #1;
      if (CRC !== m)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] CRC=%b expected=%b (bit=%b en=%b)", CRC, m, b, en); end
    end
  endtask

  task do_reset;
    begin
      @(negedge CLK);
      RST = 1; #1;
      m = 0;
      if (CRC !== 7'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] async reset failed"); end
      @(posedge CLK); #1;
      RST = 0;
    end
  endtask

  initial begin
    for (i = 0; i < 4; i = i + 1) cov[i] = 0;
    m = 0;
    do_reset;
    // MSB=0 with both bit values
    step(0, 1);
    step(1, 1);
    // Drive a 1 into the register, then shift until MSB=1
    do_reset;
    step(1, 1);
    for (i = 0; i < 8; i = i + 1) step(0, 1);
    // Enable low holds state
    step(1, 0);
    step(0, 0);
    // Directed trials: MSB=1 with BITVAL 0 and 1
    for (t = 0; t < 8; t = t + 1) begin
      do_reset;
      step(1, 1);
      for (i = 0; i < 6; i = i + 1) step(t[i%3], 1);
      step(t[0], 1);
      step(t[1], 1);
      step(~t[2], 1);
    end
    // Random run
    for (i = 0; i < 400; i = i + 1) step($random, ($random % 4) != 0);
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
  reg [6:0] exp;
  integer i, guard;
  reg seen_b0_zero, seen_b1_zero, seen_msb0, seen_msb1;

  CRC_7 dut(.BITVAL(BITVAL), .Enable(Enable), .CLK(CLK), .RST(RST), .CRC(CRC));

  initial CLK = 0;
  always #5 CLK = ~CLK;

  // Reference model: shift toward higher indices, XOR feedback at bit 3
  function [6:0] nxt(input [6:0] c, input b);
    reg inv;
    begin
      inv = b ^ c[6];
      nxt = {c[5], c[4], c[3], c[2] ^ inv, c[1], c[0], inv};
    end
  endfunction

  task step(input b, input en);
    begin
      @(negedge CLK);
      BITVAL = b; Enable = en;
      if (en) begin
        if (exp == 7'b0 && !b) seen_b0_zero = 1;
        if (exp == 7'b0 && b) seen_b1_zero = 1;
        if (exp[6] && !b) seen_msb0 = 1;
        if (exp[6] && b) seen_msb1 = 1;
        exp = nxt(exp, b);
      end
      @(posedge CLK);
      #1;
      if (CRC !== exp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] CRC=%b expected=%b (bit=%b en=%b)", CRC, exp, b, en); end
    end
  endtask

  // Drive bit b until exp[6] is set (bounded)
  task fill_msb(input b);
    begin
      guard = 0;
      while (!exp[6] && guard < 20) begin
        step(b, 1);
        guard = guard + 1;
      end
      if (!exp[6])
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] could not reach MSB set state"); end
    end
  endtask

  task do_reset;
    begin
      @(negedge CLK);
      RST = 1; Enable = 0; BITVAL = 0;
      @(posedge CLK); #1;
      if (CRC !== 7'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] reset did not clear CRC"); end
      exp = 0;
      @(negedge CLK);
      RST = 0;
    end
  endtask

  initial begin
    seen_b0_zero = 0; seen_b1_zero = 0; seen_msb0 = 0; seen_msb1 = 0;
    BITVAL = 0; Enable = 0; RST = 1; exp = 0;
    do_reset;

    // bitval 0 with zero state, then bitval 1 with MSB clear
    step(0, 1);
    step(1, 1);
    // walk the single 1 up through every bit
    for (i = 0; i < 8; i = i + 1) step(0, 1);

    // MSB set with BITVAL=0 and =1 (feedback), starting from reset
    do_reset;
    step(1, 1);
    fill_msb(0);
    step(0, 1);
    do_reset;
    step(1, 1);
    fill_msb(0);
    step(1, 1);
    do_reset;
    step(1, 1);
    fill_msb(1);
    step(1, 1);
    step(0, 1);

    // hold with Enable low
    step(1, 0);
    step(0, 0);
    step(1, 1);
    step(1, 0);

    for (i = 0; i < 20; i = i + 1) step(1, 1);
    for (i = 0; i < 20; i = i + 1) step(0, 1);
    for (i = 0; i < 300; i = i + 1) step($random, ($random & 3) != 0);

    if (!seen_b0_zero || !seen_b1_zero || !seen_msb0 || !seen_msb1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] scenarios not covered"); end
    $display("PASS: [REQ_SHIFT_OPERATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_XOR_FEEDBACK_UPDATE =====
module tb_REQ_XOR_FEEDBACK_UPDATE;
    reg __req_done = 1'b0;
  reg BITVAL, Enable, CLK, RST;
  wire [6:0] CRC;
  reg [6:0] m;
  integer i;
  reg seen_a, seen_b, seen_c, seen_d;

  CRC_7 dut(.BITVAL(BITVAL), .Enable(Enable), .CLK(CLK), .RST(RST), .CRC(CRC));

  initial CLK = 0;
  always #5 CLK = ~CLK;

  task do_reset;
    begin
      RST = 1; @(posedge CLK); #1;
      m = 0;
      if (CRC !== 7'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] reset value"); end
      RST = 0;
    end
  endtask

  task step(input b, input en);
    reg inv;
    reg [6:0] n;
    begin
      BITVAL = b; Enable = en;
      inv = b ^ m[6];
      n = {m[5:0], 1'b0};
      n[3] = m[2] ^ inv;
      n[0] = inv;
      if (en) begin
        if (m[6] == 0 && b == 0) seen_a = 1;
        if (m[6] == 0 && b == 1) seen_b = 1;
        if (m[6] == 1 && b == 0) seen_c = 1;
        if (m[6] == 1 && b == 1) seen_d = 1;
        m = n;
      end
      @(posedge CLK); #1;
      if (CRC !== m)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] CRC=%b expected=%b (bit=%b en=%b)", CRC, m, b, en); end
    end
  endtask

  initial begin
    seen_a = 0; seen_b = 0; seen_c = 0; seen_d = 0;
    BITVAL = 0; Enable = 0; RST = 0;
    #2;
    do_reset;
    // feedback zero
    step(0, 1);
    step(0, 1);
    // feedback one
    do_reset;
    step(1, 1);
    // drive ones until MSB set, then both-one case
    i = 0;
    while (m[6] == 0 && i < 20) begin step(1, 1); i = i + 1; end
    step(1, 1); // msb=1,bit=1
    // msb one, bit zero
    do_reset;
    i = 0;
    while (m[6] == 0 && i < 20) begin step(1, 1); i = i + 1; end
    step(0, 1);
    // hold check
    step(1, 0);
    step(0, 0);
    // random
    for (i = 0; i < 500; i = i + 1)
      step($random, ($random % 4) != 0);
    // more directed from reset w/ random
    for (i = 0; i < 20; i = i + 1) begin
      do_reset;
      repeat (12) step($random, 1);
    end
    if (!(seen_a && seen_b && seen_c && seen_d))
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] scenario not covered"); end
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
