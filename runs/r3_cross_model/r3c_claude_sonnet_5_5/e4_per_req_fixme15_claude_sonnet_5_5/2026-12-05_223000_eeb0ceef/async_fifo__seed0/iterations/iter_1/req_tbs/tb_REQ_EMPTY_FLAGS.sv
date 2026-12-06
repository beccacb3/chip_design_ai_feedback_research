module tb_REQ_EMPTY_FLAGS;
  reg wr_clk=0, rd_clk=0, wr_reset_n=0, rd_reset_n=0, wr_en=0, rd_en=0;
  reg [7:0] wr_data=0;
  wire [7:0] rd_data;
  wire full, empty, afull, aempty;

  async_fifo dut(.wr_clk(wr_clk),.wr_reset_n(wr_reset_n),.wr_en(wr_en),
    .wr_data(wr_data),.full(full),.afull(afull),.rd_clk(rd_clk),
    .rd_reset_n(rd_reset_n),.rd_en(rd_en),.empty(empty),.aempty(aempty),
    .rd_data(rd_data));

  always #5 wr_clk = ~wr_clk;
  always #7 rd_clk = ~rd_clk;

  integer i, k;
  reg ae_hi_when_empty;  // aempty observed high while FIFO empty

  task fail(input [255:0] m);
    begin
      $fatal(1, "FAIL: [REQ_EMPTY_FLAGS] %0s", m);
    end
  endtask

  task chk_known;
    begin
      if (^{empty, aempty} === 1'bx) fail("empty/aempty unknown");
    end
  endtask

  task wr(input [7:0] d);
    begin
      @(negedge wr_clk);
      wr_en = 1; wr_data = d;
      @(negedge wr_clk);
      wr_en = 0;
    end
  endtask

  task wait_nonempty;
    begin
      k = 0;
      while (empty !== 1'b0 && k < 30) begin
        @(negedge rd_clk);
        k = k + 1;
      end
      if (empty !== 1'b0) fail("empty not deasserted after write");
    end
  endtask

  task wait_empty;
    begin
      k = 0;
      while (empty !== 1'b1 && k < 30) begin
        @(negedge rd_clk);
        k = k + 1;
      end
      if (empty !== 1'b1) fail("empty not asserted after drain");
    end
  endtask

  task rd_check(input [7:0] d);
    begin
      @(negedge rd_clk);
      if (empty !== 1'b0) fail("unexpected empty during drain");
      if (rd_data !== d) fail("rd_data mismatch");
      rd_en = 1;
      @(negedge rd_clk);
      rd_en = 0;
    end
  endtask

  task round(input [7:0] base);
    begin
      wr(base);
      wait_nonempty;
      wr(base+1);
      wr(base+2);
      wr(base+3);
      repeat (10) @(negedge rd_clk);
      chk_known;
      if (empty !== 1'b0) fail("empty with 4 entries");
      // not almost empty when FIFO holds plenty of data
      if (aempty !== 1'b0) fail("aempty still set with 4 entries");
      for (i = 0; i < 4; i = i + 1) rd_check(base + i);
      wait_empty;
      repeat (4) @(negedge rd_clk);
      chk_known;
      if (empty !== 1'b1) fail("empty not asserted after drain");
      // almost-empty must be set again if it was set at empty after reset
      if (ae_hi_when_empty && aempty !== 1'b1)
        fail("aempty not asserted after drain");
    end
  endtask

  initial begin
    repeat (4) @(negedge wr_clk);
    wr_reset_n = 1; rd_reset_n = 1;
    repeat (6) @(negedge rd_clk);
    chk_known;
    if (empty !== 1'b1) fail("empty not asserted after reset");
    ae_hi_when_empty = (aempty === 1'b1);
    round(8'h10);
    round(8'hA0);
    $display("PASS: [REQ_EMPTY_FLAGS]");
    $finish;
  end
endmodule
