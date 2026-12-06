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

  integer i, n, reads;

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

  task do_reset;
    begin
      #3 rrst_n = 0;
      #1;
      rd_edges(3);
      rrst_n = 0;
    end
  endtask

  initial begin
    wrst_n = 0; rrst_n = 0;
    repeat (4) @(posedge wclk);
    #1 wrst_n = 1;
    @(negedge rclk); rrst_n = 1;
    rd_edges(2);
    if (rempty !== 1'b1) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] not empty after init");

    // crossing: write 3 entries
    wr(3);
    n = 0;
    for (i=0;i<8 && rempty===1'b1;i=i+1) begin rd_edges(1); n=n+1; end
    if (rempty !== 1'b0) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write pointer never crossed");
    if (n < 2) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write pointer crossed without synchronizer delay");

    // settled
    rd_edges(6);
    if (rempty !== 1'b0) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rempty not low when settled");
    if (mem_waddr !== 4'd3) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] waddr mismatch");

    // read all 3
    reads = 0;
    @(negedge rclk); ren = 1;
    for (i=0;i<3;i=i+1) begin
      @(negedge rclk);
      reads = reads + 1;
    end
    ren = 0;
    rd_edges(2);
    if (rempty !== 1'b1) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rempty not set after reading all");
    if (mem_raddr !== 4'd3) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] raddr not 3 after reads");

    // reset scenario: write more, make visible, then reset read domain
    wr(4);
    rd_edges(8);
    if (rempty !== 1'b0) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] data not visible before reset test");
    #2 rrst_n = 0;
    #1;
    if (rempty !== 1'b1) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rempty not set on async read reset");
    if (mem_raddr !== 4'd0) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] raddr not cleared by reset");
    rd_edges(4);
    if (rempty !== 1'b1) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rempty low during reset");
    if (mem_raddr !== 4'd0) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] raddr nonzero during reset");
    if (ralmost_empty !== 1'b1) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] ralmost_empty low during reset");

    $display("PASS: [REQ_READ_DOMAIN_CDC]");
    $finish;
  end

  initial begin
    #200000 $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] timeout");
  end
endmodule
