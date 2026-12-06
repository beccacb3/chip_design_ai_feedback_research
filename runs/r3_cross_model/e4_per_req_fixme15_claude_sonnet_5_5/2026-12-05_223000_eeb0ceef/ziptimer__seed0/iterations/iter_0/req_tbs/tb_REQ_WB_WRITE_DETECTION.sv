`timescale 1ns/1ps
module tb_REQ_WB_WRITE_DETECTION;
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

  reg [BW-2:0] exp_val;
  integer i;

  task bus(input c, input s, input w, input [BW-1:0] d);
    begin
      @(negedge i_clk);
      i_wb_cyc = c; i_wb_stb = s; i_wb_we = w; i_wb_data = d;
      @(negedge i_clk);
      i_wb_cyc = 0; i_wb_stb = 0; i_wb_we = 0;
    end
  endtask

  task chk(input [BW-2:0] e, input [255:0] what);
    begin
      @(negedge i_clk);
      if (o_wb_data[BW-2:0] !== e)
        $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] value mismatch %0s: got %h exp %h",
               what, o_wb_data[BW-2:0], e);
    end
  endtask

  initial begin
    repeat (3) @(negedge i_clk);
    i_rst = 0;
    // asserted write
    bus(1, 1, 1, 32'h0000_1234);
    exp_val = 31'h1234;
    chk(exp_val, "write1");
    if (o_wb_stall !== 1'b0)
      $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] stall nonzero");
    // deasserted variants: each must not change value
    for (i = 0; i < 7; i = i + 1) begin
      // all combos except 3'b111
      bus(i[2], i[1], i[0], 32'h0000_0777 + i);
      chk(exp_val, "deasserted");
    end
    // another asserted write updates
    bus(1, 1, 1, 32'h0000_0abc);
    exp_val = 31'habc;
    chk(exp_val, "write2");
    // deasserted again
    bus(1, 1, 0, 32'h0000_0055);
    chk(exp_val, "read no write");
    bus(0, 1, 1, 32'h0000_0066);
    chk(exp_val, "no cyc");
    bus(1, 0, 1, 32'h0000_0077);
    chk(exp_val, "no stb");
    // final write
    bus(1, 1, 1, 32'h0000_0321);
    exp_val = 31'h321;
    chk(exp_val, "write3");
    $display("PASS: [REQ_WB_WRITE_DETECTION]");
    $finish;
  end
endmodule
