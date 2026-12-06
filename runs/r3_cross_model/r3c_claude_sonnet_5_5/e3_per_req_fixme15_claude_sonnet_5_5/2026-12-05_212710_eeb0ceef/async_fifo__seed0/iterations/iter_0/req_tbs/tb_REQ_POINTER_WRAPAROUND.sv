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
  integer i, r;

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

  initial begin
    #50;
    wr_reset_n = 1; rd_reset_n = 1;
    settle;
    if (empty !== 1'b1) fail("not empty after reset");
    if (full !== 1'b0) fail("full after reset");
    // fill/drain rounds with wraparound
    for (r = 0; r < 6; r = r + 1) begin
      for (i = 0; i < DP; i = i + 1) begin
        do_write;
        settle;
        if (empty !== 1'b0) fail("empty after write");
        if (i < DP-1 && full !== 1'b0) fail("early full");
      end
      if (full !== 1'b1) fail("not full after DP writes");
      if (afull !== 1'b1) fail("afull not set when full");
      for (i = 0; i < DP; i = i + 1) begin
        do_read;
        settle;
        if (full !== 1'b0) fail("full after read");
        if (i < DP-1 && empty !== 1'b0) fail("early empty");
      end
      if (empty !== 1'b1) fail("not empty after drain");
    end
    // interleaved: offset pointers by partial fill, then wrap
    for (r = 0; r < 20; r = r + 1) begin
      do_write; do_write;
      settle;
      if (empty) fail("empty with 2 entries");
      if (full) fail("full with 2 entries");
      do_read;
      settle;
      if (empty) fail("empty with 1 entry");
      do_read;
      settle;
      if (!empty) fail("not empty after interleaved drain");
    end
    // fill again after odd wrap
    for (i = 0; i < DP; i = i + 1) do_write;
    settle;
    if (!full) fail("not full after wrapped fill");
    for (i = 0; i < DP; i = i + 1) do_read;
    settle;
    if (!empty) fail("not empty after wrapped drain");
    $display("PASS: [REQ_POINTER_WRAPAROUND]");
    $finish;
  end
endmodule
