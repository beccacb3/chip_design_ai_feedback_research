module tb_REQ_WRITE;
  reg wr_clk=0, rd_clk=0, wr_reset_n=0, rd_reset_n=0, wr_en=0, rd_en=0;
  reg [7:0] wr_data=0;
  wire [7:0] rd_data;
  wire full, empty, afull, aempty;
  reg [7:0] exp_q [0:63];
  integer wp=0, rp=0;
  integer i;

  async_fifo dut(.wr_clk(wr_clk),.wr_reset_n(wr_reset_n),.wr_en(wr_en),.wr_data(wr_data),
    .full(full),.afull(afull),.rd_clk(rd_clk),.rd_reset_n(rd_reset_n),.rd_en(rd_en),
    .empty(empty),.aempty(aempty),.rd_data(rd_data));

  always #5 wr_clk=~wr_clk;
  always #7 rd_clk=~rd_clk;

  task wr(input [7:0] d, input en);
    begin
      @(negedge wr_clk);
      wr_en=en; wr_data=d;
      @(negedge wr_clk);
      wr_en=0;
      if (en) begin exp_q[wp]=d; wp=wp+1; end
    end
  endtask

  task rd_one;
    begin
      @(negedge rd_clk);
      if (empty) $fatal(1,"FAIL: [REQ_WRITE] unexpected empty on read");
      #1;
      if (rd_data !== exp_q[rp])
        $fatal(1,"FAIL: [REQ_WRITE] data mismatch idx %0d got %h exp %h", rp, rd_data, exp_q[rp]);
      rd_en=1;
      @(negedge rd_clk);
      rd_en=0;
      rp=rp+1;
    end
  endtask

  task wait_nonempty;
    integer k;
    begin
      k=0;
      while (empty && k<20) begin @(negedge rd_clk); k=k+1; end
      if (empty) $fatal(1,"FAIL: [REQ_WRITE] empty never deasserted after write");
    end
  endtask

  task drain;
    begin
      while (rp<wp) begin wait_nonempty; rd_one; repeat(2) @(negedge rd_clk); end
    end
  endtask

  initial begin
    repeat(4) @(negedge wr_clk);
    wr_reset_n=1; rd_reset_n=1;
    repeat(4) @(negedge rd_clk);
    if (!empty) $fatal(1,"FAIL: [REQ_WRITE] not empty after reset");

    // write_zero
    wr(8'h00,1);
    wait_nonempty;
    rd_one;
    repeat(6) @(negedge rd_clk);
    if (!empty) $fatal(1,"FAIL: [REQ_WRITE] not empty after draining zero");

    // write_disabled: no pointer advance
    for (i=0;i<4;i=i+1) wr(8'hE0+i,0);
    repeat(6) @(negedge rd_clk);
    if (!empty) $fatal(1,"FAIL: [REQ_WRITE] disabled write changed state");

    // write_nonzero
    wr(8'hA5,1);
    wr(8'hE1,0);
    wr(8'h5A,1);
    wr(8'h3C,1);
    repeat(6) @(negedge rd_clk);
    wait_nonempty;
    rd_one; rd_one; rd_one;
    repeat(6) @(negedge rd_clk);
    if (!empty) $fatal(1,"FAIL: [REQ_WRITE] extra entry from disabled write");

    // write_last_address: fill to DP
    for (i=0;i<4;i=i+1) wr(8'h11*(i+1),1);
    repeat(4) @(negedge wr_clk);
    if (!full) $fatal(1,"FAIL: [REQ_WRITE] not full after DP writes");
    drain;
    repeat(8) @(negedge wr_clk);
    if (full) $fatal(1,"FAIL: [REQ_WRITE] full stuck after drain");

    // wrap-around writes
    for (i=0;i<3;i=i+1) wr(8'h70+i,1);
    wait_nonempty;
    drain;
    repeat(6) @(negedge rd_clk);
    if (!empty) $fatal(1,"FAIL: [REQ_WRITE] not empty at end");

    $display("PASS: [REQ_WRITE]");
    $finish;
  end

  initial begin
    #200000;
    $fatal(1,"FAIL: [REQ_WRITE] timeout");
  end
endmodule
