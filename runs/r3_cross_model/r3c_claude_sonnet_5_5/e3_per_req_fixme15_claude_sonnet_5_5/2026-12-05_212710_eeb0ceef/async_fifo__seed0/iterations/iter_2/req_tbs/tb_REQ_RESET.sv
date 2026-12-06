module tb_REQ_RESET;
  reg wr_clk=0, rd_clk=0, wr_reset_n=0, rd_reset_n=0, wr_en=0, rd_en=0;
  reg [7:0] wr_data=0;
  wire [7:0] rd_data;
  wire full, empty, afull, aempty;

  async_fifo dut(.wr_clk(wr_clk),.wr_reset_n(wr_reset_n),.wr_en(wr_en),.wr_data(wr_data),
    .full(full),.afull(afull),.rd_clk(rd_clk),.rd_reset_n(rd_reset_n),.rd_en(rd_en),
    .empty(empty),.aempty(aempty),.rd_data(rd_data));

  always #5 wr_clk = ~wr_clk;
  always #7 rd_clk = ~rd_clk;

  integer i, n;

  task wr(input [7:0] d);
    begin
      @(negedge wr_clk); wr_en=1; wr_data=d;
      @(negedge wr_clk); wr_en=0;
    end
  endtask

  task rd(output [7:0] d);
    begin
      @(negedge rd_clk); rd_en=1;
      #1 d = rd_data;
      @(negedge rd_clk); rd_en=0;
    end
  endtask

  task do_reset(input w, input r);
    begin
      @(negedge wr_clk);
      if (w) wr_reset_n=0;
      if (r) rd_reset_n=0;
      repeat(4) @(negedge wr_clk);
      repeat(4) @(negedge rd_clk);
      #1;
    end
  endtask

  task release_all;
    begin
      @(negedge wr_clk); wr_reset_n=1;
      @(negedge rd_clk); rd_reset_n=1;
      repeat(6) @(negedge wr_clk);
      repeat(6) @(negedge rd_clk);
    end
  endtask

  task chk_wr_flags;
    begin
      if (full !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] full not cleared by write reset");
      if (afull !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] afull not cleared by write reset");
    end
  endtask

  // aempty polarity at reset is not specified: only require a known value
  task chk_rd_flags;
    begin
      if (empty !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] empty not set by read reset");
      if (aempty === 1'bx || aempty === 1'bz) $fatal(1, "FAIL: [REQ_RESET] aempty unknown in read reset");
    end
  endtask

  // Fill until full; expect exactly 4 writes (default DP)
  task fill_check(input [7:0] base);
    begin
      n = 0;
      for (i=0;i<4;i=i+1) begin
        wr(base+i);
        repeat(6) @(negedge wr_clk);
        n = n + 1;
        if (i<3 && full !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] full asserted early after reset");
      end
      if (full !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] FIFO did not fill to DP entries after reset");
    end
  endtask

  task functional;
    reg [7:0] d;
    begin
      chk_wr_flags; chk_rd_flags;
      wr(8'hA5);
      repeat(8) @(negedge rd_clk);
      if (empty !== 1'b0) $fatal(1, "FAIL: [REQ_RESET] empty stuck after write post-reset");
      rd(d);
      if (d !== 8'hA5) $fatal(1, "FAIL: [REQ_RESET] wrong data after reset");
      repeat(8) @(negedge rd_clk);
      if (empty !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] not empty after readback");
    end
  endtask

  initial begin
    repeat(4) @(negedge wr_clk);
    do_reset(1,1);
    chk_wr_flags; chk_rd_flags;
    release_all;
    functional;

    // write_reset: fill, reset write domain, then full reset
    fill_check(8'h10);
    do_reset(1,0);
    chk_wr_flags;
    if (empty !== 1'b0 && empty !== 1'b1) $fatal(1, "FAIL: [REQ_RESET] empty unknown after write reset");
    do_reset(1,1);
    chk_wr_flags; chk_rd_flags;
    release_all;
    functional;
    fill_check(8'h40); // pointers re-initialised: exactly DP writes fit
    do_reset(1,1);
    release_all;
    functional;

    // read_reset: partial fill, reset read domain
    for (i=0;i<2;i=i+1) wr(8'h20+i);
    repeat(8) @(negedge rd_clk);
    do_reset(0,1);
    chk_rd_flags;
    do_reset(1,1);
    chk_wr_flags; chk_rd_flags;

    // both_released
    release_all;
    functional;
    fill_check(8'h30);
    do_reset(1,1);
    chk_wr_flags; chk_rd_flags;
    release_all;
    functional;

    $display("PASS: [REQ_RESET]");
    $finish;
  end
endmodule
