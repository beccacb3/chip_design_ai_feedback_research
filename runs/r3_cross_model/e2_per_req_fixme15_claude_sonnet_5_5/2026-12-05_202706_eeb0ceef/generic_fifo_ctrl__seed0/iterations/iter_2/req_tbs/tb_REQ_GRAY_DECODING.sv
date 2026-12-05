module tb_REQ_GRAY_DECODING;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;
  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));
  always #5 wclk=~wclk;
  always #7 rclk=~rclk;

  integer level;
  integer i;

  task settle; begin repeat(6) @(posedge wclk); repeat(6) @(posedge rclk); end endtask

  task chk(input integer lvl);
  begin
    settle;
    if (rempty !== (lvl==0)) $fatal(1,"FAIL: [REQ_GRAY_DECODING] rempty wrong at level %0d",lvl);
    if (wfull !== (lvl==8)) $fatal(1,"FAIL: [REQ_GRAY_DECODING] wfull wrong at level %0d",lvl);
    if (lvl==0 && ralmost_empty !== 1'b1) $fatal(1,"FAIL: [REQ_GRAY_DECODING] ralmost_empty not set at level 0");
    if (lvl>=4 && lvl<8 && (ralmost_empty !== 1'b0)) $fatal(1,"FAIL: [REQ_GRAY_DECODING] ralmost_empty set at level %0d",lvl);
  end endtask

  task wr1; begin
    @(negedge wclk); wen=1; @(negedge wclk); wen=0; level=level+1;
  end endtask
  task rd1; begin
    @(negedge rclk); ren=1; @(negedge rclk); ren=0; level=level-1;
  end endtask

  initial begin
    level=0;
    repeat(3) @(posedge wclk);
    wrst_n=1; rrst_n=1;
    chk(0);
    // write gray nonzero: step up to full
    for (i=0;i<8;i=i+1) begin wr1; chk(level); end
    // read gray nonzero: drain, wrapping pointers
    for (i=0;i<8;i=i+1) begin rd1; chk(level); end
    // wrap: pointers 8..16
    for (i=0;i<8;i=i+1) begin wr1; chk(level); end
    for (i=0;i<8;i=i+1) begin rd1; chk(level); end
    // interleaved with offset pointers
    for (i=0;i<5;i=i+1) begin wr1; chk(level); end
    for (i=0;i<5;i=i+1) begin rd1; chk(level); end
    for (i=0;i<8;i=i+1) begin wr1; chk(level); end
    for (i=0;i<8;i=i+1) begin rd1; chk(level); end
    chk(0);
    $display("PASS: [REQ_GRAY_DECODING]");
    $finish;
  end
endmodule
