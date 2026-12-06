module tb_REQ_SHIFT_OPERATION;
  reg BITVAL, Enable, CLK, RST;
  wire [6:0] CRC;
  reg [6:0] exp;
  integer i;
  reg msb_seen0, msb_seen1;

  CRC_7 dut(.BITVAL(BITVAL), .Enable(Enable), .CLK(CLK), .RST(RST), .CRC(CRC));

  initial CLK = 0;
  always #5 CLK = ~CLK;

  function [6:0] nxt(input [6:0] c, input b);
    reg inv;
    begin
      inv = b ^ c[6];
      nxt = {c[5:4], c[3]^1'b0, c[2]^inv, c[1], c[0], inv};
      nxt = {c[5], c[4], c[3], c[2]^inv, c[1], c[0], inv};
    end
  endfunction

  task step(input b, input en);
    begin
      @(negedge CLK);
      BITVAL = b; Enable = en;
      if (en) begin
        if (exp[6] && !b) msb_seen0 = 1;
        if (exp[6] && b) msb_seen1 = 1;
        exp = nxt(exp, b);
      end
      @(posedge CLK);
      #1;
      if (CRC !== exp)
        $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] CRC=%b expected=%b (bit=%b en=%b)", CRC, exp, b, en);
    end
  endtask

  initial begin
    msb_seen0 = 0; msb_seen1 = 0;
    BITVAL = 0; Enable = 0; RST = 1; exp = 0;
    @(posedge CLK); #1;
    if (CRC !== 7'b0) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] reset did not clear CRC");
    @(negedge CLK); RST = 0;
    // bitval zero with zero state
    step(0, 1);
    // bitval one, MSB clear
    step(1, 1);
    step(0, 1);
    step(0, 1);
    step(0, 1);
    step(0, 1);
    step(0, 1);
    // CRC[6] should now be set
    if (exp[6] !== 1'b1) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] tb: MSB not set");
    step(0, 1);
    // hold
    step(1, 0);
    step(0, 0);
    step(1, 1);
    for (i = 0; i < 20; i = i + 1) step(1, 1);
    for (i = 0; i < 20; i = i + 1) step(0, 1);
    for (i = 0; i < 300; i = i + 1) step($random, ($random & 3) != 0);
    if (!msb_seen0 || !msb_seen1)
      $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] MSB scenarios not covered");
    $display("PASS: [REQ_SHIFT_OPERATION]");
    $finish;
  end
endmodule
