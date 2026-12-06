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

  // Monitors sample just before the clock edge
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

  task wcyc(input integer n);
    repeat (n) @(negedge wr_clk);
  endtask
  task rcyc(input integer n);
    repeat (n) @(negedge rd_clk);
  endtask

  integer i, seed;
  reg [W-1:0] cnt = 8'h10;

  initial begin
    seed = 7;
    #50;
    @(negedge wr_clk); wr_reset_n = 1;
    @(negedge rd_clk); rd_reset_n = 1;
    mon_en = 1;
    rcyc(5);

    // both disabled
    if (empty !== 1'b1) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] not empty after reset");
    if (full !== 1'b0) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] full after reset");
    rcyc(10);
    if (empty !== 1'b1 || full !== 1'b0)
      $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] flags changed while idle");

    // write only: overfill
    for (i = 0; i < DP + 4; i = i + 1) begin
      wr_data = cnt; cnt = cnt + 1; wr_en = 1; wcyc(1);
    end
    wr_en = 0; wcyc(2);
    if (full !== 1'b1) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] full not asserted");
    if (nwr != DP) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] accepted %0d writes, expected %0d", nwr, DP);
    rcyc(6);
    if (empty !== 1'b0) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] empty still set after writes");

    // read only: drain, extra reads
    rd_en = 1;
    rcyc(DP + 8);
    rd_en = 0;
    rcyc(1);
    if (nrd != DP) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] read count %0d", nrd);
    if (empty !== 1'b1) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] empty not asserted after drain");
    wcyc(6);
    if (full !== 1'b0) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] full stuck after drain");

    // both enabled, random
    for (i = 0; i < 600; i = i + 1) begin
      @(negedge wr_clk);
      wr_en = $random(seed); wr_data = $random(seed);
      fork
        begin end
      join
    end
    wr_en = 0;
    fork
      begin
        for (i = 0; i < 400; i = i + 1) begin
          @(negedge wr_clk);
          wr_en = $random(seed); wr_data = $random(seed);
        end
        wr_en = 0;
      end
      begin
        for (i = 0; i < 400; i = i + 1) begin
          @(negedge rd_clk);
          rd_en = $random(seed);
        end
        rd_en = 0;
      end
    join
    // final drain
    wcyc(4);
    rd_en = 1; rcyc(DP + 10); rd_en = 0; rcyc(2);
    if (nwr != nrd) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] write/read count mismatch %0d %0d", nwr, nrd);
    if (empty !== 1'b1) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] not empty at end");
    if (nwr < 50) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] too little traffic");

    $display("PASS: [REQ_INDEPENDENT_OPERATION]");
    $finish;
  end
endmodule
