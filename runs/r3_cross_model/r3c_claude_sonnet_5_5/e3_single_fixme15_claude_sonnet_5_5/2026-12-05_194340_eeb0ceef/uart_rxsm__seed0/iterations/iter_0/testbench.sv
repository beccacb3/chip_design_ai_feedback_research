`timescale 1ns/1ps
module tb;
  reg Rst=1, Clk=0, CE=0, Len=1, NumStop=0, ParEn=0;
  reg [1:0] Par=0;
  reg RxD=1;
  wire [8:0] RD;
  wire WE, W, I, S, SH, P, ST, E;
  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE),.RxWait(W),
    .RxIdle(I),.RxStart(S),.RxShift(SH),.RxParity(P),.RxStop(ST),.RxError(E));

  always #5 Clk=~Clk;
  reg [0:0] tog=0;
  always @(posedge Clk) begin tog<=~tog; CE<=tog; end

  integer we_cnt, err_seen;
  reg [8:0] rd_cap;
  always @(posedge Clk) begin
    if (WE) begin we_cnt=we_cnt+1; rd_cap=RD; end
    if (E) err_seen=1;
  end

  task bit16(input b);
    integer k;
    begin
      RxD=b;
      k=0;
      while (k<16) begin
        @(posedge Clk);
        if (CE) k=k+1;
        #1;
      end
    end
  endtask

  // send frame; pbit_flip inverts parity; badstop makes a stop bit low
  task frame(input [7:0] d, input flip, input badstop, input [1:0] stickv);
    integer i, n;
    reg pb;
    begin
      n = Len ? 8 : 7;
      pb = (Par==2'b00) ? ~(Len ? ^d : ^d[6:0]) :
           (Par==2'b01) ?  (Len ? ^d : ^d[6:0]) : stickv[0];
      pb = pb ^ flip;
      we_cnt=0; err_seen=0; rd_cap=0;
      bit16(0);
      for (i=0;i<n;i=i+1) bit16(d[i]);
      if (ParEn) bit16(pb);
      bit16(badstop ? 1'b0 : 1'b1);
      if (NumStop) bit16(badstop ? 1'b0 : 1'b1);
      RxD=1;
      repeat (2) bit16(1);
    end
  endtask

  task expect_good(input [7:0] d, input [255:0] name);
    reg [7:0] m;
    begin
      m = Len ? d : {1'b0,d[6:0]};
      if (we_cnt!==1) $fatal(1,"FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR count %0d", we_cnt);
      if (rd_cap[7:0]!==m) $fatal(1,"FAIL: [REQ_DATA_RECEPTION] data %h exp %h", rd_cap[7:0], m);
      if (rd_cap[8]!==1'b0) $fatal(1,"FAIL: [REQ_RECEIVE_OUTPUT] error bit set on good frame");
      if (err_seen) $fatal(1,"FAIL: [REQ_ERROR_RECOVERY] RxError on good frame");
    end
  endtask

  task expect_bad(input [255:0] name);
    begin
      if (!err_seen) $fatal(1,"FAIL: [REQ_ERROR_RECOVERY] RxError not seen");
      if (we_cnt>0 && rd_cap[8]!==1'b1) $fatal(1,"FAIL: [REQ_RECEIVE_OUTPUT] error bit not set");
    end
  endtask

  integer l, ns, pm, j;
  reg [7:0] pat [0:5];
  integer okc;
  initial begin
    pat[0]=8'h55; pat[1]=8'hA3; pat[2]=8'h00; pat[3]=8'hFF; pat[4]=8'h01; pat[5]=8'h80;
    we_cnt=0; err_seen=0; rd_cap=0;
    repeat (6) @(posedge Clk);
    #1 Rst=1;
    repeat (4) @(posedge Clk);
    #1;
    if (WE!==1'b0) $fatal(1,"FAIL: [REQ_RESET] WE_RHR not 0 in reset");
    Rst=0;
    repeat (4) @(posedge Clk);
    #1;
    if (!(W||I)) $fatal(1,"FAIL: [REQ_START_DETECTION] not waiting after reset");
    if (WE!==1'b0) $fatal(1,"FAIL: [REQ_RESET] WE_RHR after reset");

    for (l=0;l<2;l=l+1) for (ns=0;ns<2;ns=ns+1) begin
      Len=l; NumStop=ns;
      // no parity
      ParEn=0; Par=0;
      for (j=0;j<6;j=j+1) begin
        frame(pat[j],0,0,0); expect_good(pat[j],"nopar");
      end
      frame(8'h5A,0,1,0); expect_bad("badstop");
      frame(8'hC3,0,0,0); expect_good(8'hC3,"recover");
      // odd/even
      ParEn=1;
      for (pm=0;pm<2;pm=pm+1) begin
        Par=pm;
        for (j=0;j<6;j=j+1) begin
          frame(pat[j],0,0,0); expect_good(pat[j],"par");
          frame(pat[j],1,0,0); expect_bad("parerr");
        end
        frame(8'h3C,0,1,0); expect_bad("badstop par");
        frame(8'h3C,0,0,0); expect_good(8'h3C,"recover par");
      end
      // stick: both values; one accepted, one rejected
      for (pm=2;pm<4;pm=pm+1) begin
        Par=pm;
        okc=0;
        frame(8'h96,0,0,2'b00);
        if (err_seen==0) begin okc=okc+1; expect_good(8'h96,"stick0"); end
        frame(8'h96,0,0,2'b01);
        if (err_seen==0) begin okc=okc+1; expect_good(8'h96,"stick1"); end
        if (okc!=1) $fatal(1,"FAIL: [REQ_PARITY] stick parity accepted %0d of 2 values", okc);
      end
      ParEn=0;
    end

    // reset mid-frame
    Len=1; NumStop=0; ParEn=0;
    bit16(0); bit16(1); bit16(0);
    RxD=1; Rst=1;
    repeat (3) @(posedge Clk);
    #1;
    if (WE!==1'b0) $fatal(1,"FAIL: [REQ_RESET] WE_RHR after mid-frame reset");
    Rst=0;
    repeat (40) @(posedge Clk);
    frame(8'hA5,0,0,0); expect_good(8'hA5,"after reset");

    $display("ALL TESTS PASSED");
    $finish;
  end

  initial begin
    #200000000;
    $fatal(1,"FAIL: [REQ_RECEIVE_TIMING] timeout");
  end
endmodule
