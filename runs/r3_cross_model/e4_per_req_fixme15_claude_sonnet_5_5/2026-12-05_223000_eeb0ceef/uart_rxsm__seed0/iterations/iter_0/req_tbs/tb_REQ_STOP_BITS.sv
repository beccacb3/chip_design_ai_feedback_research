module tb_REQ_STOP_BITS;
  reg Rst=1, Clk=0, CE_16x=0, Len=1, NumStop=0, ParEn=0;
  reg [1:0] Par=0;
  reg RxD=1;
  wire [8:0] RD; wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;

  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE_16x),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE_RHR),.RxWait(RxWait),
    .RxIdle(RxIdle),.RxStart(RxStart),.RxShift(RxShift),.RxParity(RxParity),
    .RxStop(RxStop),.RxError(RxError));

  always #5 Clk = ~Clk;

  integer cnt=0;
  always @(negedge Clk) begin cnt <= cnt+1; CE_16x <= (cnt%4==0); end

  reg seenStop, seenErr, seenWE, errBitAtWE;
  integer stopTicks;
  always @(posedge Clk) begin
    if (RxStop) seenStop <= 1;
    if (RxError) seenErr <= 1;
    if (WE_RHR) begin seenWE <= 1; if (RD[8]) errBitAtWE <= 1; end
    if (RxStop && CE_16x) stopTicks <= stopTicks+1;
  end

  task bit_send(input b);
    integer i;
    begin
      RxD = b;
      for (i=0;i<16;i=i+1) begin
        @(posedge CE_16x); @(negedge Clk);
      end
    end
  endtask

  // send frame: 8 data bits, stop1 and stop2 values
  task frame(input [7:0] d, input s1, input s2, input two);
    integer k;
    begin
      seenStop=0; seenErr=0; seenWE=0; errBitAtWE=0; stopTicks=0;
      NumStop = two;
      bit_send(0);
      for (k=0;k<8;k=k+1) bit_send(d[k]);
      bit_send(s1);
      if (two) bit_send(s2);
      RxD = 1;
      repeat(40) @(negedge Clk);
    end
  endtask

  integer oneTicks;

  task expect_valid(input string n);
    begin
      if (!seenStop) $fatal(1,"FAIL: [REQ_STOP_BITS] RxStop not seen %s", n);
      if (!seenWE) $fatal(1,"FAIL: [REQ_STOP_BITS] no WE_RHR for valid %s", n);
      if (seenErr) $fatal(1,"FAIL: [REQ_STOP_BITS] unexpected RxError %s", n);
      if (errBitAtWE) $fatal(1,"FAIL: [REQ_STOP_BITS] error bit set on valid %s", n);
    end
  endtask

  task expect_invalid(input string n);
    begin
      if (!seenStop) $fatal(1,"FAIL: [REQ_STOP_BITS] RxStop not seen %s", n);
      if (!(seenErr || errBitAtWE || !seenWE))
        $fatal(1,"FAIL: [REQ_STOP_BITS] framing error not flagged %s", n);
    end
  endtask

  initial begin
    repeat(5) @(negedge Clk);
    Rst = 0;
    repeat(40) @(negedge Clk);

    // one stop valid
    frame(8'hA5,1,1,0); expect_valid("one stop valid");
    oneTicks = stopTicks;
    // one stop invalid
    frame(8'h3C,0,1,0); expect_invalid("one stop invalid");
    // recovery
    frame(8'h5A,1,1,0); expect_valid("one stop recovery");
    // two stop valid
    frame(8'hC3,1,1,1); expect_valid("two stop valid");
    if (stopTicks <= oneTicks)
      $fatal(1,"FAIL: [REQ_STOP_BITS] second stop state not longer than one-stop");
    // first stop bad
    frame(8'h96,0,1,1); expect_invalid("two stop first bad");
    // second stop bad
    frame(8'h69,1,0,1); expect_invalid("two stop second bad");
    // both bad
    frame(8'hFF,0,0,1); expect_invalid("two stop both bad");
    // recovery
    frame(8'h0F,1,1,1); expect_valid("two stop recovery");
    // back to one stop
    frame(8'hF0,1,1,0); expect_valid("one stop after two");

    $display("PASS: [REQ_STOP_BITS]");
    $finish;
  end

  initial begin
    #50000000;
    $fatal(1,"FAIL: [REQ_STOP_BITS] timeout");
  end
endmodule
