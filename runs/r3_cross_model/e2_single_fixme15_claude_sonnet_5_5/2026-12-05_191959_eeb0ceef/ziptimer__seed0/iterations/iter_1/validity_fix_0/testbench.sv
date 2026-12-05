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

  task chk(input cond, input [511:0] msg);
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

  // run n cycles, count interrupt cycles
  task run_cnt(input integer n);
    integer k;
    begin
      cnt = 0;
      for (k=0;k<n;k=k+1) begin @(posedge clk); #1; if (intr === 1'b1) cnt=cnt+1; end
    end
  endtask

  initial begin
    // reset
    rst=1; ce=1;
    idle(3);
    @(negedge clk); rst=0;
    idle(2);
    chk(ack === 1'b0, "[REQ_WB_ACKNOWLEDGE] ack without strobe");
    chk(intr === 1'b0, "[REQ_INTERRUPT_GENERATION] int after reset");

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
    run_cnt(10);
    chk(cnt>=1, "[REQ_INTERRUPT_GENERATION] no interrupt at zero");
    chk(intr===1'b0, "[REQ_RUNNING_CONTROL] int not cleared / timer not stopped");
    chk(dout===32'h0, "[REQ_RUNNING_CONTROL] timer not zero after one-shot");
    run_cnt(8);
    chk(cnt==0, "[REQ_RUNNING_CONTROL] int re-fired without reload");
    chk(dout===32'h0, "[REQ_RUNNING_CONTROL] timer moved after stop");

    // pause: ce low before write so the timer stays frozen
    @(negedge clk); ce=0;
    wr(32'h10);
    #1;
    chk(dout===32'h10, "[REQ_TIMER_VALUE_LOAD] 0x10 not loaded");
    run_cnt(6);
    chk(dout===32'h10, "[REQ_TIMER_COUNTDOWN] counted with ce low");
    chk(cnt==0, "[REQ_INTERRUPT_GENERATION] int with ce low");
    @(negedge clk); ce=1;
    idle(3);
    chk(dout<32'h10, "[REQ_TIMER_COUNTDOWN] no count after ce");
    // pause again mid-count: value must hold
    @(negedge clk); ce=0;
    idle(1);
    prev = dout;
    idle(4);
    chk(dout===prev, "[REQ_TIMER_COUNTDOWN] value changed while ce low");
    @(negedge clk); ce=1;

    // write zero: stops
    wr(32'h0);
    #1;
    chk(dout===32'h0, "[REQ_TIMER_VALUE_LOAD] zero not loaded");
    run_cnt(8);
    chk(cnt==0 && dout===32'h0, "[REQ_RUNNING_CONTROL] ran with zero start");

    // read data, non-reload, ce low
    @(negedge clk); ce=0;
    wr(32'h20);
    #1;
    chk(dout===32'h20, "[REQ_WB_READ_DATA] non-reload readback");
    chk(dout[31]===1'b0, "[REQ_AUTO_RELOAD_CONFIG] reload bit set for non-reload write");

    // reload bit with zero value: flag set, not running
    wr(32'h80000000);
    #1;
    chk(dout===32'h80000000, "[REQ_WB_READ_DATA] reload bit with zero value");
    idle(4);
    chk(dout===32'h80000000 && intr===1'b0, "[REQ_RUNNING_CONTROL] ran with zero value");
    @(negedge clk); ce=1;
    idle(4);
    chk(dout===32'h80000000 && intr===1'b0, "[REQ_RUNNING_CONTROL] ran with zero value ce");

    // auto-reload
    wr(32'h80000003);
    #1;
    chk(dout===32'h80000003, "[REQ_WB_READ_DATA] auto-reload bit/value readback");
    cnt=0;
    for (i=0;i<30;i=i+1) begin
      idle(1);
      if (intr===1'b1) cnt=cnt+1;
      chk(dout[31]===1'b1, "[REQ_AUTO_RELOAD_CONFIG] reload bit lost");
      chk(dout[30:0] <= 31'd3, "[REQ_TIMER_RELOAD] value exceeds reload");
    end
    chk(cnt>=3, "[REQ_TIMER_RELOAD] not periodic interrupts");
    // value must reload to 3 at some point after an interrupt
    prev = 0;
    for (i=0;i<12;i=i+1) begin
      idle(1);
      if (dout[30:0]===31'd3) prev = prev + 1;
    end
    chk(prev>=1, "[REQ_TIMER_RELOAD] value never reloaded to 3");

    // ce low clears interrupt
    cnt = 0;
    for (i=0;i<12 && cnt==0;i=i+1) begin
      idle(1);
      if (intr===1'b1) cnt=1;
    end
    @(negedge clk); ce=0;
    idle(3);
    chk(intr===1'b0, "[REQ_INTERRUPT_GENERATION] int not cleared with ce low");
    @(negedge clk); ce=1;

    // reset clears interrupt/running
    idle(3);
    @(negedge clk); rst=1;
    idle(2);
    chk(intr===1'b0, "[REQ_INTERRUPT_GENERATION] reset did not clear int");
    @(negedge clk); rst=0;
    idle(2);
    prev = dout;
    run_cnt(10);
    chk(cnt==0, "[REQ_RUNNING_CONTROL] int after reset");
    chk(dout===prev, "[REQ_RUNNING_CONTROL] running after reset");

    // clear config via legal write
    wr(32'h0);
    #1;
    chk(dout===32'h0, "[REQ_AUTO_RELOAD_CONFIG] flag not cleared by write");

    // non-write bus accesses must not modify the timer
    @(negedge clk); cyc=1; stb=1; we=0; din=32'h77;
    @(posedge clk); #1;
    chk(ack===1'b1, "[REQ_WB_ACKNOWLEDGE] no ack on read");
    @(negedge clk); cyc=0; stb=0;
    idle(1);
    chk(dout===32'h0, "[REQ_WB_WRITE_DETECTION] read treated as write");
    chk(ack===1'b0, "[REQ_WB_ACKNOWLEDGE] ack stuck after strobe low");
    @(negedge clk); cyc=0; stb=1; we=1; din=32'h77;
    @(posedge clk); #1;
    chk(dout===32'h0, "[REQ_WB_WRITE_DETECTION] write without cyc");
    chk(ack===1'b0, "[REQ_WB_ACKNOWLEDGE] ack without cyc");
    @(negedge clk); stb=0; cyc=1; we=1; din=32'h77;
    @(posedge clk); #1;
    chk(dout===32'h0, "[REQ_WB_WRITE_DETECTION] write without stb");
    @(negedge clk); cyc=0; we=0;
    idle(2);
    chk(dout===32'h0, "[REQ_WB_WRITE_DETECTION] timer changed without write");

    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
