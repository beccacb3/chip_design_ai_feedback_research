module tb_REQ_POINTER_WRAPAROUND;
  reg wr_clk=0, rd_clk=0, wr_reset_n=0, rd_reset_n=0, wr_en=0, rd_en=0;
  reg [7:0] wr_data=0;
  wire [7:0] rd_data;
  wire full, empty, afull, aempty;
  async_fifo dut(.wr_clk(wr_clk),.wr_reset_n(wr_reset_n),.wr_en(wr_en),.wr_data(wr_data),
    .full(full),.afull(afull),.rd_clk(rd_clk),.rd_reset_n(rd_reset_n),.rd_en(rd_en),
    .empty(empty),.aempty(aempty),.rd_data(rd_data));
  always #5 wr_clk=~wr_clk;
  always #7 rd_clk=~rd_clk;

  reg [7:0] q[0:4095];
  integer head=0, tail=0, seed=1;
  reg [7:0] cnt=0;

  task wr1;
    begin
      @(negedge wr_clk);
      if (!full) begin
        wr_data=cnt; wr_en=1; q[tail]=cnt; tail=tail+1; cnt=cnt+1;
      end
      @(negedge wr_clk);
      wr_en=0;
    end
  endtask

  task rd1;
    begin
      @(negedge rd_clk);
      if (!empty) begin
        if (head>=tail) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] empty low but model empty");
        if (rd_data!==q[head]) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] data mismatch got %0d exp %0d",rd_data,q[head]);
        rd_en=1; head=head+1;
      end
      @(negedge rd_clk);
      rd_en=0;
    end
  endtask

  task settle; begin repeat(8) @(negedge wr_clk); repeat(8) @(negedge rd_clk); end endtask

  task nwrite(input integer n);
    integer i;
    begin for(i=0;i<n;i=i+1) wr1; end
  endtask
  task nread(input integer n);
    integer i;
    begin for(i=0;i<n;i=i+1) rd1; end
  endtask

  integer r, k, n;
  initial begin
    repeat(4) @(negedge wr_clk);
    wr_reset_n=1; rd_reset_n=1;
    settle;
    if (empty!==1) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] not empty after reset");
    if (full!==0) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] full after reset");
    // fill, overflow attempt, drain, repeated to wrap
    for (r=0;r<6;r=r+1) begin
      nwrite(4);
      settle;
      if (full!==1) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] full not set round %0d",r);
      if (empty!==0) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] empty set when full");
      nwrite(1); // ignored
      nread(4);
      settle;
      if (empty!==1) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] empty not set round %0d",r);
      if (full!==0) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] full stuck round %0d",r);
      if (head!==tail) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] count mismatch");
      nread(1); // underflow attempt
      // offset pointers
      nwrite(r%4+1); settle; nread(r%4+1); settle;
    end
    // partial occupancy with wrap
    for (r=0;r<10;r=r+1) begin
      nwrite(3); settle;
      if (full!==0 || empty!==0) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] flags wrong at 3 entries");
      nread(2); settle;
      if (full!==0 || empty!==0) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] flags wrong at 1 entry");
      nread(1); settle;
      if (empty!==1) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] empty expected");
    end
    // concurrent streaming
    fork
      begin : w
        integer i;
        for (i=0;i<200;i=i+1) begin
          @(negedge wr_clk);
          if (!full && ($random(seed)&1)) begin
            wr_data=cnt; wr_en=1; q[tail]=cnt; tail=tail+1; cnt=cnt+1;
          end else wr_en=0;
        end
        @(negedge wr_clk); wr_en=0;
      end
      begin : rr
        integer j;
        for (j=0;j<400;j=j+1) begin
          @(negedge rd_clk);
          rd_en=0;
          if (!empty && ($random(seed)&1)) begin
            if (rd_data!==q[head]) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] stream mismatch got %0d exp %0d",rd_data,q[head]);
            rd_en=1; head=head+1;
          end
        end
        @(negedge rd_clk); rd_en=0;
      end
    join
    settle;
    nread(10);
    settle;
    if (head!==tail) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] entries lost");
    if (empty!==1) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] final empty expected");
    $display("PASS: [REQ_POINTER_WRAPAROUND]");
    $finish;
  end
endmodule
