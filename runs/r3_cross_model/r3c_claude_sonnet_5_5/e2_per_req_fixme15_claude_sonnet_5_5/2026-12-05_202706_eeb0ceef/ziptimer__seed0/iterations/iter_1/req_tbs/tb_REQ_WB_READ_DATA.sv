module tb_REQ_WB_READ_DATA;
  reg clk=0, rst=1, ce=0, cyc=0, stb=0, we=0;
  reg [31:0] din=0;
  wire ack, stall, irq;
  wire [31:0] dout;
  ziptimer dut(.i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(din),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(dout), .o_int(irq));
  always #5 clk = ~clk;

  task wr(input [31:0] d);
    begin
      @(negedge clk);
      cyc=1; stb=1; we=1; din=d;
      @(negedge clk);
      cyc=0; stb=0; we=0;
      @(negedge clk);
    end
  endtask

  task rd_chk(input [31:0] exp, input [31:0] mask, input [255:0] name);
    begin
      @(negedge clk);
      cyc=1; stb=1; we=0;
      @(negedge clk);
      cyc=0; stb=0;
      if ((dout & mask) !== (exp & mask))
        $fatal(1, "FAIL: [REQ_WB_READ_DATA] %0s: got %h exp %h", name, dout, exp);
    end
  endtask

  initial begin
    repeat(3) @(negedge clk);
    rst=0;
    @(negedge clk);
    rd_chk(32'h0, 32'hFFFFFFFF, "read_zero_timer");
    wr(32'h00001234);
    rd_chk(32'h00001234, 32'hFFFFFFFF, "read_nonzero_noreload");
    wr(32'h80005678);
    rd_chk(32'h80005678, 32'hFFFFFFFF, "read_reload_enabled");
    wr(32'h7FFFFFFF);
    rd_chk(32'h7FFFFFFF, 32'hFFFFFFFF, "read_full_range_noreload");
    wr(32'h80000001);
    rd_chk(32'h80000001, 32'hFFFFFFFF, "read_reload_small");
    wr(32'h00000000);
    rd_chk(32'h0, 32'hFFFFFFFF, "read_zero_after_write_noreload");
    if (^dout === 1'bx)
      $fatal(1, "FAIL: [REQ_WB_READ_DATA] unknown read data");
    $display("PASS: [REQ_WB_READ_DATA]");
    $finish;
  end
endmodule
