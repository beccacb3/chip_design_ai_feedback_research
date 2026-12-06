`timescale 1ns/1ps
module tb_REQ_WRITE;
  reg wr_clk=0, rd_clk=0, wr_reset_n=0, rd_reset_n=0, wr_en=0, rd_en=0;
  reg [7:0] wr_data=0;
  wire [7:0] rd_data;
  wire full, empty, afull, aempty;

  async_fifo dut(.wr_clk(wr_clk),.wr_reset_n(wr_reset_n),.wr_en(wr_en),
    .wr_data(wr_data),.full(full),.afull(afull),.rd_clk(rd_clk),
    .rd_reset_n(rd_reset_n),.rd_en(rd_en),.empty(empty),.aempty(aempty),
    .rd_data(rd_data));

  always #5 wr_clk=~wr_clk;
  always #7 rd_clk=~rd_clk;

  reg [7:0] q[$];
  reg [7:0] exp;
  integer i, n;

  task write_one(input [7:0] d, input en);
    begin
      @(negedge wr_clk);
      wr_en=en; wr_data=d;
      @(negedge wr_clk);
      wr_en=0; wr_data=8'hEE;
      if (en) q.push_back(d);
    end
  endtask

  task wait_sync;
    begin repeat(8) @(posedge rd_clk); repeat(8) @(posedge wr_clk); end
  endtask

  task read_one;
    reg [7:0] pre, post;
    begin
      @(negedge rd_clk);
      if (empty) $fatal(1,"FAIL: [REQ_WRITE] unexpected empty during read");
      exp = q.pop_front();
      pre = rd_data;
      rd_en=1;
      @(posedge rd_clk); #1;
      post = rd_data;
      @(negedge rd_clk);
      rd_en=0;
      if (pre!==exp && post!==exp)
        $fatal(1,"FAIL: [REQ_WRITE] data mismatch exp=%h pre=%h post=%h",exp,pre,post);
    end
  endtask

  task drain;
    begin
      while (q.size()>0) read_one();
      wait_sync();
      if (!empty) $fatal(1,"FAIL: [REQ_WRITE] not empty after drain");
    end
  endtask

  initial begin
    repeat(4) @(negedge wr_clk);
    wr_reset_n=1; rd_reset_n=1;
    repeat(4) @(negedge wr_clk);
    wait_sync();
    if (!empty) $fatal(1,"FAIL: [REQ_WRITE] not empty after reset");
    if (full) $fatal(1,"FAIL: [REQ_WRITE] full after reset");

    // disabled write on empty FIFO
    write_one(8'h5A,0);
    wait_sync();
    if (!empty) $fatal(1,"FAIL: [REQ_WRITE] disabled write changed empty");

    // write zero
    write_one(8'h00,1);
    wait_sync();
    if (empty) $fatal(1,"FAIL: [REQ_WRITE] write zero not seen");
    read_one();
    wait_sync();
    if (!empty) $fatal(1,"FAIL: [REQ_WRITE] not empty after zero read");

    // write nonzero
    write_one(8'hA5,1);
    wait_sync();
    if (empty) $fatal(1,"FAIL: [REQ_WRITE] write nonzero not seen");
    read_one();
    wait_sync();

    // disabled write between enabled writes
    write_one(8'h11,1);
    write_one(8'h99,0);
    write_one(8'h22,1);
    write_one(8'h77,0);
    write_one(8'h33,1);
    wait_sync();
    drain();

    // fill to last address and wrap
    for (i=0;i<4;i=i+1) write_one(8'h30+i*8'h11+1,1);
    wait_sync();
    if (!full) $fatal(1,"FAIL: [REQ_WRITE] not full after 4 writes");
    write_one(8'hCC,0);
    drain();
    wait_sync();
    if (full) $fatal(1,"FAIL: [REQ_WRITE] full after drain");

    // writes after wrap
    for (n=0;n<3;n=n+1) begin
      for (i=0;i<4;i=i+1) write_one(8'h80+n*16+i,1);
      wait_sync();
      drain();
    end

    $display("PASS: [REQ_WRITE]");
    $finish;
  end

  initial begin
    #200000 $fatal(1,"FAIL: [REQ_WRITE] timeout");
  end
endmodule
