`timescale 1ns/1ps
module tb_REQ_GRAY_DECODING;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;
  integer wp=0, rp=0, i, k;

  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));

  always #5 wclk=~wclk;
  always #7 rclk=~rclk;

  // Write n entries (only if not full), tracking expected pointer
  task wr(input integer n);
    integer j;
    begin
      for (j=0;j<n;j=j+1) begin
        @(negedge wclk);
        if (wfull !== 1'b1) begin wen=1; wp=(wp+1)%16; end else wen=0;
        @(negedge wclk); wen=0;
      end
    end
  endtask

  task rd(input integer n);
    integer j;
    begin
      for (j=0;j<n;j=j+1) begin
        @(negedge rclk);
        if (rempty !== 1'b1) begin ren=1; rp=(rp+1)%16; end else ren=0;
        @(negedge rclk); ren=0;
      end
    end
  endtask

  task settle;
    begin repeat(8) @(negedge wclk); repeat(8) @(negedge rclk); end
  endtask

  // Check flags that depend on decoded Gray pointers
  task check;
    integer lv;
    begin
      settle;
      lv = (wp - rp + 16) % 16;
      if (rempty !== (lv==0)) $fatal(1, "FAIL: [REQ_GRAY_DECODING] rempty mismatch (write gray decode) level=%0d wp=%0d rp=%0d", lv, wp, rp);
      if (wfull !== (lv==8)) $fatal(1, "FAIL: [REQ_GRAY_DECODING] wfull mismatch (read gray decode) level=%0d wp=%0d rp=%0d", lv, wp, rp);
      if (lv==0 && ralmost_empty !== 1'b1) $fatal(1, "FAIL: [REQ_GRAY_DECODING] ralmost_empty not set when empty");
      if (lv>=3 && ralmost_empty !== 1'b0) $fatal(1, "FAIL: [REQ_GRAY_DECODING] ralmost_empty set at level %0d", lv);
      if (lv<=4 && walmost_full !== 1'b0) $fatal(1, "FAIL: [REQ_GRAY_DECODING] walmost_full set at level %0d", lv);
      if (lv==8 && walmost_full !== 1'b1) $fatal(1, "FAIL: [REQ_GRAY_DECODING] walmost_full not set when full");
    end
  endtask

  initial begin
    repeat(4) @(negedge wclk);
    wrst_n=1; rrst_n=1;
    settle;
    // zero Gray codes in both domains
    check;
    if (rempty !== 1'b1) $fatal(1, "FAIL: [REQ_GRAY_DECODING] rempty not 1 with zero write gray");
    if (wfull !== 1'b0) $fatal(1, "FAIL: [REQ_GRAY_DECODING] wfull not 0 with zero read gray");
    // fill/drain cycles walk pointers through all 16 Gray values, repeated for wrap
    for (k=0;k<4;k=k+1) begin
      for (i=0;i<8;i=i+1) begin wr(1); check; end
      if (wfull !== 1'b1) $fatal(1, "FAIL: [REQ_GRAY_DECODING] not full after 8 writes");
      for (i=0;i<8;i=i+1) begin rd(1); check; end
      if (rempty !== 1'b1) $fatal(1, "FAIL: [REQ_GRAY_DECODING] not empty after drain");
    end
    // partial levels with nonzero pointers
    for (k=1;k<=8;k=k+1) begin
      wr(k); check;
      rd(k); check;
    end
    // staggered: leave residual level
    for (k=0;k<12;k=k+1) begin
      wr(3); check;
      rd(2); check;
      rd(1); check;
    end
    $display("PASS: [REQ_GRAY_DECODING]");
    $finish;
  end
endmodule
