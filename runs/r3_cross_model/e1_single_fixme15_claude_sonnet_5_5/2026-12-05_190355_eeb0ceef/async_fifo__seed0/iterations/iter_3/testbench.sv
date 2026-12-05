`timescale 1ns/1ps
module tb;
  localparam W = 8;
  localparam DP = 4;
  reg wr_clk = 0, rd_clk = 0;
  reg wr_reset_n = 0, rd_reset_n = 0;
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

  reg [W-1:0] q [$];
  reg [W-1:0] exp;
  integer i, nw, nr;

  task fail(input [255:0] msg);
    $fatal(1, "FAIL: %0s", msg);
  endtask

  // Flags must be known; full and empty never both set
  task chk_flags(input [255:0] msg);
    if ((^{full, empty, afull, aempty}) === 1'bx) fail(msg);
    if (full === 1'b1 && empty === 1'b1) fail("full and empty together");
  endtask

  task wr_cycle(input en, input [W-1:0] d);
    reg g;
    @(negedge wr_clk);
    g = en && (full === 1'b0);
    wr_en = g; wr_data = d;
    if (g) q.push_back(d);
    @(posedge wr_clk);
    #1;
    wr_en = 0;
  endtask

  task rd_cycle(input en);
    reg g;
    @(negedge rd_clk);
    g = en && (empty === 1'b0);
    rd_en = g;
    if (g) begin
      if (q.size() == 0) fail("read non-empty with empty model");
      exp = q.pop_front();
      #1;
      if (rd_data !== exp) fail("rd_data mismatch");
    end
    @(posedge rd_clk);
    #1;
    rd_en = 0;
  endtask

  initial begin : main
    repeat (4) @(posedge wr_clk);
    @(negedge wr_clk); wr_reset_n = 1; rd_reset_n = 1;
    repeat (8) @(posedge rd_clk);
    @(negedge rd_clk);
    if (empty !== 1'b1) fail("empty after reset");
    if (full !== 1'b0) fail("full after reset");
    chk_flags("flags unknown after reset");

    rd_cycle(0);
    if (empty !== 1'b1) fail("empty while idle");

    // fill
    for (i = 0; i < DP; i = i + 1) begin
      wr_cycle(1, 8'hA0 + i);
      if (i == 0 && full !== 1'b0) fail("full too early");
    end
    wr_cycle(0, 0);
    if (full !== 1'b1) fail("full not set after DP writes");
    chk_flags("flags unknown when full");
    repeat (8) @(posedge rd_clk);
    @(negedge rd_clk);
    if (empty !== 1'b0) fail("empty still set after writes");
    if (q.size() != DP) fail("model size");
    chk_flags("flags bad when full, synced");

    // overflow attempt: raw write while full must not corrupt data
    @(negedge wr_clk);
    wr_en = 1; wr_data = 8'hEE;
    @(posedge wr_clk); #1; wr_en = 0;
    if (full !== 1'b1) fail("full dropped on overflow attempt");

    wr_cycle(0, 0);
    if (full !== 1'b1) fail("full dropped while idle");

    // drain
    for (i = 0; i < DP; i = i + 1) rd_cycle(1);
    rd_cycle(0);
    if (q.size() != 0) fail("model not drained");
    if (empty !== 1'b1) fail("empty not set after drain");
    repeat (8) @(posedge wr_clk);
    @(negedge wr_clk);
    if (full !== 1'b0) fail("full not cleared after drain");
    chk_flags("flags unknown after drain");

    // underflow attempt: raw read while empty
    @(negedge rd_clk);
    rd_en = 1;
    @(posedge rd_clk); #1; rd_en = 0;
    if (empty !== 1'b1) fail("empty dropped on underflow attempt");

    // second fill/drain for pointer wrap
    for (i = 0; i < DP; i = i + 1) wr_cycle(1, 8'h10 + i);
    wr_cycle(0, 0);
    repeat (8) @(posedge rd_clk);
    for (i = 0; i < DP; i = i + 1) rd_cycle(1);
    rd_cycle(0);
    repeat (8) @(posedge wr_clk);
    if (q.size() != 0) fail("model not drained 2");

    // random concurrent traffic with legal gating
    nw = 0; nr = 0;
    fork
      begin : wrp
        integer k;
        reg dw, g;
        for (k = 0; k < 400; k = k + 1) begin
          dw = ($urandom % 100) < 60;
          @(negedge wr_clk);
          g = dw && (full === 1'b0);
          wr_en = g; wr_data = $urandom;
          if (g) begin q.push_back(wr_data); nw = nw + 1; end
        end
        @(negedge wr_clk); wr_en = 0;
      end
      begin : rdp
        integer m;
        reg dr, g;
        for (m = 0; m < 400; m = m + 1) begin
          dr = ($urandom % 100) < 50;
          @(negedge rd_clk);
          g = dr && (empty === 1'b0);
          rd_en = g;
          if (g) begin
            if (q.size() == 0) fail("read with empty model");
            exp = q.pop_front();
            #1;
            if (rd_data !== exp) fail("random rd_data mismatch");
            nr = nr + 1;
          end
        end
        @(negedge rd_clk); rd_en = 0;
      end
    join
    if (nw < 20 || nr < 20) fail("too little traffic");

    repeat (8) @(posedge rd_clk);
    while (q.size() > 0) rd_cycle(1);
    rd_cycle(0);
    repeat (8) @(posedge rd_clk);
    @(negedge rd_clk);
    if (empty !== 1'b1) fail("empty at end");
    chk_flags("flags unknown at end");

    $display("ALL TESTS PASSED");
    $finish;
  end

  initial begin
    #2000000;
    $fatal(1, "FAIL: timeout");
  end
endmodule
