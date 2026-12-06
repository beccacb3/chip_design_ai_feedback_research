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

  // CE_16x pulse every 4 clocks
  integer cecnt;
  initial begin cecnt = 0; CE_16x = 0; end
  always @(negedge Clk) begin
    cecnt = cecnt + 1;
    CE_16x = ((cecnt % 4) == 0);
  end

  integer wecnt;
  reg [8:0] lastrd;
  always @(posedge Clk) begin
    if (WE_RHR === 1'b1) begin wecnt = wecnt + 1; lastrd = RD; end
  end

  task bitout(input b);
    integer i;
    begin
      @(negedge Clk); RxD = b;
      for (i = 1; i < 64; i = i + 1) @(negedge Clk);
    end
  endtask

  // sends frame; err = RD[8] at WE_RHR
  task frame(input [7:0] d, input pbit, input pen, input [1:0] pm, output err);
    integer k;
    begin
      ParEn = pen; Par = pm;
      bitout(1); bitout(1); bitout(1);
      wecnt = 0; lastrd = 9'h0;
      bitout(0);
      for (k = 0; k < 8; k = k + 1) bitout(d[k]);
      if (pen) bitout(pbit);
      bitout(1);
      for (k = 0; k < 100; k = k + 1) @(negedge Clk);
      if (wecnt < 1) $fatal(1, "FAIL: [REQ_PARITY] no WE_RHR pulse for data %h", d);
      err = (lastrd[8] === 1'b1);
      if (!err && lastrd[7:0] !== d)
        $fatal(1, "FAIL: [REQ_PARITY] data mismatch got %h exp %h", lastrd[7:0], d);
    end
  endtask

  reg e, e0, e1;
  reg [7:0] dv;
  integer i, p;
  reg [7:0] vals [0:5];

  initial begin
    vals[0]=8'h00; vals[1]=8'hFF; vals[2]=8'hA5; vals[3]=8'h01; vals[4]=8'h7E; vals[5]=8'h37;
    Rst = 1; Len = 1; NumStop = 0; ParEn = 0; Par = 0; RxD = 1;
    wecnt = 0; lastrd = 0;
    repeat (8) @(negedge Clk);
    Rst = 0;
    repeat (40) @(negedge Clk);

    for (i = 0; i < 6; i = i + 1) begin
      dv = vals[i];
      frame(dv, 1'b0, 0, 2'b00, e);
      if (e) $fatal(1, "FAIL: [REQ_PARITY] error with parity disabled, data %h", dv);
      frame(dv, ~(^dv), 1, 2'b00, e);
      if (e) $fatal(1, "FAIL: [REQ_PARITY] odd correct flagged error %h", dv);
      frame(dv, (^dv), 1, 2'b00, e);
      if (!e) $fatal(1, "FAIL: [REQ_PARITY] odd parity error missed %h", dv);
      frame(dv, (^dv), 1, 2'b01, e);
      if (e) $fatal(1, "FAIL: [REQ_PARITY] even correct flagged error %h", dv);
      frame(dv, ~(^dv), 1, 2'b01, e);
      if (!e) $fatal(1, "FAIL: [REQ_PARITY] even parity error missed %h", dv);
      frame(dv, 1'b0, 1, 2'b10, e0);
      frame(dv, 1'b1, 1, 2'b10, e1);
      if (e0 === e1) $fatal(1, "FAIL: [REQ_PARITY] stick Par=10 not discriminating %h", dv);
      p = e0 ? 1 : 0;
      frame(dv, 1'b0, 1, 2'b11, e0);
      frame(dv, 1'b1, 1, 2'b11, e1);
      if (e0 === e1) $fatal(1, "FAIL: [REQ_PARITY] stick Par=11 not discriminating %h", dv);
      if ((e0 ? 1 : 0) == p) $fatal(1, "FAIL: [REQ_PARITY] stick modes 10/11 not complementary");
    end

    frame(8'h5A, 1'b1, 1, 2'b00, e);
    if (e) $fatal(1, "FAIL: [REQ_PARITY] recovery after error failed");

    $display("PASS: [REQ_PARITY]");
    $finish;
  end
endmodule
