module tb_REQ_SHIFT_OPERATION;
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
        $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] CRC=%b expected=%b (bit=%b en=%b)", CRC, model, b, en);
    end
  endtask

  initial begin
    cov0 = 0; cov1 = 0; covm = 0;
    BITVAL = 0; Enable = 0; RST = 1;
    #2;
    if (CRC !== 7'b0) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] async reset failed");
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
    if (CRC !== 7'b0) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] reset not clearing");
    model = 0;
    @(negedge CLK);
    RST = 0;
    for (i = 0; i < 300; i = i + 1) step($random, ($random % 4) != 0);
    if (!cov0 || !cov1 || !covm)
      $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] scenario coverage incomplete");
    $display("PASS: [REQ_SHIFT_OPERATION]");
    $finish;
  end
endmodule
