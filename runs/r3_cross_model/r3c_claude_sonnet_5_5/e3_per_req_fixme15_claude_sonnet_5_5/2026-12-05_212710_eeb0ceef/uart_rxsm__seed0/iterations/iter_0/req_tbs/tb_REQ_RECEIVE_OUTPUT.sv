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

  integer cnt=0, errseen=0;
  reg [8:0] lastRD;
  integer d=0;
  always @(posedge Clk) begin
    d <= d+1;
    CE_16x <= ((d%4)==0);
  end

  always @(posedge Clk) if (!Rst) begin
    if (WE_RHR === 1'b1) begin cnt = cnt+1; lastRD = RD; end
    if (RxError === 1'b1) errseen = 1;
  end

  task bit_out(input b);
    integer i;
    begin
      RxD = b;
      for (i=0;i<16*4;i=i+1) @(posedge Clk);
      #1;
    end
  endtask

  task frame(input [7:0] data, input len, input pen, input [1:0] par,
             input badpar, input badstop);
    integer i, nb;
    reg p;
    begin
      Len=len; ParEn=pen; Par=par;
      nb = len ? 8 : 7;
      cnt=0; errseen=0;
      p = len ? ^data : ^(data & 8'h7F);
      if (par==2'b00) p = ~p;
      else if (par==2'b10) p = 1;
      else if (par==2'b11) p = 0;
      if (badpar) p = ~p;
      bit_out(0);
      for (i=0;i<nb;i=i+1) bit_out(data[i]);
      if (pen) bit_out(p);
      bit_out(badstop ? 1'b0 : 1'b1);
      RxD = 1;
      repeat (16*4*3) @(posedge Clk);
      #1;
      if (!badpar && !badstop) begin
        if (cnt != 1) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] expected one WE_RHR pulse, got %0d", cnt);
        if (lastRD[8] !== 1'b0) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] error bit set on good frame");
        if (len) begin
          if (lastRD[7:0] !== data) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] RD data mismatch %h vs %h", lastRD[7:0], data);
        end else begin
          if (lastRD[6:0] !== data[6:0]) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] RD data mismatch 7bit");
        end
      end else begin
        if (cnt > 0) begin
          if (lastRD[8] !== 1'b1) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] error bit not set in RD on bad frame");
        end else if (!errseen)
          $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] bad frame gave neither output nor error");
      end
    end
  endtask

  initial begin
    repeat (4) @(posedge Clk);
    #1 Rst = 0;
    // output_disabled: idle line, no write enable
    cnt=0;
    repeat (16*4*20) @(posedge Clk);
    #1;
    if (cnt != 0) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR asserted while idle");
    // valid_output_zero
    frame(8'h00,1,0,0,0,0);
    // valid_output_nonzero
    frame(8'hA5,1,0,0,0,0);
    frame(8'h3C,1,0,0,0,0);
    frame(8'hFF,1,0,0,0,0);
    // 7-bit
    frame(8'h55,0,0,0,0,0);
    // parity good
    frame(8'h96,1,1,2'b01,0,0);
    frame(8'h96,1,1,2'b00,0,0);
    // two stop bits
    NumStop = 1;
    frame(8'h5A,1,0,0,0,0);
    NumStop = 0;
    // error_output_enabled
    frame(8'hA5,1,1,2'b01,1,0);
    frame(8'h42,1,1,2'b00,1,0);
    frame(8'h81,1,0,0,0,1);
    // recovery after error
    frame(8'hC3,1,0,0,0,0);
    // idle again: no spurious output
    cnt=0;
    repeat (16*4*20) @(posedge Clk);
    #1;
    if (cnt != 0) $fatal(1, "FAIL: [REQ_RECEIVE_OUTPUT] WE_RHR asserted while idle after frames");
    $display("PASS: [REQ_RECEIVE_OUTPUT]");
    $finish;
  end
endmodule
