module tb_REQ_READ;
  reg wr_clk=0, rd_clk=0, wr_reset_n=0, rd_reset_n=0, wr_en=0, rd_en=0;
  reg [7:0] wr_data=0;
  wire [7:0] rd_data;
  wire full, empty, afull, aempty;

  async_fifo dut(.wr_clk(wr_clk),.wr_reset_n(wr_reset_n),.wr_en(wr_en),.wr_data(wr_data),
    .full(full),.afull(afull),.rd_clk(rd_clk),.rd_reset_n(rd_reset_n),.rd_en(rd_en),
    .empty(empty),.aempty(aempty),.rd_data(rd_data));

  always #5 wr_clk = ~wr_clk;
  always #7 rd_clk = ~rd_clk;

  reg [7:0] q [0:63];
  integer head=0, tail=0;
  integer i, n, k;

  task err(input [255:0] m);
    begin $fatal(1, "FAIL: [REQ_READ] %0s", m); end
  endtask

  // write one word, only when not full (legal)
  task wr(input [7:0] d);
    begin
      @(negedge wr_clk);
      if (full) err("unexpected full on write");
      wr_data = d; wr_en = 1;
      q[tail%64] = d; tail = tail+1;
      @(negedge wr_clk);
      wr_en = 0;
    end
  endtask

  task wait_rd(input integer c);
    begin repeat(c) @(posedge rd_clk); end
  endtask

  // wait (bounded) until empty low, sampled after negedge
  task wait_nonempty;
    begin
      k = 0;
      @(negedge rd_clk); #1;
      while (empty && k < 50) begin
        @(negedge rd_clk); #1; k = k+1;
      end
      if (empty) err("empty never deasserted with data stored");
    end
  endtask

  // legal enabled read with check; exactly one rd_clk posedge
  task rd_chk;
    begin
      wait_nonempty;
      if (rd_data !== q[head%64]) begin
        $display("exp %h got %h", q[head%64], rd_data);
        err("read data mismatch");
      end
      rd_en = 1;
      @(negedge rd_clk);
      rd_en = 0;
      head = head+1;
    end
  endtask

  task check_empty;
    begin
      wait_rd(6); @(negedge rd_clk); #1;
      if (!empty) err("not empty after drain");
    end
  endtask

  task fill_drain;
    begin
      for (i=0;i<4;i=i+1) wr(8'h10+i*3+n);
      wait_rd(6);
      @(negedge rd_clk); #1;
      if (empty) err("empty after writes");
      repeat(4) @(posedge wr_clk);
      #1;
      if (!full) err("not full after 4 writes");
      for (i=0;i<4;i=i+1) rd_chk;
      check_empty;
    end
  endtask

  initial begin
    #40; wr_reset_n=1; rd_reset_n=1;
    repeat(6) @(posedge rd_clk);
    @(negedge rd_clk); #1;
    if (!empty) err("empty not set after reset");

    // read_zero / nonzero / enabled
    wr(8'h00); wr(8'hA5); wr(8'hFF);
    wait_rd(6);
    rd_chk; rd_chk; rd_chk;
    check_empty;

    // read_disabled: data and flags stable, nothing consumed
    wr(8'h5A); wr(8'h3C);
    wait_nonempty;
    for (n=0;n<5;n=n+1) begin
      @(negedge rd_clk); #1;
      if (rd_en) err("rd_en unexpectedly high");
      if (rd_data !== q[head%64]) err("data changed while rd_en low");
      if (empty) err("empty changed while rd_en low");
    end
    rd_chk; rd_chk;
    check_empty;

    // last address / wrap, multiple rounds
    for (n=0;n<4;n=n+1) fill_drain;

    // post-wrap single writes
    wr(8'h77); rd_chk;
    check_empty;
    wr(8'h00); rd_chk;
    check_empty;

    $display("PASS: [REQ_READ]");
    $finish;
  end

  initial begin #400000; $fatal(1, "FAIL: [REQ_READ] timeout"); end
endmodule
