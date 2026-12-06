module tb;
  reg Rst=1, Clk=0, CE_16x=0, Len=1, NumStop=0, ParEn=0, RxD=1;
  reg [1:0] Par=0;
  wire [8:0] RD; wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE_16x),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE_RHR),.RxWait(RxWait),
    .RxIdle(RxIdle),.RxStart(RxStart),.RxShift(RxShift),.RxParity(RxParity),
    .RxStop(RxStop),.RxError(RxError));
  always #5 Clk=~Clk;

  integer cnt=0; reg [8:0] last=0;
  always @(posedge Clk) if (WE_RHR) begin cnt<=cnt+1; last<=RD; end

  integer phase=0;
  always @(posedge Clk) begin
    phase<=phase+1;
    CE_16x <= (phase%2==0);
  end

  task bitt(input b);
    integer i;
    begin
      RxD=b;
      for (i=0;i<16;i=i+1) begin
        repeat(2) @(posedge Clk);
        #1;
      end
    end
  endtask

  function pcalc(input [7:0] d, input [1:0] p, input l);
    reg x;
    begin
      x = l ? ^d : ^d[6:0];
      case (p)
        2'b00: pcalc = ~x;
        2'b01: pcalc = x;
        2'b10: pcalc = 1'b1;
        default: pcalc = 1'b0;
      endcase
    end
  endfunction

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
      if (badstop) repeat(40) @(posedge Clk);
      repeat(20) @(posedge Clk);
    end
  endtask

  task good(input [7:0] d);
    integer c0; reg [7:0] m; reg ok; reg [7:0] lo;
    begin
      c0=cnt;
      frame(d,0,0);
      repeat(10) @(posedge Clk);
      if (cnt!==c0+1)
        $fatal(1,"FAIL: expected one WE_RHR, got %0d (Len=%b NS=%b PE=%b Par=%b)", cnt-c0, Len, NumStop, ParEn, Par);
      lo = last[7:0];
      if (Len) begin
        if (lo!==d) $fatal(1,"FAIL: data mismatch exp %h got %h (8-bit)", d, lo);
      end else begin
        m = {1'b0,d[6:0]};
        ok = (lo[6:0]===m[6:0]) || (lo[7:1]===m[6:0]);
        if (!ok) $fatal(1,"FAIL: 7-bit data mismatch exp %h got %h (PE=%b Par=%b)", m, lo, ParEn, Par);
      end
      if (last[8]!==1'b0) $fatal(1,"FAIL: error flag set on good frame");
    end
  endtask

  task bad(input bp, input bs);
    integer c0;
    begin
      c0=cnt;
      frame(8'h5A,bp,bs);
      repeat(10) @(posedge Clk);
      if (cnt>c0 && last[8]!==1'b1) $fatal(1,"FAIL: bad frame accepted without error");
    end
  endtask

  integer k, c;
  initial begin
    repeat(4) @(posedge Clk);
    #1 Rst=0;
    repeat(4) @(posedge Clk);
    #1;
    if (!(RxWait===1 || RxIdle===1)) $fatal(1,"FAIL: not waiting after reset");
    c=cnt;
    repeat(200) @(posedge Clk);
    if (cnt!==c) $fatal(1,"FAIL: WE_RHR on idle line");
    for (k=0;k<48;k=k+1) begin
      Len = k[0]; NumStop = k[1]; ParEn = k[2]; Par = (k/8)%4;
      good($random);
    end
    Len=1; NumStop=0; ParEn=0; Par=0;
    good(8'h00); good(8'hFF);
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
