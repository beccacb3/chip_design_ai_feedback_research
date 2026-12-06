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

  reg seenErr=0, seenWE=0;
  reg [8:0] lastRD=0;
  always @(posedge Clk) begin
    if (E === 1'b1) seenErr <= 1;
    if (WE === 1'b1) begin seenWE <= 1; lastRD <= RD; end
  end

  task bitp(input b);
    integer k;
    begin
      RxD = b;
      for (k=0;k<16;k=k+1) @(negedge Clk);
    end
  endtask

  // start, 8 data LSB first, optional parity, stop value, then idle stop bits
  task frame(input [7:0] d, input pen, input pbit, input stopv);
    integer i;
    begin
      bitp(0);
      for (i=0;i<8;i=i+1) bitp(d[i]);
      if (pen) bitp(pbit);
      bitp(stopv);
      if (stopv==0) begin
        // framing error: return line high afterwards
        RxD = 1;
      end else begin
        if (NumStop) bitp(1);
      end
      bitp(1);
    end
  endtask

  task clear; begin seenErr=0; seenWE=0; end endtask

  // Good frame after an error must be received correctly
  task good_check(input [7:0] d, input pen, input pbit);
    integer t;
    begin
      clear;
      frame(d,pen,pbit,1);
      for (t=0;t<60;t=t+1) @(negedge Clk);
      if (!seenWE) $fatal(1,"FAIL: [REQ_ERROR_RECOVERY] no WE_RHR for good frame after error");
      if (lastRD[7:0]!==d) $fatal(1,"FAIL: [REQ_ERROR_RECOVERY] data mismatch after recovery");
      if (lastRD[8]!==1'b0) $fatal(1,"FAIL: [REQ_ERROR_RECOVERY] error bit set on good frame");
      if (seenErr) $fatal(1,"FAIL: [REQ_ERROR_RECOVERY] RxError on good frame");
      if (!(W===1'b1 || I===1'b1)) $fatal(1,"FAIL: [REQ_ERROR_RECOVERY] not waiting after good frame");
    end
  endtask

  // Bad frame: error must be flagged, then deassert, then return to waiting
  task bad_check(input [7:0] d, input pen, input pbit, input stopv);
    integer t;
    reg done;
    begin
      clear;
      frame(d,pen,pbit,stopv);
      RxD = 1;
      done = 0;
      for (t=0;t<600 && !done;t=t+1) begin
        @(negedge Clk);
        if (seenErr && (E===1'b0) && (W===1'b1 || I===1'b1)) done = 1;
      end
      if (!seenErr) $fatal(1,"FAIL: [REQ_ERROR_RECOVERY] RxError not asserted");
      if (E!==1'b0) $fatal(1,"FAIL: [REQ_ERROR_RECOVERY] RxError stuck");
      if (!done) $fatal(1,"FAIL: [REQ_ERROR_RECOVERY] not back in waiting state");
      repeat(20) @(negedge Clk);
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
    // odd parity error: 0x01 needs parity bit 0, send 1
    ParEn=1; Par=2'b00;
    bad_check(8'h01,1,1,1);
    good_check(8'h01,1,0);
    // even parity error: 0x03 needs 0, send 1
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
