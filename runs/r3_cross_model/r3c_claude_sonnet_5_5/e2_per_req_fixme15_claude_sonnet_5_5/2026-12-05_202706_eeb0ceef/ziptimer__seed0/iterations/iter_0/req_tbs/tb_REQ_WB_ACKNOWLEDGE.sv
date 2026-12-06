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

  // drive one cycle at negedge, check ack after the following posedge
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
    repeat (2) @(negedge clk);
    rst = 0;
    // initial write, timer set large
    cycle(1, 1, 1, 32'h0000_1000, 1);
    // idle: ack must drop
    cycle(0, 0, 0, 0, 0);
    // read strobe
    cycle(1, 1, 0, 0, 1);
    // no strobe with cyc
    cycle(1, 0, 0, 0, 0);
    cycle(1, 0, 1, 32'h55, 0);
    // strobe without cyc
    cycle(0, 1, 1, 32'h77, 0);
    cycle(0, 1, 0, 0, 0);
    // back-to-back strobes
    for (i = 0; i < 4; i = i + 1)
      cycle(1, 1, i[0], 32'h0000_2000 + i, 1);
    // ack deasserts after the burst
    cycle(1, 0, 0, 0, 0);
    // alternating pattern
    for (i = 0; i < 8; i = i + 1)
      cycle(1, i[0], i[1], 32'h0000_3000, i[0]);
    // ack with ce low
    ce = 0;
    cycle(1, 1, 0, 0, 1);
    cycle(1, 0, 0, 0, 0);
    cycle(1, 1, 1, 32'h0000_4000, 1);
    cycle(0, 0, 0, 0, 0);
    ce = 1;
    // reset clears ack
    @(negedge clk);
    cyc = 1; stb = 1; we = 0;
    rst = 1;
    @(negedge clk);
    if (ack !== 1'b0)
      $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack not cleared by reset");
    rst = 0; cyc = 0; stb = 0;
    cycle(0, 0, 0, 0, 0);
    $display("PASS: [REQ_WB_ACKNOWLEDGE]");
    $finish;
  end
endmodule
