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

  integer i, n;
  reg aem_fill [0:7];
  reg aem_drn  [0:7];
  reg seen_set, seen_clr;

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

  // Check empty strictly, aempty known; record aempty
  task automatic chk_level(input integer lvl, input reg is_fill);
    begin
      if (lvl == 0) begin
        if (empty !== 1'b1) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not asserted at level 0");
      end else begin
        if (empty !== 1'b0) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not deasserted at level %0d", lvl);
      end
      if (aempty !== 1'b0 && aempty !== 1'b1)
        $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty unknown at level %0d", lvl);
      if (is_fill) aem_fill[lvl] = aempty; else aem_drn[lvl] = aempty;
    end
  endtask

  initial begin
    repeat (4) @(negedge wr_clk);
    wr_reset_n = 1; rd_reset_n = 1;
    repeat (12) @(negedge rd_clk);

    chk_level(0, 1);

    // fill 1..7 entries
    for (n = 1; n <= 7; n = n + 1) begin
      wr_one(8'h10 + n - 1);
      repeat (10) @(negedge rd_clk);
      chk_level(n, 1);
    end
    if (aempty !== 1'b0) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty not cleared with 7 entries");

    // drain, checking data and flags
    for (n = 7; n >= 1; n = n - 1) begin
      if (rd_data !== (8'h10 + 7 - n)) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] data mismatch level %0d got %h", n, rd_data);
      rd_one;
      repeat (6) @(negedge rd_clk);
      chk_level(n-1, 0);
    end

    // aempty asserted at some non-empty low level, and cleared at higher level
    seen_set = 0; seen_clr = 0;
    for (i = 1; i <= 7; i = i + 1) begin
      if (aem_fill[i] === 1'b1) seen_set = 1;
      if (aem_fill[i] === 1'b0) seen_clr = 1;
    end
    if (!seen_set) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty never asserted while filling");
    if (!seen_clr) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty never cleared while filling");

    // for non-empty levels, once cleared on fill it stays cleared; mirror on drain
    for (i = 2; i <= 7; i = i + 1) begin
      if (aem_fill[i] === 1'b1 && aem_fill[i-1] === 1'b0)
        $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty reasserted at higher level %0d on fill", i);
      if (aem_drn[i-1] === 1'b1 && aem_drn[i-2+1] === 1'b1 && 0)
        $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] unreachable");
    end
    for (i = 1; i <= 6; i = i + 1) begin
      if (aem_drn[i+1] === 1'b1 && aem_drn[i] === 1'b0)
        $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty cleared at lower level %0d on drain", i);
    end

    // single write/read cycle
    wr_one(8'hA5);
    repeat (10) @(negedge rd_clk);
    if (empty !== 1'b0) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not deasserted after single write");
    if (rd_data !== 8'hA5) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] single data mismatch");
    rd_one;
    repeat (6) @(negedge rd_clk);
    if (empty !== 1'b1) $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] empty not asserted after single read");
    if (aempty !== 1'b0 && aempty !== 1'b1)
      $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] aempty unknown after drain");

    $display("PASS: [REQ_EMPTY_FLAGS]");
    $finish;
  end
endmodule
