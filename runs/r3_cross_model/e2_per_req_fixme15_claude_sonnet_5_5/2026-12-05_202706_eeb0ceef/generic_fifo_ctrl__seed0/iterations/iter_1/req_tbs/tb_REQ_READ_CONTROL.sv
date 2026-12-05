module tb_REQ_READ_CONTROL;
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
  reg exp_adv;
  integer accepted;

  task chk(input [255:0] what);
    begin
      if (mem_raddr !== exp_ptr)
        $fatal(1, "FAIL: [REQ_READ_CONTROL] raddr %0d exp %0d (%0s)", mem_raddr, exp_ptr, what);
      if (mem_ren !== ren)
        $fatal(1, "FAIL: [REQ_READ_CONTROL] mem_ren != ren (%0s)", what);
    end
  endtask

  // one read clock: drive ren at negedge, sample rempty (stable) before posedge
  task rcycle(input r, input [255:0] what);
    begin
      @(negedge rclk);
      ren = r;
      #1;
      exp_adv = r && (rempty === 1'b0);
      if (r && rempty !== 1'b0 && rempty !== 1'b1)
        $fatal(1, "FAIL: [REQ_READ_CONTROL] rempty unknown (%0s)", what);
      if (exp_adv) begin
        exp_ptr = exp_ptr + 4'd1;
        accepted = accepted + 1;
      end
      @(posedge rclk); #1;
      chk(what);
    end
  endtask

  // write n entries (wen driven at negedge), then wait for data to be visible
  task wr(input integer n);
    integer i, t;
    begin
      @(negedge wclk); wen = 1;
      for (i=1;i<n;i=i+1) @(negedge wclk);
      @(negedge wclk); wen = 0;
      t = 0;
      @(negedge rclk); ren = 0;
      while (rempty !== 1'b0 && t < 40) begin
        @(negedge rclk); t = t + 1;
      end
      if (rempty !== 1'b0)
        $fatal(1, "FAIL: [REQ_READ_CONTROL] still empty after writes");
      repeat (6) @(negedge rclk);
    end
  endtask

  task idle_read_pointer_check(input [255:0] what);
    begin
      @(negedge rclk); ren = 0; #1;
      chk(what);
    end
  endtask

  integer i, base, k;
  initial begin
    exp_ptr = 0; accepted = 0;
    #23;
    wrst_n = 1; rrst_n = 1;
    repeat (4) @(posedge rclk);
    #1;
    chk("after reset");
    if (rempty !== 1'b1) $fatal(1, "FAIL: [REQ_READ_CONTROL] not empty after reset");

    // empty read requests
    for (i=0;i<3;i=i+1) rcycle(1, "empty read");
    if (exp_ptr !== 4'd0 || mem_raddr !== 4'd0)
      $fatal(1, "FAIL: [REQ_READ_CONTROL] advanced when empty");

    // read disabled with data
    wr(4);
    for (i=0;i<3;i=i+1) rcycle(0, "read disabled");
    if (mem_raddr !== 4'd0) $fatal(1, "FAIL: [REQ_READ_CONTROL] moved while disabled");

    // accepted reads
    for (i=0;i<4;i=i+1) begin
      rcycle(1, "accepted read");
    end
    if (accepted < 1) $fatal(1, "FAIL: [REQ_READ_CONTROL] no read accepted");
    if (mem_raddr !== exp_ptr) $fatal(1, "FAIL: [REQ_READ_CONTROL] no increment");
    repeat (2) rcycle(0, "idle");
    base = exp_ptr;
    if (rempty !== 1'b1) $fatal(1, "FAIL: [REQ_READ_CONTROL] not empty after drain");
    rcycle(1, "read when drained");
    if (mem_raddr !== base[3:0]) $fatal(1, "FAIL: [REQ_READ_CONTROL] advanced when empty");

    // reset both domains mid-run, read reset async clears pointer
    wr(2);
    rcycle(1, "pre-reset read");
    #2 rrst_n = 0; wrst_n = 0;
    #1;
    if (mem_raddr !== 4'd0) $fatal(1, "FAIL: [REQ_READ_CONTROL] reset did not clear ptr");
    exp_ptr = 0;
    @(posedge rclk); #1;
    chk("held in reset");
    @(negedge rclk); rrst_n = 1; wrst_n = 1;
    repeat (4) @(posedge rclk);
    #1;
    chk("post reset");
    if (rempty !== 1'b1) $fatal(1, "FAIL: [REQ_READ_CONTROL] not empty after mid reset");

    // wrap: many write/read rounds
    accepted = 0;
    for (k=0;k<6;k=k+1) begin
      wr(5);
      for (i=0;i<7;i=i+1) rcycle(1, "wrap read");
    end
    if (accepted <= 16) $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer did not wrap");
    base = accepted % 16;
    if (exp_ptr !== base[3:0]) $fatal(1, "FAIL: [REQ_READ_CONTROL] wrap model mismatch");
    chk("wrap");

    $display("PASS: [REQ_READ_CONTROL]");
    $finish;
  end
endmodule
