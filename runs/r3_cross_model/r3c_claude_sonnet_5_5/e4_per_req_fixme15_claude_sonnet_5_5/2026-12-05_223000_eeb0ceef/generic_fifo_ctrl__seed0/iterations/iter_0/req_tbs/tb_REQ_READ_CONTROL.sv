module tb_REQ_READ_CONTROL;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;
  reg [3:0] exp_ptr;
  reg pre_empty;

  generic_fifo_ctrl #(.AWIDTH(3), .EARLY_READ(0), .CLOCK_CROSSING(1)) dut(
    .wclk(wclk), .wrst_n(wrst_n), .wen(wen), .wfull(wfull),
    .walmost_full(walmost_full), .mem_wen(mem_wen), .mem_waddr(mem_waddr),
    .rclk(rclk), .rrst_n(rrst_n), .ren(ren), .rempty(rempty),
    .ralmost_empty(ralmost_empty), .mem_ren(mem_ren), .mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  // reference model
  always @(posedge rclk or negedge rrst_n) begin
    if (!rrst_n) exp_ptr <= 0;
    else if (ren && !pre_empty) exp_ptr <= exp_ptr + 4'd1;
  end

  task chk(input [255:0] what);
    begin
      if (mem_raddr !== exp_ptr)
        $fatal(1, "FAIL: [REQ_READ_CONTROL] mem_raddr %0d != exp %0d (%0s)", mem_raddr, exp_ptr, what);
      if (mem_ren !== ren)
        $fatal(1, "FAIL: [REQ_READ_CONTROL] mem_ren != ren (%0s)", what);
    end
  endtask

  // one read cycle: drive at negedge, check after next negedge
  task rcyc(input r);
    begin
      @(negedge rclk);
      ren = r;
      #1 pre_empty = rempty;
      #1 chk("pre");
      @(negedge rclk);
      #1 chk("post");
    end
  endtask

  task wr(input integer n);
    integer i;
    begin
      for (i=0;i<n;i=i+1) begin
        @(negedge wclk); wen = 1;
      end
      @(negedge wclk); wen = 0;
    end
  endtask

  integer i;
  initial begin
    pre_empty = 1; ren = 0; wen = 0;
    #20;
    wrst_n = 1; rrst_n = 1;
    @(negedge rclk); #1;
    if (exp_ptr !== 0 || mem_raddr !== 0)
      $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer not zero after reset");
    if (rempty !== 1)
      $fatal(1, "FAIL: [REQ_READ_CONTROL] rempty not set after reset");

    // empty read requests
    for (i=0;i<4;i=i+1) rcyc(1);
    if (mem_raddr !== 0)
      $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer moved while empty");

    // fill 8 entries
    wr(8);
    repeat (8) @(negedge rclk);

    // read disabled with data
    for (i=0;i<3;i=i+1) rcyc(0);
    if (mem_raddr !== 0)
      $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer moved with ren low");

    // accepted reads
    for (i=0;i<5;i=i+1) rcyc(1);
    if (mem_raddr !== 5)
      $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer not 5 after 5 reads, got %0d", mem_raddr);

    // async reset mid-operation
    @(negedge rclk); ren = 0;
    #2 rrst_n = 0;
    #1 if (mem_raddr !== 0)
      $fatal(1, "FAIL: [REQ_READ_CONTROL] reset did not clear pointer");
    @(negedge rclk); rrst_n = 1;
    #1 chk("after reset");

    // wrap: repeated fill and drain
    for (i=0;i<6;i=i+1) begin
      wr(8);
      repeat (8) @(negedge rclk);
      repeat (10) rcyc(1);
      rcyc(0);
    end
    // wrap must have happened
    repeat (8) rcyc(1);

    $display("PASS: [REQ_READ_CONTROL]");
    $finish;
  end
endmodule
