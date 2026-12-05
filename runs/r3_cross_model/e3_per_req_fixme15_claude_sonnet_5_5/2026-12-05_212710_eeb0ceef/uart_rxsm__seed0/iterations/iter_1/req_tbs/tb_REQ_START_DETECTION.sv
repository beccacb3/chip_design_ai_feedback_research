module tb_REQ_START_DETECTION;
  reg Rst=1, Clk=0, CE_16x=0, Len=1, NumStop=0, ParEn=0, RxD=1;
  reg [1:0] Par=0;
  wire [8:0] RD; wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE_16x),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE_RHR),.RxWait(RxWait),
    .RxIdle(RxIdle),.RxStart(RxStart),.RxShift(RxShift),.RxParity(RxParity),
    .RxStop(RxStop),.RxError(RxError));
  always #5 Clk=~Clk;

  integer i;
  reg seen;

  // one CE tick: pulse CE for one clock, then sample
  task tick;
    begin
      @(negedge Clk); CE_16x=1;
      @(negedge Clk); CE_16x=0;
    end
  endtask

  task chk_quiet;
    begin
      if (RxStart || RxShift || RxParity || RxStop)
        $fatal(1,"FAIL: [REQ_START_DETECTION] unexpected active state while RxD high");
      if (WE_RHR) $fatal(1,"FAIL: [REQ_START_DETECTION] unexpected WE_RHR");
      if (RxError) $fatal(1,"FAIL: [REQ_START_DETECTION] unexpected RxError");
    end
  endtask

  task hold_high(input integer n);
    integer k;
    begin
      for (k=0;k<n;k=k+1) begin tick; chk_quiet; end
    end
  endtask

  initial begin
    repeat(3) @(negedge Clk);
    Rst=0;
    repeat(2) @(negedge Clk);
    // waiting_high
    hold_high(40);
    // false start glitch
    RxD=0; tick; tick; tick;
    RxD=1;
    for (i=0;i<60;i=i+1) begin
      tick;
      if (RxShift) $fatal(1,"FAIL: [REQ_START_DETECTION] false start reached shift");
      if (WE_RHR) $fatal(1,"FAIL: [REQ_START_DETECTION] WE_RHR after false start");
    end
    chk_quiet;
    // idle_low / start_low: valid start
    RxD=0; seen=0;
    for (i=0;i<40 && !seen;i=i+1) begin
      tick;
      if (RxStart) begin
        seen=1;
        if (RxShift||RxParity||RxStop)
          $fatal(1,"FAIL: [REQ_START_DETECTION] multiple states active at start");
      end
    end
    if (!seen) $fatal(1,"FAIL: [REQ_START_DETECTION] RxStart never asserted");
    // keep start low, expect shift reached
    seen=0;
    for (i=0;i<40 && !seen;i=i+1) begin
      tick;
      if (RxShift) seen=1;
    end
    if (!seen) $fatal(1,"FAIL: [REQ_START_DETECTION] valid start did not lead to shift");
    $display("PASS: [REQ_START_DETECTION]");
    $finish;
  end
endmodule
