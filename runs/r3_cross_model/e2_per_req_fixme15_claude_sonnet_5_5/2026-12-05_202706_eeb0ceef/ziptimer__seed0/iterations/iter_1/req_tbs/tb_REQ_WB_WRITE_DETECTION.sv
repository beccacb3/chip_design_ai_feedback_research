module tb_REQ_WB_WRITE_DETECTION;
  reg clk = 0, rst = 0, ce = 0, cyc = 0, stb = 0, we = 0;
  reg [31:0] din = 0;
  wire ack, stall, intr;
  wire [31:0] dout;

  ziptimer dut(.i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(din),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(dout), .o_int(intr));

  always #5 clk = ~clk;

  task bus(input c, input s, input w, input [31:0] d);
    begin
      @(negedge clk);
      cyc = c; stb = s; we = w; din = d;
      @(negedge clk);
      cyc = 0; stb = 0; we = 0; din = 0;
      @(negedge clk);
    end
  endtask

  task chk(input [30:0] exp, input [255:0] what);
    begin
      if (dout[30:0] !== exp)
        $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] value mismatch %0h exp %0h", dout[30:0], exp);
    end
  endtask

  integer i;
  initial begin
    @(negedge clk);
    rst = 1;
    @(negedge clk);
    @(negedge clk);
    rst = 0;
    @(negedge clk);
    if (stall !== 1'b0)
      $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] stall nonzero");
    // asserted write
    bus(1, 1, 1, 32'h00001000);
    chk(31'h1000, "write1");
    // deasserted combinations
    for (i = 0; i < 7; i = i + 1) begin
      bus(i[2], i[1], i[0], 32'h00000555);
      chk(31'h1000, "nowrite");
    end
    // another asserted write
    bus(1, 1, 1, 32'h00000234);
    chk(31'h234, "write2");
    // deasserted again after
    bus(1, 1, 0, 32'h00000777);
    chk(31'h234, "read-like");
    bus(0, 1, 1, 32'h00000777);
    chk(31'h234, "nocyc");
    if (stall !== 1'b0)
      $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] stall nonzero");
    $display("PASS: [REQ_WB_WRITE_DETECTION]");
    $finish;
  end
endmodule
