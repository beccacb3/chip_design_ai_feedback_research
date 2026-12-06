`timescale 1ns/1ps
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
    reg [6:0] n;
    begin
      inv = b ^ c[6];
      n[0] = inv;
      n[1] = c[0];
      n[2] = c[1];
      n[3] = c[2] ^ inv;
      n[4] = c[3];
      n[5] = c[4];
      n[6] = c[5];
      nxt = n;
    end
  endfunction

  task chk(input [255:0] tag);
    begin
      if (CRC !== exp)
        $fatal(1, "FAIL: %0s CRC=%h expected=%h", tag, CRC, exp);
    end
  endtask

  // one clock cycle with given inputs
  task step(input b, input en);
    begin
      @(negedge CLK);
      BITVAL = b; Enable = en; RST = 0;
      @(posedge CLK);
      #1;
      if (en) exp = nxt(exp, b);
    end
  endtask

  task do_reset(input b, input en);
    begin
      @(negedge CLK);
      BITVAL = b; Enable = en;
      RST = 1;
      #1;
      exp = 0;
      chk("[REQ_ASYNC_RESET] async clear");
      @(posedge CLK);
      #1;
      chk("[REQ_ASYNC_RESET] held in reset");
      @(negedge CLK);
      RST = 0;
    end
  endtask

  initial begin
    BITVAL = 0; Enable = 0; RST = 1; exp = 0;
    #2;
    chk("[REQ_ASYNC_RESET] initial");
    @(negedge CLK); RST = 0;

    // shifting with bit zero from zero state stays zero
    step(0, 1); chk("[REQ_SHIFT_OPERATION] zero stays zero");
    // feedback: msb 0, bit 1
    step(1, 1); chk("[REQ_FEEDBACK_COMPUTATION] msb0 bit1");
    if (CRC !== 7'b0000001) $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] CRC[0]=inv");
    for (i = 0; i < 3; i = i + 1) begin
      step(0, 1); chk("[REQ_SHIFT_OPERATION] shift bit0");
    end
    if (CRC !== 7'b0001000) $fatal(1, "FAIL: [REQ_SHIFT_OPERATION] shift position");

    // enable gating with nonzero CRC
    for (i = 0; i < 4; i = i + 1) begin
      step(i[0], 0);
      chk("[REQ_ENABLE_GATING] hold");
    end
    step(1, 0); chk("[REQ_ENABLE_GATING] hold bit1");
    step(0, 0); chk("[REQ_ENABLE_GATING] hold bit0");

    // drive until msb set, then check all 4 feedback combos
    for (i = 0; i < 8; i = i + 1) begin
      step(1, 1); chk("[REQ_SHIFT_OPERATION] ones");
    end
    // random sequence incl. MSB set cases
    for (i = 0; i < 300; i = i + 1) begin
      step($random, 1);
      chk("[REQ_XOR_FEEDBACK_UPDATE] random");
      if (i % 7 == 0) begin
        step($random, 0);
        chk("[REQ_ENABLE_GATING] random hold");
      end
    end

    // explicit feedback combos
    begin : combos
      integer m, bv;
      for (m = 0; m < 2; m = m + 1)
        for (bv = 0; bv < 2; bv = bv + 1) begin
          do_reset(0, 0);
          // build state with desired MSB
          if (m == 1) begin
            step(1, 1);
            for (i = 0; i < 6; i = i + 1) step(0, 1);
            // after 6 shifts CRC[0] bit at position 6 (with xor at 3 considered)
            chk("[REQ_FEEDBACK_COMPUTATION] build");
          end
          step(bv[0], 1);
          chk("[REQ_FEEDBACK_COMPUTATION] combo");
        end
    end

    // async reset variants with nonzero CRC
    step(1, 1); step(1, 1);
    do_reset(0, 0);
    step(1, 1); step(0, 1);
    do_reset(0, 1);
    step(1, 1); step(1, 1);
    do_reset(1, 1);
    step(1, 1);
    do_reset(1, 0);

    // mid-cycle async reset
    step(1, 1); step(1, 1);
    @(negedge CLK);
    Enable = 1; BITVAL = 1;
    #1 RST = 1;
    #1;
    exp = 0;
    chk("[REQ_ASYNC_RESET] mid-cycle");
    @(negedge CLK); RST = 0;
    step(1, 1); chk("[REQ_XOR_FEEDBACK_UPDATE] after reset");

    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
