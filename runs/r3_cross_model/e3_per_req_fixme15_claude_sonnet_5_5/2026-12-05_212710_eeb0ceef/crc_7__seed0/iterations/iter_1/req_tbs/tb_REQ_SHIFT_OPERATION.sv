module tb_REQ_SHIFT_OPERATION;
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
        $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] CRC=%b expected=%b (bit=%b en=%b)", CRC, exp, b, en);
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
        $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] could not reach MSB set state");
    end
  endtask

  task do_reset;
    begin
      @(negedge CLK);
      RST = 1; Enable = 0; BITVAL = 0;
      @(posedge CLK); #1;
      if (CRC !== 7'b0) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] reset did not clear CRC");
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
      $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] scenarios not covered");
    $display("PASS: [REQ_SHIFT_OPERATION]");
    $finish;
  end
endmodule
