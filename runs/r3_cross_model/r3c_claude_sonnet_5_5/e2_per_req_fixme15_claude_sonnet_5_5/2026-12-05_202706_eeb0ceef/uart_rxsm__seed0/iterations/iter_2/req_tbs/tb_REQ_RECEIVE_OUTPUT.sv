module tb_REQ_RECEIVE_OUTPUT;
  reg Rst=1, Clk=0, CE_16x=0, Len=1, NumStop=0, ParEn=0, RxD=1;
  reg [1:0] Par=0;
  wire [8:0] RD;
  wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;

  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE_16x),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE_RHR),.RxWait(RxWait),
    .RxIdle(RxIdle),.RxStart(RxStart),.RxShift(RxShift),.RxParity(RxParity),
    .RxStop(RxStop),.RxError(RxError));

  always #5 Clk=~Clk;

  integer we_cnt; reg [8:0] rd_cap; reg err_seen; reg we_prev; reg unstable;
  reg [1:0] tickcnt;

  // Monitor
  always @(posedge Clk) begin
    if (WE_RHR === 1'b1 && we_prev !== 1'b1) begin
      we_cnt = we_cnt + 1;
      rd_cap = RD;
    end else if (WE_RHR === 1'b1 && RD !== rd_cap) unstable = 1;
    we_prev = (WE_RHR === 1'b1);
    if (RxError === 1'b1) err_seen = 1;
    if (WE_RHR === 1'b1 && RD[8] === 1'b1) err_seen = 1;
  end

  // CE_16x: one pulse every 4 clocks
  always @(posedge Clk) begin
    if (Rst) tickcnt <= 0; else tickcnt <= tickcnt + 1;
    CE_16x <= (tickcnt == 2'b00);
  end
  initial begin we_prev = 0; unstable = 0; tickcnt = 0; end

  function [7:0] rev8(input [7:0] d);
    integer i;
    begin for (i=0;i<8;i=i+1) rev8[i] = d[7-i]; end
  endfunction

  // wait for one CE_16x tick, then move to negedge
  task wait_tick;
    begin
      @(posedge Clk);
      while (CE_16x !== 1'b1) @(posedge Clk);
      @(negedge Clk);
    end
  endtask

  task bit16(input b);
    integer k;
    begin
      RxD = b;
      for (k=0;k<16;k=k+1) wait_tick;
    end
  endtask

  task send(input [7:0] d, input par_bit_en, input pbit, input stopbit);
    integer i;
    begin
      bit16(0);
      for (i=0;i<8;i=i+1) bit16(d[i]);
      if (par_bit_en) bit16(pbit);
      bit16(stopbit);
      if (NumStop) bit16(stopbit);
      bit16(1);
      bit16(1);
      repeat (60) @(negedge Clk);
    end
  endtask

  task clr; begin we_cnt=0; err_seen=0; rd_cap=0; unstable=0; end endtask

  task good(input [7:0] d);
    begin
      clr; send(d,0,0,1);
      if (we_cnt != 1) $fatal(1,"FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR pulses=%0d for %h", we_cnt, d);
      if (unstable) $fatal(1,"FAIL: [REQ_RECEIVE_OUTPUT] RD changed while WE_RHR high for %h", d);
      if (rd_cap[8] !== 1'b0) $fatal(1,"FAIL: [REQ_RECEIVE_OUTPUT] error bit set on valid frame %h (RD=%h)", d, rd_cap);
      if (rd_cap[7:0] !== d && rd_cap[7:0] !== rev8(d))
        $fatal(1,"FAIL: [REQ_RECEIVE_OUTPUT] RD data %h expected %h", rd_cap[7:0], d);
    end
  endtask

  integer j;
  reg [7:0] pats [0:5];
  initial begin
    pats[0]=8'h00; pats[1]=8'hFF; pats[2]=8'h81; pats[3]=8'hA5; pats[4]=8'h3C; pats[5]=8'h5A;
    we_cnt=0; err_seen=0; rd_cap=0;
    repeat (8) @(negedge Clk);
    Rst=0;
    // output_disabled: idle
    repeat (200) @(negedge Clk);
    if (we_cnt != 0) $fatal(1,"FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR asserted while idle");
    Rst=1; repeat (8) @(negedge Clk);
    if (WE_RHR !== 1'b0) $fatal(1,"FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR high in reset");
    Rst=0;
    for (j=0;j<4;j=j+1) bit16(1);
    // valid frames (zero and nonzero data)
    for (j=0;j<6;j=j+1) good(pats[j]);
    repeat (20) @(negedge Clk);
    if (WE_RHR !== 1'b0) $fatal(1,"FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR stuck high");
    // no output mid-frame
    clr;
    bit16(0); bit16(1); bit16(0); bit16(1);
    if (we_cnt != 0) $fatal(1,"FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR asserted mid-frame");
    for (j=0;j<10;j=j+1) bit16(1);
    repeat (100) @(negedge Clk);
    // parity enabled, valid frame (even parity, A5 -> 0)
    ParEn=1; Par=2'b01;
    for (j=0;j<3;j=j+1) bit16(1);
    clr; send(8'hA5,1,1'b0,1);
    if (we_cnt < 1 || rd_cap[8] !== 1'b0)
      $fatal(1,"FAIL: [REQ_RECEIVE_OUTPUT] valid parity frame output wrong");
    // parity error
    clr; send(8'hA5,1,1'b1,1);
    if (!err_seen) $fatal(1,"FAIL: [REQ_RECEIVE_OUTPUT] parity error not reported");
    if (we_cnt > 0 && rd_cap[8] !== 1'b1)
      $fatal(1,"FAIL: [REQ_RECEIVE_OUTPUT] RD error bit not set on parity error");
    // framing error
    ParEn=0;
    for (j=0;j<3;j=j+1) bit16(1);
    clr; send(8'h3C,0,0,0);
    if (!err_seen) $fatal(1,"FAIL: [REQ_RECEIVE_OUTPUT] framing error not reported");
    if (we_cnt > 0 && rd_cap[8] !== 1'b1)
      $fatal(1,"FAIL: [REQ_RECEIVE_OUTPUT] RD error bit not set on framing error");
    // recovery
    RxD=1; for (j=0;j<6;j=j+1) bit16(1);
    good(8'hA5);
    $display("PASS: [REQ_RECEIVE_OUTPUT]");
    $finish;
  end

  initial begin
    #200000000;
    $fatal(1,"FAIL: [REQ_RECEIVE_OUTPUT] timeout");
  end
endmodule
