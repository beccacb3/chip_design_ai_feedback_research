`timescale 1ns/1ps
module tb_REQ_WB_READ_DATA;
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

  task write(input [BW-1:0] d);
    begin
      @(negedge i_clk);
      i_wb_cyc = 1; i_wb_stb = 1; i_wb_we = 1; i_wb_data = d; i_ce = 0;
      @(negedge i_clk);
      i_wb_cyc = 0; i_wb_stb = 0; i_wb_we = 0; i_wb_data = 0;
      @(negedge i_clk);
    end
  endtask

  task check(input [BW-1:0] exp, input [255:0] name);
    begin
      // read with bus idle and ce low: value held
      @(negedge i_clk);
      if (o_wb_data !== exp) begin
        $display("%0s: got %h exp %h", name, o_wb_data, exp);
        $fatal(1, "FAIL: [REQ_WB_READ_DATA] read data mismatch");
      end
    end
  endtask

  integer i;
  reg [BW-1:0] vals [0:5];
  initial begin
    vals[0] = 32'h0000_0000;
    vals[1] = 32'h0000_1234;
    vals[2] = 32'h7FFF_FFFF;
    vals[3] = 32'h8000_0000;
    vals[4] = 32'h8000_5678;
    vals[5] = 32'hFFFF_FFFF;
    repeat (3) @(negedge i_clk);
    i_rst = 0;
    for (i = 0; i < 6; i = i + 1) begin
      write(vals[i]);
      check(vals[i], "write-read");
    end
    // reload disabled with nonzero value, then zero with reload
    write(32'h0000_0001); check(32'h0000_0001, "nz noreload");
    write(32'h8000_0000); check(32'h8000_0000, "zero reload");
    write(32'h0000_0000); check(32'h0000_0000, "zero noreload");
    write(32'h0000_00AA); check(32'h0000_00AA, "AA");
    $display("PASS: [REQ_WB_READ_DATA]");
    $finish;
  end
endmodule
