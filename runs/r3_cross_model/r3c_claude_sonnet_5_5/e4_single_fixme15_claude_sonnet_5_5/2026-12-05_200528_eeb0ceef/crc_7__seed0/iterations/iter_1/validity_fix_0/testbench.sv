module tb;
  reg BITVAL, Enable, CLK, RST;
  wire [6:0] CRC;
  reg [6:0] exp;
  reg [3:0] cov;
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

  task chk(input string tag);
    begin
      if (CRC !== exp)
        $fatal(1, "FAIL: %s CRC=%h expected=%h", tag, CRC, exp);
    end
  endtask

  // drive at negedge, check after following posedge
  task step(input en, input b, input string tag);
    begin
      @(negedge CLK);
      Enable = en; BITVAL = b;
      if (en) begin
        cov[{exp[6], b}] = 1'b1;
        exp = nxt(exp, b);
      end
      @(posedge CLK);
      #1;
      chk(tag);
    end
  endtask

  // async reset applied mid-cycle, held over a clock edge, released with Enable=0
  task do_reset(input en, input b, input string tag);
    begin
      @(negedge CLK);
      Enable = en; BITVAL = b;
      #1 RST = 1;
      #1 exp = 0;
      chk({tag, " async clear"});
      @(posedge CLK);
      #1;
      chk({tag, " held over clock"});
      @(negedge CLK);
      Enable = 0; BITVAL = 0;
      #1 RST = 0;
      #1 chk({tag, " after release"});
    end
  endtask

  initial begin
    BITVAL = 0; Enable = 0; RST = 0; cov = 0; exp = 0;
    #2 RST = 1;
    #1 exp = 0;
    chk("[REQ_ASYNC_RESET] reset asserted");
    do_reset(1, 1, "[REQ_ASYNC_RESET] reset with enable and bitval");

    step(1, 1, "[REQ_SHIFT_OPERATION] bit1 first");
    step(1, 0, "[REQ_SHIFT_OPERATION] bit0");
    for (i = 0; i < 4; i = i + 1)
      step(0, i[0], "[REQ_ENABLE_GATING] disabled holds nonzero crc");

    for (i = 0; i < 300; i = i + 1) begin
      step(1, $random & 1, "[REQ_XOR_FEEDBACK_UPDATE] random enabled");
      if (i % 7 == 0)
        step(0, $random, "[REQ_ENABLE_GATING] random disabled");
    end

    for (i = 0; i < 40; i = i + 1)
      step(1, i[1] ^ i[0], "[REQ_FEEDBACK_COMPUTATION] feedback sweep");

    do_reset(1, 1, "[REQ_ASYNC_RESET] reset mid-run enable high");
    for (i = 0; i < 20; i = i + 1)
      step(1, i[2] ^ i[0], "[REQ_XOR_FEEDBACK_UPDATE] post-reset");

    do_reset(0, 0, "[REQ_ASYNC_RESET] reset with enable low");
    step(0, 1, "[REQ_ENABLE_GATING] disabled zero crc");
    step(0, 0, "[REQ_ENABLE_GATING] disabled zero crc bit0");

    // reset with bitval=1, enable=0 from nonzero state
    step(1, 1, "[REQ_SHIFT_OPERATION] load");
    do_reset(0, 1, "[REQ_ASYNC_RESET] reset bitval high enable low");

    if (cov !== 4'hF)
      $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] msb/bitval coverage incomplete cov=%b", cov);

    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
