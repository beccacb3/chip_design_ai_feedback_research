module tb_REQ_ENABLE_GATING;
  reg BITVAL, Enable, CLK, RST;
  wire [6:0] CRC;
  reg [6:0] snap;
  integer i;

  CRC_7 dut(.BITVAL(BITVAL), .Enable(Enable), .CLK(CLK), .RST(RST), .CRC(CRC));

  initial CLK = 0;
  always #5 CLK = ~CLK;

  task step(input b, input en);
    begin
      @(negedge CLK);
      BITVAL = b; Enable = en;
      @(posedge CLK);
      #1;
    end
  endtask

  task hold_check(input b, input integer n, input toggle);
    integer k;
    reg bb;
    begin
      snap = CRC;
      bb = b;
      for (k = 0; k < n; k = k + 1) begin
        step(bb, 1'b0);
        if (CRC !== snap)
          $fatal(1, "FAIL: [REQ_ENABLE_GATING] CRC changed while disabled (bit=%b) exp=%b got=%b", bb, snap, CRC);
        if (toggle) bb = ~bb;
      end
    end
  endtask

  task load(input [7:0] pat);
    integer k;
    begin
      for (k = 0; k < 8; k = k + 1)
        step(pat[k], 1'b1);
    end
  endtask

  initial begin
    BITVAL = 0; Enable = 0; RST = 1;
    @(negedge CLK);
    @(posedge CLK); #1;
    if (CRC !== 7'b0)
      $fatal(1, "FAIL: [REQ_ENABLE_GATING] reset did not clear CRC");
    @(negedge CLK);
    RST = 0;

    // zero CRC held while disabled
    hold_check(1'b0, 3, 0);
    hold_check(1'b1, 3, 0);

    // nonzero state
    load(8'hB5);
    if (CRC === 7'b0)
      $fatal(1, "FAIL: [REQ_ENABLE_GATING] could not reach nonzero CRC");
    hold_check(1'b0, 5, 0);
    hold_check(1'b1, 5, 0);
    hold_check(1'b0, 8, 1);

    // continuation after disable: state preserved then updates
    snap = CRC;
    step(1'b1, 1'b1);
    if (CRC === snap)
      $fatal(1, "FAIL: [REQ_ENABLE_GATING] CRC did not update after re-enable");

    // second nonzero state
    load(8'h2D);
    if (CRC === 7'b0)
      $fatal(1, "FAIL: [REQ_ENABLE_GATING] second state zero");
    hold_check(1'b1, 6, 0);
    hold_check(1'b0, 6, 1);

    $display("PASS: [REQ_ENABLE_GATING]");
    $finish;
  end
endmodule
