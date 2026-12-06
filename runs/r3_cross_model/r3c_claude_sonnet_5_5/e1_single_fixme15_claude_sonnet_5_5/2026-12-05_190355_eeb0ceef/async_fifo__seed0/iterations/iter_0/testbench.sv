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
  integer i, nw, nr, errs;
  reg do_wr, do_rd;

  task fail(input [255:0] msg);
    $fatal(1, "FAIL: %0s", msg);
  endtask

  // write one cycle; push to model if accepted
  task wr_cycle(input en, input [W-1:0] d);
    @(negedge wr_clk);
    wr_en = en; wr_data = d;
    if (en && !full) q.push_back(d);
    @(posedge wr_clk);
    #1;
  endtask

  task rd_cycle(input en);
    @(negedge rd_clk);
    rd_en = en;
    if (en && !empty) begin
      if (q.size() == 0) fail("read non-empty with empty model");
      exp = q.pop_front();
      #1;
      if (rd_data !== exp) fail("rd_data mismatch");
    end
    @(posedge rd_clk);
    #1;
  endtask

  initial begin
    repeat (4) @(posedge wr_clk);
    @(negedge wr_clk); wr_reset_n = 1; rd_reset_n = 1;
    repeat (5) @(posedge rd_clk);
    @(negedge rd_clk);
    if (empty !== 1'b1) fail("empty after reset");
    if (full !== 1'b0) fail("full after reset");
    if (aempty !== 1'b1) fail("aempty after reset");
    if (afull !== 1'b0) fail("afull after reset");

    // read while empty ignored
    rd_cycle(1);
    rd_cycle(0);
    if (empty !== 1'b1) fail("empty after empty read");

    // fill
    for (i = 0; i < DP; i = i + 1) wr_cycle(1, 8'hA0 + i);
    wr_cycle(0, 0);
    if (full !== 1'b1) fail("full not set after DP writes");
    if (afull !== 1'b1) fail("afull not set when full");
    repeat (6) @(posedge rd_clk);
    @(negedge rd_clk);
    if (empty !== 1'b0) fail("empty still set after writes");
    if (aempty !== 1'b0) fail("aempty still set when full");

    // overflow attempt
    wr_cycle(1, 8'hEE);
    wr_cycle(1, 8'hEF);
    wr_cycle(0, 0);
    if (full !== 1'b1) fail("full dropped on overflow");
    if (q.size() != DP) fail("model size");

    // drain
    for (i = 0; i < DP; i = i + 1) rd_cycle(1);
    rd_cycle(0);
    if (q.size() != 0) fail("model not drained");
    if (empty !== 1'b1) fail("empty not set after drain");
    if (aempty !== 1'b1) fail("aempty not set after drain");
    repeat (6) @(posedge wr_clk);
    @(negedge wr_clk);
    if (full !== 1'b0) fail("full not cleared after drain");
    if (afull !== 1'b0) fail("afull not cleared after drain");

    // second fill/drain for pointer wrap
    for (i = 0; i < DP; i = i + 1) wr_cycle(1, 8'h10 + i);
    wr_cycle(0, 0);
    repeat (6) @(posedge rd_clk);
    for (i = 0; i < DP; i = i + 1) rd_cycle(1);
    rd_cycle(0);
    repeat (6) @(posedge wr_clk);

    // concurrent random phase
    nw = 0; nr = 0;
    fork
      begin : wrp
        for (i = 0; i < 400; i = i + 1) begin
          do_wr = ($urandom % 100) < 60;
          @(negedge wr_clk);
          wr_en = do_wr; wr_data = $urandom;
          if (do_wr && !full) begin q.push_back(wr_data); nw = nw + 1; end
        end
        @(negedge wr_clk); wr_en = 0;
      end
      begin : rdp
        for (i = 0; i < 400; i = i + 1) begin
          do_rd = ($urandom % 100) < 50;
          @(negedge rd_clk);
          rd_en = do_rd;
          if (do_rd && !empty) begin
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

    // drain rest
    repeat (6) @(posedge rd_clk);
    while (q.size() > 0) rd_cycle(1);
    rd_cycle(0);
    repeat (4) @(posedge rd_clk);
    @(negedge rd_clk);
    if (empty !== 1'b1) fail("empty at end");

    $display("ALL TESTS PASSED");
    $finish;
  end

  initial begin
    #2000000;
    $fatal(1, "FAIL: timeout");
  end
endmodule
