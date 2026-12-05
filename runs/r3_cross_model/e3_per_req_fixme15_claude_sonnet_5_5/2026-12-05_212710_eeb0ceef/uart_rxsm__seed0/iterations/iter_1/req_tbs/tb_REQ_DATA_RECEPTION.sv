module tb_REQ_DATA_RECEPTION;
  reg Rst, Clk, CE_16x, Len, NumStop, ParEn;
  reg [1:0] Par;
  reg RxD;
  wire [8:0] RD;
  wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;

  UART_RXSM dut(.Rst(Rst), .Clk(Clk), .CE_16x(CE_16x), .Len(Len), .NumStop(NumStop),
    .ParEn(ParEn), .Par(Par), .RxD(RxD), .RD(RD), .WE_RHR(WE_RHR), .RxWait(RxWait),
    .RxIdle(RxIdle), .RxStart(RxStart), .RxShift(RxShift), .RxParity(RxParity),
    .RxStop(RxStop), .RxError(RxError));

  initial Clk = 0;
  always #5 Clk = ~Clk;

  // CE_16x: one-cycle pulse every 4 clocks, driven on negedge
  integer cc = 0;
  always @(negedge Clk) begin
    cc <= cc + 1;
    CE_16x <= (cc % 4) == 0;
  end

  integer we_cnt;
  integer err_cnt;
  reg [8:0] rd_cap;
  always @(posedge Clk) begin
    if (WE_RHR === 1'b1) begin
      we_cnt = we_cnt + 1;
      rd_cap = RD;
    end
    if (RxError === 1'b1) err_cnt = err_cnt + 1;
  end

  task bit_time(input b);
    begin
      @(negedge Clk);
      RxD = b;
      repeat (63) @(negedge Clk);
    end
  endtask

  task send(input l, input [7:0] d);
    integer i, n;
    reg ok;
    begin
      Len = l;
      n = l ? 8 : 7;
      repeat (24) bit_time(1'b1);
      we_cnt = 0;
      err_cnt = 0;
      rd_cap = 9'h000;
      bit_time(1'b0);
      for (i = 0; i < n; i = i + 1) bit_time(d[i]);
      bit_time(1'b1);
      bit_time(1'b1);
      repeat (4) bit_time(1'b1);
      if (we_cnt < 1)
        $fatal(1, "FAIL: [REQ_DATA_RECEPTION] no WE_RHR for len=%0d data=%h", l, d);
      if (we_cnt > 1)
        $fatal(1, "FAIL: [REQ_DATA_RECEPTION] multiple WE_RHR (%0d) len=%0d data=%h", we_cnt, l, d);
      if (l) ok = (rd_cap[7:0] === d);
      else   ok = (rd_cap[6:0] === d[6:0]) || (rd_cap[7:1] === d[6:0]);
      if (!ok)
        $fatal(1, "FAIL: [REQ_DATA_RECEPTION] len=%0d sent %h got RD=%h", l, d, rd_cap);
      if (err_cnt != 0)
        $fatal(1, "FAIL: [REQ_DATA_RECEPTION] RxError asserted on clean frame len=%0d data=%h", l, d);
    end
  endtask

  reg [7:0] pats [0:11];
  integer k, m;
  initial begin
    pats[0]=8'h00; pats[1]=8'hFF; pats[2]=8'h55; pats[3]=8'hAA;
    pats[4]=8'h01; pats[5]=8'h80; pats[6]=8'h40; pats[7]=8'h7F;
    pats[8]=8'h3C; pats[9]=8'hC3; pats[10]=8'h81; pats[11]=8'hA5;
    Rst = 1; RxD = 1; Len = 0; NumStop = 0; ParEn = 0; Par = 0; CE_16x = 0;
    we_cnt = 0; err_cnt = 0; rd_cap = 0;
    repeat (10) @(negedge Clk);
    Rst = 0;
    repeat (20) @(negedge Clk);
    for (m = 0; m < 2; m = m + 1)
      for (k = 0; k < 12; k = k + 1)
        send(m[0], (m == 0) ? (pats[k] & 8'h7F) : pats[k]);
    send(1'b0, 8'h40);
    send(1'b0, 8'h7F);
    send(1'b1, 8'h80);
    send(1'b1, 8'h01);
    $display("PASS: [REQ_DATA_RECEPTION]");
    $finish;
  end
endmodule
