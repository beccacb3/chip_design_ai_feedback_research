module tb_REQ_READ_DOMAIN_CDC;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;
  generic_fifo_ctrl #(.AWIDTH(3),.CLOCK_CROSSING(1),.EARLY_READ(0)) dut(
    .wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),.walmost_full(walmost_full),
    .mem_wen(mem_wen),.mem_waddr(mem_waddr),.rclk(rclk),.rrst_n(rrst_n),.ren(ren),
    .rempty(rempty),.ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));
  always #5 wclk=~wclk;
  always #7 rclk=~rclk;

  integer n, i;

  task count_edges;
    begin
      n=0;
      while (rempty && n<8) begin
        @(posedge rclk); #1; n=n+1;
      end
    end
  endtask

  initial begin
    #33; @(negedge wclk); wrst_n=1; @(negedge rclk); rrst_n=1;
    @(negedge wclk);
    if (rempty!==1'b1) $fatal(1,"FAIL: [REQ_READ_DOMAIN_CDC] not empty after reset");
    // write pointer crossing
    for (i=0;i<3;i=i+1) begin wen=1; @(negedge wclk); end
    wen=0;
    @(posedge wclk); #1;
    count_edges;
    if (rempty) $fatal(1,"FAIL: [REQ_READ_DOMAIN_CDC] write pointer never crossed");
    // settled: rempty stays low
    repeat(3) begin @(posedge rclk); #1;
      if (rempty) $fatal(1,"FAIL: [REQ_READ_DOMAIN_CDC] rempty not settled low"); end
    // read domain reset
    #2; rrst_n=0; #1;
    if (rempty!==1'b1) $fatal(1,"FAIL: [REQ_READ_DOMAIN_CDC] rempty not 1 on read reset");
    repeat(4) begin @(posedge rclk); #1;
      if (rempty!==1'b1) $fatal(1,"FAIL: [REQ_READ_DOMAIN_CDC] rempty not held in reset"); end
    if (mem_raddr!==4'd0) $fatal(1,"FAIL: [REQ_READ_DOMAIN_CDC] raddr not cleared");
    // release; sync must refill after 2+ edges
    @(negedge rclk); rrst_n=1;
    @(posedge rclk); #1;
    if (rempty!==1'b1) $fatal(1,"FAIL: [REQ_READ_DOMAIN_CDC] sync too fast after reset (edge1)");
    count_edges;
    if (rempty) $fatal(1,"FAIL: [REQ_READ_DOMAIN_CDC] write ptr not re-synchronized");
    if (n>3) $fatal(1,"FAIL: [REQ_READ_DOMAIN_CDC] sync latency too long");
    // drain 3 entries
    @(negedge rclk);
    for (i=0;i<3;i=i+1) begin ren=1; @(negedge rclk); end
    ren=0;
    repeat(2) @(posedge rclk);
    #1;
    if (rempty!==1'b1) $fatal(1,"FAIL: [REQ_READ_DOMAIN_CDC] not empty after drain");
    if (wfull) $fatal(1,"FAIL: [REQ_READ_DOMAIN_CDC] unexpected wfull");
    $display("PASS: [REQ_READ_DOMAIN_CDC]");
    $finish;
  end
endmodule
