`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
  reg Rst=0, Clk=0, CE_16x=0, Len=1, NumStop=0, ParEn=0, RxD=1;
  reg [1:0] Par=0;
  wire [8:0] RD;
  wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;

  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE_16x),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE_RHR),.RxWait(RxWait),
    .RxIdle(RxIdle),.RxStart(RxStart),.RxShift(RxShift),.RxParity(RxParity),
    .RxStop(RxStop),.RxError(RxError));

  always #5 Clk = ~Clk;

  task tick(input integer n);
    integer i;
    begin
      for (i=0;i<n;i=i+1) begin
        @(negedge Clk); CE_16x = 1;
      end
    end
  endtask

  task chk_reset(input integer tag);
    begin
      #1;
      if (^{RD,WE_RHR,RxWait,RxIdle,RxStart,RxShift,RxParity,RxStop,RxError} === 1'bx)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] X on outputs, check %0d", tag); end
      if (WE_RHR !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] WE_RHR not 0, check %0d", tag); end
      if (RD !== 9'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] RD not 0, check %0d", tag); end
      if (RxShift || RxParity || RxStop || RxError || RxStart)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] state not initial, check %0d", tag); end
      if (!(RxIdle || RxWait))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] neither idle nor wait, check %0d", tag); end
    end
  endtask

  integer k;
  initial begin
    // reset asserted
    @(negedge Clk); Rst = 1; RxD = 1; CE_16x = 1;
    repeat (3) @(posedge Clk);
    chk_reset(1);
    // reset released, line idle
    @(negedge Clk); Rst = 0;
    for (k=0;k<40;k=k+1) begin
      @(posedge Clk); #1;
      if (WE_RHR !== 1'b0 || RxShift || RxStop || RxParity || RxError)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] unexpected activity after release"); end
    end
    // start a frame, then reset mid-frame
    @(negedge Clk); RxD = 0;
    repeat (40) @(posedge Clk);
    @(negedge Clk); RxD = 0; Rst = 1;
    repeat (2) @(posedge Clk);
    chk_reset(2);
    // release with RxD low: should not produce data write
    @(negedge Clk); RxD = 1; Rst = 0;
    for (k=0;k<20;k=k+1) begin
      @(posedge Clk); #1;
      if (WE_RHR !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] WE_RHR after reset release"); end
    end
    // reset again
    @(negedge Clk); Rst = 1;
    repeat (2) @(posedge Clk);
    chk_reset(3);
    @(negedge Clk); Rst = 0;
    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_START_DETECTION =====
module tb_REQ_START_DETECTION;
    reg __req_done = 1'b0;
  reg Rst, Clk, CE_16x, Len, NumStop, ParEn;
  reg [1:0] Par;
  reg RxD;
  wire [8:0] RD;
  wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;

  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE_16x),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE_RHR),.RxWait(RxWait),
    .RxIdle(RxIdle),.RxStart(RxStart),.RxShift(RxShift),.RxParity(RxParity),
    .RxStop(RxStop),.RxError(RxError));

  initial Clk = 0;
  always #5 Clk = ~Clk;

  integer i;
  reg sawStart, sawShift, sawWait, sawWE;

  task do_reset;
    begin
      Rst = 1; RxD = 1; CE_16x = 1;
      repeat (3) @(negedge Clk);
      Rst = 0;
      @(negedge Clk);
    end
  endtask

  // run n clocks with RxD=v, recording observed states
  task run(input v, input integer n);
    integer k;
    begin
      for (k = 0; k < n; k = k + 1) begin
        RxD = v;
        @(negedge Clk);
        if (RxStart) sawStart = 1;
        if (RxShift) sawShift = 1;
        if (RxWait || RxIdle) sawWait = 1;
        if (WE_RHR) sawWE = 1;
      end
    end
  endtask

  task clr;
    begin sawStart = 0; sawShift = 0; sawWait = 0; sawWE = 0; end
  endtask

  initial begin
    Len = 1; NumStop = 0; ParEn = 0; Par = 0;
    Rst = 1; RxD = 1; CE_16x = 1;
    do_reset;

    // waiting_high
    clr;
    run(1, 60);
    if (sawStart || sawShift || sawWE)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] activity while RxD high"); end
    if (!sawWait)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] not waiting while RxD high"); end

    // idle_low + start_low: a full start bit
    clr;
    run(0, 24);
    if (!sawStart)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] start not detected on low RxD"); end
    run(0, 40);
    if (!sawShift)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] no shifting after valid start bit"); end

    // start_high: glitch must be rejected
    do_reset;
    clr;
    run(0, 3);
    run(1, 80);
    if (sawShift || sawWE)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] glitch accepted as start"); end
    if (!sawWait)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] did not return to waiting after glitch"); end
    if (RxShift || RxStart)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_DETECTION] not back to idle after glitch"); end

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
