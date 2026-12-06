`timescale 1ns/1ps
module tb_REQ_WRITE_DOMAIN_CDC;
  localparam AW = 3;
  localparam DEPTH = 8;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [AW:0] mem_waddr, mem_raddr;

  generic_fifo_ctrl #(.AWIDTH(AW), .CLOCK_CROSSING(1), .EARLY_READ(0)) dut(
    .wclk(wclk), .wrst_n(wrst_n), .wen(wen), .wfull(wfull),
    .walmost_full(walmost_full), .mem_wen(mem_wen), .mem_waddr(mem_waddr),
    .rclk(rclk), .rrst_n(rrst_n), .ren(ren), .rempty(rempty),
    .ralmost_empty(ralmost_empty), .mem_ren(mem_ren), .mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  integer i;

  task fail(input [255*8:1] msg);
    begin
      $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] %0s", msg);
    end
  endtask

  task wcyc(input integer n);
    begin repeat (n) @(negedge wclk); end
  endtask

  task do_reset;
    begin
      wen = 0; ren = 0;
      #3 wrst_n = 0; rrst_n = 0;
      #30 wrst_n = 1; rrst_n = 1;
      @(negedge wclk);
    end
  endtask

  task fill;
    begin
      wen = 1;
      for (i = 0; i < 20 && !wfull; i = i + 1) @(negedge wclk);
      wen = 0;
      @(negedge wclk);
      if (!wfull) fail("FIFO did not become full");
    end
  endtask

  task read_one;
    begin
      @(negedge rclk);
      ren = 1;
      @(negedge rclk);
      ren = 0;
    end
  endtask

  initial begin
    // initial reset
    do_reset;
    if (wfull) fail("wfull set after reset");
    if (mem_waddr !== 0) fail("waddr not 0 after reset");

    // write_domain_reset
    fill;
    if (mem_waddr[AW-1:0] !== 0 && mem_waddr !== DEPTH) fail("unexpected waddr when full");
    #2 wrst_n = 0;
    #1;
    if (wfull) fail("wfull not cleared asynchronously by wrst_n");
    if (mem_waddr !== 0) fail("waddr not cleared by wrst_n");
    #20 wrst_n = 1;
    rrst_n = 0; #20 rrst_n = 1;
    wcyc(4);
    if (wfull) fail("wfull set after write reset");
    if (walmost_full) fail("walmost_full set after write reset");

    // read_pointer_crossing
    do_reset;
    fill;
    read_one;
    // read pointer has not yet crossed
    if (!wfull) begin
      // allow only if sync delay already elapsed (should not be)
      fail("wfull dropped before synchronizer delay");
    end
    begin : wait_clear
      integer k;
      k = 0;
      while (wfull && k < 10) begin
        @(negedge wclk);
        k = k + 1;
      end
      if (wfull) fail("wfull never cleared after read crossing");
      if (k < 1) fail("read pointer crossed with no delay");
    end

    // read_pointer_settled
    wcyc(5);
    if (wfull) fail("wfull set after settled read");
    // drain all
    for (i = 0; i < DEPTH-1; i = i + 1) read_one;
    wcyc(6);
    if (wfull) fail("wfull set after drain");
    if (walmost_full) fail("walmost_full set after drain");
    // can refill fully
    fill;
    if (!wfull) fail("cannot refill after settle");

    $display("PASS: [REQ_WRITE_DOMAIN_CDC]");
    $finish;
  end
endmodule
