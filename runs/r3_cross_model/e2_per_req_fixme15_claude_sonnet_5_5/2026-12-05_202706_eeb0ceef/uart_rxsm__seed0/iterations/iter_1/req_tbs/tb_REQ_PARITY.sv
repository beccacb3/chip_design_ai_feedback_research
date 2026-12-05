module tb_REQ_PARITY;
  reg Rst=1, Clk=0, CE_16x=1, Len=1, NumStop=0, ParEn=0;
  reg [1:0] Par=0;
  reg RxD=1;
  wire [8:0] RD;
  wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;

  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE_16x),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE_RHR),.RxWait(RxWait),
    .RxIdle(RxIdle),.RxStart(RxStart),.RxShift(RxShift),.RxParity(RxParity),
    .RxStop(RxStop),.RxError(RxError));

  always #5 Clk = ~Clk;

  reg got_we, got_rderr, got_rxerr;
  reg [8:0] got_rd;
  reg mon_en;

  always @(posedge Clk) if (mon_en) begin
    if (WE_RHR) begin
      got_we <= 1; got_rd <= RD;
      if (RD[8]) got_rderr <= 1;
    end
    if (RxError) got_rxerr <= 1;
  end

  task bit_send(input b);
    integer i;
    begin
      @(negedge Clk); RxD = b;
      for (i=1;i<16;i=i+1) @(negedge Clk);
    end
  endtask

  task do_reset;
    begin
      @(negedge Clk); RxD=1; Rst=1;
      repeat(3) @(negedge Clk);
      Rst=0;
      repeat(20) @(negedge Clk);
    end
  endtask

  task frame(input [7:0] d, input len, input pe, input [1:0] p, input badpar);
    integer i, nb;
    reg par_bit, x;
    begin
      do_reset;
      Len=len; ParEn=pe; Par=p; NumStop=0;
      repeat(4) @(negedge Clk);
      nb = len ? 8 : 7;
      x = 0;
      for (i=0;i<nb;i=i+1) x = x ^ d[i];
      case (p)
        2'b00: par_bit = ~x;
        2'b01: par_bit = x;
        2'b10: par_bit = 1'b0;
        default: par_bit = 1'b1;
      endcase
      if (badpar) par_bit = ~par_bit;
      got_we=0; got_rderr=0; got_rxerr=0; got_rd=0;
      mon_en=1;
      bit_send(0);
      for (i=0;i<nb;i=i+1) bit_send(d[i]);
      if (pe) bit_send(par_bit);
      bit_send(1);
      bit_send(1);
      for (i=0;i<32;i=i+1) @(negedge Clk);
      mon_en=0;
      if (!(pe && badpar)) begin
        if (!got_we) $fatal(1,"FAIL: [REQ_PARITY] no WE_RHR p=%0d pe=%0d d=%h len=%0d",p,pe,d,len);
        if (got_rderr) $fatal(1,"FAIL: [REQ_PARITY] unexpected RD error bit p=%0d pe=%0d d=%h len=%0d",p,pe,d,len);
        if (len) begin
          if (got_rd[7:0]!==d) $fatal(1,"FAIL: [REQ_PARITY] data mismatch got %h exp %h",got_rd[7:0],d);
        end else begin
          if (got_rd[6:0]!==d[6:0] && got_rd[7:1]!==d[6:0])
            $fatal(1,"FAIL: [REQ_PARITY] data7 mismatch got %h exp %h",got_rd[7:0],d[6:0]);
        end
      end else begin
        if (!(got_rderr || got_rxerr))
          $fatal(1,"FAIL: [REQ_PARITY] parity error not flagged p=%0d d=%h len=%0d",p,d,len);
      end
    end
  endtask

  integer m, k, l;
  reg [7:0] dv [0:5];
  initial begin
    mon_en=0; got_we=0; got_rderr=0; got_rxerr=0; got_rd=0;
    dv[0]=8'h00; dv[1]=8'hFF; dv[2]=8'h55; dv[3]=8'hA3; dv[4]=8'h01; dv[5]=8'h7E;
    repeat(4) @(negedge Clk);
    Rst=0;
    repeat(20) @(negedge Clk);
    for (l=1;l>=0;l=l-1)
      for (k=0;k<6;k=k+1) begin
        frame(dv[k], l[0], 0, 2'b00, 0);
        for (m=0;m<4;m=m+1) begin
          frame(dv[k], l[0], 1, m[1:0], 0);
          frame(dv[k], l[0], 1, m[1:0], 1);
        end
      end
    $display("PASS: [REQ_PARITY]");
    $finish;
  end
endmodule
