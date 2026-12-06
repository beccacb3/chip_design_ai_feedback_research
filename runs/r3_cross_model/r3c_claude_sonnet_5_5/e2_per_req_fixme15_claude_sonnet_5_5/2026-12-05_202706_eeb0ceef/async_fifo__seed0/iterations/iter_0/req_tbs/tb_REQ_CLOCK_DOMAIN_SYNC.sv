module tb_REQ_CLOCK_DOMAIN_SYNC;
  reg wr_clk=0, rd_clk=0, wr_reset_n=0, rd_reset_n=0, wr_en=0, rd_en=0;
  reg [7:0] wr_data=0;
  wire [7:0] rd_data;
  wire full, empty, afull, aempty;

  async_fifo dut(.wr_clk(wr_clk),.wr_reset_n(wr_reset_n),.wr_en(wr_en),
    .wr_data(wr_data),.full(full),.afull(afull),.rd_clk(rd_clk),
    .rd_reset_n(rd_reset_n),.rd_en(rd_en),.empty(empty),.aempty(aempty),
    .rd_data(rd_data));

  always #5 wr_clk = ~wr_clk;
  always #7 rd_clk = ~rd_clk;

  integer i, n;

  task wr(input [7:0] d);
    begin
      @(negedge wr_clk);
      wr_en = 1; wr_data = d;
      @(negedge wr_clk);
      wr_en = 0;
    end
  endtask

  task rd_chk(input [7:0] exp);
    begin
      @(negedge rd_clk);
      if (empty) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] empty during expected read");
      rd_en = 1;
      #1;
      if (rd_data !== exp)
        $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] rd_data %h exp %h", rd_data, exp);
      @(negedge rd_clk);
      rd_en = 0;
    end
  endtask

  initial begin
    repeat (4) @(negedge wr_clk);
    wr_reset_n = 1; rd_reset_n = 1;
    repeat (6) @(negedge rd_clk);
    if (empty !== 1) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] not empty after reset");
    if (full !== 0) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] full after reset");

    // write pointer pending, then aligned
    @(negedge wr_clk);
    wr_en = 1; wr_data = 8'hA5;
    @(negedge wr_clk);
    wr_en = 0;
    if (empty !== 1)
      $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] empty dropped before write ptr synced");
    n = 0;
    while (empty && n < 10) begin @(negedge rd_clk); n = n + 1; end
    if (empty) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write pointer never synced");
    if (n < 1) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] no sync latency");
    rd_chk(8'hA5);
    repeat (6) @(negedge wr_clk);
    repeat (6) @(negedge rd_clk);
    if (empty !== 1) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] not empty after drain");

    // fill to full
    for (i = 0; i < 4; i = i + 1) wr(8'h10 + i);
    repeat (4) @(negedge wr_clk);
    if (full !== 1) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] not full after DP writes");

    // read pointer pending, then aligned
    repeat (6) @(negedge rd_clk);
    rd_chk(8'h10);
    if (full !== 1)
      $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] full dropped before read ptr synced");
    n = 0;
    while (full && n < 10) begin @(negedge wr_clk); n = n + 1; end
    if (full) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read pointer never synced");

    // drain rest in order
    for (i = 1; i < 4; i = i + 1) rd_chk(8'h10 + i);
    repeat (6) @(negedge rd_clk);
    if (empty !== 1) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] not empty at end");
    repeat (6) @(negedge wr_clk);
    if (full !== 0) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] full at end");

    $display("PASS: [REQ_CLOCK_DOMAIN_SYNC]");
    $finish;
  end
endmodule
