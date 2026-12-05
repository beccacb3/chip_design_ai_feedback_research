`timescale 1ns/1ps
module tb_REQ_TIMER_COUNTDOWN;
  reg clk=0, rst=1, ce=0, cyc=0, stb=0, we=0;
  reg [31:0] din=0;
  wire ack, stall, intr;
  wire [31:0] dout;
  ziptimer dut(.i_clk(clk),.i_rst(rst),.i_ce(ce),.i_wb_cyc(cyc),.i_wb_stb(stb),
    .i_wb_we(we),.i_wb_data(din),.o_wb_ack(ack),.o_wb_stall(stall),
    .o_wb_data(dout),.o_int(intr));
  always #5 clk=~clk;

  reg [30:0] v, prev;
  integer i;

  task fail(input [255:0] m);
    $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] %0s", m);
  endtask

  task wr(input [31:0] d);
    begin
      @(negedge clk); cyc=1; stb=1; we=1; din=d;
      @(negedge clk); cyc=0; stb=0; we=0;
    end
  endtask

  initial begin
    ce=0;
    repeat(3) @(negedge clk);
    rst=0;
    @(negedge clk);

    // countdown_active
    wr(32'd50);
    ce=0;
    @(negedge clk);
    prev=dout[30:0];
    if (prev!==31'd50) fail("load value");
    ce=1;
    for (i=0;i<10;i=i+1) begin
      @(negedge clk);
      v=dout[30:0];
      if (v!==prev-31'd1) fail("no decrement by one when running");
      prev=v;
    end

    // countdown_paused
    ce=0;
    @(negedge clk);
    prev=dout[30:0];
    for (i=0;i<6;i=i+1) begin
      @(negedge clk);
      if (dout[30:0]!==prev) fail("value changed while ce low");
    end

    // resume
    ce=1;
    @(negedge clk);
    if (dout[30:0]!==prev-31'd1) fail("no resume decrement");

    // countdown_suspended_on_int
    ce=0;
    wr(32'd3);
    ce=1;
    i=0;
    while (!intr && i<20) begin @(negedge clk); i=i+1; end
    if (!intr) fail("interrupt never asserted");
    prev=dout[30:0];
    if (prev!==31'd0) fail("value not zero at interrupt");
    ce=1;
    @(negedge clk);
    if (intr && dout[30:0]!==31'd0) fail("value changed while int pending");
    ce=0;
    repeat(3) @(negedge clk);
    if (dout[30:0]!==31'd0) fail("value changed after int");

    $display("PASS: [REQ_TIMER_COUNTDOWN]");
    $finish;
  end
endmodule
