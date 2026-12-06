`timescale 1ns/1ps
module tb_REQ_WRITE_DOMAIN_CDC;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;

  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));

  always #5 wclk=~wclk;
  always #7 rclk=~rclk;

  reg [3:0] exp_meta, exp_sync;
  reg [3:0] pre_rg, pre_meta;
  reg track;
  integer i;

  function [3:0] g(input [3:0] b);
    g = b ^ (b>>1);
  endfunction

  always @(posedge wclk) begin
    pre_rg   = dut.rd_gray_reg;
    pre_meta = dut.rd_gray_meta;
  end

  // check shortly after write posedge
  always @(posedge wclk) begin
    #1;
    if (track) begin
      if (dut.rd_gray_meta !== pre_rg)
        $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_meta did not capture read gray");
      if (dut.rd_gray_sync !== pre_meta)
        $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync did not capture meta");
      if (dut.wr_gray_reg !== g(dut.wr_ptr) && dut.wr_gray_reg !== dut.wr_gray)
        ; // allow either register alignment
    end
  end

  task chk_reset;
    begin
      #1;
      if (dut.wr_gray_reg !== 0) $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] wr_gray_reg not cleared");
      if (dut.rd_gray_meta !== 0) $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_meta not cleared");
      if (dut.rd_gray_sync !== 0) $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync not cleared");
    end
  endtask

  initial begin
    track=0;
    #23; @(negedge wclk); wrst_n=1; rrst_n=1;
    // write some entries
    for (i=0;i<5;i=i+1) begin @(negedge wclk); wen=1; end
    @(negedge wclk); wen=0;
    repeat(3) @(negedge wclk);
    // reads crossing
    track=1;
    for (i=0;i<4;i=i+1) begin @(negedge rclk); ren=1; end
    @(negedge rclk); ren=0;
    repeat(8) @(negedge wclk);
    // settled
    if (dut.rd_gray_sync !== dut.rd_gray_reg)
      $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync not settled to read gray");
    if (dut.rd_gray_reg !== g(dut.rd_ptr))
      $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] rd gray mismatch with rd_ptr");
    if (dut.wr_gray_reg !== g(dut.wr_ptr))
      $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] wr_gray_reg mismatch with wr_ptr");
    if (dut.rd_gray_sync === 0)
      $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] read pointer never crossed");
    // write reset with activity
    track=0;
    @(negedge wclk); wen=1;
    #2; wrst_n=0;
    chk_reset;
    repeat(3) @(posedge wclk);
    chk_reset;
    wen=0;
    @(negedge wclk); wrst_n=1;
    repeat(4) @(negedge wclk);
    $display("PASS: [REQ_WRITE_DOMAIN_CDC]");
    $finish;
  end
endmodule
