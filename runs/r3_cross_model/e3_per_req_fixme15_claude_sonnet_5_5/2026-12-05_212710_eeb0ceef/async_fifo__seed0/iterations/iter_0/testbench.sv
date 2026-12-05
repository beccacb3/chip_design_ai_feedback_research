`timescale 1ns/1ps

// ===== Requirement Group: REQ_WRITE =====
module tb_REQ_WRITE;
    reg __req_done = 1'b0;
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
      if (empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] unexpected empty on read"); end
      #1;
      if (rd_data !== exp_q[rp])
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] data mismatch idx %0d got %h exp %h", rp, rd_data, exp_q[rp]); end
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
      if (empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] empty never deasserted after write"); end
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
    if (!empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] not empty after reset"); end

    // write_zero
    wr(8'h00,1);
    wait_nonempty;
    rd_one;
    repeat(6) @(negedge rd_clk);
    if (!empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] not empty after draining zero"); end

    // write_disabled: no pointer advance
    for (i=0;i<4;i=i+1) wr(8'hE0+i,0);
    repeat(6) @(negedge rd_clk);
    if (!empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] disabled write changed state"); end

    // write_nonzero
    wr(8'hA5,1);
    wr(8'hE1,0);
    wr(8'h5A,1);
    wr(8'h3C,1);
    repeat(6) @(negedge rd_clk);
    wait_nonempty;
    rd_one; rd_one; rd_one;
    repeat(6) @(negedge rd_clk);
    if (!empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] extra entry from disabled write"); end

    // write_last_address: fill to DP
    for (i=0;i<4;i=i+1) wr(8'h11*(i+1),1);
    repeat(4) @(negedge wr_clk);
    if (!full) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] not full after DP writes"); end
    drain;
    repeat(8) @(negedge wr_clk);
    if (full) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] full stuck after drain"); end

    // wrap-around writes
    for (i=0;i<3;i=i+1) wr(8'h70+i,1);
    wait_nonempty;
    drain;
    repeat(6) @(negedge rd_clk);
    if (!empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] not empty at end"); end

    $display("PASS: [REQ_WRITE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  initial begin
    #200000;
    begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] timeout"); end
  end
endmodule

// ===== Requirement Group: REQ_CLOCK_DOMAIN_SYNC =====
module tb_REQ_CLOCK_DOMAIN_SYNC;
    reg __req_done = 1'b0;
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
      if (empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] unexpected empty on read"); end
      rd_en=1;
      #1 got=rd_data;
      if (got!==q[rp]) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] data mismatch exp %0h got %0h",q[rp],got); end
      rp=rp+1;
      @(negedge rd_clk);
      rd_en=0;
    end
  endtask

  initial begin
    #53;
    wr_reset_n=1; rd_reset_n=1;
    repeat(4) @(negedge rd_clk);
    if (!empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] not empty after reset"); end
    if (full) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] full after reset"); end

    // write pointer pending: one write, empty must not drop at once
    q[wp]=8'hA5; wp=wp+1;
    @(negedge wr_clk); wr_data=8'hA5; wr_en=1;
    @(posedge wr_clk); #1; wr_en=0;
    if (!empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] empty dropped before write pointer synchronized"); end
    // aligned: eventually deasserts
    cnt=0;
    while (empty && cnt<10) begin @(posedge rd_clk); #1; cnt=cnt+1; end
    if (empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] write pointer never aligned to read domain"); end
    if (cnt<2) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] write pointer sync too fast, cnt=%0d",cnt); end
    rd_one;
    repeat(6) @(negedge rd_clk);
    if (!empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] not empty after drain"); end

    // fill until full
    n=0;
    while (!full && n<8) begin
      q[wp]=8'h10+n; wp=wp+1;
      wr_one(8'h10+n); n=n+1;
    end
    if (!full) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] full never asserted"); end
    if (n<1 || n>4) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] bad capacity %0d",n); end

    // read pointer pending: read one, full stays until synced
    repeat(6) @(negedge rd_clk);
    if (empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] empty with data"); end
    @(negedge rd_clk);
    rd_en=1; #1;
    if (rd_data!==q[rp]) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] first data mismatch"); end
    rp=rp+1;
    @(posedge rd_clk); #1; rd_en=0;
    if (!full) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] full dropped before read pointer synchronized"); end
    cnt=0;
    while (full && cnt<10) begin @(posedge wr_clk); #1; cnt=cnt+1; end
    if (full) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] read pointer never aligned to write domain"); end
    if (cnt<2) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] read pointer sync too fast"); end

    // write again after alignment
    q[wp]=8'hE1; wp=wp+1;
    wr_one(8'hE1);
    // drain all
    while (rp<wp) begin
      repeat(6) @(negedge rd_clk);
      rd_one;
    end
    repeat(8) @(negedge rd_clk);
    if (!empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] not empty at end of drain"); end

    // streaming integrity
    for (i=0;i<20;i=i+1) begin
      q[wp]=8'h40+i; wp=wp+1;
      wr_one(8'h40+i);
      repeat(6) @(negedge rd_clk);
      rd_one;
    end
    repeat(8) @(negedge rd_clk);
    if (!empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] not empty at end"); end

    $display("PASS: [REQ_CLOCK_DOMAIN_SYNC]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  initial begin
    #200000;
    begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] timeout"); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module async_fifo_combined_tb;
    tb_REQ_WRITE u_REQ_WRITE();
    tb_REQ_CLOCK_DOMAIN_SYNC u_REQ_CLOCK_DOMAIN_SYNC();

    initial begin
        wait (u_REQ_WRITE.__req_done && u_REQ_CLOCK_DOMAIN_SYNC.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
