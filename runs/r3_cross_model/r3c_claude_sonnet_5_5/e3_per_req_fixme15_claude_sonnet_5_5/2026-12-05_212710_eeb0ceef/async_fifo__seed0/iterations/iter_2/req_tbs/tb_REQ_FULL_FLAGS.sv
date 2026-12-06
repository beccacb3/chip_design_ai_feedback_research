module tb_REQ_FULL_FLAGS;
  localparam DPL = 4;
  reg wr_clk=0, rd_clk=0, wr_reset_n=0, rd_reset_n=0, wr_en=0, rd_en=0;
  reg [7:0] wr_data=0;
  wire [7:0] rd_data;
  wire full, empty, afull, aempty;

  async_fifo dut(.wr_clk(wr_clk), .wr_reset_n(wr_reset_n), .wr_en(wr_en),
    .wr_data(wr_data), .full(full), .afull(afull), .rd_clk(rd_clk),
    .rd_reset_n(rd_reset_n), .rd_en(rd_en), .empty(empty), .aempty(aempty),
    .rd_data(rd_data));

  always #5 wr_clk = ~wr_clk;
  always #7 rd_clk = ~rd_clk;

  reg [7:0] q [0:63];
  integer wp=0, rp=0, i;
  reg seen_afull_hi;
  reg [7:0] exp_d;

  // exactly one wr_clk edge of write
  task wr(input [7:0] d);
    begin
      @(negedge wr_clk);
      wr_en = 1; wr_data = d;
      @(negedge wr_clk);
      wr_en = 0;
    end
  endtask

  // legal write with scoreboard update
  task wr_sb(input [7:0] d);
    begin
      q[wp] = d;
      wr(d);
      wp = wp + 1;
    end
  endtask

  // exactly one rd_clk edge of read, data checked before the edge
  task rd1;
    begin
      @(negedge rd_clk);
      rd_en = 1;
      #1;
      exp_d = q[rp];
      if (rd_data !== exp_d)
        $fatal(1, "FAIL: [REQ_FULL_FLAGS] data mismatch idx %0d got %h exp %h", rp, rd_data, exp_d);
      @(negedge rd_clk);
      rd_en = 0;
      rp = rp + 1;
    end
  endtask

  task settle;
    begin repeat(6) @(negedge wr_clk); repeat(6) @(negedge rd_clk); #1; end
  endtask

  task chk_known;
    begin
      if (full !== 1'b0 && full !== 1'b1)
        $fatal(1, "FAIL: [REQ_FULL_FLAGS] full unknown");
      if (afull !== 1'b0 && afull !== 1'b1)
        $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull unknown");
    end
  endtask

  initial begin
    repeat(4) @(negedge wr_clk);
    wr_reset_n = 1; rd_reset_n = 1;
    settle;
    chk_known;
    if (full !== 1'b0) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full after reset");
    if (afull !== 1'b0) $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull after reset");

    // fill one at a time
    seen_afull_hi = 0;
    for (i=0; i<DPL; i=i+1) begin
      if (full !== 1'b0) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full early at %0d", i);
      wr_sb(8'hA0 + i);
      settle;
      chk_known;
      if (afull === 1'b1) seen_afull_hi = 1;
    end
    if (full !== 1'b1) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full not asserted");
    if (!seen_afull_hi) $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull never asserted while filling");

    // overflow attempt must not change state
    wr(8'hEE);
    settle;
    if (full !== 1'b1) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full dropped after overflow write");

    // read one, full should clear
    rd1;
    settle;
    chk_known;
    if (full !== 1'b0) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full not deasserted after read");

    // refill to full again
    wr_sb(8'hC0);
    settle;
    if (full !== 1'b1) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full not reasserted");

    // drain all (data order checked), afull must be seen low at the end
    while (rp < wp) begin
      rd1;
      settle;
      chk_known;
    end
    if (empty !== 1'b1) $fatal(1, "FAIL: [REQ_FULL_FLAGS] not empty after drain");
    if (full !== 1'b0) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full after drain");
    if (afull !== 1'b0) $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull after drain");

    $display("PASS: [REQ_FULL_FLAGS]");
    $finish;
  end
endmodule
