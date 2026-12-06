module tb_REQ_READ_CONTROL;
  localparam DEPTH = 8;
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

  task chk(input [255:0] what);
    begin
      if (mem_raddr !== exp_ptr)
        $fatal(1, "FAIL: [REQ_READ_CONTROL] raddr %0d exp %0d (%0s)", mem_raddr, exp_ptr, what);
      if (mem_ren !== ren)
        $fatal(1, "FAIL: [REQ_READ_CONTROL] mem_ren != ren (%0s)", what);
    end
  endtask

  // one read clock: drive ren at negedge, sample rempty before posedge
  task rcycle(input r, input [255:0] what);
    begin
      @(negedge rclk);
      ren = r;
      #1;
      exp_adv = r && !rempty;
      if (exp_adv) exp_ptr = (exp_ptr + 1) & 4'hF;
      @(posedge rclk); #1;
      chk(what);
    end
  endtask

  task wr(input integer n);
    integer i;
    begin
      for (i=0;i<n;i=i+1) begin
        @(negedge wclk); wen = 1;
      end
      @(negedge wclk); wen = 0;
      repeat (6) @(posedge rclk);
      #1;
    end
  endtask

  integer i, total;
  initial begin
    exp_ptr = 0;
    #23;
    wrst_n = 1; rrst_n = 1;
    repeat (3) @(posedge rclk);
    #1;
    chk("after reset");
    if (rempty !== 1'b1) $fatal(1, "FAIL: [REQ_READ_CONTROL] not empty after reset");

    // empty read request
    for (i=0;i<3;i=i+1) rcycle(1, "empty read");
    if (exp_ptr !== 0) $fatal(1, "FAIL: [REQ_READ_CONTROL] model advanced when empty");

    // read disabled with data
    wr(4);
    if (rempty !== 1'b0) $fatal(1, "FAIL: [REQ_READ_CONTROL] still empty after writes");
    for (i=0;i<3;i=i+1) rcycle(0, "read disabled");
    if (mem_raddr !== 4'd0) $fatal(1, "FAIL: [REQ_READ_CONTROL] moved while disabled");

    // accepted reads
    for (i=0;i<4;i=i+1) begin
      rcycle(1, "accepted read");
      if (mem_raddr !== i+1) $fatal(1, "FAIL: [REQ_READ_CONTROL] no increment");
    end
    repeat (2) rcycle(0, "idle");
    rcycle(1, "read when drained");
    if (mem_raddr !== 4'd4) $fatal(1, "FAIL: [REQ_READ_CONTROL] advanced when empty");

    // read reset mid-run (async)
    wr(2);
    rcycle(1, "pre-reset read");
    #2 rrst_n = 0;
    #1;
    if (mem_raddr !== 4'd0) $fatal(1, "FAIL: [REQ_READ_CONTROL] reset did not clear ptr");
    exp_ptr = 0;
    @(posedge rclk); #1;
    chk("held in reset");
    @(negedge rclk); rrst_n = 1;
    wrst_n = 0; #12; wrst_n = 1;
    repeat (4) @(posedge rclk);
    #1;
    chk("post reset");

    // wrap: many write/read rounds
    for (i=0;i<6;i=i+1) begin
      wr(5);
      repeat (5) rcycle(1, "wrap read");
    end
    // 30 reads > 2*DEPTH=16, pointer wrapped
    if (exp_ptr !== 4'd14) $fatal(1, "FAIL: [REQ_READ_CONTROL] wrap model mismatch");
    chk("wrap");

    $display("PASS: [REQ_READ_CONTROL]");
    $finish;
  end
endmodule
