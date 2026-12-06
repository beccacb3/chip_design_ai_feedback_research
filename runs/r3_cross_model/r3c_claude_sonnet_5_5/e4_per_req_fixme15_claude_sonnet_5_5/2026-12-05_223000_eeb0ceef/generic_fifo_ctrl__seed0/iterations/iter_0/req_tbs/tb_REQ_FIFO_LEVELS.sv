module tb_REQ_FIFO_LEVELS;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;
  integer lvl;
  integer i, k;

  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  task do_write;
    begin
      @(negedge wclk); wen = 1;
      @(negedge wclk); wen = 0;
      lvl = lvl + 1;
      repeat (8) @(negedge rclk);
      repeat (4) @(negedge wclk);
    end
  endtask

  task do_read;
    begin
      @(negedge rclk); ren = 1;
      @(negedge rclk); ren = 0;
      lvl = lvl - 1;
      repeat (8) @(negedge wclk);
      repeat (4) @(negedge rclk);
    end
  endtask

  task check;
    begin
      if (rempty !== (lvl==0))
        $fatal(1, "FAIL: [REQ_FIFO_LEVELS] rempty mismatch at level %0d", lvl);
      if (wfull !== (lvl==8))
        $fatal(1, "FAIL: [REQ_FIFO_LEVELS] wfull mismatch at level %0d", lvl);
      if (lvl==0 && (walmost_full !== 1'b0 || ralmost_empty !== 1'b1))
        $fatal(1, "FAIL: [REQ_FIFO_LEVELS] almost flags wrong at level 0");
      if (lvl==8 && (walmost_full !== 1'b1 || ralmost_empty !== 1'b0))
        $fatal(1, "FAIL: [REQ_FIFO_LEVELS] almost flags wrong at full");
    end
  endtask

  initial begin
    lvl = 0;
    repeat (4) @(negedge wclk);
    wrst_n = 1; rrst_n = 1;
    repeat (8) @(negedge wclk);
    check;
    for (k = 0; k < 2; k = k + 1) begin
      for (i = 0; i < 8; i = i + 1) begin do_write; check; end
      for (i = 0; i < 8; i = i + 1) begin do_read; check; end
    end
    for (i = 0; i < 3; i = i + 1) begin do_write; check; end
    do_read; check;
    for (i = 0; i < 6; i = i + 1) begin do_write; check; end
    for (i = 0; i < 8; i = i + 1) begin do_read; check; end
    $display("PASS: [REQ_FIFO_LEVELS]");
    $finish;
  end
endmodule
