module tb_REQ_WRITE_STATUS;
  localparam DEPTH = 8;
  localparam AFT = 6;
  reg wclk = 0, rclk = 0, wrst_n = 0, rrst_n = 0, wen = 0, ren = 0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;
  generic_fifo_ctrl dut(.wclk(wclk), .wrst_n(wrst_n), .wen(wen), .wfull(wfull),
    .walmost_full(walmost_full), .mem_wen(mem_wen), .mem_waddr(mem_waddr),
    .rclk(rclk), .rrst_n(rrst_n), .ren(ren), .rempty(rempty),
    .ralmost_empty(ralmost_empty), .mem_ren(mem_ren), .mem_raddr(mem_raddr));
  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  integer level;
  integer i;

  task check(input integer lvl);
    reg ef, eaf;
    begin
      ef = (lvl == DEPTH);
      eaf = (lvl >= DEPTH - AFT);
      if (wfull !== ef)
        $fatal(1, "FAIL: [REQ_WRITE_STATUS] wfull=%b expected %b at level %0d", wfull, ef, lvl);
      if (walmost_full !== eaf)
        $fatal(1, "FAIL: [REQ_WRITE_STATUS] walmost_full=%b expected %b at level %0d", walmost_full, eaf, lvl);
    end
  endtask

  task wr1;
    begin
      @(negedge wclk); wen = 1;
      @(negedge wclk); wen = 0;
      if (level < DEPTH) level = level + 1;
      #1;
    end
  endtask

  task rd1;
    begin
      @(negedge rclk); ren = 1;
      @(negedge rclk); ren = 0;
      if (level > 0) level = level - 1;
      repeat (8) @(negedge wclk);
      #1;
    end
  endtask

  initial begin
    level = 0;
    #23; wrst_n = 1; rrst_n = 1;
    repeat (3) @(negedge wclk);
    #1;
    check(0);
    for (i = 0; i < DEPTH; i = i + 1) begin
      wr1;
      check(level);
    end
    if (!wfull) $fatal(1, "FAIL: [REQ_WRITE_STATUS] not full after depth writes");
    // extra write when full
    wr1;
    check(level);
    wr1;
    check(level);
    // read out and check status drops
    for (i = 0; i < DEPTH; i = i + 1) begin
      rd1;
      check(level);
    end
    if (wfull) $fatal(1, "FAIL: [REQ_WRITE_STATUS] wfull stuck after reads");
    // refill again
    for (i = 0; i < DEPTH; i = i + 1) begin
      wr1;
      check(level);
    end
    $display("PASS: [REQ_WRITE_STATUS]");
    $finish;
  end
endmodule
