module tb_REQ_ENABLE_GATING;
  reg BITVAL = 0, Enable = 0, CLK = 0, RST = 0;
  wire [6:0] CRC;
  reg [6:0] saved;
  integer i, k;

  CRC_7 dut(.BITVAL(BITVAL), .Enable(Enable), .CLK(CLK), .RST(RST), .CRC(CRC));

  always #5 CLK = ~CLK;

  task step(input b, input en);
    begin
      @(negedge CLK);
      BITVAL = b;
      Enable = en;
      @(posedge CLK);
      #1;
    end
  endtask

  task hold_check(input b, input integer n, input [6:0] exp);
    integer j;
    begin
      for (j = 0; j < n; j = j + 1) begin
        step(b, 0);
        if (CRC !== exp)
          $fatal(1, "FAIL: [REQ_ENABLE_GATING] CRC changed while disabled, bit=%0b exp=%h got=%h", b, exp, CRC);
      end
    end
  endtask

  initial begin
    // reset to known state
    RST = 1;
    @(negedge CLK);
    @(posedge CLK); #1;
    RST = 0;
    if (CRC !== 7'b0) $fatal(1, "FAIL: [REQ_ENABLE_GATING] reset did not clear CRC");

    // disabled with zero CRC
    hold_check(0, 3, 7'b0);
    hold_check(1, 3, 7'b0);

    // load nonzero state
    step(1, 1);
    step(0, 1);
    step(1, 1);
    step(1, 1);
    saved = CRC;
    if (saved === 7'b0 || ^saved === 1'bx)
      $fatal(1, "FAIL: [REQ_ENABLE_GATING] could not load nonzero CRC");

    // disabled with nonzero CRC
    hold_check(0, 4, saved);
    hold_check(1, 4, saved);
    for (i = 0; i < 16; i = i + 1) begin
      step(i[0] ^ i[1], 0);
      if (CRC !== saved)
        $fatal(1, "FAIL: [REQ_ENABLE_GATING] CRC changed on toggling bit while disabled");
    end

    // try several nonzero states
    for (k = 0; k < 6; k = k + 1) begin
      step(k[0], 1);
      step(~k[1], 1);
      step(1, 1);
      saved = CRC;
      hold_check(0, 2, saved);
      hold_check(1, 2, saved);
    end

    // reset still works while disabled
    @(negedge CLK);
    Enable = 0;
    RST = 1;
    @(posedge CLK); #1;
    if (CRC !== 7'b0)
      $fatal(1, "FAIL: [REQ_ENABLE_GATING] reset while disabled failed");
    RST = 0;

    $display("PASS: [REQ_ENABLE_GATING]");
    $finish;
  end
endmodule
