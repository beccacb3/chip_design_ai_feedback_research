module tb_REQ_WRITE_STATUS;
  localparam AW = 3;
  localparam DEPTH = 8;
  localparam AFT = 6;
  reg wclk = 0, rclk = 0, wrst_n = 0, rrst_n = 0, wen = 0, ren = 0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [AW:0] mem_waddr, mem_raddr;

  generic_fifo_ctrl #(.AWIDTH(AW), .RAM_DEPTH(DEPTH), .EARLY_READ(0),
    .CLOCK_CROSSING(1), .ALMOST_EMPTY_THRESH(1), .ALMOST_FULL_THRESH(AFT))
  dut(.wclk(wclk), .wrst_n(wrst_n), .wen(wen), .wfull(wfull),
      .walmost_full(walmost_full), .mem_wen(mem_wen), .mem_waddr(mem_waddr),
      .rclk(rclk), .rrst_n(rrst_n), .ren(ren), .rempty(rempty),
      .ralmost_empty(ralmost_empty), .mem_ren(mem_ren), .mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  integer level = 0;
  integer i;

  task check(input [255:0] tag);
    begin
      if (wfull !== (level == DEPTH))
        $fatal(1, "FAIL: [REQ_WRITE_STATUS] wfull wrong at level %0d (%0s)", level, tag);
      if (walmost_full !== (level >= DEPTH - AFT))
        $fatal(1, "FAIL: [REQ_WRITE_STATUS] walmost_full wrong at level %0d (%0s)", level, tag);
    end
  endtask

  task wr1;
    begin
      @(negedge wclk); wen = 1;
      @(negedge wclk); wen = 0;
      level = level + 1;
      #1;
    end
  endtask

  task rd1;
    begin
      @(negedge rclk); ren = 1;
      @(negedge rclk); ren = 0;
      level = level - 1;
      repeat (8) @(posedge wclk);
      #1;
    end
  endtask

  initial begin
    #23; wrst_n = 1; rrst_n = 1;
    repeat (4) @(posedge wclk);
    #1;
    check("reset");
    for (i = 0; i < DEPTH; i = i + 1) begin
      wr1;
      check("fill");
    end
    // write while full
    @(negedge wclk); wen = 1;
    #1;
    if (mem_wen !== 1'b0)
      $fatal(1, "FAIL: [REQ_WRITE_STATUS] mem_wen asserted while full");
    @(negedge wclk); wen = 0;
    #1;
    check("overflow attempt");
    repeat (4) @(posedge wclk);
    #1;
    check("full hold");
    for (i = 0; i < DEPTH; i = i + 1) begin
      rd1;
      check("drain");
    end
    // refill once more to confirm status recovers
    for (i = 0; i < DEPTH; i = i + 1) begin
      wr1;
      check("refill");
    end
    $display("PASS: [REQ_WRITE_STATUS]");
    $finish;
  end
endmodule
