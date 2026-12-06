module tb_REQ_ERROR_RECOVERY;
  reg Rst=1, Clk=0, CE_16x=0, Len=1, NumStop=0, ParEn=1;
  reg [1:0] Par=2'b00;
  reg RxD=1;
  wire [8:0] RD;
  wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;

  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE_16x),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE_RHR),.RxWait(RxWait),
    .RxIdle(RxIdle),.RxStart(RxStart),.RxShift(RxShift),.RxParity(RxParity),
    .RxStop(RxStop),.RxError(RxError));

  always #5 Clk = ~Clk;

  // CE_16x: one pulse every 4 clocks
  integer cnt = 0;
  always @(posedge Clk) begin
    cnt <= cnt + 1;
    CE_16x <= ((cnt % 4) == 0);
  end

  reg seenErr = 0, seenWE = 0;
  reg [8:0] lastRD = 9'd0;
  reg clr = 0;
  always @(posedge Clk) begin
    if (clr) begin seenErr <= 0; seenWE <= 0; end
    else begin
      if (RxError) seenErr <= 1;
      if (WE_RHR) begin seenWE <= 1; lastRD <= RD; end
    end
  end

  reg cpol;          // calibrated parity offset
  reg e0, e1;
  reg [7:0] mask;

  // one bit = 16 CE pulses = 64 clocks; start bit aligned to CE
  task bitt(input b);
    begin
      @(negedge Clk); RxD = b;
      repeat (63) @(negedge Clk);
    end
  endtask

  task start_bit;
    integer k;
    begin
      k = 0;
      @(negedge Clk);
      while (!CE_16x && k < 8) begin @(negedge Clk); k = k + 1; end
      RxD = 0;
      repeat (63) @(negedge Clk);
    end
  endtask

  function pbit_for(input [7:0] d, input c);
    reg [7:0] m;
    begin
      m = Len ? d : (d & 8'h7F);
      pbit_for = (^m) ^ c;
    end
  endfunction

  task frame(input [7:0] d, input pbit, input sbit);
    integer i;
    begin
      RxD = 1;
      @(negedge Clk); clr = 1;
      @(negedge Clk); clr = 0;
      start_bit;
      for (i = 0; i < (Len ? 8 : 7); i = i + 1) bitt(d[i]);
      if (ParEn) bitt(pbit);
      bitt(sbit);
      if (NumStop) bitt(sbit);
      @(negedge Clk); RxD = 1;
      // idle gap of several bit times
      repeat (200) @(negedge Clk);
    end
  endtask

  task wait_idle;
    integer k;
    begin
      k = 0;
      while (!(RxWait || RxIdle) && k < 3000) begin @(negedge Clk); k = k + 1; end
      if (!(RxWait || RxIdle))
        $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] no return to waiting state");
      repeat (4) @(negedge Clk);
      if (RxError)
        $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError still asserted in waiting state");
      if (!(RxWait || RxIdle))
        $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] not staying in waiting state");
    end
  endtask

  // determine parity polarity: exactly one polarity must be accepted
  task calib(input [7:0] d);
    begin
      frame(d, pbit_for(d, 1'b0), 1'b1);
      wait_idle;
      e0 = seenErr;
      frame(d, pbit_for(d, 1'b1), 1'b1);
      wait_idle;
      e1 = seenErr;
      if (e0 == e1)
        $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] parity error not distinguished (e0=%b e1=%b)", e0, e1);
      cpol = e0 ? 1'b1 : 1'b0;
    end
  endtask

  task good_frame(input [7:0] d);
    begin
      frame(d, pbit_for(d, cpol), 1'b1);
      wait_idle;
      mask = Len ? 8'hFF : 8'h7F;
      if (seenErr) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] unexpected RxError on good frame (data %h)", d);
      if (!seenWE) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] no WE_RHR on good frame after recovery");
      if ((lastRD[7:0] & mask) !== (d & mask))
        $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] bad data after recovery %h exp %h", lastRD, d);
      if (lastRD[8] !== 1'b0) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] error bit set on good frame");
    end
  endtask

  task bad_frame(input [7:0] d, input pbit, input sbit);
    begin
      frame(d, pbit, sbit);
      if (!seenErr) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] RxError not asserted");
      wait_idle;
    end
  endtask

  initial begin
    repeat (5) @(negedge Clk);
    Rst = 0;
    repeat (20) @(negedge Clk);
    wait_idle;
    // 8-bit, one stop
    calib(8'h81);
    good_frame(8'h81);
    good_frame(8'h37);
    bad_frame(8'h37, ~pbit_for(8'h37, cpol), 1'b1);   // parity error
    good_frame(8'hA5);
    bad_frame(8'h5A, pbit_for(8'h5A, cpol), 1'b0);    // framing error
    good_frame(8'hC3);
    // two stop bits
    NumStop = 1;
    good_frame(8'h3C);
    bad_frame(8'h81, pbit_for(8'h81, cpol), 1'b0);
    good_frame(8'h96);
    bad_frame(8'h81, ~pbit_for(8'h81, cpol), 1'b1);
    good_frame(8'h81);
    // 7-bit
    NumStop = 0; Len = 0;
    good_frame(8'h41);
    bad_frame(8'h41, ~pbit_for(8'h41, cpol), 1'b1);
    good_frame(8'h2A);
    bad_frame(8'h41, pbit_for(8'h41, cpol), 1'b0);
    good_frame(8'h55);
    // reset recovery
    Rst = 1; repeat (3) @(negedge Clk); Rst = 0;
    repeat (10) @(negedge Clk);
    wait_idle;
    good_frame(8'h41);
    $display("PASS: [REQ_ERROR_RECOVERY]");
    $finish;
  end
endmodule
