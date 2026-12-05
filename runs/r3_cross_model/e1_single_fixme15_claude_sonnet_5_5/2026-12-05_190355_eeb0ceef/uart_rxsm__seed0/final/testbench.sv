module tb;
  reg Rst=1, Clk=0, CE_16x=0, Len=1, NumStop=0, ParEn=0, RxD=1;
  reg [1:0] Par=0;
  wire [8:0] RD; wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE_16x),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE_RHR),.RxWait(RxWait),
    .RxIdle(RxIdle),.RxStart(RxStart),.RxShift(RxShift),.RxParity(RxParity),
    .RxStop(RxStop),.RxError(RxError));
  always #5 Clk=~Clk;

  // WE_RHR pulse counter; RD captured every cycle WE is high (final value kept)
  integer cnt=0; reg [8:0] last=9'h0; reg prev_we=0; reg sawErr=0;
  always @(posedge Clk) begin
    prev_we <= (WE_RHR === 1'b1);
    if (WE_RHR === 1'b1) begin
      last <= RD;
      if (!prev_we) cnt <= cnt+1;
    end
    if (RxError === 1'b1) sawErr <= 1'b1;
  end

  // CE_16x every other clock
  integer phase=0;
  always @(posedge Clk) begin
    phase<=phase+1;
    CE_16x <= (phase%2==0);
  end

  // hold bit for 16 CE ticks; change just after a tick
  task bitt(input b);
    integer i;
    begin
      RxD=b;
      i=0;
      while (i<16) begin
        @(posedge Clk);
        if (CE_16x===1'b1) i=i+1;
      end
      #1;
    end
  endtask

  function pcalc(input [7:0] d, input [1:0] p, input l);
    reg x;
    begin
      x = l ? (^d) : (^d[6:0]);
      case (p)
        2'b00: pcalc = ~x;
        2'b01: pcalc = x;
        2'b10: pcalc = 1'b1;
        default: pcalc = 1'b0;
      endcase
    end
  endfunction

  function [7:0] rev8(input [7:0] d);
    integer j;
    begin
      for (j=0;j<8;j=j+1) rev8[j]=d[7-j];
    end
  endfunction

  task do_reset;
    begin
      RxD=1;
      @(posedge Clk); #1 Rst=1;
      repeat(4) @(posedge Clk);
      #1 Rst=0;
      repeat(40) @(posedge Clk);
      #1;
    end
  endtask

  task frame(input [7:0] d, input badpar, input badstop);
    integer i, n;
    begin
      bitt(0);
      n = Len ? 8 : 7;
      for (i=0;i<n;i=i+1) bitt(d[i]);
      if (ParEn) bitt(pcalc(d,Par,Len) ^ badpar);
      bitt(badstop ? 1'b0 : 1'b1);
      if (NumStop) bitt(badstop ? 1'b0 : 1'b1);
      RxD=1;
      repeat(100) @(posedge Clk);
    end
  endtask

  task good(input [7:0] d);
    integer c0; reg [7:0] lo; reg [7:0] r; reg [6:0] m7, r7; reg ok;
    begin
      do_reset;
      c0=cnt;
      frame(d,0,0);
      repeat(10) @(posedge Clk);
      if (cnt!==c0+1)
        $fatal(1,"FAIL: expected one WE_RHR, got %0d (Len=%b NS=%b PE=%b Par=%b d=%h)", cnt-c0, Len, NumStop, ParEn, Par, d);
      lo = last[7:0];
      if (Len) begin
        r = rev8(d);
        ok = (lo===d) || (lo===r);
        if (!ok) $fatal(1,"FAIL: data mismatch exp %h got %h RD=%h (8-bit NS=%b PE=%b Par=%b)", d, lo, last, NumStop, ParEn, Par);
      end else begin
        m7 = d[6:0];
        r = rev8({1'b0,d[6:0]});
        r7 = r[7:1];
        ok = (lo[6:0]===m7) || (lo[7:1]===m7) || (lo[6:0]===r7) || (lo[7:1]===r7);
        if (!ok) $fatal(1,"FAIL: 7-bit data mismatch exp %h got %h RD=%h (NS=%b PE=%b Par=%b)", m7, lo, last, NumStop, ParEn, Par);
      end
      if (last[8]!==1'b0) $fatal(1,"FAIL: error flag set on good frame RD=%h (Len=%b NS=%b PE=%b Par=%b d=%h)", last, Len, NumStop, ParEn, Par, d);
    end
  endtask

  task bad(input bp, input bs);
    integer c0;
    begin
      do_reset;
      c0=cnt; sawErr=0;
      frame(8'h5A,bp,bs);
      repeat(10) @(posedge Clk);
      if (!(sawErr || (cnt>c0 && last[8]===1'b1)))
        $fatal(1,"FAIL: bad frame (badpar=%b badstop=%b) not flagged, RD=%h cnt=%0d", bp, bs, last, cnt-c0);
    end
  endtask

  reg [7:0] pats [0:7];
  integer k, c;
  initial begin
    pats[0]=8'h81; pats[1]=8'hA5; pats[2]=8'hFF; pats[3]=8'h3C;
    pats[4]=8'h80; pats[5]=8'h5A; pats[6]=8'hC3; pats[7]=8'h7E;
    repeat(4) @(posedge Clk);
    #1 Rst=0;
    repeat(8) @(posedge Clk);
    #1;
    if (!(RxWait===1 || RxIdle===1)) $fatal(1,"FAIL: not waiting after reset");
    c=cnt;
    repeat(200) @(posedge Clk);
    if (cnt!==c) $fatal(1,"FAIL: WE_RHR on idle line");
    for (k=0;k<48;k=k+1) begin
      Len = k[0]; NumStop = k[1]; ParEn = k[2]; Par = (k/8)%4;
      good(pats[(k/2)%8]);
    end
    Len=1; NumStop=0; ParEn=0; Par=0;
    good(8'h00); good(8'hFF); good(8'h81); good(8'h01); good(8'h80);
    Len=0; good(8'h00); good(8'h7F);
    Len=1; ParEn=1; Par=0;
    bad(1,0); good(8'hA5);
    Par=1; bad(1,0); good(8'h3C);
    Par=2; bad(1,0); good(8'h81);
    Par=3; bad(1,0); good(8'h7E);
    ParEn=0; bad(0,1); good(8'hC3);
    NumStop=1; bad(0,1); good(8'h99);
    // reset mid-frame
    bitt(0); bitt(1); bitt(0);
    #1 Rst=1; repeat(3) @(posedge Clk); #1 Rst=0; RxD=1;
    repeat(40) @(posedge Clk);
    NumStop=0;
    good(8'h42);
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
