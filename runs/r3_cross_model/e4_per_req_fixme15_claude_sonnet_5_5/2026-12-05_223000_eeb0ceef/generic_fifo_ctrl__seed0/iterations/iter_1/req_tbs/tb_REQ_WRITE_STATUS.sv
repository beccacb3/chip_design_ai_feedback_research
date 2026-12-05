module tb_REQ_WRITE_STATUS;
  localparam D = 8;
  localparam TH = 6;
  reg wclk = 0, rclk = 0, wrst_n = 0, rrst_n = 0, wen = 0, ren = 0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;
  integer cnt;
  integer i;

  generic_fifo_ctrl dut(.wclk(wclk), .wrst_n(wrst_n), .wen(wen), .wfull(wfull),
    .walmost_full(walmost_full), .mem_wen(mem_wen), .mem_waddr(mem_waddr),
    .rclk(rclk), .rrst_n(rrst_n), .ren(ren), .rempty(rempty),
    .ralmost_empty(ralmost_empty), .mem_ren(mem_ren), .mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  task check(input [255:0] tag);
    begin
      if (wfull !== (cnt == D))
        $fatal(1, "FAIL: [REQ_WRITE_STATUS] wfull wrong at level %0d (%0s)", cnt, tag);
      if (walmost_full !== (cnt >= D - TH))
        $fatal(1, "FAIL: [REQ_WRITE_STATUS] walmost_full wrong at level %0d (%0s)", cnt, tag);
    end
  endtask

  task do_write;
    begin
      @(negedge wclk); wen = 1;
      @(negedge wclk); wen = 0;
      if (cnt < D) cnt = cnt + 1;
      #1 check("write");
    end
  endtask

  task do_read;
    begin
      @(negedge rclk); ren = 1;
      @(negedge rclk); ren = 0;
      cnt = cnt - 1;
      repeat (6) @(negedge wclk);
      #1 check("read");
    end
  endtask

  initial begin
    cnt = 0;
    #23; wrst_n = 1; rrst_n = 1;
    repeat (4) @(negedge wclk);
    #1 check("after reset");
    for (i = 0; i < D; i = i + 1) do_write;
    // write while full must be ignored
    for (i = 0; i < 3; i = i + 1) do_write;
    check("full hold");
    repeat (8) @(negedge wclk);
    #1 check("full stable");
    // read one: no longer full
    do_read;
    if (wfull !== 1'b0)
      $fatal(1, "FAIL: [REQ_WRITE_STATUS] wfull not deasserted after read");
    // read down through almost-full boundary
    while (cnt > 0) do_read;
    // refill across the boundary
    for (i = 0; i < D; i = i + 1) do_write;
    $display("PASS: [REQ_WRITE_STATUS]");
    $finish;
  end

  initial begin
    #200000;
    $fatal(1, "FAIL: [REQ_WRITE_STATUS] timeout");
  end
endmodule
