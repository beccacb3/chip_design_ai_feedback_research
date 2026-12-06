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

  reg [7:0] q [0:255];
  integer head=0, tail=0, i, accepted, n;
  reg [7:0] cnt=0;

  // Write scoreboard: sample just before posedge
  always @(posedge wr_clk) if (wr_reset_n && wr_en && !full) begin
    q[tail%256] = wr_data; tail = tail+1;
  end
  always @(posedge rd_clk) if (rd_reset_n && rd_en && !empty) begin
    if (head >= tail) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] read from empty model");
    if (rd_data !== q[head%256])
      $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] data mismatch got %h exp %h", rd_data, q[head%256]);
    head = head+1;
  end

  task wr_cycles(input integer k, input en);
    integer j;
    begin
      for (j=0;j<k;j=j+1) begin
        @(negedge wr_clk); wr_en = en; wr_data = cnt; if (en && !full) cnt = cnt+1;
      end
      @(negedge wr_clk); wr_en = 0;
    end
  endtask

  task rd_cycles(input integer k, input en);
    integer j;
    begin
      for (j=0;j<k;j=j+1) begin
        @(negedge rd_clk); rd_en = en;
      end
      @(negedge rd_clk); rd_en = 0;
    end
  endtask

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
    if (empty !== 1 || full !== 0) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] idle flags changed");
    // write_only
    for (i=0;i<10;i=i+1) begin
      @(negedge wr_clk); wr_en = 1; wr_data = cnt; if (!full) cnt = cnt+1;
    end
    @(negedge wr_clk); wr_en = 0;
    settle;
    n = tail - head;
    if (full !== 1) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] full not asserted");
    if (n < 1 || n > 4) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] bad accepted count");
    if (empty !== 0) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] empty while data present");
    // both_disabled while full
    repeat(10) @(negedge wr_clk);
    settle;
    if (full !== 1 || tail-head != n) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] full changed idle");
    // read_only
    for (i=0;i<12;i=i+1) begin @(negedge rd_clk); rd_en = 1; end
    @(negedge rd_clk); rd_en = 0;
    settle;
    if (head != tail) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] not all data read");
    if (empty !== 1) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] empty not asserted");
    if (full !== 0) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] full stuck");
    // both_enabled random
    fork
      begin : w
        integer a;
        for (a=0;a<300;a=a+1) begin
          @(negedge wr_clk); wr_en = $random; wr_data = cnt; if (wr_en && !full) cnt = cnt+1;
        end
        @(negedge wr_clk); wr_en = 0;
      end
      begin : r
        integer b;
        for (b=0;b<300;b=b+1) begin
          @(negedge rd_clk); rd_en = $random;
        end
        @(negedge rd_clk); rd_en = 0;
      end
    join
    settle;
    // drain
    for (i=0;i<10;i=i+1) begin @(negedge rd_clk); rd_en = 1; end
    @(negedge rd_clk); rd_en = 0;
    settle;
    if (head != tail) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] data lost");
    if (empty !== 1) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] not empty at end");
    if (tail < 20) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] too few transfers");
    $display("PASS: [REQ_INDEPENDENT_OPERATION]");
    $finish;
  end
endmodule
