`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
  reg wr_clk=0, rd_clk=0, wr_reset_n=0, rd_reset_n=0, wr_en=0, rd_en=0;
  reg [7:0] wr_data=0;
  wire [7:0] rd_data;
  wire full, empty, afull, aempty;

  async_fifo dut(.wr_clk(wr_clk),.wr_reset_n(wr_reset_n),.wr_en(wr_en),.wr_data(wr_data),
    .full(full),.afull(afull),.rd_clk(rd_clk),.rd_reset_n(rd_reset_n),.rd_en(rd_en),
    .empty(empty),.aempty(aempty),.rd_data(rd_data));

  always #5 wr_clk = ~wr_clk;
  always #7 rd_clk = ~rd_clk;

  integer i, n;

  task wr(input [7:0] d);
    begin
      @(negedge wr_clk); wr_en=1; wr_data=d;
      @(negedge wr_clk); wr_en=0;
    end
  endtask

  task rd(output [7:0] d);
    begin
      @(negedge rd_clk); rd_en=1;
      #1 d = rd_data;
      @(negedge rd_clk); rd_en=0;
    end
  endtask

  task do_reset(input w, input r);
    begin
      @(negedge wr_clk);
      if (w) wr_reset_n=0;
      if (r) rd_reset_n=0;
      repeat(4) @(negedge wr_clk);
      repeat(4) @(negedge rd_clk);
      #1;
    end
  endtask

  task release_all;
    begin
      @(negedge wr_clk); wr_reset_n=1;
      @(negedge rd_clk); rd_reset_n=1;
      repeat(6) @(negedge wr_clk);
      repeat(6) @(negedge rd_clk);
    end
  endtask

  task chk_wr_flags;
    begin
      if (full !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] full not cleared by write reset"); end
      if (afull !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] afull not cleared by write reset"); end
    end
  endtask

  // aempty polarity at reset is not specified: only require a known value
  task chk_rd_flags;
    begin
      if (empty !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] empty not set by read reset"); end
      if (aempty === 1'bx || aempty === 1'bz) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] aempty unknown in read reset"); end
    end
  endtask

  // Fill until full; expect exactly 4 writes (default DP)
  task fill_check(input [7:0] base);
    begin
      n = 0;
      for (i=0;i<4;i=i+1) begin
        wr(base+i);
        repeat(6) @(negedge wr_clk);
        n = n + 1;
        if (i<3 && full !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] full asserted early after reset"); end
      end
      if (full !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] FIFO did not fill to DP entries after reset"); end
    end
  endtask

  task functional;
    reg [7:0] d;
    begin
      chk_wr_flags; chk_rd_flags;
      wr(8'hA5);
      repeat(8) @(negedge rd_clk);
      if (empty !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] empty stuck after write post-reset"); end
      rd(d);
      if (d !== 8'hA5) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] wrong data after reset"); end
      repeat(8) @(negedge rd_clk);
      if (empty !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] not empty after readback"); end
    end
  endtask

  initial begin
    repeat(4) @(negedge wr_clk);
    do_reset(1,1);
    chk_wr_flags; chk_rd_flags;
    release_all;
    functional;

    // write_reset: fill, reset write domain, then full reset
    fill_check(8'h10);
    do_reset(1,0);
    chk_wr_flags;
    if (empty !== 1'b0 && empty !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] empty unknown after write reset"); end
    do_reset(1,1);
    chk_wr_flags; chk_rd_flags;
    release_all;
    functional;
    fill_check(8'h40); // pointers re-initialised: exactly DP writes fit
    do_reset(1,1);
    release_all;
    functional;

    // read_reset: partial fill, reset read domain
    for (i=0;i<2;i=i+1) wr(8'h20+i);
    repeat(8) @(negedge rd_clk);
    do_reset(0,1);
    chk_rd_flags;
    do_reset(1,1);
    chk_wr_flags; chk_rd_flags;

    // both_released
    release_all;
    functional;
    fill_check(8'h30);
    do_reset(1,1);
    chk_wr_flags; chk_rd_flags;
    release_all;
    functional;

    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_WRITE =====
module tb_REQ_WRITE;
    reg __req_done = 1'b0;
  reg wr_clk=0, rd_clk=0, wr_reset_n=0, rd_reset_n=0, wr_en=0, rd_en=0;
  reg [7:0] wr_data=0;
  wire [7:0] rd_data;
  wire full, empty, afull, aempty;
  reg [7:0] exp_q [0:63];
  integer wp=0, rp=0;
  integer i;

  async_fifo dut(.wr_clk(wr_clk),.wr_reset_n(wr_reset_n),.wr_en(wr_en),.wr_data(wr_data),
    .full(full),.afull(afull),.rd_clk(rd_clk),.rd_reset_n(rd_reset_n),.rd_en(rd_en),
    .empty(empty),.aempty(aempty),.rd_data(rd_data));

  always #5 wr_clk=~wr_clk;
  always #7 rd_clk=~rd_clk;

  task wr(input [7:0] d, input en);
    begin
      @(negedge wr_clk);
      wr_en=en; wr_data=d;
      @(negedge wr_clk);
      wr_en=0;
      if (en) begin exp_q[wp]=d; wp=wp+1; end
    end
  endtask

  task rd_one;
    begin
      @(negedge rd_clk);
      if (empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] unexpected empty on read"); end
      #1;
      if (rd_data !== exp_q[rp])
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] data mismatch idx %0d got %h exp %h", rp, rd_data, exp_q[rp]); end
      rd_en=1;
      @(negedge rd_clk);
      rd_en=0;
      rp=rp+1;
    end
  endtask

  task wait_nonempty;
    integer k;
    begin
      k=0;
      while (empty && k<20) begin @(negedge rd_clk); k=k+1; end
      if (empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] empty never deasserted after write"); end
    end
  endtask

  task drain;
    begin
      while (rp<wp) begin wait_nonempty; rd_one; repeat(2) @(negedge rd_clk); end
    end
  endtask

  initial begin
    repeat(4) @(negedge wr_clk);
    wr_reset_n=1; rd_reset_n=1;
    repeat(4) @(negedge rd_clk);
    if (!empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] not empty after reset"); end

    // write_zero
    wr(8'h00,1);
    wait_nonempty;
    rd_one;
    repeat(6) @(negedge rd_clk);
    if (!empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] not empty after draining zero"); end

    // write_disabled: no pointer advance
    for (i=0;i<4;i=i+1) wr(8'hE0+i,0);
    repeat(6) @(negedge rd_clk);
    if (!empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] disabled write changed state"); end

    // write_nonzero
    wr(8'hA5,1);
    wr(8'hE1,0);
    wr(8'h5A,1);
    wr(8'h3C,1);
    repeat(6) @(negedge rd_clk);
    wait_nonempty;
    rd_one; rd_one; rd_one;
    repeat(6) @(negedge rd_clk);
    if (!empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] extra entry from disabled write"); end

    // write_last_address: fill to DP
    for (i=0;i<4;i=i+1) wr(8'h11*(i+1),1);
    repeat(4) @(negedge wr_clk);
    if (!full) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] not full after DP writes"); end
    drain;
    repeat(8) @(negedge wr_clk);
    if (full) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] full stuck after drain"); end

    // wrap-around writes
    for (i=0;i<3;i=i+1) wr(8'h70+i,1);
    wait_nonempty;
    drain;
    repeat(6) @(negedge rd_clk);
    if (!empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] not empty at end"); end

    $display("PASS: [REQ_WRITE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  initial begin
    #200000;
    begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] timeout"); end
  end
endmodule

// ===== Requirement Group: REQ_READ =====
module tb_REQ_READ;
    reg __req_done = 1'b0;
  reg wr_clk=0, rd_clk=0, wr_reset_n=0, rd_reset_n=0, wr_en=0, rd_en=0;
  reg [7:0] wr_data=0;
  wire [7:0] rd_data;
  wire full, empty, afull, aempty;
  reg [7:0] q[$];
  reg [7:0] exp;
  integer i, r, t;

  async_fifo dut(.wr_clk(wr_clk),.wr_reset_n(wr_reset_n),.wr_en(wr_en),
    .wr_data(wr_data),.full(full),.afull(afull),.rd_clk(rd_clk),
    .rd_reset_n(rd_reset_n),.rd_en(rd_en),.empty(empty),.aempty(aempty),
    .rd_data(rd_data));

  always #5 wr_clk=~wr_clk;
  always #7 rd_clk=~rd_clk;

  // single-edge write pulse, only when not full
  task wr(input [7:0] d);
    begin
      @(negedge wr_clk);
      if (full) begin if (!__req_done) $fatal(1,"FAIL: [REQ_READ] unexpected full"); end
      wr_en=1; wr_data=d;
      q.push_back(d);
      @(negedge wr_clk);
      wr_en=0;
    end
  endtask

  task wait_nonempty;
    begin
      t=0;
      @(negedge rd_clk);
      while (empty && t<100) begin @(negedge rd_clk); t=t+1; end
      if (empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_READ] empty never deasserted"); end
    end
  endtask

  // legal read: called at a negedge rd_clk with empty low
  task rd;
    begin
      wait_nonempty;
      if (q.size()==0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_READ] DUT non-empty but model empty"); end
      exp=q.pop_front();
      if (rd_data !== exp)
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_READ] data mismatch got %h exp %h",rd_data,exp); end
      rd_en=1;
      @(negedge rd_clk);
      rd_en=0;
    end
  endtask

  task drain;
    begin
      while (q.size()>0) rd;
      repeat(10) @(negedge rd_clk);
      if (!empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_READ] not empty after drain"); end
    end
  endtask

  initial begin
    repeat(4) @(negedge wr_clk);
    wr_reset_n=1; rd_reset_n=1;
    repeat(6) @(negedge wr_clk);

    // read_zero / read_nonzero
    wr(8'h00); wr(8'hA5); wr(8'hFF);
    // read_disabled: data/pointer hold while rd_en low
    wait_nonempty;
    exp=q[0];
    for (i=0;i<6;i=i+1) begin
      @(negedge rd_clk);
      if (empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_READ] empty rose with rd_en low"); end
      if (rd_data !== exp) begin if (!__req_done) $fatal(1,"FAIL: [REQ_READ] data changed while rd_en low"); end
    end
    drain;

    // empty stays asserted with rd_en low
    repeat(4) @(negedge rd_clk);
    if (!empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_READ] empty not held with no writes"); end
    wr(8'h3C); wr(8'h81);
    drain;

    // wrap past last address, multiple rounds
    for (r=0;r<5;r=r+1) begin
      for (i=0;i<4;i=i+1) wr((r*16+i*3+1) & 8'hFF);
      repeat(6) @(negedge wr_clk);
      drain;
    end

    // interleaved write/read
    for (i=0;i<20;i=i+1) begin
      wr((i*7+2) & 8'hFF);
      rd;
    end
    drain;

    $display("PASS: [REQ_READ]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  initial begin
    #500000;
    begin if (!__req_done) $fatal(1,"FAIL: [REQ_READ] timeout"); end
  end
endmodule

// ===== Requirement Group: REQ_EMPTY_FLAGS =====
module tb_REQ_EMPTY_FLAGS;
    reg __req_done = 1'b0;
  reg wr_clk=0, rd_clk=0, wr_reset_n=0, rd_reset_n=0, wr_en=0, rd_en=0;
  reg [7:0] wr_data=0;
  wire [7:0] rd_data;
  wire full, empty, afull, aempty;

  async_fifo #(.W(8), .DP(8)) dut(
    .wr_clk(wr_clk), .wr_reset_n(wr_reset_n), .wr_en(wr_en), .wr_data(wr_data),
    .full(full), .afull(afull), .rd_clk(rd_clk), .rd_reset_n(rd_reset_n),
    .rd_en(rd_en), .empty(empty), .aempty(aempty), .rd_data(rd_data));

  always #5 wr_clk = ~wr_clk;
  always #7 rd_clk = ~rd_clk;

  integer i, n;
  reg aem_fill [0:7];
  reg aem_drn  [0:7];
  reg seen_set, seen_clr;

  task automatic wr_one(input [7:0] d);
    begin
      @(negedge wr_clk);
      wr_en = 1; wr_data = d;
      @(negedge wr_clk);
      wr_en = 0;
    end
  endtask

  task automatic rd_one;
    begin
      @(negedge rd_clk);
      rd_en = 1;
      @(negedge rd_clk);
      rd_en = 0;
    end
  endtask

  // Check empty strictly, aempty known; record aempty
  task automatic chk_level(input integer lvl, input reg is_fill);
    begin
      if (lvl == 0) begin
        if (empty !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not asserted at level 0"); end
      end else begin
        if (empty !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not deasserted at level %0d", lvl); end
      end
      if (aempty !== 1'b0 && aempty !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty unknown at level %0d", lvl); end
      if (is_fill) aem_fill[lvl] = aempty; else aem_drn[lvl] = aempty;
    end
  endtask

  initial begin
    repeat (4) @(negedge wr_clk);
    wr_reset_n = 1; rd_reset_n = 1;
    repeat (12) @(negedge rd_clk);

    chk_level(0, 1);

    // fill 1..7 entries
    for (n = 1; n <= 7; n = n + 1) begin
      wr_one(8'h10 + n - 1);
      repeat (10) @(negedge rd_clk);
      chk_level(n, 1);
    end
    if (aempty !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty not cleared with 7 entries"); end

    // drain, checking data and flags
    for (n = 7; n >= 1; n = n - 1) begin
      if (rd_data !== (8'h10 + 7 - n)) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] data mismatch level %0d got %h", n, rd_data); end
      rd_one;
      repeat (6) @(negedge rd_clk);
      chk_level(n-1, 0);
    end

    // aempty asserted at some non-empty low level, and cleared at higher level
    seen_set = 0; seen_clr = 0;
    for (i = 1; i <= 7; i = i + 1) begin
      if (aem_fill[i] === 1'b1) seen_set = 1;
      if (aem_fill[i] === 1'b0) seen_clr = 1;
    end
    if (!seen_set) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty never asserted while filling"); end
    if (!seen_clr) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty never cleared while filling"); end

    // for non-empty levels, once cleared on fill it stays cleared; mirror on drain
    for (i = 2; i <= 7; i = i + 1) begin
      if (aem_fill[i] === 1'b1 && aem_fill[i-1] === 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty reasserted at higher level %0d on fill", i); end
      if (aem_drn[i-1] === 1'b1 && aem_drn[i-2+1] === 1'b1 && 0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] unreachable"); end
    end
    for (i = 1; i <= 6; i = i + 1) begin
      if (aem_drn[i+1] === 1'b1 && aem_drn[i] === 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty cleared at lower level %0d on drain", i); end
    end

    // single write/read cycle
    wr_one(8'hA5);
    repeat (10) @(negedge rd_clk);
    if (empty !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not deasserted after single write"); end
    if (rd_data !== 8'hA5) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] single data mismatch"); end
    rd_one;
    repeat (6) @(negedge rd_clk);
    if (empty !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not asserted after single read"); end
    if (aempty !== 1'b0 && aempty !== 1'b1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty unknown after drain"); end

    $display("PASS: [REQ_EMPTY_FLAGS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_CLOCK_DOMAIN_SYNC =====
module tb_REQ_CLOCK_DOMAIN_SYNC;
    reg __req_done = 1'b0;
  reg wr_clk=0, rd_clk=0, wr_reset_n=0, rd_reset_n=0, wr_en=0, rd_en=0;
  reg [7:0] wr_data=0;
  wire [7:0] rd_data;
  wire full, empty, afull, aempty;

  async_fifo dut(.wr_clk(wr_clk),.wr_reset_n(wr_reset_n),.wr_en(wr_en),.wr_data(wr_data),
    .full(full),.afull(afull),.rd_clk(rd_clk),.rd_reset_n(rd_reset_n),.rd_en(rd_en),
    .empty(empty),.aempty(aempty),.rd_data(rd_data));

  always #5 wr_clk=~wr_clk;
  always #7 rd_clk=~rd_clk;

  reg [7:0] q[0:63];
  integer wp=0, rp=0;
  integer i, n, cnt;

  task wr_one(input [7:0] d);
    begin
      @(negedge wr_clk);
      wr_data=d; wr_en=1;
      @(negedge wr_clk);
      wr_en=0;
    end
  endtask

  task rd_one;
    reg [7:0] got;
    begin
      @(negedge rd_clk);
      if (empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] unexpected empty on read"); end
      rd_en=1;
      #1 got=rd_data;
      if (got!==q[rp]) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] data mismatch exp %0h got %0h",q[rp],got); end
      rp=rp+1;
      @(negedge rd_clk);
      rd_en=0;
    end
  endtask

  initial begin
    #53;
    wr_reset_n=1; rd_reset_n=1;
    repeat(4) @(negedge rd_clk);
    if (!empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] not empty after reset"); end
    if (full) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] full after reset"); end

    // write pointer pending: one write, empty must not drop at once
    q[wp]=8'hA5; wp=wp+1;
    @(negedge wr_clk); wr_data=8'hA5; wr_en=1;
    @(posedge wr_clk); #1; wr_en=0;
    if (!empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] empty dropped before write pointer synchronized"); end
    // aligned: eventually deasserts
    cnt=0;
    while (empty && cnt<10) begin @(posedge rd_clk); #1; cnt=cnt+1; end
    if (empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] write pointer never aligned to read domain"); end
    if (cnt<2) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] write pointer sync too fast, cnt=%0d",cnt); end
    rd_one;
    repeat(6) @(negedge rd_clk);
    if (!empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] not empty after drain"); end

    // fill until full
    n=0;
    while (!full && n<8) begin
      q[wp]=8'h10+n; wp=wp+1;
      wr_one(8'h10+n); n=n+1;
    end
    if (!full) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] full never asserted"); end
    if (n<1 || n>4) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] bad capacity %0d",n); end

    // read pointer pending: read one, full stays until synced
    repeat(6) @(negedge rd_clk);
    if (empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] empty with data"); end
    @(negedge rd_clk);
    rd_en=1; #1;
    if (rd_data!==q[rp]) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] first data mismatch"); end
    rp=rp+1;
    @(posedge rd_clk); #1; rd_en=0;
    if (!full) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] full dropped before read pointer synchronized"); end
    cnt=0;
    while (full && cnt<10) begin @(posedge wr_clk); #1; cnt=cnt+1; end
    if (full) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] read pointer never aligned to write domain"); end
    if (cnt<2) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] read pointer sync too fast"); end

    // write again after alignment
    q[wp]=8'hE1; wp=wp+1;
    wr_one(8'hE1);
    // drain all
    while (rp<wp) begin
      repeat(6) @(negedge rd_clk);
      rd_one;
    end
    repeat(8) @(negedge rd_clk);
    if (!empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] not empty at end of drain"); end

    // streaming integrity
    for (i=0;i<20;i=i+1) begin
      q[wp]=8'h40+i; wp=wp+1;
      wr_one(8'h40+i);
      repeat(6) @(negedge rd_clk);
      rd_one;
    end
    repeat(8) @(negedge rd_clk);
    if (!empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] not empty at end"); end

    $display("PASS: [REQ_CLOCK_DOMAIN_SYNC]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  initial begin
    #200000;
    begin if (!__req_done) $fatal(1,"FAIL: [REQ_CLOCK_DOMAIN_SYNC] timeout"); end
  end
endmodule

// ===== Requirement Group: REQ_POINTER_WRAPAROUND =====
module tb_REQ_POINTER_WRAPAROUND;
    reg __req_done = 1'b0;
  localparam W = 8;
  localparam DP = 4;
  reg wr_clk = 0, rd_clk = 0, wr_reset_n = 0, rd_reset_n = 0;
  reg wr_en = 0, rd_en = 0;
  reg [W-1:0] wr_data = 0;
  wire [W-1:0] rd_data;
  wire full, empty, afull, aempty;

  async_fifo dut(.wr_clk(wr_clk), .wr_reset_n(wr_reset_n), .wr_en(wr_en),
    .wr_data(wr_data), .full(full), .afull(afull), .rd_clk(rd_clk),
    .rd_reset_n(rd_reset_n), .rd_en(rd_en), .empty(empty), .aempty(aempty),
    .rd_data(rd_data));

  always #5 wr_clk = ~wr_clk;
  always #7 rd_clk = ~rd_clk;

  reg [W-1:0] q [0:255];
  integer head = 0, tail = 0;
  reg [W-1:0] seed = 8'h11;
  integer i, r, k, cnt;

  task fail(input [255:0] msg);
    begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] %0s", msg); end
    end
  endtask

  task settle;
    begin
      repeat (10) @(posedge wr_clk);
      repeat (10) @(posedge rd_clk);
      #1;
    end
  endtask

  task do_write;
    begin
      @(negedge wr_clk);
      wr_data = seed; wr_en = 1;
      q[tail % 256] = seed; tail = tail + 1;
      seed = seed + 8'h35;
      @(negedge wr_clk);
      wr_en = 0;
    end
  endtask

  task do_read;
    begin
      @(negedge rd_clk);
      #1;
      if (rd_data !== q[head % 256]) begin
        $display("exp %h got %h", q[head % 256], rd_data);
        fail("read data mismatch");
      end
      rd_en = 1;
      head = head + 1;
      @(negedge rd_clk);
      rd_en = 0;
    end
  endtask

  // Check flags against expected occupancy (tail-head)
  task check_flags;
    begin
      cnt = tail - head;
      if (empty !== (cnt == 0)) fail("empty flag mismatch vs occupancy");
      if (full !== (cnt == DP)) fail("full flag mismatch vs occupancy");
    end
  endtask

  // Fill to full then drain, checking at each step
  task fill_drain;
    begin
      for (k = 0; k < DP; k = k + 1) begin
        do_write; settle; check_flags;
      end
      for (k = 0; k < DP; k = k + 1) begin
        do_read; settle; check_flags;
      end
    end
  endtask

  initial begin
    #50;
    wr_reset_n = 1; rd_reset_n = 1;
    settle;
    if (empty !== 1'b1) fail("not empty after reset");
    if (full !== 1'b0) fail("full after reset");
    // aligned fill/drain, repeated for pointer wraparound
    for (r = 0; r < 8; r = r + 1) fill_drain;
    // offset pointers by partial fill, then wrap at unaligned positions
    for (r = 0; r < 12; r = r + 1) begin
      do_write; do_write; settle; check_flags;
      do_read; settle; check_flags;
      do_read; settle; check_flags;
    end
    // odd offset: leave 1 entry resident, then fill/drain around it
    do_write; settle; check_flags;
    for (r = 0; r < 6; r = r + 1) begin
      for (k = 0; k < DP-1; k = k + 1) begin
        do_write; settle; check_flags;
      end
      for (k = 0; k < DP-1; k = k + 1) begin
        do_read; settle; check_flags;
      end
    end
    // full deasserts after a single read at wrapped position
    do_write; do_write; do_write; settle; check_flags;
    if (full !== 1'b1) fail("not full at wrapped position");
    do_read; settle; check_flags;
    if (full !== 1'b0) fail("full not deasserted after one read");
    do_write; settle; check_flags;
    if (full !== 1'b1) fail("not full after refill");
    while (tail != head) begin
      do_read; settle; check_flags;
    end
    if (empty !== 1'b1) fail("not empty after final drain");
    // empty deasserts after one write at wrapped position
    do_write; settle;
    if (empty !== 1'b0) fail("empty not deasserted after write");
    do_read; settle;
    if (empty !== 1'b1) fail("not empty after final read");
    $display("PASS: [REQ_POINTER_WRAPAROUND]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_INDEPENDENT_OPERATION =====
module tb_REQ_INDEPENDENT_OPERATION;
    reg __req_done = 1'b0;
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
    if (full) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] write driven while full"); end
    q.push_back(wr_data); wr_acc = wr_acc+1;
  end
  always @(posedge rd_clk) if (rd_reset_n && rd_en) begin
    if (empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] read driven while empty"); end
    rd_acc = rd_acc+1;
    if (q.size()==0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] read from empty model"); end
    exp = q.pop_front();
    if (rd_data !== exp)
      begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] data mismatch got %h exp %h", rd_data, exp); end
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
    if (empty!==1) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] not empty after reset"); end
    if (full!==0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] full after reset"); end

    // write only: fill until full (bounded)
    for (i=0;i<4;i=i+1) wr_cycle(1);
    wr_cycle(0);
    repeat(6) @(negedge rd_clk);
    if (full!==1) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] not full after 4 writes"); end
    if (empty!==0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] empty with data present"); end
    if (wr_acc!==4) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] accepted %0d writes", wr_acc); end
    // request writes while full: gating must suppress them
    for (i=0;i<3;i=i+1) begin wr_cycle(1); if (wr_en) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] wr_en while full"); end end
    wr_cycle(0);
    if (wr_acc!==4 || q.size()!==4) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] model changed while full"); end

    // both disabled
    repeat(10) @(negedge rd_clk);
    if (full!==1 || empty!==0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] flags changed when idle"); end
    if (rd_acc!==0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] unexpected reads when idle"); end

    // read only
    for (i=0;i<4;i=i+1) rd_cycle(1);
    rd_cycle(0);
    repeat(6) @(negedge wr_clk);
    if (rd_acc!==4) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] popped %0d", rd_acc); end
    if (empty!==1) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] not empty after drain"); end
    if (full!==0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] full after drain"); end
    for (i=0;i<3;i=i+1) begin rd_cycle(1); if (rd_en) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] rd_en while empty"); end end
    rd_cycle(0);
    if (rd_acc!==4) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] read while empty"); end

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
    if (q.size()!==0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] data left in model %0d", q.size()); end
    if (empty!==1) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] not empty at end"); end
    if (wr_acc!==rd_acc) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] count mismatch"); end
    $display("PASS: [REQ_INDEPENDENT_OPERATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  initial begin #2000000; begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] timeout"); end end
endmodule

// ===== Combined Top-Level Runner =====
module async_fifo_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_WRITE u_REQ_WRITE();
    tb_REQ_READ u_REQ_READ();
    tb_REQ_EMPTY_FLAGS u_REQ_EMPTY_FLAGS();
    tb_REQ_CLOCK_DOMAIN_SYNC u_REQ_CLOCK_DOMAIN_SYNC();
    tb_REQ_POINTER_WRAPAROUND u_REQ_POINTER_WRAPAROUND();
    tb_REQ_INDEPENDENT_OPERATION u_REQ_INDEPENDENT_OPERATION();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_WRITE.__req_done && u_REQ_READ.__req_done && u_REQ_EMPTY_FLAGS.__req_done && u_REQ_CLOCK_DOMAIN_SYNC.__req_done && u_REQ_POINTER_WRAPAROUND.__req_done && u_REQ_INDEPENDENT_OPERATION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
