`timescale 1ns/1ps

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

// ===== Combined Top-Level Runner =====
module async_fifo_combined_tb;
    tb_REQ_WRITE u_REQ_WRITE();
    tb_REQ_CLOCK_DOMAIN_SYNC u_REQ_CLOCK_DOMAIN_SYNC();
    tb_REQ_POINTER_WRAPAROUND u_REQ_POINTER_WRAPAROUND();

    initial begin
        wait (u_REQ_WRITE.__req_done && u_REQ_CLOCK_DOMAIN_SYNC.__req_done && u_REQ_POINTER_WRAPAROUND.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
