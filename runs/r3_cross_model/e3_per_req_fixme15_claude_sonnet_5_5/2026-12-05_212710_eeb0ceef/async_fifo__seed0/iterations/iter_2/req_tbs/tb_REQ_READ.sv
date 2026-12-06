`timescale 1ns/1ps
module tb_REQ_READ;
  reg wr_clk=0, rd_clk=0, wr_reset_n=0, rd_reset_n=0, wr_en=0, rd_en=0;
  reg [7:0] wr_data=0;
  wire [7:0] rd_data;
  wire full, empty, afull, aempty;
  reg [7:0] q[$];
  reg [7:0] exp;
  integer i, r, t;

  async_fifo dut(.wr_clk(wr_clk),.wr_reset_n(wr_reset_n),.wr_en(wr_en),
    .wr_data(wr_data),.full(full),.afull(afull),.rd_clk(rd_clk),
    .rd_reset_n(rd_reset_n),.rd_en(rd_en),.empty(empty),.aempty(aempty),
    .rd_data(rd_data));

  always #5 wr_clk=~wr_clk;
  always #7 rd_clk=~rd_clk;

  // single-edge write pulse, only when not full
  task wr(input [7:0] d);
    begin
      @(negedge wr_clk);
      if (full) $fatal(1,"FAIL: [REQ_READ] unexpected full");
      wr_en=1; wr_data=d;
      q.push_back(d);
      @(negedge wr_clk);
      wr_en=0;
    end
  endtask

  task wait_nonempty;
    begin
      t=0;
      @(negedge rd_clk);
      while (empty && t<100) begin @(negedge rd_clk); t=t+1; end
      if (empty) $fatal(1,"FAIL: [REQ_READ] empty never deasserted");
    end
  endtask

  // legal read: called at a negedge rd_clk with empty low
  task rd;
    begin
      wait_nonempty;
      if (q.size()==0) $fatal(1,"FAIL: [REQ_READ] DUT non-empty but model empty");
      exp=q.pop_front();
      if (rd_data !== exp)
        $fatal(1,"FAIL: [REQ_READ] data mismatch got %h exp %h",rd_data,exp);
      rd_en=1;
      @(negedge rd_clk);
      rd_en=0;
    end
  endtask

  task drain;
    begin
      while (q.size()>0) rd;
      repeat(10) @(negedge rd_clk);
      if (!empty) $fatal(1,"FAIL: [REQ_READ] not empty after drain");
    end
  endtask

  initial begin
    repeat(4) @(negedge wr_clk);
    wr_reset_n=1; rd_reset_n=1;
    repeat(6) @(negedge wr_clk);

    // read_zero / read_nonzero
    wr(8'h00); wr(8'hA5); wr(8'hFF);
    // read_disabled: data/pointer hold while rd_en low
    wait_nonempty;
    exp=q[0];
    for (i=0;i<6;i=i+1) begin
      @(negedge rd_clk);
      if (empty) $fatal(1,"FAIL: [REQ_READ] empty rose with rd_en low");
      if (rd_data !== exp) $fatal(1,"FAIL: [REQ_READ] data changed while rd_en low");
    end
    drain;

    // empty stays asserted with rd_en low
    repeat(4) @(negedge rd_clk);
    if (!empty) $fatal(1,"FAIL: [REQ_READ] empty not held with no writes");
    wr(8'h3C); wr(8'h81);
    drain;

    // wrap past last address, multiple rounds
    for (r=0;r<5;r=r+1) begin
      for (i=0;i<4;i=i+1) wr((r*16+i*3+1) & 8'hFF);
      repeat(6) @(negedge wr_clk);
      drain;
    end

    // interleaved write/read
    for (i=0;i<20;i=i+1) begin
      wr((i*7+2) & 8'hFF);
      rd;
    end
    drain;

    $display("PASS: [REQ_READ]");
    $finish;
  end

  initial begin
    #500000;
    $fatal(1,"FAIL: [REQ_READ] timeout");
  end
endmodule
