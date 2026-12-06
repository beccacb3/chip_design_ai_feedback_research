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
      nxt = {c[5:3], c[2] ^ inv, c[1:0], inv};
    end
  endfunction

  task chk(input [511:0] tag);
    begin
      if (CRC !== exp)
        $fatal(1, "FAIL: %0s CRC=%b expected=%b", tag, CRC, exp);
    end
  endtask

  // Drive at negedge, check after posedge
  task cyc(input b, input en, input [511:0] tag);
    begin
      @(negedge CLK);
      BITVAL = b; Enable = en; RST = 0;
      if (en) exp = nxt(exp, b);
      @(posedge CLK);
      #1;
      chk(tag);
    end
  endtask

  // Async reset mid-cycle; leaves RST=0, Enable=0 at a negedge
  task do_reset(input b, input en, input [511:0] tag);
    begin
      @(negedge CLK);
      BITVAL = b; Enable = en;
      #1 RST = 1;
      #1;
      exp = 0;
      chk(tag);            // asynchronous: no clock edge yet
      @(posedge CLK); #1;
      chk(tag);            // still held in reset
      @(negedge CLK);
      Enable = 0;          // no update after release
      RST = 0;
    end
  endtask

  initial begin
    BITVAL = 0; Enable = 0; RST = 0; exp = 0;
    do_reset(0, 0, "[REQ_ASYNC_RESET] reset_asserted");

    // Hold at 0 while disabled after reset
    cyc(1, 0, "[REQ_ENABLE_GATING] disabled_after_initial_reset");

    for (i = 0; i < 40; i = i + 1)
      cyc(i[0] ^ i[2] ^ (i % 3 == 0), 1, "[REQ_SHIFT_OPERATION] stream");

    do_reset(1, 1, "[REQ_ASYNC_RESET] reset_with_enable_bitval");
    cyc(1, 0, "[REQ_ENABLE_GATING] disabled_with_bitval_one_after_reset");
    do_reset(0, 1, "[REQ_ASYNC_RESET] reset_with_enable");
    cyc(0, 0, "[REQ_ENABLE_GATING] disabled_with_bitval_zero_after_reset");

    cyc(1, 1, "[REQ_FEEDBACK_COMPUTATION] msb0_bit1");
    cyc(0, 1, "[REQ_FEEDBACK_COMPUTATION] msb0_bit0");
    for (i = 0; i < 10; i = i + 1)
      cyc(0, 1, "[REQ_XOR_FEEDBACK_UPDATE] zero stream shifts to MSB");

    for (i = 0; i < 300; i = i + 1) begin
      cyc($random, 1, "[REQ_FEEDBACK_COMPUTATION] random");
      if (exp[6] && i % 2) cyc(1, 1, "[REQ_XOR_FEEDBACK_UPDATE] msb1 bit1");
      if (exp[6] && i % 5 == 0) cyc(0, 1, "[REQ_XOR_FEEDBACK_UPDATE] msb1 bit0");
    end

    // Gating with nonzero CRC
    if (exp == 0) cyc(1, 1, "[REQ_ENABLE_GATING] setup");
    for (i = 0; i < 6; i = i + 1) begin
      cyc(i[0], 0, "[REQ_ENABLE_GATING] disabled");
      cyc(~i[0], 0, "[REQ_ENABLE_GATING] disabled alt");
    end
    cyc(1, 1, "[REQ_SHIFT_OPERATION] resume");
    cyc(0, 1, "[REQ_SHIFT_OPERATION] resume0");

    // Reset mid-stream with nonzero state
    if (exp == 0) cyc(1, 1, "[REQ_SHIFT_OPERATION] setup nonzero");
    do_reset(1, 1, "[REQ_ASYNC_RESET] reset_nonzero");
    cyc(1, 0, "[REQ_ENABLE_GATING] disabled after reset");
    cyc(1, 1, "[REQ_SHIFT_OPERATION] after reset");
    cyc(1, 1, "[REQ_FEEDBACK_COMPUTATION] msb0_bit1_again");

    // Reset with Enable=1, BITVAL=0, nonzero state
    do_reset(0, 1, "[REQ_ASYNC_RESET] reset_nonzero_bit0");
    cyc(0, 0, "[REQ_ENABLE_GATING] disabled zero hold");

    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
