module tb_REQ_FEEDBACK_COMPUTATION;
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
        $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] CRC=%b expected=%b", CRC, exp);
    end
  endtask

  task do_reset;
    begin
      @(negedge CLK);
      RST = 1; Enable = 0; BITVAL = 0;
      #1;
      if (CRC !== 7'b0)
        $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] reset did not clear");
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
        $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] state changed while disabled");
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
        $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] scenario %0d not covered", i);
    $display("PASS: [REQ_FEEDBACK_COMPUTATION]");
    $finish;
  end
endmodule
