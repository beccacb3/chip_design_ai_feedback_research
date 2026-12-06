`timescale 1ns/1ps
module tb_REQ_DATA_RECEPTION;
  reg Rst=1, Clk=0, CE_16x=0, Len=0, NumStop=0, ParEn=0;
  reg [1:0] Par=0;
  reg RxD=1;
  wire [8:0] RD;
  wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;

  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE_16x),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE_RHR),.RxWait(RxWait),
    .RxIdle(RxIdle),.RxStart(RxStart),.RxShift(RxShift),.RxParity(RxParity),
    .RxStop(RxStop),.RxError(RxError));

  always #5 Clk = ~Clk;

  // CE_16x every 4 clocks, changed at negedge
  integer cecnt = 0;
  always @(negedge Clk) begin
    cecnt = (cecnt + 1) % 4;
    CE_16x <= (cecnt == 0);
  end

  integer pulses = 0;
  reg [8:0] cap = 0;
  always @(posedge Clk) if (WE_RHR === 1'b1) begin
    pulses = pulses + 1;
    cap = RD;
  end

  // One bit time = 64 clocks, driven at negedge
  task send_bit(input b);
    integer i;
    begin
      @(negedge Clk);
      RxD = b;
      for (i = 0; i < 63; i = i + 1) @(negedge Clk);
    end
  endtask

  function [7:0] rev8(input [7:0] d);
    integer k;
    begin for (k = 0; k < 8; k = k + 1) rev8[k] = d[7-k]; end
  endfunction
  function [6:0] rev7(input [6:0] d);
    integer k;
    begin for (k = 0; k < 7; k = k + 1) rev7[k] = d[6-k]; end
  endfunction

  function match(input len, input [7:0] d, input [8:0] r);
    reg [6:0] d7;
    begin
      d7 = d[6:0];
      if (len) match = (r[7:0] === d) || (r[7:0] === rev8(d));
      else match = (r[6:0] === d7) || (r[6:0] === rev7(d7)) ||
                   (r[7:1] === d7) || (r[7:1] === rev7(d7));
    end
  endfunction

  task do_frame(input len, input [7:0] d);
    integer k, nb, w, ns;
    reg [8:0] held;
    begin
      Len = len;
      for (k = 0; k < 4; k = k + 1) send_bit(1);
      nb = len ? 8 : 7;
      ns = NumStop ? 2 : 1;
      pulses = 0;
      send_bit(0);
      for (k = 0; k < nb; k = k + 1) send_bit(d[k]);
      for (k = 0; k < ns; k = k + 1) send_bit(1);
      for (w = 0; w < 6 && pulses == 0; w = w + 1) send_bit(1);
      if (pulses == 0)
        $fatal(1, "FAIL: [REQ_DATA_RECEPTION] no WE_RHR for len=%0d data=%h", len, d);
      if (pulses != 1)
        $fatal(1, "FAIL: [REQ_DATA_RECEPTION] multiple WE_RHR pulses len=%0d data=%h", len, d);
      // idle gap, then sample held RD
      for (k = 0; k < 3; k = k + 1) send_bit(1);
      held = RD;
      if (^cap === 1'bx || ^held === 1'bx)
        $fatal(1, "FAIL: [REQ_DATA_RECEPTION] RD has X len=%0d data=%h", len, d);
      if (!match(len, d, cap) && !match(len, d, held))
        $fatal(1, "FAIL: [REQ_DATA_RECEPTION] data mismatch len=%0d sent=%h RD@WE=%h RDheld=%h",
               len, d, cap, held);
      if (^RxError === 1'bx)
        $fatal(1, "FAIL: [REQ_DATA_RECEPTION] RxError is X len=%0d data=%h", len, d);
    end
  endtask

  integer l, p;
  reg [7:0] pats [0:15];
  initial begin
    pats[0]=8'h00; pats[1]=8'hFF; pats[2]=8'h55; pats[3]=8'hAA;
    pats[4]=8'h01; pats[5]=8'h80; pats[6]=8'h40; pats[7]=8'h3C;
    pats[8]=8'hA5; pats[9]=8'h7F; pats[10]=8'h02; pats[11]=8'h81;
    pats[12]=8'hFF; pats[13]=8'h00; pats[14]=8'hFF; pats[15]=8'h80;
    repeat (8) @(negedge Clk);
    Rst = 0;
    repeat (8) @(negedge Clk);
    // 7-bit (length_zero) then 8-bit (length_one)
    for (l = 0; l < 2; l = l + 1)
      for (p = 0; p < 16; p = p + 1)
        do_frame(l[0], pats[p]);
    // two stop bits
    NumStop = 1;
    for (l = 0; l < 2; l = l + 1)
      for (p = 0; p < 16; p = p + 1)
        do_frame(l[0], pats[p]);
    $display("PASS: [REQ_DATA_RECEPTION]");
    $finish;
  end

  initial begin
    #800000000;
    $fatal(1, "FAIL: [REQ_DATA_RECEPTION] timeout");
  end
endmodule
