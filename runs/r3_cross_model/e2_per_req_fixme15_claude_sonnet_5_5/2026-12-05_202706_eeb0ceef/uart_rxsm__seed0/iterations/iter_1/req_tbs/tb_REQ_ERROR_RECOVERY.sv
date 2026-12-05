module tb_REQ_ERROR_RECOVERY;
  reg Rst=1, Clk=0, CE_16x=0, Len=1, NumStop=0, ParEn=1;
  reg [1:0] Par=2'b00;
  reg RxD=1;
  wire [8:0] RD;
  wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;

  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE_16x),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE_RHR),.RxWait(RxWait),
    .RxIdle(RxIdle),.RxStart(RxStart),.RxShift(RxShift),.RxParity(RxParity),
    .RxStop(RxStop),.RxError(RxError));

  always #5 Clk = ~Clk;

  integer cnt = 0;
  always @(posedge Clk) begin
    cnt <= cnt + 1;
    CE_16x <= ((cnt % 4) == 0);
  end

  reg seenErr = 0, seenWE = 0;
  reg [8:0] lastRD = 9'd0;
  reg clr = 0;
  always @(posedge Clk) begin
    if (clr) begin seenErr <= 0; seenWE <= 0; end
    else begin
      if (RxError) seenErr <= 1;
      if (WE_RHR) begin seenWE <= 1; lastRD <= RD; end
    end
  end

  reg goodp;
  reg e0, e1, w0;

  task bitt(input b);
    begin
      @(negedge Clk); RxD = b;
      repeat (63) @(negedge Clk);
    end
  endtask

  task frame(input [7:0] d, input pbit, input sbit);
    integer i;
    begin
      @(negedge Clk); clr = 1;
      @(negedge Clk); clr = 0;
      bitt(0);
      for (i = 0; i < (Len ? 8 : 7); i = i + 1) bitt(d[i]);
      if (ParEn) bitt(pbit);
      bitt(sbit);
      if (NumStop) bitt(sbit);
      @(negedge Clk); RxD = 1;
    end
  endtask

  task wait_idle;
    integer k;
    begin
      k = 0;
      while (!(RxWait || RxIdle) && k < 3000) begin @(negedge Clk); k = k + 1; end
      if (!(RxWait || RxIdle))
        $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] no return to waiting state");
      repeat (4) @(negedge Clk);
      if (RxError)
        $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError still asserted in waiting state");
    end
  endtask

  // calibrate which parity bit value is accepted; the other must raise error
  task calib(input [7:0] d);
    begin
      frame(d, 1'b0, 1'b1);
      repeat (200) @(negedge Clk);
      wait_idle;
      e0 = seenErr; w0 = seenWE;
      frame(d, 1'b1, 1'b1);
      repeat (200) @(negedge Clk);
      wait_idle;
      e1 = seenErr;
      if (e0 == e1)
        $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] parity error not distinguished (e0=%b e1=%b)", e0, e1);
      goodp = e0 ? 1'b1 : 1'b0;
    end
  endtask

  task good_frame(input [7:0] d);
    begin
      frame(d, goodp, 1'b1);
      repeat (200) @(negedge Clk);
      wait_idle;
      if (seenErr) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] unexpected RxError on good frame");
      if (!seenWE) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] no WE_RHR on good frame after recovery");
      if (lastRD[7:0] !== d) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] bad data after recovery %h", lastRD);
      if (lastRD[8] !== 1'b0) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] error bit set on good frame");
    end
  endtask

  task bad_frame(input [7:0] d, input pbit, input sbit);
    begin
      frame(d, pbit, sbit);
      repeat (200) @(negedge Clk);
      if (!seenErr) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not asserted");
      wait_idle;
    end
  endtask

  initial begin
    repeat (5) @(negedge Clk);
    Rst = 0;
    repeat (20) @(negedge Clk);
    wait_idle;
    // 8-bit, one stop
    calib(8'h81);
    good_frame(8'h81);
    bad_frame(8'h81, ~goodp, 1'b1);   // parity error
    good_frame(8'h81);
    bad_frame(8'h81, goodp, 1'b0);    // framing error
    good_frame(8'h81);
    // two stop bits framing error
    NumStop = 1;
    bad_frame(8'h81, goodp, 1'b0);
    good_frame(8'h81);
    bad_frame(8'h81, ~goodp, 1'b1);
    good_frame(8'h81);
    // 7-bit
    NumStop = 0; Len = 0;
    calib(8'h41);
    good_frame(8'h41);
    bad_frame(8'h41, ~goodp, 1'b1);
    good_frame(8'h41);
    bad_frame(8'h41, goodp, 1'b0);
    good_frame(8'h41);
    // reset recovery in idle
    Rst = 1; repeat (3) @(negedge Clk); Rst = 0;
    repeat (10) @(negedge Clk);
    wait_idle;
    good_frame(8'h41);
    $display("PASS: [REQ_ERROR_RECOVERY]");
    $finish;
  end
endmodule
