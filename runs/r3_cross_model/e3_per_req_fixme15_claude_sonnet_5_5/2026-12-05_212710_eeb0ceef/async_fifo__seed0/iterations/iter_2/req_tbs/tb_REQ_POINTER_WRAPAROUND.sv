`timescale 1ns/1ps
module tb_REQ_POINTER_WRAPAROUND;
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
      $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] %0s", msg);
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
    $finish;
  end
endmodule
