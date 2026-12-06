`timescale 1ns/1ps
module tb_REQ_POINTER_WRAPAROUND;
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
    $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] %0s", m);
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
    $finish;
  end

  initial begin
    #5000000;
    $fatal(1, "FAIL: [REQ_POINTER_WRAPAROUND] timeout");
  end
endmodule
