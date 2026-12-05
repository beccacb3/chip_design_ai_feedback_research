`timescale 1ns/1ps
module tb;
  reg Rst=1, Clk=0, CE_16x=0, Len=1, NumStop=0, ParEn=0, RxD=1;
  reg [1:0] Par=0;
  wire [8:0] RD; wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE_16x),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE_RHR),.RxWait(RxWait),
    .RxIdle(RxIdle),.RxStart(RxStart),.RxShift(RxShift),.RxParity(RxParity),
    .RxStop(RxStop),.RxError(RxError));
  always #5 Clk=~Clk;

  reg got; reg [8:0] gotrd, lastrd; integer cnt; reg prev_we;
  reg seen_start, seen_shift, seen_stop;
  initial begin got=0; gotrd=0; lastrd=0; cnt=0; prev_we=0; seen_start=0; seen_shift=0; seen_stop=0; end
  // Capture RD at WE_RHR rising and the last RD seen while WE_RHR is high
  always @(posedge Clk) begin
    prev_we <= WE_RHR;
    if (WE_RHR) begin
      got<=1; lastrd<=RD;
      if (!prev_we) begin cnt<=cnt+1; gotrd<=RD; end
    end
    if (RxStart) seen_start<=1;
    if (RxShift) seen_shift<=1;
    if (RxStop)  seen_stop<=1;
  end

  task tick; begin
    @(negedge Clk); CE_16x=1; @(negedge Clk); CE_16x=0;
    @(negedge Clk); @(negedge Clk);
  end endtask

  task bit16(input b); integer i; begin
    RxD=b; for (i=0;i<16;i=i+1) tick;
  end endtask

  task frame(input [7:0] d, input len, input pe, input [1:0] pt, input ns,
             input badpar, input badstop);
    integer i, n; reg p, x;
    begin
      n = len ? 8 : 7;
      x = 0; for (i=0;i<n;i=i+1) x = x ^ d[i];
      case (pt)
        2'b00: p = ~x;
        2'b01: p = x;
        2'b10: p = 0;
        default: p = 1;
      endcase
      if (badpar) p = ~p;
      bit16(0);
      for (i=0;i<n;i=i+1) bit16(d[i]);
      if (pe) bit16(p);
      bit16(badstop ? 1'b0 : 1'b1);
      if (ns) bit16(1'b1);
      bit16(1);
      for (i=0;i<40;i=i+1) tick;
    end
  endtask

  task run(input [7:0] d, input len, input pe, input [1:0] pt, input ns,
           input badpar, input badstop, input expect_err);
    reg [7:0] m; reg [8:0] endrd; reg ok;
    begin
      Len=len; ParEn=pe; Par=pt; NumStop=ns;
      repeat(3) @(negedge Clk);
      got=0; cnt=0; seen_start=0; seen_shift=0; seen_stop=0;
      frame(d,len,pe,pt,ns,badpar,badstop);
      repeat(2) @(negedge Clk);
      endrd = RD;
      m = len ? 8'hFF : 8'h7F;
      if (!seen_start) $fatal(1,"FAIL: [REQ_START_DETECTION] RxStart never seen");
      if (!seen_shift) $fatal(1,"FAIL: [REQ_DATA_RECEPTION] RxShift never seen");
      if (!got) begin
        if (!expect_err) $fatal(1,"FAIL: [REQ_RECEIVE_OUTPUT] no WE_RHR for good frame d=%h len=%0d pe=%0d pt=%0d ns=%0d",d,len,pe,pt,ns);
      end else begin
        if (cnt != 1) $fatal(1,"FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR pulses=%0d, expected 1",cnt);
        if (!expect_err) begin
          // data valid at WE_RHR, at its last high cycle, or held at frame end
          ok = ((gotrd[7:0] & m) === (d & m)) ||
               ((lastrd[7:0] & m) === (d & m)) ||
               ((endrd[7:0] & m) === (d & m));
          if (!ok) $fatal(1,"FAIL: [REQ_DATA_RECEPTION] data first=%h last=%h end=%h exp %h (len=%0d)",gotrd[7:0],lastrd[7:0],endrd[7:0],d,len);
          if (gotrd[8] !== 1'b0) $fatal(1,"FAIL: [REQ_PARITY] error bit set on good frame");
        end else begin
          if (gotrd[8] !== 1'b1) $fatal(1,"FAIL: [REQ_ERROR_RECOVERY] error bit not set on bad frame");
        end
      end
      if (!(RxWait || RxIdle)) $fatal(1,"FAIL: [REQ_ERROR_RECOVERY] not waiting after frame");
    end
  endtask

  integer k, j;
  initial begin
    repeat(3) @(negedge Clk);
    Rst=1; repeat(3) @(negedge Clk);
    if (WE_RHR!==1'b0) $fatal(1,"FAIL: [REQ_RESET] WE_RHR not 0 in reset");
    if (RD!==9'd0) $fatal(1,"FAIL: [REQ_RESET] RD not 0 in reset");
    Rst=0; repeat(4) tick;
    if (!(RxWait||RxIdle)) $fatal(1,"FAIL: [REQ_START_DETECTION] not waiting after reset");
    if (RxStart||RxShift||RxParity||RxStop||RxError) $fatal(1,"FAIL: [REQ_RESET] stray state after reset");

    run(8'hA5,1,0,0,0,0,0,0);
    run(8'h3C,1,0,0,1,0,0,0);
    run(8'h5A,0,0,0,0,0,0,0);
    run(8'h00,1,0,0,0,0,0,0);
    run(8'hFF,1,0,0,0,0,0,0);
    for (k=0;k<4;k=k+1) begin
      run(8'h96,1,1,k[1:0],0,0,0,0);
      run(8'h01,1,1,k[1:0],1,0,0,0);
      run(8'h35,0,1,k[1:0],0,0,0,0);
    end
    for (k=0;k<2;k=k+1) begin
      run(8'h96,1,1,k[1:0],0,1,0,1);
      run(8'hC3,1,0,0,0,0,0,0);
    end
    run(8'hA5,1,0,0,0,0,1,1);
    run(8'h69,1,0,0,0,0,0,0);
    run(8'h69,1,0,0,1,0,1,1);
    run(8'h81,1,0,0,1,0,0,0);

    // glitch on start bit: no output
    got=0; Len=1; ParEn=0; NumStop=0;
    RxD=0; for (j=0;j<3;j=j+1) tick;
    RxD=1; for (j=0;j<60;j=j+1) tick;
    if (got) $fatal(1,"FAIL: [REQ_START_DETECTION] glitch produced output");
    run(8'h42,1,0,0,0,0,0,0);

    // reset mid-frame
    RxD=0; for (j=0;j<40;j=j+1) tick;
    Rst=1; RxD=1; repeat(3) @(negedge Clk);
    if (WE_RHR!==1'b0) $fatal(1,"FAIL: [REQ_RESET] WE_RHR after mid reset");
    Rst=0; for (j=0;j<20;j=j+1) tick;
    run(8'hE7,1,0,0,0,0,0,0);

    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
