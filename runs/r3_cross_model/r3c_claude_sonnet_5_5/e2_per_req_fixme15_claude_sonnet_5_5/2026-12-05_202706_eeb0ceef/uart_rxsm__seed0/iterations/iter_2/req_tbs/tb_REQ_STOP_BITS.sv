module tb_REQ_STOP_BITS;
  reg Rst=1, Clk=0, CE_16x=0, Len=1, NumStop=0, ParEn=0, RxD=1;
  reg [1:0] Par=0;
  wire [8:0] RD;
  wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;

  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE_16x),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE_RHR),.RxWait(RxWait),
    .RxIdle(RxIdle),.RxStart(RxStart),.RxShift(RxShift),.RxParity(RxParity),
    .RxStop(RxStop),.RxError(RxError));

  always #5 Clk = ~Clk;

  // CE_16x: one-cycle pulse every 4 clocks
  integer ccnt = 0;
  always @(posedge Clk) begin
    if (ccnt == 3) begin ccnt <= 0; CE_16x <= 1; end
    else begin ccnt <= ccnt + 1; CE_16x <= 0; end
  end

  integer stopcnt, stoprise, errseen, wese, startseen, shiftseen, parseen;
  reg mon_en = 0, prev_stop = 0;
  always @(negedge Clk) begin
    if (mon_en) begin
      if (RxStop === 1'b1) stopcnt = stopcnt + 1;
      if (RxStop === 1'b1 && !prev_stop) stoprise = stoprise + 1;
      if (RxError === 1'b1) errseen = errseen + 1;
      if (WE_RHR === 1'b1) wese = wese + 1;
      if (RxStart === 1'b1) startseen = startseen + 1;
      if (RxShift === 1'b1) shiftseen = shiftseen + 1;
      if (RxParity === 1'b1) parseen = parseen + 1;
    end
    prev_stop = (RxStop === 1'b1);
  end

  // One bit = 16 CE ticks; RxD changes just after a CE pulse (away from sampling)
  task bitt(input b);
    integer t;
    begin
      @(posedge CE_16x);
      @(negedge Clk);
      RxD = b;
      for (t = 0; t < 15; t = t + 1) @(posedge CE_16x);
    end
  endtask

  task frame(input ns, input s1, input s2);
    integer k;
    begin
      NumStop = ns;
      repeat (4) bitt(1);
      stopcnt=0; stoprise=0; errseen=0; wese=0; startseen=0; shiftseen=0; parseen=0;
      mon_en = 1;
      bitt(0);
      for (k = 0; k < 8; k = k + 1) bitt(k[0]);
      bitt(s1);
      if (ns) bitt(s2);
      repeat (14) bitt(1);
      mon_en = 0;
    end
  endtask

  integer cnt1, rise1;
  initial begin
    repeat (4) @(negedge Clk);
    Rst = 0;
    repeat (200) @(negedge Clk);

    // one stop, valid
    frame(0,1,1);
    if (startseen==0) $fatal(1,"FAIL: [REQ_STOP_BITS] no RxStart seen");
    if (shiftseen==0) $fatal(1,"FAIL: [REQ_STOP_BITS] no RxShift seen");
    if (stopcnt==0) $fatal(1,"FAIL: [REQ_STOP_BITS] no RxStop in one-stop mode");
    if (errseen!=0) $fatal(1,"FAIL: [REQ_STOP_BITS] error on valid one-stop frame");
    if (wese==0) $fatal(1,"FAIL: [REQ_STOP_BITS] no WE_RHR on valid one-stop frame");
    cnt1 = stopcnt; rise1 = stoprise;

    // two stop, valid
    frame(1,1,1);
    if (stopcnt==0) $fatal(1,"FAIL: [REQ_STOP_BITS] no RxStop in two-stop mode");
    if (errseen!=0) $fatal(1,"FAIL: [REQ_STOP_BITS] error on valid two-stop frame");
    if (wese==0) $fatal(1,"FAIL: [REQ_STOP_BITS] no WE_RHR on valid two-stop frame");
    if (stopcnt <= cnt1) $fatal(1,"FAIL: [REQ_STOP_BITS] second stop state not visited");

    // one stop, invalid
    frame(0,0,1);
    if (errseen==0) $fatal(1,"FAIL: [REQ_STOP_BITS] invalid stop not flagged (one-stop)");

    // two stop, invalid first
    frame(1,0,1);
    if (errseen==0) $fatal(1,"FAIL: [REQ_STOP_BITS] invalid first stop not flagged (two-stop)");

    // two stop, invalid second
    frame(1,1,0);
    if (errseen==0) $fatal(1,"FAIL: [REQ_STOP_BITS] invalid second stop not flagged");

    // recovery: valid frame after errors
    frame(0,1,1);
    if (errseen!=0 || wese==0) $fatal(1,"FAIL: [REQ_STOP_BITS] no recovery after stop error");
    if (stopcnt==0) $fatal(1,"FAIL: [REQ_STOP_BITS] no RxStop after recovery");

    $display("PASS: [REQ_STOP_BITS]");
    $finish;
  end

  initial begin
    #400000000;
    $fatal(1,"FAIL: [REQ_STOP_BITS] timeout");
  end
endmodule
