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
  reg seenStart=0, seenShift=0, seenStop=0;
  reg track = 0;

  always @(posedge Clk) begin
    if (track) begin
      if (WE_RHR) wecnt <= wecnt + 1;
      if (RxStart) seenStart <= 1;
      if (RxShift) seenShift <= 1;
      if (RxStop) seenStop <= 1;
    end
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

  reg [7:0] d;
  integer k;
  reg [9:0] snap;

  initial begin
    repeat (3) @(negedge Clk);
    Rst = 0;
    repeat (2) @(negedge Clk);

    // sampling enabled, line idle high: stays idle/wait
    repeat (40) tick;
    if (RxStart || RxShift || RxStop || RxParity || RxError)
      $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] left idle with RxD high");

    // sampling disabled: outputs frozen despite RxD toggling
    snap = {RxWait,RxIdle,RxStart,RxShift,RxParity,RxStop,RxError,WE_RHR,2'b0};
    RxD = 0;
    repeat (100) @(negedge Clk);
    if (snap !== {RxWait,RxIdle,RxStart,RxShift,RxParity,RxStop,RxError,WE_RHR,2'b0})
      $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] state changed with CE_16x low");
    RxD = 1;
    repeat (4) @(negedge Clk);

    // full frame: start, 8 data LSB first, stop
    d = 8'hA5;
    track = 1;
    bitp(0);
    for (k = 0; k < 8; k = k + 1) bitp(d[k]);
    bitp(1);
    bitp(1);
    repeat (40) tick;
    repeat (4) @(negedge Clk);
    track = 0;

    if (!seenStart) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] no start phase");
    if (!seenShift) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] no shift phase");
    if (!seenStop) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] no stop phase");
    if (wecnt != 1) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] WE_RHR count wrong");
    if (RD[7:0] !== d) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] data mismatch");
    if (RxError) $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] unexpected error");

    $display("PASS: [REQ_RECEIVE_TIMING]");
    $finish;
  end
endmodule
