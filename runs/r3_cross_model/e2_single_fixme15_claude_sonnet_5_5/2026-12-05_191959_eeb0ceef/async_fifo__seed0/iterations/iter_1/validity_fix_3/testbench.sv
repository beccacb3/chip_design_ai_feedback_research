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

  always #5 wr_clk = ~wr_clk;
  always #7 rd_clk = ~rd_clk;

  reg [7:0] q [0:1023];
  integer qh=0, qt=0;
  integer i, n, pass;
  reg [7:0] d;
  reg af_rec [0:7];
  reg ae_rec [0:7];
  reg ae_idle, af_idle;

  task chk_known(input integer dummy);
    begin
      if (^{full,empty,afull,aempty} === 1'bx)
        $fatal(1,"FAIL: [REQ_RESET] flags unknown");
    end
  endtask

  task do_reset;
    begin
      wr_en=0; rd_en=0;
      wr_reset_n=0; rd_reset_n=0;
      repeat(4) @(negedge wr_clk);
      repeat(4) @(negedge rd_clk);
      wr_reset_n=1; rd_reset_n=1;
      repeat(6) @(negedge wr_clk);
      repeat(6) @(negedge rd_clk);
      qh=0; qt=0;
    end
  endtask

  task wr_one(input [7:0] v);
    begin
      @(negedge wr_clk);
      if (full) $fatal(1,"FAIL: [REQ_WRITE] TB attempted write while full");
      wr_data=v; wr_en=1;
      q[qt]=v; qt=qt+1;
      @(negedge wr_clk);
      wr_en=0;
    end
  endtask

  task rd_one;
    begin
      @(negedge rd_clk);
      if (empty) $fatal(1,"FAIL: [REQ_READ] unexpected empty");
      if (rd_data !== q[qh]) $fatal(1,"FAIL: [REQ_READ] data mismatch got %h exp %h",rd_data,q[qh]);
      qh=qh+1;
      rd_en=1;
      @(negedge rd_clk);
      rd_en=0;
    end
  endtask

  task wait_sync;
    begin
      repeat(8) @(negedge wr_clk);
      repeat(8) @(negedge rd_clk);
    end
  endtask

  initial begin
    do_reset;
    chk_known(0);
    if (empty!==1) $fatal(1,"FAIL: [REQ_RESET] empty not set after reset");
    if (full!==0) $fatal(1,"FAIL: [REQ_RESET] full set after reset");
    if (afull!==0) $fatal(1,"FAIL: [REQ_RESET] afull set after reset");
    ae_idle = aempty; af_idle = afull;

    repeat(4) @(negedge rd_clk);
    if (empty!==1) $fatal(1,"FAIL: [REQ_EMPTY_FLAGS] empty deasserted");

    wr_one(8'h00);
    wait_sync;
    if (empty!==0) $fatal(1,"FAIL: [REQ_EMPTY_FLAGS] empty not cleared");
    rd_one;
    wait_sync;
    if (empty!==1) $fatal(1,"FAIL: [REQ_EMPTY_FLAGS] empty not asserted");

    @(negedge wr_clk); wr_data=8'hAA; wr_en=0;
    wait_sync;
    if (empty!==1) $fatal(1,"FAIL: [REQ_WRITE] disabled write changed state");

    for (pass=0; pass<2; pass=pass+1) begin
      n=0;
      while (!full && n<8) begin
        wr_one(8'h10+n[7:0]); n=n+1;
        wait_sync;
        chk_known(0);
        if (n<4 && full!==0) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full early at %0d entries",n);
        if (empty!==0) $fatal(1,"FAIL: [REQ_EMPTY_FLAGS] empty while holding data");
        if (full===1 && afull!==1) $fatal(1,"FAIL: [REQ_FULL_FLAGS] afull not set when full");
        if (pass==0) begin af_rec[n]=afull; ae_rec[n]=aempty; end
        else begin
          if (af_rec[n]!==afull) $fatal(1,"FAIL: [REQ_FULL_FLAGS] afull inconsistent across passes at %0d",n);
          if (ae_rec[n]!==aempty) $fatal(1,"FAIL: [REQ_EMPTY_FLAGS] aempty inconsistent across passes at %0d",n);
        end
      end
      if (!full) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full never asserted");
      if (n!=4) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full after %0d writes",n);
      wait_sync;
      if (full!==1) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full not held");
      if (afull!==1) $fatal(1,"FAIL: [REQ_FULL_FLAGS] afull not held at full");
      for (i=0;i<4;i=i+1) rd_one;
      wait_sync;
      if (full!==0) $fatal(1,"FAIL: [REQ_FULL_FLAGS] full not cleared");
      if (afull!==af_idle) $fatal(1,"FAIL: [REQ_FULL_FLAGS] afull not cleared");
      if (empty!==1) $fatal(1,"FAIL: [REQ_EMPTY_FLAGS] not empty after drain");
      if (aempty!==ae_idle) $fatal(1,"FAIL: [REQ_EMPTY_FLAGS] aempty differs from idle value after drain");
    end

    // wraparound
    for (i=0;i<40;i=i+1) begin
      d=i*7+3; wr_one(d);
      wait_sync;
      rd_one;
      wait_sync;
    end
    if (empty!==1) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] not empty after wrap");

    wr_one(8'h55); wr_one(8'h66);
    wait_sync;
    do_reset;
    chk_known(0);
    if (empty!==1 || full!==0) $fatal(1,"FAIL: [REQ_RESET] flags after reset with data");
    if (afull!==0) $fatal(1,"FAIL: [REQ_RESET] afull after reset with data");

    qh=0; qt=0;
    fork
      begin : wproc
        integer k;
        k=0;
        while (k<300) begin
          @(negedge wr_clk);
          wr_en=0;
          if (!full && ($random & 1)) begin
            wr_data=k[7:0]^8'h5A; wr_en=1;
            q[qt%1024]=k[7:0]^8'h5A; qt=qt+1; k=k+1;
          end
        end
        @(negedge wr_clk); wr_en=0;
      end
      begin : rproc
        integer m;
        m=0;
        while (m<300) begin
          @(negedge rd_clk);
          rd_en=0;
          if (!empty && ($random & 1)) begin
            if (rd_data !== q[qh%1024])
              $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] mismatch idx %0d got %h exp %h",m,rd_data,q[qh%1024]);
            rd_en=1; qh=qh+1; m=m+1;
          end
        end
        @(negedge rd_clk); rd_en=0;
      end
    join
    wait_sync;
    if (empty!==1) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] not empty at end");

    $display("ALL TESTS PASSED");
    $finish;
  end

  initial begin
    #5000000;
    $fatal(1,"FAIL: [REQ_RESET] timeout");
  end
endmodule
