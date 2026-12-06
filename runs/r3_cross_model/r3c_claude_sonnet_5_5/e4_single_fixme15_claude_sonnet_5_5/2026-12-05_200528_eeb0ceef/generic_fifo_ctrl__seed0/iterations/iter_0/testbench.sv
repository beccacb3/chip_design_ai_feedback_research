`timescale 1ns/1ps
module tb;
  localparam AW = 3;
  localparam DEPTH = 8;
  reg wclk = 0, rclk = 0, wrst_n = 0, rrst_n = 0, wen = 0, ren = 0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [AW:0] mem_waddr, mem_raddr;

  generic_fifo_ctrl dut(.wclk(wclk), .wrst_n(wrst_n), .wen(wen), .wfull(wfull),
    .walmost_full(walmost_full), .mem_wen(mem_wen), .mem_waddr(mem_waddr),
    .rclk(rclk), .rrst_n(rrst_n), .ren(ren), .rempty(rempty),
    .ralmost_empty(ralmost_empty), .mem_ren(mem_ren), .mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  integer wcnt = 0, rcnt = 0;
  integer i, r;
  integer lvl;
  reg acc;
  reg [AW:0] ew, er;

  task do_write;
    begin
      @(negedge wclk); wen = 1; #1;
      acc = !wfull;
      if (mem_wen !== acc) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen mismatch");
      @(negedge wclk); wen = 0;
      if (acc) wcnt = wcnt + 1;
      ew = wcnt % 16;
      if (mem_waddr !== ew) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_waddr %0d exp %0d", mem_waddr, ew);
      #1;
      if (mem_wen !== 1'b0) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] mem_wen asserted with wen low");
    end
  endtask

  task do_read;
    begin
      @(negedge rclk); ren = 1; #1;
      acc = !rempty;
      if (mem_ren !== 1'b1) $fatal(1, "FAIL: [REQ_READ_CONTROL] mem_ren should follow ren");
      @(negedge rclk); ren = 0;
      if (acc) rcnt = rcnt + 1;
      er = rcnt % 16;
      if (mem_raddr !== er) $fatal(1, "FAIL: [REQ_READ_CONTROL] mem_raddr %0d exp %0d", mem_raddr, er);
      #1;
      if (mem_ren !== 1'b0) $fatal(1, "FAIL: [REQ_READ_CONTROL] mem_ren high with ren low");
    end
  endtask

  task settle_check;
    begin
      repeat (8) @(negedge wclk);
      repeat (8) @(negedge rclk);
      #1;
      lvl = wcnt - rcnt;
      if (wfull !== (lvl == DEPTH)) $fatal(1, "FAIL: [REQ_WRITE_STATUS] wfull wrong at level %0d", lvl);
      if (walmost_full !== (lvl >= DEPTH - (DEPTH-2))) $fatal(1, "FAIL: [REQ_WRITE_STATUS] walmost_full wrong at level %0d", lvl);
      if (rempty !== (lvl == 0)) $fatal(1, "FAIL: [REQ_READ_STATUS] rempty wrong at level %0d", lvl);
      if (ralmost_empty !== (lvl <= 1)) $fatal(1, "FAIL: [REQ_READ_STATUS] ralmost_empty wrong at level %0d", lvl);
    end
  endtask

  initial begin
    #23;
    if (mem_waddr !== 0) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] write pointer not zero in reset");
    if (mem_raddr !== 0) $fatal(1, "FAIL: [REQ_READ_CONTROL] read pointer not zero in reset");
    @(negedge wclk); wrst_n = 1;
    @(negedge rclk); rrst_n = 1;
    settle_check;

    // empty read request and disabled read
    do_read;
    settle_check;
    repeat (3) @(negedge wclk);
    if (mem_waddr !== 0) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] pointer moved with wen low");

    for (r = 0; r < 3; r = r + 1) begin
      for (i = 0; i < DEPTH; i = i + 1) begin
        do_write;
        settle_check;
      end
      // blocked write on full
      do_write;
      settle_check;
      for (i = 0; i < DEPTH; i = i + 1) begin
        do_read;
        settle_check;
      end
      // read when empty
      do_read;
      settle_check;
    end

    // interleaved partial fill
    for (i = 0; i < 5; i = i + 1) do_write;
    settle_check;
    for (i = 0; i < 3; i = i + 1) do_read;
    settle_check;
    for (i = 0; i < 6; i = i + 1) do_write;
    settle_check;
    for (i = 0; i < 8; i = i + 1) do_read;
    settle_check;

    // reset mid-operation
    for (i = 0; i < 3; i = i + 1) do_write;
    #3 wrst_n = 0; rrst_n = 0;
    #1;
    if (mem_waddr !== 0) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] write reset did not clear pointer");
    if (mem_raddr !== 0) $fatal(1, "FAIL: [REQ_READ_CONTROL] read reset did not clear pointer");
    wcnt = 0; rcnt = 0;
    @(negedge wclk); wrst_n = 1;
    @(negedge rclk); rrst_n = 1;
    settle_check;
    do_write; do_write;
    settle_check;

    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
