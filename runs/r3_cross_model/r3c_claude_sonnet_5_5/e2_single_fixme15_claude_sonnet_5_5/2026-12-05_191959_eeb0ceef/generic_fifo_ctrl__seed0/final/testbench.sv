`timescale 1ns/1ps
module tb;
  localparam AW=3, DEPTH=8;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [AW:0] mem_waddr, mem_raddr;
  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));
  always #5 wclk=~wclk;
  always #7 rclk=~rclk;

  integer wptr=0, rptr=0, i;
  reg wacc, racc;
  always @(posedge wclk) if (wrst_n) begin
    if (wen && !wfull) wptr <= (wptr+1) % (2*DEPTH);
  end
  always @(posedge rclk) if (rrst_n) begin
    if (ren && !rempty) rptr <= (rptr+1) % (2*DEPTH);
  end

  task settle;
    begin
      @(negedge wclk); wen=0; ren=0;
      repeat(8) @(negedge wclk);
      repeat(8) @(negedge rclk);
    end
  endtask

  task check(input [255:0] tag);
    integer lvl;
    begin
      lvl = (wptr - rptr + 2*DEPTH) % (2*DEPTH);
      if (mem_waddr !== wptr[AW:0]) $fatal(1,"FAIL: [REQ_WRITE_CONTROL] waddr %0d exp %0d",mem_waddr,wptr);
      if (mem_raddr !== rptr[AW:0]) $fatal(1,"FAIL: [REQ_READ_CONTROL] raddr %0d exp %0d",mem_raddr,rptr);
      if (wfull !== (lvl==DEPTH)) $fatal(1,"FAIL: [REQ_WRITE_STATUS] wfull lvl %0d",lvl);
      if (walmost_full !== (lvl>=DEPTH-(DEPTH-2))) $fatal(1,"FAIL: [REQ_WRITE_STATUS] almost_full lvl %0d",lvl);
      if (rempty !== (lvl==0)) $fatal(1,"FAIL: [REQ_READ_STATUS] rempty lvl %0d",lvl);
      if (ralmost_empty !== (lvl<=1)) $fatal(1,"FAIL: [REQ_READ_STATUS] almost_empty lvl %0d",lvl);
    end
  endtask

  task do_write;
    begin
      @(negedge wclk); wen=1;
      #1;
      if (mem_wen !== (!wfull)) $fatal(1,"FAIL: [REQ_WRITE_CONTROL] mem_wen");
      @(negedge wclk); wen=0;
    end
  endtask

  task do_read;
    begin
      @(negedge rclk); ren=1;
      #1;
      if (mem_ren !== 1'b1) $fatal(1,"FAIL: [REQ_READ_CONTROL] mem_ren");
      @(negedge rclk); ren=0;
    end
  endtask

  initial begin
    #23; wrst_n=0; rrst_n=0;
    #20 @(negedge wclk); wrst_n=1; rrst_n=1;
    wptr=0; rptr=0;
    settle;
    check("reset");
    // idle: no write when disabled
    repeat(3) @(negedge wclk);
    settle; check("idle");
    for (i=0;i<DEPTH;i=i+1) begin
      do_write; settle; check("fill");
    end
    // blocked write when full
    @(negedge wclk); wen=1; #1;
    if (mem_wen !== 1'b0) $fatal(1,"FAIL: [REQ_WRITE_CONTROL] mem_wen when full");
    @(negedge wclk); wen=0;
    settle; check("blocked");
    for (i=0;i<DEPTH;i=i+1) begin
      do_read; settle; check("drain");
    end
    // empty read request
    @(negedge rclk); ren=1;
    @(negedge rclk); ren=0;
    settle; check("emptyread");
    // wrap
    for (i=0;i<20;i=i+1) begin
      do_write; do_write; settle; check("wrap w");
      do_read; settle; check("wrap r");
      do_read; settle; check("wrap r2");
    end
    // reset mid-use
    do_write; do_write; settle;
    @(negedge wclk); wrst_n=0; rrst_n=0;
    #1;
    @(negedge wclk); @(negedge rclk);
    wrst_n=1; rrst_n=1; wptr=0; rptr=0;
    settle; check("reset2");
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
