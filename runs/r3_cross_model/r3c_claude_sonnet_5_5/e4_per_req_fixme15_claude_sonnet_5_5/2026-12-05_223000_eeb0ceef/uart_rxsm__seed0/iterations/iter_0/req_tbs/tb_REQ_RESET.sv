module tb_REQ_RESET;
  reg Rst=0, Clk=0, CE_16x=0, Len=1, NumStop=0, ParEn=0, RxD=1;
  reg [1:0] Par=0;
  wire [8:0] RD;
  wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;

  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE_16x),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE_RHR),.RxWait(RxWait),
    .RxIdle(RxIdle),.RxStart(RxStart),.RxShift(RxShift),.RxParity(RxParity),
    .RxStop(RxStop),.RxError(RxError));

  always #5 Clk = ~Clk;

  task tick(input integer n);
    integer i;
    begin
      for (i=0;i<n;i=i+1) begin
        @(negedge Clk); CE_16x = 1;
      end
    end
  endtask

  task chk_reset(input integer tag);
    begin
      #1;
      if (^{RD,WE_RHR,RxWait,RxIdle,RxStart,RxShift,RxParity,RxStop,RxError} === 1'bx)
        $fatal(1, "FAIL: [REQ_RESET] X on outputs, check %0d", tag);
      if (WE_RHR !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] WE_RHR not 0, check %0d", tag);
      if (RD !== 9'd0) $fatal(1, "FAIL: [REQ_RESET] RD not 0, check %0d", tag);
      if (RxShift || RxParity || RxStop || RxError || RxStart)
        $fatal(1, "FAIL: [REQ_RESET] state not initial, check %0d", tag);
      if (!(RxIdle || RxWait))
        $fatal(1, "FAIL: [REQ_RESET] neither idle nor wait, check %0d", tag);
    end
  endtask

  integer k;
  initial begin
    // reset asserted
    @(negedge Clk); Rst = 1; RxD = 1; CE_16x = 1;
    repeat (3) @(posedge Clk);
    chk_reset(1);
    // reset released, line idle
    @(negedge Clk); Rst = 0;
    for (k=0;k<40;k=k+1) begin
      @(posedge Clk); #1;
      if (WE_RHR !== 1'b0 || RxShift || RxStop || RxParity || RxError)
        $fatal(1, "FAIL: [REQ_RESET] unexpected activity after release");
    end
    // start a frame, then reset mid-frame
    @(negedge Clk); RxD = 0;
    repeat (40) @(posedge Clk);
    @(negedge Clk); RxD = 0; Rst = 1;
    repeat (2) @(posedge Clk);
    chk_reset(2);
    // release with RxD low: should not produce data write
    @(negedge Clk); RxD = 1; Rst = 0;
    for (k=0;k<20;k=k+1) begin
      @(posedge Clk); #1;
      if (WE_RHR !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] WE_RHR after reset release");
    end
    // reset again
    @(negedge Clk); Rst = 1;
    repeat (2) @(posedge Clk);
    chk_reset(3);
    @(negedge Clk); Rst = 0;
    $display("PASS: [REQ_RESET]");
    $finish;
  end
endmodule
