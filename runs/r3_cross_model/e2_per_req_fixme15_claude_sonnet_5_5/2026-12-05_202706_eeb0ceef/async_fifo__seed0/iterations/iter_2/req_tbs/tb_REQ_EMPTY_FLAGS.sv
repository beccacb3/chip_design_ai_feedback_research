module tb_REQ_EMPTY_FLAGS;
  reg wr_clk=0, rd_clk=0, wr_reset_n=0, rd_reset_n=0, wr_en=0, rd_en=0;
  reg [7:0] wr_data=0;
  wire [7:0] rd_data;
  wire full, empty, afull, aempty;
  integer i;
  reg [7:0] q [0:15];
  integer qh, qt;
  reg seen_low, seen_high;
  reg aempty_at_empty;

  async_fifo dut(.wr_clk(wr_clk), .wr_reset_n(wr_reset_n), .wr_en(wr_en), .wr_data(wr_data),
    .full(full), .afull(afull), .rd_clk(rd_clk), .rd_reset_n(rd_reset_n), .rd_en(rd_en),
    .empty(empty), .aempty(aempty), .rd_data(rd_data));

  always #5 wr_clk = ~wr_clk;
  always #7 rd_clk = ~rd_clk;

  task wr(input [7:0] d);
    begin
      @(negedge wr_clk);
      wr_en = 1; wr_data = d;
      @(negedge wr_clk);
      wr_en = 0;
      q[qt] = d; qt = qt + 1;
    end
  endtask

  task settle;
    begin
      repeat (8) @(negedge rd_clk);
    end
  endtask

  // Generic flag consistency checks
  task chk_flags;
    begin
      if (^empty === 1'bx) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty is X/Z");
      if (^aempty === 1'bx) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty is X/Z");
      if (aempty === 1'b0 && empty !== 1'b0)
        $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty set while aempty clear");
    end
  endtask

  // Read one entry with data check
  task rd_chk;
    begin
      @(negedge rd_clk);
      if (empty !== 1'b0) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty set before drained");
      if (rd_data !== q[qh]) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] read data mismatch");
      rd_en = 1;
      @(negedge rd_clk);
      rd_en = 0;
      qh = qh + 1;
    end
  endtask

  initial begin
    qh = 0; qt = 0;
    #50;
    wr_reset_n = 1; rd_reset_n = 1;
    settle;
    // empty_asserted
    if (empty !== 1'b1) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not asserted after reset");
    chk_flags;
    aempty_at_empty = aempty;
    $display("INFO: aempty at empty = %b", aempty_at_empty);

    // empty_deasserted after one write
    wr(8'hA5);
    settle;
    if (empty !== 1'b0) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not deasserted after write");
    chk_flags;
    seen_low = (aempty === 1'b0);

    for (i = 1; i < 4; i = i + 1) begin
      wr(8'hA5 + i);
      settle;
      if (empty !== 1'b0) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty set while data present");
      chk_flags;
      if (seen_low && aempty !== 1'b0)
        $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty re-asserted while filling");
      if (aempty === 1'b0) seen_low = 1;
    end
    // not_almost_empty with all entries present
    if (aempty !== 1'b0) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty still set with full data present");

    // Drain: once aempty goes high it must stay high until empty
    seen_high = 0;
    for (i = 0; i < 4; i = i + 1) begin
      rd_chk;
      settle;
      chk_flags;
      if (i < 3) begin
        if (empty !== 1'b0) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty set with data remaining");
        if (seen_high && aempty !== 1'b1)
          $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty dropped while draining");
        if (aempty === 1'b1) seen_high = 1;
      end
    end
    // empty reasserted
    if (empty !== 1'b1) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not reasserted after draining");
    chk_flags;
    if (aempty !== aempty_at_empty)
      $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty at empty differs after drain");

    // clear again on new write
    wr(8'h11);
    settle;
    if (empty !== 1'b0) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not cleared on second write");
    chk_flags;
    rd_chk;
    settle;
    if (empty !== 1'b1) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not asserted after final read");
    chk_flags;

    $display("PASS: [REQ_EMPTY_FLAGS]");
    $finish;
  end
endmodule
