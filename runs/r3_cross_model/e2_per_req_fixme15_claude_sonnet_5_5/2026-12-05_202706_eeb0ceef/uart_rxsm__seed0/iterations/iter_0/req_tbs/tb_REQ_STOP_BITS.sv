module tb_REQ_STOP_BITS;
  reg Rst=1, Clk=0, CE_16x=1, Len=1, NumStop=0, ParEn=0, RxD=1;
  reg [1:0] Par=0;
  wire [8:0] RD; wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE_16x),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE_RHR),.RxWait(RxWait),
    .RxIdle(RxIdle),.RxStart(RxStart),.RxShift(RxShift),.RxParity(RxParity),
    .RxStop(RxStop),.RxError(RxError));
  always #5 Clk=~Clk;

  integer stopcnt, errseen, wese;
  reg mon_en=0;
  always @(negedge Clk) if (mon_en) begin
    if (RxStop===1'b1) stopcnt=stopcnt+1;
    if (RxError===1'b1) errseen=errseen+1;
    if (WE_RHR===1'b1) wese=wese+1;
  end

  task bit16(input b);
    integer i;
    begin
      @(negedge Clk); RxD=b;
      for (i=0;i<16*1;i=i+1) @(negedge Clk);
    end
  endtask

  task frame(input ns, input s1, input s2);
    integer k;
    begin
      NumStop=ns;
      stopcnt=0; errseen=0; wese=0; mon_en=1;
      bit16(0);
      for (k=0;k<8;k=k+1) bit16(k[0]);
      bit16(s1);
      if (ns) bit16(s2);
      bit16(1); bit16(1); bit16(1);
      mon_en=0;
    end
  endtask

  integer cnt1;
  initial begin
    repeat(4) @(negedge Clk);
    Rst=0;
    repeat(40) @(negedge Clk);

    // one stop, valid
    frame(0,1,1);
    if (stopcnt==0) $fatal(1,"FAIL: [REQ_STOP_BITS] no RxStop in one-stop mode");
    if (errseen!=0) $fatal(1,"FAIL: [REQ_STOP_BITS] error on valid one-stop frame");
    if (wese==0) $fatal(1,"FAIL: [REQ_STOP_BITS] no WE_RHR on valid one-stop frame");
    cnt1=stopcnt;

    // two stop, valid
    frame(1,1,1);
    if (stopcnt==0) $fatal(1,"FAIL: [REQ_STOP_BITS] no RxStop in two-stop mode");
    if (errseen!=0) $fatal(1,"FAIL: [REQ_STOP_BITS] error on valid two-stop frame");
    if (wese==0) $fatal(1,"FAIL: [REQ_STOP_BITS] no WE_RHR on valid two-stop frame");
    if (stopcnt<=cnt1) $fatal(1,"FAIL: [REQ_STOP_BITS] second stop state not visited");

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

    $display("PASS: [REQ_STOP_BITS]");
    $finish;
  end

  initial begin
    #20000000;
    $fatal(1,"FAIL: [REQ_STOP_BITS] timeout");
  end
endmodule
