module tb_REQ_RESET;
  reg Rst=0, Clk=0, CE_16x=0, Len=1, NumStop=0, ParEn=0, RxD=1;
  reg [1:0] Par=0;
  wire [8:0] RD;
  wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
  integer i, j, cnt, we_seen;

  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE_16x),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE_RHR),.RxWait(RxWait),
    .RxIdle(RxIdle),.RxStart(RxStart),.RxShift(RxShift),.RxParity(RxParity),
    .RxStop(RxStop),.RxError(RxError));

  always #5 Clk = ~Clk;

  task tick(input ce);
    begin
      @(negedge Clk); CE_16x = ce;
      @(posedge Clk); #1;
      if (WE_RHR === 1'b1) we_seen = we_seen + 1;
    end
  endtask

  task check_reset;
    begin
      if (WE_RHR !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] WE_RHR not 0");
      if (RD !== 9'h000) $fatal(1, "FAIL: [REQ_RESET] RD not 0");
      if (^{RxWait,RxIdle,RxStart,RxShift,RxParity,RxStop,RxError} === 1'bx)
        $fatal(1, "FAIL: [REQ_RESET] state outputs X");
      if (RxStart || RxShift || RxParity || RxStop || RxError)
        $fatal(1, "FAIL: [REQ_RESET] not in wait/idle state");
      if (!(RxWait || RxIdle))
        $fatal(1, "FAIL: [REQ_RESET] neither wait nor idle");
    end
  endtask

  task sendbit(input b);
    begin
      RxD = b;
      for (j=0;j<16;j=j+1) begin tick(1); tick(0); end
    end
  endtask

  task do_reset(input integer n);
    begin
      @(negedge Clk); Rst = 1;
      for (i=0;i<n;i=i+1) tick(1);
      check_reset;
    end
  endtask

  initial begin
    we_seen = 0;
    do_reset(3);
    // release with idle line
    @(negedge Clk); Rst = 0;
    for (i=0;i<40;i=i+1) begin
      tick(i%2);
      if (WE_RHR !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] WE_RHR after release");
      if (RxStart || RxShift || RxParity || RxStop || RxError)
        $fatal(1, "FAIL: [REQ_RESET] left reset state spuriously");
    end
    // start a frame, reset mid-frame
    sendbit(0); sendbit(1); sendbit(0); sendbit(1);
    do_reset(2);
    RxD = 1;
    @(negedge Clk); Rst = 0;
    for (i=0;i<40;i=i+1) begin
      tick(i%2);
      if (WE_RHR !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] WE_RHR after mid-frame reset");
      if (RxStart || RxShift || RxParity || RxStop || RxError)
        $fatal(1, "FAIL: [REQ_RESET] not idle after mid-frame reset");
    end
    // normal frame works after reset
    we_seen = 0;
    sendbit(0);
    for (cnt=0;cnt<8;cnt=cnt+1) sendbit(cnt%2);
    sendbit(1);
    sendbit(1);
    for (i=0;i<40;i=i+1) tick(i%2);
    if (we_seen == 0) $fatal(1, "FAIL: [REQ_RESET] no WE_RHR after reset release frame");
    // reset again clears
    do_reset(2);
    $display("PASS: [REQ_RESET]");
    $finish;
  end
endmodule
