module tb_REQ_FEEDBACK_COMPUTATION;
  reg BITVAL, Enable, CLK, RST;
  wire [6:0] CRC;
  reg [6:0] m;
  reg [3:0] cov;
  integer i;

  CRC_7 dut(.BITVAL(BITVAL), .Enable(Enable), .CLK(CLK), .RST(RST), .CRC(CRC));

  initial CLK = 0;
  always #5 CLK = ~CLK;

  task step(input b, input en);
    reg inv;
    begin
      @(negedge CLK);
      BITVAL = b; Enable = en;
      inv = b ^ m[6];
      if (en) begin
        cov[{m[6], b}] = 1'b1;
        m = {m[5:0], inv};
        m[3] = m[3] ^ inv;
        // m[3] new = old[2] ^ inv, m[0] = inv
      end
      @(posedge CLK);
      #1;
      if (CRC !== m)
        $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] CRC=%b expected=%b (bit=%b en=%b)", CRC, m, b, en);
    end
  endtask

  initial begin
    cov = 0; BITVAL = 0; Enable = 0; RST = 1; m = 0;
    #12;
    if (CRC !== 7'b0) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] reset not applied");
    @(negedge CLK);
    RST = 0;
    // msb=0, bit=0 and bit=1 from reset state
    step(0, 1);
    step(1, 1);
    // feed ones to bring MSB high, then all combos
    for (i = 0; i < 8; i = i + 1) step(1, 1);
    for (i = 0; i < 300; i = i + 1) begin
      step($random, 1);
      if (i % 25 == 0) step($random, 0);
    end
    // directed: MSB high with bit 0 and 1
    for (i = 0; i < 40; i = i + 1) begin
      step(i[0] ^ i[1], 1);
    end
    if (cov !== 4'b1111)
      $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] coverage incomplete %b", cov);
    // async reset
    @(negedge CLK);
    #1 RST = 1;
    #1;
    if (CRC !== 7'b0) $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] async reset failed");
    m = 0;
    @(negedge CLK);
    RST = 0;
    step(1, 1);
    step(0, 1);
    $display("PASS: [REQ_FEEDBACK_COMPUTATION]");
    $finish;
  end
endmodule
