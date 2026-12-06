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

  function [6:0] st;
    input dummy;
    begin
      st = {RxWait,RxIdle,RxStart,RxShift,RxParity,RxStop,RxError};
    end
  endfunction

  task fail(input [255:0] m);
    $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] %0s", m);
  endtask

  // one clock cycle with CE value set at negedge
  task tick(input en);
    begin
      @(negedge Clk);
      CE_16x = en;
    end
  endtask

  // Trace: state change log vs CE count
  integer tr_cnt [0:63];
  reg [6:0] tr_st [0:63];
  integer tr_n;

  // Run a frame of nce CE pulses with given gap; log state changes by CE count
  task run_trace(input integer gap, input integer nce, input [7:0] d);
    integer c, g, bitn;
    reg [6:0] prev;
    begin
      // return to idle
      RxD = 1;
      tick(0);
      repeat (40) tick(1);
      tick(0); tick(0);
      tr_n = 0;
      prev = 7'bx;
      #2; prev = st(0);
      RxD = 0; // start edge
      for (c = 0; c < nce; c = c + 1) begin
        bitn = (c / 16) - 1;
        if (c >= 16 && bitn < 8) RxD = d[bitn];
        else if (c >= 16) RxD = 1;
        tick(1);
        #2;
        // state after the pulse is registered at the following edge; sample next cycle
        for (g = 0; g < gap; g = g + 1) tick(0);
        tick(0);
        #2;
        if (st(0) !== prev && tr_n < 64) begin
          tr_cnt[tr_n] = c; tr_st[tr_n] = st(0); tr_n = tr_n + 1;
          prev = st(0);
        end
      end
      tick(0); tick(0);
    end
  endtask

  integer j, i, n0;
  integer cnt0 [0:63];
  reg [6:0] st_a [0:63];
  reg [6:0] s0;
  reg [6:0] sx;
  reg we_seen;

  initial begin
    tr_n = 0;
    repeat (3) tick(0);
    Rst = 1; repeat (3) tick(1);
    tick(0); Rst = 0; RxD = 1;
    repeat (40) tick(1);
    tick(0); tick(0);
    #2;
    if (!(RxWait || RxIdle)) fail("not waiting after reset");

    // sampling disabled: RxD toggles, no CE, state frozen
    s0 = st(0);
    for (j = 0; j < 300; j = j + 1) begin
      tick(0);
      RxD = (j < 100) ? 1'b0 : j[0];
      #2;
      if (st(0) !== s0) fail("state changed without CE_16x");
      if (WE_RHR) fail("WE_RHR without CE_16x");
    end
    RxD = 1;
    repeat (40) tick(1);
    tick(0); tick(0);

    // sampling enabled: FSM leaves wait/idle after start bit with CE
    tick(0); #2;
    s0 = st(0);
    RxD = 0;
    for (j = 0; j < 20; j = j + 1) tick(1);
    tick(0); #2;
    if (st(0) === s0) fail("FSM did not advance with CE_16x");
    if (!(RxStart || RxShift)) fail("start/shift not entered with CE_16x");

    // terminal count: frozen during CE stall mid-frame
    s0 = st(0);
    for (j = 0; j < 60; j = j + 1) begin
      tick(0); #2;
      if (st(0) !== s0) fail("state moved during CE stall");
    end

    // trace comparison: back-to-back CE vs gapped CE
    run_trace(0, 200, 8'hA5);
    n0 = tr_n;
    for (i = 0; i < n0; i = i + 1) begin cnt0[i] = tr_cnt[i]; st_a[i] = tr_st[i]; end
    if (n0 < 2) fail("too few FSM transitions observed with CE_16x");

    run_trace(2, 200, 8'hA5);
    if (tr_n !== n0) fail("transition count differs with gapped CE");
    for (i = 0; i < n0; i = i + 1) begin
      if (tr_cnt[i] !== cnt0[i]) fail("terminal count CE position differs with gaps");
      if (tr_st[i] !== st_a[i]) fail("state sequence differs with gaps");
    end

    run_trace(1, 200, 8'hA5);
    if (tr_n !== n0) fail("transition count differs with 1-gap CE");
    for (i = 0; i < n0; i = i + 1)
      if (tr_cnt[i] !== cnt0[i]) fail("terminal count position differs (1 gap)");

    // different data: transition timing identical (timing independent of data)
    run_trace(0, 200, 8'h3C);
    if (tr_n !== n0) fail("transition count depends on data");
    for (i = 0; i < n0; i = i + 1)
      if (tr_cnt[i] !== cnt0[i]) fail("transition timing depends on data");

    // WE_RHR must occur only while CE pulses are applied (never in stall)
    RxD = 1; repeat (40) tick(1); tick(0);
    RxD = 0;
    we_seen = 0;
    for (j = 0; j < 400; j = j + 1) begin
      tick(1); #2;
      if (j > 20) RxD = 1;
    end
    for (j = 0; j < 100; j = j + 1) begin
      tick(0); #2;
      if (WE_RHR && j > 3) fail("WE_RHR asserted while CE_16x stalled");
    end

    $display("PASS: [REQ_RECEIVE_TIMING]");
    $finish;
  end

  initial begin
    #80000000;
    $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] timeout");
  end
endmodule
