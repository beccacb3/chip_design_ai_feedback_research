`timescale 1ns/1ps
module tb_REQ_RUNNING_CONTROL;
  reg clk=0, rst=0, ce=1, cyc=0, stb=0, we=0;
  reg [31:0] wdata=0;
  wire ack, stall, oint;
  wire [31:0] rdata;
  ziptimer dut(.i_clk(clk),.i_rst(rst),.i_ce(ce),.i_wb_cyc(cyc),.i_wb_stb(stb),
    .i_wb_we(we),.i_wb_data(wdata),.o_wb_ack(ack),.o_wb_stall(stall),
    .o_wb_data(rdata),.o_int(oint));
  always #5 clk=~clk;

  task automatic wr(input [31:0] d);
    begin
      @(negedge clk);
      cyc=1; stb=1; we=1; wdata=d;
      @(negedge clk);
      cyc=0; stb=0; we=0; wdata=0;
    end
  endtask

  task automatic do_reset;
    begin
      @(negedge clk); rst=1;
      @(negedge clk); @(negedge clk); rst=0;
    end
  endtask

  integer i, cnt;
  reg [31:0] v0, v1;
  reg seen;

  task automatic count_ints(input integer n, output integer c);
    integer k;
    begin
      c=0;
      for (k=0;k<n;k=k+1) begin
        @(negedge clk);
        if (oint) c=c+1;
      end
    end
  endtask

  initial begin
    do_reset;
    // start_with_zero
    wr(32'd0);
    count_ints(20, cnt);
    if (cnt!=0) $fatal(1,"FAIL: [REQ_RUNNING_CONTROL] interrupt after writing zero");
    if (rdata[30:0]!==31'd0) $fatal(1,"FAIL: [REQ_RUNNING_CONTROL] value nonzero after zero write");

    // start_with_nonzero + stop_on_zero_no_reload
    wr(32'd5);
    seen=0;
    for (i=0;i<20;i=i+1) begin
      @(negedge clk);
      if (oint) seen=1;
    end
    if (!seen) $fatal(1,"FAIL: [REQ_RUNNING_CONTROL] no interrupt after nonzero start");
    // wait for settle then check stopped
    count_ints(5, cnt);
    count_ints(50, cnt);
    if (cnt!=0) $fatal(1,"FAIL: [REQ_RUNNING_CONTROL] timer kept running after zero without reload");
    v0=rdata;
    count_ints(10, cnt);
    v1=rdata;
    if (v0!==v1 || v1[30:0]!==31'd0) $fatal(1,"FAIL: [REQ_RUNNING_CONTROL] value changed after stop");

    // restart after stop with nonzero
    wr(32'd4);
    seen=0;
    for (i=0;i<20;i=i+1) begin
      @(negedge clk);
      if (oint) seen=1;
    end
    if (!seen) $fatal(1,"FAIL: [REQ_RUNNING_CONTROL] no restart after new nonzero write");

    // reset_asserted
    wr(32'd1000);
    @(negedge clk); v0=rdata;
    @(negedge clk); v1=rdata;
    if (v0===v1) $fatal(1,"FAIL: [REQ_RUNNING_CONTROL] timer not running before reset");
    do_reset;
    @(negedge clk); v0=rdata;
    count_ints(20, cnt);
    v1=rdata;
    if (v0!==v1) $fatal(1,"FAIL: [REQ_RUNNING_CONTROL] value changing after reset");
    if (cnt!=0) $fatal(1,"FAIL: [REQ_RUNNING_CONTROL] interrupt after reset");

    $display("PASS: [REQ_RUNNING_CONTROL]");
    $finish;
  end
endmodule
