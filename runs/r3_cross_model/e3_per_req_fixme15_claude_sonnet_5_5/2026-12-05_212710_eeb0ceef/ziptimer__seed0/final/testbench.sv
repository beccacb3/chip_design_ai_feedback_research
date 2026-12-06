`timescale 1ns/1ps

// ===== Requirement Group: REQ_WB_WRITE_DETECTION =====
module tb_REQ_WB_WRITE_DETECTION;
    reg __req_done = 1'b0;
  reg clk = 0, rst = 1, ce = 0, cyc = 0, stb = 0, we = 0;
  reg [31:0] din = 0;
  wire ack, stall, intr;
  wire [31:0] dout;

  ziptimer dut(.i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(din),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(dout), .o_int(intr));

  always #5 clk = ~clk;

  task automatic bus(input c, input s, input w, input [31:0] d);
    begin
      @(negedge clk);
      cyc = c; stb = s; we = w; din = d;
      @(negedge clk);
      cyc = 0; stb = 0; we = 0;
      @(negedge clk);
    end
  endtask

  task automatic expect_val(input [30:0] v, input [127:0] tag);
    begin
      if (dout[30:0] !== v)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] value mismatch exp %h got %h", v, dout[30:0]); end
    end
  endtask

  integer i;
  reg [2:0] cmb;

  initial begin
    repeat (3) @(negedge clk);
    rst = 0;
    @(negedge clk);
    // asserted: all three high
    bus(1, 1, 1, 32'h100);
    expect_val(31'h100, "w1");
    // deasserted: every other combination
    for (i = 0; i < 7; i = i + 1) begin
      cmb = i[2:0];
      bus(cmb[2], cmb[1], cmb[0], 32'h0000_0055 + i);
      expect_val(31'h100, "nw");
    end
    // valid write again takes effect
    bus(1, 1, 1, 32'h200);
    expect_val(31'h200, "w2");
    bus(1, 1, 0, 32'h300);
    expect_val(31'h200, "rd");
    $display("PASS: [REQ_WB_WRITE_DETECTION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_RUNNING_CONTROL =====
module tb_REQ_RUNNING_CONTROL;
    reg __req_done = 1'b0;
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
    if (cnt!=0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_RUNNING_CONTROL] interrupt after writing zero"); end
    if (rdata[30:0]!==31'd0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_RUNNING_CONTROL] value nonzero after zero write"); end

    // start_with_nonzero + stop_on_zero_no_reload
    wr(32'd5);
    seen=0;
    for (i=0;i<20;i=i+1) begin
      @(negedge clk);
      if (oint) seen=1;
    end
    if (!seen) begin if (!__req_done) $fatal(1,"FAIL: [REQ_RUNNING_CONTROL] no interrupt after nonzero start"); end
    // wait for settle then check stopped
    count_ints(5, cnt);
    count_ints(50, cnt);
    if (cnt!=0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_RUNNING_CONTROL] timer kept running after zero without reload"); end
    v0=rdata;
    count_ints(10, cnt);
    v1=rdata;
    if (v0!==v1 || v1[30:0]!==31'd0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_RUNNING_CONTROL] value changed after stop"); end

    // restart after stop with nonzero
    wr(32'd4);
    seen=0;
    for (i=0;i<20;i=i+1) begin
      @(negedge clk);
      if (oint) seen=1;
    end
    if (!seen) begin if (!__req_done) $fatal(1,"FAIL: [REQ_RUNNING_CONTROL] no restart after new nonzero write"); end

    // reset_asserted
    wr(32'd1000);
    @(negedge clk); v0=rdata;
    @(negedge clk); v1=rdata;
    if (v0===v1) begin if (!__req_done) $fatal(1,"FAIL: [REQ_RUNNING_CONTROL] timer not running before reset"); end
    do_reset;
    @(negedge clk); v0=rdata;
    count_ints(20, cnt);
    v1=rdata;
    if (v0!==v1) begin if (!__req_done) $fatal(1,"FAIL: [REQ_RUNNING_CONTROL] value changing after reset"); end
    if (cnt!=0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_RUNNING_CONTROL] interrupt after reset"); end

    $display("PASS: [REQ_RUNNING_CONTROL]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_AUTO_RELOAD_CONFIG =====
module tb_REQ_AUTO_RELOAD_CONFIG;
    reg __req_done = 1'b0;
  reg clk=0, rst=1, ce=1, cyc=0, stb=0, we=0;
  reg [31:0] d=0;
  wire ack0, st0, int0, ack1, st1, int1;
  wire [31:0] o0, o1;
  integer cnt0, cnt1, i;
  reg c_en;
  ziptimer #(.BW(32), .RELOADABLE(1)) d0(clk,rst,ce,cyc,stb,we,d,ack0,st0,o0,int0);
  ziptimer #(.BW(32), .RELOADABLE(0)) d1(clk,rst,ce,cyc,stb,we,d,ack1,st1,o1,int1);
  always #5 clk=~clk;
  always @(posedge clk) begin
    if (c_en) begin
      if (int0===1'b1) cnt0 = cnt0+1;
      if (int1===1'b1) cnt1 = cnt1+1;
    end
  end

  task wr(input [31:0] v);
    begin
      @(negedge clk);
      cyc=1; stb=1; we=1; d=v;
      @(negedge clk);
      cyc=0; stb=0; we=0;
    end
  endtask

  task run(input integer n);
    begin
      cnt0=0; cnt1=0; c_en=1;
      repeat(n) @(negedge clk);
      c_en=0;
    end
  endtask

  initial begin
    c_en=0; cnt0=0; cnt1=0;
    repeat(3) @(negedge clk);
    rst=0;
    // reload enabled write
    wr(32'h80000003);
    #1;
    if (o0[31]!==1'b1) begin if (!__req_done) $fatal(1,"FAIL: [REQ_AUTO_RELOAD_CONFIG] flag not set on reloadable"); end
    if (o1[31]!==1'b0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_AUTO_RELOAD_CONFIG] flag set when RELOADABLE=0"); end
    run(40);
    if (cnt0 < 5) begin if (!__req_done) $fatal(1,"FAIL: [REQ_AUTO_RELOAD_CONFIG] reloadable timer did not repeat"); end
    if (cnt1 > 2) begin if (!__req_done) $fatal(1,"FAIL: [REQ_AUTO_RELOAD_CONFIG] non-reloadable timer repeated"); end
    // write with MSB=0 clears flag: one-shot
    wr(32'h00000003);
    #1;
    if (o0[31]!==1'b0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_AUTO_RELOAD_CONFIG] flag not cleared by write"); end
    run(5); // let any interrupt settle
    run(40);
    if (cnt0 > 0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_AUTO_RELOAD_CONFIG] one-shot kept interrupting"); end
    // re-enable with different value
    wr(32'h80000005);
    run(60);
    if (cnt0 < 5) begin if (!__req_done) $fatal(1,"FAIL: [REQ_AUTO_RELOAD_CONFIG] reload with new value failed"); end
    // reload disabled instance: one-shot over long window
    wr(32'h80000004);
    #1;
    if (o1[31]!==1'b0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_AUTO_RELOAD_CONFIG] disabled flag nonzero"); end
    run(5);
    run(40);
    if (cnt1 > 0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_AUTO_RELOAD_CONFIG] disabled reload repeated"); end
    $display("PASS: [REQ_AUTO_RELOAD_CONFIG]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_TIMER_VALUE_LOAD =====
module tb_REQ_TIMER_VALUE_LOAD;
    reg __req_done = 1'b0;
  localparam BW = 32;
  reg i_clk = 0, i_rst = 1, i_ce = 0;
  reg i_wb_cyc = 0, i_wb_stb = 0, i_wb_we = 0;
  reg [BW-1:0] i_wb_data = 0;
  wire o_wb_ack, o_wb_stall, o_int;
  wire [BW-1:0] o_wb_data;

  ziptimer dut(.i_clk(i_clk), .i_rst(i_rst), .i_ce(i_ce),
    .i_wb_cyc(i_wb_cyc), .i_wb_stb(i_wb_stb), .i_wb_we(i_wb_we),
    .i_wb_data(i_wb_data), .o_wb_ack(o_wb_ack), .o_wb_stall(o_wb_stall),
    .o_wb_data(o_wb_data), .o_int(o_int));

  always #5 i_clk = ~i_clk;

  task do_write(input [BW-1:0] d);
    begin
      @(negedge i_clk);
      i_wb_cyc = 1; i_wb_stb = 1; i_wb_we = 1; i_wb_data = d;
      @(negedge i_clk);
      if (o_wb_ack !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] no ack on write"); end
      i_wb_cyc = 0; i_wb_stb = 0; i_wb_we = 0; i_wb_data = 0;
    end
  endtask

  task check_load(input [BW-1:0] d);
    reg [BW-1:0] exp;
    begin
      do_write(d);
      exp = d;
      if (o_wb_data[BW-2:0] !== exp[BW-2:0])
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] value mismatch got %h exp %h",
               o_wb_data[BW-2:0], exp[BW-2:0]); end
    end
  endtask

  integer i;
  reg [BW-1:0] vals [0:7];
  initial begin
    vals[0] = 32'h00000005; vals[1] = 32'h80000005;
    vals[2] = 32'h00000000; vals[3] = 32'h80000000;
    vals[4] = 32'h7fffffff; vals[5] = 32'hffffffff;
    vals[6] = 32'h2aaaaaaa; vals[7] = 32'h00000001;
    repeat (3) @(negedge i_clk);
    i_rst = 0;
    @(negedge i_clk);
    if (o_wb_stall !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] stall asserted"); end
    for (i = 0; i < 8; i = i + 1) check_load(vals[i]);
    // zero after nonzero
    check_load(32'h00000123);
    check_load(32'h00000000);
    check_load(32'h80000abc);
    check_load(32'h80000000);
    $display("PASS: [REQ_TIMER_VALUE_LOAD]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_TIMER_COUNTDOWN =====
module tb_REQ_TIMER_COUNTDOWN;
    reg __req_done = 1'b0;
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
    if (oint) begin if (!__req_done) $fatal(1,"FAIL: [REQ_TIMER_COUNTDOWN] unexpected int"); end
    for (i=0;i<8;i=i+1) begin
      prev=dout;
      @(negedge clk);
      if (dout !== prev-32'd1)
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_TIMER_COUNTDOWN] no decrement by one when active"); end
    end
    // countdown_paused
    ce=0;
    @(negedge clk);
    hold=dout;
    for (i=0;i<6;i=i+1) begin
      @(negedge clk);
      if (dout !== hold)
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_TIMER_COUNTDOWN] value changed while ce low"); end
    end
    ce=1;
    for (i=0;i<5;i=i+1) begin
      prev=dout;
      @(negedge clk);
      if (dout !== prev-32'd1)
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_TIMER_COUNTDOWN] no decrement after resume"); end
    end
    // countdown_suspended_on_int
    i=0;
    while (!oint && i<100) begin @(negedge clk); i=i+1; end
    if (!oint) begin if (!__req_done) $fatal(1,"FAIL: [REQ_TIMER_COUNTDOWN] int never asserted"); end
    @(negedge clk);
    hold=dout;
    for (i=0;i<5;i=i+1) begin
      @(negedge clk);
      if (dout !== hold)
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_TIMER_COUNTDOWN] value changed while int pending"); end
    end
    $display("PASS: [REQ_TIMER_COUNTDOWN]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_TIMER_RELOAD =====
module tb_REQ_TIMER_RELOAD;
    reg __req_done = 1'b0;
  localparam BW = 32;
  reg clk = 0, rst = 1, ce = 1, cyc = 0, stb = 0, we = 0;
  reg [BW-1:0] din = 0;
  wire ack, stall, intr;
  wire [BW-1:0] dout;

  ziptimer #(.BW(BW), .RELOADABLE(1)) dut(
    .i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(din),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(dout), .o_int(intr));

  always #5 clk = ~clk;

  task automatic wr(input [BW-1:0] d);
    begin
      @(negedge clk);
      cyc = 1; stb = 1; we = 1; din = d;
      @(negedge clk);
      cyc = 0; stb = 0; we = 0; din = 0;
    end
  endtask

  integer cycles, count, last, i;
  integer gaps [0:7];
  integer ng;

  initial begin
    repeat (3) @(negedge clk);
    rst = 0;
    @(negedge clk);

    // Scenario: reload_on_zero
    wr(32'h8000_0000 | 32'd10);
    count = 0; last = 0; ng = 0;
    for (i = 1; i <= 120; i = i + 1) begin
      @(negedge clk);
      if (intr) begin
        if (count > 0 && ng < 8) begin gaps[ng] = i - last; ng = ng + 1; end
        last = i; count = count + 1;
      end
    end
    if (count < 3) begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] too few interrupts with auto-reload: %0d", count); end
    for (i = 1; i < ng; i = i + 1)
      if (gaps[i] != gaps[0])
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] inconsistent reload period"); end
    if (gaps[0] < 8 || gaps[0] > 13)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] reload period %0d not near 10", gaps[0]); end

    // Scenario: no_reload_without_auto
    wr(32'd10);
    count = 0;
    for (i = 1; i <= 120; i = i + 1) begin
      @(negedge clk);
      if (intr) count = count + 1;
    end
    if (count < 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] no interrupt in one-shot mode"); end
    if (count > 2) begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] repeated interrupts without auto-reload: %0d", count); end
    if (intr) begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] interrupt still asserted without reload"); end
    if (dout[30:0] == 31'd10 || dout[30:0] > 31'd10)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] value reloaded without auto-reload: %0d", dout); end

    $display("PASS: [REQ_TIMER_RELOAD]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_INTERRUPT_GENERATION =====
module tb_REQ_INTERRUPT_GENERATION;
    reg __req_done = 1'b0;
  reg clk=0, rst=0, ce=0, cyc=0, stb=0, we=0;
  reg [31:0] din=0;
  wire ack, stall, o_int;
  wire [31:0] dout;
  ziptimer dut(.i_clk(clk),.i_rst(rst),.i_ce(ce),.i_wb_cyc(cyc),.i_wb_stb(stb),
    .i_wb_we(we),.i_wb_data(din),.o_wb_ack(ack),.o_wb_stall(stall),
    .o_wb_data(dout),.o_int(o_int));
  always #5 clk=~clk;

  task wr(input [31:0] d);
    begin
      @(negedge clk);
      cyc=1; stb=1; we=1; din=d;
      @(negedge clk);
      cyc=0; stb=0; we=0;
    end
  endtask

  // wait for interrupt, up to max clocks; returns count (-1 if none)
  task wait_int(input integer max, output integer n);
    integer i;
    begin
      n=-1;
      for (i=1;i<=max && n<0;i=i+1) begin
        @(negedge clk);
        if (o_int===1'b1) n=i;
      end
    end
  endtask

  integer n;
  initial begin
    rst=1; ce=0;
    repeat(3) @(negedge clk);
    rst=0;
    @(negedge clk);

    // interrupt_asserted
    ce=1;
    wr(32'h5);
    wait_int(10,n);
    if (n<0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INTERRUPT_GENERATION] no interrupt at terminal count"); end
    // pulse in one-shot mode
    @(negedge clk); @(negedge clk);
    if (o_int!==1'b0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INTERRUPT_GENERATION] interrupt not cleared after pulse"); end

    // too-early check
    wr(32'h8);
    wait_int(10,n);
    if (n<0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INTERRUPT_GENERATION] no interrupt for 8"); end
    if (n<6) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INTERRUPT_GENERATION] interrupt too early"); end

    // cleared by no ce
    wr(32'h4);
    wait_int(10,n);
    if (n<0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INTERRUPT_GENERATION] no interrupt before ce test"); end
    ce=0;
    @(negedge clk);
    if (o_int!==1'b0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INTERRUPT_GENERATION] interrupt not cleared with ce low"); end
    repeat(5) begin
      @(negedge clk);
      if (o_int!==1'b0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INTERRUPT_GENERATION] interrupt asserted with ce low"); end
    end

    // cleared by reset
    ce=1;
    wr(32'h4);
    wait_int(10,n);
    if (n<0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INTERRUPT_GENERATION] no interrupt before reset test"); end
    rst=1;
    @(negedge clk);
    if (o_int!==1'b0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INTERRUPT_GENERATION] interrupt not cleared by reset"); end
    rst=0;
    repeat(5) begin
      @(negedge clk);
      if (o_int!==1'b0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_INTERRUPT_GENERATION] interrupt after reset without start"); end
    end

    $display("PASS: [REQ_INTERRUPT_GENERATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_WB_ACKNOWLEDGE =====
module tb_REQ_WB_ACKNOWLEDGE;
    reg __req_done = 1'b0;
  reg clk = 0, rst = 0, ce = 1;
  reg cyc = 0, stb = 0, we = 0;
  reg [31:0] din = 0;
  wire ack, stall, oint;
  wire [31:0] dout;
  reg exp_ack;
  integer i;

  ziptimer dut(.i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(din),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(dout), .o_int(oint));

  always #5 clk = ~clk;

  // reference model: sampled at posedge
  always @(posedge clk) begin
    if (rst) exp_ack <= 0;
    else exp_ack <= cyc && stb;
  end

  task chk(input [255:0] what);
    begin
      if (ack !== exp_ack)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack mismatch exp=%b got=%b (%0s)", exp_ack, ack, what); end
      if (stall !== 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] stall not 0"); end
    end
  endtask

  // apply inputs at negedge, check after next posedge settles
  task cycle(input c, input s, input w, input [31:0] d, input e, input [255:0] what);
    begin
      @(negedge clk);
      cyc = c; stb = s; we = w; din = d; ce = e;
      @(posedge clk);
      #1;
      chk(what);
    end
  endtask

  initial begin
    exp_ack = 0;
    // reset
    @(negedge clk); rst = 1;
    @(posedge clk); #1;
    @(negedge clk); rst = 0;
    cycle(0,0,0,0,1,"idle");
    if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack not 0 after reset/idle"); end

    // write strobe -> ack next cycle, then drop
    cycle(1,1,1,32'h0000_0010,1,"write");
    if (ack !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] no ack after write"); end
    cycle(0,0,0,0,1,"after write");
    if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack stuck after write"); end

    // read strobe
    cycle(1,1,0,0,1,"read");
    if (ack !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] no ack after read"); end
    cycle(1,0,0,0,1,"cyc only");
    if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack stuck after read"); end

    // no ack without strobe / cyc
    cycle(1,0,1,32'h5,1,"cyc no stb we");
    if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack without strobe"); end
    cycle(0,1,1,32'h5,1,"stb no cyc");
    if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack without cyc"); end
    cycle(0,0,0,0,1,"idle2");
    if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack when idle"); end

    // ack independent of ce
    cycle(1,1,0,0,0,"read ce0");
    if (ack !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] no ack with ce low"); end
    cycle(1,1,1,32'h8000_0003,0,"write ce0");
    if (ack !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] no ack on write with ce low"); end

    // back-to-back
    for (i = 0; i < 4; i = i + 1) begin
      cycle(1,1,i[0],32'h20+i,1,"b2b");
      if (ack !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] b2b ack missing"); end
    end
    cycle(0,0,0,0,1,"idle3");
    if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack after b2b"); end

    // reset clears ack
    @(negedge clk); cyc = 1; stb = 1; we = 0;
    @(posedge clk); #1;
    @(negedge clk); rst = 1; cyc = 0; stb = 0;
    @(posedge clk); #1;
    if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack not cleared by reset"); end
    @(negedge clk); rst = 0;
    @(posedge clk); #1;

    // random phase
    for (i = 0; i < 300; i = i + 1)
      cycle($random, $random, $random, $random & 32'h0000_00ff, $random, "random");

    $display("PASS: [REQ_WB_ACKNOWLEDGE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_WB_STALL =====
module tb_REQ_WB_STALL;
    reg __req_done = 1'b0;
  localparam BW = 32;
  reg clk = 0, rst = 0, ce = 0, cyc = 0, stb = 0, we = 0;
  reg [BW-1:0] wdata = 0;
  wire ack, stall, o_int;
  wire [BW-1:0] rdata;
  integer i;
  integer checks = 0;

  ziptimer #(.BW(BW), .RELOADABLE(1)) dut (
    .i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(wdata),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(rdata), .o_int(o_int));

  always #5 clk = ~clk;

  // Check stall at negedge, away from the posedge sampling
  always @(negedge clk) begin
    checks = checks + 1;
    if (stall !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall not 0 (value %b) at %0t", stall, $time); end
  end

  task bus(input c, input s, input w, input [BW-1:0] d, input e);
    begin
      @(negedge clk);
      cyc = c; stb = s; we = w; wdata = d; ce = e;
      @(negedge clk);
      #1;
      if (stall !== 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] stall asserted during bus op"); end
    end
  endtask

  initial begin
    #1;
    if (stall !== 1'b0 && stall !== 1'bx)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] stall nonzero before reset"); end
    // Reset asserted
    rst = 1;
    repeat (3) @(negedge clk);
    if (stall !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] stall during reset"); end
    rst = 0;
    // Idle
    bus(0,0,0,0,0);
    // Write one-shot timer
    bus(1,1,1,32'd5,1);
    bus(0,0,0,0,1);
    // Read
    bus(1,1,0,0,1);
    // Write with auto-reload (MSB set)
    bus(1,1,1,32'h80000004,1);
    bus(0,0,0,0,1);
    repeat (20) bus(1,1,0,0,1);
    // Back-to-back writes
    for (i = 0; i < 8; i = i + 1) bus(1,1,1,i*3+1,1);
    // CE low
    bus(1,1,1,32'd3,0);
    bus(1,1,0,0,0);
    // Let the timer expire
    bus(1,1,1,32'd2,1);
    bus(0,0,0,0,1);
    repeat (10) bus(0,0,0,0,1);
    // Reset mid-operation
    rst = 1;
    bus(1,1,1,32'd7,1);
    rst = 0;
    // Random traffic
    for (i = 0; i < 300; i = i + 1)
      bus($random, $random, $random, $random, $random);
    bus(0,0,0,0,0);
    if (checks < 100) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] too few checks"); end
    $display("PASS: [REQ_WB_STALL]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_WB_READ_DATA =====
module tb_REQ_WB_READ_DATA;
    reg __req_done = 1'b0;
  localparam BW = 32;
  reg i_clk = 0, i_rst = 1, i_ce = 0;
  reg i_wb_cyc = 0, i_wb_stb = 0, i_wb_we = 0;
  reg [BW-1:0] i_wb_data = 0;
  wire o_wb_ack, o_wb_stall, o_int;
  wire [BW-1:0] o_wb_data;

  ziptimer dut(.i_clk(i_clk), .i_rst(i_rst), .i_ce(i_ce),
    .i_wb_cyc(i_wb_cyc), .i_wb_stb(i_wb_stb), .i_wb_we(i_wb_we),
    .i_wb_data(i_wb_data), .o_wb_ack(o_wb_ack), .o_wb_stall(o_wb_stall),
    .o_wb_data(o_wb_data), .o_int(o_int));

  always #5 i_clk = ~i_clk;

  task write(input [BW-1:0] d);
    begin
      @(negedge i_clk);
      i_wb_cyc = 1; i_wb_stb = 1; i_wb_we = 1; i_wb_data = d; i_ce = 0;
      @(negedge i_clk);
      i_wb_cyc = 0; i_wb_stb = 0; i_wb_we = 0; i_wb_data = 0;
      @(negedge i_clk);
    end
  endtask

  task check(input [BW-1:0] exp, input [255:0] name);
    begin
      // read with bus idle and ce low: value held
      @(negedge i_clk);
      if (o_wb_data !== exp) begin
        $display("%0s: got %h exp %h", name, o_wb_data, exp);
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] read data mismatch"); end
      end
    end
  endtask

  integer i;
  reg [BW-1:0] vals [0:5];
  initial begin
    vals[0] = 32'h0000_0000;
    vals[1] = 32'h0000_1234;
    vals[2] = 32'h7FFF_FFFF;
    vals[3] = 32'h8000_0000;
    vals[4] = 32'h8000_5678;
    vals[5] = 32'hFFFF_FFFF;
    repeat (3) @(negedge i_clk);
    i_rst = 0;
    for (i = 0; i < 6; i = i + 1) begin
      write(vals[i]);
      check(vals[i], "write-read");
    end
    // reload disabled with nonzero value, then zero with reload
    write(32'h0000_0001); check(32'h0000_0001, "nz noreload");
    write(32'h8000_0000); check(32'h8000_0000, "zero reload");
    write(32'h0000_0000); check(32'h0000_0000, "zero noreload");
    write(32'h0000_00AA); check(32'h0000_00AA, "AA");
    $display("PASS: [REQ_WB_READ_DATA]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module ziptimer_combined_tb;
    tb_REQ_WB_WRITE_DETECTION u_REQ_WB_WRITE_DETECTION();
    tb_REQ_RUNNING_CONTROL u_REQ_RUNNING_CONTROL();
    tb_REQ_AUTO_RELOAD_CONFIG u_REQ_AUTO_RELOAD_CONFIG();
    tb_REQ_TIMER_VALUE_LOAD u_REQ_TIMER_VALUE_LOAD();
    tb_REQ_TIMER_COUNTDOWN u_REQ_TIMER_COUNTDOWN();
    tb_REQ_TIMER_RELOAD u_REQ_TIMER_RELOAD();
    tb_REQ_INTERRUPT_GENERATION u_REQ_INTERRUPT_GENERATION();
    tb_REQ_WB_ACKNOWLEDGE u_REQ_WB_ACKNOWLEDGE();
    tb_REQ_WB_STALL u_REQ_WB_STALL();
    tb_REQ_WB_READ_DATA u_REQ_WB_READ_DATA();

    initial begin
        wait (u_REQ_WB_WRITE_DETECTION.__req_done && u_REQ_RUNNING_CONTROL.__req_done && u_REQ_AUTO_RELOAD_CONFIG.__req_done && u_REQ_TIMER_VALUE_LOAD.__req_done && u_REQ_TIMER_COUNTDOWN.__req_done && u_REQ_TIMER_RELOAD.__req_done && u_REQ_INTERRUPT_GENERATION.__req_done && u_REQ_WB_ACKNOWLEDGE.__req_done && u_REQ_WB_STALL.__req_done && u_REQ_WB_READ_DATA.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
