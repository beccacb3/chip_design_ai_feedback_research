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
      @(negedge wr_clk); wr_en=1; wr_data=d;
      @(negedge wr_clk); wr_en=0;
    end
  endtask

  task rd(input [7:0] exp);
    begin
      @(negedge rd_clk);
      if (empty) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] unexpected empty on read");
      if (rd_data !== exp) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] data mismatch");
      rd_en=1;
      @(negedge rd_clk); rd_en=0;
    end
  endtask

  initial begin
    repeat(3) @(negedge wr_clk);
    wr_reset_n=1; rd_reset_n=1;
    repeat(4) @(negedge rd_clk);
    if (empty !== 1'b1) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] not empty after reset");
    if (full !== 1'b0) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] full after reset");

    // write pointer pending then aligned
    wr(8'hA1);
    n=0;
    while (empty && n<10) begin @(negedge rd_clk); n=n+1; end
    if (empty) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write pointer never aligned to read domain");
    rd(8'hA1);
    repeat(6) @(negedge rd_clk);
    if (!empty) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] not empty after drain");

    // fill FIFO
    for (i=0;i<4;i=i+1) begin
      if (full) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] early full");
      wr(8'h10+i);
    end
    repeat(2) @(negedge wr_clk);
    if (!full) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] full not asserted");

    // read pointer pending then aligned
    n=0;
    while (empty && n<10) begin @(negedge rd_clk); n=n+1; end
    if (empty) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write ptr not seen when full");
    rd(8'h10);
    n=0;
    while (full && n<10) begin @(negedge wr_clk); n=n+1; end
    if (full) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read pointer never aligned to write domain");

    for (i=1;i<4;i=i+1) rd(8'h10+i);
    repeat(8) @(negedge wr_clk);
    if (full) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] full stuck after drain");
    repeat(6) @(negedge rd_clk);
    if (!empty) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] empty not asserted at end");

    $display("PASS: [REQ_CLOCK_DOMAIN_SYNC]");
    $finish;
  end
endmodule
