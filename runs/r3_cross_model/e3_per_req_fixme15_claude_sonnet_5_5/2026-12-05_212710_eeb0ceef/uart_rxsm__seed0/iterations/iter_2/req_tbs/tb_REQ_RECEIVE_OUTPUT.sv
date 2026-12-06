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

  // CE_16x pulse every 4 clocks; RxD changes are aligned to this phase
  integer d=0;
  always @(posedge Clk) begin
    d <= d+1;
    CE_16x <= ((d%4)==0);
  end

  integer cnt=0, errseen=0;
  reg [8:0] lastRD = 9'h0;
  always @(posedge Clk) if (!Rst) begin
    if (WE_RHR === 1'b1) begin cnt = cnt+1; lastRD = RD; end
    if (RxError === 1'b1) errseen = 1;
  end

  // one bit = 16 CE ticks = 64 clocks
  task bit_out(input b);
    integer i;
    begin
      RxD = b;
      for (i=0;i<64;i=i+1) @(posedge Clk);
      #1;
    end
  endtask

  task frame(input [7:0] data, input len, input pen, input [1:0] par,
             input badpar, input badstop);
    integer i, nb;
    reg p;
    reg [7:0] dm;
    begin
      Len=len; ParEn=pen; Par=par;
      nb = len ? 8 : 7;
      dm = len ? data : (data & 8'h7F);
      cnt=0; errseen=0; lastRD = 9'h0;
      p = ^dm;
      if (par==2'b00) p = ~p;
      else if (par==2'b10) p = 1;
      else if (par==2'b11) p = 0;
      if (badpar) p = ~p;
      bit_out(0);
      for (i=0;i<nb;i=i+1) bit_out(data[i]);
      if (pen) bit_out(p);
      bit_out(badstop ? 1'b0 : 1'b1);
      if (NumStop) bit_out(badstop ? 1'b0 : 1'b1);
      RxD = 1;
      repeat (64*3) @(posedge Clk);
      #1;
      if (!badpar && !badstop) begin
        if (cnt != 1) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] expected one WE_RHR pulse, got %0d (data %h)", cnt, data);
        if (!pen && lastRD[8] !== 1'b0) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] error bit set on good frame %h", data);
        // low 7 data bits are checked strictly in both length modes
        if (lastRD[6:0] !== data[6:0]) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] RD data mismatch %h vs %h", lastRD[6:0], data[6:0]);
      end else begin
        if (cnt > 0) begin
          if (lastRD[8] !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] error bit not set in RD on bad frame %h", data);
        end else if (!errseen)
          $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] bad frame gave neither output nor error");
      end
    end
  endtask

  initial begin
    repeat (4) @(posedge Clk);
    #1 Rst = 0;
    // output_disabled: idle line
    cnt=0;
    repeat (64*20) @(posedge Clk);
    #1;
    if (cnt != 0) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR asserted while idle");
    // valid_output_zero / nonzero
    frame(8'h00,1,0,0,0,0);
    frame(8'hA5,1,0,0,0,0);
    frame(8'h3C,1,0,0,0,0);
    frame(8'h7F,1,0,0,0,0);
    frame(8'h55,0,0,0,0,0);
    frame(8'h2A,0,0,0,0,0);
    // parity good (bit7 = 0)
    frame(8'h16,1,1,2'b01,0,0);
    frame(8'h16,1,1,2'b00,0,0);
    frame(8'h00,1,1,2'b01,0,0);
    // two stop bits
    NumStop = 1;
    frame(8'h5A,1,0,0,0,0);
    NumStop = 0;
    // error_output_enabled
    frame(8'h25,1,1,2'b01,1,0);
    frame(8'h42,1,1,2'b00,1,0);
    frame(8'h01,1,0,0,0,1);
    // recovery
    frame(8'h43,1,0,0,0,0);
    cnt=0;
    repeat (64*20) @(posedge Clk);
    #1;
    if (cnt != 0) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR asserted while idle after frames");
    $display("PASS: [REQ_RECEIVE_OUTPUT]");
    $finish;
  end
endmodule
