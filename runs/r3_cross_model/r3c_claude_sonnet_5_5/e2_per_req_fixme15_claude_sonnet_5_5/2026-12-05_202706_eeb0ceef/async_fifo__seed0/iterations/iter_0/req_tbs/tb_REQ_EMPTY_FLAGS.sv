module tb_REQ_EMPTY_FLAGS;
  reg wr_clk=0, rd_clk=0, wr_reset_n=0, rd_reset_n=0, wr_en=0, rd_en=0;
  reg [7:0] wr_data=0;
  wire [7:0] rd_data;
  wire full, empty, afull, aempty;
  integer i;

  async_fifo dut(.wr_clk(wr_clk), .wr_reset_n(wr_reset_n), .wr_en(wr_en), .wr_data(wr_data),
    .full(full), .afull(afull), .rd_clk(rd_clk), .rd_reset_n(rd_reset_n), .rd_en(rd_en),
    .empty(empty), .aempty(aempty), .rd_data(rd_data));

  always #5 wr_clk = ~wr_clk;
  always #7 rd_clk = ~rd_clk;

  task wr(input [7:0] d);
    begin
      @(negedge wr_clk);
      wr_en = 1; wr_data = d;
      @(negedge wr_clk);
      wr_en = 0;
    end
  endtask

  task rd;
    begin
      @(negedge rd_clk);
      rd_en = 1;
      @(negedge rd_clk);
      rd_en = 0;
    end
  endtask

  initial begin
    #50;
    wr_reset_n = 1; rd_reset_n = 1;
    repeat (5) @(negedge rd_clk);
    if (empty !== 1'b1) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not asserted after reset");
    if (aempty !== 1'b1) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty not asserted when empty");

    wr(8'hA5);
    repeat (6) @(negedge rd_clk);
    if (empty !== 1'b0) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not deasserted after write");

    for (i = 1; i < 4; i = i + 1) wr(8'hA5 + i);
    repeat (6) @(negedge rd_clk);
    if (empty !== 1'b0) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty set with data");
    if (aempty !== 1'b0) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty still set with 4 entries");

    @(negedge rd_clk);
    if (rd_data !== 8'hA5) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] first read data mismatch");

    for (i = 0; i < 4; i = i + 1) rd;
    repeat (6) @(negedge rd_clk);
    if (empty !== 1'b1) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not reasserted after draining");
    if (aempty !== 1'b1) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty not reasserted after draining");

    wr(8'h11);
    repeat (6) @(negedge rd_clk);
    if (empty !== 1'b0) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not cleared on second write");

    $display("PASS: [REQ_EMPTY_FLAGS]");
    $finish;
  end
endmodule
