module tb;
  reg BITVAL, Enable, CLK, RST;
  wire [6:0] CRC;
  reg [6:0] exp;
  integer i;

  CRC_7 dut(.BITVAL(BITVAL), .Enable(Enable), .CLK(CLK), .RST(RST), .CRC(CRC));

  initial CLK = 0;
  always #5 CLK = ~CLK;

  function [6:0] nxt(input [6:0] c, input b);
    reg inv;
    begin
      inv = b ^ c[6];
      nxt = {c[5], c[4], c[3], c[2] ^ inv, c[1], c[0], inv};
    end
  endfunction

  task chk(input [255:0] tag);
    begin
      if (CRC !== exp)
        $fatal(1, "FAIL: %0s CRC=%h expected=%h", tag, CRC, exp);
    end
  endtask

  // drive on negedge, check after next posedge
  task step(input en, input b);
    begin
      @(negedge CLK);
      Enable = en; BITVAL = b;
      if (en) exp = nxt(exp, b);
      @(posedge CLK);
      #1;
    end
  endtask

  initial begin
    BITVAL = 0; Enable = 0; RST = 0;
    // async reset, no clock edge needed
    #2 RST = 1;
    #1 exp = 0;
    chk("[REQ_ASYNC_RESET] reset asserted");
    @(negedge CLK);
    RST = 0;

    // shift with bitval patterns
    step(1, 1); chk("[REQ_SHIFT_OPERATION] bit1 first");
    step(1, 0); chk("[REQ_SHIFT_OPERATION] bit0");
    // disabled retains with nonzero CRC
    for (i = 0; i < 4; i = i + 1) begin
      step(0, i[0]); chk("[REQ_ENABLE_GATING] disabled holds");
    end
    // long sequence covering all msb/bitval combinations
    for (i = 0; i < 300; i = i + 1) begin
      step(1, ($random & 1));
      chk("[REQ_XOR_FEEDBACK_UPDATE] random enabled");
      if (i % 7 == 0) begin
        step(0, $random);
        chk("[REQ_ENABLE_GATING] random disabled");
      end
    end
    // feedback: drive ones until msb set, check msb/bit combos
    for (i = 0; i < 40; i = i + 1) begin
      step(1, i[1] ^ i[0]);
      chk("[REQ_FEEDBACK_COMPUTATION] feedback sweep");
    end
    // async reset with enable and bitval high, mid-cycle
    @(negedge CLK);
    Enable = 1; BITVAL = 1;
    #1 RST = 1; #1 exp = 0;
    chk("[REQ_ASYNC_RESET] reset with enable/bitval async");
    @(posedge CLK); #1;
    chk("[REQ_ASYNC_RESET] reset held over clock");
    @(negedge CLK); RST = 0;
    // after reset, compute again
    for (i = 0; i < 20; i = i + 1) begin
      step(1, i[2] ^ i[0]);
      chk("[REQ_XOR_FEEDBACK_UPDATE] post-reset");
    end
    // reset with Enable low and nonzero crc
    @(negedge CLK); Enable = 0; BITVAL = 0;
    #1 RST = 1; #1 exp = 0;
    chk("[REQ_ASYNC_RESET] reset with enable low");
    @(negedge CLK); RST = 0;
    step(0, 1); chk("[REQ_ENABLE_GATING] disabled zero crc");

    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
