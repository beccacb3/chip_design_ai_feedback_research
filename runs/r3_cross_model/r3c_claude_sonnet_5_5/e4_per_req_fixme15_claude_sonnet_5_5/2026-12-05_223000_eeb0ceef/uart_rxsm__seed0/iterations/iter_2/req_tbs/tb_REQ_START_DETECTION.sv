module tb_REQ_START_DETECTION;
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

  integer w, mode, cyc;
  reg sawStart, sawShift, sawWait, sawWE;
  reg pulseMode;
  integer phase;

  // Advance one clock at negedge with CE_16x per mode, then sample flags
  task tick(input v);
    begin
      RxD = v;
      if (pulseMode) begin
        CE_16x = (phase == 0);
        phase = (phase + 1) % 4;
      end else CE_16x = 1;
      @(negedge Clk);
      if (RxStart) sawStart = 1;
      if (RxShift) sawShift = 1;
      if (RxWait || RxIdle) sawWait = 1;
      if (WE_RHR) sawWE = 1;
    end
  endtask

  // run n 16x ticks (n enabled ticks)
  task run(input v, input integer n);
    integer k;
    begin
      k = 0;
      while (k < n) begin
        tick(v);
        if (CE_16x) k = k + 1;
      end
    end
  endtask

  task clr;
    begin sawStart = 0; sawShift = 0; sawWait = 0; sawWE = 0; end
  endtask

  task do_reset;
    begin
      Rst = 1; RxD = 1; CE_16x = 1; phase = 0;
      repeat (3) @(negedge Clk);
      Rst = 0;
      @(negedge Clk);
      if ((^{RxWait,RxIdle,RxStart,RxShift,RxParity,RxStop,RxError,WE_RHR}) === 1'bx)
        $fatal(1, "FAIL: [REQ_START_DETECTION] X on status outputs after reset");
      if (!(RxWait || RxIdle))
        $fatal(1, "FAIL: [REQ_START_DETECTION] not waiting/idle after reset");
      if (RxStart || RxShift)
        $fatal(1, "FAIL: [REQ_START_DETECTION] start/shift active after reset");
    end
  endtask

  // Full valid frame: start, 8 data bits, stop; expects start, shift, WE
  task good_frame(input [7:0] d);
    integer b;
    begin
      clr;
      run(0, 16);
      for (b = 0; b < 8; b = b + 1) run(d[b], 16);
      run(1, 16);
      run(1, 8);
      if (!sawStart)
        $fatal(1, "FAIL: [REQ_START_DETECTION] valid start not detected");
      if (!sawShift)
        $fatal(1, "FAIL: [REQ_START_DETECTION] no shifting after valid start");
      if (!sawWE)
        $fatal(1, "FAIL: [REQ_START_DETECTION] no WE_RHR after valid frame");
    end
  endtask

  initial begin
    Len = 1; NumStop = 0; ParEn = 0; Par = 0;
    Rst = 1; RxD = 1; CE_16x = 1; pulseMode = 0; phase = 0;
    do_reset;

    for (mode = 0; mode < 2; mode = mode + 1) begin
      pulseMode = (mode == 1);
      do_reset;

      // waiting_high: stays waiting, no activity
      clr;
      run(1, 60);
      if (sawStart || sawShift || sawWE)
        $fatal(1, "FAIL: [REQ_START_DETECTION] activity while RxD high");
      if (!sawWait || !(RxWait || RxIdle))
        $fatal(1, "FAIL: [REQ_START_DETECTION] not waiting while RxD high");

      // idle_low + start_low: valid start leads to shifting
      clr;
      run(0, 4);
      if (!sawStart)
        $fatal(1, "FAIL: [REQ_START_DETECTION] start not detected on low RxD");
      run(0, 40);
      if (!sawShift)
        $fatal(1, "FAIL: [REQ_START_DETECTION] no shifting after valid start bit");

      // start_high: glitch width sweep
      for (w = 1; w <= 20; w = w + 1) begin
        do_reset;
        run(1, 5);
        run(0, w);
        clr;
        run(1, 3);
        if (w <= 6 && sawShift)
          $fatal(1, "FAIL: [REQ_START_DETECTION] short glitch shifted");
        // allow any accepted wide glitch to finish, then require waiting
        run(1, 400);
        if (!(RxWait || RxIdle))
          $fatal(1, "FAIL: [REQ_START_DETECTION] not waiting after glitch");
        if (RxStart || RxShift || RxParity || RxStop)
          $fatal(1, "FAIL: [REQ_START_DETECTION] not back to idle after glitch");
        if (w <= 6) begin
          clr;
          run(1, 100);
          if (sawWE || sawShift || sawStart)
            $fatal(1, "FAIL: [REQ_START_DETECTION] glitch accepted as start");
        end
        // recovery with valid frame
        good_frame(8'hA5 ^ w[7:0]);
      end

      // short glitch with RxD high at first validation: must not write data
      do_reset;
      clr;
      run(0, 1);
      run(1, 100);
      if (sawWE || sawShift)
        $fatal(1, "FAIL: [REQ_START_DETECTION] 1-tick glitch accepted");
      if (!sawWait)
        $fatal(1, "FAIL: [REQ_START_DETECTION] no return to waiting after 1-tick glitch");
    end

    $display("PASS: [REQ_START_DETECTION]");
    $finish;
  end
endmodule
