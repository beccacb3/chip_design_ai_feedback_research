module tb_REQ_XOR_FEEDBACK_UPDATE;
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
        $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] %0s: got %b exp %b", name, CRC, exp);
    end
  endtask

  task step(input b, input en, input [255:0] name);
    begin
      @(negedge CLK);
      BITVAL = b; Enable = en; RST = 0;
      inv = b ^ exp[6];
      if (en) exp = {exp[5:4], exp[3] , exp[2]^inv, exp[1:0], inv};
      @(posedge CLK);
      #1;
      chk(name);
    end
  endtask

  task do_reset;
    begin
      @(negedge CLK);
      RST = 1; Enable = 0; BITVAL = 0;
      #1;
      exp = 0;
      chk("reset");
      @(negedge CLK);
      RST = 0;
    end
  endtask

  initial begin
    RST = 0; Enable = 0; BITVAL = 0; exp = 0;
    do_reset;
    // feedback zero
    step(0, 1, "feedback_zero");
    // feedback one
    step(1, 1, "feedback_one");
    do_reset;
    // load MSB=1: feed 1 then zeros
    step(1, 1, "load1");
    for (i = 0; i < 5; i = i + 1) step(0, 1, "shift");
    if (exp[6] !== 1'b1) $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] model msb not set");
    step(0, 1, "one_from_msb");
    do_reset;
    step(1, 1, "load1");
    for (i = 0; i < 5; i = i + 1) step(0, 1, "shift");
    step(1, 1, "zero_from_both_one");
    // hold when disabled
    step(1, 0, "hold1");
    step(0, 0, "hold0");
    // random
    for (i = 0; i < 300; i = i + 1)
      step($random, ($random & 3) != 0, "random");
    do_reset;
    for (i = 0; i < 300; i = i + 1)
      step($random, 1, "random_en");
    $display("PASS: [REQ_XOR_FEEDBACK_UPDATE]");
    $finish;
  end
endmodule
