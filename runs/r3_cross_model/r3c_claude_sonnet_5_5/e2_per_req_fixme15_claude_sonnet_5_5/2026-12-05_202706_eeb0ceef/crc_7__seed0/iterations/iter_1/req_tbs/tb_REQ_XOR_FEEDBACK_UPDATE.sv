module tb_REQ_XOR_FEEDBACK_UPDATE;
  reg b, en, clk, rst;
  wire [6:0] crc;
  reg [6:0] exp;
  integer i;
  integer cnt [0:3];
  reg inv;

  CRC_7 dut(.BITVAL(b), .Enable(en), .CLK(clk), .RST(rst), .CRC(crc));

  initial clk = 0;
  always #5 clk = ~clk;

  task step(input bit_in, input enable_in);
    begin
      @(negedge clk);
      b = bit_in; en = enable_in; rst = 0;
      inv = bit_in ^ exp[6];
      if (enable_in) begin
        cnt[{exp[6], bit_in}] = cnt[{exp[6], bit_in}] + 1;
        exp = {exp[5:3], exp[2]^inv, exp[1], exp[0], inv};
        // bits: [6]=e5,[5]=e4,[4]=e3,[3]=e2^inv,[2]=e1,[1]=e0,[0]=inv
      end
      @(posedge clk);
      #1;
      if (crc !== exp)
        $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] crc=%b exp=%b b=%b en=%b", crc, exp, bit_in, enable_in);
    end
  endtask

  task do_reset;
    begin
      @(negedge clk);
      rst = 1; en = 0; b = 0;
      #1;
      exp = 0;
      @(posedge clk);
      #1;
      if (crc !== 7'd0)
        $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] reset failed");
    end
  endtask

  initial begin
    for (i = 0; i < 4; i = i + 1) cnt[i] = 0;
    b = 0; en = 0; rst = 1; exp = 0;
    do_reset;
    // feedback zero: msb 0, bit 0
    step(0, 1);
    // feedback one: msb 0, bit 1
    step(1, 1);
    // drive 1s until MSB=1
    for (i = 0; i < 10; i = i + 1) step(1, 1);
    // random-ish sequences with checks of all cases
    do_reset;
    for (i = 0; i < 20; i = i + 1) step(i % 3 == 0, 1);
    // hold with enable low
    for (i = 0; i < 4; i = i + 1) step(i[0], 0);
    for (i = 0; i < 500; i = i + 1) begin
      step($random, ($random % 8) != 0);
    end
    // directed: ensure MSB=1 cases
    do_reset;
    for (i = 0; i < 7; i = i + 1) step(1, 1);
    for (i = 0; i < 40; i = i + 1) step(i[1] ^ i[0], 1);
    for (i = 0; i < 4; i = i + 1)
      if (cnt[i] == 0)
        $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] scenario %0d not covered", i);
    $display("PASS: [REQ_XOR_FEEDBACK_UPDATE]");
    $finish;
  end
endmodule
