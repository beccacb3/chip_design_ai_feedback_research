`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
  reg wr_clk=0, rd_clk=0, wr_reset_n=0, rd_reset_n=0, wr_en=0, rd_en=0;
  reg [7:0] wr_data=0;
  wire [7:0] rd_data;
  wire full, empty, afull, aempty;

  async_fifo dut(.wr_clk(wr_clk), .wr_reset_n(wr_reset_n), .wr_en(wr_en),
    .wr_data(wr_data), .full(full), .afull(afull), .rd_clk(rd_clk),
    .rd_reset_n(rd_reset_n), .rd_en(rd_en), .empty(empty), .aempty(aempty),
    .rd_data(rd_data));

  always #5 wr_clk = ~wr_clk;
  always #7 rd_clk = ~rd_clk;

  task chk(input cond, input [255:0] msg);
    begin
      if (!cond) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %0s", msg); end
    end
  endtask

  task wr(input [7:0] d);
    begin
      @(negedge wr_clk); wr_en=1; wr_data=d;
      @(negedge wr_clk); wr_en=0;
    end
  endtask

  task rd(input [7:0] exp);
    begin
      @(negedge rd_clk);
      chk(empty===1'b0, "empty during read");
      chk(rd_data===exp, "read data mismatch");
      rd_en=1;
      @(negedge rd_clk); rd_en=0;
    end
  endtask

  task settle;
    begin
      repeat(8) @(posedge wr_clk);
      repeat(8) @(posedge rd_clk);
      #1;
    end
  endtask

  task rst_both;
    begin
      @(negedge wr_clk); wr_reset_n=0; rd_reset_n=0;
      repeat(4) @(posedge wr_clk);
      repeat(4) @(posedge rd_clk);
      @(negedge wr_clk); wr_reset_n=1; rd_reset_n=1;
      settle;
    end
  endtask

  task chk_init;
    begin
      chk(empty===1'b1, "empty not 1 after reset");
      chk(full===1'b0, "full not 0 after reset");
      chk(afull!==1'bx && afull!==1'bz, "afull X after reset");
      chk(aempty!==1'bx && aempty!==1'bz, "aempty X after reset");
    end
  endtask

  // fill with 4 values, check full, read back in order, check empty
  task run_normal(input [7:0] base);
    integer k;
    begin
      for (k=0;k<4;k=k+1) wr(base+k);
      settle;
      chk(full===1'b1, "full after 4 writes");
      chk(empty===1'b0, "empty after writes");
      for (k=0;k<4;k=k+1) rd(base+k);
      settle;
      chk(empty===1'b1, "empty after reads");
      chk(full===1'b0, "full after reads");
    end
  endtask

  integer i;
  initial begin
    rst_both;
    chk_init;

    // write_reset: write data, reset write domain
    wr(8'h11); wr(8'h22);
    settle;
    chk(empty===1'b0, "empty after pre-reset writes");
    @(negedge wr_clk); wr_reset_n=0;
    repeat(4) @(posedge wr_clk);
    #1;
    chk(full===1'b0, "full during write reset");
    @(negedge wr_clk); wr_reset_n=1;
    // restore pointer consistency by resetting read domain too
    rst_both;
    chk_init;
    run_normal(8'h30);

    // read_reset: fill, reset read domain
    for (i=0;i<4;i=i+1) wr(8'hA0+i);
    settle;
    chk(full===1'b1, "full not set when filled");
    @(negedge rd_clk); rd_reset_n=0;
    repeat(4) @(posedge rd_clk);
    #1;
    chk(empty===1'b1, "empty not 1 during read reset");
    @(negedge rd_clk); rd_reset_n=1;
    rst_both;
    chk_init;
    chk(full===1'b0, "full not cleared");

    // both_released: normal operation
    run_normal(8'h50);
    rst_both;
    chk_init;
    run_normal(8'h70);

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

  async_fifo dut(.wr_clk(wr_clk),.wr_reset_n(wr_reset_n),.wr_en(wr_en),
    .wr_data(wr_data),.full(full),.afull(afull),.rd_clk(rd_clk),
    .rd_reset_n(rd_reset_n),.rd_en(rd_en),.empty(empty),.aempty(aempty),
    .rd_data(rd_data));

  always #5 wr_clk=~wr_clk;
  always #7 rd_clk=~rd_clk;

  reg [7:0] q[$];
  reg [7:0] exp;
  integer i, n;

  task write_one(input [7:0] d, input en);
    begin
      @(negedge wr_clk);
      wr_en=en; wr_data=d;
      @(negedge wr_clk);
      wr_en=0; wr_data=8'hEE;
      if (en) q.push_back(d);
    end
  endtask

  task wait_sync;
    begin repeat(8) @(posedge rd_clk); repeat(8) @(posedge wr_clk); end
  endtask

  task read_one;
    reg [7:0] pre, post;
    begin
      @(negedge rd_clk);
      if (empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] unexpected empty during read"); end
      exp = q.pop_front();
      pre = rd_data;
      rd_en=1;
      @(posedge rd_clk); #1;
      post = rd_data;
      @(negedge rd_clk);
      rd_en=0;
      if (pre!==exp && post!==exp)
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] data mismatch exp=%h pre=%h post=%h",exp,pre,post); end
    end
  endtask

  task drain;
    begin
      while (q.size()>0) read_one();
      wait_sync();
      if (!empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] not empty after drain"); end
    end
  endtask

  initial begin
    repeat(4) @(negedge wr_clk);
    wr_reset_n=1; rd_reset_n=1;
    repeat(4) @(negedge wr_clk);
    wait_sync();
    if (!empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] not empty after reset"); end
    if (full) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] full after reset"); end

    // disabled write on empty FIFO
    write_one(8'h5A,0);
    wait_sync();
    if (!empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] disabled write changed empty"); end

    // write zero
    write_one(8'h00,1);
    wait_sync();
    if (empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] write zero not seen"); end
    read_one();
    wait_sync();
    if (!empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] not empty after zero read"); end

    // write nonzero
    write_one(8'hA5,1);
    wait_sync();
    if (empty) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] write nonzero not seen"); end
    read_one();
    wait_sync();

    // disabled write between enabled writes
    write_one(8'h11,1);
    write_one(8'h99,0);
    write_one(8'h22,1);
    write_one(8'h77,0);
    write_one(8'h33,1);
    wait_sync();
    drain();

    // fill to last address and wrap
    for (i=0;i<4;i=i+1) write_one(8'h30+i*8'h11+1,1);
    wait_sync();
    if (!full) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] not full after 4 writes"); end
    write_one(8'hCC,0);
    drain();
    wait_sync();
    if (full) begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] full after drain"); end

    // writes after wrap
    for (n=0;n<3;n=n+1) begin
      for (i=0;i<4;i=i+1) write_one(8'h80+n*16+i,1);
      wait_sync();
      drain();
    end

    $display("PASS: [REQ_WRITE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  initial begin
    #200000 begin if (!__req_done) $fatal(1,"FAIL: [REQ_WRITE] timeout"); end
  end
endmodule

// ===== Requirement Group: REQ_READ =====
module tb_REQ_READ;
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

  reg [W-1:0] q [0:63];
  integer head = 0, tail = 0;
  integer i, r;

  task wr(input [W-1:0] d);
    begin
      @(negedge wr_clk);
      wr_en = 1; wr_data = d;
      @(negedge wr_clk);
      wr_en = 0;
      q[tail] = d; tail = tail + 1;
    end
  endtask

  task rd_one;
    begin
      @(negedge rd_clk);
      if (empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] unexpected empty"); end
      if (rd_data !== q[head])
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] data mismatch got %h exp %h", rd_data, q[head]); end
      rd_en = 1;
      @(negedge rd_clk);
      rd_en = 0;
      head = head + 1;
    end
  endtask

  task settle;
    begin
      repeat (8) @(negedge rd_clk);
      repeat (8) @(negedge wr_clk);
    end
  endtask

  task drain;
    begin
      while (head < tail) rd_one;
      settle;
      if (!empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] not empty after drain"); end
    end
  endtask

  initial begin
    repeat (4) @(negedge wr_clk);
    wr_reset_n = 1; rd_reset_n = 1;
    repeat (4) @(negedge wr_clk);
    settle;
    if (!empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] not empty after reset"); end

    // read disabled on empty: no pop
    rd_en = 0;
    repeat (3) @(negedge rd_clk);
    if (!empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] empty deasserted without write"); end

    // zero and nonzero data
    wr(8'h00); wr(8'hA5); wr(8'hFF);
    settle;
    if (empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] empty stuck after write"); end

    // read disabled: head holds
    for (i = 0; i < 5; i = i + 1) begin
      @(negedge rd_clk);
      if (empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] empty changed with rd_en=0"); end
      if (rd_data !== q[head])
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] head changed with rd_en=0"); end
    end
    drain;

    // wrap rounds, fill to depth then drain
    for (r = 0; r < 5; r = r + 1) begin
      for (i = 0; i < DP; i = i + 1) wr((r * 37 + i * 11 + 1) & 8'hFF);
      settle;
      if (empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] empty after fill"); end
      drain;
    end

    // interleaved write/read
    for (r = 0; r < 12; r = r + 1) begin
      wr(r * 19 + 3);
      settle;
      rd_one;
      settle;
    end
    if (!empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] not empty at end"); end

    $display("PASS: [REQ_READ]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  initial begin
    #2000000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] timeout"); end
  end
endmodule

// ===== Requirement Group: REQ_CLOCK_DOMAIN_SYNC =====
module tb_REQ_CLOCK_DOMAIN_SYNC;
    reg __req_done = 1'b0;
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

  integer i, n;

  task wr(input [7:0] d);
    begin
      @(negedge wr_clk);
      wr_en = 1; wr_data = d;
      @(negedge wr_clk);
      wr_en = 0;
    end
  endtask

  task rd_chk(input [7:0] exp);
    begin
      @(negedge rd_clk);
      if (empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] empty during expected read"); end
      rd_en = 1;
      #1;
      if (rd_data !== exp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] rd_data %h exp %h", rd_data, exp); end
      @(negedge rd_clk);
      rd_en = 0;
    end
  endtask

  initial begin
    repeat (4) @(negedge wr_clk);
    wr_reset_n = 1; rd_reset_n = 1;
    repeat (6) @(negedge rd_clk);
    if (empty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] not empty after reset"); end
    if (full !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] full after reset"); end

    // write pointer pending, then aligned
    @(negedge wr_clk);
    wr_en = 1; wr_data = 8'hA5;
    @(negedge wr_clk);
    wr_en = 0;
    if (empty !== 1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] empty dropped before write ptr synced"); end
    n = 0;
    while (empty && n < 10) begin @(negedge rd_clk); n = n + 1; end
    if (empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write pointer never synced"); end
    if (n < 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] no sync latency"); end
    rd_chk(8'hA5);
    repeat (6) @(negedge wr_clk);
    repeat (6) @(negedge rd_clk);
    if (empty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] not empty after drain"); end

    // fill to full
    for (i = 0; i < 4; i = i + 1) wr(8'h10 + i);
    repeat (4) @(negedge wr_clk);
    if (full !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] not full after DP writes"); end

    // read pointer pending, then aligned
    repeat (6) @(negedge rd_clk);
    rd_chk(8'h10);
    if (full !== 1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] full dropped before read ptr synced"); end
    n = 0;
    while (full && n < 10) begin @(negedge wr_clk); n = n + 1; end
    if (full) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read pointer never synced"); end

    // drain rest in order
    for (i = 1; i < 4; i = i + 1) rd_chk(8'h10 + i);
    repeat (6) @(negedge rd_clk);
    if (empty !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] not empty at end"); end
    repeat (6) @(negedge wr_clk);
    if (full !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] full at end"); end

    $display("PASS: [REQ_CLOCK_DOMAIN_SYNC]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_POINTER_WRAPAROUND =====
module tb_REQ_POINTER_WRAPAROUND;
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
        if (head>=tail) begin if (!__req_done) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] empty low but model empty"); end
        if (rd_data!==q[head]) begin if (!__req_done) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] data mismatch got %0d exp %0d",rd_data,q[head]); end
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
    if (empty!==1) begin if (!__req_done) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] not empty after reset"); end
    if (full!==0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] full after reset"); end
    // fill, overflow attempt, drain, repeated to wrap
    for (r=0;r<6;r=r+1) begin
      nwrite(4);
      settle;
      if (full!==1) begin if (!__req_done) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] full not set round %0d",r); end
      if (empty!==0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] empty set when full"); end
      nwrite(1); // ignored
      nread(4);
      settle;
      if (empty!==1) begin if (!__req_done) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] empty not set round %0d",r); end
      if (full!==0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] full stuck round %0d",r); end
      if (head!==tail) begin if (!__req_done) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] count mismatch"); end
      nread(1); // underflow attempt
      // offset pointers
      nwrite(r%4+1); settle; nread(r%4+1); settle;
    end
    // partial occupancy with wrap
    for (r=0;r<10;r=r+1) begin
      nwrite(3); settle;
      if (full!==0 || empty!==0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] flags wrong at 3 entries"); end
      nread(2); settle;
      if (full!==0 || empty!==0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] flags wrong at 1 entry"); end
      nread(1); settle;
      if (empty!==1) begin if (!__req_done) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] empty expected"); end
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
            if (rd_data!==q[head]) begin if (!__req_done) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] stream mismatch got %0d exp %0d",rd_data,q[head]); end
            rd_en=1; head=head+1;
          end
        end
        @(negedge rd_clk); rd_en=0;
      end
    join
    settle;
    nread(10);
    settle;
    if (head!==tail) begin if (!__req_done) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] entries lost"); end
    if (empty!==1) begin if (!__req_done) $fatal(1,"FAIL: [REQ_POINTER_WRAPAROUND] final empty expected"); end
    $display("PASS: [REQ_POINTER_WRAPAROUND]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_INDEPENDENT_OPERATION =====
module tb_REQ_INDEPENDENT_OPERATION;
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

  reg [W-1:0] q [0:4095];
  integer qh = 0, qt = 0;
  integer nwr = 0, nrd = 0;
  reg mon_en = 0;

  // Scoreboard: sample at posedge (stimulus changes only at negedge)
  always @(posedge wr_clk) if (mon_en && wr_en && !full) begin
    q[qt] = wr_data; qt = qt + 1; nwr = nwr + 1;
  end
  always @(posedge rd_clk) if (mon_en && rd_en && !empty) begin
    if (qh >= qt)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] read from empty model"); end
    if (rd_data !== q[qh])
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] data mismatch exp %h got %h", q[qh], rd_data); end
    qh = qh + 1; nrd = nrd + 1;
  end

  // Legal write: only drive wr_en when not full
  task wr_one(input want);
    begin
      @(negedge wr_clk);
      wr_data = $random(seed);
      wr_en = want && !full;
    end
  endtask
  task rd_one(input want);
    begin
      @(negedge rd_clk);
      rd_en = want && !empty;
    end
  endtask

  integer i, seed, guard;

  initial begin
    seed = 7;
    #50;
    @(negedge wr_clk); wr_reset_n = 1;
    @(negedge rd_clk); rd_reset_n = 1;
    mon_en = 1;
    repeat (5) @(negedge rd_clk);

    // both disabled
    if (empty !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] not empty after reset"); end
    if (full !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] full after reset"); end
    repeat (10) @(negedge rd_clk);
    if (empty !== 1'b1 || full !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] flags changed while idle"); end
    if (nwr != 0 || nrd != 0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] activity while idle"); end

    // write only: write until full, legally
    guard = 0;
    while (full !== 1'b1 && guard < 50) begin
      wr_one(1); guard = guard + 1;
    end
    @(negedge wr_clk); wr_en = 0;
    repeat (2) @(negedge wr_clk);
    if (full !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] full not asserted"); end
    if (nwr != DP) begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] accepted %0d writes, expected %0d", nwr, DP); end
    repeat (6) @(negedge rd_clk);
    if (empty !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] empty still set after writes"); end
    if (nrd != 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] read during write-only"); end

    // read only: read until empty, legally
    guard = 0;
    while (empty !== 1'b1 && guard < 50) begin
      rd_one(1); guard = guard + 1;
    end
    @(negedge rd_clk); rd_en = 0;
    repeat (2) @(negedge rd_clk);
    if (nrd != DP) begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] read count %0d", nrd); end
    if (empty !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] empty not asserted after drain"); end
    repeat (6) @(negedge wr_clk);
    if (full !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] full stuck after drain"); end

    // both enabled, random, gated by flags
    fork
      begin
        for (i = 0; i < 400; i = i + 1) wr_one($random(seed));
        @(negedge wr_clk); wr_en = 0;
      end
      begin : rdproc
        integer j;
        for (j = 0; j < 400; j = j + 1) rd_one($random(seed));
        @(negedge rd_clk); rd_en = 0;
      end
    join

    // both enabled, continuous
    fork
      begin
        for (i = 0; i < 100; i = i + 1) wr_one(1);
        @(negedge wr_clk); wr_en = 0;
      end
      begin : rdproc2
        integer k;
        for (k = 0; k < 100; k = k + 1) rd_one(1);
        @(negedge rd_clk); rd_en = 0;
      end
    join

    // final drain
    repeat (4) @(negedge wr_clk);
    guard = 0;
    while (empty !== 1'b1 && guard < 50) begin
      rd_one(1); guard = guard + 1;
    end
    @(negedge rd_clk); rd_en = 0;
    repeat (2) @(negedge rd_clk);
    if (nwr != nrd) begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] write/read count mismatch %0d %0d", nwr, nrd); end
    if (empty !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] not empty at end"); end
    if (nwr < 50) begin if (!__req_done) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] too little traffic"); end

    $display("PASS: [REQ_INDEPENDENT_OPERATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module async_fifo_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_WRITE u_REQ_WRITE();
    tb_REQ_READ u_REQ_READ();
    tb_REQ_CLOCK_DOMAIN_SYNC u_REQ_CLOCK_DOMAIN_SYNC();
    tb_REQ_POINTER_WRAPAROUND u_REQ_POINTER_WRAPAROUND();
    tb_REQ_INDEPENDENT_OPERATION u_REQ_INDEPENDENT_OPERATION();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_WRITE.__req_done && u_REQ_READ.__req_done && u_REQ_CLOCK_DOMAIN_SYNC.__req_done && u_REQ_POINTER_WRAPAROUND.__req_done && u_REQ_INDEPENDENT_OPERATION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
