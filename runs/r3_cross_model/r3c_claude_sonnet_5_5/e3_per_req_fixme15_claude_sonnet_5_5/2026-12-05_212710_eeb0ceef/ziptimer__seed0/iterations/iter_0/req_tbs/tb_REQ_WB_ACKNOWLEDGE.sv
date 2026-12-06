`timescale 1ns/1ps
module tb_REQ_WB_ACKNOWLEDGE;
  reg clk = 0, rst = 0, ce = 1;
  reg cyc = 0, stb = 0, we = 0;
  reg [31:0] din = 0;
  wire ack, stall, oint;
  wire [31:0] dout;
  reg exp_ack;
  integer i;

  ziptimer dut(.i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(din),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(dout), .o_int(oint));

  always #5 clk = ~clk;

  // reference model: sampled at posedge
  always @(posedge clk) begin
    if (rst) exp_ack <= 0;
    else exp_ack <= cyc && stb;
  end

  task chk(input [255:0] what);
    begin
      if (ack !== exp_ack)
        $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack mismatch exp=%b got=%b (%0s)", exp_ack, ack, what);
      if (stall !== 1'b0)
        $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] stall not 0");
    end
  endtask

  // apply inputs at negedge, check after next posedge settles
  task cycle(input c, input s, input w, input [31:0] d, input e, input [255:0] what);
    begin
      @(negedge clk);
      cyc = c; stb = s; we = w; din = d; ce = e;
      @(posedge clk);
      #1;
      chk(what);
    end
  endtask

  initial begin
    exp_ack = 0;
    // reset
    @(negedge clk); rst = 1;
    @(posedge clk); #1;
    @(negedge clk); rst = 0;
    cycle(0,0,0,0,1,"idle");
    if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack not 0 after reset/idle");

    // write strobe -> ack next cycle, then drop
    cycle(1,1,1,32'h0000_0010,1,"write");
    if (ack !== 1'b1) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] no ack after write");
    cycle(0,0,0,0,1,"after write");
    if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack stuck after write");

    // read strobe
    cycle(1,1,0,0,1,"read");
    if (ack !== 1'b1) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] no ack after read");
    cycle(1,0,0,0,1,"cyc only");
    if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack stuck after read");

    // no ack without strobe / cyc
    cycle(1,0,1,32'h5,1,"cyc no stb we");
    if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack without strobe");
    cycle(0,1,1,32'h5,1,"stb no cyc");
    if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack without cyc");
    cycle(0,0,0,0,1,"idle2");
    if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack when idle");

    // ack independent of ce
    cycle(1,1,0,0,0,"read ce0");
    if (ack !== 1'b1) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] no ack with ce low");
    cycle(1,1,1,32'h8000_0003,0,"write ce0");
    if (ack !== 1'b1) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] no ack on write with ce low");

    // back-to-back
    for (i = 0; i < 4; i = i + 1) begin
      cycle(1,1,i[0],32'h20+i,1,"b2b");
      if (ack !== 1'b1) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] b2b ack missing");
    end
    cycle(0,0,0,0,1,"idle3");
    if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack after b2b");

    // reset clears ack
    @(negedge clk); cyc = 1; stb = 1; we = 0;
    @(posedge clk); #1;
    @(negedge clk); rst = 1; cyc = 0; stb = 0;
    @(posedge clk); #1;
    if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack not cleared by reset");
    @(negedge clk); rst = 0;
    @(posedge clk); #1;

    // random phase
    for (i = 0; i < 300; i = i + 1)
      cycle($random, $random, $random, $random & 32'h0000_00ff, $random, "random");

    $display("PASS: [REQ_WB_ACKNOWLEDGE]");
    $finish;
  end
endmodule
