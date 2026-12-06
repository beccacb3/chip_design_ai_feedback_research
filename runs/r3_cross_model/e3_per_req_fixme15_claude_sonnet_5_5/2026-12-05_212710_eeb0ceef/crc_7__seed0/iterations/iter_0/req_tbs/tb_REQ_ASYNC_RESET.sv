module tb_REQ_ASYNC_RESET;
  reg BITVAL = 0, Enable = 0, CLK = 0, RST = 0;
  wire [6:0] CRC;
  integer i, j;

  CRC_7 dut(.BITVAL(BITVAL), .Enable(Enable), .CLK(CLK), .RST(RST), .CRC(CRC));

  task automatic load_state;
    begin
      RST = 1; #3; RST = 0; #2;
      Enable = 1; BITVAL = 1;
      repeat (5) begin
        #5 CLK = 1; #5 CLK = 0;
      end
      #1;
      if (CRC === 7'b0 || ^CRC === 1'bx)
        $fatal(1, "FAIL: [REQ_ASYNC_RESET] could not load nonzero state");
    end
  endtask

  task automatic chk0(input [255:0] msg);
    begin
      if (CRC !== 7'b0)
        $fatal(1, "FAIL: [REQ_ASYNC_RESET] CRC not zero: %0s, got %b", msg, CRC);
    end
  endtask

  initial begin
    // reset_asserted: async, no clock edge
    load_state;
    Enable = 0; BITVAL = 0; #2;
    RST = 1; #1;
    chk0("async reset no clock");
    #5 RST = 0;

    // reset_asserted_with_enable
    load_state;
    Enable = 1; BITVAL = 0; #2;
    RST = 1; #1;
    chk0("async reset with enable");
    repeat (3) begin
      #5 CLK = 1; #1; chk0("enable, clock during reset"); #4 CLK = 0;
    end
    RST = 0;

    // reset_asserted_with_bitval
    load_state;
    Enable = 0; BITVAL = 1; #2;
    RST = 1; #1;
    chk0("async reset with bitval");
    RST = 0;

    // all combos held in reset across clocks
    for (i = 0; i < 4; i = i + 1) begin
      load_state;
      Enable = i[0]; BITVAL = i[1]; #2;
      RST = 1; #1;
      chk0("combo reset");
      for (j = 0; j < 3; j = j + 1) begin
        #5 CLK = 1; #1; chk0("combo clocked in reset"); #4 CLK = 0;
        BITVAL = ~BITVAL;
      end
      RST = 0; #1;
    end

    $display("PASS: [REQ_ASYNC_RESET]");
    $finish;
  end
endmodule
