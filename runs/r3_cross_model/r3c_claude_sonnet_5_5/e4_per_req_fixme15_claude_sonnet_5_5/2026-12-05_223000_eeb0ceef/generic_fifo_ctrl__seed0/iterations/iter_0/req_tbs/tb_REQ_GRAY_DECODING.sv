`timescale 1ns/1ps
module tb_REQ_GRAY_DECODING;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;
  integer wcnt, rcnt, i, pass;

  generic_fifo_ctrl #(.AWIDTH(3), .EARLY_READ(0), .CLOCK_CROSSING(1)) dut(
    .wclk(wclk), .wrst_n(wrst_n), .wen(wen), .wfull(wfull),
    .walmost_full(walmost_full), .mem_wen(mem_wen), .mem_waddr(mem_waddr),
    .rclk(rclk), .rrst_n(rrst_n), .ren(ren), .rempty(rempty),
    .ralmost_empty(ralmost_empty), .mem_ren(mem_ren), .mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  task settle; begin
    repeat (6) @(posedge wclk);
    repeat (6) @(posedge rclk);
    #1;
  end endtask

  task chk; input [255:0] tag; integer lvl; begin
    settle;
    lvl = wcnt - rcnt;
    if (rempty !== (lvl==0))
      $fatal(1, "FAIL: [REQ_GRAY_DECODING] rempty wrong level=%0d rempty=%b", lvl, rempty);
    if (wfull !== (lvl==8))
      $fatal(1, "FAIL: [REQ_GRAY_DECODING] wfull wrong level=%0d wfull=%b", lvl, wfull);
    if (lvl >= 4 && ralmost_empty !== 1'b0)
      $fatal(1, "FAIL: [REQ_GRAY_DECODING] ralmost_empty wrong level=%0d", lvl);
  end endtask

  task do_write; begin
    @(negedge wclk); wen = 1;
    @(negedge wclk); wen = 0;
    wcnt = wcnt + 1;
  end endtask

  task do_read; begin
    @(negedge rclk); ren = 1;
    @(negedge rclk); ren = 0;
    rcnt = rcnt + 1;
  end endtask

  initial begin
    wcnt = 0; rcnt = 0;
    #23; wrst_n = 1; rrst_n = 1;
    // write_gray_zero
    chk("zero");
    for (pass = 0; pass < 2; pass = pass + 1) begin
      // write_gray_nonzero
      for (i = 0; i < 8; i = i + 1) begin
        do_write; chk("w");
      end
      // read_gray_nonzero
      for (i = 0; i < 8; i = i + 1) begin
        do_read; chk("r");
      end
      // read_gray_zero reached: empty
      if (rempty !== 1'b1)
        $fatal(1, "FAIL: [REQ_GRAY_DECODING] not empty after drain");
    end
    // interleaved pattern
    do_write; do_write; do_write; chk("i");
    do_read; chk("i");
    do_write; do_read; do_read; chk("i");
    do_read; chk("i");
    $display("PASS: [REQ_GRAY_DECODING]");
    $finish;
  end
endmodule
