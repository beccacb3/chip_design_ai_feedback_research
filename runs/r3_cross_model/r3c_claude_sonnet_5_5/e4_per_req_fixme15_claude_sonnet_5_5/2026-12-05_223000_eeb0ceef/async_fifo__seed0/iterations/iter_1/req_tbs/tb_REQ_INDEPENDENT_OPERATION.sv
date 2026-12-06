module tb_REQ_INDEPENDENT_OPERATION;
  reg wr_clk=0, rd_clk=0, wr_reset_n=0, rd_reset_n=0, wr_en=0, rd_en=0;
  reg [7:0] wr_data=0;
  wire [7:0] rd_data;
  wire full, empty, afull, aempty;

  async_fifo dut(.wr_clk(wr_clk),.wr_reset_n(wr_reset_n),.wr_en(wr_en),.wr_data(wr_data),
    .full(full),.afull(afull),.rd_clk(rd_clk),.rd_reset_n(rd_reset_n),.rd_en(rd_en),
    .empty(empty),.aempty(aempty),.rd_data(rd_data));

  always #5 wr_clk = ~wr_clk;
  always #7 rd_clk = ~rd_clk;

  reg [7:0] q [0:1023];
  integer head=0, tail=0, i, n;
  reg [7:0] cnt=0;
  reg want_wr=0, want_rd=0;
  reg [7:0] exp_d;

  // Watchdog
  initial begin #200000; $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] timeout"); end

  // Stimulus is gated by flags at negedge, so every asserted enable is legal.
  // Scoreboard: write recorded at posedge when wr_en asserted (flags stable since negedge).
  always @(posedge wr_clk) if (wr_reset_n && wr_en) begin
    q[tail%1024] = wr_data; tail = tail+1;
  end
  always @(posedge rd_clk) if (rd_reset_n && rd_en) begin
    if (head >= tail) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] read from empty model");
    exp_d = q[head%1024];
    if (rd_data !== exp_d)
      $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] data mismatch got %h exp %h", rd_data, exp_d);
    head = head+1;
  end

  // Drive gated enables at negedges
  always @(negedge wr_clk) begin
    if (want_wr && !full && wr_reset_n) begin
      wr_en = 1; wr_data = cnt; cnt = cnt+1;
    end else wr_en = 0;
  end
  always @(negedge rd_clk) begin
    if (want_rd && !empty && rd_reset_n) rd_en = 1; else rd_en = 0;
  end

  task settle; begin repeat(8) @(negedge wr_clk); repeat(8) @(negedge rd_clk); end endtask

  initial begin
    repeat(3) @(negedge wr_clk);
    wr_reset_n = 1; rd_reset_n = 1;
    settle;
    // both_disabled
    if (empty !== 1) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] not empty after reset");
    if (full !== 0) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] full after reset");
    repeat(10) @(negedge wr_clk);
    settle;
    if (empty !== 1 || full !== 0 || tail != 0) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] idle flags changed");
    // write_only
    want_wr = 1;
    repeat(12) @(negedge wr_clk);
    want_wr = 0;
    @(negedge wr_clk);
    settle;
    n = tail - head;
    if (full !== 1) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] full not asserted");
    if (n < 1 || n > 4) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] bad accepted count");
    if (empty !== 0) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] empty while data present");
    // both_disabled while full
    repeat(10) @(negedge wr_clk);
    settle;
    if (full !== 1 || (tail-head) != n) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] full changed idle");
    // read_only
    want_rd = 1;
    repeat(12) @(negedge rd_clk);
    want_rd = 0;
    @(negedge rd_clk);
    settle;
    if (head != tail) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] not all data read");
    if (empty !== 1) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] empty not asserted");
    if (full !== 0) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] full stuck");
    // both_enabled random
    fork
      begin : w
        integer a;
        for (a=0;a<300;a=a+1) begin
          @(posedge wr_clk); #1 want_wr = $random;
        end
        want_wr = 0;
      end
      begin : r
        integer b;
        for (b=0;b<300;b=b+1) begin
          @(posedge rd_clk); #1 want_rd = $random;
        end
        want_rd = 0;
      end
    join
    settle;
    // both enabled continuously
    want_wr = 1; want_rd = 1;
    repeat(100) @(negedge wr_clk);
    want_wr = 0;
    settle;
    // drain
    want_rd = 1;
    repeat(10) @(negedge rd_clk);
    want_rd = 0;
    @(negedge rd_clk);
    settle;
    if (head != tail) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] data lost");
    if (empty !== 1) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] not empty at end");
    if (tail < 20) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] too few transfers");
    $display("PASS: [REQ_INDEPENDENT_OPERATION]");
    $finish;
  end
endmodule
