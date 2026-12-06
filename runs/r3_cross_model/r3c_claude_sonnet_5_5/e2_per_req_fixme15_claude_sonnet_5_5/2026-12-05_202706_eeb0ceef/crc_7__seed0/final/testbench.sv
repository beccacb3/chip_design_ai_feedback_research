`timescale 1ns/1ps

// ===== Requirement Group: REQ_ASYNC_RESET =====
module tb_REQ_ASYNC_RESET;
    reg __req_done = 1'b0;
  reg BITVAL, Enable, CLK, RST;
  wire [6:0] CRC;

  CRC_7 dut(.BITVAL(BITVAL), .Enable(Enable), .CLK(CLK), .RST(RST), .CRC(CRC));

  initial CLK = 0;
  always #5 CLK = ~CLK;

  task chk0(input [255:0] what);
    begin
      if (CRC !== 7'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] CRC not zero (%0h) : %0s", CRC, what); end
    end
  endtask

  task get_nonzero;
    integer i;
    begin
      @(negedge CLK);
      RST = 0; Enable = 1; BITVAL = 1;
      for (i = 0; i < 4; i = i + 1) begin
        @(negedge CLK);
        BITVAL = (i % 2) ? 1'b0 : 1'b1;
      end
      #1;
      if (CRC === 7'b0 || ^CRC === 1'bx)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] could not reach nonzero state"); end
    end
  endtask

  task async_reset_check(input en, input bv);
    integer j;
    begin
      get_nonzero;
      Enable = en; BITVAL = bv;
      #2;
      RST = 1;
      #1;
      chk0("async clear without clock edge");
      for (j = 0; j < 3; j = j + 1) begin
        @(posedge CLK); #1;
        chk0("held in reset across clock");
      end
      @(negedge CLK);
      RST = 0; Enable = 0;
      @(posedge CLK); #1;
      chk0("stays zero after release with Enable low");
    end
  endtask

  integer e, b;
  initial begin
    RST = 1; Enable = 0; BITVAL = 0;
    #1;
    chk0("initial reset");
    for (e = 0; e < 2; e = e + 1)
      for (b = 0; b < 2; b = b + 1)
        async_reset_check(e[0], b[0]);

    // Reset priority with Enable=1, BITVAL=1 held
    get_nonzero;
    Enable = 1; BITVAL = 1;
    #2 RST = 1; #1;
    chk0("priority over enable/bitval");
    repeat (4) begin @(posedge CLK); #1; chk0("priority across clocks"); end

    // Recovery: first enabled bit after reset updates CRC
    @(negedge CLK);
    RST = 0; Enable = 1; BITVAL = 1;
    @(posedge CLK); #1;
    if (CRC === 7'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_ASYNC_RESET] CRC did not update after reset release"); end

    // Mid-cycle reset pulse between clock edges
    @(negedge CLK);
    Enable = 0;
    #1 RST = 1; #1 RST = 0;
    chk0("reset pulse between edges");

    $display("PASS: [REQ_ASYNC_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_ENABLE_GATING =====
module tb_REQ_ENABLE_GATING;
    reg __req_done = 1'b0;
  reg BITVAL = 0, Enable = 0, CLK = 0, RST = 0;
  wire [6:0] CRC;
  reg [6:0] saved;
  integer i, k;

  CRC_7 dut(.BITVAL(BITVAL), .Enable(Enable), .CLK(CLK), .RST(RST), .CRC(CRC));

  always #5 CLK = ~CLK;

  task step(input b, input en);
    begin
      @(negedge CLK);
      BITVAL = b;
      Enable = en;
      @(posedge CLK);
      #1;
    end
  endtask

  task hold_check(input b, input integer n, input [6:0] exp);
    integer j;
    begin
      for (j = 0; j < n; j = j + 1) begin
        step(b, 0);
        if (CRC !== exp)
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENABLE_GATING] CRC changed while disabled, bit=%0b exp=%h got=%h", b, exp, CRC); end
      end
    end
  endtask

  initial begin
    // reset to known state
    RST = 1;
    @(negedge CLK);
    @(posedge CLK); #1;
    RST = 0;
    if (CRC !== 7'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENABLE_GATING] reset did not clear CRC"); end

    // disabled with zero CRC
    hold_check(0, 3, 7'b0);
    hold_check(1, 3, 7'b0);

    // load nonzero state
    step(1, 1);
    step(0, 1);
    step(1, 1);
    step(1, 1);
    saved = CRC;
    if (saved === 7'b0 || ^saved === 1'bx)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENABLE_GATING] could not load nonzero CRC"); end

    // disabled with nonzero CRC
    hold_check(0, 4, saved);
    hold_check(1, 4, saved);
    for (i = 0; i < 16; i = i + 1) begin
      step(i[0] ^ i[1], 0);
      if (CRC !== saved)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENABLE_GATING] CRC changed on toggling bit while disabled"); end
    end

    // try several nonzero states
    for (k = 0; k < 6; k = k + 1) begin
      step(k[0], 1);
      step(~k[1], 1);
      step(1, 1);
      saved = CRC;
      hold_check(0, 2, saved);
      hold_check(1, 2, saved);
    end

    // reset still works while disabled
    @(negedge CLK);
    Enable = 0;
    RST = 1;
    @(posedge CLK); #1;
    if (CRC !== 7'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_ENABLE_GATING] reset while disabled failed"); end
    RST = 0;

    $display("PASS: [REQ_ENABLE_GATING]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_FEEDBACK_COMPUTATION =====
module tb_REQ_FEEDBACK_COMPUTATION;
    reg __req_done = 1'b0;
  reg BITVAL, Enable, CLK, RST;
  wire [6:0] CRC;
  reg [6:0] m;
  reg [3:0] cov;
  integer i;

  CRC_7 dut(.BITVAL(BITVAL), .Enable(Enable), .CLK(CLK), .RST(RST), .CRC(CRC));

  initial CLK = 0;
  always #5 CLK = ~CLK;

  task step(input b, input en);
    reg inv;
    begin
      @(negedge CLK);
      BITVAL = b; Enable = en;
      inv = b ^ m[6];
      if (en) begin
        cov[{m[6], b}] = 1'b1;
        m = {m[5:0], inv};
        m[3] = m[3] ^ inv;
        // m[3] new = old[2] ^ inv, m[0] = inv
      end
      @(posedge CLK);
      #1;
      if (CRC !== m)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] CRC=%b expected=%b (bit=%b en=%b)", CRC, m, b, en); end
    end
  endtask

  initial begin
    cov = 0; BITVAL = 0; Enable = 0; RST = 1; m = 0;
    #12;
    if (CRC !== 7'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] reset not applied"); end
    @(negedge CLK);
    RST = 0;
    // msb=0, bit=0 and bit=1 from reset state
    step(0, 1);
    step(1, 1);
    // feed ones to bring MSB high, then all combos
    for (i = 0; i < 8; i = i + 1) step(1, 1);
    for (i = 0; i < 300; i = i + 1) begin
      step($random, 1);
      if (i % 25 == 0) step($random, 0);
    end
    // directed: MSB high with bit 0 and 1
    for (i = 0; i < 40; i = i + 1) begin
      step(i[0] ^ i[1], 1);
    end
    if (cov !== 4'b1111)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] coverage incomplete %b", cov); end
    // async reset
    @(negedge CLK);
    #1 RST = 1;
    #1;
    if (CRC !== 7'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] async reset failed"); end
    m = 0;
    @(negedge CLK);
    RST = 0;
    step(1, 1);
    step(0, 1);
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
  integer i, n;
  integer cnt_m0b0, cnt_m0b1, cnt_m1b0, cnt_m1b1;
  reg hb;

  CRC_7 dut(.BITVAL(BITVAL), .Enable(Enable), .CLK(CLK), .RST(RST), .CRC(CRC));

  initial CLK = 0;
  always #5 CLK = ~CLK;

  // Shift toward higher indices; inv feeds bit0 and is XORed into bit3
  function [6:0] nxt(input [6:0] c, input b);
    reg inv;
    reg [6:0] r;
    begin
      inv = b ^ c[6];
      r = {c[5:0], 1'b0};
      r[0] = inv;
      r[3] = c[2] ^ inv;
      nxt = r;
    end
  endfunction

  task step(input b, input en);
    begin
      @(negedge CLK);
      BITVAL = b; Enable = en;
      if (en) begin
        if (exp[6]) begin
          if (b) cnt_m1b1 = cnt_m1b1 + 1; else cnt_m1b0 = cnt_m1b0 + 1;
        end else begin
          if (b) cnt_m0b1 = cnt_m0b1 + 1; else cnt_m0b0 = cnt_m0b0 + 1;
        end
        exp = nxt(exp, b);
      end
      @(posedge CLK);
      #1;
      if (CRC !== exp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] CRC=%b expected=%b (bit=%b en=%b)", CRC, exp, b, en); end
    end
  endtask

  task do_reset;
    begin
      @(negedge CLK);
      Enable = 0; BITVAL = 0; RST = 1;
      #1;
      if (CRC !== 7'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] async reset failed"); end
      exp = 0;
      @(negedge CLK);
      Enable = 0; RST = 0;
    end
  endtask

  initial begin
    cnt_m0b0 = 0; cnt_m0b1 = 0; cnt_m1b0 = 0; cnt_m1b1 = 0;
    BITVAL = 0; Enable = 0; RST = 1; exp = 0;
    #12;
    if (CRC !== 7'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] reset did not clear CRC"); end
    @(negedge CLK);
    Enable = 0; RST = 0;

    // bit 0 from zero state
    for (i = 0; i < 3; i = i + 1) step(0, 1);
    // single one walked through the register
    step(1, 1);
    for (i = 0; i < 10; i = i + 1) step(0, 1);
    // ones
    for (i = 0; i < 8; i = i + 1) step(1, 1);
    // random mix
    for (i = 0; i < 200; i = i + 1) step($urandom_range(0, 1), 1);

    // explicit MSB-set with bit 0 and bit 1
    n = 0;
    while (!exp[6] && n < 200) begin step(1, 1); n = n + 1; end
    if (!exp[6]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] could not reach MSB set"); end
    step(0, 1);
    n = 0;
    while (!exp[6] && n < 200) begin step(1, 1); n = n + 1; end
    if (!exp[6]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] could not reach MSB set"); end
    step(1, 1);

    // hold when disabled
    for (i = 0; i < 4; i = i + 1) begin
      hb = i[0];
      step(hb, 0);
    end
    step(1, 1);

    // async reset mid-run, then continue
    do_reset;
    for (i = 0; i < 40; i = i + 1) step($urandom_range(0, 1), 1);

    if (cnt_m0b0 == 0 || cnt_m0b1 == 0 || cnt_m1b0 == 0 || cnt_m1b1 == 0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] scenario not covered m0b0=%0d m0b1=%0d m1b0=%0d m1b1=%0d",
             cnt_m0b0, cnt_m0b1, cnt_m1b0, cnt_m1b1); end

    $display("PASS: [REQ_SHIFT_OPERATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_XOR_FEEDBACK_UPDATE =====
module tb_REQ_XOR_FEEDBACK_UPDATE;
    reg __req_done = 1'b0;
  reg b, en, clk, rst;
  wire [6:0] crc;
  reg [6:0] exp;
  integer i;
  integer cnt [0:3];
  reg inv;

  CRC_7 dut(.BITVAL(b), .Enable(en), .CLK(clk), .RST(rst), .CRC(crc));

  initial clk = 0;
  always #5 clk = ~clk;

  task step(input bit_in, input enable_in);
    begin
      @(negedge clk);
      b = bit_in; en = enable_in; rst = 0;
      inv = bit_in ^ exp[6];
      if (enable_in) begin
        cnt[{exp[6], bit_in}] = cnt[{exp[6], bit_in}] + 1;
        exp = {exp[5:3], exp[2]^inv, exp[1], exp[0], inv};
        // bits: [6]=e5,[5]=e4,[4]=e3,[3]=e2^inv,[2]=e1,[1]=e0,[0]=inv
      end
      @(posedge clk);
      #1;
      if (crc !== exp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] crc=%b exp=%b b=%b en=%b", crc, exp, bit_in, enable_in); end
    end
  endtask

  task do_reset;
    begin
      @(negedge clk);
      rst = 1; en = 0; b = 0;
      #1;
      exp = 0;
      @(posedge clk);
      #1;
      if (crc !== 7'd0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] reset failed"); end
    end
  endtask

  initial begin
    for (i = 0; i < 4; i = i + 1) cnt[i] = 0;
    b = 0; en = 0; rst = 1; exp = 0;
    do_reset;
    // feedback zero: msb 0, bit 0
    step(0, 1);
    // feedback one: msb 0, bit 1
    step(1, 1);
    // drive 1s until MSB=1
    for (i = 0; i < 10; i = i + 1) step(1, 1);
    // random-ish sequences with checks of all cases
    do_reset;
    for (i = 0; i < 20; i = i + 1) step(i % 3 == 0, 1);
    // hold with enable low
    for (i = 0; i < 4; i = i + 1) step(i[0], 0);
    for (i = 0; i < 500; i = i + 1) begin
      step($random, ($random % 8) != 0);
    end
    // directed: ensure MSB=1 cases
    do_reset;
    for (i = 0; i < 7; i = i + 1) step(1, 1);
    for (i = 0; i < 40; i = i + 1) step(i[1] ^ i[0], 1);
    for (i = 0; i < 4; i = i + 1)
      if (cnt[i] == 0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] scenario %0d not covered", i); end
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
