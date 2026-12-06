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

  reg [3:0] exp_ptr = 0;
  integer accepted = 0;
  integer blocked = 0;   // ren high while empty
  integer idle_cnt = 0;  // ren low while not empty
  reg mon_en = 0;

  // Monitor: model updated at each rclk posedge from pre-edge samples
  reg s_ren, s_empty, s_rst;
  always @(posedge rclk) begin
    s_ren = ren; s_empty = rempty; s_rst = rrst_n;
    if (mon_en && s_rst) begin
      if (s_empty !== 1'b0 && s_empty !== 1'b1)
        $fatal(1, "FAIL: [REQ_READ_CONTROL] rempty unknown");
      if (s_ren && s_empty === 1'b0) begin
        exp_ptr = exp_ptr + 4'd1; accepted = accepted + 1;
      end else if (s_ren) blocked = blocked + 1;
      else if (s_empty === 1'b0) idle_cnt = idle_cnt + 1;
    end
    #1;
    if (mon_en && s_rst) begin
      if (mem_raddr !== exp_ptr)
        $fatal(1, "FAIL: [REQ_READ_CONTROL] raddr %0d exp %0d", mem_raddr, exp_ptr);
      if (mem_ren !== ren)
        $fatal(1, "FAIL: [REQ_READ_CONTROL] mem_ren != ren");
    end
  end

  task rcycles(input r, input integer n);
    integer j;
    begin
      for (j=0;j<n;j=j+1) begin
        @(negedge rclk); ren = r;
      end
      @(posedge rclk); #2;
    end
  endtask

  // write n entries with ren held low, wait for visibility
  task wr(input integer n);
    integer i, t;
    begin
      ren = 0;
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

  integer i, k, b;
  initial begin
    #23;
    @(negedge rclk); wrst_n = 1; rrst_n = 1;
    repeat (4) @(posedge rclk);
    #2;
    if (mem_raddr !== 4'd0) $fatal(1, "FAIL: [REQ_READ_CONTROL] ptr not zero after reset");
    if (rempty !== 1'b1) $fatal(1, "FAIL: [REQ_READ_CONTROL] not empty after reset");
    mon_en = 1;

    // empty read requests
    rcycles(1, 4);
    rcycles(0, 0);
    if (exp_ptr !== 4'd0 || mem_raddr !== 4'd0)
      $fatal(1, "FAIL: [REQ_READ_CONTROL] advanced when empty");
    if (blocked < 3) $fatal(1, "FAIL: [REQ_READ_CONTROL] empty read not exercised");

    // read disabled with data
    wr(4);
    rcycles(0, 4);
    if (mem_raddr !== 4'd0) $fatal(1, "FAIL: [REQ_READ_CONTROL] moved while disabled");
    if (idle_cnt < 3) $fatal(1, "FAIL: [REQ_READ_CONTROL] disabled not exercised");

    // accepted reads
    rcycles(1, 4);
    @(negedge rclk); ren = 0;
    rcycles(0, 3);
    if (accepted != 4) $fatal(1, "FAIL: [REQ_READ_CONTROL] accepted %0d exp 4", accepted);
    if (mem_raddr !== 4'd4) $fatal(1, "FAIL: [REQ_READ_CONTROL] no increment");
    if (rempty !== 1'b1) $fatal(1, "FAIL: [REQ_READ_CONTROL] not empty after drain");
    rcycles(1, 2);
    @(negedge rclk); ren = 0;
    rcycles(0, 2);
    if (mem_raddr !== 4'd4) $fatal(1, "FAIL: [REQ_READ_CONTROL] advanced when drained");

    // async read reset mid-run
    wr(2);
    rcycles(1, 1);
    @(negedge rclk); ren = 0;
    #2;
    mon_en = 0;
    rrst_n = 0; wrst_n = 0;
    #1;
    if (mem_raddr !== 4'd0) $fatal(1, "FAIL: [REQ_READ_CONTROL] reset did not clear ptr");
    repeat (2) @(posedge rclk);
    #2;
    if (mem_raddr !== 4'd0) $fatal(1, "FAIL: [REQ_READ_CONTROL] ptr not held in reset");
    exp_ptr = 0;
    @(negedge rclk); rrst_n = 1; wrst_n = 1;
    repeat (4) @(posedge rclk);
    #2;
    if (mem_raddr !== 4'd0) $fatal(1, "FAIL: [REQ_READ_CONTROL] ptr nonzero post reset");
    if (rempty !== 1'b1) $fatal(1, "FAIL: [REQ_READ_CONTROL] not empty after mid reset");
    mon_en = 1;

    // wrap: many write/read rounds
    accepted = 0;
    for (k=0;k<6;k=k+1) begin
      wr(5);
      rcycles(1, 7);
      @(negedge rclk); ren = 0;
      rcycles(0, 2);
    end
    if (accepted <= 16) $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer did not wrap");
    b = accepted % 16;
    if (exp_ptr !== b[3:0]) $fatal(1, "FAIL: [REQ_READ_CONTROL] wrap model mismatch");
    if (mem_raddr !== exp_ptr) $fatal(1, "FAIL: [REQ_READ_CONTROL] wrap raddr mismatch");

    $display("PASS: [REQ_READ_CONTROL]");
    $finish;
  end
endmodule
