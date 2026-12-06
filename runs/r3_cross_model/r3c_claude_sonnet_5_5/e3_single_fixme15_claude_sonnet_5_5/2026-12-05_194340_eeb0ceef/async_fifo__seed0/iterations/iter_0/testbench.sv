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
  integer i, n, cyc;

  task settle; begin repeat(8) @(posedge wr_clk); repeat(8) @(posedge rd_clk); #1; end endtask

  task do_write(input [7:0] d);
  begin
    @(negedge wr_clk); wr_data=d; wr_en=1;
    @(negedge wr_clk); wr_en=0;
    q.push_back(d);
  end endtask

  task do_read;
  begin
    @(negedge rd_clk); rd_en=1; #1;
    got=rd_data;
    exp=q.pop_front();
    if (got!==exp) $fatal(1,"FAIL: [REQ_READ] data mismatch got %h exp %h",got,exp);
    @(negedge rd_clk); rd_en=0;
  end endtask

  initial begin
    #40;
    // reset
    wr_reset_n=0; rd_reset_n=0;
    repeat(4) @(posedge wr_clk);
    repeat(4) @(posedge rd_clk);
    #1;
    if (empty!==1) $fatal(1,"FAIL: [REQ_RESET] empty not set in reset");
    if (full!==0) $fatal(1,"FAIL: [REQ_RESET] full set in reset");
    @(negedge wr_clk); wr_reset_n=1;
    @(negedge rd_clk); rd_reset_n=1;
    settle;
    if (empty!==1) $fatal(1,"FAIL: [REQ_EMPTY_FLAGS] empty not set after reset");
    if (full!==0) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full after reset");
    if (afull!==0) $fatal(1,"FAIL: [REQ_FULL_FLAGS] afull after reset");

    // disabled write keeps empty
    @(negedge wr_clk); wr_data=8'h55; wr_en=0;
    settle;
    if (empty!==1) $fatal(1,"FAIL: [REQ_WRITE] disabled write changed state");

    // read when empty must not corrupt
    @(negedge rd_clk); rd_en=1; repeat(3) @(negedge rd_clk); rd_en=0;
    settle;
    if (empty!==1) $fatal(1,"FAIL: [REQ_READ] read on empty changed state");

    // fill, wraparound cycles
    for (cyc=0; cyc<4; cyc=cyc+1) begin
      for (i=0;i<4;i=i+1) do_write((cyc==0 && i==0) ? 8'h00 : (cyc*16+i*3+1));
      settle;
      if (empty!==0) $fatal(1,"FAIL: [REQ_EMPTY_FLAGS] empty not deasserted");
      if (full!==1) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full not asserted");
      if (afull!==1) $fatal(1,"FAIL: [REQ_FULL_FLAGS] afull not asserted");
      if (aempty!==0) $fatal(1,"FAIL: [REQ_EMPTY_FLAGS] aempty set when full");
      // write while full ignored
      @(negedge wr_clk); wr_data=8'hEE; wr_en=1;
      @(negedge wr_clk); wr_en=0;
      settle;
      for (i=0;i<4;i=i+1) begin
        do_read;
        if (i==0) begin settle; if (full!==0) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full not deasserted"); end
      end
      settle;
      if (empty!==1) $fatal(1,"FAIL: [REQ_EMPTY_FLAGS] empty not asserted");
      if (aempty!==1) $fatal(1,"FAIL: [REQ_EMPTY_FLAGS] aempty not asserted");
      if (full!==0 || afull!==0) $fatal(1,"FAIL: [REQ_FULL_FLAGS] flags not cleared");
    end

    // partial fill: not full
    do_write(8'hA1); do_write(8'hB2);
    settle;
    if (full!==0) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full at half");
    if (empty!==0) $fatal(1,"FAIL: [REQ_EMPTY_FLAGS] empty with data");
    do_read; do_read; settle;
    if (empty!==1) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] empty after drain");

    // independent concurrent operation
    fork
      begin : wrp
        for (n=0;n<40;n=n+1) begin
          @(negedge wr_clk);
          while (full) @(negedge wr_clk);
          wr_data=n+8'h30; wr_en=1;
          q.push_back(n+8'h30);
          @(negedge wr_clk); wr_en=0;
          if (n%5==0) repeat(3) @(negedge wr_clk);
        end
      end
      begin : rdp
        integer k; k=0;
        while (k<40) begin
          @(negedge rd_clk);
          if (!empty) begin
            rd_en=1; #1; got=rd_data;
            if (q.size()==0) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] underflow model");
            exp=q.pop_front();
            if (got!==exp) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] data %h exp %h",got,exp);
            k=k+1;
            @(negedge rd_clk); rd_en=0;
          end
        end
      end
    join
    settle;
    if (empty!==1) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] not empty at end");

    // both disabled: stable
    settle;
    if (empty!==1 || full!==0) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] idle changed flags");

    // write-domain reset with data
    do_write(8'h11); settle;
    @(negedge wr_clk); wr_reset_n=0; repeat(3) @(negedge wr_clk);
    if (full!==0) $fatal(1,"FAIL: [REQ_RESET] full during wr reset");
    wr_reset_n=1;
    @(negedge rd_clk); rd_reset_n=0; repeat(3) @(negedge rd_clk);
    #1;
    if (empty!==1) $fatal(1,"FAIL: [REQ_RESET] empty during rd reset");
    rd_reset_n=1;
    q.delete();
    settle;
    if (empty!==1 || full!==0) $fatal(1,"FAIL: [REQ_RESET] flags after both released");

    $display("ALL TESTS PASSED");
    $finish;
  end

  initial begin #5000000; $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] timeout"); end
endmodule
