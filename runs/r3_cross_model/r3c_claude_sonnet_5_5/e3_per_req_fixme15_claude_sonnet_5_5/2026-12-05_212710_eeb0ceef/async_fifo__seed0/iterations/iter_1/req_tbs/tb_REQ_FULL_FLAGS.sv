module tb_REQ_FULL_FLAGS;
  localparam DPL = 4;
  reg wr_clk=0, rd_clk=0, wr_reset_n=0, rd_reset_n=0, wr_en=0, rd_en=0;
  reg [7:0] wr_data=0;
  wire [7:0] rd_data;
  wire full, empty, afull, aempty;

  async_fifo dut(.wr_clk(wr_clk), .wr_reset_n(wr_reset_n), .wr_en(wr_en),
    .wr_data(wr_data), .full(full), .afull(afull), .rd_clk(rd_clk),
    .rd_reset_n(rd_reset_n), .rd_en(rd_en), .empty(empty), .aempty(aempty),
    .rd_data(rd_data));

  always #5 wr_clk = ~wr_clk;
  always #7 rd_clk = ~rd_clk;

  reg [7:0] q [0:15];
  integer wp=0, rp=0, i;
  reg seen_afull;
  reg [7:0] exp_d;

  // one-cycle write pulse
  task wr(input [7:0] d);
    begin
      @(negedge wr_clk);
      wr_en = 1; wr_data = d;
      @(negedge wr_clk);
      wr_en = 0;
    end
  endtask

  // one-cycle read pulse, data checked against scoreboard
  task rd1;
    begin
      @(negedge rd_clk);
      rd_en = 1;
      exp_d = q[rp%16];
      #1;
      if (rd_data !== exp_d) begin
        // allow registered read data: re-check after the edge
        @(posedge rd_clk); #1;
        if (rd_data !== exp_d)
          $fatal(1, "FAIL: [REQ_FULL_FLAGS] data mismatch idx %0d", rp);
        @(negedge rd_clk);
      end else
        @(negedge rd_clk);
      rd_en = 0;
      rp = rp + 1;
    end
  endtask

  task settle;
    begin repeat(6) @(negedge wr_clk); repeat(6) @(negedge rd_clk); #1; end
  endtask

  initial begin
    repeat(4) @(negedge wr_clk);
    wr_reset_n = 1; rd_reset_n = 1;
    settle;
    if (full !== 1'b0) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full after reset");
    if (afull !== 1'b0) $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull after reset");

    // fill one at a time
    seen_afull = 0;
    for (i=0; i<DPL; i=i+1) begin
      if (full !== 1'b0) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full early at %0d", i);
      q[wp%16] = 8'hA0 + i;
      wr(8'hA0 + i);
      wp = wp + 1;
      settle;
      if (seen_afull && afull !== 1'b1)
        $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull dropped while filling at %0d", i);
      if (afull === 1'b1) seen_afull = 1;
      if (afull !== 1'b0 && afull !== 1'b1)
        $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull unknown at %0d", i);
      if (i == 0 && afull !== 1'b0 && DPL > 2)
        $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull asserted at 1 entry");
    end
    if (full !== 1'b1) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full not asserted");
    if (afull !== 1'b1) $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull not asserted by full");

    // overflow attempt must not corrupt state
    wr(8'hEE);
    settle;
    if (full !== 1'b1) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full dropped after overflow write");

    // read one, full should clear
    rd1;
    settle;
    if (full !== 1'b0) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full not deasserted after read");

    // refill to full again
    q[wp%16] = 8'hC0;
    wr(8'hC0); wp = wp + 1;
    settle;
    if (full !== 1'b1) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full not reasserted");
    if (afull !== 1'b1) $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull not reasserted");

    // drain all, afull must be monotonic (once 0, stays 0)
    seen_afull = 1;
    while (rp < wp) begin
      rd1;
      settle;
      if (afull === 1'b1 && !seen_afull)
        $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull non-monotonic during drain");
      if (afull === 1'b0) seen_afull = 0;
    end
    settle;
    if (full !== 1'b0) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full after drain");
    if (afull !== 1'b0) $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull after drain");

    $display("PASS: [REQ_FULL_FLAGS]");
    $finish;
  end
endmodule
