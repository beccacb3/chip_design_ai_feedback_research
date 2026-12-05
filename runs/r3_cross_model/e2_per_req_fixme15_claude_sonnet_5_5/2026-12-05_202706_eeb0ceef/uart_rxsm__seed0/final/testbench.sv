`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
  reg Rst=0, Clk=0, CE_16x=0, Len=1, NumStop=0, ParEn=0, RxD=1;
  reg [1:0] Par=0;
  wire [8:0] RD;
  wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
  integer i, j, cnt, we_seen;

  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE_16x),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE_RHR),.RxWait(RxWait),
    .RxIdle(RxIdle),.RxStart(RxStart),.RxShift(RxShift),.RxParity(RxParity),
    .RxStop(RxStop),.RxError(RxError));

  always #5 Clk = ~Clk;

  task tick(input ce);
    begin
      @(negedge Clk); CE_16x = ce;
      @(posedge Clk); #1;
      if (WE_RHR === 1'b1) we_seen = we_seen + 1;
    end
  endtask

  task check_reset;
    begin
      if (WE_RHR !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] WE_RHR not 0"); end
      if (RD !== 9'h000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RD not 0"); end
      if (^{RxWait,RxIdle,RxStart,RxShift,RxParity,RxStop,RxError} === 1'bx)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] state outputs X"); end
      if (RxStart || RxShift || RxParity || RxStop || RxError)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] not in wait/idle state"); end
      if (!(RxWait || RxIdle))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] neither wait nor idle"); end
    end
  endtask

  task sendbit(input b);
    begin
      RxD = b;
      for (j=0;j<16;j=j+1) begin tick(1); tick(0); end
    end
  endtask

  task do_reset(input integer n);
    begin
      @(negedge Clk); Rst = 1;
      for (i=0;i<n;i=i+1) tick(1);
      check_reset;
    end
  endtask

  initial begin
    we_seen = 0;
    do_reset(3);
    // release with idle line
    @(negedge Clk); Rst = 0;
    for (i=0;i<40;i=i+1) begin
      tick(i%2);
      if (WE_RHR !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] WE_RHR after release"); end
      if (RxStart || RxShift || RxParity || RxStop || RxError)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] left reset state spuriously"); end
    end
    // start a frame, reset mid-frame
    sendbit(0); sendbit(1); sendbit(0); sendbit(1);
    do_reset(2);
    RxD = 1;
    @(negedge Clk); Rst = 0;
    for (i=0;i<40;i=i+1) begin
      tick(i%2);
      if (WE_RHR !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] WE_RHR after mid-frame reset"); end
      if (RxStart || RxShift || RxParity || RxStop || RxError)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] not idle after mid-frame reset"); end
    end
    // normal frame works after reset
    we_seen = 0;
    sendbit(0);
    for (cnt=0;cnt<8;cnt=cnt+1) sendbit(cnt%2);
    sendbit(1);
    sendbit(1);
    for (i=0;i<40;i=i+1) tick(i%2);
    if (we_seen == 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] no WE_RHR after reset release frame"); end
    // reset again clears
    do_reset(2);
    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_START_DETECTION =====
module tb_REQ_START_DETECTION;
    reg __req_done = 1'b0;
  reg Rst=1, Clk=0, CE_16x=1, Len=1, NumStop=0, ParEn=0, RxD=1;
  reg [1:0] Par=0;
  wire [8:0] RD; wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;

  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE_16x),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE_RHR),.RxWait(RxWait),
    .RxIdle(RxIdle),.RxStart(RxStart),.RxShift(RxShift),.RxParity(RxParity),
    .RxStop(RxStop),.RxError(RxError));

  always #5 Clk = ~Clk;

  task do_reset;
    begin
      @(negedge Clk); RxD = 1; Rst = 1;
      repeat (3) @(negedge Clk);
      Rst = 0;
      repeat (2) @(negedge Clk);
    end
  endtask

  task fail(input [255:0] msg);
    begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] %0s", msg); end
    end
  endtask

  integer i;
  reg seen;

  initial begin
    // waiting_high
    do_reset;
    if (!(RxWait || RxIdle)) fail("not waiting after reset");
    for (i = 0; i < 100; i = i + 1) begin
      @(negedge Clk);
      if (RxStart || RxShift || RxParity || RxStop) fail("left wait with RxD high");
      if (!(RxWait || RxIdle)) fail("wait lost with RxD high");
    end

    // idle_low: low detected as start
    do_reset;
    seen = 0;
    RxD = 0;
    for (i = 0; i < 40 && !seen; i = i + 1) begin
      @(negedge Clk);
      if (RxStart) seen = 1;
    end
    if (!seen) fail("start not detected on RxD low");

    // start_low: continues to shift
    seen = 0;
    for (i = 0; i < 60 && !seen; i = i + 1) begin
      @(negedge Clk);
      if (RxShift) seen = 1;
    end
    if (!seen) fail("no shift after valid start bit");

    // start_high: glitch rejected
    do_reset;
    seen = 0;
    RxD = 0;
    for (i = 0; i < 40 && !seen; i = i + 1) begin
      @(negedge Clk);
      if (RxStart) seen = 1;
    end
    if (!seen) fail("start not detected for glitch test");
    RxD = 1;
    for (i = 0; i < 40; i = i + 1) begin
      @(negedge Clk);
      if (RxShift) fail("shift entered after false start");
    end
    if (!(RxWait || RxIdle)) fail("no return to wait after false start");

    $display("PASS: [REQ_START_DETECTION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module uart_rxsm_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_START_DETECTION u_REQ_START_DETECTION();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_START_DETECTION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
