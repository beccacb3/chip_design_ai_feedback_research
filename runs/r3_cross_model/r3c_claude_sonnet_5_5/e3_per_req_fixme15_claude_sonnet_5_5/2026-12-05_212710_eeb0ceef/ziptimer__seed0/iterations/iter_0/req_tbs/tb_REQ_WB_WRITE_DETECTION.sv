module tb_REQ_WB_WRITE_DETECTION;
  reg clk = 0, rst = 1, ce = 0, cyc = 0, stb = 0, we = 0;
  reg [31:0] din = 0;
  wire ack, stall, intr;
  wire [31:0] dout;

  ziptimer dut(.i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(din),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(dout), .o_int(intr));

  always #5 clk = ~clk;

  task automatic bus(input c, input s, input w, input [31:0] d);
    begin
      @(negedge clk);
      cyc = c; stb = s; we = w; din = d;
      @(negedge clk);
      cyc = 0; stb = 0; we = 0;
      @(negedge clk);
    end
  endtask

  task automatic expect_val(input [30:0] v, input [127:0] tag);
    begin
      if (dout[30:0] !== v)
        $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] value mismatch exp %h got %h", v, dout[30:0]);
    end
  endtask

  integer i;
  reg [2:0] cmb;

  initial begin
    repeat (3) @(negedge clk);
    rst = 0;
    @(negedge clk);
    // asserted: all three high
    bus(1, 1, 1, 32'h100);
    expect_val(31'h100, "w1");
    // deasserted: every other combination
    for (i = 0; i < 7; i = i + 1) begin
      cmb = i[2:0];
      bus(cmb[2], cmb[1], cmb[0], 32'h0000_0055 + i);
      expect_val(31'h100, "nw");
    end
    // valid write again takes effect
    bus(1, 1, 1, 32'h200);
    expect_val(31'h200, "w2");
    bus(1, 1, 0, 32'h300);
    expect_val(31'h200, "rd");
    $display("PASS: [REQ_WB_WRITE_DETECTION]");
    $finish;
  end
endmodule
