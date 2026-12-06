module tb_REQ_ENABLE_GATING;
  reg BITVAL = 0, Enable = 0, CLK = 0, RST = 0;
  wire [6:0] CRC;
  reg [6:0] snap, refcrc;
  integer k;
  reg [15:0] seq;

  CRC_7 dut(.BITVAL(BITVAL), .Enable(Enable), .CLK(CLK), .RST(RST), .CRC(CRC));

  always #5 CLK = ~CLK;

  // One clock cycle: drive just after a negedge, return at next negedge
  task cycle(input b, input en);
    begin
      BITVAL = b; Enable = en;
      @(negedge CLK);
    end
  endtask

  task do_reset;
    begin
      RST = 1; Enable = 0; BITVAL = 0;
      @(negedge CLK);
      RST = 0;
      @(negedge CLK);
    end
  endtask

  task hold_check(input b, input integer n);
    integer j;
    begin
      snap = CRC;
      if (^snap === 1'bx)
        $fatal(1, "FAIL: [REQ_ENABLE_GATING] CRC unknown before hold");
      for (j = 0; j < n; j = j + 1) begin
        cycle(b, 0);
        if (CRC !== snap)
          $fatal(1, "FAIL: [REQ_ENABLE_GATING] CRC changed while disabled, bit=%b", b);
      end
    end
  endtask

  task load_seq(input [15:0] s, input gaps);
    integer j;
    begin
      for (j = 0; j < 16; j = j + 1) begin
        cycle(s[j], 1);
        if (gaps) begin
          hold_check(~s[j], 2);
          hold_check(s[j], 1);
        end
      end
    end
  endtask

  initial begin
    @(negedge CLK);
    // disabled with CRC = 0, BITVAL 0 and 1
    do_reset;
    if (CRC !== 7'd0) $fatal(1, "FAIL: [REQ_ENABLE_GATING] reset state not zero");
    hold_check(0, 3);
    hold_check(1, 3);
    if (CRC !== 7'd0) $fatal(1, "FAIL: [REQ_ENABLE_GATING] zero CRC not held");

    // single 1 bit gives nonzero CRC; hold with both bit values
    do_reset;
    cycle(1, 1);
    if (CRC === 7'd0 || ^CRC === 1'bx)
      $fatal(1, "FAIL: [REQ_ENABLE_GATING] CRC not nonzero after enabled 1 bit");
    hold_check(0, 4);
    hold_check(1, 4);

    // nonzero CRC from longer sequences, disabled with both bit values
    for (k = 0; k < 8; k = k + 1) begin
      do_reset;
      seq = 16'hA5C3 ^ (k * 16'h1111);
      load_seq(seq, 0);
      hold_check(0, 4);
      hold_check(1, 4);
    end

    // reference run vs run with disabled gaps must match
    seq = 16'h3D96;
    do_reset;
    load_seq(seq, 0);
    refcrc = CRC;
    do_reset;
    load_seq(seq, 1);
    if (CRC !== refcrc)
      $fatal(1, "FAIL: [REQ_ENABLE_GATING] disabled gaps altered final CRC");

    // continuation after hold matches uninterrupted run
    do_reset;
    load_seq(seq, 0);
    cycle(1, 1); cycle(0, 1); cycle(1, 1); cycle(1, 1);
    refcrc = CRC;
    do_reset;
    load_seq(seq, 0);
    hold_check(1, 3);
    hold_check(0, 3);
    cycle(1, 1); cycle(0, 1); cycle(1, 1); cycle(1, 1);
    if (CRC !== refcrc)
      $fatal(1, "FAIL: [REQ_ENABLE_GATING] continuation after hold differs from uninterrupted run");

    $display("PASS: [REQ_ENABLE_GATING]");
    $finish;
  end
endmodule
