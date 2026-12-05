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

  task fail(input [255:0] m);
    $fatal(1, "FAIL: [REQ_GRAY_DECODING] %0s", m);
  endtask

  task wr(input integer n);
    integer j;
    begin
      for (j=0;j<n;j=j+1) begin
        @(negedge wclk);
        if (!wfull) begin wen=1; wp=(wp+1)%16; end else wen=0;
        @(negedge wclk); wen=0;
      end
    end
  endtask

  task rd(input integer n);
    integer j;
    begin
      for (j=0;j<n;j=j+1) begin
        @(negedge rclk);
        if (!rempty) begin ren=1; rp=(rp+1)%16; end else ren=0;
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
      if (rempty !== (lv==0)) fail("rempty mismatch (write gray decode)");
      if (ralmost_empty !== (lv<=1)) fail("ralmost_empty mismatch");
      if (wfull !== (lv==8)) fail("wfull mismatch (read gray decode)");
      if (walmost_full !== (lv>=6)) fail("walmost_full mismatch");
      if (mem_waddr !== wp[3:0]) fail("mem_waddr mismatch");
      if (mem_raddr !== rp[3:0]) fail("mem_raddr mismatch");
    end
  endtask

  initial begin
    repeat(4) @(negedge wclk);
    wrst_n=1; rrst_n=1;
    settle;
    // zero gray in both domains
    if (rempty !== 1'b1) fail("rempty not 1 with zero write gray");
    if (wfull !== 1'b0) fail("wfull not 0 with zero read gray");
    check;
    // nonzero write gray: step through each value
    for (i=0;i<8;i=i+1) begin wr(1); check; end
    // full
    check;
    if (wfull !== 1'b1) fail("not full");
    // nonzero read gray, drain one at a time
    for (i=0;i<8;i=i+1) begin rd(1); check; end
    if (rempty !== 1'b1) fail("not empty after drain");
    // wrap-around sweeps
    for (k=0;k<20;k=k+1) begin
      wr(1+(k%8)); check;
      rd(1+(k%8)); check;
    end
    // partial levels
    for (k=1;k<=8;k=k+1) begin
      wr(k); check;
      rd(k); check;
    end
    $display("PASS: [REQ_GRAY_DECODING]");
    $finish;
  end
endmodule
