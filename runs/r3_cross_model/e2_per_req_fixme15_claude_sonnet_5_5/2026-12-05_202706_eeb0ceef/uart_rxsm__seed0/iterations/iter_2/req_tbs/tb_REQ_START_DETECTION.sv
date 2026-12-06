module tb_REQ_START_DETECTION;
  reg Rst=1, Clk=0, CE_16x=1, Len=1, NumStop=0, ParEn=0, RxD=1;
  reg [1:0] Par=0;
  wire [8:0] RD; wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;

  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE_16x),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE_RHR),.RxWait(RxWait),
    .RxIdle(RxIdle),.RxStart(RxStart),.RxShift(RxShift),.RxParity(RxParity),
    .RxStop(RxStop),.RxError(RxError));

  always #5 Clk = ~Clk;

  task do_reset;
    begin
      @(negedge Clk); RxD = 1; Rst = 1;
      repeat (3) @(negedge Clk);
      Rst = 0;
      repeat (2) @(negedge Clk);
    end
  endtask

  task fail(input [255:0] msg);
    begin
      $fatal(1, "FAIL: [REQ_START_DETECTION] %0s", msg);
    end
  endtask

  integer i;
  reg seen;

  initial begin
    // waiting_high
    do_reset;
    if (!(RxWait || RxIdle)) fail("not waiting after reset");
    for (i = 0; i < 100; i = i + 1) begin
      @(negedge Clk);
      if (RxStart || RxShift || RxParity || RxStop) fail("left wait with RxD high");
      if (!(RxWait || RxIdle)) fail("wait lost with RxD high");
    end

    // idle_low: low detected as start
    do_reset;
    seen = 0;
    RxD = 0;
    for (i = 0; i < 40 && !seen; i = i + 1) begin
      @(negedge Clk);
      if (RxStart) seen = 1;
    end
    if (!seen) fail("start not detected on RxD low");

    // start_low: continues to shift
    seen = 0;
    for (i = 0; i < 60 && !seen; i = i + 1) begin
      @(negedge Clk);
      if (RxShift) seen = 1;
    end
    if (!seen) fail("no shift after valid start bit");

    // start_high: glitch rejected
    do_reset;
    seen = 0;
    RxD = 0;
    for (i = 0; i < 40 && !seen; i = i + 1) begin
      @(negedge Clk);
      if (RxStart) seen = 1;
    end
    if (!seen) fail("start not detected for glitch test");
    RxD = 1;
    for (i = 0; i < 40; i = i + 1) begin
      @(negedge Clk);
      if (RxShift) fail("shift entered after false start");
    end
    if (!(RxWait || RxIdle)) fail("no return to wait after false start");

    $display("PASS: [REQ_START_DETECTION]");
    $finish;
  end
endmodule
