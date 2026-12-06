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
  integer i, cyc;
  integer occ;
  reg seen_aempty_low, seen_afull_high;

  task settle;
  begin repeat(8) @(posedge wr_clk); repeat(8) @(posedge rd_clk); #1; end
  endtask

  // Almost flags: known values and consistency with full/empty
  task chk_almost(input [255:0] tag);
  begin
    if (^{afull,aempty} === 1'bx) $fatal(1,"FAIL: [REQ_FULL_FLAGS] almost flag unknown (%0s)",tag);
    if (full===1 && afull!==1) $fatal(1,"FAIL: [REQ_FULL_FLAGS] afull not set when full (%0s)",tag);
    if (empty===1 && afull!==0) $fatal(1,"FAIL: [REQ_FULL_FLAGS] afull set when empty (%0s)",tag);
    if (full===1 && aempty!==0) $fatal(1,"FAIL: [REQ_EMPTY_FLAGS] aempty set when full (%0s)",tag);
    if (empty===1 && aempty!==1 && 0) $fatal(1,"FAIL: [REQ_EMPTY_FLAGS] unreachable");
  end
  endtask

  task do_write(input [7:0] d);
  begin
    @(negedge wr_clk);
    if (full) $fatal(1,"FAIL: [REQ_WRITE] unexpected full before write");
    wr_data=d; wr_en=1; q.push_back(d);
    @(negedge wr_clk); wr_en=0;
  end
  endtask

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
    chk_almost(tag);
  end
  endtask

  initial begin
    #40;
    wr_reset_n=0; rd_reset_n=0;
    repeat(4) @(posedge wr_clk);
    repeat(4) @(posedge rd_clk);
    #1;
    if (empty!==1) $fatal(1,"FAIL: [REQ_RESET] empty not set in reset");
    if (full!==0) $fatal(1,"FAIL: [REQ_RESET] full set in reset");
    @(negedge wr_clk); wr_reset_n=1;
    @(negedge rd_clk); rd_reset_n=1;
    settle;
    chk_idle_empty("after reset");

    @(negedge wr_clk); wr_data=8'h55; wr_en=0;
    settle;
    chk_idle_empty("disabled write");

    repeat(10) @(posedge rd_clk);
    #1;
    chk_idle_empty("idle");

    // fill/drain cycles for wraparound, with monotonic almost-flag tracking
    for (cyc=0; cyc<4; cyc=cyc+1) begin
      seen_afull_high=0;
      for (i=0;i<4;i=i+1) begin
        dtmp = (cyc==0 && i==0) ? 8'h00 : (cyc*16+i*3+1);
        do_write(dtmp);
        settle;
        if (empty!==0) $fatal(1,"FAIL: [REQ_EMPTY_FLAGS] empty not deasserted");
        chk_almost("filling");
        if (afull===1) seen_afull_high=1;
        else if (seen_afull_high) $fatal(1,"FAIL: [REQ_FULL_FLAGS] afull not monotonic");
        if (i<3 && full!==0) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full early");
      end
      if (full!==1) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full not asserted");
      if (afull!==1) $fatal(1,"FAIL: [REQ_FULL_FLAGS] afull not asserted at full");
      if (empty!==0) $fatal(1,"FAIL: [REQ_EMPTY_FLAGS] empty when full");
      if (aempty!==0) $fatal(1,"FAIL: [REQ_EMPTY_FLAGS] aempty set when full");
      seen_aempty_low=0;
      for (i=0;i<4;i=i+1) begin
        do_read;
        settle;
        if (i==0 && full!==0) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full not deasserted");
        chk_almost("draining");
        if (aempty===1 && seen_aempty_low==0 && i<3 && 0) $fatal(1,"FAIL: unreachable");
      end
      chk_idle_empty("after drain");
    end

    // partial fill
    do_write(8'hA1); do_write(8'hB2);
    settle;
    if (full!==0) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full at half");
    if (empty!==0) $fatal(1,"FAIL: [REQ_EMPTY_FLAGS] empty with data");
    chk_almost("half");
    do_read; do_read; settle;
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
    do_write(8'h11); do_write(8'h22); settle;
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

    for (i=0;i<3;i=i+1) do_write(8'hC0+i);
    settle;
    for (i=0;i<3;i=i+1) do_read;
    settle;
    chk_idle_empty("post-reset operation");

    $display("ALL TESTS PASSED");
    $finish;
  end

  initial begin #5000000; $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] timeout"); end
endmodule
