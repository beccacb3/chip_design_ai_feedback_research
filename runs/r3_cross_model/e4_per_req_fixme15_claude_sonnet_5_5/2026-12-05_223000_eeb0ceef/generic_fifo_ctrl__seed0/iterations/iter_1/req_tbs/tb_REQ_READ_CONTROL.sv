module tb_REQ_READ_CONTROL;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;
  reg [3:0] exp_ptr;
  reg saw15, wrapped, chk_en;
  integer i, k;
  reg [3:0] snap;

  generic_fifo_ctrl #(.AWIDTH(3), .EARLY_READ(0), .CLOCK_CROSSING(1)) dut(
    .wclk(wclk), .wrst_n(wrst_n), .wen(wen), .wfull(wfull),
    .walmost_full(walmost_full), .mem_wen(mem_wen), .mem_waddr(mem_waddr),
    .rclk(rclk), .rrst_n(rrst_n), .ren(ren), .rempty(rempty),
    .ralmost_empty(ralmost_empty), .mem_ren(mem_ren), .mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  // Reference model: uses rempty as seen just before the edge (NBA update)
  always @(posedge rclk or negedge rrst_n) begin
    if (!rrst_n) exp_ptr <= 4'd0;
    else if (ren && !rempty) begin
      exp_ptr <= exp_ptr + 4'd1;
      if (exp_ptr == 4'd15) wrapped <= 1;
    end
  end

  // Checker after each rclk posedge settles
  always @(posedge rclk) begin
    #1;
    if (chk_en) begin
      if (mem_raddr !== exp_ptr)
        $fatal(1, "FAIL: [REQ_READ_CONTROL] mem_raddr %0d != exp %0d", mem_raddr, exp_ptr);
      if (mem_ren !== ren)
        $fatal(1, "FAIL: [REQ_READ_CONTROL] mem_ren != ren");
    end
  end

  task rcycles(input r, input integer n);
    integer j;
    begin
      for (j=0;j<n;j=j+1) begin
        @(negedge rclk);
        ren = r;
      end
    end
  endtask

  task wr(input integer n);
    integer j;
    begin
      for (j=0;j<n;j=j+1) begin
        @(negedge wclk); wen = 1;
      end
      @(negedge wclk); wen = 0;
    end
  endtask

  initial begin
    wrapped = 0; chk_en = 0; exp_ptr = 0;
    #23;
    // reset state check
    if (mem_raddr !== 4'd0)
      $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer not zero during reset");
    @(negedge wclk); wrst_n = 1;
    @(negedge rclk); rrst_n = 1;
    @(negedge rclk); #2;
    chk_en = 1;
    if (mem_raddr !== 4'd0)
      $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer not zero after reset");
    if (rempty !== 1'b1)
      $fatal(1, "FAIL: [REQ_READ_CONTROL] rempty not set after reset");

    // empty read requests: pointer must hold
    rcycles(1, 5);
    @(negedge rclk);
    if (mem_raddr !== 4'd0)
      $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer moved while empty");
    ren = 0;

    // fill 8 entries, wait for sync
    wr(8);
    rcycles(0, 8);
    if (rempty !== 1'b0)
      $fatal(1, "FAIL: [REQ_READ_CONTROL] rempty still set after writes");

    // read disabled with data present
    rcycles(0, 4);
    if (mem_raddr !== 4'd0)
      $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer moved with ren low");

    // accepted reads: 5 reads
    rcycles(1, 5);
    @(negedge rclk); ren = 0;
    #1;
    if (mem_raddr !== 4'd5)
      $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer not 5 after 5 reads, got %0d", mem_raddr);
    rcycles(0, 2);
    if (mem_raddr !== 4'd5)
      $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer changed with ren low after reads");

    // async reset mid-operation
    @(negedge rclk); ren = 0;
    #2 rrst_n = 0;
    #1;
    if (mem_raddr !== 4'd0)
      $fatal(1, "FAIL: [REQ_READ_CONTROL] reset did not clear pointer");
    @(negedge rclk); #1;
    if (mem_raddr !== 4'd0)
      $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer not held at zero in reset");
    @(negedge rclk); rrst_n = 1;
    rcycles(0, 3);

    // wrap: repeated fill and drain
    for (k=0;k<4;k=k+1) begin
      wr(8);
      rcycles(0, 8);
      rcycles(1, 20);
      rcycles(0, 1);
      #1;
      rcycles(0, 6);
      if (rempty !== 1'b1)
        $fatal(1, "FAIL: [REQ_READ_CONTROL] rempty not set after drain, iter %0d", k);
      snap = mem_raddr;
      rcycles(1, 4);   // empty read requests
      @(negedge rclk); ren = 0; #1;
      if (mem_raddr !== snap)
        $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer moved on empty read, iter %0d", k);
    end
    if (!wrapped)
      $fatal(1, "FAIL: [REQ_READ_CONTROL] read pointer wrap not exercised");

    rcycles(0, 2);
    $display("PASS: [REQ_READ_CONTROL]");
    $finish;
  end
endmodule
