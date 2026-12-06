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
  integer i, n;

  task err(input [255:0] m);
    begin $fatal(1, "FAIL: [REQ_READ] %0s", m); end
  endtask

  task wr(input [7:0] d);
    begin
      @(negedge wr_clk);
      wr_data = d; wr_en = 1;
      @(negedge wr_clk);
      wr_en = 0;
      q[tail%64] = d; tail = tail+1;
    end
  endtask

  task wait_rd(input integer c);
    begin repeat(c) @(posedge rd_clk); end
  endtask

  // enabled read with check
  task rd_chk;
    begin
      @(negedge rd_clk);
      if (empty) err("empty when data expected");
      #1;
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

  task fill_drain;
    begin
      for (i=0;i<4;i=i+1) wr(8'h10+i*3+head);
      wait_rd(10);
      if (empty) err("empty after writes");
      if (!full) begin
        repeat(4) @(posedge wr_clk); #1;
        if (!full) err("not full after 4 writes");
      end
      for (i=0;i<4;i=i+1) rd_chk;
      @(negedge rd_clk); #1;
      if (!empty) err("not empty after drain");
    end
  endtask

  initial begin
    #40; wr_reset_n=1; rd_reset_n=1;
    repeat(4) @(posedge rd_clk);
    @(negedge rd_clk); #1;
    if (!empty) err("empty not set after reset");

    // read on empty: must not advance
    @(negedge rd_clk); rd_en=1; wait_rd(3); @(negedge rd_clk); rd_en=0;

    // read_enabled / zero / nonzero
    wr(8'h00); wr(8'hA5); wr(8'hFF);
    wait_rd(10);
    rd_chk; rd_chk; rd_chk;
    wait_rd(4); #1;
    if (!empty) err("not empty after reads");

    // read_disabled
    wr(8'h5A); wr(8'h3C);
    wait_rd(10);
    @(negedge rd_clk); rd_en=0; #1;
    for (n=0;n<5;n=n+1) begin
      @(negedge rd_clk); #1;
      if (rd_data !== q[head%64]) err("data changed while rd_en low");
      if (empty) err("empty changed while rd_en low");
    end
    rd_chk; rd_chk;
    wait_rd(4); #1;
    if (!empty) err("not empty after disabled test");

    // last address / wrap, multiple rounds
    for (n=0;n<4;n=n+1) fill_drain;

    // post-wrap single writes
    wr(8'h77); wait_rd(10); rd_chk;
    wr(8'h00); wait_rd(10); rd_chk;
    wait_rd(4); #1;
    if (!empty) err("final not empty");

    $display("PASS: [REQ_READ]");
    $finish;
  end

  initial begin #200000; $fatal(1, "FAIL: [REQ_READ] timeout"); end
endmodule
