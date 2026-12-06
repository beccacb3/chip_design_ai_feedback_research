module tb_REQ_WB_READ_DATA;
  reg clk = 0, rst = 1, ce = 0;
  reg cyc = 0, stb = 0, we = 0;
  reg [31:0] din = 0;
  wire ack, stall, intr;
  wire [31:0] dout;

  ziptimer dut(.i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(din),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(dout), .o_int(intr));

  always #5 clk = ~clk;

  task wr(input [31:0] d);
    begin
      @(negedge clk);
      cyc = 1; stb = 1; we = 1; din = d;
      @(negedge clk);
      cyc = 0; stb = 0; we = 0; din = 0;
      @(negedge clk);
    end
  endtask

  task rd_chk(input [31:0] exp, input [127:0] name);
    begin
      @(negedge clk);
      cyc = 1; stb = 1; we = 0;
      @(negedge clk);
      cyc = 0; stb = 0;
      if (dout !== exp)
        $fatal(1, "FAIL: [REQ_WB_READ_DATA] read mismatch got %h exp %h", dout, exp);
      @(negedge clk);
      if (dout !== exp)
        $fatal(1, "FAIL: [REQ_WB_READ_DATA] read unstable got %h exp %h", dout, exp);
    end
  endtask

  initial begin
    repeat (3) @(negedge clk);
    rst = 0;
    @(negedge clk);
    // zero timer, reload disabled
    wr(32'h0);
    rd_chk(32'h0, "zero");
    // nonzero timer, reload disabled
    wr(32'h12345678);
    rd_chk(32'h12345678, "nz");
    // nonzero, reload enabled
    wr(32'h80001234);
    rd_chk(32'h80001234, "rl");
    // another value, reload disabled
    wr(32'h7FFFFFF0);
    rd_chk(32'h7FFFFFF0, "max");
    // reload enabled
    wr(32'hC0000055);
    rd_chk(32'hC0000055, "rl2");
    if (stall !== 1'b0)
      $fatal(1, "FAIL: [REQ_WB_READ_DATA] stall nonzero");
    $display("PASS: [REQ_WB_READ_DATA]");
    $finish;
  end
endmodule
