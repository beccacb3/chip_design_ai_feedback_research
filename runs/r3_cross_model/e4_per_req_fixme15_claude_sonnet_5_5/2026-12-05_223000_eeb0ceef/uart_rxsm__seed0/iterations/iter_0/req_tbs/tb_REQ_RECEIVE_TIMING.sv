module tb_REQ_RECEIVE_TIMING;
  reg Rst=1, Clk=0, CE_16x=0, Len=1, NumStop=0, ParEn=0, RxD=1;
  reg [1:0] Par=0;
  wire [8:0] RD;
  wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;

  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE_16x),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE_RHR),.RxWait(RxWait),
    .RxIdle(RxIdle),.RxStart(RxStart),.RxShift(RxShift),.RxParity(RxParity),
    .RxStop(RxStop),.RxError(RxError));

  always #5 Clk = ~Clk;

  integer seen_start, seen_shift, seen_stop, seen_we;
  reg [8:0] lastrd;
  reg [5:0] st0, st1;

  task fail(input [255:0] m);
    $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] %0s", m);
  endtask

  // one clock, with CE_16x pulsed if en
  task tick(input en);
    begin
      @(negedge Clk);
      CE_16x = en;
      @(posedge Clk);
      #1;
      if (RxStart) seen_start = seen_start + 1;
      if (RxShift) seen_shift = seen_shift + 1;
      if (RxStop)  seen_stop = seen_stop + 1;
      if (WE_RHR) begin seen_we = seen_we + 1; lastrd = RD; end
      @(negedge Clk);
      CE_16x = 0;
    end
  endtask

  // hold bit for 16 CE ticks, with a few idle clocks between ticks
  task bitt(input b);
    integer i;
    begin
      RxD = b;
      for (i = 0; i < 16; i = i + 1) begin
        tick(1);
        tick(0);
      end
    end
  endtask

  function [7:0] rev(input [7:0] d);
    integer k;
    begin
      for (k = 0; k < 8; k = k + 1) rev[k] = d[7-k];
    end
  endfunction

  task frame(input [7:0] d);
    integer i;
    begin
      seen_start = 0; seen_shift = 0; seen_stop = 0; seen_we = 0;
      bitt(0);
      for (i = 0; i < 8; i = i + 1) bitt(d[i]);
      bitt(1);
      for (i = 0; i < 40; i = i + 1) tick(i % 2);
      if (seen_start == 0) fail("start phase not seen");
      if (seen_shift == 0) fail("shift phase not seen");
      if (seen_stop == 0) fail("stop phase not seen");
      if (seen_we == 0) fail("WE_RHR not pulsed");
      if (lastrd[7:0] !== d && lastrd[7:0] !== rev(d)) fail("data mismatch");
      if (lastrd[8] !== 1'b0) fail("unexpected error bit");
      if (RxError) fail("unexpected RxError");
    end
  endtask

  integer j;
  initial begin
    repeat (3) tick(0);
    Rst = 1; repeat (3) tick(1);
    @(negedge Clk); Rst = 0;
    RxD = 1;
    repeat (40) tick(1);
    if (!(RxWait || RxIdle)) fail("not waiting after reset");

    // sampling disabled: falling RxD with no CE_16x must not move FSM
    st0 = {RxWait,RxIdle,RxStart,RxShift,RxParity,RxStop};
    @(negedge Clk); RxD = 0;
    for (j = 0; j < 100; j = j + 1) begin
      tick(0);
      st1 = {RxWait,RxIdle,RxStart,RxShift,RxParity,RxStop};
      if (st1 !== st0) fail("state changed without CE_16x");
      if (WE_RHR) fail("WE_RHR without CE_16x");
    end
    RxD = 1;
    repeat (40) tick(1);

    // sampling enabled, full frames
    frame(8'hA5);
    frame(8'h3C);
    frame(8'hFF);
    frame(8'h01);

    // frame with parity enabled, even parity (A5 has 4 ones -> parity 0)
    ParEn = 1; Par = 2'b01;
    seen_start = 0; seen_shift = 0; seen_stop = 0; seen_we = 0;
    bitt(0);
    for (j = 0; j < 8; j = j + 1) bitt(8'hA5 >> j & 1);
    bitt(0);
    bitt(1);
    for (j = 0; j < 40; j = j + 1) tick(j % 2);
    if (seen_shift == 0 || seen_stop == 0) fail("parity frame phases missing");
    if (seen_we == 0) fail("WE_RHR missing for parity frame");

    $display("PASS: [REQ_RECEIVE_TIMING]");
    $finish;
  end

  initial begin
    #50000000;
    $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] timeout");
  end
endmodule
