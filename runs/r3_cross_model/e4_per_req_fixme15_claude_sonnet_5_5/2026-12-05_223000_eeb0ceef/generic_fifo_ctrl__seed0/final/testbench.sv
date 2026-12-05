`timescale 1ns/1ps

// ===== Requirement Group: REQ_WRITE_CONTROL =====
module tb_REQ_WRITE_CONTROL;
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

  reg [3:0] exp_ptr;
  integer i;

  task fail(input [255:0] m);
    begin begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %0s", m); end end
  endtask

  // one write-clock cycle: drive at negedge, check before posedge, update model
  task cyc(input w);
    reg full_s;
    begin
      @(negedge wclk);
      wen = w;
      #3;
      full_s = wfull;
      if (mem_waddr !== exp_ptr) fail("mem_waddr != expected pointer");
      if (mem_wen !== (w && !full_s)) fail("mem_wen mismatch");
      @(posedge wclk);
      #1;
      if (w && !full_s) exp_ptr = exp_ptr + 1;
      if (mem_waddr !== exp_ptr) fail("pointer update mismatch");
    end
  endtask

  initial begin
    // write_reset
    #12;
    if (mem_waddr !== 4'd0) fail("pointer not zero in reset");
    if (mem_wen !== 1'b0) fail("mem_wen in reset");
    wrst_n = 1; rrst_n = 1; exp_ptr = 0;
    // write_disabled
    for (i=0;i<4;i=i+1) cyc(0);
    // accepted_write
    for (i=0;i<3;i=i+1) begin cyc(1); if (wfull) fail("unexpected full"); end
    // mid-run reset
    @(negedge wclk); wen=0; #1; wrst_n=0; #1;
    if (mem_waddr !== 4'd0) fail("async reset did not clear pointer");
    @(negedge wclk); wrst_n=1; exp_ptr=0;
    cyc(0);
    // fill to full
    for (i=0;i<8;i=i+1) cyc(1);
    if (exp_ptr !== 4'd8) fail("model fill count");
    repeat(2) @(posedge wclk);
    #1;
    if (wfull !== 1'b1) fail("wfull not asserted after 8 writes");
    // blocked_full_write
    for (i=0;i<4;i=i+1) begin
      cyc(1);
      if (exp_ptr !== 4'd8) fail("pointer moved while full");
    end
    // write_disabled while full
    cyc(0);
    // write_pointer_wrap: free space via reads, keep writing
    ren = 1;
    for (i=0;i<60;i=i+1) cyc(1);
    ren = 0;
    for (i=0;i<20;i=i+1) cyc(i%2);
    // ensure wrap occurred: model pointer is 4 bits, so wraps naturally
    $display("PASS: [REQ_WRITE_CONTROL]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_READ_CONTROL =====
module tb_REQ_READ_CONTROL;
    reg __req_done = 1'b0;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;
  reg [3:0] exp_ptr;
  reg saw15, wrapped, chk_en;
  integer i, k;
  reg [3:0] snap;

  generic_fifo_ctrl #(.AWIDTH(3), .EARLY_READ(0), .CLOCK_CROSSING(1)) dut(
    .wclk(wclk), .wrst_n(wrst_n), .wen(wen), .wfull(wfull),
    .walmost_full(walmost_full), .mem_wen(mem_wen), .mem_waddr(mem_waddr),
    .rclk(rclk), .rrst_n(rrst_n), .ren(ren), .rempty(rempty),
    .ralmost_empty(ralmost_empty), .mem_ren(mem_ren), .mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  // Reference model: uses rempty as seen just before the edge (NBA update)
  always @(posedge rclk or negedge rrst_n) begin
    if (!rrst_n) exp_ptr <= 4'd0;
    else if (ren && !rempty) begin
      exp_ptr <= exp_ptr + 4'd1;
      if (exp_ptr == 4'd15) wrapped <= 1;
    end
  end

  // Checker after each rclk posedge settles
  always @(posedge rclk) begin
    #1;
    if (chk_en) begin
      if (mem_raddr !== exp_ptr)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] mem_raddr %0d != exp %0d", mem_raddr, exp_ptr); end
      if (mem_ren !== ren)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] mem_ren != ren"); end
    end
  end

  task rcycles(input r, input integer n);
    integer j;
    begin
      for (j=0;j<n;j=j+1) begin
        @(negedge rclk);
        ren = r;
      end
    end
  endtask

  task wr(input integer n);
    integer j;
    begin
      for (j=0;j<n;j=j+1) begin
        @(negedge wclk); wen = 1;
      end
      @(negedge wclk); wen = 0;
    end
  endtask

  initial begin
    wrapped = 0; chk_en = 0; exp_ptr = 0;
    #23;
    // reset state check
    if (mem_raddr !== 4'd0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer not zero during reset"); end
    @(negedge wclk); wrst_n = 1;
    @(negedge rclk); rrst_n = 1;
    @(negedge rclk); #2;
    chk_en = 1;
    if (mem_raddr !== 4'd0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer not zero after reset"); end
    if (rempty !== 1'b1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] rempty not set after reset"); end

    // empty read requests: pointer must hold
    rcycles(1, 5);
    @(negedge rclk);
    if (mem_raddr !== 4'd0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer moved while empty"); end
    ren = 0;

    // fill 8 entries, wait for sync
    wr(8);
    rcycles(0, 8);
    if (rempty !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] rempty still set after writes"); end

    // read disabled with data present
    rcycles(0, 4);
    if (mem_raddr !== 4'd0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer moved with ren low"); end

    // accepted reads: 5 reads
    rcycles(1, 5);
    @(negedge rclk); ren = 0;
    #1;
    if (mem_raddr !== 4'd5)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer not 5 after 5 reads, got %0d", mem_raddr); end
    rcycles(0, 2);
    if (mem_raddr !== 4'd5)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer changed with ren low after reads"); end

    // async reset mid-operation
    @(negedge rclk); ren = 0;
    #2 rrst_n = 0;
    #1;
    if (mem_raddr !== 4'd0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] reset did not clear pointer"); end
    @(negedge rclk); #1;
    if (mem_raddr !== 4'd0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer not held at zero in reset"); end
    @(negedge rclk); rrst_n = 1;
    rcycles(0, 3);

    // wrap: repeated fill and drain
    for (k=0;k<4;k=k+1) begin
      wr(8);
      rcycles(0, 8);
      rcycles(1, 20);
      rcycles(0, 1);
      #1;
      rcycles(0, 6);
      if (rempty !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] rempty not set after drain, iter %0d", k); end
      snap = mem_raddr;
      rcycles(1, 4);   // empty read requests
      @(negedge rclk); ren = 0; #1;
      if (mem_raddr !== snap)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer moved on empty read, iter %0d", k); end
    end
    if (!wrapped)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] read pointer wrap not exercised"); end

    rcycles(0, 2);
    $display("PASS: [REQ_READ_CONTROL]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_GRAY_ENCODING =====
module tb_REQ_GRAY_ENCODING;
    reg __req_done = 1'b0;
  localparam AW = 3;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [AW:0] mem_waddr, mem_raddr;

  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  reg [AW:0] wp, rp;
  reg [AW:0] pwg, prg;
  reg [AW:0] g;

  function [AW:0] gray(input [AW:0] b);
    gray = b ^ (b >> 1);
  endfunction

  function integer pop(input [AW:0] x);
    integer i;
    begin pop = 0; for (i=0;i<=AW;i=i+1) pop = pop + x[i]; end
  endfunction

  task chk_w;
    begin
      if (mem_waddr !== wp) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] mem_waddr %0d != model %0d", mem_waddr, wp); end
      g = gray(mem_waddr);
      if (g !== gray(wp)) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] write gray mismatch"); end
      if (pop(g ^ pwg) != 1 && wp != 0 && g !== pwg)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] write gray multi-bit change"); end
      pwg = g;
    end
  endtask

  task chk_r;
    begin
      if (mem_raddr !== rp) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] mem_raddr %0d != model %0d", mem_raddr, rp); end
      g = gray(mem_raddr);
      if (g !== gray(rp)) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] read gray mismatch"); end
      if (pop(g ^ prg) != 1 && g !== prg)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] read gray multi-bit change"); end
      prg = g;
    end
  endtask

  task wr1;
    begin
      @(negedge wclk);
      if (wfull) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] unexpected full"); end
      wen = 1;
      @(negedge wclk);
      wen = 0;
      wp = wp + 1;
      chk_w;
    end
  endtask

  task rd1;
    begin
      @(negedge rclk);
      if (rempty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] unexpected empty"); end
      ren = 1;
      @(negedge rclk);
      ren = 0;
      rp = rp + 1;
      chk_r;
    end
  endtask

  integer i, k;
  initial begin
    wp = 0; rp = 0; pwg = 0; prg = 0;
    repeat (3) @(negedge wclk);
    wrst_n = 1; rrst_n = 1;
    repeat (3) @(negedge wclk);
    chk_w; chk_r;
    if (mem_waddr !== 0 || mem_raddr !== 0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] pointers not zero after reset"); end
    if (rempty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] not empty after reset"); end
    for (k = 0; k < 6; k = k + 1) begin
      for (i = 0; i < 5; i = i + 1) wr1;
      repeat (8) @(negedge rclk);
      if (rempty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] rempty stuck after writes (write gray sync)"); end
      for (i = 0; i < 5; i = i + 1) rd1;
      repeat (8) @(negedge wclk);
      repeat (8) @(negedge rclk);
      if (!rempty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] rempty not set after reads (read gray sync)"); end
      if (wfull) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] wfull after drain (read gray sync)"); end
    end
    $display("PASS: [REQ_GRAY_ENCODING]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  initial begin
    #2000000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] timeout"); end
  end
endmodule

// ===== Requirement Group: REQ_GRAY_DECODING =====
module tb_REQ_GRAY_DECODING;
    reg __req_done = 1'b0;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;
  integer wcnt, rcnt, i, pass;

  generic_fifo_ctrl #(.AWIDTH(3), .EARLY_READ(0), .CLOCK_CROSSING(1)) dut(
    .wclk(wclk), .wrst_n(wrst_n), .wen(wen), .wfull(wfull),
    .walmost_full(walmost_full), .mem_wen(mem_wen), .mem_waddr(mem_waddr),
    .rclk(rclk), .rrst_n(rrst_n), .ren(ren), .rempty(rempty),
    .ralmost_empty(ralmost_empty), .mem_ren(mem_ren), .mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  task settle; begin
    repeat (6) @(posedge wclk);
    repeat (6) @(posedge rclk);
    #1;
  end endtask

  task chk; input [255:0] tag; integer lvl; begin
    settle;
    lvl = wcnt - rcnt;
    if (rempty !== (lvl==0))
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] rempty wrong level=%0d rempty=%b", lvl, rempty); end
    if (wfull !== (lvl==8))
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] wfull wrong level=%0d wfull=%b", lvl, wfull); end
    if (lvl >= 4 && ralmost_empty !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] ralmost_empty wrong level=%0d", lvl); end
  end endtask

  task do_write; begin
    @(negedge wclk); wen = 1;
    @(negedge wclk); wen = 0;
    wcnt = wcnt + 1;
  end endtask

  task do_read; begin
    @(negedge rclk); ren = 1;
    @(negedge rclk); ren = 0;
    rcnt = rcnt + 1;
  end endtask

  initial begin
    wcnt = 0; rcnt = 0;
    #23; wrst_n = 1; rrst_n = 1;
    // write_gray_zero
    chk("zero");
    for (pass = 0; pass < 2; pass = pass + 1) begin
      // write_gray_nonzero
      for (i = 0; i < 8; i = i + 1) begin
        do_write; chk("w");
      end
      // read_gray_nonzero
      for (i = 0; i < 8; i = i + 1) begin
        do_read; chk("r");
      end
      // read_gray_zero reached: empty
      if (rempty !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] not empty after drain"); end
    end
    // interleaved pattern
    do_write; do_write; do_write; chk("i");
    do_read; chk("i");
    do_write; do_read; do_read; chk("i");
    do_read; chk("i");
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

  generic_fifo_ctrl #(.AWIDTH(3), .CLOCK_CROSSING(1), .EARLY_READ(0)) dut(
    .wclk(wclk), .wrst_n(wrst_n), .wen(wen), .wfull(wfull),
    .walmost_full(walmost_full), .mem_wen(mem_wen), .mem_waddr(mem_waddr),
    .rclk(rclk), .rrst_n(rrst_n), .ren(ren), .rempty(rempty),
    .ralmost_empty(ralmost_empty), .mem_ren(mem_ren), .mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  integer i, n;
  reg mon_en = 0;
  reg [31:0] pm, prg;

  // Per-edge monitor: sync stage follows meta, rd_gray_reg follows rd_gray
  always @(posedge rclk) begin
    pm  = dut.wr_gray_meta;
    prg = dut.rd_gray;
    #1;
    if (mon_en && rrst_n) begin
      if (dut.wr_gray_sync !== pm[$bits(dut.wr_gray_sync)-1:0])
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync did not follow wr_gray_meta"); end
      if (dut.rd_gray_reg !== prg[$bits(dut.rd_gray_reg)-1:0])
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg did not capture rd_gray"); end
    end
  end

  task wr(input integer cnt);
    integer k;
    begin
      for (k=0;k<cnt;k=k+1) begin
        @(negedge wclk); wen = 1;
      end
      @(negedge wclk); wen = 0;
    end
  endtask

  task rd_edges(input integer cnt);
    begin repeat (cnt) @(posedge rclk); #1; end
  endtask

  task chk_reset_regs(input [255:0] tag);
    begin
      if (dut.rd_gray_reg !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg not zero in reset"); end
      if (dut.wr_gray_meta !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_meta not zero in reset"); end
      if (dut.wr_gray_sync !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync not zero in reset"); end
    end
  endtask

  initial begin
    wrst_n = 0; rrst_n = 0;
    repeat (4) @(posedge wclk);
    #1 wrst_n = 1;
    rd_edges(3);
    // read_domain_reset: regs cleared while reset held
    chk_reset_regs("init");
    if (rempty !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] not empty in reset"); end
    @(negedge rclk); rrst_n = 1; mon_en = 1;
    rd_edges(2);
    if (rempty !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] not empty after init"); end

    // write_pointer_crossing: measure edges from write pointer change
    wr(3);
    n = 0;
    while (dut.wr_gray_sync !== dut.wr_gray && n < 10) begin
      @(posedge rclk); #1; n = n + 1;
    end
    if (dut.wr_gray_sync !== dut.wr_gray)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write pointer never crossed"); end
    if (n < 1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write gray crossed with no synchronizer delay"); end

    // write_pointer_settled
    rd_edges(6);
    if (dut.wr_gray_meta !== dut.wr_gray || dut.wr_gray_sync !== dut.wr_gray)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] synchronizer not settled to wr_gray"); end
    if (rempty !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rempty not low when settled"); end
    if (mem_waddr !== 4'd3) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] waddr mismatch"); end

    // read all 3, rd_gray_reg tracked by monitor
    @(negedge rclk); ren = 1;
    for (i=0;i<3;i=i+1) @(negedge rclk);
    ren = 0;
    rd_edges(3);
    if (rempty !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rempty not set after reading all"); end
    if (mem_raddr !== 4'd3) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] raddr not 3 after reads"); end
    if (dut.rd_gray_reg !== dut.rd_gray) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg mismatch after reads"); end
    if (dut.rd_gray_reg === 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rd_gray_reg stuck at zero after reads"); end

    // read_domain_reset with nonzero synchronizer content
    wr(4);
    rd_edges(8);
    if (rempty !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] data not visible before reset test"); end
    if (dut.wr_gray_sync === 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] wr_gray_sync zero before reset test"); end
    #2 rrst_n = 0;
    #1;
    chk_reset_regs("async");
    if (rempty !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rempty not set on async read reset"); end
    if (mem_raddr !== 4'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] raddr not cleared by reset"); end
    rd_edges(4);
    chk_reset_regs("held");
    if (rempty !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rempty low during reset"); end
    if (mem_raddr !== 4'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] raddr nonzero during reset"); end
    if (ralmost_empty !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] ralmost_empty low during reset"); end

    // re-synchronization after reset release
    @(negedge rclk); rrst_n = 1;
    n = 0;
    while (dut.wr_gray_sync !== dut.wr_gray && n < 10) begin
      @(posedge rclk); #1; n = n + 1;
    end
    if (dut.wr_gray_sync !== dut.wr_gray)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] write pointer not resynchronized after reset"); end
    if (n < 2)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] resync after reset without two-stage delay"); end
    rd_edges(3);
    if (rempty !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] rempty not low after resync"); end

    $display("PASS: [REQ_READ_DOMAIN_CDC]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  initial begin
    #200000 begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] timeout"); end
  end
endmodule

// ===== Requirement Group: REQ_WRITE_DOMAIN_CDC =====
module tb_REQ_WRITE_DOMAIN_CDC;
    reg __req_done = 1'b0;
  localparam AW = 3;
  localparam DEPTH = 8;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [AW:0] mem_waddr, mem_raddr;

  generic_fifo_ctrl #(.AWIDTH(AW), .CLOCK_CROSSING(1), .EARLY_READ(0)) dut(
    .wclk(wclk), .wrst_n(wrst_n), .wen(wen), .wfull(wfull),
    .walmost_full(walmost_full), .mem_wen(mem_wen), .mem_waddr(mem_waddr),
    .rclk(rclk), .rrst_n(rrst_n), .ren(ren), .rempty(rempty),
    .ralmost_empty(ralmost_empty), .mem_ren(mem_ren), .mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  integer i;

  task fail(input [255*8:1] msg);
    begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DOMAIN_CDC] %0s", msg); end
    end
  endtask

  task wcyc(input integer n);
    begin repeat (n) @(negedge wclk); end
  endtask

  task do_reset;
    begin
      wen = 0; ren = 0;
      #3 wrst_n = 0; rrst_n = 0;
      #30 wrst_n = 1; rrst_n = 1;
      @(negedge wclk);
    end
  endtask

  task fill;
    begin
      wen = 1;
      for (i = 0; i < 20 && !wfull; i = i + 1) @(negedge wclk);
      wen = 0;
      @(negedge wclk);
      if (!wfull) fail("FIFO did not become full");
    end
  endtask

  task read_one;
    begin
      @(negedge rclk);
      ren = 1;
      @(negedge rclk);
      ren = 0;
    end
  endtask

  initial begin
    // initial reset
    do_reset;
    if (wfull) fail("wfull set after reset");
    if (mem_waddr !== 0) fail("waddr not 0 after reset");

    // write_domain_reset
    fill;
    if (mem_waddr[AW-1:0] !== 0 && mem_waddr !== DEPTH) fail("unexpected waddr when full");
    #2 wrst_n = 0;
    #1;
    if (wfull) fail("wfull not cleared asynchronously by wrst_n");
    if (mem_waddr !== 0) fail("waddr not cleared by wrst_n");
    #20 wrst_n = 1;
    rrst_n = 0; #20 rrst_n = 1;
    wcyc(4);
    if (wfull) fail("wfull set after write reset");
    if (walmost_full) fail("walmost_full set after write reset");

    // read_pointer_crossing
    do_reset;
    fill;
    read_one;
    // read pointer has not yet crossed
    if (!wfull) begin
      // allow only if sync delay already elapsed (should not be)
      fail("wfull dropped before synchronizer delay");
    end
    begin : wait_clear
      integer k;
      k = 0;
      while (wfull && k < 10) begin
        @(negedge wclk);
        k = k + 1;
      end
      if (wfull) fail("wfull never cleared after read crossing");
      if (k < 1) fail("read pointer crossed with no delay");
    end

    // read_pointer_settled
    wcyc(5);
    if (wfull) fail("wfull set after settled read");
    // drain all
    for (i = 0; i < DEPTH-1; i = i + 1) read_one;
    wcyc(6);
    if (wfull) fail("wfull set after drain");
    if (walmost_full) fail("walmost_full set after drain");
    // can refill fully
    fill;
    if (!wfull) fail("cannot refill after settle");

    $display("PASS: [REQ_WRITE_DOMAIN_CDC]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_FIFO_LEVELS =====
module tb_REQ_FIFO_LEVELS;
    reg __req_done = 1'b0;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;
  integer lvl;
  integer i, k;

  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  task do_write;
    begin
      @(negedge wclk); wen = 1;
      @(negedge wclk); wen = 0;
      lvl = lvl + 1;
      repeat (8) @(negedge rclk);
      repeat (4) @(negedge wclk);
    end
  endtask

  task do_read;
    begin
      @(negedge rclk); ren = 1;
      @(negedge rclk); ren = 0;
      lvl = lvl - 1;
      repeat (8) @(negedge wclk);
      repeat (4) @(negedge rclk);
    end
  endtask

  task check;
    begin
      if (rempty !== (lvl==0))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] rempty mismatch at level %0d", lvl); end
      if (wfull !== (lvl==8))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] wfull mismatch at level %0d", lvl); end
      if (lvl==0 && (walmost_full !== 1'b0 || ralmost_empty !== 1'b1))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] almost flags wrong at level 0"); end
      if (lvl==8 && (walmost_full !== 1'b1 || ralmost_empty !== 1'b0))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] almost flags wrong at full"); end
    end
  endtask

  initial begin
    lvl = 0;
    repeat (4) @(negedge wclk);
    wrst_n = 1; rrst_n = 1;
    repeat (8) @(negedge wclk);
    check;
    for (k = 0; k < 2; k = k + 1) begin
      for (i = 0; i < 8; i = i + 1) begin do_write; check; end
      for (i = 0; i < 8; i = i + 1) begin do_read; check; end
    end
    for (i = 0; i < 3; i = i + 1) begin do_write; check; end
    do_read; check;
    for (i = 0; i < 6; i = i + 1) begin do_write; check; end
    for (i = 0; i < 8; i = i + 1) begin do_read; check; end
    $display("PASS: [REQ_FIFO_LEVELS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_WRITE_STATUS =====
module tb_REQ_WRITE_STATUS;
    reg __req_done = 1'b0;
  localparam D = 8;
  localparam TH = 6;
  reg wclk = 0, rclk = 0, wrst_n = 0, rrst_n = 0, wen = 0, ren = 0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;
  integer cnt;
  integer i;

  generic_fifo_ctrl dut(.wclk(wclk), .wrst_n(wrst_n), .wen(wen), .wfull(wfull),
    .walmost_full(walmost_full), .mem_wen(mem_wen), .mem_waddr(mem_waddr),
    .rclk(rclk), .rrst_n(rrst_n), .ren(ren), .rempty(rempty),
    .ralmost_empty(ralmost_empty), .mem_ren(mem_ren), .mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  task check(input [255:0] tag);
    begin
      if (wfull !== (cnt == D))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] wfull wrong at level %0d (%0s)", cnt, tag); end
      if (walmost_full !== (cnt >= D - TH))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] walmost_full wrong at level %0d (%0s)", cnt, tag); end
    end
  endtask

  task do_write;
    begin
      @(negedge wclk); wen = 1;
      @(negedge wclk); wen = 0;
      if (cnt < D) cnt = cnt + 1;
      #1 check("write");
    end
  endtask

  task do_read;
    begin
      @(negedge rclk); ren = 1;
      @(negedge rclk); ren = 0;
      cnt = cnt - 1;
      repeat (6) @(negedge wclk);
      #1 check("read");
    end
  endtask

  initial begin
    cnt = 0;
    #23; wrst_n = 1; rrst_n = 1;
    repeat (4) @(negedge wclk);
    #1 check("after reset");
    for (i = 0; i < D; i = i + 1) do_write;
    // write while full must be ignored
    for (i = 0; i < 3; i = i + 1) do_write;
    check("full hold");
    repeat (8) @(negedge wclk);
    #1 check("full stable");
    // read one: no longer full
    do_read;
    if (wfull !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] wfull not deasserted after read"); end
    // read down through almost-full boundary
    while (cnt > 0) do_read;
    // refill across the boundary
    for (i = 0; i < D; i = i + 1) do_write;
    $display("PASS: [REQ_WRITE_STATUS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  initial begin
    #200000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] timeout"); end
  end
endmodule

// ===== Requirement Group: REQ_READ_STATUS =====
module tb_REQ_READ_STATUS;
    reg __req_done = 1'b0;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;
  integer lvl;
  integer i, k;

  generic_fifo_ctrl #(.AWIDTH(3), .CLOCK_CROSSING(1), .ALMOST_EMPTY_THRESH(1)) dut (
    .wclk(wclk), .wrst_n(wrst_n), .wen(wen), .wfull(wfull),
    .walmost_full(walmost_full), .mem_wen(mem_wen), .mem_waddr(mem_waddr),
    .rclk(rclk), .rrst_n(rrst_n), .ren(ren), .rempty(rempty),
    .ralmost_empty(ralmost_empty), .mem_ren(mem_ren), .mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  task wr1;
    begin
      @(negedge wclk); wen = 1;
      @(negedge wclk); wen = 0;
      lvl = lvl + 1;
    end
  endtask

  task rd1;
    begin
      @(negedge rclk); ren = 1;
      @(negedge rclk); ren = 0;
      lvl = lvl - 1;
    end
  endtask

  task check;
    begin
      repeat (10) @(negedge rclk);
      if (rempty !== (lvl == 0))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] rempty wrong at level %0d: %b", lvl, rempty); end
      if (ralmost_empty !== (lvl <= 1))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] ralmost_empty wrong at level %0d: %b", lvl, ralmost_empty); end
    end
  endtask

  initial begin
    lvl = 0;
    repeat (3) @(negedge wclk);
    wrst_n = 1; rrst_n = 1;
    check;                       // fifo_empty
    for (k = 0; k < 2; k = k + 1) begin
      for (i = 0; i < 8; i = i + 1) begin
        wr1; check;              // not empty, boundary, above
      end
      for (i = 0; i < 8; i = i + 1) begin
        rd1; check;              // down through boundary to empty
      end
    end
    // partial fill and drain for pointer wrap
    wr1; wr1; wr1; check;
    rd1; check; rd1; check; rd1; check;
    // reset returns to empty
    wr1; wr1; check;
    @(negedge wclk); wrst_n = 0; rrst_n = 0;
    repeat (3) @(negedge rclk);
    wrst_n = 1; rrst_n = 1;
    lvl = 0;
    check;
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
