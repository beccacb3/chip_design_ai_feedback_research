module tb_REQ_FULL_FLAGS;
  localparam DPT = 4;
  reg wr_clk = 0, rd_clk = 0, wr_reset_n = 0, rd_reset_n = 0, wr_en = 0, rd_en = 0;
  reg [7:0] wr_data = 0;
  wire [7:0] rd_data;
  wire full, empty, afull, aempty;

  async_fifo dut(.wr_clk(wr_clk), .wr_reset_n(wr_reset_n), .wr_en(wr_en), .wr_data(wr_data),
                 .full(full), .afull(afull), .rd_clk(rd_clk), .rd_reset_n(rd_reset_n),
                 .rd_en(rd_en), .empty(empty), .aempty(aempty), .rd_data(rd_data));

  always #5 wr_clk = ~wr_clk;
  always #7 rd_clk = ~rd_clk;

  integer i, n;
  reg seen_afull;

  task wr_one;
    begin
      @(negedge wr_clk);
      wr_en = 1; wr_data = wr_data + 1;
      @(negedge wr_clk);
      wr_en = 0;
      repeat (6) @(negedge wr_clk);
    end
  endtask

  task rd_one;
    begin
      @(negedge rd_clk);
      rd_en = 1;
      @(negedge rd_clk);
      rd_en = 0;
      repeat (6) @(negedge rd_clk);
      repeat (6) @(negedge wr_clk);
    end
  endtask

  initial begin
    repeat (4) @(negedge wr_clk);
    wr_reset_n = 1; rd_reset_n = 1;
    repeat (6) @(negedge wr_clk);
    if (full !== 1'b0) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full not low after reset");
    if (afull !== 1'b0) $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull not low when empty");
    seen_afull = 0;
    for (i = 1; i <= DPT; i = i + 1) begin
      wr_one;
      if (i < DPT && full !== 1'b0)
        $fatal(1, "FAIL: [REQ_FULL_FLAGS] full asserted early");
      if (seen_afull && afull !== 1'b1)
        $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull dropped while filling");
      if (afull === 1'b1) seen_afull = 1;
    end
    if (full !== 1'b1) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full not asserted at DP entries");
    if (afull !== 1'b1) $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull not asserted when full");
    rd_one;
    if (full !== 1'b0) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full not deasserted after read");
    for (i = 1; i < DPT; i = i + 1) rd_one;
    if (full !== 1'b0) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full high after drain");
    if (afull !== 1'b0) $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull not cleared after drain");
    $display("PASS: [REQ_FULL_FLAGS]");
    $finish;
  end
endmodule
