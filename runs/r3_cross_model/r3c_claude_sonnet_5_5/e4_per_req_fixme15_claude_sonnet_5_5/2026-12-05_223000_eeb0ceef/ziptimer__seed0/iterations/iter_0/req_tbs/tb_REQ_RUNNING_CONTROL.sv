module tb_REQ_RUNNING_CONTROL;
  reg clk=0, rst=0, ce=1, cyc=0, stb=0, we=0;
  reg [31:0] din=0;
  wire ack, stall, oint;
  wire [31:0] dout;
  ziptimer dut(.i_clk(clk),.i_rst(rst),.i_ce(ce),.i_wb_cyc(cyc),.i_wb_stb(stb),
    .i_wb_we(we),.i_wb_data(din),.o_wb_ack(ack),.o_wb_stall(stall),
    .o_wb_data(dout),.o_int(oint));
  always #5 clk=~clk;

  integer i, ints;
  reg [31:0] v0, v1;

  task wr(input [31:0] d);
    begin
      @(negedge clk); cyc=1; stb=1; we=1; din=d;
      @(negedge clk); cyc=0; stb=0; we=0; din=0;
    end
  endtask

  task fail(input [255:0] m);
    begin $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] %0s", m); end
  endtask

  initial begin
    @(negedge clk); rst=1;
    @(negedge clk); rst=0;
    @(negedge clk);

    // start_with_nonzero
    wr(32'd6);
    @(negedge clk); v0=dout;
    if (v0==0) fail("timer did not load nonzero value");
    @(negedge clk); v1=dout;
    if (!(v1<v0)) fail("timer not counting after nonzero write");
    ints=0;
    for (i=0;i<30;i=i+1) begin
      @(negedge clk);
      if (oint) ints=ints+1;
    end
    if (ints==0) fail("no interrupt on reaching zero");

    // stop_on_zero_no_reload
    if (dout!==32'd0) fail("value not zero after expiry");
    ints=0;
    for (i=0;i<30;i=i+1) begin
      @(negedge clk);
      if (oint) ints=ints+1;
      if (dout!==32'd0) fail("value changed after stop");
    end
    if (ints!=0) fail("interrupt repeated without reload");

    // start_with_zero
    wr(32'd0);
    ints=0;
    for (i=0;i<20;i=i+1) begin
      @(negedge clk);
      if (oint) ints=ints+1;
      if (dout!==32'd0) fail("value nonzero after zero write");
    end
    if (ints!=0) fail("interrupt after zero write");

    // reset_asserted
    wr(32'd1000);
    repeat (5) @(negedge clk);
    v0=dout;
    if (v0==0 || v0>=32'd1000) fail("long timer not running");
    rst=1;
    @(negedge clk);
    rst=0;
    @(negedge clk); v0=dout;
    if (oint) fail("interrupt after reset");
    repeat (10) begin
      @(negedge clk);
      if (dout!==v0) fail("timer still running after reset");
      if (oint) fail("interrupt after reset");
    end

    $display("PASS: [REQ_RUNNING_CONTROL]");
    $finish;
  end
endmodule
