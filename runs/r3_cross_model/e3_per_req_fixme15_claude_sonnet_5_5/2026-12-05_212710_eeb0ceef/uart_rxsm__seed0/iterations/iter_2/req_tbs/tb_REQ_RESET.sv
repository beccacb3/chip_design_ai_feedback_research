module tb_REQ_RESET;
  reg Rst=0, Clk=0, CE_16x=1, Len=1, NumStop=0, ParEn=0, RxD=1;
  reg [1:0] Par=0;
  wire [8:0] RD; wire WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
  UART_RXSM dut(.Rst(Rst),.Clk(Clk),.CE_16x(CE_16x),.Len(Len),.NumStop(NumStop),
    .ParEn(ParEn),.Par(Par),.RxD(RxD),.RD(RD),.WE_RHR(WE_RHR),.RxWait(RxWait),
    .RxIdle(RxIdle),.RxStart(RxStart),.RxShift(RxShift),.RxParity(RxParity),
    .RxStop(RxStop),.RxError(RxError));
  always #5 Clk=~Clk;

  integer i, k, seen;
  reg [7:0] d;

  task bit_send(input b);
    begin
      RxD = b;
      repeat(16) @(negedge Clk);
    end
  endtask

  task check_reset;
    begin
      if (RD !== 9'd0) $fatal(1, "FAIL: [REQ_RESET] RD not cleared");
      if (WE_RHR !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] WE_RHR not cleared");
      if (RxStart===1'b1 || RxShift===1'b1 || RxParity===1'b1 || RxStop===1'b1 || RxError===1'b1)
        $fatal(1, "FAIL: [REQ_RESET] state not idle in reset");
    end
  endtask

  task do_frame(input [7:0] data);
    integer j;
    begin
      bit_send(0);
      for (j=0;j<8;j=j+1) bit_send(data[j]);
      bit_send(1);
    end
  endtask

  initial begin
    // initial reset
    RxD=1; Rst=1;
    repeat(4) @(negedge Clk);
    check_reset;
    Rst=0;
    for (k=0;k<4;k=k+1) begin
      Len = 1; NumStop = k[0]; ParEn = k[1]; Par = 0;
      RxD = 1;
      repeat(20) @(negedge Clk);
      // partial frame
      bit_send(0);
      for (i=0;i<4;i=i+1) bit_send(i[0]);
      // reset mid-frame
      Rst=1; RxD=0;
      repeat(3) @(negedge Clk);
      check_reset;
      repeat(20) @(negedge Clk);
      check_reset;
      // release with RxD high
      RxD=1; Rst=0;
      repeat(2) @(negedge Clk);
      if (RxStart===1'b1 || RxShift===1'b1 || RxError===1'b1)
        $fatal(1, "FAIL: [REQ_RESET] spurious activity after release");
      if (WE_RHR!==1'b0) $fatal(1, "FAIL: [REQ_RESET] WE_RHR after release");
      repeat(20) @(negedge Clk);
    end
    // recovery: 8N1 frame
    Rst=1; repeat(3) @(negedge Clk); Rst=0;
    Len=1; NumStop=0; ParEn=0; Par=0; RxD=1;
    repeat(20) @(negedge Clk);
    seen=0;
    fork
      do_frame(8'h55);
      begin
        repeat(16*11+40) begin
          @(posedge Clk);
          #1;
          if (WE_RHR===1'b1) begin
            seen=seen+1;
            if (RD[7:0] !== 8'h55) $fatal(1, "FAIL: [REQ_RESET] bad data after reset");
          end
        end
      end
    join
    if (seen==0) $fatal(1, "FAIL: [REQ_RESET] no recovery after reset");
    $display("PASS: [REQ_RESET]");
    $finish;
  end
endmodule
