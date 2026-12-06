`timescale 1ns/1ps
module tb_REQ_ERROR_RECOVERY;
  reg Rst=1, Clk=0, CE_16x=0, Len=1, NumStop=0, ParEn=1;
  reg [1:0] Par=2'b01;
  reg RxD=1;
  wire [8:0] RD;
  wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;

  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE_16x),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE_RHR),.RxWait(RxWait),
    .RxIdle(RxIdle),.RxStart(RxStart),.RxShift(RxShift),.RxParity(RxParity),
    .RxStop(RxStop),.RxError(RxError));

  always #5 Clk = ~Clk;
  integer cnt = 0;
  always @(posedge Clk) begin
    cnt <= cnt + 1;
    CE_16x <= (cnt % 4 == 0);
  end

  reg errseen=0, weseen=0, wait_seen=0;
  reg [8:0] rd_last = 9'h0;
  always @(posedge Clk) begin
    if (RxError) errseen <= 1;
    if (WE_RHR) begin weseen <= 1; rd_last <= RD; end
    if (RxWait) wait_seen <= 1;
  end

  reg pgood;       // parity bit value accepted by DUT for 0xA5
  reg found;

  task bit_t(input b);
    begin
      @(negedge Clk); RxD = b;
      repeat (63) @(negedge Clk);
    end
  endtask

  task frame(input [7:0] d, input p, input stp, input two);
    integer i;
    begin
      bit_t(0);
      for (i=0;i<8;i=i+1) bit_t(d[i]);
      if (ParEn) bit_t(p);
      bit_t(stp);
      if (two) bit_t(stp);
      bit_t(1);
    end
  endtask

  task clear_flags; begin errseen=0; weseen=0; wait_seen=0; end endtask

  task idle(input integer n);
    begin RxD = 1; repeat (n) @(negedge Clk); end
  endtask

  // Good frame check; returns ok
  task good_frame(input two, output ok);
    begin
      clear_flags;
      frame(8'hA5, pgood, 1'b1, two);
      idle(400);
      ok = weseen && (rd_last[7:0] === 8'hA5) && (rd_last[8] === 1'b0) && !errseen;
    end
  endtask

  task err_frame(input [7:0] d, input p, input stp, input two);
    reg ok;
    begin
      clear_flags;
      frame(d,p,stp,two);
      idle(400);
      if (!errseen) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not asserted");
      if (!wait_seen) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxWait not reached after error");
      if (RxError) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError stuck");
      if (!RxWait) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] not in waiting state after error");
      // subsequent good frame must be received
      good_frame(two, ok);
      if (!weseen) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] no WE_RHR for frame after error");
      if (rd_last[7:0] !== 8'hA5) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] wrong data after recovery");
      if (rd_last[8] !== 1'b0) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] error bit set on good frame");
      if (errseen) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError on good frame");
      if (!RxWait) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] not waiting after good frame");
    end
  endtask

  reg okc;
  initial begin
    repeat (8) @(negedge Clk);
    Rst = 0;
    idle(200);
    // calibrate parity polarity: find bit value giving a clean frame
    found = 0;
    pgood = 0;
    good_frame(0, okc);
    if (okc) found = 1;
    else begin
      pgood = 1;
      good_frame(0, okc);
      if (okc) found = 1;
    end
    if (!found)
      $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] baseline good frame failed for both parity polarities (we=%b rd=%h err=%b)", weseen, rd_last, errseen);
    // wrong-polarity parity must produce error
    err_frame(8'hA5, ~pgood, 1'b1, 0);
    // framing error (stop low), good parity
    err_frame(8'hA5, pgood, 1'b0, 0);
    // parity error with two stop bits
    NumStop = 1; idle(100);
    err_frame(8'hA5, ~pgood, 1'b1, 1);
    // framing error with two stop bits
    err_frame(8'hA5, pgood, 1'b0, 1);
    NumStop = 0; idle(100);
    // back-to-back errors then good
    err_frame(8'hA5, ~pgood, 1'b1, 0);
    err_frame(8'hA5, pgood, 1'b0, 0);
    // reset returns to wait
    Rst = 1; repeat (4) @(negedge Clk); Rst = 0; idle(100);
    if (!RxWait) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] not waiting after reset");
    good_frame(0, okc);
    if (!okc) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] good frame failed after reset");
    $display("PASS: [REQ_ERROR_RECOVERY]");
    $finish;
  end
endmodule
