module tb_REQ_TIMER_COUNTDOWN;
  reg clk=0, rst=1, ce=0, cyc=0, stb=0, we=0;
  reg [31:0] din=0;
  wire ack, stall, oint;
  wire [31:0] dout;
  ziptimer dut(.i_clk(clk),.i_rst(rst),.i_ce(ce),.i_wb_cyc(cyc),.i_wb_stb(stb),
    .i_wb_we(we),.i_wb_data(din),.o_wb_ack(ack),.o_wb_stall(stall),
    .o_wb_data(dout),.o_int(oint));
  always #5 clk=~clk;

  reg [31:0] prev, hold;
  integer i;

  task wr(input [31:0] d);
    begin
      @(negedge clk);
      cyc=1; stb=1; we=1; din=d;
      @(negedge clk);
      cyc=0; stb=0; we=0; din=0;
    end
  endtask

  task cyc_n(input integer n);
    begin repeat(n) @(negedge clk); end
  endtask

  initial begin
    repeat(3) @(negedge clk);
    rst=0;
    // countdown_active
    ce=1;
    wr(32'd30);
    @(negedge clk);
    if (oint) $fatal(1,"FAIL: [REQ_TIMER_COUNTDOWN] unexpected int");
    for (i=0;i<8;i=i+1) begin
      prev=dout;
      @(negedge clk);
      if (dout !== prev-32'd1)
        $fatal(1,"FAIL: [REQ_TIMER_COUNTDOWN] no decrement by one when active");
    end
    // countdown_paused
    ce=0;
    @(negedge clk);
    hold=dout;
    for (i=0;i<6;i=i+1) begin
      @(negedge clk);
      if (dout !== hold)
        $fatal(1,"FAIL: [REQ_TIMER_COUNTDOWN] value changed while ce low");
    end
    ce=1;
    for (i=0;i<5;i=i+1) begin
      prev=dout;
      @(negedge clk);
      if (dout !== prev-32'd1)
        $fatal(1,"FAIL: [REQ_TIMER_COUNTDOWN] no decrement after resume");
    end
    // countdown_suspended_on_int
    i=0;
    while (!oint && i<100) begin @(negedge clk); i=i+1; end
    if (!oint) $fatal(1,"FAIL: [REQ_TIMER_COUNTDOWN] int never asserted");
    @(negedge clk);
    hold=dout;
    for (i=0;i<5;i=i+1) begin
      @(negedge clk);
      if (dout !== hold)
        $fatal(1,"FAIL: [REQ_TIMER_COUNTDOWN] value changed while int pending");
    end
    $display("PASS: [REQ_TIMER_COUNTDOWN]");
    $finish;
  end
endmodule
