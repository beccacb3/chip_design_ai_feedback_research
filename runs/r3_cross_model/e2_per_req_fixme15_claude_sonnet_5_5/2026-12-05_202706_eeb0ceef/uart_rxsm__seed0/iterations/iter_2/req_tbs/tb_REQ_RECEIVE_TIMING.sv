module tb_REQ_RECEIVE_TIMING;
  reg Rst=1, Clk=0, CE_16x=0, Len=1, NumStop=0, ParEn=0, RxD=1;
  reg [1:0] Par=0;
  wire [8:0] RD;
  wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;

  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE_16x),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE_RHR),.RxWait(RxWait),
    .RxIdle(RxIdle),.RxStart(RxStart),.RxShift(RxShift),.RxParity(RxParity),
    .RxStop(RxStop),.RxError(RxError));

  always #5 Clk = ~Clk;

  integer wecnt = 0;
  reg [8:0] capRD = 9'h0;
  reg seenStart=0, seenShift=0, seenStop=0, seenErr=0;
  reg track = 0, mon_en = 0, ce_edge = 0;
  reg [5:0] lastvec, curvec;
  integer changes = 0;

  always @(posedge Clk) ce_edge <= CE_16x;

  // Settled-output monitor
  always @(negedge Clk) begin
    #1;
    curvec = {RxWait,RxIdle,RxStart,RxShift,RxParity,RxStop};
    if (track) begin
      if (RxStart) seenStart = 1;
      if (RxShift) seenShift = 1;
      if (RxStop)  seenStop = 1;
      if (RxError) seenErr = 1;
      if (WE_RHR === 1'b1) begin
        wecnt = wecnt + 1;
        capRD = RD;
      end
    end
    if (mon_en && curvec !== lastvec) begin
      changes = changes + 1;
      if (!ce_edge)
        $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM state changed without CE_16x");
    end
    lastvec = curvec;
  end

  task tick;
    begin
      @(negedge Clk); CE_16x = 1;
      @(negedge Clk); CE_16x = 0;
    end
  endtask

  task bitp(input b);
    integer i;
    begin
      RxD = b;
      for (i = 0; i < 16; i = i + 1) tick;
    end
  endtask

  // CE low, RxD constant: state and WE_RHR must not change
  task hold_ce_low(input integer n);
    integer i;
    reg [5:0] s;
    integer w0;
    begin
      @(negedge Clk); CE_16x = 0;
      #2; s = {RxWait,RxIdle,RxStart,RxShift,RxParity,RxStop};
      w0 = wecnt;
      for (i = 0; i < n; i = i + 1) begin
        @(negedge Clk); #2;
        if (s !== {RxWait,RxIdle,RxStart,RxShift,RxParity,RxStop})
          $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] state changed with CE_16x low");
        if (wecnt != w0)
          $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] write occurred with CE_16x low");
      end
    end
  endtask

  function [7:0] rev(input [7:0] x);
    integer j;
    begin
      for (j = 0; j < 8; j = j + 1) rev[j] = x[7-j];
    end
  endfunction

  // returns match mode: 0 none, 1 RD[7:0]==d, 2 RD[7:0]==rev, 3 RD[8:1]==d, 4 RD[8:1]==rev
  function integer match(input [8:0] r, input [7:0] x);
    reg [7:0] lo, hi;
    begin
      lo = r[7:0]; hi = r[8:1];
      if (lo === x) match = 1;
      else if (lo === rev(x)) match = 2;
      else if (hi === x) match = 3;
      else if (hi === rev(x)) match = 4;
      else match = 0;
    end
  endfunction

  integer mode = 0, m, k, w_before;

  task send_frame(input [7:0] dd, input pause);
    begin
      w_before = wecnt;
      bitp(0);
      for (k = 0; k < 8; k = k + 1) begin
        bitp(dd[k]);
        if (pause && k == 2) hold_ce_low(100);
      end
      bitp(1);
      repeat (40) tick;
      repeat (3) @(negedge Clk);
      #2;
      if (wecnt != w_before + 1)
        $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] expected exactly one WE_RHR pulse per frame");
      m = match(capRD, dd);
      if (m == 0) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] data mismatch");
      if (mode == 0) mode = m;
      else if (m != mode)
        $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] inconsistent data mapping between frames");
      if (RxError || seenErr)
        $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] unexpected error");
      if (RxStart || RxShift || RxParity || RxStop)
        $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] receiver did not return to wait after frame");
    end
  endtask

  initial begin
    repeat (3) @(negedge Clk);
    Rst = 0;
    repeat (2) @(negedge Clk);
    #2 lastvec = {RxWait,RxIdle,RxStart,RxShift,RxParity,RxStop};
    mon_en = 1;

    // sampling enabled, line idle: stays idle
    repeat (40) tick;
    if (RxStart || RxShift || RxStop || RxParity || RxError)
      $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] left idle with RxD high");

    track = 1;
    send_frame(8'hB2, 1'b0);   // normal frame, asymmetric pattern
    if (!seenStart) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] no start phase");
    if (!seenShift) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] no shift phase");
    if (!seenStop)  $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] no stop phase");
    if (changes < 3) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM not advancing on CE_16x");

    send_frame(8'h4D, 1'b1);   // frame with CE_16x paused mid-frame
    send_frame(8'hA5, 1'b1);   // another with pause

    track = 0;
    $display("PASS: [REQ_RECEIVE_TIMING]");
    $finish;
  end
endmodule
