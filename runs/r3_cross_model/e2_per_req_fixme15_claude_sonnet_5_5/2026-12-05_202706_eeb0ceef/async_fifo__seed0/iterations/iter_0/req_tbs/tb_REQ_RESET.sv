`timescale 1ns/1ps
module tb_REQ_RESET;
  reg wr_clk=0, rd_clk=0, wr_reset_n=0, rd_reset_n=0, wr_en=0, rd_en=0;
  reg [7:0] wr_data=0;
  wire [7:0] rd_data;
  wire full, empty, afull, aempty;

  async_fifo dut(.wr_clk(wr_clk), .wr_reset_n(wr_reset_n), .wr_en(wr_en),
    .wr_data(wr_data), .full(full), .afull(afull), .rd_clk(rd_clk),
    .rd_reset_n(rd_reset_n), .rd_en(rd_en), .empty(empty), .aempty(aempty),
    .rd_data(rd_data));

  always #5 wr_clk = ~wr_clk;
  always #7 rd_clk = ~rd_clk;

  task chk(input cond, input [255:0] msg);
    begin
      if (!cond) $fatal(1, "FAIL: [REQ_RESET] %0s", msg);
    end
  endtask

  task wr(input [7:0] d);
    begin
      @(negedge wr_clk); wr_en=1; wr_data=d;
      @(negedge wr_clk); wr_en=0;
    end
  endtask

  task rd(input [7:0] exp);
    begin
      @(negedge rd_clk);
      chk(!empty, "empty during read");
      chk(rd_data===exp, "read data mismatch");
      rd_en=1;
      @(negedge rd_clk); rd_en=0;
    end
  endtask

  task rst_both;
    begin
      #1 wr_reset_n=0; rd_reset_n=0;
      repeat(4) @(posedge wr_clk);
      repeat(4) @(posedge rd_clk);
      #1 wr_reset_n=1; rd_reset_n=1;
      repeat(8) @(posedge wr_clk);
      repeat(8) @(posedge rd_clk);
    end
  endtask

  task chk_init(input [255:0] w);
    begin
      #1;
      chk(empty===1'b1, "empty not 1 after reset");
      chk(full===1'b0, "full not 0 after reset");
      chk(afull===1'b0, "afull not 0 after reset");
      chk(aempty===1'b1, "aempty not 1 after reset");
    end
  endtask

  integer i;
  initial begin
    // initial reset
    rst_both;
    chk_init("init");

    // write_reset: write some, reset write domain
    wr(8'h11); wr(8'h22);
    #1 wr_reset_n=0;
    repeat(3) @(posedge wr_clk);
    #1;
    chk(full===1'b0, "full during write reset");
    chk(afull===1'b0, "afull during write reset");
    wr_reset_n=1;
    // restore consistency
    rst_both;
    chk_init("wr_reset");

    // read_reset: fill, reset read domain
    for (i=0;i<4;i=i+1) wr(8'hA0+i);
    repeat(8) @(posedge wr_clk);
    chk(full===1'b1, "full not set when filled");
    #1 rd_reset_n=0;
    repeat(3) @(posedge rd_clk);
    #1;
    chk(empty===1'b1, "empty not 1 during read reset");
    chk(aempty===1'b1, "aempty not 1 during read reset");
    rd_reset_n=1;
    rst_both;
    chk_init("rd_reset");
    chk(full===1'b0, "full not cleared");

    // both_released: normal operation
    for (i=0;i<4;i=i+1) wr(8'h50+i);
    repeat(8) @(posedge wr_clk);
    repeat(8) @(posedge rd_clk);
    chk(full===1'b1, "full after 4 writes");
    chk(empty===1'b0, "empty after writes");
    for (i=0;i<4;i=i+1) rd(8'h50+i);
    repeat(8) @(posedge rd_clk);
    chk(empty===1'b1, "empty after reads");

    $display("PASS: [REQ_RESET]");
    $finish;
  end
endmodule
