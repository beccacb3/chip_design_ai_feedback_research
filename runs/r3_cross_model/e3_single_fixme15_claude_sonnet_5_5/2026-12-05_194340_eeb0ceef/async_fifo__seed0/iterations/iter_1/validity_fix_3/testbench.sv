`timescale 1ns/1ps
module tb;
  reg wr_clk=0, rd_clk=0, wr_reset_n=0, rd_reset_n=0, wr_en=0, rd_en=0;
  reg [7:0] wr_data=0;
  wire [7:0] rd_data;
  wire full, empty, afull, aempty;

  async_fifo dut(.wr_clk(wr_clk),.wr_reset_n(wr_reset_n),.wr_en(wr_en),
    .wr_data(wr_data),.full(full),.afull(afull),.rd_clk(rd_clk),
    .rd_reset_n(rd_reset_n),.rd_en(rd_en),.empty(empty),.aempty(aempty),
    .rd_data(rd_data));

  always #5 wr_clk=~wr_clk;
  always #7 rd_clk=~rd_clk;

  reg [7:0] q[$];
  reg [7:0] exp, got;
  reg [7:0] dtmp;
  integer i, cyc, n, cap, cnt;
  reg afull_seen, aempty_seen;
  reg afull_ever, aempty_ever;

  task settle;
  begin repeat(8) @(posedge wr_clk); repeat(8) @(posedge rd_clk); #1; end
  endtask

  task chk_known(input [255:0] tag);
  begin
    if ((^{afull,aempty,full,empty}) === 1'bx)
      $fatal(1,"FAIL: [REQ_FULL_FLAGS] flag unknown (%0s)",tag);
  end
  endtask

  // Single-cycle legal write
  task do_write(input [7:0] d);
  begin
    @(negedge wr_clk);
    if (full) $fatal(1,"FAIL: [REQ_WRITE] unexpected full before write");
    wr_data=d; wr_en=1; q.push_back(d);
    @(negedge wr_clk); wr_en=0;
  end
  endtask

  // Single-cycle legal read
  task do_read;
  begin
    @(negedge rd_clk);
    if (empty) $fatal(1,"FAIL: [REQ_READ] unexpected empty before read");
    rd_en=1; #1;
    got=rd_data;
    if (q.size()==0) $fatal(1,"FAIL: [REQ_READ] model queue empty");
    exp=q.pop_front();
    if (got!==exp) $fatal(1,"FAIL: [REQ_READ] data mismatch got %h exp %h",got,exp);
    @(negedge rd_clk); rd_en=0;
  end
  endtask

  task chk_idle_empty(input [255:0] tag);
  begin
    if (empty!==1) $fatal(1,"FAIL: [REQ_EMPTY_FLAGS] empty not 1 (%0s)",tag);
    if (full!==0)  $fatal(1,"FAIL: [REQ_FULL_FLAGS] full not 0 (%0s)",tag);
    chk_known(tag);
    if (afull!==0) $fatal(1,"FAIL: [REQ_FULL_FLAGS] afull set when empty (%0s)",tag);
  end
  endtask

  initial begin
    cap=0; afull_ever=0; aempty_ever=0;
    #40;
    repeat(4) @(posedge wr_clk);
    repeat(4) @(posedge rd_clk);
    #1;
    if (empty!==1) $fatal(1,"FAIL: [REQ_RESET] empty not set in reset");
    if (full!==0) $fatal(1,"FAIL: [REQ_RESET] full set in reset");
    @(negedge wr_clk); wr_reset_n=1;
    @(negedge rd_clk); rd_reset_n=1;
    settle;
    chk_idle_empty("after reset");

    // disabled write and disabled read (no illegal reads on empty)
    @(negedge wr_clk); wr_data=8'h55; wr_en=0;
    settle;
    chk_idle_empty("disabled write");
    @(negedge rd_clk); rd_en=0; repeat(3) @(negedge rd_clk);
    settle;
    chk_idle_empty("disabled read");

    // fill/drain cycles for wraparound
    for (cyc=0; cyc<5; cyc=cyc+1) begin
      afull_seen=0; aempty_seen=1; n=0;
      while (full!==1 && n<8) begin
        dtmp = (cyc==0 && n==0) ? 8'h00 : (cyc*16+n*3+1);
        do_write(dtmp);
        n=n+1;
        settle;
        chk_known("filling");
        if (empty!==0) $fatal(1,"FAIL: [REQ_EMPTY_FLAGS] empty not deasserted");
        if (afull===1) begin afull_seen=1; afull_ever=1; end
        else if (afull_seen) $fatal(1,"FAIL: [REQ_FULL_FLAGS] afull not monotonic filling");
        if (aempty===0) aempty_seen=0;
        else if (!aempty_seen) $fatal(1,"FAIL: [REQ_EMPTY_FLAGS] aempty not monotonic filling");
      end
      if (full!==1) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full not asserted");
      if (n<1 || n>4) $fatal(1,"FAIL: [REQ_FULL_FLAGS] bad capacity %0d",n);
      if (cyc==0) cap=n;
      else if (n!==cap) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] capacity changed %0d vs %0d",n,cap);
      if (empty!==0) $fatal(1,"FAIL: [REQ_EMPTY_FLAGS] empty when full");
      aempty_seen=0;
      for (i=0;i<cap;i=i+1) begin
        do_read;
        settle;
        chk_known("draining");
        if (i==0 && full!==0) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full not deasserted");
        if (afull===1 && afull_seen==0) $fatal(1,"FAIL: [REQ_FULL_FLAGS] afull reappeared draining");
        if (afull===0) afull_seen=0;
        if (aempty===1) begin aempty_seen=1; aempty_ever=1; end
        else if (aempty_seen) $fatal(1,"FAIL: [REQ_EMPTY_FLAGS] aempty not monotonic draining");
      end
      chk_idle_empty("after drain");
      if (q.size()!=0) $fatal(1,"FAIL: [REQ_READ] model not drained");
    end

    // partial fill
    cnt = (cap>=2) ? 2 : 1;
    do_write(8'hA1); if (cnt==2) do_write(8'hB2);
    settle;
    if (cnt<cap && full!==0) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full when not at capacity");
    if (empty!==0) $fatal(1,"FAIL: [REQ_EMPTY_FLAGS] empty with data");
    chk_known("partial");
    for (i=0;i<cnt;i=i+1) do_read;
    settle;
    if (empty!==1) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] empty after drain");
    if (full!==0) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] full after drain");

    // concurrent independent operation
    fork
      begin : wrp
        integer m;
        for (m=0;m<40;m=m+1) begin
          @(negedge wr_clk);
          while (full) @(negedge wr_clk);
          wr_data=m+8'h30; wr_en=1;
          q.push_back(m+8'h30);
          @(negedge wr_clk); wr_en=0;
          if (m%5==0) repeat(3) @(negedge wr_clk);
        end
      end
      begin : rdp
        integer kk; kk=0;
        while (kk<40) begin
          @(negedge rd_clk);
          if (!empty) begin
            rd_en=1; #1; got=rd_data;
            if (q.size()==0) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] underflow model");
            exp=q.pop_front();
            if (got!==exp) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] data %h exp %h",got,exp);
            kk=kk+1;
            @(negedge rd_clk); rd_en=0;
          end
        end
      end
    join
    settle;
    if (q.size()!=0) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] leftover model data");
    chk_idle_empty("after concurrent");

    // reset with data present
    do_write(8'h11); settle;
    if (empty!==0) $fatal(1,"FAIL: [REQ_WRITE] data not visible before reset");
    @(negedge wr_clk); wr_reset_n=0;
    @(negedge rd_clk); rd_reset_n=0;
    repeat(4) @(posedge wr_clk);
    repeat(4) @(posedge rd_clk);
    #1;
    if (full!==0) $fatal(1,"FAIL: [REQ_RESET] full during reset");
    if (empty!==1) $fatal(1,"FAIL: [REQ_RESET] empty during reset");
    @(negedge wr_clk); wr_reset_n=1;
    @(negedge rd_clk); rd_reset_n=1;
    q.delete();
    settle;
    chk_idle_empty("after both released");

    cnt = (cap>=3) ? 3 : cap;
    for (i=0;i<cnt;i=i+1) do_write(8'hC0+i);
    settle;
    for (i=0;i<cnt;i=i+1) do_read;
    settle;
    chk_idle_empty("post-reset operation");

    $display("ALL TESTS PASSED");
    $finish;
  end

  initial begin #50000000; $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] timeout"); end
endmodule
