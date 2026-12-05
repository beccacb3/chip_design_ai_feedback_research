module tb_REQ_READ_STATUS;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;
  integer lvl=0, i;

  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));

  always #5 wclk=~wclk;
  always #7 rclk=~rclk;

  task check(input [255:0] tag);
    begin
      if (rempty !== (lvl==0))
        $fatal(1, "FAIL: [REQ_READ_STATUS] rempty wrong at level %0d (%0s)", lvl, tag);
      if (ralmost_empty !== (lvl<=1))
        $fatal(1, "FAIL: [REQ_READ_STATUS] ralmost_empty wrong at level %0d (%0s)", lvl, tag);
    end
  endtask

  task wr1;
    begin
      @(negedge wclk); wen=1;
      @(negedge wclk); wen=0;
      lvl=lvl+1;
      repeat(6) @(negedge rclk);
      #1;
    end
  endtask

  task rd1;
    begin
      @(negedge rclk); ren=1;
      @(negedge rclk); ren=0;
      lvl=lvl-1;
      repeat(3) @(negedge rclk);
      #1;
    end
  endtask

  initial begin
    repeat(4) @(negedge wclk);
    wrst_n=1; rrst_n=1;
    repeat(6) @(negedge rclk);
    #1;
    check("empty after reset");
    for (i=0;i<5;i=i+1) begin
      wr1; check("after write");
    end
    for (i=0;i<5;i=i+1) begin
      rd1; check("after read");
    end
    // read on empty must not underflow
    @(negedge rclk); ren=1;
    repeat(2) @(negedge rclk);
    ren=0;
    repeat(4) @(negedge rclk);
    #1;
    check("read while empty");
    // refill and check again
    wr1; check("refill 1");
    wr1; check("refill 2");
    rd1; check("drain to 1");
    rd1; check("drain to 0");
    $display("PASS: [REQ_READ_STATUS]");
    $finish;
  end
endmodule
