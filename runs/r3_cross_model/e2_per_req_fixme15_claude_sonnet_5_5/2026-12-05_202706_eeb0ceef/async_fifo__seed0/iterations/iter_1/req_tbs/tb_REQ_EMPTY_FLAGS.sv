module tb_REQ_EMPTY_FLAGS;
  reg wr_clk=0, rd_clk=0, wr_reset_n=0, rd_reset_n=0, wr_en=0, rd_en=0;
  reg [7:0] wr_data=0;
  wire [7:0] rd_data;
  wire full, empty, afull, aempty;
  integer i, cnt;
  reg [7:0] q [0:15];
  integer qh, qt;
  reg aempty_at_empty;
  reg aempty_seen_low;

  async_fifo dut(.wr_clk(wr_clk), .wr_reset_n(wr_reset_n), .wr_en(wr_en), .wr_data(wr_data),
    .full(full), .afull(afull), .rd_clk(rd_clk), .rd_reset_n(rd_reset_n), .rd_en(rd_en),
    .empty(empty), .aempty(aempty), .rd_data(rd_data));

  always #5 wr_clk = ~wr_clk;
  always #7 rd_clk = ~rd_clk;

  // Single-cycle write (enable held for exactly one wr_clk edge)
  task wr(input [7:0] d);
    begin
      @(negedge wr_clk);
      wr_en = 1; wr_data = d;
      @(negedge wr_clk);
      wr_en = 0;
      q[qt] = d; qt = qt + 1;
    end
  endtask

  // Single-cycle read with data check (rd_data is the head when not empty)
  task rd;
    reg [7:0] exp;
    begin
      @(negedge rd_clk);
      if (empty !== 1'b0) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] rd attempted while empty flag set");
      exp = q[qh];
      rd_en = 1;
      @(negedge rd_clk);
      rd_en = 0;
      qh = qh + 1;
    end
  endtask

  task settle;
    begin
      repeat (8) @(negedge rd_clk);
    end
  endtask

  initial begin
    qh = 0; qt = 0; cnt = 0;
    #50;
    wr_reset_n = 1; rd_reset_n = 1;
    settle;
    // empty_asserted
    if (empty !== 1'b1) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not asserted after reset");
    // aempty must be a known value; an empty FIFO is at/below any almost-empty threshold
    if (aempty !== 1'b1) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty not asserted when empty");
    aempty_at_empty = aempty;

    // empty_deasserted after one write
    wr(8'hA5);
    settle;
    if (empty !== 1'b0) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not deasserted after write");

    // fill to 4 entries (DP default), checking aempty eventually clears
    aempty_seen_low = (aempty === 1'b0);
    for (i = 1; i < 4; i = i + 1) begin
      wr(8'hA5 + i);
      settle;
      if (empty !== 1'b0) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty set while data present");
      if (aempty === 1'b0) aempty_seen_low = 1;
    end
    // not_almost_empty: with several entries aempty should be low
    if (aempty !== 1'b0) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty still set with entries present");

    // Read out with data check
    for (i = 0; i < 4; i = i + 1) begin
      @(negedge rd_clk);
      if (empty !== 1'b0) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty set before drained");
      if (rd_data !== q[qh]) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] read data mismatch");
      rd_en = 1;
      @(negedge rd_clk);
      rd_en = 0;
      qh = qh + 1;
    end
    settle;
    // empty reasserted, almost empty reasserted
    if (empty !== 1'b1) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not reasserted after draining");
    if (aempty !== 1'b1) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty not reasserted after draining");

    // clear again on new write
    wr(8'h11);
    settle;
    if (empty !== 1'b0) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not cleared on second write");
    @(negedge rd_clk);
    if (rd_data !== 8'h11) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] second read data mismatch");
    rd_en = 1;
    @(negedge rd_clk);
    rd_en = 0;
    settle;
    if (empty !== 1'b1) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not asserted after final read");

    $display("PASS: [REQ_EMPTY_FLAGS]");
    $finish;
  end
endmodule
