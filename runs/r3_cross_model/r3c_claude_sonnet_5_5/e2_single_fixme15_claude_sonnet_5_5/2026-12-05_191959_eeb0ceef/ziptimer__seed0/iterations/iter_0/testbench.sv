`timescale 1ns/1ps
module tb;
  reg clk=0, rst=0, ce=0, cyc=0, stb=0, we=0;
  reg [31:0] din=0;
  wire ack, stall, intr;
  wire [31:0] dout;
  integer i, cnt;
  reg [31:0] prev;

  ziptimer #(.BW(32), .RELOADABLE(1)) dut(
    .i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(din),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(dout), .o_int(intr));

  always #5 clk = ~clk;

  // stall must always be 0
  always @(posedge clk) if (stall !== 1'b0) $fatal(1, "FAIL: [REQ_WB_STALL] stall asserted");

  task chk(input cond, input [255:0] msg);
    begin
      if (!cond) $fatal(1, "FAIL: %0s", msg);
    end
  endtask

  task wr(input [31:0] d);
    begin
      @(negedge clk); cyc=1; stb=1; we=1; din=d;
      @(posedge clk); #1;
      if (ack !== 1'b1) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] no ack after write");
      @(negedge clk); cyc=0; stb=0; we=0;
    end
  endtask

  task idle(input integer n);
    integer k;
    begin
      for (k=0;k<n;k=k+1) begin @(posedge clk); #1; end
    end
  endtask

  initial begin
    // reset
    rst=1; ce=1;
    idle(3);
    @(negedge clk); rst=0;
    idle(2);
    if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack without strobe");

    // one-shot countdown
    wr(32'h5);
    #1;
    chk(dout === 32'h5, "[REQ_TIMER_VALUE_LOAD] value not loaded");
    chk(intr === 1'b0, "[REQ_INTERRUPT_GENERATION] int after write");
    for (i=4;i>=2;i=i-1) begin
      idle(1);
      chk(dout === i, "[REQ_TIMER_COUNTDOWN] countdown mismatch");
      chk(ack === 1'b0, "[REQ_WB_ACKNOWLEDGE] spurious ack");
    end
    cnt=0;
    for (i=0;i<10;i=i+1) begin idle(1); if (intr) cnt=cnt+1; end
    chk(cnt>=1, "[REQ_INTERRUPT_GENERATION] no interrupt at zero");
    chk(intr===1'b0, "[REQ_RUNNING_CONTROL] int not cleared / timer not stopped");
    chk(dout[31]===1'b0, "[REQ_WB_READ_DATA] reload bit set unexpectedly");
    chk(dout===32'h0, "[REQ_WB_READ_DATA] timer not zero after one-shot");
    idle(5);
    chk(intr===1'b0, "[REQ_RUNNING_CONTROL] int re-fired without reload");

    // pause with ce low
    wr(32'h10);
    @(negedge clk); ce=0;
    idle(5);
    chk(dout===32'h10, "[REQ_TIMER_COUNTDOWN] counted with ce low");
    chk(intr===1'b0, "[REQ_INTERRUPT_GENERATION] int with ce low");
    @(negedge clk); ce=1;
    idle(2);
    chk(dout<32'h10, "[REQ_TIMER_COUNTDOWN] no count after ce");

    // write zero: stops
    wr(32'h0);
    #1;
    chk(dout===32'h0, "[REQ_TIMER_VALUE_LOAD] zero not loaded");
    idle(8);
    chk(intr===1'b0 && dout===32'h0, "[REQ_RUNNING_CONTROL] ran with zero start");

    // auto-reload
    wr(32'h80000003);
    #1;
    chk(dout===32'h80000003, "[REQ_WB_READ_DATA] auto-reload bit/value readback");
    cnt=0;
    for (i=0;i<30;i=i+1) begin
      idle(1);
      if (intr) cnt=cnt+1;
      chk(dout[31]===1'b1, "[REQ_AUTO_RELOAD_CONFIG] reload bit lost");
      chk(dout[30:0] <= 31'd3, "[REQ_TIMER_RELOAD] value exceeds reload");
    end
    chk(cnt>=3, "[REQ_TIMER_RELOAD] not periodic interrupts");

    // reset clears interrupt/running
    @(negedge clk); rst=1;
    idle(2);
    chk(intr===1'b0, "[REQ_INTERRUPT_GENERATION] reset did not clear int");
    @(negedge clk); rst=0;
    idle(8);
    chk(intr===1'b0, "[REQ_RUNNING_CONTROL] running after reset");
    chk(dout[31]===1'b0, "[REQ_AUTO_RELOAD_CONFIG] reload not cleared by reset");

    // no write when we=0 / stb=0
    @(negedge clk); cyc=1; stb=1; we=0; din=32'h77;
    @(posedge clk); #1;
    chk(ack===1'b1, "[REQ_WB_ACKNOWLEDGE] no ack on read");
    @(negedge clk); cyc=0; stb=0;
    idle(1);
    chk(dout!==32'h77, "[REQ_WB_WRITE_DETECTION] read treated as write");
    @(negedge clk); cyc=0; stb=1; we=1; din=32'h77;
    @(posedge clk); #1;
    chk(dout!==32'h77, "[REQ_WB_WRITE_DETECTION] write without cyc");
    @(negedge clk); stb=0; we=0;

    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
