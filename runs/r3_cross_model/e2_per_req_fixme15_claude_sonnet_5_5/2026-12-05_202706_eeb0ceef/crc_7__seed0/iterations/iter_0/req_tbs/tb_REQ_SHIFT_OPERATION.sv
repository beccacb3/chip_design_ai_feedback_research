module tb_REQ_SHIFT_OPERATION;
  reg BITVAL, Enable, CLK, RST;
  wire [6:0] CRC;
  reg [6:0] exp;
  integer i;
  integer seen_msb0, seen_msb1;

  CRC_7 dut(.BITVAL(BITVAL), .Enable(Enable), .CLK(CLK), .RST(RST), .CRC(CRC));

  initial CLK = 0;
  always #5 CLK = ~CLK;

  function [6:0] nxt(input [6:0] c, input b);
    reg inv;
    begin
      inv = b ^ c[6];
      nxt = {c[5:4], c[3] ^ 1'b0, c[2], c[1], c[0], inv};
      nxt[3] = c[2] ^ inv;
      nxt[6] = c[5];
      nxt[5] = c[4];
      nxt[4] = c[3];
      nxt[2] = c[1];
      nxt[1] = c[0];
      nxt[0] = inv;
    end
  endfunction

  task step(input b, input en);
    begin
      @(negedge CLK);
      BITVAL = b; Enable = en;
      if (en) exp = nxt(exp, b);
      @(posedge CLK);
      #1;
      if (CRC !== exp)
        $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] CRC=%b expected=%b (bit=%b en=%b)", CRC, exp, b, en);
    end
  endtask

  initial begin
    BITVAL = 0; Enable = 0; RST = 1; exp = 0;
    #12;
    if (CRC !== 7'b0) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] reset did not clear CRC");
    @(negedge CLK);
    RST = 0;
    // zero bits from zero state
    for (i = 0; i < 3; i = i + 1) step(0, 1);
    // one bit then zeros: walk a one through the register
    step(1, 1);
    for (i = 0; i < 10; i = i + 1) step(0, 1);
    // MSB set scenarios: feed ones until MSB set, then test both bit values
    for (i = 0; i < 8; i = i + 1) step(1, 1);
    seen_msb0 = 0; seen_msb1 = 0;
    for (i = 0; i < 200; i = i + 1) begin
      if (exp[6]) seen_msb1 = seen_msb1 + 1;
      step($urandom_range(0, 1), 1);
    end
    if (seen_msb1 == 0) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] MSB never set in stimulus");
    // explicit MSB set with both bit values
    while (!exp[6]) step(1, 1);
    step(0, 1);
    while (!exp[6]) step(1, 1);
    step(1, 1);
    // hold when disabled
    for (i = 0; i < 3; i = i + 1) step(i[0], 0);
    step(1, 1);
    // async reset mid-run
    #1 RST = 1;
    #1;
    if (CRC !== 7'b0) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] async reset failed");
    exp = 0;
    @(negedge CLK);
    RST = 0;
    for (i = 0; i < 20; i = i + 1) step($urandom_range(0, 1), 1);
    $display("PASS: [REQ_SHIFT_OPERATION]");
    $finish;
  end
endmodule
