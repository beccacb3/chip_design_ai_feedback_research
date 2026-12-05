module tb_REQ_ERROR_RECOVERY;
  reg Rst=1, Clk=0, CE=1, Len=1, NumStop=0, ParEn=0;
  reg [1:0] Par=0;
  reg RxD=1;
  wire [8:0] RD;
  wire WE, W, I, S, SH, P, ST, E;
  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE),.RxWait(W),
    .RxIdle(I),.RxStart(S),.RxShift(SH),.RxParity(P),.RxStop(ST),.RxError(E));
  always #5 Clk=~Clk;

  reg seenErr=0, seenWE=0, seenWait=0;
  reg [8:0] lastRD=9'h0;
  integer weCount=0;
  // Monitor at negedge (away from DUT posedge updates)
  always @(negedge Clk) begin
    if (E === 1'b1) seenErr = 1;
    if (W === 1'b1) seenWait = 1;
    if (WE === 1'b1) begin seenWE = 1; lastRD = RD; weCount = weCount + 1; end
  end

  task bitp(input b);
    integer k;
    begin
      RxD = b;
      for (k=0;k<16;k=k+1) @(negedge Clk);
    end
  endtask

  task idle(input integer n);
    integer k;
    begin
      RxD = 1;
      for (k=0;k<n;k=k+1) @(negedge Clk);
    end
  endtask

  task frame(input [7:0] d, input pen, input pbit, input stopv);
    integer i;
    begin
      bitp(0);
      for (i=0;i<8;i=i+1) bitp(d[i]);
      if (pen) bitp(pbit);
      bitp(stopv);
      if (stopv==1 && NumStop) bitp(1);
      RxD = 1;
    end
  endtask

  task clear; begin seenErr=0; seenWE=0; seenWait=0; lastRD=9'h0; end endtask

  task good_check(input [7:0] d, input pen, input pbit);
    begin
      idle(64);
      clear;
      frame(d,pen,pbit,1);
      idle(80);
      if (!seenWE) $fatal(1,"FAIL: [REQ_ERROR_RECOVERY] no WE_RHR for good frame after error t=%0t", $time);
      if (lastRD[7:0]!==d) $fatal(1,"FAIL: [REQ_ERROR_RECOVERY] data mismatch after recovery got %h exp %h t=%0t", lastRD, d, $time);
      if (seenErr) $fatal(1,"FAIL: [REQ_ERROR_RECOVERY] RxError on good frame RD=%h t=%0t", lastRD, $time);
      if (!(W===1'b1 || I===1'b1)) $fatal(1,"FAIL: [REQ_ERROR_RECOVERY] not waiting after good frame");
    end
  endtask

  task bad_check(input [7:0] d, input pen, input pbit, input stopv);
    integer t;
    reg done;
    begin
      idle(64);
      clear;
      frame(d,pen,pbit,stopv);
      done = 0;
      for (t=0;t<800 && !done;t=t+1) begin
        @(negedge Clk);
        if (seenErr && (E===1'b0) && (W===1'b1 || I===1'b1)) done = 1;
      end
      if (!seenErr) $fatal(1,"FAIL: [REQ_ERROR_RECOVERY] RxError not asserted");
      if (E!==1'b0) $fatal(1,"FAIL: [REQ_ERROR_RECOVERY] RxError stuck");
      if (!done) $fatal(1,"FAIL: [REQ_ERROR_RECOVERY] not back in waiting state");
      repeat(40) @(negedge Clk);
      if (E!==1'b0) $fatal(1,"FAIL: [REQ_ERROR_RECOVERY] RxError reasserted while idle");
      if (!(W===1'b1 || I===1'b1)) $fatal(1,"FAIL: [REQ_ERROR_RECOVERY] left waiting state while idle");
    end
  endtask

  initial begin
    RxD = 1;
    repeat(4) @(negedge Clk);
    Rst = 0;
    repeat(40) @(negedge Clk);
    // framing error, no parity
    bad_check(8'hA5,0,0,0);
    good_check(8'h3C,0,0);
    // odd parity error
    ParEn=1; Par=2'b00;
    bad_check(8'h01,1,1,1);
    good_check(8'h01,1,0);
    // even parity error
    Par=2'b01;
    bad_check(8'h03,1,1,1);
    good_check(8'h03,1,0);
    // framing error with parity enabled
    bad_check(8'h03,1,0,0);
    good_check(8'h81,1,0);
    $display("PASS: [REQ_ERROR_RECOVERY]");
    $finish;
  end
endmodule
