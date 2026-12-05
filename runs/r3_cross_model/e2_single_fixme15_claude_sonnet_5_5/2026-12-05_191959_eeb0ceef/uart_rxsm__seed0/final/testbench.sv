module tb;
  reg Rst=1, Clk=0, CE=0, Len=1, NumStop=0, ParEn=0, RxD=1;
  reg [1:0] Par=0;
  wire [8:0] RD;
  wire WE, W, I, S, SH, P, ST, E;

  UART_RXSM d(.Rst(Rst),.Clk(Clk),.CE_16x(CE),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE),.RxWait(W),
    .RxIdle(I),.RxStart(S),.RxShift(SH),.RxParity(P),.RxStop(ST),.RxError(E));

  always #5 Clk = ~Clk;

  // CE_16x: one-clock pulse every 4 clocks
  integer cc = 0;
  always @(posedge Clk) begin
    cc <= cc + 1;
    CE <= ((cc % 4) == 3);
  end

  integer cnt = 0;
  integer frameNo = 0;
  reg [8:0] last = 9'h0;
  reg prevWE = 0;
  reg sawS = 0, sawSH = 0, sawP = 0, sawE = 0;

  task sample_flags;
    begin
      if (!Rst) begin
        if (S)  sawS  = 1;
        if (SH) sawSH = 1;
        if (P)  sawP  = 1;
        if (E)  sawE  = 1;
      end
    end
  endtask

  always @(posedge Clk) begin
    #1;
    sample_flags;
    if (!Rst && WE && !prevWE) begin cnt = cnt + 1; last = RD; end
    prevWE = WE;
  end
  always @(negedge Clk) sample_flags;

  // One bit time = 16 CE ticks = 64 clocks
  task bit_(input b);
    integer i;
    begin
      @(negedge Clk); RxD = b;
      for (i = 0; i < 63; i = i + 1) @(negedge Clk);
    end
  endtask

  // Data match tolerant of shift direction / alignment
  function automatic bit dmatch(input l, input [7:0] dat, input [8:0] r);
    integer n, j;
    reg [7:0] m, dd, rv, lo, hi;
    begin
      n  = l ? 8 : 7;
      m  = l ? 8'hFF : 8'h7F;
      dd = dat & m;
      rv = 8'h00;
      for (j = 0; j < n; j = j + 1) rv[j] = dd[n-1-j];
      lo = r[7:0] & m;
      hi = r[7:0] >> (8 - n);
      dmatch = (lo === dd) || (hi === dd) || (lo === rv) || (hi === rv);
    end
  endfunction

  task frame(input l, input ns, input pe, input [1:0] pt, input [7:0] dat,
             input badpar, input badstop, input expErr);
    integer i, n;
    reg p, par_b;
    reg [7:0] m;
    begin
      frameNo = frameNo + 1;
      Len = l; NumStop = ns; ParEn = pe; Par = pt;
      n = l ? 8 : 7;
      m = l ? 8'hFF : 8'h7F;
      p = ^(dat & m);
      case (pt)
        2'b00: par_b = ~p;
        2'b01: par_b = p;
        2'b10: par_b = 1'b0;
        default: par_b = 1'b1;
      endcase
      if (badpar) par_b = ~par_b;
      @(negedge Clk);
      cnt = 0; sawS = 0; sawSH = 0; sawP = 0; sawE = 0;
      bit_(0);
      for (i = 0; i < n; i = i + 1) bit_(dat[i]);
      if (pe) bit_(par_b);
      bit_(~badstop);
      if (ns) bit_(1);
      repeat (4) bit_(1);
      if (!(W || I)) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] frame %0d not back to wait", frameNo);
      if (!sawS)  $fatal(1, "FAIL: [REQ_START_DETECTION] frame %0d RxStart never seen", frameNo);
      if (!sawSH) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] frame %0d RxShift never seen", frameNo);
      if (pe && !sawP) $fatal(1, "FAIL: [REQ_PARITY] frame %0d RxParity never seen", frameNo);
      if (cnt > 1) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] frame %0d multiple WE", frameNo);
      if (!expErr) begin
        // RxError is not checked directly on good frames; error bit in RD is
        if (cnt != 1) $fatal(1, "FAIL: [REQ_STOP_BITS] frame %0d valid frame: no WE pulse", frameNo);
        if (!dmatch(l, dat, last)) $fatal(1, "FAIL: [REQ_DATA_RECEPTION] frame %0d data mismatch RD=%h", frameNo, last);
        if (last[8] !== 1'b0) $fatal(1, "FAIL: [REQ_PARITY] frame %0d unexpected error bit set", frameNo);
      end else begin
        if (!sawE) $fatal(1, "FAIL: [REQ_ERROR_RECOVERY] frame %0d RxError never seen", frameNo);
        if (cnt == 1 && last[8] !== 1'b1)
          $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] frame %0d error bit not set with WE", frameNo);
      end
    end
  endtask

  integer k, pm;
  initial begin
    repeat (8) @(negedge Clk);
    if (WE !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] WE_RHR during reset");
    RxD = 1; Rst = 0;
    repeat (8) @(negedge Clk);
    if (!(W || I)) $fatal(1, "FAIL: [REQ_RESET] not waiting after reset");
    frame(1,0,0,0,8'hA5,0,0,0);
    frame(1,0,0,0,8'h00,0,0,0);
    frame(1,0,0,0,8'hFF,0,0,0);
    frame(1,0,0,0,8'h96,0,0,0);
    frame(0,0,0,0,8'h55,0,0,0);
    frame(0,0,0,0,8'h2A,0,0,0);
    frame(0,0,0,0,8'h7F,0,0,0);
    for (pm = 0; pm < 4; pm = pm + 1) begin
      frame(1,0,1,pm[1:0],8'h3C,0,0,0);
      frame(1,0,1,pm[1:0],8'h07,0,0,0);
      frame(0,0,1,pm[1:0],8'h5B,0,0,0);
      frame(1,0,1,pm[1:0],8'h3C,1,0,1);
      frame(0,0,1,pm[1:0],8'h5B,1,0,1);
    end
    frame(1,1,0,0,8'h96,0,0,0);
    frame(1,1,1,2'b01,8'h96,0,0,0);
    frame(1,0,0,0,8'hC3,0,1,1);
    frame(1,0,0,0,8'hC3,0,0,0);
    frame(1,1,0,0,8'hC3,0,1,1);
    frame(1,0,1,2'b00,8'h81,0,1,1);
    frame(1,0,1,2'b00,8'h81,0,0,0);
    for (k = 0; k < 4; k = k + 1) frame(1,0,0,k[1:0],8'hE1,0,0,0);
    // reset mid-frame
    Len = 1; NumStop = 0; ParEn = 0; Par = 0;
    bit_(0); bit_(1); bit_(0);
    @(negedge Clk);
    Rst = 1; repeat (4) @(negedge Clk);
    if (WE !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] WE_RHR set in reset");
    Rst = 0; RxD = 1; repeat (80) @(negedge Clk);
    if (!(W || I)) $fatal(1, "FAIL: [REQ_RESET] not waiting after mid-frame reset");
    frame(1,0,0,0,8'h69,0,0,0);
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
