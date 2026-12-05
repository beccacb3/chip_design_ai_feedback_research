module tb_REQ_GRAY_ENCODING;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;

  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  function [3:0] g(input [3:0] b);
    g = b ^ (b >> 1);
  endfunction

  task chk;
    reg [3:0] wp, rp;
    begin
      wp = dut.wr_ptr; rp = dut.rd_ptr;
      if (dut.wr_gray !== g(wp))
        $fatal(1, "FAIL: [REQ_GRAY_ENCODING] wr_gray %b != gray(%b)", dut.wr_gray, wp);
      if (dut.rd_gray !== g(rp))
        $fatal(1, "FAIL: [REQ_GRAY_ENCODING] rd_gray %b != gray(%b)", dut.rd_gray, rp);
    end
  endtask

  integer i, k;
  reg [3:0] wcnt, rcnt;

  initial begin
    wcnt = 0; rcnt = 0;
    #33; wrst_n = 1; rrst_n = 1;
    #20;
    // zero pointers
    if (dut.wr_ptr !== 4'd0 || dut.rd_ptr !== 4'd0)
      $fatal(1, "FAIL: [REQ_GRAY_ENCODING] pointers not zero after reset");
    chk;
    if (dut.wr_gray !== 4'd0 || dut.rd_gray !== 4'd0)
      $fatal(1, "FAIL: [REQ_GRAY_ENCODING] gray of zero not zero");
    for (i = 0; i < 12; i = i + 1) begin
      // write one
      @(negedge wclk); wen = 1;
      @(negedge wclk); wen = 0;
      wcnt = wcnt + 1;
      #1;
      if (dut.wr_ptr !== wcnt)
        $fatal(1, "FAIL: [REQ_GRAY_ENCODING] wr_ptr mismatch");
      chk;
      if (dut.wr_ptr != 0 && dut.wr_gray === 4'd0)
        $fatal(1, "FAIL: [REQ_GRAY_ENCODING] nonzero wr gray zero");
      // let sync
      for (k = 0; k < 6; k = k + 1) @(posedge rclk);
      #1;
      if (rempty)
        $fatal(1, "FAIL: [REQ_GRAY_ENCODING] rempty stuck after write (sync gray)");
      // read one
      @(negedge rclk); ren = 1;
      @(negedge rclk); ren = 0;
      rcnt = rcnt + 1;
      #1;
      if (dut.rd_ptr !== rcnt)
        $fatal(1, "FAIL: [REQ_GRAY_ENCODING] rd_ptr mismatch");
      chk;
      for (k = 0; k < 6; k = k + 1) @(posedge rclk);
      #1;
      if (!rempty)
        $fatal(1, "FAIL: [REQ_GRAY_ENCODING] rempty not set after read all");
      for (k = 0; k < 6; k = k + 1) @(posedge wclk);
      #1;
      if (wfull)
        $fatal(1, "FAIL: [REQ_GRAY_ENCODING] wfull unexpected");
    end
    $display("PASS: [REQ_GRAY_ENCODING]");
    $finish;
  end
endmodule
