`timescale 1ns/1ps
module tb_REQ_INDEPENDENT_OPERATION;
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
      $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] read from empty model");
    if (rd_data !== q[qh])
      $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] data mismatch exp %h got %h", q[qh], rd_data);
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
    if (empty !== 1'b1) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] not empty after reset");
    if (full !== 1'b0) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] full after reset");
    repeat (10) @(negedge rd_clk);
    if (empty !== 1'b1 || full !== 1'b0)
      $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] flags changed while idle");
    if (nwr != 0 || nrd != 0)
      $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] activity while idle");

    // write only: write until full, legally
    guard = 0;
    while (full !== 1'b1 && guard < 50) begin
      wr_one(1); guard = guard + 1;
    end
    @(negedge wr_clk); wr_en = 0;
    repeat (2) @(negedge wr_clk);
    if (full !== 1'b1) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] full not asserted");
    if (nwr != DP) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] accepted %0d writes, expected %0d", nwr, DP);
    repeat (6) @(negedge rd_clk);
    if (empty !== 1'b0) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] empty still set after writes");
    if (nrd != 0) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] read during write-only");

    // read only: read until empty, legally
    guard = 0;
    while (empty !== 1'b1 && guard < 50) begin
      rd_one(1); guard = guard + 1;
    end
    @(negedge rd_clk); rd_en = 0;
    repeat (2) @(negedge rd_clk);
    if (nrd != DP) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] read count %0d", nrd);
    if (empty !== 1'b1) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] empty not asserted after drain");
    repeat (6) @(negedge wr_clk);
    if (full !== 1'b0) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] full stuck after drain");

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
    if (nwr != nrd) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] write/read count mismatch %0d %0d", nwr, nrd);
    if (empty !== 1'b1) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] not empty at end");
    if (nwr < 50) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] too little traffic");

    $display("PASS: [REQ_INDEPENDENT_OPERATION]");
    $finish;
  end
endmodule
