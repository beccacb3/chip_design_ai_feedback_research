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

  reg seen_shift=0, seen_we=0, seen_start=0, seen_stop=0;
  reg [8:0] cap_rd=0;
  always @(negedge Clk) begin
    if (RxStart) seen_start <= 1;
    if (RxShift) seen_shift <= 1;
    if (RxStop) seen_stop <= 1;
    if (WE_RHR) begin seen_we <= 1; cap_rd <= RD; end
  end

  task tick; begin @(posedge Clk); #1; end endtask

  // one bit: 16 CE pulses, each every 4 clocks
  task send_bit(input b);
    integer i, j;
    begin
      RxD = b;
      for (i=0;i<16;i=i+1) begin
        CE_16x = 1; tick; CE_16x = 0;
        for (j=0;j<3;j=j+1) tick;
      end
    end
  endtask

  task clear_seen; begin seen_shift=0; seen_we=0; seen_start=0; seen_stop=0; end endtask

  task send_frame(input [7:0] d, input integer nbits, input par_en, input pbit, input integer nstop);
    integer k;
    begin
      send_bit(0);
      for (k=0;k<nbits;k=k+1) send_bit(d[k]);
      if (par_en) send_bit(pbit);
      for (k=0;k<nstop;k=k+1) send_bit(1);
      for (k=0;k<8;k=k+1) begin CE_16x=1; tick; CE_16x=0; tick; end
      tick; tick;
    end
  endtask

  integer n;
  reg [4:0] snap;
  initial begin
    repeat(3) tick;
    Rst = 0; tick;
    RxD = 1;
    for (n=0;n<8;n=n+1) begin CE_16x=1; tick; CE_16x=0; tick; end
    if (RxStart||RxShift||RxParity||RxStop||RxError||WE_RHR)
      $fatal(1,"FAIL: [REQ_RECEIVE_TIMING] not quiescent while idle");

    // sampling disabled: no progress
    snap = {RxStart,RxShift,RxParity,RxStop,RxError};
    clear_seen;
    RxD = 0;
    for (n=0;n<200;n=n+1) tick;
    if ({RxStart,RxShift,RxParity,RxStop,RxError} !== snap || WE_RHR || seen_shift)
      $fatal(1,"FAIL: [REQ_RECEIVE_TIMING] FSM advanced with CE_16x low");
    RxD = 1;
    for (n=0;n<8;n=n+1) begin CE_16x=1; tick; CE_16x=0; tick; end
    repeat(20) tick;

    // enabled: 8N1 frames
    clear_seen;
    send_frame(8'hA5,8,0,0,1);
    if (!seen_shift) $fatal(1,"FAIL: [REQ_RECEIVE_TIMING] RxShift never seen");
    if (!seen_we) $fatal(1,"FAIL: [REQ_RECEIVE_TIMING] WE_RHR not pulsed");
    if (cap_rd[7:0] !== 8'hA5) $fatal(1,"FAIL: [REQ_RECEIVE_TIMING] wrong data %h", cap_rd);

    clear_seen;
    send_frame(8'h3C,8,0,0,1);
    if (!seen_we || cap_rd[7:0] !== 8'h3C)
      $fatal(1,"FAIL: [REQ_RECEIVE_TIMING] second frame wrong %h", cap_rd);

    // 7 bit, parity (odd), 2 stop: data 7'h45 has 3 ones -> odd parity bit 0
    Len=0; ParEn=1; Par=2'b00; NumStop=1;
    clear_seen;
    send_frame(8'h45,7,1,1'b0,2);
    if (!seen_shift) $fatal(1,"FAIL: [REQ_RECEIVE_TIMING] no shift in 7-bit frame");
    if (!seen_we) $fatal(1,"FAIL: [REQ_RECEIVE_TIMING] no WE_RHR in 7-bit frame");

    $display("PASS: [REQ_RECEIVE_TIMING]");
    $finish;
  end
endmodule
