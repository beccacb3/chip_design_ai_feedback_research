module tb_REQ_STOP_BITS;
  reg Rst=1, Clk=0, CE_16x=0, Len=1, NumStop=0, ParEn=0, RxD=1;
  reg [1:0] Par=0;
  wire [8:0] RD; wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE_16x),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE_RHR),.RxWait(RxWait),
    .RxIdle(RxIdle),.RxStart(RxStart),.RxShift(RxShift),.RxParity(RxParity),
    .RxStop(RxStop),.RxError(RxError));

  always #5 Clk = ~Clk;

  // CE_16x: one-clock pulse every 2 clocks, deterministic phase
  reg tog=0;
  always @(posedge Clk) begin tog <= ~tog; CE_16x <= tog; end

  integer stopcnt, we_cnt, err_seen;
  reg [8:0] rd_cap;
  reg mon_en=0;
  always @(posedge Clk) if (mon_en) begin
    if (RxStop && CE_16x) stopcnt = stopcnt + 1;
    if (RxError) err_seen = 1;
    if (WE_RHR) begin we_cnt = we_cnt + 1; rd_cap = RD; end
  end

  // exactly 32 clocks per bit (16 CE pulses at one per 2 clocks)
  task bitt(input b);
    begin
      RxD = b;
      repeat (32) @(negedge Clk);
    end
  endtask

  task idle(input integer n);
    begin
      RxD = 1;
      repeat (n) @(negedge Clk);
    end
  endtask

  task frame(input [7:0] d, input s1, input s2, input two);
    integer k;
    begin
      stopcnt=0; we_cnt=0; err_seen=0; rd_cap=0;
      idle(64);
      NumStop = two;
      @(negedge Clk);
      mon_en=1;
      bitt(0);
      for (k=0;k<8;k=k+1) bitt(d[k]);
      bitt(s1);
      if (two) bitt(s2);
      bitt(1); bitt(1); bitt(1);
      mon_en=0;
    end
  endtask

  integer one_cnt;
  initial begin
    repeat(8) @(negedge Clk);
    Rst = 0;
    idle(200);

    // one stop, valid
    frame(8'hA5,1,1,0);
    if (we_cnt==0) $fatal(1,"FAIL: [REQ_STOP_BITS] no WE_RHR for valid one-stop frame");
    if (err_seen) $fatal(1,"FAIL: [REQ_STOP_BITS] error on valid one-stop frame");
    if (rd_cap[7:0]!==8'hA5) $fatal(1,"FAIL: [REQ_STOP_BITS] data mismatch one-stop");
    if (rd_cap[8]) $fatal(1,"FAIL: [REQ_STOP_BITS] RD error bit set on valid frame");
    if (stopcnt==0) $fatal(1,"FAIL: [REQ_STOP_BITS] RxStop never seen in one-stop mode");
    one_cnt = stopcnt;

    // one stop, invalid
    frame(8'h3C,0,1,0);
    if (we_cnt>0 && !err_seen && !rd_cap[8])
      $fatal(1,"FAIL: [REQ_STOP_BITS] invalid stop accepted (one-stop)");
    idle(200);

    // recovery
    frame(8'h5A,1,1,0);
    if (we_cnt==0 || rd_cap[7:0]!==8'h5A || err_seen)
      $fatal(1,"FAIL: [REQ_STOP_BITS] no recovery after stop error");

    // two stop, valid
    frame(8'hC3,1,1,1);
    if (we_cnt==0) $fatal(1,"FAIL: [REQ_STOP_BITS] no WE_RHR for valid two-stop frame");
    if (err_seen) $fatal(1,"FAIL: [REQ_STOP_BITS] error on valid two-stop frame");
    if (rd_cap[7:0]!==8'hC3) $fatal(1,"FAIL: [REQ_STOP_BITS] data mismatch two-stop");
    if (stopcnt <= one_cnt)
      $fatal(1,"FAIL: [REQ_STOP_BITS] second stop state not longer than one-stop");

    // two stop, invalid second
    frame(8'h81,1,0,1);
    if (we_cnt>0 && !err_seen && !rd_cap[8])
      $fatal(1,"FAIL: [REQ_STOP_BITS] invalid second stop accepted");
    idle(200);

    // two stop, invalid first
    frame(8'h7E,0,1,1);
    if (we_cnt>0 && !err_seen && !rd_cap[8])
      $fatal(1,"FAIL: [REQ_STOP_BITS] invalid first stop accepted (two-stop)");
    idle(200);

    // final valid two-stop
    frame(8'h66,1,1,1);
    if (we_cnt==0 || err_seen || rd_cap[7:0]!==8'h66)
      $fatal(1,"FAIL: [REQ_STOP_BITS] final two-stop frame failed");

    $display("PASS: [REQ_STOP_BITS]");
    $finish;
  end

  initial begin
    #20000000;
    $fatal(1,"FAIL: [REQ_STOP_BITS] timeout");
  end
endmodule
