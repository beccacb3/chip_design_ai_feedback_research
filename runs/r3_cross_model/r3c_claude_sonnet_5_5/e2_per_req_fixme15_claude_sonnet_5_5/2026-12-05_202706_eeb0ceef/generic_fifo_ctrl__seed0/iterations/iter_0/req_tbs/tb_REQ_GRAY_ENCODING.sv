module tb_REQ_GRAY_ENCODING;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;
  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));
  always #5 wclk=~wclk;
  always #7 rclk=~rclk;

  integer count, i, k;

  task settle;
    begin repeat(8) @(negedge wclk); repeat(8) @(negedge rclk); end
  endtask

  task do_write;
    begin
      @(negedge wclk); wen=1;
      @(negedge wclk); wen=0;
      count=count+1;
    end
  endtask

  task do_read;
    begin
      @(negedge rclk); ren=1;
      @(negedge rclk); ren=0;
      count=count-1;
    end
  endtask

  task check;
    begin
      settle;
      if (rempty !== (count==0))
        $fatal(1, "FAIL: [REQ_GRAY_ENCODING] rempty wrong at count %0d", count);
      if (wfull !== (count==8))
        $fatal(1, "FAIL: [REQ_GRAY_ENCODING] wfull wrong at count %0d", count);
    end
  endtask

  initial begin
    count=0;
    repeat(3) @(negedge wclk);
    wrst_n=1; rrst_n=1;
    settle;
    check; // zero pointers
    for (k=0;k<4;k=k+1) begin
      // fill step by step (nonzero write pointers)
      for (i=0;i<8;i=i+1) begin do_write; check; end
      // drain step by step (nonzero read pointers)
      for (i=0;i<8;i=i+1) begin do_read; check; end
      // partial offset so pointers shift each pass
      for (i=0;i<=k;i=i+1) begin do_write; check; end
      for (i=0;i<=k;i=i+1) begin do_read; check; end
    end
    $display("PASS: [REQ_GRAY_ENCODING]");
    $finish;
  end
endmodule
