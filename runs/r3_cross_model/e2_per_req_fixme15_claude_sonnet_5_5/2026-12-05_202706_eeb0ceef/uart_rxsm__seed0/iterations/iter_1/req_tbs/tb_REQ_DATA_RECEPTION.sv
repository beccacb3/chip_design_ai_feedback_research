module tb_REQ_DATA_RECEPTION;
  reg Rst = 1, Clk = 0, CE_16x = 0, Len = 1, NumStop = 0, ParEn = 0;
  reg [1:0] Par = 0;
  reg RxD = 1;
  wire [8:0] RD;
  wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;

  UART_RXSM dut(.Rst(Rst), .Clk(Clk), .CE_16x(CE_16x), .Len(Len), .NumStop(NumStop),
                .ParEn(ParEn), .Par(Par), .RxD(RxD), .RD(RD), .WE_RHR(WE_RHR),
                .RxWait(RxWait), .RxIdle(RxIdle), .RxStart(RxStart), .RxShift(RxShift),
                .RxParity(RxParity), .RxStop(RxStop), .RxError(RxError));

  always #5 Clk = ~Clk;

  // CE_16x pulse every 4 clocks, driven on negedge
  integer cc = 0;
  always @(negedge Clk) begin
    cc <= cc + 1;
    CE_16x <= (cc % 4 == 0);
  end

  // Monitor WE_RHR on negedge (outputs settled)
  integer we_cnt = 0;
  reg [8:0] got_rd = 9'h0;
  reg       got_err = 1'b0;
  always @(negedge Clk) begin
    if (WE_RHR === 1'b1) begin
      we_cnt = we_cnt + 1;
      got_rd = RD;
      got_err = RxError;
    end
  end

  // One bit = 64 clocks = 16 CE ticks; RxD changes at fixed phase after CE
  task bit_time(input b);
    begin
      RxD = b;
      repeat (64) @(negedge Clk);
    end
  endtask

  task idle_bits(input integer n);
    integer j;
    begin
      for (j = 0; j < n; j = j + 1) bit_time(1'b1);
    end
  endtask

  task send(input l, input [7:0] d);
    integer i, nb;
    reg [6:0] exp7;
    begin
      Len = l;
      nb = l ? 8 : 7;
      // align to phase right after a CE_16x pulse
      @(negedge Clk);
      while (cc % 4 != 1) @(negedge Clk);
      idle_bits(3);
      we_cnt = 0;
      bit_time(1'b0);
      for (i = 0; i < nb; i = i + 1) bit_time(d[i]);
      bit_time(1'b1);
      idle_bits(4);
      if (we_cnt < 1)
        $fatal(1, "FAIL: [REQ_DATA_RECEPTION] no WE_RHR for Len=%0d data=%h", l, d);
      if (we_cnt > 1)
        $fatal(1, "FAIL: [REQ_DATA_RECEPTION] multiple WE_RHR for Len=%0d data=%h", l, d);
      if (l) begin
        if (got_rd[7:0] !== d)
          $fatal(1, "FAIL: [REQ_DATA_RECEPTION] 8-bit data mismatch exp %h got %h", d, got_rd[7:0]);
      end else begin
        exp7 = d[6:0];
        if (!(got_rd[6:0] === exp7 || got_rd[7:1] === exp7))
          $fatal(1, "FAIL: [REQ_DATA_RECEPTION] 7-bit data mismatch exp %h got %h", exp7, got_rd[7:0]);
      end
      if (got_rd[8] !== 1'b0)
        $fatal(1, "FAIL: [REQ_DATA_RECEPTION] error bit set on clean frame Len=%0d data=%h", l, d);
    end
  endtask

  integer k, w;
  reg [7:0] pats [0:7];
  initial begin
    pats[0] = 8'h00; pats[1] = 8'hFF; pats[2] = 8'h55; pats[3] = 8'hAA;
    pats[4] = 8'h01; pats[5] = 8'h80; pats[6] = 8'h40; pats[7] = 8'hA5;
    repeat (8) @(negedge Clk);
    Rst = 0;
    repeat (8) @(negedge Clk);
    // wait for receiver to be waiting/idle
    w = 0;
    while (!(RxWait === 1'b1 || RxIdle === 1'b1) && w < 2000) begin
      @(negedge Clk);
      w = w + 1;
    end
    if (!(RxWait === 1'b1 || RxIdle === 1'b1))
      $fatal(1, "FAIL: [REQ_DATA_RECEPTION] receiver not waiting/idle after reset");
    // 8-bit mode
    for (k = 0; k < 8; k = k + 1) send(1'b1, pats[k]);
    // 7-bit mode
    for (k = 0; k < 8; k = k + 1) send(1'b0, pats[k]);
    // switch modes
    send(1'b1, 8'hC3);
    send(1'b0, 8'h3C);
    send(1'b1, 8'h96);
    $display("PASS: [REQ_DATA_RECEPTION]");
    $finish;
  end

  initial begin
    #100000000;
    $fatal(1, "FAIL: [REQ_DATA_RECEPTION] timeout");
  end
endmodule
