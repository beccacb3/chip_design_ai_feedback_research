module tb_REQ_SHIFT_OPERATION;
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
        $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] CRC=%b expected=%b (bit=%b en=%b)", CRC, exp, b, en);
    end
  endtask

  task do_reset;
    begin
      @(negedge CLK);
      Enable = 0; BITVAL = 0; RST = 1;
      #1;
      if (CRC !== 7'b0) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] async reset failed");
      exp = 0;
      @(negedge CLK);
      Enable = 0; RST = 0;
    end
  endtask

  initial begin
    cnt_m0b0 = 0; cnt_m0b1 = 0; cnt_m1b0 = 0; cnt_m1b1 = 0;
    BITVAL = 0; Enable = 0; RST = 1; exp = 0;
    #12;
    if (CRC !== 7'b0) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] reset did not clear CRC");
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
    if (!exp[6]) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] could not reach MSB set");
    step(0, 1);
    n = 0;
    while (!exp[6] && n < 200) begin step(1, 1); n = n + 1; end
    if (!exp[6]) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] could not reach MSB set");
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
      $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] scenario not covered m0b0=%0d m0b1=%0d m1b0=%0d m1b1=%0d",
             cnt_m0b0, cnt_m0b1, cnt_m1b0, cnt_m1b1);

    $display("PASS: [REQ_SHIFT_OPERATION]");
    $finish;
  end
endmodule
