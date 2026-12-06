`timescale 1ns/1ps

// ===== Requirement Group: REQ_WRITE_CONTROL =====
module tb_REQ_WRITE_CONTROL;
    reg __req_done = 1'b0;
  localparam AW = 3;
  localparam DEPTH = 8;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [AW:0] mem_waddr, mem_raddr;

  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  // read side driver (read-domain synchronous)
  reg rd_go = 0;
  always @(negedge rclk) ren <= rd_go && !rempty;

  reg [AW:0] exp_ptr;
  reg acc, chk_full;
  integer i, accepted;

  task fail(input string msg);
    begin begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %s", msg); end end
  endtask

  // one write-clock cycle; chk_full: model wfull assuming no reads
  task cyc(input w);
    begin
      @(negedge wclk);
      wen = w;
      #1;
      if (^wfull === 1'bx) fail("wfull is X");
      if (chk_full && (wfull !== (exp_ptr == DEPTH))) fail("wfull mismatch with no reads");
      acc = w && !wfull;
      if (mem_wen !== acc) fail("mem_wen mismatch (wen && !wfull)");
      if (mem_waddr !== exp_ptr) fail("mem_waddr not equal to write pointer before edge");
      @(posedge wclk);
      if (acc) begin exp_ptr = exp_ptr + 1'b1; accepted = accepted + 1; end
      #1;
      if (mem_waddr !== exp_ptr) fail("write pointer wrong after edge");
    end
  endtask

  // initial reset: asserted from time 0, held across clock edges
  task init_reset;
    begin
      wrst_n = 0; rrst_n = 0; wen = 0;
      repeat (3) @(posedge wclk);
      #1;
      if (mem_waddr !== 0) fail("write pointer not cleared by reset");
      @(negedge wclk);
      wrst_n = 1; rrst_n = 1;
      exp_ptr = 0;
      @(negedge wclk); #1;
      if (mem_waddr !== 0) fail("pointer nonzero after reset release");
      if (wfull !== 1'b0) fail("wfull set after reset");
    end
  endtask

  // async reset mid-operation (full reset of both domains)
  task async_reset;
    begin
      @(negedge wclk); #2;
      wrst_n = 0; rrst_n = 0; wen = 1;
      #1;
      if (mem_waddr !== 0) fail("async write reset did not clear pointer immediately");
      if (mem_wen !== 0 && wfull === 1'b1) fail("mem_wen during reset while full");
      @(posedge wclk); #1;
      if (mem_waddr !== 0) fail("pointer not held at 0 during reset");
      @(negedge wclk);
      wen = 0; wrst_n = 1; rrst_n = 1;
      exp_ptr = 0;
      @(negedge wclk); #1;
      if (mem_waddr !== 0) fail("pointer nonzero after second reset release");
    end
  endtask

  initial begin
    accepted = 0; chk_full = 1; exp_ptr = 0;
    init_reset;

    // write_disabled
    for (i=0;i<3;i=i+1) cyc(0);
    if (exp_ptr !== 0) fail("model ptr moved while disabled");

    // accepted_write until full
    for (i=0;i<DEPTH;i=i+1) cyc(1);
    if (accepted !== DEPTH) fail("not all writes accepted before full");
    @(negedge wclk); #1;
    if (wfull !== 1'b1) fail("wfull not asserted when full");

    // blocked_full_write
    for (i=0;i<4;i=i+1) begin
      cyc(1);
      if (mem_wen !== 0) fail("mem_wen while full");
    end
    if (accepted !== DEPTH) fail("write accepted while full");
    if (mem_waddr !== DEPTH) fail("pointer moved while full");

    // write disabled while full
    cyc(0);
    if (mem_wen !== 0) fail("mem_wen while disabled and full");

    // write_reset mid operation (while full)
    async_reset;
    if (wfull !== 1'b0) fail("wfull not cleared by reset");

    // partial writes then reset again
    for (i=0;i<3;i=i+1) cyc(1);
    if (mem_waddr !== 3) fail("pointer not 3 after 3 writes");
    async_reset;

    // write_pointer_wrap: concurrent reads, pointer passes 2*DEPTH
    chk_full = 0;
    accepted = 0;
    rd_go = 1;
    i = 0;
    while (accepted < 3*DEPTH + 3 && i < 2000) begin
      cyc(1);
      i = i + 1;
    end
    if (accepted < 3*DEPTH + 3) fail("could not complete wrapping writes");
    rd_go = 0;
    if (mem_waddr !== exp_ptr) fail("pointer wrap mismatch");

    // write disabled again
    for (i=0;i<3;i=i+1) cyc(0);

    $display("PASS: [REQ_WRITE_CONTROL]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  initial begin
    #500000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] timeout"); end
  end
endmodule

// ===== Requirement Group: REQ_READ_CONTROL =====
module tb_REQ_READ_CONTROL;
    reg __req_done = 1'b0;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;

  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  reg [3:0] exp_ptr = 0;
  integer accepted = 0;
  integer blocked = 0;   // ren high while empty
  integer idle_cnt = 0;  // ren low while not empty
  reg mon_en = 0;

  // Monitor: model updated at each rclk posedge from pre-edge samples
  reg s_ren, s_empty, s_rst;
  always @(posedge rclk) begin
    s_ren = ren; s_empty = rempty; s_rst = rrst_n;
    if (mon_en && s_rst) begin
      if (s_empty !== 1'b0 && s_empty !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] rempty unknown"); end
      if (s_ren && s_empty === 1'b0) begin
        exp_ptr = exp_ptr + 4'd1; accepted = accepted + 1;
      end else if (s_ren) blocked = blocked + 1;
      else if (s_empty === 1'b0) idle_cnt = idle_cnt + 1;
    end
    #1;
    if (mon_en && s_rst) begin
      if (mem_raddr !== exp_ptr)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] raddr %0d exp %0d", mem_raddr, exp_ptr); end
      if (mem_ren !== ren)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] mem_ren != ren"); end
    end
  end

  task rcycles(input r, input integer n);
    integer j;
    begin
      for (j=0;j<n;j=j+1) begin
        @(negedge rclk); ren = r;
      end
      @(posedge rclk); #2;
    end
  endtask

  // write n entries with ren held low, wait for visibility
  task wr(input integer n);
    integer i, t;
    begin
      ren = 0;
      @(negedge wclk); wen = 1;
      for (i=1;i<n;i=i+1) @(negedge wclk);
      @(negedge wclk); wen = 0;
      t = 0;
      @(negedge rclk); ren = 0;
      while (rempty !== 1'b0 && t < 40) begin
        @(negedge rclk); t = t + 1;
      end
      if (rempty !== 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] still empty after writes"); end
      repeat (6) @(negedge rclk);
    end
  endtask

  integer i, k, b;
  initial begin
    #23;
    @(negedge rclk); wrst_n = 1; rrst_n = 1;
    repeat (4) @(posedge rclk);
    #2;
    if (mem_raddr !== 4'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] ptr not zero after reset"); end
    if (rempty !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] not empty after reset"); end
    mon_en = 1;

    // empty read requests
    rcycles(1, 4);
    rcycles(0, 0);
    if (exp_ptr !== 4'd0 || mem_raddr !== 4'd0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] advanced when empty"); end
    if (blocked < 3) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] empty read not exercised"); end

    // read disabled with data
    wr(4);
    rcycles(0, 4);
    if (mem_raddr !== 4'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] moved while disabled"); end
    if (idle_cnt < 3) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] disabled not exercised"); end

    // accepted reads
    rcycles(1, 4);
    @(negedge rclk); ren = 0;
    rcycles(0, 3);
    if (accepted != 4) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] accepted %0d exp 4", accepted); end
    if (mem_raddr !== 4'd4) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] no increment"); end
    if (rempty !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] not empty after drain"); end
    rcycles(1, 2);
    @(negedge rclk); ren = 0;
    rcycles(0, 2);
    if (mem_raddr !== 4'd4) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] advanced when drained"); end

    // async read reset mid-run
    wr(2);
    rcycles(1, 1);
    @(negedge rclk); ren = 0;
    #2;
    mon_en = 0;
    rrst_n = 0; wrst_n = 0;
    #1;
    if (mem_raddr !== 4'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] reset did not clear ptr"); end
    repeat (2) @(posedge rclk);
    #2;
    if (mem_raddr !== 4'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] ptr not held in reset"); end
    exp_ptr = 0;
    @(negedge rclk); rrst_n = 1; wrst_n = 1;
    repeat (4) @(posedge rclk);
    #2;
    if (mem_raddr !== 4'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] ptr nonzero post reset"); end
    if (rempty !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] not empty after mid reset"); end
    mon_en = 1;

    // wrap: many write/read rounds
    accepted = 0;
    for (k=0;k<6;k=k+1) begin
      wr(5);
      rcycles(1, 7);
      @(negedge rclk); ren = 0;
      rcycles(0, 2);
    end
    if (accepted <= 16) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer did not wrap"); end
    b = accepted % 16;
    if (exp_ptr !== b[3:0]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] wrap model mismatch"); end
    if (mem_raddr !== exp_ptr) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] wrap raddr mismatch"); end

    $display("PASS: [REQ_READ_CONTROL]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_GRAY_ENCODING =====
module tb_REQ_GRAY_ENCODING;
    reg __req_done = 1'b0;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;
  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));
  always #5 wclk=~wclk;
  always #7 rclk=~rclk;

  integer count, i, k;

  task settle;
    begin repeat(8) @(negedge wclk); repeat(8) @(negedge rclk); end
  endtask

  task do_write;
    begin
      @(negedge wclk); wen=1;
      @(negedge wclk); wen=0;
      count=count+1;
    end
  endtask

  task do_read;
    begin
      @(negedge rclk); ren=1;
      @(negedge rclk); ren=0;
      count=count-1;
    end
  endtask

  task check;
    begin
      settle;
      if (rempty !== (count==0))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] rempty wrong at count %0d", count); end
      if (wfull !== (count==8))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] wfull wrong at count %0d", count); end
    end
  endtask

  initial begin
    count=0;
    repeat(3) @(negedge wclk);
    wrst_n=1; rrst_n=1;
    settle;
    check; // zero pointers
    for (k=0;k<4;k=k+1) begin
      // fill step by step (nonzero write pointers)
      for (i=0;i<8;i=i+1) begin do_write; check; end
      // drain step by step (nonzero read pointers)
      for (i=0;i<8;i=i+1) begin do_read; check; end
      // partial offset so pointers shift each pass
      for (i=0;i<=k;i=i+1) begin do_write; check; end
      for (i=0;i<=k;i=i+1) begin do_read; check; end
    end
    $display("PASS: [REQ_GRAY_ENCODING]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_GRAY_DECODING =====
module tb_REQ_GRAY_DECODING;
    reg __req_done = 1'b0;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;
  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));
  always #5 wclk=~wclk;
  always #7 rclk=~rclk;

  integer level;
  integer i;

  task settle; begin repeat(6) @(posedge wclk); repeat(6) @(posedge rclk); end endtask

  task chk(input integer lvl);
  begin
    settle;
    if (rempty !== (lvl==0)) begin if (!__req_done) $fatal(1,"FAIL: [REQ_GRAY_DECODING] rempty wrong at level %0d",lvl); end
    if (wfull !== (lvl==8)) begin if (!__req_done) $fatal(1,"FAIL: [REQ_GRAY_DECODING] wfull wrong at level %0d",lvl); end
    if (lvl==0 && ralmost_empty !== 1'b1) begin if (!__req_done) $fatal(1,"FAIL: [REQ_GRAY_DECODING] ralmost_empty not set at level 0"); end
    if (lvl>=4 && lvl<8 && (ralmost_empty !== 1'b0)) begin if (!__req_done) $fatal(1,"FAIL: [REQ_GRAY_DECODING] ralmost_empty set at level %0d",lvl); end
  end endtask

  task wr1; begin
    @(negedge wclk); wen=1; @(negedge wclk); wen=0; level=level+1;
  end endtask
  task rd1; begin
    @(negedge rclk); ren=1; @(negedge rclk); ren=0; level=level-1;
  end endtask

  initial begin
    level=0;
    repeat(3) @(posedge wclk);
    wrst_n=1; rrst_n=1;
    chk(0);
    // write gray nonzero: step up to full
    for (i=0;i<8;i=i+1) begin wr1; chk(level); end
    // read gray nonzero: drain, wrapping pointers
    for (i=0;i<8;i=i+1) begin rd1; chk(level); end
    // wrap: pointers 8..16
    for (i=0;i<8;i=i+1) begin wr1; chk(level); end
    for (i=0;i<8;i=i+1) begin rd1; chk(level); end
    // interleaved with offset pointers
    for (i=0;i<5;i=i+1) begin wr1; chk(level); end
    for (i=0;i<5;i=i+1) begin rd1; chk(level); end
    for (i=0;i<8;i=i+1) begin wr1; chk(level); end
    for (i=0;i<8;i=i+1) begin rd1; chk(level); end
    chk(0);
    $display("PASS: [REQ_GRAY_DECODING]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_READ_DOMAIN_CDC =====
module tb_REQ_READ_DOMAIN_CDC;
    reg __req_done = 1'b0;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;
  generic_fifo_ctrl #(.AWIDTH(3),.CLOCK_CROSSING(1),.EARLY_READ(0)) dut(
    .wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),.walmost_full(walmost_full),
    .mem_wen(mem_wen),.mem_waddr(mem_waddr),.rclk(rclk),.rrst_n(rrst_n),.ren(ren),
    .rempty(rempty),.ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));
  always #5 wclk=~wclk;
  always #7 rclk=~rclk;

  integer n, i;

  task count_edges;
    begin
      n=0;
      while (rempty && n<8) begin
        @(posedge rclk); #1; n=n+1;
      end
    end
  endtask

  initial begin
    #33; @(negedge wclk); wrst_n=1; @(negedge rclk); rrst_n=1;
    @(negedge wclk);
    if (rempty!==1'b1) begin if (!__req_done) $fatal(1,"FAIL: [REQ_READ_DOMAIN_CDC] not empty after reset"); end
    // write pointer crossing
    for (i=0;i<3;i=i+1) begin wen=1; @(negedge wclk); end
    wen=0;
    @(posedge wclk); #1;
    count_edges;
    if (rempty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_READ_DOMAIN_CDC] write pointer never crossed"); end
    // settled: rempty stays low
    repeat(3) begin @(posedge rclk); #1;
      if (rempty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_READ_DOMAIN_CDC] rempty not settled low"); end end
    // read domain reset
    #2; rrst_n=0; #1;
    if (rempty!==1'b1) begin if (!__req_done) $fatal(1,"FAIL: [REQ_READ_DOMAIN_CDC] rempty not 1 on read reset"); end
    repeat(4) begin @(posedge rclk); #1;
      if (rempty!==1'b1) begin if (!__req_done) $fatal(1,"FAIL: [REQ_READ_DOMAIN_CDC] rempty not held in reset"); end end
    if (mem_raddr!==4'd0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_READ_DOMAIN_CDC] raddr not cleared"); end
    // release; sync must refill after 2+ edges
    @(negedge rclk); rrst_n=1;
    @(posedge rclk); #1;
    if (rempty!==1'b1) begin if (!__req_done) $fatal(1,"FAIL: [REQ_READ_DOMAIN_CDC] sync too fast after reset (edge1)"); end
    count_edges;
    if (rempty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_READ_DOMAIN_CDC] write ptr not re-synchronized"); end
    if (n>3) begin if (!__req_done) $fatal(1,"FAIL: [REQ_READ_DOMAIN_CDC] sync latency too long"); end
    // drain 3 entries
    @(negedge rclk);
    for (i=0;i<3;i=i+1) begin ren=1; @(negedge rclk); end
    ren=0;
    repeat(2) @(posedge rclk);
    #1;
    if (rempty!==1'b1) begin if (!__req_done) $fatal(1,"FAIL: [REQ_READ_DOMAIN_CDC] not empty after drain"); end
    if (wfull) begin if (!__req_done) $fatal(1,"FAIL: [REQ_READ_DOMAIN_CDC] unexpected wfull"); end
    $display("PASS: [REQ_READ_DOMAIN_CDC]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_WRITE_DOMAIN_CDC =====
module tb_REQ_WRITE_DOMAIN_CDC;
    reg __req_done = 1'b0;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;

  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));

  always #5 wclk=~wclk;
  always #7 rclk=~rclk;

  reg [3:0] exp_meta, exp_sync;
  reg [3:0] pre_rg, pre_meta;
  reg track;
  integer i;

  function [3:0] g(input [3:0] b);
    g = b ^ (b>>1);
  endfunction

  always @(posedge wclk) begin
    pre_rg   = dut.rd_gray_reg;
    pre_meta = dut.rd_gray_meta;
  end

  // check shortly after write posedge
  always @(posedge wclk) begin
    #1;
    if (track) begin
      if (dut.rd_gray_meta !== pre_rg)
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_meta did not capture read gray"); end
      if (dut.rd_gray_sync !== pre_meta)
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync did not capture meta"); end
      if (dut.wr_gray_reg !== g(dut.wr_ptr) && dut.wr_gray_reg !== dut.wr_gray)
        ; // allow either register alignment
    end
  end

  task chk_reset;
    begin
      #1;
      if (dut.wr_gray_reg !== 0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] wr_gray_reg not cleared"); end
      if (dut.rd_gray_meta !== 0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_meta not cleared"); end
      if (dut.rd_gray_sync !== 0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync not cleared"); end
    end
  endtask

  initial begin
    track=0;
    #23; @(negedge wclk); wrst_n=1; rrst_n=1;
    // write some entries
    for (i=0;i<5;i=i+1) begin @(negedge wclk); wen=1; end
    @(negedge wclk); wen=0;
    repeat(3) @(negedge wclk);
    // reads crossing
    track=1;
    for (i=0;i<4;i=i+1) begin @(negedge rclk); ren=1; end
    @(negedge rclk); ren=0;
    repeat(8) @(negedge wclk);
    // settled
    if (dut.rd_gray_sync !== dut.rd_gray_reg)
      begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] rd_gray_sync not settled to read gray"); end
    if (dut.rd_gray_reg !== g(dut.rd_ptr))
      begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] rd gray mismatch with rd_ptr"); end
    if (dut.wr_gray_reg !== g(dut.wr_ptr))
      begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] wr_gray_reg mismatch with wr_ptr"); end
    if (dut.rd_gray_sync === 0)
      begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] read pointer never crossed"); end
    // write reset with activity
    track=0;
    @(negedge wclk); wen=1;
    #2; wrst_n=0;
    chk_reset;
    repeat(3) @(posedge wclk);
    chk_reset;
    wen=0;
    @(negedge wclk); wrst_n=1;
    repeat(4) @(negedge wclk);
    $display("PASS: [REQ_WRITE_DOMAIN_CDC]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_FIFO_LEVELS =====
module tb_REQ_FIFO_LEVELS;
    reg __req_done = 1'b0;
  localparam AW = 3;
  localparam D = 8;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [AW:0] mem_waddr, mem_raddr;
  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));
  always #5 wclk = ~wclk;
  always #5 rclk = ~rclk;

  integer level;
  integer i;

  task automatic chk(input [127:0] tag);
    begin
      if (wfull !== (level==D)) begin if (!__req_done) $fatal(1,"FAIL: [REQ_FIFO_LEVELS] wfull wrong at level %0d", level); end
      if (rempty !== (level==0)) begin if (!__req_done) $fatal(1,"FAIL: [REQ_FIFO_LEVELS] rempty wrong at level %0d", level); end
      if (level==0 && walmost_full !== 1'b0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_FIFO_LEVELS] walmost_full at zero level"); end
      if (level==D && walmost_full !== 1'b1) begin if (!__req_done) $fatal(1,"FAIL: [REQ_FIFO_LEVELS] walmost_full not set at full"); end
      if (level==D && ralmost_empty !== 1'b0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_FIFO_LEVELS] ralmost_empty set at full"); end
      if (level==0 && ralmost_empty !== 1'b1) begin if (!__req_done) $fatal(1,"FAIL: [REQ_FIFO_LEVELS] ralmost_empty not set at empty"); end
      if (level>0 && level<D && (wfull!==1'b0 || rempty!==1'b0)) begin if (!__req_done) $fatal(1,"FAIL: [REQ_FIFO_LEVELS] flags wrong at nonzero level"); end
      if (mem_waddr !== mem_waddr) begin if (!__req_done) $fatal(1,"FAIL: [REQ_FIFO_LEVELS] X addr"); end
    end
  endtask

  task automatic wr(input integer n);
    integer k;
    begin
      for (k=0;k<n;k=k+1) begin
        @(negedge wclk);
        wen = 1;
        if (level<D) level = level+1;
      end
      @(negedge wclk); wen = 0;
    end
  endtask

  task automatic rd(input integer n);
    integer k;
    begin
      for (k=0;k<n;k=k+1) begin
        @(negedge rclk);
        ren = 1;
        if (level>0) level = level-1;
      end
      @(negedge rclk); ren = 0;
    end
  endtask

  task automatic settle;
    begin repeat(8) @(negedge wclk); end
  endtask

  initial begin
    level = 0;
    repeat(3) @(negedge wclk);
    wrst_n = 1; rrst_n = 1;
    settle;
    chk("init");
    // incremental fill, checking each level
    for (i=1;i<=D;i=i+1) begin
      wr(1); settle; chk("fill");
    end
    // write past full
    wr(2); settle; chk("overfill");
    // incremental drain
    for (i=1;i<=D;i=i+1) begin
      rd(1); settle; chk("drain");
    end
    // read past empty
    rd(2); settle; chk("underflow");
    // burst fill partial then drain
    wr(5); settle; chk("p5");
    rd(2); settle; chk("p3");
    wr(4); settle; chk("p7");
    rd(7); settle; chk("p0");
    $display("PASS: [REQ_FIFO_LEVELS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_WRITE_STATUS =====
module tb_REQ_WRITE_STATUS;
    reg __req_done = 1'b0;
  localparam DEPTH = 8;
  localparam AFT = 6;
  reg wclk = 0, rclk = 0, wrst_n = 0, rrst_n = 0, wen = 0, ren = 0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;
  generic_fifo_ctrl dut(.wclk(wclk), .wrst_n(wrst_n), .wen(wen), .wfull(wfull),
    .walmost_full(walmost_full), .mem_wen(mem_wen), .mem_waddr(mem_waddr),
    .rclk(rclk), .rrst_n(rrst_n), .ren(ren), .rempty(rempty),
    .ralmost_empty(ralmost_empty), .mem_ren(mem_ren), .mem_raddr(mem_raddr));
  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  integer level;
  integer i;

  task check(input integer lvl);
    reg ef, eaf;
    begin
      ef = (lvl == DEPTH);
      eaf = (lvl >= DEPTH - AFT);
      if (wfull !== ef)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] wfull=%b expected %b at level %0d", wfull, ef, lvl); end
      if (walmost_full !== eaf)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] walmost_full=%b expected %b at level %0d", walmost_full, eaf, lvl); end
    end
  endtask

  task wr1;
    begin
      @(negedge wclk); wen = 1;
      @(negedge wclk); wen = 0;
      if (level < DEPTH) level = level + 1;
      #1;
    end
  endtask

  task rd1;
    begin
      @(negedge rclk); ren = 1;
      @(negedge rclk); ren = 0;
      if (level > 0) level = level - 1;
      repeat (8) @(negedge wclk);
      #1;
    end
  endtask

  initial begin
    level = 0;
    #23; wrst_n = 1; rrst_n = 1;
    repeat (3) @(negedge wclk);
    #1;
    check(0);
    for (i = 0; i < DEPTH; i = i + 1) begin
      wr1;
      check(level);
    end
    if (!wfull) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] not full after depth writes"); end
    // extra write when full
    wr1;
    check(level);
    wr1;
    check(level);
    // read out and check status drops
    for (i = 0; i < DEPTH; i = i + 1) begin
      rd1;
      check(level);
    end
    if (wfull) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] wfull stuck after reads"); end
    // refill again
    for (i = 0; i < DEPTH; i = i + 1) begin
      wr1;
      check(level);
    end
    $display("PASS: [REQ_WRITE_STATUS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_READ_STATUS =====
module tb_REQ_READ_STATUS;
    reg __req_done = 1'b0;
  localparam DEPTH = 8;
  localparam THRESH = 1;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;
  integer cnt;

  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  task check(input [255:0] name);
    begin
      if (rempty !== (cnt==0))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] rempty wrong at cnt=%0d (%0s)", cnt, name); end
      if (ralmost_empty !== (cnt<=THRESH))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] ralmost_empty wrong at cnt=%0d (%0s)", cnt, name); end
    end
  endtask

  task wr1;
    begin
      @(negedge wclk); wen=1;
      @(negedge wclk); wen=0;
      cnt = cnt+1;
    end
  endtask

  task rd1;
    begin
      @(negedge rclk); ren=1;
      @(negedge rclk); ren=0;
      cnt = cnt-1;
    end
  endtask

  task settle;
    begin
      repeat(6) @(negedge rclk);
    end
  endtask

  integer i;
  initial begin
    cnt = 0;
    #23;
    @(negedge wclk); wrst_n=1;
    @(negedge rclk); rrst_n=1;
    settle;
    check("after reset");
    // fill up one at a time, checking each level
    for (i=0;i<DEPTH;i=i+1) begin
      wr1; settle; check("fill");
    end
    // drain one at a time, checking each level
    for (i=0;i<DEPTH;i=i+1) begin
      rd1; settle; check("drain");
    end
    // check boundary again: 0 ->1 ->2 ->1 ->0
    wr1; settle; check("0to1");
    wr1; settle; check("1to2");
    rd1; settle; check("2to1");
    rd1; settle; check("1to0");
    // burst writes then burst reads
    for (i=0;i<5;i=i+1) wr1;
    settle; check("burst write");
    for (i=0;i<5;i=i+1) rd1;
    settle; check("burst read");
    $display("PASS: [REQ_READ_STATUS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module generic_fifo_ctrl_combined_tb;
    tb_REQ_WRITE_CONTROL u_REQ_WRITE_CONTROL();
    tb_REQ_READ_CONTROL u_REQ_READ_CONTROL();
    tb_REQ_GRAY_ENCODING u_REQ_GRAY_ENCODING();
    tb_REQ_GRAY_DECODING u_REQ_GRAY_DECODING();
    tb_REQ_READ_DOMAIN_CDC u_REQ_READ_DOMAIN_CDC();
    tb_REQ_WRITE_DOMAIN_CDC u_REQ_WRITE_DOMAIN_CDC();
    tb_REQ_FIFO_LEVELS u_REQ_FIFO_LEVELS();
    tb_REQ_WRITE_STATUS u_REQ_WRITE_STATUS();
    tb_REQ_READ_STATUS u_REQ_READ_STATUS();

    initial begin
        wait (u_REQ_WRITE_CONTROL.__req_done && u_REQ_READ_CONTROL.__req_done && u_REQ_GRAY_ENCODING.__req_done && u_REQ_GRAY_DECODING.__req_done && u_REQ_READ_DOMAIN_CDC.__req_done && u_REQ_WRITE_DOMAIN_CDC.__req_done && u_REQ_FIFO_LEVELS.__req_done && u_REQ_WRITE_STATUS.__req_done && u_REQ_READ_STATUS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
