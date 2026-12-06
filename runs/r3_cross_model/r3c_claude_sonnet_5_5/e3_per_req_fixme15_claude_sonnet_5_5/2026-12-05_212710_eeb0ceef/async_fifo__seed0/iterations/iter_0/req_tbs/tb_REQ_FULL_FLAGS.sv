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

  task wr(input [7:0] d);
    begin
      @(negedge wr_clk);
      wr_en = 1; wr_data = d;
      @(negedge wr_clk);
      wr_en = 0;
      #1;
    end
  endtask

  task rd1;
    begin
      @(negedge rd_clk);
      rd_en = 1;
      #1;
      if (rd_data !== q[rp%16] && !empty)
        ; // data checked below via sampling
      @(negedge rd_clk);
      rd_en = 0;
      rp = rp + 1;
    end
  endtask

  task waitclk(input integer n);
    begin repeat(n) @(negedge wr_clk); repeat(n) @(negedge rd_clk); end
  endtask

  initial begin
    repeat(4) @(negedge wr_clk);
    wr_reset_n = 1; rd_reset_n = 1;
    waitclk(4);
    if (full !== 1'b0) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full after reset");
    if (afull !== 1'b0) $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull after reset");

    for (i=0; i<DPL; i=i+1) begin
      if (full !== 1'b0) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full early at %0d", i);
      q[wp%16] = 8'hA0 + i;
      wr(8'hA0 + i);
      wp = wp + 1;
    end
    #1;
    if (full !== 1'b1) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full not asserted");
    if (afull !== 1'b1) $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull not asserted when full");

    // overflow attempt
    wr(8'hEE);
    if (full !== 1'b1) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full dropped after overflow write");

    // read one, full should clear
    @(negedge rd_clk);
    rd_en = 1;
    #1;
    if (rd_data !== q[rp%16]) $fatal(1, "FAIL: [REQ_FULL_FLAGS] data mismatch idx %0d", rp);
    @(negedge rd_clk);
    rd_en = 0; rp = rp + 1;
    waitclk(5);
    if (full !== 1'b0) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full not deasserted after read");

    // refill to full again
    q[wp%16] = 8'hC0;
    wr(8'hC0); wp = wp + 1;
    waitclk(2);
    if (full !== 1'b1) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full not reasserted");

    // drain all and check data
    while (rp < wp) begin
      @(negedge rd_clk);
      rd_en = 1;
      #1;
      if (rd_data !== q[rp%16]) $fatal(1, "FAIL: [REQ_FULL_FLAGS] drain data mismatch idx %0d", rp);
      @(negedge rd_clk);
      rd_en = 0; rp = rp + 1;
    end
    waitclk(6);
    if (full !== 1'b0) $fatal(1, "FAIL: [REQ_FULL_FLAGS] full after drain");
    if (afull !== 1'b0) $fatal(1, "FAIL: [REQ_FULL_FLAGS] afull after drain");

    $display("PASS: [REQ_FULL_FLAGS]");
    $finish;
  end
endmodule
