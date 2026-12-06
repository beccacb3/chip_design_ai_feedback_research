module tb_REQ_XOR_FEEDBACK_UPDATE;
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
      if (CRC !== 7'd0) $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] reset value");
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
        $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] CRC=%b expected=%b (bit=%b en=%b)", CRC, m, b, en);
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
      $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] scenario not covered");
    $display("PASS: [REQ_XOR_FEEDBACK_UPDATE]");
    $finish;
  end
endmodule
