module tb_REQ_WRITE_CONTROL;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;

  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  reg [3:0] exp_ptr;

  task automatic fail(input [255:0] msg);
    $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %0s", msg);
  endtask

  // one write cycle with given wen; checks before and after the edge
  task automatic cyc(input w);
    reg exp_we;
    reg was_full;
    begin
      @(negedge wclk);
      wen = w;
      #1;
      was_full = wfull;
      exp_we = w && !was_full;
      if (mem_wen !== exp_we) fail("mem_wen mismatch");
      if (mem_waddr !== exp_ptr) fail("mem_waddr != write pointer");
      @(posedge wclk);
      #1;
      if (exp_we) exp_ptr = exp_ptr + 4'd1;
      if (mem_waddr !== exp_ptr) fail("write pointer wrong after edge");
    end
  endtask

  // drain by reading on the read side, then sync the model
  task automatic drain(input integer n);
    integer i;
    begin
      for (i=0;i<n;i=i+1) begin
        @(negedge rclk); ren = 1;
        @(negedge rclk); ren = 0;
      end
      ren = 0;
      repeat (6) @(posedge wclk);
      #1;
    end
  endtask

  integer i, r;
  initial begin
    exp_ptr = 0;
    wrst_n = 0; rrst_n = 0; wen = 0; ren = 0;
    repeat (3) @(posedge wclk);
    #1;
    if (mem_waddr !== 4'd0) fail("pointer not zero in reset");
    if (mem_wen !== 1'b0) fail("mem_wen in reset");
    @(negedge wclk); wrst_n = 1; rrst_n = 1;
    repeat (3) @(posedge wclk);
    #1;
    if (wfull !== 1'b0) fail("wfull after reset");

    // write_disabled
    for (i=0;i<3;i=i+1) cyc(0);
    // accepted_write
    for (i=0;i<3;i=i+1) cyc(1);
    cyc(0);
    // fill until full
    for (i=0;i<5;i=i+1) cyc(1);
    @(negedge wclk); #1;
    if (wfull !== 1'b1) fail("wfull not asserted when full");
    // blocked_full_write
    for (i=0;i<3;i=i+1) begin
      cyc(1);
      if (wfull !== 1'b1) fail("wfull dropped");
    end
    if (exp_ptr !== 4'd8) fail("model ptr mismatch");

    // write_pointer_wrap: drain then write beyond 16
    for (r=0;r<3;r=r+1) begin
      drain(8);
      for (i=0;i<10;i=i+1) begin
        @(negedge wclk); #1;
        if (wfull) i = 10;
        else cyc(1);
      end
      cyc(0);
    end
    if (exp_ptr < 4'd0) fail("unreachable");

    // write_reset mid-operation (async)
    #3 wrst_n = 0;
    #1;
    if (mem_waddr !== 4'd0) fail("pointer not cleared by reset");
    if (mem_wen !== 1'b0) fail("mem_wen during reset");
    @(posedge wclk); @(posedge wclk);
    @(negedge wclk); wrst_n = 1; exp_ptr = 0;
    cyc(0);
    cyc(1);
    cyc(1);
    if (exp_ptr !== 4'd2) fail("post-reset writes");

    $display("PASS: [REQ_WRITE_CONTROL]");
    $finish;
  end
endmodule
