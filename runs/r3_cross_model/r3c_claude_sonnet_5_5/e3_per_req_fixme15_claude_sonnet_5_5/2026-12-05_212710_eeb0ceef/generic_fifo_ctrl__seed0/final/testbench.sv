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

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  reg [3:0] exp_ptr;
  integer lvl;   // independent model of FIFO occupancy (0..8)

  task automatic fail(input [255:0] msg);
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_CONTROL] %0s", msg); end
  endtask

  // one write-clock cycle: drive at negedge, check, then check after posedge
  task automatic cyc(input w);
    reg exp_we;
    begin
      @(negedge wclk);
      wen = w;
      #1;
      if (wfull !== (lvl >= 8)) fail("wfull does not match model");
      exp_we = w && (lvl < 8);
      if (mem_wen !== exp_we) fail("mem_wen mismatch");
      if (mem_waddr !== exp_ptr) fail("mem_waddr != write pointer");
      @(posedge wclk);
      #1;
      if (exp_we) begin
        exp_ptr = exp_ptr + 4'd1;
        lvl = lvl + 1;
      end
      if (mem_waddr !== exp_ptr) fail("write pointer wrong after edge");
    end
  endtask

  // drain: read until rempty, then let the read pointer sync to write side
  task automatic drain;
    integer t;
    begin
      @(negedge wclk); wen = 0;
      t = 0;
      @(negedge rclk);
      while (rempty !== 1'b1 && t < 100) begin
        ren = 1;
        @(negedge rclk);
        t = t + 1;
      end
      ren = 0;
      if (t >= 100) fail("drain timeout");
      repeat (8) @(posedge wclk);
      #1;
      lvl = 0;
      if (wfull !== 1'b0) fail("wfull not cleared after drain");
      if (mem_waddr !== exp_ptr) fail("pointer changed while write disabled");
    end
  endtask

  integer i, r;
  initial begin
    exp_ptr = 0; lvl = 0;
    repeat (3) @(posedge wclk);
    #1;
    if (mem_waddr !== 4'd0) fail("pointer not zero in reset");
    if (mem_wen !== 1'b0) fail("mem_wen in reset");
    @(negedge wclk); wrst_n = 1; rrst_n = 1;
    repeat (3) @(posedge wclk);
    #1;
    if (wfull !== 1'b0) fail("wfull after reset");

    // write_disabled
    for (i=0;i<3;i=i+1) cyc(0);
    // accepted_write
    for (i=0;i<3;i=i+1) cyc(1);
    cyc(0);
    for (i=0;i<5;i=i+1) cyc(1);
    // now full: blocked_full_write
    for (i=0;i<3;i=i+1) cyc(1);
    cyc(0);
    if (exp_ptr !== 4'd8) fail("model ptr mismatch");

    // write_pointer_wrap: refill repeatedly, crossing 16
    for (r=0;r<3;r=r+1) begin
      drain;
      for (i=0;i<8;i=i+1) cyc(1);
      for (i=0;i<2;i=i+1) cyc(1); // blocked
      cyc(0);
    end

    // write_reset mid-operation (async, both domains to keep state consistent)
    #3 wrst_n = 0; rrst_n = 0;
    #1;
    if (mem_waddr !== 4'd0) fail("pointer not cleared by reset");
    if (mem_wen !== 1'b0) fail("mem_wen during reset");
    @(posedge wclk); @(posedge wclk);
    @(negedge wclk); wrst_n = 1; rrst_n = 1;
    exp_ptr = 0; lvl = 0;
    repeat (3) @(posedge wclk);
    cyc(0);
    cyc(1);
    cyc(1);
    if (exp_ptr !== 4'd2) fail("post-reset writes");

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

  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  integer i, n, adv_cnt, empty_rej, dis_rej, wraps;
  reg [3:0] p_addr, e_addr, base, tmp;
  reg       p_empty;

  // One read cycle; ren is returned to 0 afterwards so it never leaks into other phases
  task rcycle(input r);
    begin
      @(negedge rclk);
      ren = r;
      #1;
      p_addr  = mem_raddr;
      p_empty = rempty;
      if (^p_addr === 1'bx) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] mem_raddr is X"); end
      if (p_empty === 1'bx) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] rempty is X"); end
      if (mem_ren !== r) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] mem_ren != ren"); end
      @(posedge rclk);
      #1;
      e_addr = p_addr;
      if (r && !p_empty) begin
        e_addr = p_addr + 4'd1;
        adv_cnt = adv_cnt + 1;
        if (p_addr == 4'd15) wraps = wraps + 1;
      end
      else if (r && p_empty) empty_rej = empty_rej + 1;
      else dis_rej = dis_rej + 1;
      if (mem_raddr !== e_addr)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] mem_raddr %0d != expected %0d (ren=%0b empty=%0b prev=%0d)",
               mem_raddr, e_addr, r, p_empty, p_addr); end
      ren = 0;
    end
  endtask

  task write_n(input integer cnt);
    integer k;
    begin
      for (k = 0; k < cnt; k = k + 1) begin
        @(negedge wclk); wen = 1;
      end
      @(negedge wclk); wen = 0;
    end
  endtask

  task wait_nonempty;
    integer t;
    begin
      t = 0;
      while (rempty !== 1'b0 && t < 40) begin
        rcycle(0);
        t = t + 1;
      end
      if (rempty !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] rempty never deasserted after write"); end
    end
  endtask

  task drain;
    integer t;
    begin
      t = 0;
      while (rempty === 1'b0 && t < 40) begin
        rcycle(1);
        t = t + 1;
      end
      if (rempty !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] FIFO failed to drain"); end
      repeat (3) rcycle(1);
    end
  endtask

  initial begin
    adv_cnt = 0; empty_rej = 0; dis_rej = 0; wraps = 0;
    #23 wrst_n = 1;
    // read reset: pointer zero in reset even with ren high
    ren = 1;
    #30;
    if (mem_raddr !== 4'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer not zero in reset"); end
    repeat (3) @(posedge rclk);
    #1;
    if (mem_raddr !== 4'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer moved during reset"); end
    @(negedge rclk); ren = 0; rrst_n = 1;

    // empty read requests
    repeat (2) rcycle(0);
    for (i = 0; i < 4; i = i + 1) begin
      rcycle(1);
      if (mem_raddr !== 4'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] advanced when empty"); end
    end

    // write, then read disabled while non-empty
    write_n(5);
    wait_nonempty;
    base = mem_raddr;
    if (base !== 4'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer moved before any accepted read"); end
    for (i = 0; i < 4; i = i + 1) begin
      rcycle(0);
      if (mem_raddr !== base) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] advanced with ren low"); end
    end

    // accepted reads
    for (i = 1; i <= 5; i = i + 1) begin
      rcycle(1);
      tmp = base + i[3:0];
      if (mem_raddr !== tmp) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] accepted read did not increment"); end
    end
    drain;
    tmp = base + 4'd5;
    if (mem_raddr !== tmp) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer wrong after drain (%0d)", mem_raddr); end

    // wrap: repeated bursts, interleaved disabled cycles
    for (n = 0; n < 7; n = n + 1) begin
      write_n(5);
      wait_nonempty;
      rcycle(0);
      drain;
      rcycle(0);
    end
    if (wraps < 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] read pointer wrap not exercised"); end

    // mid-run async reset after pointer advanced
    write_n(3);
    wait_nonempty;
    rcycle(1); rcycle(1);
    if (mem_raddr === 4'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer did not advance before reset"); end
    ren = 1;
    #3 rrst_n = 0; #1;
    if (mem_raddr !== 4'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] async reset did not clear pointer"); end
    repeat (3) @(posedge rclk);
    #1;
    if (mem_raddr !== 4'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer nonzero in second reset"); end
    @(negedge rclk); ren = 0; rrst_n = 1;
    rcycle(0);
    if (mem_raddr !== 4'd0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] pointer nonzero after reset release"); end
    repeat (10) rcycle(1);

    if (adv_cnt == 0 || empty_rej == 0 || dis_rej == 0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] scenario coverage incomplete"); end
    $display("PASS: [REQ_READ_CONTROL]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  initial begin
    #400000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_CONTROL] timeout"); end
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

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  function [3:0] g(input [3:0] b);
    g = b ^ (b >> 1);
  endfunction

  task chk;
    reg [3:0] wp, rp;
    begin
      wp = dut.wr_ptr; rp = dut.rd_ptr;
      if (dut.wr_gray !== g(wp))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] wr_gray %b != gray(%b)", dut.wr_gray, wp); end
      if (dut.rd_gray !== g(rp))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] rd_gray %b != gray(%b)", dut.rd_gray, rp); end
    end
  endtask

  integer i, k;
  reg [3:0] wcnt, rcnt;

  initial begin
    wcnt = 0; rcnt = 0;
    #33; wrst_n = 1; rrst_n = 1;
    #20;
    // zero pointers
    if (dut.wr_ptr !== 4'd0 || dut.rd_ptr !== 4'd0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] pointers not zero after reset"); end
    chk;
    if (dut.wr_gray !== 4'd0 || dut.rd_gray !== 4'd0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] gray of zero not zero"); end
    for (i = 0; i < 12; i = i + 1) begin
      // write one
      @(negedge wclk); wen = 1;
      @(negedge wclk); wen = 0;
      wcnt = wcnt + 1;
      #1;
      if (dut.wr_ptr !== wcnt)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] wr_ptr mismatch"); end
      chk;
      if (dut.wr_ptr != 0 && dut.wr_gray === 4'd0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] nonzero wr gray zero"); end
      // let sync
      for (k = 0; k < 6; k = k + 1) @(posedge rclk);
      #1;
      if (rempty)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] rempty stuck after write (sync gray)"); end
      // read one
      @(negedge rclk); ren = 1;
      @(negedge rclk); ren = 0;
      rcnt = rcnt + 1;
      #1;
      if (dut.rd_ptr !== rcnt)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] rd_ptr mismatch"); end
      chk;
      for (k = 0; k < 6; k = k + 1) @(posedge rclk);
      #1;
      if (!rempty)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] rempty not set after read all"); end
      for (k = 0; k < 6; k = k + 1) @(posedge wclk);
      #1;
      if (wfull)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_ENCODING] wfull unexpected"); end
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
  integer wp=0, rp=0, i, k;

  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));

  always #5 wclk=~wclk;
  always #7 rclk=~rclk;

  // Write n entries, only when model says not full
  task wr(input integer n);
    integer j;
    begin
      for (j=0;j<n;j=j+1) begin
        @(negedge wclk);
        if (((wp-rp+16)%16) < 8) begin wen=1; wp=(wp+1)%16; end
        @(negedge wclk); wen=0;
      end
    end
  endtask

  // Read n entries, only when model says not empty
  task rd(input integer n);
    integer j;
    begin
      for (j=0;j<n;j=j+1) begin
        @(negedge rclk);
        if (((wp-rp+16)%16) > 0) begin ren=1; rp=(rp+1)%16; end
        @(negedge rclk); ren=0;
      end
    end
  endtask

  task settle;
    begin repeat(8) @(negedge wclk); repeat(8) @(negedge rclk); end
  endtask

  task check;
    integer lv;
    begin
      settle;
      lv = (wp - rp + 16) % 16;
      if (rempty !== (lv==0)) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] rempty mismatch (write gray decode) level=%0d wp=%0d rp=%0d", lv, wp, rp); end
      if (wfull !== (lv==8)) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] wfull mismatch (read gray decode) level=%0d wp=%0d rp=%0d", lv, wp, rp); end
      if (lv==0 && ralmost_empty !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] ralmost_empty not set when empty"); end
      if (lv==8 && walmost_full !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRAY_DECODING] walmost_full not set when full"); end
    end
  endtask

  initial begin
    repeat(4) @(negedge wclk);
    wrst_n=1; rrst_n=1;
    settle;
    check;
    for (k=0;k<4;k=k+1) begin
      for (i=0;i<8;i=i+1) begin wr(1); check; end
      for (i=0;i<8;i=i+1) begin rd(1); check; end
    end
    for (k=1;k<=8;k=k+1) begin
      wr(k); check;
      rd(k); check;
    end
    for (k=0;k<12;k=k+1) begin
      wr(3); check;
      rd(2); check;
      rd(1); check;
    end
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

  integer i;

  task fail(input [255:0] msg);
    begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DOMAIN_CDC] %0s", msg); end
    end
  endtask

  task rclks(input integer n);
    integer k;
    begin
      for (k = 0; k < n; k = k + 1) @(negedge rclk);
    end
  endtask

  task wwrite(input integer n);
    integer k;
    begin
      for (k = 0; k < n; k = k + 1) begin
        @(negedge wclk); wen = 1;
      end
      @(negedge wclk); wen = 0;
    end
  endtask

  task do_reset;
    begin
      wen = 0; ren = 0;
      #3 wrst_n = 0; rrst_n = 0;
      #40 wrst_n = 1; rrst_n = 1;
      rclks(2);
    end
  endtask

  initial begin
    do_reset;
    // Initial state after reset
    if (rempty !== 1'b1) fail("rempty not 1 after reset");
    if (mem_raddr !== 4'd0) fail("raddr not 0 after reset");

    // write_pointer_crossing: single write must not appear immediately
    @(negedge wclk); wen = 1;
    @(negedge wclk); wen = 0;
    if (mem_waddr !== 4'd1) fail("write ptr not 1");
    // Crossing delay: pointer visible after <=3 rclk edges; check rempty falls
    begin : waitblk
      integer cnt;
      cnt = 0;
      while (rempty === 1'b1 && cnt < 6) begin
        @(negedge rclk); cnt = cnt + 1;
      end
      if (rempty !== 1'b0) fail("write pointer did not cross to read domain");
      if (cnt < 1) fail("write pointer crossed without sync delay");
    end

    // write_pointer_settled: write more, wait, check status
    wwrite(3);
    rclks(6);
    if (mem_waddr !== 4'd4) fail("write ptr not 4");
    if (rempty !== 1'b0) fail("rempty should be 0 when settled");
    if (ralmost_empty !== 1'b0) fail("ralmost_empty should be 0 with level 4");

    // read_domain_reset: reset read domain asynchronously with data pending
    #2 rrst_n = 0;
    #1;
    if (mem_raddr !== 4'd0) fail("raddr not cleared by rrst");
    #20;
    rrst_n = 1;
    rclks(1);
    // Synchronizer cleared: write pointer appears as 0 right after reset
    if (rempty !== 1'b1) fail("rempty not 1 after read reset (sync cleared)");
    // Write pointer propagates again
    rclks(5);
    if (rempty !== 1'b0) fail("write ptr did not re-cross after read reset");
    if (ralmost_empty !== 1'b0) fail("ralmost_empty wrong after recross");

    // Drain: read 4 entries
    for (i = 0; i < 4; i = i + 1) begin
      @(negedge rclk); ren = 1;
    end
    @(negedge rclk); ren = 0;
    rclks(2);
    if (mem_raddr !== 4'd4) fail("raddr not 4 after reads");
    if (rempty !== 1'b1) fail("rempty not 1 after draining");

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
  integer i;
  reg ok;

  task wcyc(input integer n);
    integer k;
    begin for(k=0;k<n;k=k+1) @(negedge wclk); end
  endtask
  task rcyc(input integer n);
    integer k;
    begin for(k=0;k<n;k=k+1) @(negedge rclk); end
  endtask

  initial begin
    #3;
    wcyc(2);
    // reset checks with rrst held
    if (wfull!==1'b0 || walmost_full!==1'b0 || mem_waddr!==4'd0)
      begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] bad write reset state"); end
    wrst_n=1;
    // fill with read domain in reset
    wen=1;
    for(i=0;i<20 && !wfull;i=i+1) wcyc(1);
    wen=0; wcyc(2);
    if (wfull!==1'b1)
      begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] not full after fill"); end
    if (mem_waddr!==4'd8)
      begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] waddr not 8 at full"); end
    // write domain reset while full
    #1 wrst_n=0; #1;
    if (wfull!==1'b0 || walmost_full!==1'b0 || mem_waddr!==4'd0)
      begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] write reset did not clear"); end
    wcyc(3);
    if (wfull!==1'b0 || mem_waddr!==4'd0)
      begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] state not held in reset"); end
    wrst_n=1; wcyc(2);
    if (wfull!==1'b0)
      begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] wfull after reset release"); end
    // refill
    wen=1;
    for(i=0;i<20 && !wfull;i=i+1) wcyc(1);
    wen=0; wcyc(3);
    if (wfull!==1'b1)
      begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] not full after refill"); end
    // read pointer crossing
    rrst_n=1; rcyc(6);
    if (rempty!==1'b0)
      begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] rempty with full fifo"); end
    ren=1; rcyc(1); ren=0;
    ok=0;
    for(i=0;i<6;i=i+1) begin
      wcyc(1);
      if (!wfull) ok=1;
    end
    if (!ok)
      begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] read pointer never crossed"); end
    // settled
    wcyc(4);
    if (wfull!==1'b0)
      begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] wfull not settled low"); end
    wen=1; wcyc(1); wen=0; wcyc(3);
    if (wfull!==1'b1)
      begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE_DOMAIN_CDC] not full after refill one"); end
    $display("PASS: [REQ_WRITE_DOMAIN_CDC]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_FIFO_LEVELS =====
module tb_REQ_FIFO_LEVELS;
    reg __req_done = 1'b0;
  localparam AW = 3;
  localparam DEPTH = 8;
  localparam AF = 6;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [AW:0] mem_waddr, mem_raddr;
  integer level;
  integer i, p;
  integer af_seen [0:DEPTH];
  integer ae_seen [0:DEPTH];
  reg [AW:0] diff;
  reg [AW:0] lvl_v;

  generic_fifo_ctrl #(.AWIDTH(AW), .RAM_DEPTH(DEPTH), .EARLY_READ(0),
    .CLOCK_CROSSING(1), .ALMOST_EMPTY_THRESH(1), .ALMOST_FULL_THRESH(AF))
  dut(.wclk(wclk), .wrst_n(wrst_n), .wen(wen), .wfull(wfull),
      .walmost_full(walmost_full), .mem_wen(mem_wen), .mem_waddr(mem_waddr),
      .rclk(rclk), .rrst_n(rrst_n), .ren(ren), .rempty(rempty),
      .ralmost_empty(ralmost_empty), .mem_ren(mem_ren), .mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  task chk;
    reg af_ok, ae_ok;
    begin
      if (rempty !== (level==0)) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] rempty wrong at level %0d", level); end
      if (wfull !== (level==DEPTH)) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] wfull wrong at level %0d", level); end
      af_ok = (walmost_full === (level >= AF)) || (walmost_full === (level >= DEPTH-AF));
      if (!af_ok) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] walmost_full wrong at level %0d", level); end
      ae_ok = (ralmost_empty === (level <= 1)) || (ralmost_empty === (level < 1));
      if (!ae_ok) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] ralmost_empty wrong at level %0d", level); end
      if (level == 0 && walmost_full !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] walmost_full set at level 0"); end
      if (level == DEPTH && walmost_full !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] walmost_full clear at full"); end
      if (level == 0 && ralmost_empty !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] ralmost_empty clear at empty"); end
      if (level == DEPTH && ralmost_empty !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] ralmost_empty set at full"); end
      // pointer difference equals level
      lvl_v = level;
      diff = mem_waddr - mem_raddr;
      if (diff !== lvl_v) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] pointer difference %0d != level %0d", diff, level); end
      af_seen[level] = walmost_full;
      ae_seen[level] = ralmost_empty;
    end
  endtask

  // monotonic check of almost flags across levels
  task mono;
    integer k;
    begin
      for (k = 1; k <= DEPTH; k = k + 1) begin
        if (af_seen[k] < af_seen[k-1]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] walmost_full not monotonic at level %0d", k); end
        if (ae_seen[k] > ae_seen[k-1]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] ralmost_empty not monotonic at level %0d", k); end
      end
    end
  endtask

  task settle;
    begin
      repeat (8) @(negedge wclk);
      repeat (8) @(negedge rclk);
    end
  endtask

  task wr1;
    begin
      @(negedge wclk); wen = 1;
      @(negedge wclk); wen = 0;
      if (level < DEPTH) level = level + 1;
      settle;
    end
  endtask

  task rd1;
    begin
      @(negedge rclk); ren = 1;
      @(negedge rclk); ren = 0;
      if (level > 0) level = level - 1;
      settle;
    end
  endtask

  initial begin
    level = 0;
    for (i = 0; i <= DEPTH; i = i + 1) begin af_seen[i] = 0; ae_seen[i] = 0; end
    repeat (3) @(negedge wclk);
    wrst_n = 1; rrst_n = 1;
    settle;
    chk;  // zero levels
    for (p = 0; p < 2; p = p + 1) begin
      for (i = 0; i < DEPTH; i = i + 1) begin wr1; chk; end
      wr1; chk;  // write while full
      mono;
      for (i = 0; i < DEPTH; i = i + 1) begin rd1; chk; end
      rd1; chk;  // read while empty
      mono;
    end
    // partial fill/drain with wrapped pointers
    for (i = 0; i < 3; i = i + 1) begin wr1; chk; end
    for (i = 0; i < 2; i = i + 1) begin rd1; chk; end
    for (i = 0; i < 7; i = i + 1) begin wr1; chk; end
    for (i = 0; i < 8; i = i + 1) begin rd1; chk; end
    if (level != 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_LEVELS] model level nonzero at end"); end
    chk;
    $display("PASS: [REQ_FIFO_LEVELS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_WRITE_STATUS =====
module tb_REQ_WRITE_STATUS;
    reg __req_done = 1'b0;
  localparam AW = 3;
  localparam DEPTH = 8;
  localparam AFT = 6;
  reg wclk = 0, rclk = 0, wrst_n = 0, rrst_n = 0, wen = 0, ren = 0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [AW:0] mem_waddr, mem_raddr;

  generic_fifo_ctrl #(.AWIDTH(AW), .RAM_DEPTH(DEPTH), .EARLY_READ(0),
    .CLOCK_CROSSING(1), .ALMOST_EMPTY_THRESH(1), .ALMOST_FULL_THRESH(AFT))
  dut(.wclk(wclk), .wrst_n(wrst_n), .wen(wen), .wfull(wfull),
      .walmost_full(walmost_full), .mem_wen(mem_wen), .mem_waddr(mem_waddr),
      .rclk(rclk), .rrst_n(rrst_n), .ren(ren), .rempty(rempty),
      .ralmost_empty(ralmost_empty), .mem_ren(mem_ren), .mem_raddr(mem_raddr));

  always #5 wclk = ~wclk;
  always #7 rclk = ~rclk;

  integer level = 0;
  integer i;

  task check(input [255:0] tag);
    begin
      if (wfull !== (level == DEPTH))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] wfull wrong at level %0d (%0s)", level, tag); end
      if (walmost_full !== (level >= DEPTH - AFT))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] walmost_full wrong at level %0d (%0s)", level, tag); end
    end
  endtask

  task wr1;
    begin
      @(negedge wclk); wen = 1;
      @(negedge wclk); wen = 0;
      level = level + 1;
      #1;
    end
  endtask

  task rd1;
    begin
      @(negedge rclk); ren = 1;
      @(negedge rclk); ren = 0;
      level = level - 1;
      repeat (8) @(posedge wclk);
      #1;
    end
  endtask

  initial begin
    #23; wrst_n = 1; rrst_n = 1;
    repeat (4) @(posedge wclk);
    #1;
    check("reset");
    for (i = 0; i < DEPTH; i = i + 1) begin
      wr1;
      check("fill");
    end
    // write while full
    @(negedge wclk); wen = 1;
    #1;
    if (mem_wen !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_STATUS] mem_wen asserted while full"); end
    @(negedge wclk); wen = 0;
    #1;
    check("overflow attempt");
    repeat (4) @(posedge wclk);
    #1;
    check("full hold");
    for (i = 0; i < DEPTH; i = i + 1) begin
      rd1;
      check("drain");
    end
    // refill once more to confirm status recovers
    for (i = 0; i < DEPTH; i = i + 1) begin
      wr1;
      check("refill");
    end
    $display("PASS: [REQ_WRITE_STATUS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_READ_STATUS =====
module tb_REQ_READ_STATUS;
    reg __req_done = 1'b0;
  reg wclk=0, rclk=0, wrst_n=0, rrst_n=0, wen=0, ren=0;
  wire wfull, walmost_full, mem_wen, rempty, ralmost_empty, mem_ren;
  wire [3:0] mem_waddr, mem_raddr;
  integer lvl=0, i;

  generic_fifo_ctrl dut(.wclk(wclk),.wrst_n(wrst_n),.wen(wen),.wfull(wfull),
    .walmost_full(walmost_full),.mem_wen(mem_wen),.mem_waddr(mem_waddr),
    .rclk(rclk),.rrst_n(rrst_n),.ren(ren),.rempty(rempty),
    .ralmost_empty(ralmost_empty),.mem_ren(mem_ren),.mem_raddr(mem_raddr));

  always #5 wclk=~wclk;
  always #7 rclk=~rclk;

  task check(input [255:0] tag);
    begin
      if (rempty !== (lvl==0))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] rempty wrong at level %0d (%0s)", lvl, tag); end
      if (ralmost_empty !== (lvl<=1))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_STATUS] ralmost_empty wrong at level %0d (%0s)", lvl, tag); end
    end
  endtask

  task wr1;
    begin
      @(negedge wclk); wen=1;
      @(negedge wclk); wen=0;
      lvl=lvl+1;
      repeat(6) @(negedge rclk);
      #1;
    end
  endtask

  task rd1;
    begin
      @(negedge rclk); ren=1;
      @(negedge rclk); ren=0;
      lvl=lvl-1;
      repeat(3) @(negedge rclk);
      #1;
    end
  endtask

  initial begin
    repeat(4) @(negedge wclk);
    wrst_n=1; rrst_n=1;
    repeat(6) @(negedge rclk);
    #1;
    check("empty after reset");
    for (i=0;i<5;i=i+1) begin
      wr1; check("after write");
    end
    for (i=0;i<5;i=i+1) begin
      rd1; check("after read");
    end
    // read on empty must not underflow
    @(negedge rclk); ren=1;
    repeat(2) @(negedge rclk);
    ren=0;
    repeat(4) @(negedge rclk);
    #1;
    check("read while empty");
    // refill and check again
    wr1; check("refill 1");
    wr1; check("refill 2");
    rd1; check("drain to 1");
    rd1; check("drain to 0");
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
