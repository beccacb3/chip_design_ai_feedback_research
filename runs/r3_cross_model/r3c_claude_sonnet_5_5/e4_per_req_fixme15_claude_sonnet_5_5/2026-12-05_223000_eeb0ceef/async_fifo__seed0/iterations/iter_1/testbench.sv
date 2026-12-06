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

  always #5 wr_clk=~wr_clk;
  always #7 rd_clk=~rd_clk;

  task automatic chk(input c, input [255:0] m);
    if (!c) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %0s", m); end
  endtask

  task automatic chk_known(input [255:0] m);
    chk((^{aempty, afull}) !== 1'bx, m);
  endtask

  task automatic wr(input [7:0] d);
    @(negedge wr_clk); wr_en=1; wr_data=d;
    @(negedge wr_clk); wr_en=0;
  endtask

  task automatic rd(input [7:0] exp);
    @(negedge rd_clk);
    chk(empty===1'b0, "empty during read");
    chk(rd_data===exp, "read data mismatch");
    rd_en=1;
    @(negedge rd_clk); rd_en=0;
  endtask

  task automatic fill4;
    integer i;
    for (i=0;i<4;i=i+1) wr(8'h10+i);
  endtask

  task automatic settle;
    repeat(10) @(posedge rd_clk);
    repeat(10) @(posedge wr_clk);
  endtask

  task automatic check_working;
    integer i;
    for (i=0;i<4;i=i+1) wr(8'hA0+i);
    settle;
    chk(full===1'b1, "full after refill");
    for (i=0;i<4;i=i+1) rd(8'hA0+i);
    settle;
    chk(empty===1'b1, "empty after drain");
    chk(full===1'b0, "full after drain");
  endtask

  initial begin
    // initial reset of both
    repeat(4) @(posedge wr_clk);
    #1;
    chk(empty===1'b1, "empty in reset");
    chk(full===1'b0, "full in reset");
    @(negedge wr_clk); wr_reset_n=1; rd_reset_n=1;
    settle;
    chk(empty===1'b1, "empty after release");
    chk(full===1'b0, "full after release");
    chk_known("aempty/afull unknown after release");
    // both_released: basic operation
    wr(8'h55); settle; chk(empty===1'b0, "not empty after write");
    rd(8'h55); settle; chk(empty===1'b1, "empty after read");

    // write_reset: fill, reset write domain only
    fill4; settle;
    chk(full===1'b1, "full after fill");
    @(negedge wr_clk); wr_reset_n=0;
    repeat(3) @(posedge wr_clk);
    #1;
    chk(full===1'b0, "full cleared by write reset");
    chk(afull===1'b0 || afull===1'b1, "afull unknown in write reset");
    @(negedge wr_clk); wr_reset_n=1;
    // reset read domain to resync pointers
    @(negedge rd_clk); rd_reset_n=0;
    repeat(3) @(posedge rd_clk);
    #1;
    chk(empty===1'b1, "empty by read reset");
    @(negedge rd_clk); rd_reset_n=1;
    settle;
    chk(empty===1'b1, "empty after both released");
    chk(full===1'b0, "full after both released");
    chk_known("aempty/afull unknown after write_reset");
    check_working;

    // read_reset: put data, reset read domain, then resync write domain
    wr(8'h33); wr(8'h34); settle;
    chk(empty===1'b0, "not empty before read reset");
    @(negedge rd_clk); rd_reset_n=0;
    repeat(3) @(posedge rd_clk);
    #1;
    chk(empty===1'b1, "empty in read reset");
    @(negedge wr_clk); wr_reset_n=0;
    repeat(3) @(posedge wr_clk);
    @(negedge wr_clk); wr_reset_n=1;
    @(negedge rd_clk); rd_reset_n=1;
    settle;
    chk(empty===1'b1, "empty after resync");
    chk(full===1'b0, "full after resync");
    chk_known("aempty/afull unknown after read_reset");
    check_working;

    // reset both while full
    fill4; settle;
    @(negedge wr_clk); wr_reset_n=0; rd_reset_n=0;
    repeat(4) @(posedge wr_clk);
    repeat(2) @(posedge rd_clk);
    #1;
    chk(empty===1'b1 && full===1'b0, "flags in dual reset");
    @(negedge wr_clk); wr_reset_n=1; rd_reset_n=1;
    settle;
    chk(empty===1'b1 && full===1'b0, "flags after dual release");
    check_working;

    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_WRITE =====
module tb_REQ_WRITE;
    reg __req_done = 1'b0;
  localparam W = 8;
  localparam DP = 4;
  reg wr_clk = 0, rd_clk = 0, wr_reset_n = 0, rd_reset_n = 0, wr_en = 0, rd_en = 0;
  reg [W-1:0] wr_data = 0;
  wire [W-1:0] rd_data;
  wire full, empty, afull, aempty;

  async_fifo dut (.wr_clk(wr_clk), .wr_reset_n(wr_reset_n), .wr_en(wr_en), .wr_data(wr_data),
                  .full(full), .afull(afull), .rd_clk(rd_clk), .rd_reset_n(rd_reset_n),
                  .rd_en(rd_en), .empty(empty), .aempty(aempty), .rd_data(rd_data));

  always #5 wr_clk = ~wr_clk;
  always #7 rd_clk = ~rd_clk;

  task automatic wr(input [W-1:0] d, input en);
    begin
      @(negedge wr_clk);
      wr_en = en; wr_data = d;
      @(negedge wr_clk);
      wr_en = 0; wr_data = 8'hEE;
    end
  endtask

  task automatic wait_nonempty;
    integer i;
    begin
      i = 0;
      while (empty && i < 50) begin @(negedge rd_clk); i = i + 1; end
      if (empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO stayed empty after write"); end
    end
  endtask

  task automatic rd(input [W-1:0] exp);
    begin
      wait_nonempty;
      @(negedge rd_clk);
      #1;
      if (rd_data !== exp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] read data %h expected %h", rd_data, exp); end
      rd_en = 1;
      @(negedge rd_clk);
      rd_en = 0;
    end
  endtask

  task automatic expect_empty;
    begin
      repeat (8) @(negedge rd_clk);
      if (!empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] FIFO not empty"); end
    end
  endtask

  integer k;
  initial begin
    repeat (4) @(negedge wr_clk);
    wr_reset_n = 1; rd_reset_n = 1;
    repeat (4) @(negedge wr_clk);
    expect_empty;

    // write_disabled on empty FIFO
    wr(8'hA5, 0);
    wr(8'h5A, 0);
    expect_empty;

    // write_nonzero
    wr(8'h3C, 1);
    rd(8'h3C);
    expect_empty;

    // write_zero
    wr(8'h00, 1);
    rd(8'h00);
    expect_empty;

    // disabled write between enabled writes must not advance the pointer
    wr(8'h11, 1);
    wr(8'h99, 0);
    wr(8'h22, 1);
    rd(8'h11);
    rd(8'h22);
    expect_empty;

    // write_last_address: fill to DP entries, check full
    for (k = 0; k < DP; k = k + 1) wr(8'h40 + k, 1);
    repeat (8) @(negedge wr_clk);
    if (!full) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] full not set after DP writes"); end
    for (k = 0; k < DP; k = k + 1) rd(8'h40 + k);
    expect_empty;
    repeat (8) @(negedge wr_clk);
    if (full) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] full still set after drain"); end

    // post-wrap writes
    for (k = 0; k < DP; k = k + 1) wr(8'h80 + k, 1);
    for (k = 0; k < DP; k = k + 1) rd(8'h80 + k);
    expect_empty;

    $display("PASS: [REQ_WRITE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  initial begin
    #200000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE] timeout"); end
  end
endmodule

// ===== Requirement Group: REQ_READ =====
module tb_REQ_READ;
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

  reg [7:0] q [0:63];
  integer head=0, tail=0;
  integer i, n, k;

  task err(input [255:0] m);
    begin begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] %0s", m); end end
  endtask

  // write one word, only when not full (legal)
  task wr(input [7:0] d);
    begin
      @(negedge wr_clk);
      if (full) err("unexpected full on write");
      wr_data = d; wr_en = 1;
      q[tail%64] = d; tail = tail+1;
      @(negedge wr_clk);
      wr_en = 0;
    end
  endtask

  task wait_rd(input integer c);
    begin repeat(c) @(posedge rd_clk); end
  endtask

  // wait (bounded) until empty low, sampled after negedge
  task wait_nonempty;
    begin
      k = 0;
      @(negedge rd_clk); #1;
      while (empty && k < 50) begin
        @(negedge rd_clk); #1; k = k+1;
      end
      if (empty) err("empty never deasserted with data stored");
    end
  endtask

  // legal enabled read with check; exactly one rd_clk posedge
  task rd_chk;
    begin
      wait_nonempty;
      if (rd_data !== q[head%64]) begin
        $display("exp %h got %h", q[head%64], rd_data);
        err("read data mismatch");
      end
      rd_en = 1;
      @(negedge rd_clk);
      rd_en = 0;
      head = head+1;
    end
  endtask

  task check_empty;
    begin
      wait_rd(6); @(negedge rd_clk); #1;
      if (!empty) err("not empty after drain");
    end
  endtask

  task fill_drain;
    begin
      for (i=0;i<4;i=i+1) wr(8'h10+i*3+n);
      wait_rd(6);
      @(negedge rd_clk); #1;
      if (empty) err("empty after writes");
      repeat(4) @(posedge wr_clk);
      #1;
      if (!full) err("not full after 4 writes");
      for (i=0;i<4;i=i+1) rd_chk;
      check_empty;
    end
  endtask

  initial begin
    #40; wr_reset_n=1; rd_reset_n=1;
    repeat(6) @(posedge rd_clk);
    @(negedge rd_clk); #1;
    if (!empty) err("empty not set after reset");

    // read_zero / nonzero / enabled
    wr(8'h00); wr(8'hA5); wr(8'hFF);
    wait_rd(6);
    rd_chk; rd_chk; rd_chk;
    check_empty;

    // read_disabled: data and flags stable, nothing consumed
    wr(8'h5A); wr(8'h3C);
    wait_nonempty;
    for (n=0;n<5;n=n+1) begin
      @(negedge rd_clk); #1;
      if (rd_en) err("rd_en unexpectedly high");
      if (rd_data !== q[head%64]) err("data changed while rd_en low");
      if (empty) err("empty changed while rd_en low");
    end
    rd_chk; rd_chk;
    check_empty;

    // last address / wrap, multiple rounds
    for (n=0;n<4;n=n+1) fill_drain;

    // post-wrap single writes
    wr(8'h77); rd_chk;
    check_empty;
    wr(8'h00); rd_chk;
    check_empty;

    $display("PASS: [REQ_READ]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  initial begin #400000; begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ] timeout"); end end
endmodule

// ===== Requirement Group: REQ_EMPTY_FLAGS =====
module tb_REQ_EMPTY_FLAGS;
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

  integer i, k;
  reg ae_hi_when_empty;  // aempty observed high while FIFO empty

  task fail(input [255:0] m);
    begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] %0s", m); end
    end
  endtask

  task chk_known;
    begin
      if (^{empty, aempty} === 1'bx) fail("empty/aempty unknown");
    end
  endtask

  task wr(input [7:0] d);
    begin
      @(negedge wr_clk);
      wr_en = 1; wr_data = d;
      @(negedge wr_clk);
      wr_en = 0;
    end
  endtask

  task wait_nonempty;
    begin
      k = 0;
      while (empty !== 1'b0 && k < 30) begin
        @(negedge rd_clk);
        k = k + 1;
      end
      if (empty !== 1'b0) fail("empty not deasserted after write");
    end
  endtask

  task wait_empty;
    begin
      k = 0;
      while (empty !== 1'b1 && k < 30) begin
        @(negedge rd_clk);
        k = k + 1;
      end
      if (empty !== 1'b1) fail("empty not asserted after drain");
    end
  endtask

  task rd_check(input [7:0] d);
    begin
      @(negedge rd_clk);
      if (empty !== 1'b0) fail("unexpected empty during drain");
      if (rd_data !== d) fail("rd_data mismatch");
      rd_en = 1;
      @(negedge rd_clk);
      rd_en = 0;
    end
  endtask

  task round(input [7:0] base);
    begin
      wr(base);
      wait_nonempty;
      wr(base+1);
      wr(base+2);
      wr(base+3);
      repeat (10) @(negedge rd_clk);
      chk_known;
      if (empty !== 1'b0) fail("empty with 4 entries");
      // not almost empty when FIFO holds plenty of data
      if (aempty !== 1'b0) fail("aempty still set with 4 entries");
      for (i = 0; i < 4; i = i + 1) rd_check(base + i);
      wait_empty;
      repeat (4) @(negedge rd_clk);
      chk_known;
      if (empty !== 1'b1) fail("empty not asserted after drain");
      // almost-empty must be set again if it was set at empty after reset
      if (ae_hi_when_empty && aempty !== 1'b1)
        fail("aempty not asserted after drain");
    end
  endtask

  initial begin
    repeat (4) @(negedge wr_clk);
    wr_reset_n = 1; rd_reset_n = 1;
    repeat (6) @(negedge rd_clk);
    chk_known;
    if (empty !== 1'b1) fail("empty not asserted after reset");
    ae_hi_when_empty = (aempty === 1'b1);
    round(8'h10);
    round(8'hA0);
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

  async_fifo dut(.wr_clk(wr_clk),.wr_reset_n(wr_reset_n),.wr_en(wr_en),
    .wr_data(wr_data),.full(full),.afull(afull),.rd_clk(rd_clk),
    .rd_reset_n(rd_reset_n),.rd_en(rd_en),.empty(empty),.aempty(aempty),
    .rd_data(rd_data));

  always #5 wr_clk = ~wr_clk;
  always #7 rd_clk = ~rd_clk;

  integer i, n;

  task wr(input [7:0] d);
    begin
      @(negedge wr_clk); wr_en=1; wr_data=d;
      @(negedge wr_clk); wr_en=0;
    end
  endtask

  task rd(input [7:0] exp);
    begin
      @(negedge rd_clk);
      if (empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] unexpected empty on read"); end
      if (rd_data !== exp) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] data mismatch"); end
      rd_en=1;
      @(negedge rd_clk); rd_en=0;
    end
  endtask

  initial begin
    repeat(3) @(negedge wr_clk);
    wr_reset_n=1; rd_reset_n=1;
    repeat(4) @(negedge rd_clk);
    if (empty !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] not empty after reset"); end
    if (full !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] full after reset"); end

    // write pointer pending then aligned
    wr(8'hA1);
    n=0;
    while (empty && n<10) begin @(negedge rd_clk); n=n+1; end
    if (empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write pointer never aligned to read domain"); end
    rd(8'hA1);
    repeat(6) @(negedge rd_clk);
    if (!empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] not empty after drain"); end

    // fill FIFO
    for (i=0;i<4;i=i+1) begin
      if (full) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] early full"); end
      wr(8'h10+i);
    end
    repeat(2) @(negedge wr_clk);
    if (!full) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] full not asserted"); end

    // read pointer pending then aligned
    n=0;
    while (empty && n<10) begin @(negedge rd_clk); n=n+1; end
    if (empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] write ptr not seen when full"); end
    rd(8'h10);
    n=0;
    while (full && n<10) begin @(negedge wr_clk); n=n+1; end
    if (full) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] read pointer never aligned to write domain"); end

    for (i=1;i<4;i=i+1) rd(8'h10+i);
    repeat(8) @(negedge wr_clk);
    if (full) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] full stuck after drain"); end
    repeat(6) @(negedge rd_clk);
    if (!empty) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DOMAIN_SYNC] empty not asserted at end"); end

    $display("PASS: [REQ_CLOCK_DOMAIN_SYNC]");
    begin __req_done = 1'b1; wait (!__req_done); end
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

  async_fifo #(.W(W), .DP(DP)) dut (
    .wr_clk(wr_clk), .wr_reset_n(wr_reset_n), .wr_en(wr_en), .wr_data(wr_data),
    .full(full), .afull(afull), .rd_clk(rd_clk), .rd_reset_n(rd_reset_n),
    .rd_en(rd_en), .empty(empty), .aempty(aempty), .rd_data(rd_data));

  always #5 wr_clk = ~wr_clk;
  always #7 rd_clk = ~rd_clk;

  reg [W-1:0] q [0:4095];
  integer qh = 0, qt = 0;
  reg [W-1:0] next_val = 1;
  integer i, cyc, nw, nr, seed;
  reg [W-1:0] exp;

  task automatic fail(input [255:0] m);
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] %0s", m); end
  endtask

  // one write attempt on wr_clk
  task automatic wr_one;
    @(negedge wr_clk);
    if (!full) begin
      wr_data = next_val; wr_en = 1;
      q[qt] = next_val; qt = qt + 1; next_val = next_val + 1;
    end
    @(posedge wr_clk); #1 wr_en = 0;
  endtask

  // one read attempt on rd_clk with check
  task automatic rd_one;
    @(negedge rd_clk);
    if (!empty) begin
      rd_en = 1;
      #1;
      exp = q[qh];
      if (rd_data !== exp) fail("rd_data mismatch");
      qh = qh + 1;
      @(posedge rd_clk); #1 rd_en = 0;
    end else begin
      rd_en = 0;
      @(posedge rd_clk);
    end
  endtask

  initial begin
    seed = 7;
    repeat (4) @(posedge wr_clk);
    wr_reset_n = 1; rd_reset_n = 1;
    repeat (6) @(posedge rd_clk);
    #1;
    if (empty !== 1'b1) fail("empty not set after reset");
    if (full !== 1'b0) fail("full set after reset");

    for (cyc = 0; cyc < 6; cyc = cyc + 1) begin
      nw = 0;
      for (i = 0; i < DP + 4; i = i + 1) begin
        @(negedge wr_clk);
        if (!full) begin
          wr_data = next_val; wr_en = 1;
          q[qt] = next_val; qt = qt + 1; next_val = next_val + 1;
          nw = nw + 1;
        end
        @(posedge wr_clk); #1 wr_en = 0;
      end
      if (nw != DP) fail("write count before full != DP");
      if (full !== 1'b1) fail("full not asserted");
      repeat (6) @(posedge rd_clk);
      if (empty !== 1'b0) fail("empty not deasserted after writes");
      nr = 0;
      for (i = 0; i < DP + 8; i = i + 1) begin
        @(negedge rd_clk);
        if (!empty) begin
          rd_en = 1; #1;
          exp = q[qh];
          if (rd_data !== exp) fail("rd_data mismatch in drain");
          qh = qh + 1; nr = nr + 1;
          @(posedge rd_clk); #1 rd_en = 0;
        end else begin
          rd_en = 0; @(posedge rd_clk);
        end
      end
      if (nr != DP) fail("read count before empty != DP");
      if (empty !== 1'b1) fail("empty not asserted after drain");
      repeat (6) @(posedge wr_clk);
      if (full !== 1'b0) fail("full not cleared after drain");
    end

    // concurrent streaming across many wraps
    fork
      begin : wthr
        for (i = 0; i < 400; i = i + 1) begin
          if ($random(seed) & 1) wr_one; else @(posedge wr_clk);
        end
      end
      begin : rthr
        for (i = 0; i < 700; i = i + 1) begin
          if ($random(seed) & 1) rd_one; else @(posedge rd_clk);
        end
      end
    join
    // drain remainder
    repeat (6) @(posedge rd_clk);
    for (i = 0; i < 40; i = i + 1) rd_one;
    if (qh != qt) fail("items lost in streaming");
    if (empty !== 1'b1) fail("not empty at end");

    $display("PASS: [REQ_POINTER_WRAPAROUND]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

  initial begin
    #5000000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] timeout"); end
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

  reg [7:0] q [0:1023];
  integer head=0, tail=0, i, n;
  reg [7:0] cnt=0;
  reg want_wr=0, want_rd=0;
  reg [7:0] exp_d;

  // Watchdog
  initial begin #200000; begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] timeout"); end end

  // Stimulus is gated by flags at negedge, so every asserted enable is legal.
  // Scoreboard: write recorded at posedge when wr_en asserted (flags stable since negedge).
  always @(posedge wr_clk) if (wr_reset_n && wr_en) begin
    q[tail%1024] = wr_data; tail = tail+1;
  end
  always @(posedge rd_clk) if (rd_reset_n && rd_en) begin
    if (head >= tail) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] read from empty model"); end
    exp_d = q[head%1024];
    if (rd_data !== exp_d)
      begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] data mismatch got %h exp %h", rd_data, exp_d); end
    head = head+1;
  end

  // Drive gated enables at negedges
  always @(negedge wr_clk) begin
    if (want_wr && !full && wr_reset_n) begin
      wr_en = 1; wr_data = cnt; cnt = cnt+1;
    end else wr_en = 0;
  end
  always @(negedge rd_clk) begin
    if (want_rd && !empty && rd_reset_n) rd_en = 1; else rd_en = 0;
  end

  task settle; begin repeat(8) @(negedge wr_clk); repeat(8) @(negedge rd_clk); end endtask

  initial begin
    repeat(3) @(negedge wr_clk);
    wr_reset_n = 1; rd_reset_n = 1;
    settle;
    // both_disabled
    if (empty !== 1) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] not empty after reset"); end
    if (full !== 0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] full after reset"); end
    repeat(10) @(negedge wr_clk);
    settle;
    if (empty !== 1 || full !== 0 || tail != 0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] idle flags changed"); end
    // write_only
    want_wr = 1;
    repeat(12) @(negedge wr_clk);
    want_wr = 0;
    @(negedge wr_clk);
    settle;
    n = tail - head;
    if (full !== 1) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] full not asserted"); end
    if (n < 1 || n > 4) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] bad accepted count"); end
    if (empty !== 0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] empty while data present"); end
    // both_disabled while full
    repeat(10) @(negedge wr_clk);
    settle;
    if (full !== 1 || (tail-head) != n) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] full changed idle"); end
    // read_only
    want_rd = 1;
    repeat(12) @(negedge rd_clk);
    want_rd = 0;
    @(negedge rd_clk);
    settle;
    if (head != tail) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] not all data read"); end
    if (empty !== 1) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] empty not asserted"); end
    if (full !== 0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] full stuck"); end
    // both_enabled random
    fork
      begin : w
        integer a;
        for (a=0;a<300;a=a+1) begin
          @(posedge wr_clk); #1 want_wr = $random;
        end
        want_wr = 0;
      end
      begin : r
        integer b;
        for (b=0;b<300;b=b+1) begin
          @(posedge rd_clk); #1 want_rd = $random;
        end
        want_rd = 0;
      end
    join
    settle;
    // both enabled continuously
    want_wr = 1; want_rd = 1;
    repeat(100) @(negedge wr_clk);
    want_wr = 0;
    settle;
    // drain
    want_rd = 1;
    repeat(10) @(negedge rd_clk);
    want_rd = 0;
    @(negedge rd_clk);
    settle;
    if (head != tail) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] data lost"); end
    if (empty !== 1) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] not empty at end"); end
    if (tail < 20) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INDEPENDENT_OPERATION] too few transfers"); end
    $display("PASS: [REQ_INDEPENDENT_OPERATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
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
