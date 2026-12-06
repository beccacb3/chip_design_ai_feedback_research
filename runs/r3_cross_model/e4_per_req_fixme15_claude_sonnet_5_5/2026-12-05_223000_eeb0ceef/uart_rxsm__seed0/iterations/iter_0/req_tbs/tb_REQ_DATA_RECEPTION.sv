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

  task send_bit(input b);
    integer i;
    begin
      @(negedge Clk);
      RxD = b;
      for (i = 0; i < 64; i = i + 1) @(negedge Clk);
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

  task do_frame(input len, input [7:0] d);
    integer k, nb, w;
    reg ok;
    reg [6:0] d7;
    begin
      Len = len;
      nb = len ? 8 : 7;
      d7 = d[6:0];
      pulses = 0;
      send_bit(0);
      for (k = 0; k < nb; k = k + 1) send_bit(d[k]);
      send_bit(1);
      for (w = 0; w < 6 && pulses == 0; w = w + 1) send_bit(1);
      if (pulses == 0)
        $fatal(1, "FAIL: [REQ_DATA_RECEPTION] no WE_RHR for len=%0d data=%h", len, d);
      if (pulses != 1)
        $fatal(1, "FAIL: [REQ_DATA_RECEPTION] multiple WE_RHR pulses len=%0d data=%h", len, d);
      if (cap[8] !== 1'b0)
        $fatal(1, "FAIL: [REQ_DATA_RECEPTION] error bit set len=%0d data=%h RD=%h", len, d, cap);
      if (len) ok = (cap[7:0] === d) || (cap[7:0] === rev8(d));
      else ok = (cap[6:0] === d7) || (cap[6:0] === rev7(d7)) ||
                (cap[7:1] === d7) || (cap[7:1] === rev7(d7));
      if (!ok)
        $fatal(1, "FAIL: [REQ_DATA_RECEPTION] data mismatch len=%0d sent=%h RD=%h", len, d, cap);
      // idle gap
      send_bit(1); send_bit(1);
    end
  endtask

  integer l, p;
  reg [7:0] pats [0:11];
  initial begin
    pats[0]=8'h00; pats[1]=8'hFF; pats[2]=8'h55; pats[3]=8'hAA;
    pats[4]=8'h01; pats[5]=8'h80; pats[6]=8'h40; pats[7]=8'h3C;
    pats[8]=8'hA5; pats[9]=8'h7F; pats[10]=8'h02; pats[11]=8'h81;
    repeat (8) @(negedge Clk);
    Rst = 0;
    repeat (8) @(negedge Clk);
    for (l = 0; l < 2; l = l + 1)
      for (p = 0; p < 12; p = p + 1)
        do_frame(l[0], pats[p]);
    // repeat with two stop bits
    NumStop = 1;
    for (l = 0; l < 2; l = l + 1)
      for (p = 0; p < 4; p = p + 1) begin
        Len = l[0];
        do_frame(l[0], pats[p]);
      end
    $display("PASS: [REQ_DATA_RECEPTION]");
    $finish;
  end

  initial begin
    #200000000;
    $fatal(1, "FAIL: [REQ_DATA_RECEPTION] timeout");
  end
endmodule
