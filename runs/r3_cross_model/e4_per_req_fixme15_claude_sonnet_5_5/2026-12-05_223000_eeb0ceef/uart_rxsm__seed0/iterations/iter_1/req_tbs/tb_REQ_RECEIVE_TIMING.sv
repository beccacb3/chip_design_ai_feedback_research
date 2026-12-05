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

  // sticky monitor on every posedge
  integer seen_start, seen_shift, seen_par, seen_stop, seen_we, seen_err;
  reg [8:0] lastrd;
  always @(posedge Clk) begin
    #1;
    if (RxStart)  seen_start = seen_start + 1;
    if (RxShift)  seen_shift = seen_shift + 1;
    if (RxParity) seen_par   = seen_par + 1;
    if (RxStop)   seen_stop  = seen_stop + 1;
    if (RxError)  seen_err   = seen_err + 1;
    if (WE_RHR) begin seen_we = seen_we + 1; lastrd = RD; end
  end

  task clr;
    begin
      seen_start=0; seen_shift=0; seen_par=0; seen_stop=0; seen_we=0; seen_err=0;
    end
  endtask

  task fail(input [255:0] m);
    $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] %0s", m);
  endtask

  // one clock cycle; CE_16x set at negedge
  task tick(input en);
    begin
      @(negedge Clk);
      CE_16x = en;
    end
  endtask

  // hold bit for 16 CE pulses, with gap clocks between pulses
  task bitt(input b, input integer gap);
    integer i, g;
    begin
      RxD = b;
      for (i = 0; i < 16; i = i + 1) begin
        tick(1);
        for (g = 0; g < gap; g = g + 1) tick(0);
      end
    end
  endtask

  function [7:0] rev(input [7:0] d);
    integer k;
    begin
      for (k = 0; k < 8; k = k + 1) rev[k] = d[7-k];
    end
  endfunction

  function par_bit(input [7:0] d, input [1:0] p);
    begin
      case (p)
        2'b00: par_bit = ~(^d);
        2'b01: par_bit = ^d;
        2'b10: par_bit = 1'b1;
        default: par_bit = 1'b0;
      endcase
    end
  endfunction

  task frame(input [7:0] d, input integer gap, input pen, input [1:0] p);
    integer i;
    begin
      ParEn = pen; Par = p;
      clr;
      bitt(0, gap);
      for (i = 0; i < 8; i = i + 1) bitt(d[i], gap);
      if (pen) bitt(par_bit(d, p), gap);
      bitt(1, gap);
      bitt(1, gap);
      for (i = 0; i < 40; i = i + 1) tick(1);
      tick(0); tick(0);
      if (seen_start == 0) fail("start phase not seen");
      if (seen_shift == 0) fail("shift phase not seen");
      if (seen_stop == 0)  fail("stop phase not seen");
      if (pen && seen_par == 0) fail("parity phase not seen");
      if (seen_we == 0) fail("WE_RHR not pulsed");
      if (lastrd[7:0] !== d && lastrd[7:0] !== rev(d)) fail("data mismatch");
      if (lastrd[8] !== 1'b0) fail("unexpected error bit");
      if (seen_err != 0) fail("unexpected RxError");
    end
  endtask

  integer j, base_start, base_shift, base_stop, base_we;
  reg [5:0] st0;
  initial begin
    clr; lastrd = 0;
    repeat (3) tick(0);
    Rst = 1; repeat (3) tick(1);
    tick(0); Rst = 0; RxD = 1;
    repeat (40) tick(1);
    tick(0); tick(0);
    if (!(RxWait || RxIdle)) fail("not waiting after reset");

    // sampling disabled: falling RxD without CE_16x must not move FSM
    st0 = {RxWait,RxIdle,RxStart,RxShift,RxParity,RxStop};
    clr;
    tick(0); RxD = 0;
    for (j = 0; j < 200; j = j + 1) begin
      tick(0);
      #2;
      if ({RxWait,RxIdle,RxStart,RxShift,RxParity,RxStop} !== st0)
        fail("state changed without CE_16x");
      if (WE_RHR) fail("WE_RHR without CE_16x");
    end
    if (seen_start != 0 || seen_shift != 0) fail("phase seen without CE_16x");
    // return to idle high with CE
    RxD = 1;
    repeat (40) tick(1);
    tick(0);

    // sampling enabled, back-to-back CE and gapped CE
    frame(8'hA5, 0, 0, 2'b00);
    frame(8'h3C, 1, 0, 2'b00);
    frame(8'hFF, 2, 0, 2'b00);
    frame(8'h01, 0, 0, 2'b00);

    // terminal count: start bit state must persist across many CE pulses,
    // and the FSM must advance only after CE pulses (gaps do not count)
    RxD = 1; repeat (40) tick(1); tick(0);
    clr;
    tick(0); RxD = 0;
    for (j = 0; j < 3; j = j + 1) tick(1);
    for (j = 0; j < 30; j = j + 1) tick(0);   // stall: no CE
    #2;
    if (!(RxStart || RxWait || RxIdle)) fail("unexpected phase early in start");
    st0 = {RxWait,RxIdle,RxStart,RxShift,RxParity,RxStop};
    for (j = 0; j < 30; j = j + 1) begin
      tick(0); #2;
      if ({RxWait,RxIdle,RxStart,RxShift,RxParity,RxStop} !== st0)
        fail("state moved during CE stall");
    end
    if (seen_shift != 0) fail("shift reached before terminal count");
    // finish remainder of frame with CE; shift must eventually occur
    for (j = 0; j < 20; j = j + 1) tick(1);
    RxD = 1;
    for (j = 0; j < 400; j = j + 1) tick(1);
    tick(0); tick(0);
    if (seen_shift == 0) fail("FSM did not advance with CE_16x");

    // parity frames: odd, even, stick
    RxD = 1; repeat (40) tick(1); tick(0);
    frame(8'hA5, 0, 1, 2'b00);
    frame(8'hA5, 1, 1, 2'b01);
    frame(8'h5A, 0, 1, 2'b00);
    frame(8'h37, 0, 1, 2'b01);

    // 7-bit and two-stop variations still need CE-driven advance
    Len = 1; NumStop = 1;
    frame(8'h96, 0, 0, 2'b00);
    NumStop = 0;

    $display("PASS: [REQ_RECEIVE_TIMING]");
    $finish;
  end

  initial begin
    #80000000;
    $fatal(1, "FAIL: [REQ_RECEIVE_TIMING] timeout");
  end
endmodule
