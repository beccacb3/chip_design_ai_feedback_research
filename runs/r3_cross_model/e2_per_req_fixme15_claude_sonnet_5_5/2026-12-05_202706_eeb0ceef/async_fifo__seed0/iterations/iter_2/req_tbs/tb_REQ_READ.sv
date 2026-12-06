`timescale 1ns/1ps
module tb_REQ_READ;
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
      if (empty) $fatal(1, "FAIL: [REQ_READ] unexpected empty");
      if (rd_data !== q[head])
        $fatal(1, "FAIL: [REQ_READ] data mismatch got %h exp %h", rd_data, q[head]);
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
      if (!empty) $fatal(1, "FAIL: [REQ_READ] not empty after drain");
    end
  endtask

  initial begin
    repeat (4) @(negedge wr_clk);
    wr_reset_n = 1; rd_reset_n = 1;
    repeat (4) @(negedge wr_clk);
    settle;
    if (!empty) $fatal(1, "FAIL: [REQ_READ] not empty after reset");

    // read disabled on empty: no pop
    rd_en = 0;
    repeat (3) @(negedge rd_clk);
    if (!empty) $fatal(1, "FAIL: [REQ_READ] empty deasserted without write");

    // zero and nonzero data
    wr(8'h00); wr(8'hA5); wr(8'hFF);
    settle;
    if (empty) $fatal(1, "FAIL: [REQ_READ] empty stuck after write");

    // read disabled: head holds
    for (i = 0; i < 5; i = i + 1) begin
      @(negedge rd_clk);
      if (empty) $fatal(1, "FAIL: [REQ_READ] empty changed with rd_en=0");
      if (rd_data !== q[head])
        $fatal(1, "FAIL: [REQ_READ] head changed with rd_en=0");
    end
    drain;

    // wrap rounds, fill to depth then drain
    for (r = 0; r < 5; r = r + 1) begin
      for (i = 0; i < DP; i = i + 1) wr((r * 37 + i * 11 + 1) & 8'hFF);
      settle;
      if (empty) $fatal(1, "FAIL: [REQ_READ] empty after fill");
      drain;
    end

    // interleaved write/read
    for (r = 0; r < 12; r = r + 1) begin
      wr(r * 19 + 3);
      settle;
      rd_one;
      settle;
    end
    if (!empty) $fatal(1, "FAIL: [REQ_READ] not empty at end");

    $display("PASS: [REQ_READ]");
    $finish;
  end

  initial begin
    #2000000;
    $fatal(1, "FAIL: [REQ_READ] timeout");
  end
endmodule
