module tb_REQ_READ_STATUS;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;
  integer lvl;
  integer i, k;

  generic_fifo_ctrl #(.AWIDTH(3), .CLOCK_CROSSING(1), .ALMOST_EMPTY_THRESH(1)) dut (
    .wclk(wclk), .wrst_n(wrst_n), .wen(wen), .wfull(wfull),
    .walmost_full(walmost_full), .mem_wen(mem_wen), .mem_waddr(mem_waddr),
    .rclk(rclk), .rrst_n(rrst_n), .ren(ren), .rempty(rempty),
    .ralmost_empty(ralmost_empty), .mem_ren(mem_ren), .mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  task wr1;
    begin
      @(negedge wclk); wen = 1;
      @(negedge wclk); wen = 0;
      lvl = lvl + 1;
    end
  endtask

  task rd1;
    begin
      @(negedge rclk); ren = 1;
      @(negedge rclk); ren = 0;
      lvl = lvl - 1;
    end
  endtask

  task check;
    begin
      repeat (10) @(negedge rclk);
      if (rempty !== (lvl == 0))
        $fatal(1, "FAIL: [REQ_READ_STATUS] rempty wrong at level %0d: %b", lvl, rempty);
      if (ralmost_empty !== (lvl <= 1))
        $fatal(1, "FAIL: [REQ_READ_STATUS] ralmost_empty wrong at level %0d: %b", lvl, ralmost_empty);
    end
  endtask

  initial begin
    lvl = 0;
    repeat (3) @(negedge wclk);
    wrst_n = 1; rrst_n = 1;
    check;                       // fifo_empty
    for (k = 0; k < 2; k = k + 1) begin
      for (i = 0; i < 8; i = i + 1) begin
        wr1; check;              // not empty, boundary, above
      end
      for (i = 0; i < 8; i = i + 1) begin
        rd1; check;              // down through boundary to empty
      end
    end
    // partial fill and drain for pointer wrap
    wr1; wr1; wr1; check;
    rd1; check; rd1; check; rd1; check;
    // reset returns to empty
    wr1; wr1; check;
    @(negedge wclk); wrst_n = 0; rrst_n = 0;
    repeat (3) @(negedge rclk);
    wrst_n = 1; rrst_n = 1;
    lvl = 0;
    check;
    $display("PASS: [REQ_READ_STATUS]");
    $finish;
  end
endmodule
