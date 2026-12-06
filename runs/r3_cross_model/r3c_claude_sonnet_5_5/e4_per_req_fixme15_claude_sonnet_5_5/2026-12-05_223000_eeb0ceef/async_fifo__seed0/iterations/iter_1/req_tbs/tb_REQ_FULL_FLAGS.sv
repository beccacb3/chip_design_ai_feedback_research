module tb_REQ_FULL_FLAGS;
  reg wr_clk=0, rd_clk=0, wr_reset_n=0, rd_reset_n=0, wr_en=0, rd_en=0;
  reg [7:0] wr_data=0;
  wire [7:0] rd_data;
  wire full, empty, afull, aempty;
  async_fifo dut(.wr_clk(wr_clk),.wr_reset_n(wr_reset_n),.wr_en(wr_en),.wr_data(wr_data),
    .full(full),.afull(afull),.rd_clk(rd_clk),.rd_reset_n(rd_reset_n),.rd_en(rd_en),
    .empty(empty),.aempty(aempty),.rd_data(rd_data));
  always #5 wr_clk=~wr_clk;
  always #7 rd_clk=~rd_clk;

  localparam DEPTH = 4;
  integer i, n, cnt;
  integer rise_cnt, fall_cnt;
  reg seen_afull;

  task wr_one(input [7:0] d);
    begin
      @(negedge wr_clk);
      wr_en=1; wr_data=d;
      @(negedge wr_clk);
      wr_en=0;
    end
  endtask

  task rd_one;
    begin
      @(negedge rd_clk);
      rd_en=1;
      @(negedge rd_clk);
      rd_en=0;
    end
  endtask

  task settle;
    begin
      repeat(12) @(negedge wr_clk);
    end
  endtask

  // Fill one entry at a time; track afull monotonicity and threshold.
  task fill;
    begin
      seen_afull = 0;
      rise_cnt = -1;
      for (i=0;i<DEPTH;i=i+1) begin
        if (full) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full asserted early at count %0d", i);
        wr_one(8'hA0+i);
        settle;
        cnt = i+1;
        if (afull && !seen_afull) begin seen_afull=1; rise_cnt=cnt; end
        if (seen_afull && !afull) $fatal(1,"FAIL: [REQ_FULL_FLAGS] afull not monotonic while filling at count %0d", cnt);
        if (cnt < DEPTH && full) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full asserted before FIFO full, count %0d", cnt);
      end
      if (!full) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full not asserted after filling");
      if (!afull) $fatal(1,"FAIL: [REQ_FULL_FLAGS] afull not asserted when FIFO full");
      if (rise_cnt < 2) $fatal(1,"FAIL: [REQ_FULL_FLAGS] afull asserted too early (count %0d)", rise_cnt);
      // write while full must not corrupt/clear flags
      wr_one(8'hEE);
      settle;
      if (!full) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full dropped after write attempt while full");
    end
  endtask

  task drain;
    begin
      seen_afull = 1;
      fall_cnt = -1;
      for (i=0;i<DEPTH;i=i+1) begin
        n=0;
        while (empty && n<30) begin @(negedge rd_clk); n=n+1; end
        if (empty) $fatal(1,"FAIL: [REQ_FULL_FLAGS] empty stuck during drain");
        rd_one;
        settle;
        cnt = DEPTH-1-i;
        if (i==0 && full) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full not deasserted after one read");
        if (!afull && seen_afull) begin seen_afull=0; fall_cnt=cnt; end
        if (afull && !seen_afull) $fatal(1,"FAIL: [REQ_FULL_FLAGS] afull not monotonic while draining at count %0d", cnt);
        if (full) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full still high at count %0d", cnt);
      end
      if (afull) $fatal(1,"FAIL: [REQ_FULL_FLAGS] afull not deasserted after drain");
      if (fall_cnt < 0) $fatal(1,"FAIL: [REQ_FULL_FLAGS] afull never deasserted");
    end
  endtask

  initial begin
    repeat(4) @(negedge wr_clk);
    wr_reset_n=1; rd_reset_n=1;
    repeat(6) @(negedge wr_clk);
    if (full) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full after reset");
    if (afull) $fatal(1,"FAIL: [REQ_FULL_FLAGS] afull after reset");
    fill;
    drain;
    fill;
    drain;
    // one entry: not full, not almost full
    wr_one(8'h55);
    settle;
    if (full) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full with one entry");
    if (afull) $fatal(1,"FAIL: [REQ_FULL_FLAGS] afull with one entry");
    $display("PASS: [REQ_FULL_FLAGS]");
    $finish;
  end

  initial begin
    #200000;
    $fatal(1,"FAIL: [REQ_FULL_FLAGS] timeout");
  end
endmodule
