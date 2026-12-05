module tb_REQ_ERROR_RECOVERY;
  reg Rst=1, Clk=0, CE_16x=0, Len=1, NumStop=0, ParEn=1;
  reg [1:0] Par=2'b01;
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

  reg seenErr, seenWE;
  reg [8:0] lastRD;
  always @(posedge Clk) begin
    if (RxError) seenErr <= 1;
    if (WE_RHR) begin seenWE <= 1; lastRD <= RD; end
  end

  task bitt(input b);
    begin
      @(negedge Clk); RxD = b;
      repeat (63) @(negedge Clk);
    end
  endtask

  // send frame: data, parity bit, stop bit value
  task frame(input [7:0] d, input pbit, input sbit);
    integer i;
    begin
      seenErr = 0; seenWE = 0;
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
      while (!(RxWait || RxIdle) && k < 2000) begin @(negedge Clk); k = k + 1; end
      if (!(RxWait || RxIdle))
        $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] no return to waiting state");
    end
  endtask

  task good_frame;
    begin
      frame(8'h81, ~(^8'h81), 1); // odd parity
      repeat (200) @(negedge Clk);
      wait_idle;
      if (seenErr) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] unexpected RxError on good frame");
      if (!seenWE) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] no WE_RHR on good frame");
      if (lastRD[7:0] !== 8'h81) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] bad data after recovery");
      if (lastRD[8] !== 1'b0) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] error bit set on good frame");
    end
  endtask

  task bad_frame(input pbit, input sbit, input [255:0] name);
    begin
      frame(8'h81, pbit, sbit);
      repeat (200) @(negedge Clk);
      if (!seenErr) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not asserted");
      wait_idle;
    end
  endtask

  initial begin
    repeat (5) @(negedge Clk);
    Rst = 0;
    Par = 2'b00;
    repeat (20) @(negedge Clk);
    wait_idle;
    good_frame;
    // parity error (correct odd parity bit for 0x81 is 1, send 0)
    bad_frame(1'b0, 1'b1, "par");
    good_frame;
    // framing error
    bad_frame(~(^8'h81), 1'b0, "frm");
    good_frame;
    // two stop bits framing error
    NumStop = 1;
    bad_frame(~(^8'h81), 1'b0, "frm2");
    good_frame;
    // 7-bit parity error
    NumStop = 0; Len = 0;
    seenErr = 0;
    frame(8'h41, (^8'h41), 1); // wrong for odd
    repeat (200) @(negedge Clk);
    if (!seenErr) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] 7-bit parity error not flagged");
    wait_idle;
    Len = 1;
    good_frame;
    $display("PASS: [REQ_ERROR_RECOVERY]");
    $finish;
  end
endmodule
