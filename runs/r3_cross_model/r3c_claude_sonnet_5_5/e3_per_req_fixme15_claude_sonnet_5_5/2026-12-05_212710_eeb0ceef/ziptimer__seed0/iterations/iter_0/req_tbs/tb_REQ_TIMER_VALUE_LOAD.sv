`timescale 1ns/1ps
module tb_REQ_TIMER_VALUE_LOAD;
  localparam BW = 32;
  reg i_clk = 0, i_rst = 1, i_ce = 0;
  reg i_wb_cyc = 0, i_wb_stb = 0, i_wb_we = 0;
  reg [BW-1:0] i_wb_data = 0;
  wire o_wb_ack, o_wb_stall, o_int;
  wire [BW-1:0] o_wb_data;

  ziptimer dut(.i_clk(i_clk), .i_rst(i_rst), .i_ce(i_ce),
    .i_wb_cyc(i_wb_cyc), .i_wb_stb(i_wb_stb), .i_wb_we(i_wb_we),
    .i_wb_data(i_wb_data), .o_wb_ack(o_wb_ack), .o_wb_stall(o_wb_stall),
    .o_wb_data(o_wb_data), .o_int(o_int));

  always #5 i_clk = ~i_clk;

  task do_write(input [BW-1:0] d);
    begin
      @(negedge i_clk);
      i_wb_cyc = 1; i_wb_stb = 1; i_wb_we = 1; i_wb_data = d;
      @(negedge i_clk);
      if (o_wb_ack !== 1'b1)
        $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] no ack on write");
      i_wb_cyc = 0; i_wb_stb = 0; i_wb_we = 0; i_wb_data = 0;
    end
  endtask

  task check_load(input [BW-1:0] d);
    reg [BW-1:0] exp;
    begin
      do_write(d);
      exp = d;
      if (o_wb_data[BW-2:0] !== exp[BW-2:0])
        $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] value mismatch got %h exp %h",
               o_wb_data[BW-2:0], exp[BW-2:0]);
    end
  endtask

  integer i;
  reg [BW-1:0] vals [0:7];
  initial begin
    vals[0] = 32'h00000005; vals[1] = 32'h80000005;
    vals[2] = 32'h00000000; vals[3] = 32'h80000000;
    vals[4] = 32'h7fffffff; vals[5] = 32'hffffffff;
    vals[6] = 32'h2aaaaaaa; vals[7] = 32'h00000001;
    repeat (3) @(negedge i_clk);
    i_rst = 0;
    @(negedge i_clk);
    if (o_wb_stall !== 1'b0)
      $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] stall asserted");
    for (i = 0; i < 8; i = i + 1) check_load(vals[i]);
    // zero after nonzero
    check_load(32'h00000123);
    check_load(32'h00000000);
    check_load(32'h80000abc);
    check_load(32'h80000000);
    $display("PASS: [REQ_TIMER_VALUE_LOAD]");
    $finish;
  end
endmodule
