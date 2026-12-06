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

  reg [7:0] q[$];
  reg [7:0] exp;
  integer wr_acc=0, rd_acc=0;
  reg [7:0] cnt=1;
  integer i;
  reg r;

  // scoreboard: sampled at posedge before NBA updates
  always @(posedge wr_clk) if (wr_reset_n && wr_en) begin
    if (full) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] write driven while full");
    q.push_back(wr_data); wr_acc = wr_acc+1;
  end
  always @(posedge rd_clk) if (rd_reset_n && rd_en) begin
    if (empty) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] read driven while empty");
    rd_acc = rd_acc+1;
    if (q.size()==0) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] read from empty model");
    exp = q.pop_front();
    if (rd_data !== exp)
      $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] data mismatch got %h exp %h", rd_data, exp);
  end

  // flag-gated drivers
  task wr_cycle(input en);
    begin
      @(negedge wr_clk);
      if (en && !full) begin wr_en=1; wr_data=cnt; cnt=cnt+1; end
      else begin wr_en=0; wr_data=$random; end
    end
  endtask
  task rd_cycle(input en);
    begin
      @(negedge rd_clk);
      rd_en = en && !empty;
    end
  endtask

  initial begin
    repeat(4) @(negedge wr_clk);
    wr_reset_n=1; rd_reset_n=1;
    repeat(4) @(negedge rd_clk);
    if (empty!==1) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] not empty after reset");
    if (full!==0) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] full after reset");

    // write only: fill until full (bounded)
    for (i=0;i<4;i=i+1) wr_cycle(1);
    wr_cycle(0);
    repeat(6) @(negedge rd_clk);
    if (full!==1) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] not full after 4 writes");
    if (empty!==0) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] empty with data present");
    if (wr_acc!==4) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] accepted %0d writes", wr_acc);
    // request writes while full: gating must suppress them
    for (i=0;i<3;i=i+1) begin wr_cycle(1); if (wr_en) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] wr_en while full"); end
    wr_cycle(0);
    if (wr_acc!==4 || q.size()!==4) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] model changed while full");

    // both disabled
    repeat(10) @(negedge rd_clk);
    if (full!==1 || empty!==0) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] flags changed when idle");
    if (rd_acc!==0) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] unexpected reads when idle");

    // read only
    for (i=0;i<4;i=i+1) rd_cycle(1);
    rd_cycle(0);
    repeat(6) @(negedge wr_clk);
    if (rd_acc!==4) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] popped %0d", rd_acc);
    if (empty!==1) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] not empty after drain");
    if (full!==0) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] full after drain");
    for (i=0;i<3;i=i+1) begin rd_cycle(1); if (rd_en) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] rd_en while empty"); end
    rd_cycle(0);
    if (rd_acc!==4) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] read while empty");

    // both enabled, concurrent random
    fork
      begin repeat(400) begin r=$random; wr_cycle(r); end wr_cycle(0); end
      begin repeat(400) begin r=$random; rd_cycle(r); end rd_cycle(0); end
    join
    // both enabled continuously
    fork
      begin repeat(100) wr_cycle(1); wr_cycle(0); end
      begin repeat(100) rd_cycle(1); rd_cycle(0); end
    join
    // drain
    repeat(8) @(negedge rd_clk);
    repeat(20) rd_cycle(1);
    rd_cycle(0);
    repeat(8) @(negedge rd_clk);
    if (q.size()!==0) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] data left in model %0d", q.size());
    if (empty!==1) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] not empty at end");
    if (wr_acc!==rd_acc) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] count mismatch");
    $display("PASS: [REQ_INDEPENDENT_OPERATION]");
    $finish;
  end

  initial begin #2000000; $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] timeout"); end
endmodule
