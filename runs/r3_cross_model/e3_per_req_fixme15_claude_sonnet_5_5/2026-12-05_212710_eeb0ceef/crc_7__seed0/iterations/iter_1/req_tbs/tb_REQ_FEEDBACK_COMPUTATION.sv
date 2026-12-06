module tb_REQ_FEEDBACK_COMPUTATION;
  reg BITVAL=0, Enable=0, CLK=0, RST=0;
  wire [6:0] CRC;
  reg [6:0] m;
  integer cov[0:3];
  integer i, t;

  CRC_7 dut(.BITVAL(BITVAL), .Enable(Enable), .CLK(CLK), .RST(RST), .CRC(CRC));

  always #5 CLK = ~CLK;

  task step(input b, input en);
    reg inv;
    begin
      @(negedge CLK);
      BITVAL = b; Enable = en;
      inv = b ^ m[6];
      if (en) begin
        cov[{m[6], b}] = cov[{m[6], b}] + 1;
        m = {m[5:0], 1'b0} ^ (inv ? 7'b0001001 : 7'b0);
      end
      @(posedge CLK);
      #1;
      if (CRC !== m)
        $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] CRC=%b expected=%b (bit=%b en=%b)", CRC, m, b, en);
    end
  endtask

  task do_reset;
    begin
      @(negedge CLK);
      RST = 1; #1;
      m = 0;
      if (CRC !== 7'b0)
        $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] async reset failed");
      @(posedge CLK); #1;
      RST = 0;
    end
  endtask

  initial begin
    for (i = 0; i < 4; i = i + 1) cov[i] = 0;
    m = 0;
    do_reset;
    // MSB=0 with both bit values
    step(0, 1);
    step(1, 1);
    // Drive a 1 into the register, then shift until MSB=1
    do_reset;
    step(1, 1);
    for (i = 0; i < 8; i = i + 1) step(0, 1);
    // Enable low holds state
    step(1, 0);
    step(0, 0);
    // Directed trials: MSB=1 with BITVAL 0 and 1
    for (t = 0; t < 8; t = t + 1) begin
      do_reset;
      step(1, 1);
      for (i = 0; i < 6; i = i + 1) step(t[i%3], 1);
      step(t[0], 1);
      step(t[1], 1);
      step(~t[2], 1);
    end
    // Random run
    for (i = 0; i < 400; i = i + 1) step($random, ($random % 4) != 0);
    for (i = 0; i < 4; i = i + 1)
      if (cov[i] == 0)
        $fatal(1, "FAIL: [REQ_FEEDBACK_COMPUTATION] scenario %0d not covered", i);
    $display("PASS: [REQ_FEEDBACK_COMPUTATION]");
    $finish;
  end
endmodule
