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
  reg seenStart=0, seenShift=0, seenStop=0, seenErr=0;
  reg track = 0, mon_en = 0;
  reg ce_edge = 0;
  reg [5:0] lastvec, curvec;
  integer changes = 0;

  // CE value seen by DUT at each posedge
  always @(posedge Clk) begin
    ce_edge <= CE_16x;
    if (track && WE_RHR) wecnt <= wecnt + 1;
  end

  // Settled-output monitor: state outputs may change only after a CE_16x edge
  always @(negedge Clk) begin
    #1;
    curvec = {RxWait,RxIdle,RxStart,RxShift,RxParity,RxStop};
    if (track) begin
      if (RxStart) seenStart = 1;
      if (RxShift) seenShift = 1;
      if (RxStop)  seenStop = 1;
      if (RxError) seenErr = 1;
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

  task hold_ce_low(input integer n);
    integer i;
    reg [5:0] s;
    begin
      @(negedge Clk); CE_16x = 0;
      #2; s = {RxWait,RxIdle,RxStart,RxShift,RxParity,RxStop};
      for (i = 0; i < n; i = i + 1) begin
        RxD = ~RxD;
        @(negedge Clk); #2;
        if (s !== {RxWait,RxIdle,RxStart,RxShift,RxParity,RxStop})
          $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] state changed with CE_16x low");
      end
    end
  endtask

  reg [7:0] d;
  integer k;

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

    // frame: start, 8 data LSB first, stop; track phases
    d = 8'hA5;
    track = 1;
    bitp(0);
    bitp(d[0]); bitp(d[1]); bitp(d[2]);

    // sampling disabled mid-frame: state frozen while RxD toggles
    hold_ce_low(100);
    RxD = d[2];
    @(negedge Clk);

    for (k = 3; k < 8; k = k + 1) bitp(d[k]);
    bitp(1);
    bitp(1);
    repeat (40) tick;
    repeat (4) @(negedge Clk);
    track = 0;
    #2;

    if (!seenStart) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] no start phase");
    if (!seenShift) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] no shift phase");
    if (changes < 3) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] FSM not advancing on CE_16x");
    if (!(seenStop || wecnt > 0))
      $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] frame never completed (no stop phase or write)");
    if (wecnt > 0 && RD[7:0] !== d)
      $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] data mismatch");
    if (seenErr || RxError) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] unexpected error");
    if (RxStart || RxShift || RxParity || RxStop)
      $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] receiver did not return to wait after frame");

    $display("PASS: [REQ_RECEIVE_TIMING]");
    $finish;
  end
endmodule
