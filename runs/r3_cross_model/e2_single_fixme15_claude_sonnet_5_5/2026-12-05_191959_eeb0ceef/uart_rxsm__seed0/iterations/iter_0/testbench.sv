module tb;
  reg Rst=1, Clk=0, CE=1, Len=1, NumStop=0, ParEn=0, RxD=1;
  reg [1:0] Par=0;
  wire [8:0] RD; wire WE, W, I, S, SH, P, ST, E;
  UART_RXSM d(.Rst(Rst),.Clk(Clk),.CE_16x(CE),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE),.RxWait(W),
    .RxIdle(I),.RxStart(S),.RxShift(SH),.RxParity(P),.RxStop(ST),.RxError(E));
  always #5 Clk=~Clk;
  integer cnt=0; reg [8:0] last;
  always @(posedge Clk) if (!Rst && WE) begin cnt<=cnt+1; last<=RD; end

  task bit_(input b); integer i; begin
    @(negedge Clk); RxD=b;
    for (i=0;i<15;i=i+1) @(negedge Clk);
  end endtask

  task frame(input l, input ns, input pe, input [1:0] pt, input [7:0] dat,
             input badpar, input badstop, input expErr);
    integer i, n; reg p, par_b; reg [7:0] m; reg [8:0] exp;
    begin
      Len=l; NumStop=ns; ParEn=pe; Par=pt;
      n = l ? 8 : 7;
      m = l ? 8'hFF : 8'h7F;
      p = ^(dat & m);
      case (pt)
        2'b00: par_b = ~p;
        2'b01: par_b = p;
        2'b10: par_b = 1'b0;
        default: par_b = 1'b1;
      endcase
      if (badpar) par_b = ~par_b;
      cnt = 0;
      bit_(0);
      for (i=0;i<n;i=i+1) bit_(dat[i]);
      if (pe) bit_(par_b);
      bit_(~badstop);
      if (ns) bit_(1);
      repeat (4) bit_(1);
      if (!(W||I)) $fatal(1,"FAIL: [REQ_ERROR_RECOVERY] not back to wait");
      if (cnt>1) $fatal(1,"FAIL: [REQ_RECEIVE_OUTPUT] multiple WE");
      if (!expErr) begin
        if (cnt!=1) $fatal(1,"FAIL: [REQ_RECEIVE_OUTPUT] no WE pulse");
        if ((last[7:0]&m)!==(dat&m)) $fatal(1,"FAIL: [REQ_DATA_RECEPTION] data mismatch");
        if (last[8]!==1'b0) $fatal(1,"FAIL: [REQ_PARITY] unexpected error bit");
      end else if (cnt==1) begin
        if (last[8]!==1'b1) $fatal(1,"FAIL: [REQ_ERROR_RECOVERY] error bit not set");
      end
    end
  endtask

  integer k, pm;
  initial begin
    repeat (4) @(negedge Clk);
    if (WE!==0) $fatal(1,"FAIL: [REQ_RESET] WE_RHR during reset");
    RxD=1; Rst=0;
    repeat (4) @(negedge Clk);
    if (!(W||I)) $fatal(1,"FAIL: [REQ_RESET] not waiting after reset");
    // basic data, no parity, 8 and 7 bits
    frame(1,0,0,0,8'hA5,0,0,0);
    frame(1,0,0,0,8'h00,0,0,0);
    frame(1,0,0,0,8'hFF,0,0,0);
    frame(0,0,0,0,8'h55,0,0,0);
    frame(0,0,0,0,8'h2A,0,0,0);
    // parity modes
    for (pm=0; pm<4; pm=pm+1) begin
      frame(1,0,1,pm[1:0],8'h3C,0,0,0);
      frame(1,0,1,pm[1:0],8'h07,0,0,0);
      frame(0,0,1,pm[1:0],8'h5B,0,0,0);
      frame(1,0,1,pm[1:0],8'h3C,1,0,1);
      frame(0,0,1,pm[1:0],8'h5B,1,0,1);
    end
    // two stop bits
    frame(1,1,0,0,8'h96,0,0,0);
    frame(1,1,1,2'b01,8'h96,0,0,0);
    // framing error then recovery
    frame(1,0,0,0,8'hC3,0,1,1);
    frame(1,0,0,0,8'hC3,0,0,0);
    frame(1,1,0,0,8'hC3,0,1,1);
    frame(1,0,1,2'b00,8'h81,0,1,1);
    frame(1,0,1,2'b00,8'h81,0,0,0);
    // parity disabled ignores parity value
    for (k=0;k<4;k=k+1) frame(1,0,0,k[1:0],8'hE1,0,0,0);
    // reset mid-frame
    bit_(0); bit_(1); bit_(0);
    Rst=1; repeat (3) @(negedge Clk);
    Rst=0; RxD=1; repeat (40) @(negedge Clk);
    frame(1,0,0,0,8'h69,0,0,0);
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
