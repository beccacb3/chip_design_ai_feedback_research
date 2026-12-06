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
  integer i, n;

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

  task fill;
    begin
      for (i=0;i<4;i=i+1) wr_one(8'hA0+i);
      repeat(10) @(negedge wr_clk);
      if (!full) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full not asserted after filling");
      if (!afull) $fatal(1,"FAIL: [REQ_FULL_FLAGS] afull not asserted when full");
    end
  endtask

  task drain;
    begin
      for (i=0;i<4;i=i+1) begin
        n=0;
        while (empty && n<20) begin @(negedge rd_clk); n=n+1; end
        if (empty) $fatal(1,"FAIL: [REQ_FULL_FLAGS] empty stuck during drain");
        rd_one;
      end
      repeat(10) @(negedge wr_clk);
      if (full) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full not deasserted after reads");
      if (afull) $fatal(1,"FAIL: [REQ_FULL_FLAGS] afull not deasserted after drain");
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
    // partial: one write is not full
    wr_one(8'h55);
    repeat(10) @(negedge wr_clk);
    if (full) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full with one entry");
    $display("PASS: [REQ_FULL_FLAGS]");
    $finish;
  end

  initial begin
    #100000;
    $fatal(1,"FAIL: [REQ_FULL_FLAGS] timeout");
  end
endmodule
