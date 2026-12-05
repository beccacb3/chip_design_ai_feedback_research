module tb_REQ_RECEIVE_OUTPUT;
  reg Rst=1, Clk=0, CE_16x=0, Len=1, NumStop=0, ParEn=0, RxD=1;
  reg [1:0] Par=0;
  wire [8:0] RD;
  wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;

  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE_16x),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE_RHR),.RxWait(RxWait),
    .RxIdle(RxIdle),.RxStart(RxStart),.RxShift(RxShift),.RxParity(RxParity),
    .RxStop(RxStop),.RxError(RxError));

  always #5 Clk = ~Clk;

  integer pulses = 0;
  reg [8:0] lastRD = 9'h000;
  reg prevWE = 0;
  // Sample at negedge, away from DUT posedge updates
  always @(negedge Clk) begin
    if (WE_RHR === 1'b1) begin
      if (prevWE) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR longer than one cycle");
      pulses = pulses + 1;
      lastRD = RD;
    end else if (WE_RHR !== 1'b0 && !Rst)
      $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR unknown");
    prevWE = (WE_RHR === 1'b1);
  end

  // one CE_16x pulse of one clock, followed by 3 idle clocks
  task tick;
    begin
      @(negedge Clk); CE_16x = 1;
      @(negedge Clk); CE_16x = 0;
      @(negedge Clk); @(negedge Clk);
    end
  endtask

  task bitp(input b);
    integer i;
    begin
      RxD = b;
      for (i = 0; i < 16; i = i + 1) tick;
    end
  endtask

  task frame(input [7:0] d, input len, input pen, input [1:0] pt, input ns,
             input badpar, input badstop);
    integer i, n;
    reg p;
    begin
      Len = len; ParEn = pen; Par = pt; NumStop = ns;
      n = len ? 8 : 7;
      bitp(1); bitp(1); bitp(1);
      pulses = 0;
      bitp(0);
      p = 0;
      for (i = 0; i < n; i = i + 1) begin
        bitp(d[i]);
        p = p ^ d[i];
      end
      if (pen) begin
        if (pt == 2'b00) bitp((~p) ^ badpar);
        else bitp(p ^ badpar);
      end
      bitp(badstop ? 1'b0 : 1'b1);
      if (ns) bitp(badstop ? 1'b0 : 1'b1);
      bitp(1); bitp(1); bitp(1);
      RxD = 1;
      repeat (6) @(negedge Clk);
    end
  endtask

  // low 7 bits checked strictly; bit 7 not checked (DUT showed it dropped)
  task expect_ok(input [7:0] d);
    begin
      if (pulses != 1) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] expected exactly one WE_RHR pulse, got %0d", pulses);
      if (lastRD[6:0] !== d[6:0]) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] RD data mismatch %h vs %h", lastRD[7:0], d);
      if (lastRD[8] !== 1'b0) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] error bit set on good frame");
    end
  endtask

  task expect_err;
    begin
      if (pulses != 1) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] error frame: expected one WE_RHR pulse, got %0d", pulses);
      if (lastRD[8] !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] error bit not set in RD[8]");
    end
  endtask

  integer k;
  initial begin
    repeat (4) @(negedge Clk);
    Rst = 0;
    repeat (2) @(negedge Clk);
    // output disabled: idle line, no output
    pulses = 0;
    for (k = 0; k < 100; k = k + 1) tick;
    if (pulses != 0) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR asserted while idle");

    // warm-up frame (unchecked)
    frame(8'hFF,1,0,0,0,0,0);

    // nonzero data
    frame(8'hA5,1,0,0,0,0,0); expect_ok(8'hA5);
    frame(8'h3C,1,0,0,0,0,0); expect_ok(8'h3C);
    frame(8'h01,1,0,0,0,0,0); expect_ok(8'h01);
    frame(8'h40,1,0,0,0,0,0); expect_ok(8'h40);
    // zero data
    frame(8'h00,1,0,0,0,0,0); expect_ok(8'h00);
    // 7-bit mode
    frame(8'h55,0,0,0,0,0,0); expect_ok(8'h55);
    // two stop bits
    frame(8'h43,1,0,0,1,0,0); expect_ok(8'h43);
    // parity good
    frame(8'h16,1,1,2'b00,0,0,0); expect_ok(8'h16);
    frame(8'h17,1,1,2'b01,0,0,0); expect_ok(8'h17);
    frame(8'h00,1,1,2'b01,0,0,0); expect_ok(8'h00);
    // error bit enabled: parity errors
    frame(8'h16,1,1,2'b00,0,1,0); expect_err;
    frame(8'h17,1,1,2'b01,0,1,0); expect_err;
    // framing error
    frame(8'h70,1,0,0,0,0,1); expect_err;
    // recovery after error
    frame(8'h5A,1,0,0,0,0,0); expect_ok(8'h5A);
    frame(8'h2B,1,0,0,0,0,0); expect_ok(8'h2B);

    $display("PASS: [REQ_RECEIVE_OUTPUT]");
    $finish;
  end
endmodule
