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

  // Write n entries, only when model says not full
  task wr(input integer n);
    integer j;
    begin
      for (j=0;j<n;j=j+1) begin
        @(negedge wclk);
        if (((wp-rp+16)%16) < 8) begin wen=1; wp=(wp+1)%16; end
        @(negedge wclk); wen=0;
      end
    end
  endtask

  // Read n entries, only when model says not empty
  task rd(input integer n);
    integer j;
    begin
      for (j=0;j<n;j=j+1) begin
        @(negedge rclk);
        if (((wp-rp+16)%16) > 0) begin ren=1; rp=(rp+1)%16; end
        @(negedge rclk); ren=0;
      end
    end
  endtask

  task settle;
    begin repeat(8) @(negedge wclk); repeat(8) @(negedge rclk); end
  endtask

  task check;
    integer lv;
    begin
      settle;
      lv = (wp - rp + 16) % 16;
      if (rempty !== (lv==0)) $fatal(1, "FAIL: [REQ_GRAY_DECODING] rempty mismatch (write gray decode) level=%0d wp=%0d rp=%0d", lv, wp, rp);
      if (wfull !== (lv==8)) $fatal(1, "FAIL: [REQ_GRAY_DECODING] wfull mismatch (read gray decode) level=%0d wp=%0d rp=%0d", lv, wp, rp);
      if (lv==0 && ralmost_empty !== 1'b1) $fatal(1, "FAIL: [REQ_GRAY_DECODING] ralmost_empty not set when empty");
      if (lv==8 && walmost_full !== 1'b1) $fatal(1, "FAIL: [REQ_GRAY_DECODING] walmost_full not set when full");
    end
  endtask

  initial begin
    repeat(4) @(negedge wclk);
    wrst_n=1; rrst_n=1;
    settle;
    check;
    for (k=0;k<4;k=k+1) begin
      for (i=0;i<8;i=i+1) begin wr(1); check; end
      for (i=0;i<8;i=i+1) begin rd(1); check; end
    end
    for (k=1;k<=8;k=k+1) begin
      wr(k); check;
      rd(k); check;
    end
    for (k=0;k<12;k=k+1) begin
      wr(3); check;
      rd(2); check;
      rd(1); check;
    end
    $display("PASS: [REQ_GRAY_DECODING]");
    $finish;
  end
endmodule
