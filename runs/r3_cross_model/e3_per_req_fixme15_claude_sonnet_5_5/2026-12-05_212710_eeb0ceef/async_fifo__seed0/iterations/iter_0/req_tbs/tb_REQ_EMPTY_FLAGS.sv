module tb_REQ_EMPTY_FLAGS;
  reg wr_clk=0, rd_clk=0, wr_reset_n=0, rd_reset_n=0, wr_en=0, rd_en=0;
  reg [7:0] wr_data=0;
  wire [7:0] rd_data;
  wire full, empty, afull, aempty;

  async_fifo #(.W(8), .DP(8)) dut(
    .wr_clk(wr_clk), .wr_reset_n(wr_reset_n), .wr_en(wr_en), .wr_data(wr_data),
    .full(full), .afull(afull), .rd_clk(rd_clk), .rd_reset_n(rd_reset_n),
    .rd_en(rd_en), .empty(empty), .aempty(aempty), .rd_data(rd_data));

  always #5 wr_clk = ~wr_clk;
  always #7 rd_clk = ~rd_clk;

  integer i;

  task automatic wr_one(input [7:0] d);
    begin
      @(negedge wr_clk);
      wr_en = 1; wr_data = d;
      @(negedge wr_clk);
      wr_en = 0;
    end
  endtask

  task automatic rd_one;
    begin
      @(negedge rd_clk);
      rd_en = 1;
      @(negedge rd_clk);
      rd_en = 0;
    end
  endtask

  initial begin
    repeat (4) @(negedge wr_clk);
    wr_reset_n = 1; rd_reset_n = 1;
    repeat (6) @(negedge rd_clk);

    if (empty !== 1'b1) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not asserted after reset");
    if (aempty !== 1'b1) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty not asserted when empty");

    // write 6 entries -> empty deasserts, not almost empty
    for (i = 0; i < 6; i = i + 1) wr_one(8'h10 + i);
    repeat (10) @(negedge rd_clk);
    if (empty !== 1'b0) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not deasserted after writes");
    if (aempty !== 1'b0) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty not cleared with 6 entries");

    // drain, checking data
    for (i = 0; i < 6; i = i + 1) begin
      if (empty !== 1'b0) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty early during drain %0d", i);
      if (rd_data !== 8'h10 + i) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] data mismatch idx %0d got %h", i, rd_data);
      rd_one;
    end
    repeat (4) @(negedge rd_clk);
    if (empty !== 1'b1) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not reasserted after drain");
    if (aempty !== 1'b1) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty not asserted after drain");

    // single write/read cycle
    wr_one(8'hA5);
    repeat (10) @(negedge rd_clk);
    if (empty !== 1'b0) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not deasserted after single write");
    if (rd_data !== 8'hA5) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] single data mismatch");
    rd_one;
    repeat (4) @(negedge rd_clk);
    if (empty !== 1'b1) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not asserted after single read");

    $display("PASS: [REQ_EMPTY_FLAGS]");
    $finish;
  end
endmodule
