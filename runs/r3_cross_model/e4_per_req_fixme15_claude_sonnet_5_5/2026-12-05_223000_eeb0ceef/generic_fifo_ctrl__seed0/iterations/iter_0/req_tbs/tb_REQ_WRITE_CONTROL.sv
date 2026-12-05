`timescale 1ns/1ps
module tb_REQ_WRITE_CONTROL;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;
  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));
  always #5 wclk=~wclk;
  always #7 rclk=~rclk;

  reg [3:0] exp_ptr;
  integer i;

  task fail(input [255:0] m);
    begin $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %0s", m); end
  endtask

  // one write-clock cycle: drive at negedge, check before posedge, update model
  task cyc(input w);
    reg full_s;
    begin
      @(negedge wclk);
      wen = w;
      #3;
      full_s = wfull;
      if (mem_waddr !== exp_ptr) fail("mem_waddr != expected pointer");
      if (mem_wen !== (w && !full_s)) fail("mem_wen mismatch");
      @(posedge wclk);
      #1;
      if (w && !full_s) exp_ptr = exp_ptr + 1;
      if (mem_waddr !== exp_ptr) fail("pointer update mismatch");
    end
  endtask

  initial begin
    // write_reset
    #12;
    if (mem_waddr !== 4'd0) fail("pointer not zero in reset");
    if (mem_wen !== 1'b0) fail("mem_wen in reset");
    wrst_n = 1; rrst_n = 1; exp_ptr = 0;
    // write_disabled
    for (i=0;i<4;i=i+1) cyc(0);
    // accepted_write
    for (i=0;i<3;i=i+1) begin cyc(1); if (wfull) fail("unexpected full"); end
    // mid-run reset
    @(negedge wclk); wen=0; #1; wrst_n=0; #1;
    if (mem_waddr !== 4'd0) fail("async reset did not clear pointer");
    @(negedge wclk); wrst_n=1; exp_ptr=0;
    cyc(0);
    // fill to full
    for (i=0;i<8;i=i+1) cyc(1);
    if (exp_ptr !== 4'd8) fail("model fill count");
    repeat(2) @(posedge wclk);
    #1;
    if (wfull !== 1'b1) fail("wfull not asserted after 8 writes");
    // blocked_full_write
    for (i=0;i<4;i=i+1) begin
      cyc(1);
      if (exp_ptr !== 4'd8) fail("pointer moved while full");
    end
    // write_disabled while full
    cyc(0);
    // write_pointer_wrap: free space via reads, keep writing
    ren = 1;
    for (i=0;i<60;i=i+1) cyc(1);
    ren = 0;
    for (i=0;i<20;i=i+1) cyc(i%2);
    // ensure wrap occurred: model pointer is 4 bits, so wraps naturally
    $display("PASS: [REQ_WRITE_CONTROL]");
    $finish;
  end
endmodule
