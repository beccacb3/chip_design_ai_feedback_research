module tb_REQ_PARITY;
  reg Rst=1, Clk=0, CE_16x=0, Len=1, NumStop=0, ParEn=0;
  reg [1:0] Par=0;
  reg RxD=1;
  wire [8:0] RD;
  wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;

  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE_16x),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE_RHR),.RxWait(RxWait),
    .RxIdle(RxIdle),.RxStart(RxStart),.RxShift(RxShift),.RxParity(RxParity),
    .RxStop(RxStop),.RxError(RxError));

  always #5 Clk = ~Clk;
  // CE_16x strobe every 2 clocks
  always @(posedge Clk) CE_16x <= ~CE_16x;

  reg got_we, got_rxerr;
  reg [8:0] got_rd;
  integer we_cnt;
  reg mon_en;

  always @(posedge Clk) if (mon_en) begin
    if (WE_RHR) begin
      got_we <= 1; got_rd <= RD; we_cnt <= we_cnt + 1;
    end
    if (RxError) got_rxerr <= 1;
  end

  // wait for n CE ticks (aligned to negedge, CE stable there)
  task ticks(input integer n);
    integer c;
    begin
      c = 0;
      while (c < n) begin
        @(negedge Clk);
        if (CE_16x) c = c + 1;
      end
    end
  endtask

  task bit_send(input b);
    begin
      @(negedge Clk); RxD = b;
      ticks(16);
    end
  endtask

  task do_reset;
    begin
      @(negedge Clk); RxD=1; Rst=1;
      ticks(4);
      @(negedge Clk); Rst=0;
      ticks(40);
    end
  endtask

  task frame(input [7:0] d, input len, input pe, input [1:0] p, input badpar);
    integer i, nb;
    reg par_bit, x;
    begin
      do_reset;
      Len=len; ParEn=pe; Par=p; NumStop=0;
      ticks(40);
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
      got_we=0; got_rxerr=0; got_rd=0; we_cnt=0;
      mon_en=1;
      bit_send(0);
      for (i=0;i<nb;i=i+1) bit_send(d[i]);
      if (pe) bit_send(par_bit);
      bit_send(1);
      bit_send(1);
      bit_send(1);
      ticks(32);
      mon_en=0;
      if (!(pe && badpar)) begin
        if (!got_we) $fatal(1,"FAIL: [REQ_PARITY] no WE_RHR p=%0d pe=%0d d=%h len=%0d",p,pe,d,len);
        if (got_rxerr) $fatal(1,"FAIL: [REQ_PARITY] unexpected RxError p=%0d pe=%0d d=%h len=%0d",p,pe,d,len);
        if (got_rd[8]!==1'b0) $fatal(1,"FAIL: [REQ_PARITY] unexpected RD error bit p=%0d pe=%0d d=%h len=%0d rd=%h",p,pe,d,len,got_rd);
        if (len) begin
          if (got_rd[7:0]!==d) $fatal(1,"FAIL: [REQ_PARITY] data mismatch got %h exp %h",got_rd[7:0],d);
        end else begin
          if (got_rd[6:0]!==d[6:0] && got_rd[7:1]!==d[6:0])
            $fatal(1,"FAIL: [REQ_PARITY] data7 mismatch got %h exp %h",got_rd[7:0],d[6:0]);
        end
      end else begin
        if (!(got_rd[8]===1'b1 || got_rxerr))
          $fatal(1,"FAIL: [REQ_PARITY] parity error not flagged p=%0d d=%h len=%0d",p,d,len);
      end
    end
  endtask

  integer m, k, l;
  reg [7:0] dv [0:5];
  initial begin
    mon_en=0; got_we=0; got_rxerr=0; got_rd=0; we_cnt=0;
    dv[0]=8'h00; dv[1]=8'hFF; dv[2]=8'h55; dv[3]=8'hA3; dv[4]=8'h01; dv[5]=8'h7E;
    ticks(4);
    @(negedge Clk); Rst=0;
    ticks(20);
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
