`timescale 1ns/1ps
module tb_REQ_FIFO_LEVELS;
  localparam AW = 3;
  localparam DEPTH = 8;
  localparam AF = 6;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [AW:0] mem_waddr, mem_raddr;
  integer level;
  integer i;

  generic_fifo_ctrl #(.AWIDTH(AW), .RAM_DEPTH(DEPTH), .EARLY_READ(0),
    .CLOCK_CROSSING(1), .ALMOST_EMPTY_THRESH(1), .ALMOST_FULL_THRESH(AF))
  dut(.wclk(wclk), .wrst_n(wrst_n), .wen(wen), .wfull(wfull),
      .walmost_full(walmost_full), .mem_wen(mem_wen), .mem_waddr(mem_waddr),
      .rclk(rclk), .rrst_n(rrst_n), .ren(ren), .rempty(rempty),
      .ralmost_empty(ralmost_empty), .mem_ren(mem_ren), .mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  task chk;
    begin
      if (rempty !== (level==0)) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] rempty wrong at level %0d", level);
      if (ralmost_empty !== (level<=1)) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] ralmost_empty wrong at level %0d", level);
      if (wfull !== (level==DEPTH)) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] wfull wrong at level %0d", level);
      if (walmost_full !== (level>=AF)) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] walmost_full wrong at level %0d", level);
    end
  endtask

  task settle;
    begin
      repeat (8) @(negedge wclk);
      repeat (8) @(negedge rclk);
    end
  endtask

  task wr1;
    begin
      @(negedge wclk); wen = 1;
      @(negedge wclk); wen = 0;
      if (level < DEPTH) level = level + 1;
      settle;
    end
  endtask

  task rd1;
    begin
      @(negedge rclk); ren = 1;
      @(negedge rclk); ren = 0;
      if (level > 0) level = level - 1;
      settle;
    end
  endtask

  initial begin
    level = 0;
    repeat (3) @(negedge wclk);
    wrst_n = 1; rrst_n = 1;
    settle;
    chk;  // zero levels
    for (i = 0; i < DEPTH; i = i + 1) begin wr1; chk; end
    wr1; chk;  // write while full: no change
    for (i = 0; i < DEPTH; i = i + 1) begin rd1; chk; end
    rd1; chk;  // read while empty: no change
    // second pass: partial fill and drain, nonzero levels with wrapped pointers
    for (i = 0; i < 3; i = i + 1) begin wr1; chk; end
    for (i = 0; i < 2; i = i + 1) begin rd1; chk; end
    for (i = 0; i < 7; i = i + 1) begin wr1; chk; end
    for (i = 0; i < 8; i = i + 1) begin rd1; chk; end
    if (level != 0) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] model level nonzero at end");
    $display("PASS: [REQ_FIFO_LEVELS]");
    $finish;
  end
endmodule
