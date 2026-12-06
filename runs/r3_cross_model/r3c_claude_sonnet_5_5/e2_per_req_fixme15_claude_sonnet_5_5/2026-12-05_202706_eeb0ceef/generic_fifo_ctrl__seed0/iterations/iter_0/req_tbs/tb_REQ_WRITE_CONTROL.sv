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

  reg [AW:0] exp_ptr;
  reg pre_full, pre_wen, acc;
  integer i;

  task fail(input [255:0] msg);
    begin $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %0s", msg); end
  endtask

  // one write-clock cycle with given wen
  task cyc(input w);
    begin
      @(negedge wclk);
      wen = w;
      #1;
      pre_full = wfull;
      pre_wen = w;
      acc = w && !pre_full;
      if (mem_wen !== acc) fail("mem_wen mismatch");
      if (mem_waddr !== exp_ptr) fail("mem_waddr not equal to pointer before edge");
      @(posedge wclk);
      if (acc) exp_ptr = exp_ptr + 1'b1;
      #2;
      if (mem_waddr !== exp_ptr) fail("write pointer wrong after edge");
    end
  endtask

  task do_reset;
    begin
      #3 wrst_n = 0; rrst_n = 0;
      #2;
      if (mem_waddr !== 0) fail("write pointer not cleared by reset");
      repeat (3) @(negedge wclk);
      wrst_n = 1; rrst_n = 1;
      exp_ptr = 0;
      @(negedge wclk);
      if (mem_waddr !== 0) fail("pointer nonzero after reset release");
    end
  endtask

  initial begin
    do_reset;
    if (wfull !== 0) fail("wfull after reset");
    // write disabled
    for (i=0;i<3;i=i+1) cyc(0);
    // accepted writes
    for (i=0;i<DEPTH;i=i+1) begin
      cyc(1);
      if (mem_waddr !== exp_ptr) fail("addr mismatch");
    end
    @(negedge wclk); #1;
    if (wfull !== 1) fail("wfull not asserted when full");
    // blocked writes
    for (i=0;i<4;i=i+1) begin
      cyc(1);
      if (mem_wen !== 0) fail("mem_wen while full");
    end
    if (exp_ptr !== DEPTH) fail("pointer moved while full");
    // write disabled while full
    cyc(0);
    // reset mid operation
    do_reset;
    for (i=0;i<3;i=i+1) cyc(1);
    #3 wrst_n = 0; #2;
    if (mem_waddr !== 0) fail("async write reset failed");
    @(negedge wclk); wrst_n = 1; exp_ptr = 0;
    @(negedge wclk);
    // wrap: write and read concurrently
    for (i=0;i<4*DEPTH;i=i+1) begin
      @(negedge rclk);
      ren = !rempty;
      cyc(1);
    end
    ren = 0;
    // pointer pass wrap check: exp_ptr is modulo 2*DEPTH by width
    if (mem_waddr !== exp_ptr) fail("pointer wrap mismatch");
    // write disabled again
    for (i=0;i<3;i=i+1) cyc(0);
    $display("PASS: [REQ_WRITE_CONTROL]");
    $finish;
  end

  initial begin
    #200000;
    $fatal(1, "FAIL: [REQ_WRITE_CONTROL] timeout");
  end
endmodule
