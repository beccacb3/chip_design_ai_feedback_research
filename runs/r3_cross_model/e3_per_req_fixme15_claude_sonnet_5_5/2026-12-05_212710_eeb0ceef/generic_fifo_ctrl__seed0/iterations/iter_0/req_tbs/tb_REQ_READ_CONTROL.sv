module tb_REQ_READ_CONTROL;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;
  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));
  always #5 wclk=~wclk;
  always #7 rclk=~rclk;

  reg [3:0] exp_rd;
  reg pre_empty, pre_ren;
  integer i;

  // model update at posedge using pre-edge values
  always @(posedge rclk) begin
    pre_empty = rempty; pre_ren = ren;
  end
  always @(posedge rclk) begin
    if (rrst_n) begin
      if (pre_ren && !pre_empty) exp_rd <= exp_rd + 1;
    end
  end
  always @(negedge rrst_n) exp_rd <= 0;

  task chk(input [255:0] what);
    begin
      if (mem_raddr !== exp_rd)
        $fatal(1, "FAIL: [REQ_READ_CONTROL] mem_raddr %0d != exp %0d (%0s)", mem_raddr, exp_rd, what);
      if (mem_ren !== ren)
        $fatal(1, "FAIL: [REQ_READ_CONTROL] mem_ren != ren (%0s)", what);
    end
  endtask

  // one read cycle: drive at negedge, check after posedge
  task rcycle(input r);
    begin
      @(negedge rclk); ren = r;
      @(posedge rclk); #1;
      chk("cycle");
    end
  endtask

  task write_n(input integer n);
    integer k;
    begin
      for (k=0;k<n;k=k+1) begin
        @(negedge wclk); wen=1;
      end
      @(negedge wclk); wen=0;
    end
  endtask

  initial begin
    exp_rd = 0;
    #20 wrst_n=1;
    #1 rrst_n=0; #30;
    if (mem_raddr !== 4'd0) $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer not zero in reset");
    @(negedge rclk); rrst_n=1;
    // empty read requests
    for (i=0;i<4;i=i+1) begin
      rcycle(1);
      if (mem_raddr !== 4'd0) $fatal(1, "FAIL: [REQ_READ_CONTROL] advanced when empty");
    end
    rcycle(0);
    // write 5 entries
    write_n(5);
    repeat (6) rcycle(0);
    if (rempty) $fatal(1, "FAIL: [REQ_READ_CONTROL] rempty stuck");
    // read disabled
    repeat (4) begin
      rcycle(0);
      if (mem_raddr !== 4'd0) $fatal(1, "FAIL: [REQ_READ_CONTROL] advanced with ren low");
    end
    // accepted reads
    for (i=1;i<=5;i=i+1) begin
      rcycle(1);
      if (mem_raddr !== i[3:0]) $fatal(1, "FAIL: [REQ_READ_CONTROL] accepted read no increment");
    end
    // now empty again; extra read attempt
    rcycle(1); rcycle(1);
    if (mem_raddr !== 4'd5) $fatal(1, "FAIL: [REQ_READ_CONTROL] advanced past empty");
    rcycle(0);
    // wrap: repeated write/read bursts
    for (i=0;i<5;i=i+1) begin
      write_n(5);
      repeat (6) rcycle(0);
      repeat (7) rcycle(1);
      repeat (2) rcycle(0);
    end
    if (exp_rd < 4'd0) $fatal(1, "FAIL: [REQ_READ_CONTROL] model");
    // reset mid-run after pointer advanced
    write_n(3);
    repeat (6) rcycle(0);
    rcycle(1); rcycle(1);
    if (mem_raddr === 4'd0) $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer did not advance");
    #3 rrst_n=0; #1;
    if (mem_raddr !== 4'd0) $fatal(1, "FAIL: [REQ_READ_CONTROL] async reset did not clear pointer");
    #20;
    @(negedge rclk); ren=0; rrst_n=1;
    rcycle(0);
    if (mem_raddr !== 4'd0) $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer nonzero after reset");
    $display("PASS: [REQ_READ_CONTROL]");
    $finish;
  end
endmodule
