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
  reg afull_seen;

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

  task fill;
    begin
      for (i=0;i<DEPTH;i=i+1) begin
        if (full) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full asserted early at count %0d", i);
        wr_one(8'hA0+i);
        settle;
        cnt = i+1;
        if (afull) afull_seen = 1;
        if (cnt < DEPTH && full) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full asserted before FIFO full, count %0d", cnt);
        if (cnt == 1 && afull) $fatal(1,"FAIL: [REQ_FULL_FLAGS] afull asserted with one entry");
      end
      if (!full) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full not asserted after filling");
      // write while full must not clear full
      wr_one(8'hEE);
      settle;
      if (!full) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full dropped after write attempt while full");
    end
  endtask

  task drain;
    begin
      for (i=0;i<DEPTH;i=i+1) begin
        n=0;
        while (empty && n<30) begin @(negedge rd_clk); n=n+1; end
        if (empty) $fatal(1,"FAIL: [REQ_FULL_FLAGS] empty stuck during drain");
        rd_one;
        settle;
        if (i==0 && full) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full not deasserted after one read");
        if (full) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full still high after read %0d", i+1);
      end
      settle;
      if (afull) $fatal(1,"FAIL: [REQ_FULL_FLAGS] afull not deasserted after drain");
      if (full) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full high after drain");
    end
  endtask

  initial begin
    afull_seen = 0;
    repeat(4) @(negedge wr_clk);
    wr_reset_n=1; rd_reset_n=1;
    repeat(6) @(negedge wr_clk);
    if (full) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full after reset");
    if (afull) $fatal(1,"FAIL: [REQ_FULL_FLAGS] afull after reset");
    fill;
    drain;
    fill;
    drain;
    if (!afull_seen) $fatal(1,"FAIL: [REQ_FULL_FLAGS] afull never observed while filling");
    // one entry: not full, not almost full
    wr_one(8'h55);
    settle;
    if (full) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full with one entry");
    if (afull) $fatal(1,"FAIL: [REQ_FULL_FLAGS] afull with one entry");
    $display("PASS: [REQ_FULL_FLAGS]");
    $finish;
  end

  initial begin
    #300000;
    $fatal(1,"FAIL: [REQ_FULL_FLAGS] timeout");
  end
endmodule
