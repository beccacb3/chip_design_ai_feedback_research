`timescale 1ns/1ps
module tb_REQ_ASYNC_RESET;
  reg BITVAL, Enable, CLK, RST;
  wire [6:0] CRC;

  CRC_7 dut(.BITVAL(BITVAL), .Enable(Enable), .CLK(CLK), .RST(RST), .CRC(CRC));

  initial CLK = 0;
  always #5 CLK = ~CLK;

  task chk0(input [255:0] what);
    begin
      if (CRC !== 7'b0)
        $fatal(1, "FAIL: [REQ_ASYNC_RESET] CRC not zero (%0h) : %0s", CRC, what);
    end
  endtask

  task get_nonzero;
    integer i;
    begin
      @(negedge CLK);
      RST = 0; Enable = 1; BITVAL = 1;
      for (i = 0; i < 4; i = i + 1) begin
        @(negedge CLK);
        BITVAL = (i % 2) ? 1'b0 : 1'b1;
      end
      #1;
      if (CRC === 7'b0 || ^CRC === 1'bx)
        $fatal(1, "FAIL: [REQ_ASYNC_RESET] could not reach nonzero state");
    end
  endtask

  task async_reset_check(input en, input bv);
    integer j;
    begin
      get_nonzero;
      Enable = en; BITVAL = bv;
      #2;
      RST = 1;
      #1;
      chk0("async clear without clock edge");
      for (j = 0; j < 3; j = j + 1) begin
        @(posedge CLK); #1;
        chk0("held in reset across clock");
      end
      @(negedge CLK);
      RST = 0; Enable = 0;
      @(posedge CLK); #1;
      chk0("stays zero after release with Enable low");
    end
  endtask

  integer e, b;
  initial begin
    RST = 1; Enable = 0; BITVAL = 0;
    #1;
    chk0("initial reset");
    for (e = 0; e < 2; e = e + 1)
      for (b = 0; b < 2; b = b + 1)
        async_reset_check(e[0], b[0]);

    // Reset priority with Enable=1, BITVAL=1 held
    get_nonzero;
    Enable = 1; BITVAL = 1;
    #2 RST = 1; #1;
    chk0("priority over enable/bitval");
    repeat (4) begin @(posedge CLK); #1; chk0("priority across clocks"); end

    // Recovery: first enabled bit after reset updates CRC
    @(negedge CLK);
    RST = 0; Enable = 1; BITVAL = 1;
    @(posedge CLK); #1;
    if (CRC === 7'b0)
      $fatal(1, "FAIL: [REQ_ASYNC_RESET] CRC did not update after reset release");

    // Mid-cycle reset pulse between clock edges
    @(negedge CLK);
    Enable = 0;
    #1 RST = 1; #1 RST = 0;
    chk0("reset pulse between edges");

    $display("PASS: [REQ_ASYNC_RESET]");
    $finish;
  end
endmodule
