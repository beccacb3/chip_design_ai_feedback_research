module tb_REQ_ASYNC_RESET;
  reg BITVAL, Enable, CLK, RST;
  wire [6:0] CRC;

  CRC_7 dut(.BITVAL(BITVAL), .Enable(Enable), .CLK(CLK), .RST(RST), .CRC(CRC));

  initial CLK = 0;
  always #5 CLK = ~CLK;

  task check_zero(input [255:0] what);
    begin
      if (CRC !== 7'b0)
        $fatal(1, "FAIL: [REQ_ASYNC_RESET] CRC not zero: %0s, CRC=%b", what, CRC);
    end
  endtask

  // Reset via legal operation, then load nonzero state. Ends just after a negedge.
  task load_state;
    begin
      @(negedge CLK);
      RST = 1; Enable = 0; BITVAL = 0;
      #1 check_zero("initial reset");
      @(negedge CLK);
      check_zero("initial reset held over clock");
      RST = 0; Enable = 1; BITVAL = 1;
      @(negedge CLK);
      if (^CRC === 1'bx || CRC === 7'b0)
        $fatal(1, "FAIL: [REQ_ASYNC_RESET] could not load nonzero state, CRC=%b", CRC);
    end
  endtask

  // Async reset mid-cycle with given enable/bitval
  task do_reset(input en, input bv, input [255:0] what);
    begin
      load_state;
      #1;
      Enable = en; BITVAL = bv;
      #1;
      RST = 1;
      #1;
      check_zero(what);               // cleared before any clock edge
      @(negedge CLK);
      check_zero(what);               // held across posedge
      @(negedge CLK);
      check_zero(what);
      #1 RST = 0;                     // release away from the clock edge
      #1 check_zero(what);
      Enable = 0;
      @(negedge CLK);
      check_zero(what);               // stays zero with Enable low
    end
  endtask

  integer k;
  initial begin
    RST = 1; Enable = 0; BITVAL = 0;
    #1 check_zero("power-up reset");
    do_reset(0, 0, "reset_asserted");
    do_reset(0, 1, "reset_asserted bitval1");
    do_reset(1, 0, "reset_asserted_with_enable bitval0");
    do_reset(1, 1, "reset_asserted_with_enable bitval1");
    do_reset(1, 1, "reset_asserted_with_bitval");
    // Toggling bitval while reset is held with Enable high
    load_state;
    #2 RST = 1; Enable = 1;
    #1 check_zero("toggling bitval async");
    for (k = 0; k < 4; k = k + 1) begin
      BITVAL = ~BITVAL;
      @(negedge CLK);
      check_zero("toggling bitval");
    end
    RST = 0;
    // Resume after reset: computation works from zero
    BITVAL = 1; Enable = 1;
    @(negedge CLK);
    if (^CRC === 1'bx || CRC === 7'b0)
      $fatal(1, "FAIL: [REQ_ASYNC_RESET] no operation after reset release");
    $display("PASS: [REQ_ASYNC_RESET]");
    $finish;
  end
endmodule
