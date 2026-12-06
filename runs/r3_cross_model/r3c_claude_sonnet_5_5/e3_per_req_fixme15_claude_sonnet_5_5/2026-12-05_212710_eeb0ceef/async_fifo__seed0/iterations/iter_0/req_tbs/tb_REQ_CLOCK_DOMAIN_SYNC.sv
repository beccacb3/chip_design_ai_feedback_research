module tb_REQ_CLOCK_DOMAIN_SYNC;
  reg wr_clk=0, rd_clk=0, wr_reset_n=0, rd_reset_n=0, wr_en=0, rd_en=0;
  reg [7:0] wr_data=0;
  wire [7:0] rd_data;
  wire full, empty, afull, aempty;

  async_fifo dut(.wr_clk(wr_clk),.wr_reset_n(wr_reset_n),.wr_en(wr_en),.wr_data(wr_data),
    .full(full),.afull(afull),.rd_clk(rd_clk),.rd_reset_n(rd_reset_n),.rd_en(rd_en),
    .empty(empty),.aempty(aempty),.rd_data(rd_data));

  always #5 wr_clk=~wr_clk;
  always #7 rd_clk=~rd_clk;

  reg [7:0] q[0:63];
  integer wp=0, rp=0;
  integer i, n, cnt;

  task wr_one(input [7:0] d);
    begin
      @(negedge wr_clk);
      wr_data=d; wr_en=1;
      @(negedge wr_clk);
      wr_en=0;
    end
  endtask

  task rd_one;
    reg [7:0] got;
    begin
      @(negedge rd_clk);
      if (empty) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] unexpected empty on read");
      rd_en=1;
      #1 got=rd_data;
      if (got!==q[rp]) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] data mismatch exp %0h got %0h",q[rp],got);
      rp=rp+1;
      @(negedge rd_clk);
      rd_en=0;
    end
  endtask

  initial begin
    #53;
    wr_reset_n=1; rd_reset_n=1;
    repeat(4) @(negedge rd_clk);
    if (!empty) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] not empty after reset");
    if (full) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] full after reset");

    // write pointer pending: one write, empty must not drop at once
    q[wp]=8'hA5; wp=wp+1;
    @(negedge wr_clk); wr_data=8'hA5; wr_en=1;
    @(posedge wr_clk); #1; wr_en=0;
    if (!empty) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] empty dropped before write pointer synchronized");
    // aligned: eventually deasserts
    cnt=0;
    while (empty && cnt<10) begin @(posedge rd_clk); #1; cnt=cnt+1; end
    if (empty) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] write pointer never aligned to read domain");
    if (cnt<2) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] write pointer sync too fast, cnt=%0d",cnt);
    rd_one;
    repeat(6) @(negedge rd_clk);
    if (!empty) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] not empty after drain");

    // fill until full
    n=0;
    while (!full && n<8) begin
      q[wp]=8'h10+n; wp=wp+1;
      wr_one(8'h10+n); n=n+1;
    end
    if (!full) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] full never asserted");
    if (n<1 || n>4) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] bad capacity %0d",n);

    // read pointer pending: read one, full stays until synced
    repeat(6) @(negedge rd_clk);
    if (empty) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] empty with data");
    @(negedge rd_clk);
    rd_en=1; #1;
    if (rd_data!==q[rp]) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] first data mismatch");
    rp=rp+1;
    @(posedge rd_clk); #1; rd_en=0;
    if (!full) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] full dropped before read pointer synchronized");
    cnt=0;
    while (full && cnt<10) begin @(posedge wr_clk); #1; cnt=cnt+1; end
    if (full) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] read pointer never aligned to write domain");
    if (cnt<2) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] read pointer sync too fast");

    // write again after alignment
    q[wp]=8'hE1; wp=wp+1;
    wr_one(8'hE1);
    // drain all
    while (rp<wp) begin
      repeat(6) @(negedge rd_clk);
      rd_one;
    end
    repeat(8) @(negedge rd_clk);
    if (!empty) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] not empty at end of drain");

    // streaming integrity
    for (i=0;i<20;i=i+1) begin
      q[wp]=8'h40+i; wp=wp+1;
      wr_one(8'h40+i);
      repeat(6) @(negedge rd_clk);
      rd_one;
    end
    repeat(8) @(negedge rd_clk);
    if (!empty) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] not empty at end");

    $display("PASS: [REQ_CLOCK_DOMAIN_SYNC]");
    $finish;
  end

  initial begin
    #200000;
    $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] timeout");
  end
endmodule
