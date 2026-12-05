module tb_REQ_RESET;
  reg wr_clk=0, rd_clk=0, wr_reset_n=0, rd_reset_n=0, wr_en=0, rd_en=0;
  reg [7:0] wr_data=0;
  wire [7:0] rd_data;
  wire full, empty, afull, aempty;

  async_fifo dut(.wr_clk(wr_clk),.wr_reset_n(wr_reset_n),.wr_en(wr_en),.wr_data(wr_data),
    .full(full),.afull(afull),.rd_clk(rd_clk),.rd_reset_n(rd_reset_n),.rd_en(rd_en),
    .empty(empty),.aempty(aempty),.rd_data(rd_data));

  always #5 wr_clk=~wr_clk;
  always #7 rd_clk=~rd_clk;

  task automatic chk(input c, input [255:0] m);
    if (!c) $fatal(1, "FAIL: [REQ_RESET] %0s", m);
  endtask

  task automatic chk_known(input [255:0] m);
    chk((^{aempty, afull}) !== 1'bx, m);
  endtask

  task automatic wr(input [7:0] d);
    @(negedge wr_clk); wr_en=1; wr_data=d;
    @(negedge wr_clk); wr_en=0;
  endtask

  task automatic rd(input [7:0] exp);
    @(negedge rd_clk);
    chk(empty===1'b0, "empty during read");
    chk(rd_data===exp, "read data mismatch");
    rd_en=1;
    @(negedge rd_clk); rd_en=0;
  endtask

  task automatic fill4;
    integer i;
    for (i=0;i<4;i=i+1) wr(8'h10+i);
  endtask

  task automatic settle;
    repeat(10) @(posedge rd_clk);
    repeat(10) @(posedge wr_clk);
  endtask

  task automatic check_working;
    integer i;
    for (i=0;i<4;i=i+1) wr(8'hA0+i);
    settle;
    chk(full===1'b1, "full after refill");
    for (i=0;i<4;i=i+1) rd(8'hA0+i);
    settle;
    chk(empty===1'b1, "empty after drain");
    chk(full===1'b0, "full after drain");
  endtask

  initial begin
    // initial reset of both
    repeat(4) @(posedge wr_clk);
    #1;
    chk(empty===1'b1, "empty in reset");
    chk(full===1'b0, "full in reset");
    @(negedge wr_clk); wr_reset_n=1; rd_reset_n=1;
    settle;
    chk(empty===1'b1, "empty after release");
    chk(full===1'b0, "full after release");
    chk_known("aempty/afull unknown after release");
    // both_released: basic operation
    wr(8'h55); settle; chk(empty===1'b0, "not empty after write");
    rd(8'h55); settle; chk(empty===1'b1, "empty after read");

    // write_reset: fill, reset write domain only
    fill4; settle;
    chk(full===1'b1, "full after fill");
    @(negedge wr_clk); wr_reset_n=0;
    repeat(3) @(posedge wr_clk);
    #1;
    chk(full===1'b0, "full cleared by write reset");
    chk(afull===1'b0 || afull===1'b1, "afull unknown in write reset");
    @(negedge wr_clk); wr_reset_n=1;
    // reset read domain to resync pointers
    @(negedge rd_clk); rd_reset_n=0;
    repeat(3) @(posedge rd_clk);
    #1;
    chk(empty===1'b1, "empty by read reset");
    @(negedge rd_clk); rd_reset_n=1;
    settle;
    chk(empty===1'b1, "empty after both released");
    chk(full===1'b0, "full after both released");
    chk_known("aempty/afull unknown after write_reset");
    check_working;

    // read_reset: put data, reset read domain, then resync write domain
    wr(8'h33); wr(8'h34); settle;
    chk(empty===1'b0, "not empty before read reset");
    @(negedge rd_clk); rd_reset_n=0;
    repeat(3) @(posedge rd_clk);
    #1;
    chk(empty===1'b1, "empty in read reset");
    @(negedge wr_clk); wr_reset_n=0;
    repeat(3) @(posedge wr_clk);
    @(negedge wr_clk); wr_reset_n=1;
    @(negedge rd_clk); rd_reset_n=1;
    settle;
    chk(empty===1'b1, "empty after resync");
    chk(full===1'b0, "full after resync");
    chk_known("aempty/afull unknown after read_reset");
    check_working;

    // reset both while full
    fill4; settle;
    @(negedge wr_clk); wr_reset_n=0; rd_reset_n=0;
    repeat(4) @(posedge wr_clk);
    repeat(2) @(posedge rd_clk);
    #1;
    chk(empty===1'b1 && full===1'b0, "flags in dual reset");
    @(negedge wr_clk); wr_reset_n=1; rd_reset_n=1;
    settle;
    chk(empty===1'b1 && full===1'b0, "flags after dual release");
    check_working;

    $display("PASS: [REQ_RESET]");
    $finish;
  end
endmodule
