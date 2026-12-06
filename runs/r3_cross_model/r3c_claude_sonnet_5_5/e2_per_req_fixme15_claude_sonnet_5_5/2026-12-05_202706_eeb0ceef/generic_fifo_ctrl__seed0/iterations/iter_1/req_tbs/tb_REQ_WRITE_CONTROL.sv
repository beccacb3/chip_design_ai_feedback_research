`timescale 1ns/1ps
module tb_REQ_WRITE_CONTROL;
  localparam AW = 3;
  localparam DEPTH = 8;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [AW:0] mem_waddr, mem_raddr;

  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  // read side driver (read-domain synchronous)
  reg rd_go = 0;
  always @(negedge rclk) ren <= rd_go && !rempty;

  reg [AW:0] exp_ptr;
  reg acc, chk_full;
  integer i, accepted;

  task fail(input string msg);
    begin $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s", msg); end
  endtask

  // one write-clock cycle; chk_full: model wfull assuming no reads
  task cyc(input w);
    begin
      @(negedge wclk);
      wen = w;
      #1;
      if (^wfull === 1'bx) fail("wfull is X");
      if (chk_full && (wfull !== (exp_ptr == DEPTH))) fail("wfull mismatch with no reads");
      acc = w && !wfull;
      if (mem_wen !== acc) fail("mem_wen mismatch (wen && !wfull)");
      if (mem_waddr !== exp_ptr) fail("mem_waddr not equal to write pointer before edge");
      @(posedge wclk);
      if (acc) begin exp_ptr = exp_ptr + 1'b1; accepted = accepted + 1; end
      #1;
      if (mem_waddr !== exp_ptr) fail("write pointer wrong after edge");
    end
  endtask

  // initial reset: asserted from time 0, held across clock edges
  task init_reset;
    begin
      wrst_n = 0; rrst_n = 0; wen = 0;
      repeat (3) @(posedge wclk);
      #1;
      if (mem_waddr !== 0) fail("write pointer not cleared by reset");
      @(negedge wclk);
      wrst_n = 1; rrst_n = 1;
      exp_ptr = 0;
      @(negedge wclk); #1;
      if (mem_waddr !== 0) fail("pointer nonzero after reset release");
      if (wfull !== 1'b0) fail("wfull set after reset");
    end
  endtask

  // async reset mid-operation (full reset of both domains)
  task async_reset;
    begin
      @(negedge wclk); #2;
      wrst_n = 0; rrst_n = 0; wen = 1;
      #1;
      if (mem_waddr !== 0) fail("async write reset did not clear pointer immediately");
      if (mem_wen !== 0 && wfull === 1'b1) fail("mem_wen during reset while full");
      @(posedge wclk); #1;
      if (mem_waddr !== 0) fail("pointer not held at 0 during reset");
      @(negedge wclk);
      wen = 0; wrst_n = 1; rrst_n = 1;
      exp_ptr = 0;
      @(negedge wclk); #1;
      if (mem_waddr !== 0) fail("pointer nonzero after second reset release");
    end
  endtask

  initial begin
    accepted = 0; chk_full = 1; exp_ptr = 0;
    init_reset;

    // write_disabled
    for (i=0;i<3;i=i+1) cyc(0);
    if (exp_ptr !== 0) fail("model ptr moved while disabled");

    // accepted_write until full
    for (i=0;i<DEPTH;i=i+1) cyc(1);
    if (accepted !== DEPTH) fail("not all writes accepted before full");
    @(negedge wclk); #1;
    if (wfull !== 1'b1) fail("wfull not asserted when full");

    // blocked_full_write
    for (i=0;i<4;i=i+1) begin
      cyc(1);
      if (mem_wen !== 0) fail("mem_wen while full");
    end
    if (accepted !== DEPTH) fail("write accepted while full");
    if (mem_waddr !== DEPTH) fail("pointer moved while full");

    // write disabled while full
    cyc(0);
    if (mem_wen !== 0) fail("mem_wen while disabled and full");

    // write_reset mid operation (while full)
    async_reset;
    if (wfull !== 1'b0) fail("wfull not cleared by reset");

    // partial writes then reset again
    for (i=0;i<3;i=i+1) cyc(1);
    if (mem_waddr !== 3) fail("pointer not 3 after 3 writes");
    async_reset;

    // write_pointer_wrap: concurrent reads, pointer passes 2*DEPTH
    chk_full = 0;
    accepted = 0;
    rd_go = 1;
    i = 0;
    while (accepted < 3*DEPTH + 3 && i < 2000) begin
      cyc(1);
      i = i + 1;
    end
    if (accepted < 3*DEPTH + 3) fail("could not complete wrapping writes");
    rd_go = 0;
    if (mem_waddr !== exp_ptr) fail("pointer wrap mismatch");

    // write disabled again
    for (i=0;i<3;i=i+1) cyc(0);

    $display("PASS: [REQ_WRITE_CONTROL]");
    $finish;
  end

  initial begin
    #500000;
    $fatal(1, "FAIL: [REQ_WRITE_CONTROL] timeout");
  end
endmodule
