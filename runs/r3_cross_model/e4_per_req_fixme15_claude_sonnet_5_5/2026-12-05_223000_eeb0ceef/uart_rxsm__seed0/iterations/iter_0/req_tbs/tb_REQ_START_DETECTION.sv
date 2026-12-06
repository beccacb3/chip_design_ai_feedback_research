module tb_REQ_START_DETECTION;
  reg Rst, Clk, CE_16x, Len, NumStop, ParEn;
  reg [1:0] Par;
  reg RxD;
  wire [8:0] RD;
  wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;

  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE_16x),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE_RHR),.RxWait(RxWait),
    .RxIdle(RxIdle),.RxStart(RxStart),.RxShift(RxShift),.RxParity(RxParity),
    .RxStop(RxStop),.RxError(RxError));

  initial Clk = 0;
  always #5 Clk = ~Clk;

  integer i;
  reg sawStart, sawShift, sawWait, sawWE;

  task do_reset;
    begin
      Rst = 1; RxD = 1; CE_16x = 1;
      repeat (3) @(negedge Clk);
      Rst = 0;
      @(negedge Clk);
    end
  endtask

  // run n clocks with RxD=v, recording observed states
  task run(input v, input integer n);
    integer k;
    begin
      for (k = 0; k < n; k = k + 1) begin
        RxD = v;
        @(negedge Clk);
        if (RxStart) sawStart = 1;
        if (RxShift) sawShift = 1;
        if (RxWait || RxIdle) sawWait = 1;
        if (WE_RHR) sawWE = 1;
      end
    end
  endtask

  task clr;
    begin sawStart = 0; sawShift = 0; sawWait = 0; sawWE = 0; end
  endtask

  initial begin
    Len = 1; NumStop = 0; ParEn = 0; Par = 0;
    Rst = 1; RxD = 1; CE_16x = 1;
    do_reset;

    // waiting_high
    clr;
    run(1, 60);
    if (sawStart || sawShift || sawWE)
      $fatal(1, "FAIL: [REQ_START_DETECTION] activity while RxD high");
    if (!sawWait)
      $fatal(1, "FAIL: [REQ_START_DETECTION] not waiting while RxD high");

    // idle_low + start_low: a full start bit
    clr;
    run(0, 24);
    if (!sawStart)
      $fatal(1, "FAIL: [REQ_START_DETECTION] start not detected on low RxD");
    run(0, 40);
    if (!sawShift)
      $fatal(1, "FAIL: [REQ_START_DETECTION] no shifting after valid start bit");

    // start_high: glitch must be rejected
    do_reset;
    clr;
    run(0, 3);
    run(1, 80);
    if (sawShift || sawWE)
      $fatal(1, "FAIL: [REQ_START_DETECTION] glitch accepted as start");
    if (!sawWait)
      $fatal(1, "FAIL: [REQ_START_DETECTION] did not return to waiting after glitch");
    if (RxShift || RxStart)
      $fatal(1, "FAIL: [REQ_START_DETECTION] not back to idle after glitch");

    $display("PASS: [REQ_START_DETECTION]");
    $finish;
  end
endmodule
