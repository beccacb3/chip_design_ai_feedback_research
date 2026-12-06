`timescale 1ns/1ps
module tb;
  localparam W = 8;
  localparam DP = 4;
  reg wr_clk = 0, rd_clk = 0, wr_reset_n = 0, rd_reset_n = 0;
  reg wr_en = 0, rd_en = 0;
  reg [W-1:0] wr_data = 0;
  wire [W-1:0] rd_data;
  wire full, empty, afull, aempty;

  async_fifo dut(.wr_clk(wr_clk), .wr_reset_n(wr_reset_n), .wr_en(wr_en),
    .wr_data(wr_data), .full(full), .afull(afull), .rd_clk(rd_clk),
    .rd_reset_n(rd_reset_n), .rd_en(rd_en), .empty(empty),
    .aempty(aempty), .rd_data(rd_data));

  always #5 wr_clk = ~wr_clk;
  always #7 rd_clk = ~rd_clk;

  reg [W-1:0] q [0:63];
  integer head = 0, tail = 0;
  integer i;
  reg [W-1:0] got;

  task wr_one(input [W-1:0] d);
    begin
      @(negedge wr_clk);
      wr_data = d; wr_en = 1;
      @(negedge wr_clk);
      wr_en = 0;
    end
  endtask

  task rd_one;
    begin
      @(negedge rd_clk);
      if (empty) $fatal(1, "FAIL: [REQ_READ] unexpected empty");
      #1;
      got = rd_data;
      rd_en = 1;
      @(negedge rd_clk);
      rd_en = 0;
      if (got !== q[head])
        $fatal(1, "FAIL: [REQ_READ] data mismatch got %h exp %h", got, q[head]);
      head = head + 1;
    end
  endtask

  task settle;
    begin
      repeat (10) @(negedge wr_clk);
      repeat (10) @(negedge rd_clk);
    end
  endtask

  initial begin
    #53;
    wr_reset_n = 0; rd_reset_n = 0;
    repeat (4) @(negedge wr_clk);
    wr_reset_n = 1; rd_reset_n = 1;
    settle;
    if (empty !== 1) $fatal(1, "FAIL: [REQ_RESET] empty not set after reset");
    if (full !== 0) $fatal(1, "FAIL: [REQ_RESET] full set after reset");
    if (aempty !== 1) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty not set when empty");
    if (afull !== 0) $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull set when empty");

    // disabled write keeps empty
    @(negedge wr_clk); wr_data = 8'h55; wr_en = 0;
    settle;
    if (empty !== 1) $fatal(1, "FAIL: [REQ_WRITE] disabled write changed state");

    // single write
    q[tail] = 8'h00; tail = tail + 1;
    wr_one(8'h00);
    settle;
    if (empty !== 0) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not deasserted");
    rd_one;
    settle;
    if (empty !== 1) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not asserted");

    // fill to full
    for (i = 0; i < DP; i = i + 1) begin
      q[tail] = 8'hA0 + i; tail = tail + 1;
      wr_one(8'hA0 + i);
    end
    settle;
    if (full !== 1) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full not asserted");
    if (afull !== 1) $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull not asserted");
    if (empty !== 0) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty while full");
    if (aempty !== 0) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty while full");

    // write when full ignored
    wr_one(8'hEE);
    settle;

    // read one, full clears
    rd_one;
    settle;
    if (full !== 0) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full not deasserted");

    // drain remaining
    for (i = 1; i < DP; i = i + 1) rd_one;
    settle;
    if (empty !== 1) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] not empty after drain");
    if (full !== 0 || afull !== 0) $fatal(1, "FAIL: [REQ_FULL_FLAGS] stale full flags");

    // wraparound passes with concurrent ops
    for (i = 0; i < 20; i = i + 1) begin
      q[tail] = 8'h10 + i; tail = tail + 1;
      wr_one(8'h10 + i);
      settle;
      rd_one;
    end
    settle;
    if (empty !== 1) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] not empty after wrap");

    // wrap with fill/drain
    for (i = 0; i < 3; i = i + 1) begin
      q[tail] = 8'hC0 + i; tail = tail + 1;
      wr_one(8'hC0 + i);
    end
    settle;
    rd_one; rd_one; rd_one;
    settle;
    if (empty !== 1) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] count wrong");
    for (i = 0; i < DP; i = i + 1) begin
      q[tail] = 8'hD0 + i; tail = tail + 1;
      wr_one(8'hD0 + i);
    end
    settle;
    if (full !== 1) $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] full after wrap");
    for (i = 0; i < DP; i = i + 1) rd_one;
    settle;
    if (empty !== 1) $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] final not empty");

    // write-domain reset with data
    q[tail] = 8'h77; tail = tail + 1;
    wr_one(8'h77);
    settle;
    rd_one;
    settle;

    $display("ALL TESTS PASSED");
    $finish;
  end

  initial begin
    #2000000;
    $fatal(1, "FAIL: [REQ_INDEPENDENT_OPERATION] timeout");
  end
endmodule
