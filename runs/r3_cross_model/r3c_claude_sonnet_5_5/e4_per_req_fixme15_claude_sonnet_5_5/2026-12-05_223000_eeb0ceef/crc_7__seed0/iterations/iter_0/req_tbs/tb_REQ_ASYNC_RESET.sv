module tb_REQ_ASYNC_RESET;
  reg BITVAL, Enable, CLK, RST;
  wire [6:0] CRC;

  CRC_7 dut(.BITVAL(BITVAL), .Enable(Enable), .CLK(CLK), .RST(RST), .CRC(CRC));

  initial CLK = 0;
  always #5 CLK = ~CLK;

  task load_state;
    integer i;
    begin
      @(negedge CLK);
      RST = 0; Enable = 1; BITVAL = 1;
      for (i = 0; i < 3; i = i + 1) @(negedge CLK);
      if (CRC === 7'b0 || ^CRC === 1'bx)
        $fatal(1, "FAIL: [REQ_ASYNC_RESET] could not load nonzero state");
    end
  endtask

  task check_zero(input [255:0] what);
    begin
      if (CRC !== 7'b0)
        $fatal(1, "FAIL: [REQ_ASYNC_RESET] CRC not zero: %0s, CRC=%b", what, CRC);
    end
  endtask

  // Async reset between clock edges with given enable/bitval
  task do_reset(input en, input bv, input [255:0] what);
    begin
      load_state;
      #1;
      Enable = en; BITVAL = bv;
      #1;
      RST = 1;
      #1;
      check_zero(what);
      // held reset across clock edges
      @(negedge CLK);
      check_zero(what);
      @(negedge CLK);
      check_zero(what);
      RST = 0;
      Enable = 0;
      @(negedge CLK);
      check_zero(what);
    end
  endtask

  initial begin
    RST = 0; Enable = 0; BITVAL = 0;
    do_reset(0, 0, "reset_asserted");
    do_reset(0, 1, "reset_asserted bitval1");
    do_reset(1, 0, "reset_asserted_with_enable bitval0");
    do_reset(1, 1, "reset_asserted_with_enable bitval1");
    do_reset(1, 1, "reset_asserted_with_bitval");
    // Resume after reset: computation works from zero
    load_state;
    if (CRC === 7'b0)
      $fatal(1, "FAIL: [REQ_ASYNC_RESET] no operation after reset release");
    // Reset with toggling bitval while held
    RST = 1; Enable = 1;
    repeat (4) begin
      BITVAL = ~BITVAL;
      @(negedge CLK);
      check_zero("toggling bitval");
    end
    RST = 0;
    $display("PASS: [REQ_ASYNC_RESET]");
    $finish;
  end
endmodule
