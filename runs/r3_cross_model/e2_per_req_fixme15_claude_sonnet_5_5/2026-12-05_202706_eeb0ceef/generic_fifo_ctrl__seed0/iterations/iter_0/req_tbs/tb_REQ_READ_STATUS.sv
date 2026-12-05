`timescale 1ns/1ps
module tb_REQ_READ_STATUS;
  localparam DEPTH = 8;
  localparam THRESH = 1;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;
  integer cnt;

  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  task check(input [255:0] name);
    begin
      if (rempty !== (cnt==0))
        $fatal(1, "FAIL: [REQ_READ_STATUS] rempty wrong at cnt=%0d (%0s)", cnt, name);
      if (ralmost_empty !== (cnt<=THRESH))
        $fatal(1, "FAIL: [REQ_READ_STATUS] ralmost_empty wrong at cnt=%0d (%0s)", cnt, name);
    end
  endtask

  task wr1;
    begin
      @(negedge wclk); wen=1;
      @(negedge wclk); wen=0;
      cnt = cnt+1;
    end
  endtask

  task rd1;
    begin
      @(negedge rclk); ren=1;
      @(negedge rclk); ren=0;
      cnt = cnt-1;
    end
  endtask

  task settle;
    begin
      repeat(6) @(negedge rclk);
    end
  endtask

  integer i;
  initial begin
    cnt = 0;
    #23;
    @(negedge wclk); wrst_n=1;
    @(negedge rclk); rrst_n=1;
    settle;
    check("after reset");
    // fill up one at a time, checking each level
    for (i=0;i<DEPTH;i=i+1) begin
      wr1; settle; check("fill");
    end
    // drain one at a time, checking each level
    for (i=0;i<DEPTH;i=i+1) begin
      rd1; settle; check("drain");
    end
    // check boundary again: 0 ->1 ->2 ->1 ->0
    wr1; settle; check("0to1");
    wr1; settle; check("1to2");
    rd1; settle; check("2to1");
    rd1; settle; check("1to0");
    // burst writes then burst reads
    for (i=0;i<5;i=i+1) wr1;
    settle; check("burst write");
    for (i=0;i<5;i=i+1) rd1;
    settle; check("burst read");
    $display("PASS: [REQ_READ_STATUS]");
    $finish;
  end
endmodule
