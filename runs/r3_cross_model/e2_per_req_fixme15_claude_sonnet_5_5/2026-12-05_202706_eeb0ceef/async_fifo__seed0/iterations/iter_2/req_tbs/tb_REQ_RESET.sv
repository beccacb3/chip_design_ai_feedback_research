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
      chk(empty===1'b0, "empty during read");
      chk(rd_data===exp, "read data mismatch");
      rd_en=1;
      @(negedge rd_clk); rd_en=0;
    end
  endtask

  task settle;
    begin
      repeat(8) @(posedge wr_clk);
      repeat(8) @(posedge rd_clk);
      #1;
    end
  endtask

  task rst_both;
    begin
      @(negedge wr_clk); wr_reset_n=0; rd_reset_n=0;
      repeat(4) @(posedge wr_clk);
      repeat(4) @(posedge rd_clk);
      @(negedge wr_clk); wr_reset_n=1; rd_reset_n=1;
      settle;
    end
  endtask

  task chk_init;
    begin
      chk(empty===1'b1, "empty not 1 after reset");
      chk(full===1'b0, "full not 0 after reset");
      chk(afull!==1'bx && afull!==1'bz, "afull X after reset");
      chk(aempty!==1'bx && aempty!==1'bz, "aempty X after reset");
    end
  endtask

  // fill with 4 values, check full, read back in order, check empty
  task run_normal(input [7:0] base);
    integer k;
    begin
      for (k=0;k<4;k=k+1) wr(base+k);
      settle;
      chk(full===1'b1, "full after 4 writes");
      chk(empty===1'b0, "empty after writes");
      for (k=0;k<4;k=k+1) rd(base+k);
      settle;
      chk(empty===1'b1, "empty after reads");
      chk(full===1'b0, "full after reads");
    end
  endtask

  integer i;
  initial begin
    rst_both;
    chk_init;

    // write_reset: write data, reset write domain
    wr(8'h11); wr(8'h22);
    settle;
    chk(empty===1'b0, "empty after pre-reset writes");
    @(negedge wr_clk); wr_reset_n=0;
    repeat(4) @(posedge wr_clk);
    #1;
    chk(full===1'b0, "full during write reset");
    @(negedge wr_clk); wr_reset_n=1;
    // restore pointer consistency by resetting read domain too
    rst_both;
    chk_init;
    run_normal(8'h30);

    // read_reset: fill, reset read domain
    for (i=0;i<4;i=i+1) wr(8'hA0+i);
    settle;
    chk(full===1'b1, "full not set when filled");
    @(negedge rd_clk); rd_reset_n=0;
    repeat(4) @(posedge rd_clk);
    #1;
    chk(empty===1'b1, "empty not 1 during read reset");
    @(negedge rd_clk); rd_reset_n=1;
    rst_both;
    chk_init;
    chk(full===1'b0, "full not cleared");

    // both_released: normal operation
    run_normal(8'h50);
    rst_both;
    chk_init;
    run_normal(8'h70);

    $display("PASS: [REQ_RESET]");
    $finish;
  end
endmodule
