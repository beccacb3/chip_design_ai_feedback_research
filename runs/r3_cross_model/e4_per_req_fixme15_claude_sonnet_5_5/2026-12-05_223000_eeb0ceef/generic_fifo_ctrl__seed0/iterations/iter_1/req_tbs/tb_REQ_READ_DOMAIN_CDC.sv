`timescale 1ns/1ps
module tb_REQ_READ_DOMAIN_CDC;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;

  generic_fifo_ctrl #(.AWIDTH(3), .CLOCK_CROSSING(1), .EARLY_READ(0)) dut(
    .wclk(wclk), .wrst_n(wrst_n), .wen(wen), .wfull(wfull),
    .walmost_full(walmost_full), .mem_wen(mem_wen), .mem_waddr(mem_waddr),
    .rclk(rclk), .rrst_n(rrst_n), .ren(ren), .rempty(rempty),
    .ralmost_empty(ralmost_empty), .mem_ren(mem_ren), .mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  integer i, n;
  reg mon_en = 0;
  reg [31:0] pm, prg;

  // Per-edge monitor: sync stage follows meta, rd_gray_reg follows rd_gray
  always @(posedge rclk) begin
    pm  = dut.wr_gray_meta;
    prg = dut.rd_gray;
    #1;
    if (mon_en && rrst_n) begin
      if (dut.wr_gray_sync !== pm[$bits(dut.wr_gray_sync)-1:0])
        $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync did not follow wr_gray_meta");
      if (dut.rd_gray_reg !== prg[$bits(dut.rd_gray_reg)-1:0])
        $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg did not capture rd_gray");
    end
  end

  task wr(input integer cnt);
    integer k;
    begin
      for (k=0;k<cnt;k=k+1) begin
        @(negedge wclk); wen = 1;
      end
      @(negedge wclk); wen = 0;
    end
  endtask

  task rd_edges(input integer cnt);
    begin repeat (cnt) @(posedge rclk); #1; end
  endtask

  task chk_reset_regs(input [255:0] tag);
    begin
      if (dut.rd_gray_reg !== 0) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg not zero in reset");
      if (dut.wr_gray_meta !== 0) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_meta not zero in reset");
      if (dut.wr_gray_sync !== 0) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync not zero in reset");
    end
  endtask

  initial begin
    wrst_n = 0; rrst_n = 0;
    repeat (4) @(posedge wclk);
    #1 wrst_n = 1;
    rd_edges(3);
    // read_domain_reset: regs cleared while reset held
    chk_reset_regs("init");
    if (rempty !== 1'b1) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] not empty in reset");
    @(negedge rclk); rrst_n = 1; mon_en = 1;
    rd_edges(2);
    if (rempty !== 1'b1) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] not empty after init");

    // write_pointer_crossing: measure edges from write pointer change
    wr(3);
    n = 0;
    while (dut.wr_gray_sync !== dut.wr_gray && n < 10) begin
      @(posedge rclk); #1; n = n + 1;
    end
    if (dut.wr_gray_sync !== dut.wr_gray)
      $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write pointer never crossed");
    if (n < 1)
      $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write gray crossed with no synchronizer delay");

    // write_pointer_settled
    rd_edges(6);
    if (dut.wr_gray_meta !== dut.wr_gray || dut.wr_gray_sync !== dut.wr_gray)
      $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] synchronizer not settled to wr_gray");
    if (rempty !== 1'b0) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rempty not low when settled");
    if (mem_waddr !== 4'd3) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] waddr mismatch");

    // read all 3, rd_gray_reg tracked by monitor
    @(negedge rclk); ren = 1;
    for (i=0;i<3;i=i+1) @(negedge rclk);
    ren = 0;
    rd_edges(3);
    if (rempty !== 1'b1) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rempty not set after reading all");
    if (mem_raddr !== 4'd3) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] raddr not 3 after reads");
    if (dut.rd_gray_reg !== dut.rd_gray) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg mismatch after reads");
    if (dut.rd_gray_reg === 0) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg stuck at zero after reads");

    // read_domain_reset with nonzero synchronizer content
    wr(4);
    rd_edges(8);
    if (rempty !== 1'b0) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] data not visible before reset test");
    if (dut.wr_gray_sync === 0) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync zero before reset test");
    #2 rrst_n = 0;
    #1;
    chk_reset_regs("async");
    if (rempty !== 1'b1) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rempty not set on async read reset");
    if (mem_raddr !== 4'd0) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] raddr not cleared by reset");
    rd_edges(4);
    chk_reset_regs("held");
    if (rempty !== 1'b1) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rempty low during reset");
    if (mem_raddr !== 4'd0) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] raddr nonzero during reset");
    if (ralmost_empty !== 1'b1) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] ralmost_empty low during reset");

    // re-synchronization after reset release
    @(negedge rclk); rrst_n = 1;
    n = 0;
    while (dut.wr_gray_sync !== dut.wr_gray && n < 10) begin
      @(posedge rclk); #1; n = n + 1;
    end
    if (dut.wr_gray_sync !== dut.wr_gray)
      $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write pointer not resynchronized after reset");
    if (n < 2)
      $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] resync after reset without two-stage delay");
    rd_edges(3);
    if (rempty !== 1'b0) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rempty not low after resync");

    $display("PASS: [REQ_READ_DOMAIN_CDC]");
    $finish;
  end

  initial begin
    #200000 $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] timeout");
  end
endmodule
