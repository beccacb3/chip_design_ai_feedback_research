`timescale 1ns/1ps
module tb_REQ_PARITY;
  reg Rst, Clk, CE_16x, Len, NumStop, ParEn, RxD;
  reg [1:0] Par;
  wire [8:0] RD;
  wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;

  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE_16x),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE_RHR),.RxWait(RxWait),
    .RxIdle(RxIdle),.RxStart(RxStart),.RxShift(RxShift),.RxParity(RxParity),
    .RxStop(RxStop),.RxError(RxError));

  initial Clk = 0;
  always #5 Clk = ~Clk;

  integer got;
  reg [8:0] rdcap;
  reg errseen, we_d;
  // capture at WE_RHR and one cycle later; track RxError
  always @(posedge Clk) begin
    we_d <= WE_RHR;
    if (WE_RHR === 1'b1) begin got = got + 1; rdcap = RD; end
    else if (we_d === 1'b1) rdcap[8] = rdcap[8] | RD[8];
    if (RxError === 1'b1) errseen = 1;
  end

  task bit_time(input b);
    integer i;
    begin
      RxD = b;
      for (i = 0; i < 16; i = i + 1) @(negedge Clk);
    end
  endtask

  task send(input [7:0] d, input pb, input use_par);
    integer k;
    begin
      bit_time(1); bit_time(1);
      got = 0; rdcap = 9'b0; errseen = 0;
      bit_time(0);
      for (k = 0; k < 8; k = k + 1) bit_time(d[k]);
      if (use_par) bit_time(pb);
      bit_time(1); bit_time(1); bit_time(1); bit_time(1);
      bit_time(1); bit_time(1);
    end
  endtask

  reg ok;
  task run(input [7:0] d, input pb, input use_par, input [7:0] exp_d);
    begin
      send(d, pb, use_par);
      if (got < 1) $fatal(1, "FAIL: [REQ_PARITY] no WE_RHR for frame d=%h pb=%b", d, pb);
      if (got > 1) $fatal(1, "FAIL: [REQ_PARITY] multiple WE_RHR for frame d=%h", d);
      if (rdcap[7:0] !== exp_d) $fatal(1, "FAIL: [REQ_PARITY] data mismatch got %h exp %h", rdcap[7:0], exp_d);
      ok = ~(rdcap[8] | errseen);
    end
  endtask

  integer n;
  reg [7:0] dv [0:3];
  reg p, acc0, acc1, acc0b, acc1b;
  reg [7:0] d;

  initial begin
    dv[0]=8'h00; dv[1]=8'hA5; dv[2]=8'h01; dv[3]=8'hFF;
    Rst=1; CE_16x=1; Len=1; NumStop=0; ParEn=0; Par=0; RxD=1; got=0;
    rdcap=0; errseen=0; we_d=0;
    repeat (4) @(negedge Clk);
    Rst=0;
    repeat (40) @(negedge Clk);

    // parity disabled: no error for any data, any Par value
    for (n = 0; n < 4; n = n + 1) begin
      Par = n[1:0];
      run(dv[n], 1'b0, 0, dv[n]);
      if (!ok) $fatal(1, "FAIL: [REQ_PARITY] error flagged with parity disabled d=%h", dv[n]);
    end
    Par = 2'b00;

    ParEn = 1;
    for (n = 0; n < 4; n = n + 1) begin
      d = dv[n]; p = ^d;
      Par = 2'b00;
      run(d, ~p, 1, d);
      if (!ok) $fatal(1, "FAIL: [REQ_PARITY] odd parity good frame flagged error d=%h", d);
      run(d, p, 1, d);
      if (ok) $fatal(1, "FAIL: [REQ_PARITY] odd parity error not detected d=%h", d);
      Par = 2'b01;
      run(d, p, 1, d);
      if (!ok) $fatal(1, "FAIL: [REQ_PARITY] even parity good frame flagged error d=%h", d);
      run(d, ~p, 1, d);
      if (ok) $fatal(1, "FAIL: [REQ_PARITY] even parity error not detected d=%h", d);
    end

    Par = 2'b01;
    run(8'h3C, ^8'h3C, 1, 8'h3C);
    if (!ok) $fatal(1, "FAIL: [REQ_PARITY] no recovery after parity error");

    Par = 2'b10;
    run(8'h00, 0, 1, 8'h00); acc0 = ok;
    run(8'h00, 1, 1, 8'h00); acc1 = ok;
    if (acc0 == acc1) $fatal(1, "FAIL: [REQ_PARITY] stick Par=10 must accept exactly one parity value");
    for (n = 1; n < 4; n = n + 1) begin
      run(dv[n], acc1, 1, dv[n]);
      if (!ok) $fatal(1, "FAIL: [REQ_PARITY] stick Par=10 good bit rejected d=%h", dv[n]);
      run(dv[n], ~acc1, 1, dv[n]);
      if (ok) $fatal(1, "FAIL: [REQ_PARITY] stick Par=10 bad bit accepted d=%h", dv[n]);
    end
    Par = 2'b11;
    run(8'h00, 0, 1, 8'h00); acc0b = ok;
    run(8'h00, 1, 1, 8'h00); acc1b = ok;
    if (acc0b == acc1b) $fatal(1, "FAIL: [REQ_PARITY] stick Par=11 must accept exactly one parity value");
    if (acc0b == acc0) $fatal(1, "FAIL: [REQ_PARITY] stick modes 10 and 11 must differ");
    for (n = 1; n < 4; n = n + 1) begin
      run(dv[n], acc1b, 1, dv[n]);
      if (!ok) $fatal(1, "FAIL: [REQ_PARITY] stick Par=11 good bit rejected d=%h", dv[n]);
      run(dv[n], ~acc1b, 1, dv[n]);
      if (ok) $fatal(1, "FAIL: [REQ_PARITY] stick Par=11 bad bit accepted d=%h", dv[n]);
    end

    $display("PASS: [REQ_PARITY]");
    $finish;
  end

  initial begin
    #100000000;
    $fatal(1, "FAIL: [REQ_PARITY] timeout");
  end
endmodule
