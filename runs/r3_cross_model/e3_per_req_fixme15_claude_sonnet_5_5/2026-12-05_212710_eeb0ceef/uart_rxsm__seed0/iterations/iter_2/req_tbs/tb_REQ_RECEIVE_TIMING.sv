module tb_REQ_RECEIVE_TIMING;
  reg Rst=1, Clk=0, CE_16x=0, Len=1, NumStop=0, ParEn=0;
  reg [1:0] Par=0;
  reg RxD=1;
  wire [8:0] RD;
  wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;

  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE_16x),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE_RHR),.RxWait(RxWait),
    .RxIdle(RxIdle),.RxStart(RxStart),.RxShift(RxShift),.RxParity(RxParity),
    .RxStop(RxStop),.RxError(RxError));

  always #5 Clk = ~Clk;

  reg seen_shift=0, seen_start=0, seen_stop=0, seen_par=0;
  integer we_cnt=0;
  reg prev_we=0;
  reg [8:0] cap_rd=0;

  // Monitor at negedge; capture RD on rising edge of WE_RHR only
  always @(negedge Clk) begin
    if (RxStart)  seen_start = 1;
    if (RxShift)  seen_shift = 1;
    if (RxStop)   seen_stop  = 1;
    if (RxParity) seen_par   = 1;
    if (WE_RHR && !prev_we) begin we_cnt = we_cnt + 1; cap_rd = RD; end
    prev_we = WE_RHR;
  end

  task tick; begin @(posedge Clk); #1; end endtask

  // n CE_16x pulses (one per 4 clocks), RxD held at b
  task send_ticks(input b, input integer n);
    integer i;
    begin
      RxD = b;
      for (i=0;i<n;i=i+1) begin
        CE_16x = 1; tick; CE_16x = 0;
        tick; tick; tick;
      end
    end
  endtask

  task clear_seen;
    begin seen_shift=0; seen_start=0; seen_stop=0; seen_par=0; we_cnt=0; end
  endtask

  // Standard timing: 16 CE ticks per bit, including start bit
  task send_frame(input [7:0] d, input integer nbits, input par_en,
                  input pbit, input integer nstop);
    integer k;
    begin
      send_ticks(0, 16);
      for (k=0;k<nbits;k=k+1) send_ticks(d[k], 16);
      if (par_en) send_ticks(pbit, 16);
      for (k=0;k<nstop;k=k+1) send_ticks(1, 16);
      send_ticks(1, 40);
      repeat(4) tick;
    end
  endtask

  function [7:0] rev8(input [7:0] d);
    integer j;
    begin
      for (j=0;j<8;j=j+1) rev8[j] = d[7-j];
    end
  endfunction

  task check_8bit(input [7:0] d);
    begin
      if (!seen_start) $fatal(1,"FAIL: [REQ_RECEIVE_TIMING] RxStart never seen");
      if (!seen_shift) $fatal(1,"FAIL: [REQ_RECEIVE_TIMING] RxShift never seen");
      if (!seen_stop)  $fatal(1,"FAIL: [REQ_RECEIVE_TIMING] RxStop never seen");
      if (we_cnt != 1) $fatal(1,"FAIL: [REQ_RECEIVE_TIMING] WE_RHR pulse count %0d", we_cnt);
      if (cap_rd[7:0] !== d && cap_rd[7:0] !== rev8(d))
        $fatal(1,"FAIL: [REQ_RECEIVE_TIMING] wrong data %h exp %h", cap_rd, d);
    end
  endtask

  integer n;
  reg [4:0] snap;
  initial begin
    repeat(3) tick;
    Rst = 0; tick;
    RxD = 1;
    send_ticks(1, 40);
    if (RxStart||RxShift||RxParity||RxStop||RxError||WE_RHR)
      $fatal(1,"FAIL: [REQ_RECEIVE_TIMING] not quiescent while idle");

    // sampling disabled: RxD low but no CE_16x -> no FSM progress
    snap = {RxStart,RxShift,RxParity,RxStop,RxError};
    clear_seen;
    RxD = 0;
    for (n=0;n<200;n=n+1) tick;
    if ({RxStart,RxShift,RxParity,RxStop,RxError} !== snap || WE_RHR || seen_shift || we_cnt!=0 || seen_start)
      $fatal(1,"FAIL: [REQ_RECEIVE_TIMING] FSM advanced with CE_16x low");
    // return line high and resync with CE ticks
    RxD = 1;
    send_ticks(1, 60);
    repeat(4) tick;

    // enabled: 8N1 frames
    clear_seen;
    send_frame(8'hA5,8,0,0,1);
    check_8bit(8'hA5);

    clear_seen;
    send_frame(8'h4B,8,0,0,1);
    check_8bit(8'h4B);

    clear_seen;
    send_frame(8'h96,8,0,0,1);
    check_8bit(8'h96);

    // CE gated mid-frame: hold CE low, state must not change
    clear_seen;
    send_ticks(0, 16);
    send_ticks(1, 4);
    snap = {RxStart,RxShift,RxParity,RxStop,RxError};
    RxD = 0;
    for (n=0;n<100;n=n+1) tick;
    if ({RxStart,RxShift,RxParity,RxStop,RxError} !== snap || we_cnt!=0)
      $fatal(1,"FAIL: [REQ_RECEIVE_TIMING] FSM advanced mid-frame with CE_16x low");
    RxD = 1;
    send_ticks(1, 200);
    repeat(4) tick;

    // 7 bit, odd parity, 2 stop: 7'h45 has 3 ones -> parity bit 0
    Len=0; ParEn=1; Par=2'b00; NumStop=1;
    clear_seen;
    send_frame(8'h45,7,1,1'b0,2);
    if (!seen_shift) $fatal(1,"FAIL: [REQ_RECEIVE_TIMING] no shift in 7-bit frame");
    if (!seen_par)   $fatal(1,"FAIL: [REQ_RECEIVE_TIMING] no parity state in 7-bit frame");
    if (we_cnt < 1)  $fatal(1,"FAIL: [REQ_RECEIVE_TIMING] no WE_RHR in 7-bit frame");

    $display("PASS: [REQ_RECEIVE_TIMING]");
    $finish;
  end
endmodule
