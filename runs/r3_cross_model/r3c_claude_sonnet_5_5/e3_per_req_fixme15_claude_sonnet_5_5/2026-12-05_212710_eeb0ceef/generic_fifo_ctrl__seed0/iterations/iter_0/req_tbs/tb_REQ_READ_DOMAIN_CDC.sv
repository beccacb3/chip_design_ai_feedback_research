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

  integer i;

  task fail(input [255:0] msg);
    begin
      $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] %0s", msg);
    end
  endtask

  task rclks(input integer n);
    integer k;
    begin
      for (k = 0; k < n; k = k + 1) @(negedge rclk);
    end
  endtask

  task wwrite(input integer n);
    integer k;
    begin
      for (k = 0; k < n; k = k + 1) begin
        @(negedge wclk); wen = 1;
      end
      @(negedge wclk); wen = 0;
    end
  endtask

  task do_reset;
    begin
      wen = 0; ren = 0;
      #3 wrst_n = 0; rrst_n = 0;
      #40 wrst_n = 1; rrst_n = 1;
      rclks(2);
    end
  endtask

  initial begin
    do_reset;
    // Initial state after reset
    if (rempty !== 1'b1) fail("rempty not 1 after reset");
    if (mem_raddr !== 4'd0) fail("raddr not 0 after reset");

    // write_pointer_crossing: single write must not appear immediately
    @(negedge wclk); wen = 1;
    @(negedge wclk); wen = 0;
    if (mem_waddr !== 4'd1) fail("write ptr not 1");
    // Crossing delay: pointer visible after <=3 rclk edges; check rempty falls
    begin : waitblk
      integer cnt;
      cnt = 0;
      while (rempty === 1'b1 && cnt < 6) begin
        @(negedge rclk); cnt = cnt + 1;
      end
      if (rempty !== 1'b0) fail("write pointer did not cross to read domain");
      if (cnt < 1) fail("write pointer crossed without sync delay");
    end

    // write_pointer_settled: write more, wait, check status
    wwrite(3);
    rclks(6);
    if (mem_waddr !== 4'd4) fail("write ptr not 4");
    if (rempty !== 1'b0) fail("rempty should be 0 when settled");
    if (ralmost_empty !== 1'b0) fail("ralmost_empty should be 0 with level 4");

    // read_domain_reset: reset read domain asynchronously with data pending
    #2 rrst_n = 0;
    #1;
    if (mem_raddr !== 4'd0) fail("raddr not cleared by rrst");
    #20;
    rrst_n = 1;
    rclks(1);
    // Synchronizer cleared: write pointer appears as 0 right after reset
    if (rempty !== 1'b1) fail("rempty not 1 after read reset (sync cleared)");
    // Write pointer propagates again
    rclks(5);
    if (rempty !== 1'b0) fail("write ptr did not re-cross after read reset");
    if (ralmost_empty !== 1'b0) fail("ralmost_empty wrong after recross");

    // Drain: read 4 entries
    for (i = 0; i < 4; i = i + 1) begin
      @(negedge rclk); ren = 1;
    end
    @(negedge rclk); ren = 0;
    rclks(2);
    if (mem_raddr !== 4'd4) fail("raddr not 4 after reads");
    if (rempty !== 1'b1) fail("rempty not 1 after draining");

    $display("PASS: [REQ_READ_DOMAIN_CDC]");
    $finish;
  end
endmodule
