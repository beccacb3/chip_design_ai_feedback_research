module tb_REQ_WB_ACKNOWLEDGE;
  reg clk = 0, rst = 1, ce = 1;
  reg cyc = 0, stb = 0, we = 0;
  reg [31:0] data = 0;
  wire ack, stall, o_int;
  wire [31:0] odata;

  ziptimer dut(.i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(data),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(odata), .o_int(o_int));

  always #5 clk = ~clk;

  // Drive inputs at a negedge, check ack at the next negedge
  // (after the intervening posedge has registered it).
  task cycle(input c, input s, input w, input [31:0] d, input exp);
    begin
      @(negedge clk);
      cyc = c; stb = s; we = w; data = d;
      @(negedge clk);
      if (ack !== exp)
        $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack=%b expected %b (cyc=%b stb=%b we=%b)", ack, exp, c, s, w);
      if (stall !== 1'b0)
        $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] stall not 0");
    end
  endtask

  integer i;
  initial begin
    repeat (3) @(negedge clk);
    rst = 0;
    // write strobe -> ack next cycle
    cycle(1, 1, 1, 32'h0000_1000, 1);
    // idle -> ack drops
    cycle(0, 0, 0, 0, 0);
    // read strobe -> ack
    cycle(1, 1, 0, 0, 1);
    // cyc without strobe -> no ack
    cycle(1, 0, 0, 0, 0);
    cycle(1, 0, 1, 32'h55, 0);
    // back-to-back strobes
    for (i = 0; i < 4; i = i + 1)
      cycle(1, 1, i[0], 32'h0000_2000 + i, 1);
    // ack deasserts after burst
    cycle(1, 0, 0, 0, 0);
    // alternating strobe pattern
    for (i = 0; i < 8; i = i + 1)
      cycle(1, i[0], i[1], 32'h0000_3000, i[0]);
    cycle(0, 0, 0, 0, 0);
    // ack with ce low
    ce = 0;
    cycle(1, 1, 0, 0, 1);
    cycle(1, 0, 0, 0, 0);
    cycle(1, 1, 1, 32'h0000_4000, 1);
    cycle(0, 0, 0, 0, 0);
    ce = 1;
    // reset with no strobe: ack stays low
    @(negedge clk);
    cyc = 0; stb = 0; we = 0;
    rst = 1;
    @(negedge clk);
    if (ack !== 1'b0)
      $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack high during reset without strobe");
    rst = 0;
    cycle(0, 0, 0, 0, 0);
    // normal ack after reset
    cycle(1, 1, 1, 32'h0000_5000, 1);
    cycle(1, 0, 0, 0, 0);
    $display("PASS: [REQ_WB_ACKNOWLEDGE]");
    $finish;
  end
endmodule
