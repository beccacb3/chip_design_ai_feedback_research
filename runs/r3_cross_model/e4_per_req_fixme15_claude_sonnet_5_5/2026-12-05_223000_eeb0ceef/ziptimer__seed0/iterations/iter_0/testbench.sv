`timescale 1ns/1ps

// ===== Requirement Group: REQ_WB_WRITE_DETECTION =====
module tb_REQ_WB_WRITE_DETECTION;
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

  reg [BW-2:0] exp_val;
  integer i;

  task bus(input c, input s, input w, input [BW-1:0] d);
    begin
      @(negedge i_clk);
      i_wb_cyc = c; i_wb_stb = s; i_wb_we = w; i_wb_data = d;
      @(negedge i_clk);
      i_wb_cyc = 0; i_wb_stb = 0; i_wb_we = 0;
    end
  endtask

  task chk(input [BW-2:0] e, input [255:0] what);
    begin
      @(negedge i_clk);
      if (o_wb_data[BW-2:0] !== e)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] value mismatch %0s: got %h exp %h",
               what, o_wb_data[BW-2:0], e); end
    end
  endtask

  initial begin
    repeat (3) @(negedge i_clk);
    i_rst = 0;
    // asserted write
    bus(1, 1, 1, 32'h0000_1234);
    exp_val = 31'h1234;
    chk(exp_val, "write1");
    if (o_wb_stall !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] stall nonzero"); end
    // deasserted variants: each must not change value
    for (i = 0; i < 7; i = i + 1) begin
      // all combos except 3'b111
      bus(i[2], i[1], i[0], 32'h0000_0777 + i);
      chk(exp_val, "deasserted");
    end
    // another asserted write updates
    bus(1, 1, 1, 32'h0000_0abc);
    exp_val = 31'habc;
    chk(exp_val, "write2");
    // deasserted again
    bus(1, 1, 0, 32'h0000_0055);
    chk(exp_val, "read no write");
    bus(0, 1, 1, 32'h0000_0066);
    chk(exp_val, "no cyc");
    bus(1, 0, 1, 32'h0000_0077);
    chk(exp_val, "no stb");
    // final write
    bus(1, 1, 1, 32'h0000_0321);
    exp_val = 31'h321;
    chk(exp_val, "write3");
    $display("PASS: [REQ_WB_WRITE_DETECTION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_RUNNING_CONTROL =====
module tb_REQ_RUNNING_CONTROL;
    reg __req_done = 1'b0;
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
    begin begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] %0s", m); end end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_AUTO_RELOAD_CONFIG =====
module tb_REQ_AUTO_RELOAD_CONFIG;
    reg __req_done = 1'b0;
  reg clk = 0, rst = 1, ce = 1;
  reg cyc = 0, stb = 0, we = 0;
  reg [31:0] din = 0;
  wire ack0, stall0, int0, ack1, stall1, int1;
  wire [31:0] dout0, dout1;

  ziptimer #(.BW(32), .RELOADABLE(1)) d0(clk, rst, ce, cyc, stb, we, din, ack0, stall0, dout0, int0);
  ziptimer #(.BW(32), .RELOADABLE(0)) d1(clk, rst, ce, cyc, stb, we, din, ack1, stall1, dout1, int1);

  always #5 clk = ~clk;

  task wr(input [31:0] v);
    begin
      @(negedge clk);
      cyc = 1; stb = 1; we = 1; din = v;
      @(negedge clk);
      cyc = 0; stb = 0; we = 0; din = 0;
    end
  endtask

  // count interrupt pulses over n cycles
  task count(input integer n, output integer c0, output integer c1);
    integer i;
    begin
      c0 = 0; c1 = 0;
      for (i = 0; i < n; i = i + 1) begin
        @(posedge clk);
        #1;
        if (int0) c0 = c0 + 1;
        if (int1) c1 = c1 + 1;
      end
    end
  endtask

  integer a, b;

  initial begin
    repeat (3) @(negedge clk);
    rst = 0;
    @(negedge clk);

    // reload enabled, write with bit31 and value 5
    wr(32'h80000005);
    count(60, a, b);
    if (a < 3) begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] reload enabled did not periodically interrupt"); end
    if (b < 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] RELOADABLE=0 no interrupt"); end
    if (b > 2) begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] RELOADABLE=0 reloaded"); end
    if (dout0[31] !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] flag not set in read data"); end
    if (dout1[31] !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] RELOADABLE=0 flag set"); end

    // write without bit31 clears the flag; one-shot
    wr(32'h00000005);
    count(60, a, b);
    if (a < 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] one-shot no interrupt"); end
    if (a > 2) begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] flag not cleared by write, reloaded"); end
    if (dout0[31] !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] flag not cleared in read data"); end

    // set reload again, then zero value write with bit31: flag set, not running
    wr(32'h80000004);
    wr(32'h80000000);
    if (dout0[31] !== 1'b1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] flag not set by zero-value write"); end
    count(30, a, b);
    if (a != 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] interrupt after zero-value write"); end

    // clear flag
    wr(32'h0);
    if (dout0[31] !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_RELOAD_CONFIG] flag not cleared by zero write"); end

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

  task automatic wr(input [BW-1:0] d);
    begin
      @(negedge i_clk);
      i_wb_cyc = 1; i_wb_stb = 1; i_wb_we = 1; i_wb_data = d;
      @(posedge i_clk); #1;
      if (o_wb_ack !== 1'b1)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] no ack on write"); end
      @(negedge i_clk);
      i_wb_cyc = 0; i_wb_stb = 0; i_wb_we = 0;
      @(posedge i_clk); #1;
      if (o_wb_data[BW-2:0] !== d[BW-2:0])
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] value mismatch got %h exp %h",
               o_wb_data[BW-2:0], d[BW-2:0]); end
      if (o_wb_data[BW-1] !== d[BW-1])
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] reload flag mismatch"); end
    end
  endtask

  integer i;
  reg [BW-1:0] vals [0:7];

  initial begin
    vals[0] = 32'h00000064; vals[1] = 32'h80000064;
    vals[2] = 32'h7FFFFFFF; vals[3] = 32'hFFFFFFFF;
    vals[4] = 32'h00000001; vals[5] = 32'h80000001;
    vals[6] = 32'h12345678; vals[7] = 32'h92345678;
    repeat (3) @(negedge i_clk);
    i_rst = 0;
    // load_timer_value, with and without reload flag
    for (i = 0; i < 8; i = i + 1) wr(vals[i]);
    // load_zero_value, over nonzero values
    wr(32'h00000000);
    wr(32'h00000055);
    wr(32'h80000000);
    wr(32'h00000077);
    wr(32'h00000000);
    if (o_wb_stall !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] stall asserted"); end
    $display("PASS: [REQ_TIMER_VALUE_LOAD]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_TIMER_COUNTDOWN =====
module tb_REQ_TIMER_COUNTDOWN;
    reg __req_done = 1'b0;
  reg clk = 0, rst = 1, ce = 0, cyc = 0, stb = 0, we = 0;
  reg [31:0] din = 0;
  wire ack, stall, o_int;
  wire [31:0] dout;
  ziptimer dut(.i_clk(clk), .i_rst(rst), .i_ce(ce), .i_wb_cyc(cyc),
    .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(din),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(dout), .o_int(o_int));
  always #5 clk = ~clk;

  reg [30:0] exp;
  integer i;

  task wr(input [31:0] d);
    begin
      @(negedge clk);
      cyc = 1; stb = 1; we = 1; din = d;
      @(negedge clk);
      cyc = 0; stb = 0; we = 0;
    end
  endtask

  task chk(input [30:0] e, input [255:0] msg);
    begin
      if (dout[30:0] !== e)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] %0s: got %0d exp %0d", msg, dout[30:0], e); end
    end
  endtask

  initial begin
    repeat (2) @(negedge clk);
    rst = 0;
    ce = 1;
    // active countdown
    wr(32'd10);
    // after write cycle edge, value is 10 or 9 depending on ce at the write edge
    // ce was 1 during the write edge: write has priority, so value is 10
    chk(31'd10, "after write");
    exp = 10;
    for (i = 0; i < 9; i = i + 1) begin
      @(negedge clk);
      exp = exp - 1;
      chk(exp, "countdown_active");
    end
    // exp = 1 now; o_int not yet
    // paused: stop ce at value 1
    ce = 0;
    repeat (5) begin
      @(negedge clk);
      chk(31'd1, "countdown_paused");
    end
    // restart with a larger value and pause midway
    ce = 1;
    wr(32'd20);
    chk(31'd20, "after write2");
    exp = 20;
    repeat (3) begin
      @(negedge clk); exp = exp - 1; chk(exp, "active2");
    end
    ce = 0;
    repeat (4) begin
      @(negedge clk); chk(exp, "paused2");
    end
    ce = 1;
    repeat (3) begin
      @(negedge clk); exp = exp - 1; chk(exp, "resume");
    end
    // run to zero
    while (exp > 0) begin
      @(negedge clk); exp = exp - 1; chk(exp, "to zero");
    end
    // suspended on interrupt
    if (o_int !== 1'b1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] int not asserted at zero"); end
    repeat (1) begin
      @(negedge clk);
      chk(31'd0, "suspended_on_int");
    end
    // with int now cleared (no reload) value stays 0 as timer stopped
    repeat (4) begin
      @(negedge clk);
      chk(31'd0, "stays zero");
    end
    $display("PASS: [REQ_TIMER_COUNTDOWN]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_TIMER_RELOAD =====
module tb_REQ_TIMER_RELOAD;
    reg __req_done = 1'b0;
  localparam BW = 32;
  reg clk = 0, rst = 1, ce = 1;
  reg cyc = 0, stb = 0, we = 0;
  reg [BW-1:0] wdata = 0;
  wire ack, stall, oint;
  wire [BW-1:0] rdata;

  ziptimer #(.BW(BW), .RELOADABLE(1)) dut(
    .i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(wdata),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(rdata), .o_int(oint));

  always #5 clk = ~clk;

  task automatic wr(input [BW-1:0] d);
    begin
      @(negedge clk);
      cyc = 1; stb = 1; we = 1; wdata = d;
      @(negedge clk);
      cyc = 0; stb = 0; we = 0;
    end
  endtask

  integer i, cnt, last, first_gap, gap, n;
  reg [30:0] val;

  initial begin
    repeat (3) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);

    // reload_on_zero
    n = 5;
    wr(32'h80000000 | n);
    cnt = 0; last = -1; first_gap = -1;
    for (i = 0; i < 80; i = i + 1) begin
      @(negedge clk);
      val = rdata[30:0];
      if (val > n)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] value exceeded reload value"); end
      if (oint) begin
        cnt = cnt + 1;
        if (last >= 0) begin
          gap = i - last;
          if (gap < 2)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] interrupt gap too small"); end
          if (first_gap < 0) first_gap = gap;
          else if (gap != first_gap)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] inconsistent reload period"); end
        end
        last = i;
      end
    end
    if (cnt < 3)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] no periodic interrupts with auto-reload"); end
    if (rdata[31] !== 1'b1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] auto-reload bit not set"); end

    // no_reload_without_auto
    wr(32'd5);
    cnt = 0;
    for (i = 0; i < 60; i = i + 1) begin
      @(negedge clk);
      if (oint) cnt = cnt + 1;
    end
    if (cnt == 0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] no interrupt in one-shot mode"); end
    if (cnt > 1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] one-shot reloaded/interrupted repeatedly"); end
    if (rdata[30:0] !== 31'd0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] value not zero after one-shot"); end
    if (rdata[31] !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] auto-reload bit unexpectedly set"); end

    $display("PASS: [REQ_TIMER_RELOAD]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_INTERRUPT_GENERATION =====
module tb_REQ_INTERRUPT_GENERATION;
    reg __req_done = 1'b0;
  reg clk = 0, rst = 0, ce = 0, cyc = 0, stb = 0, we = 0;
  reg [31:0] din = 0;
  wire ack, stall, oint;
  wire [31:0] dout;
  ziptimer dut(.i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(din),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(dout), .o_int(oint));
  always #5 clk = ~clk;

  task automatic fail(input [255*8:1] m);
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] %0s", m); end
  endtask

  task automatic wr(input [31:0] v);
    begin
      @(negedge clk);
      cyc = 1; stb = 1; we = 1; din = v;
      @(negedge clk);
      cyc = 0; stb = 0; we = 0; din = 0;
    end
  endtask

  task automatic wait_int(input integer n, output reg got);
    integer i;
    begin
      got = 0;
      for (i = 0; i < n && !got; i = i + 1) begin
        @(negedge clk);
        if (oint === 1'b1) got = 1;
      end
    end
  endtask

  reg got;
  integer k;
  initial begin
    // reset
    rst = 1; ce = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);
    if (oint !== 1'b0) fail("int not clear after reset");

    // asserted
    ce = 1;
    wr(32'd5);
    wait_int(12, got);
    if (!got) fail("interrupt not asserted at terminal count");

    // cleared by no ce
    ce = 0;
    @(negedge clk);
    @(negedge clk);
    if (oint !== 1'b0) fail("interrupt not cleared when ce low");

    // asserted again, cleared by reset
    ce = 1;
    wr(32'd3);
    wait_int(10, got);
    if (!got) fail("interrupt not asserted (second)");
    rst = 1;
    @(negedge clk);
    @(negedge clk);
    if (oint !== 1'b0) fail("interrupt not cleared by reset");
    rst = 0;
    ce = 1;
    repeat (20) begin
      @(negedge clk);
      if (oint !== 1'b0) fail("interrupt after reset while not running");
    end

    // no interrupt without ce
    ce = 0;
    wr(32'd3);
    for (k = 0; k < 15; k = k + 1) begin
      @(negedge clk);
      if (oint !== 1'b0) fail("interrupt asserted with ce low");
    end

    // no early interrupt with large value
    ce = 1;
    wr(32'd100);
    for (k = 0; k < 50; k = k + 1) begin
      @(negedge clk);
      if (oint !== 1'b0) fail("early interrupt");
    end
    wait_int(80, got);
    if (!got) fail("interrupt not asserted for large count");

    // ce toggled low then clears
    ce = 0;
    @(negedge clk);
    @(negedge clk);
    if (oint !== 1'b0) fail("interrupt not cleared by ce low (large)");

    $display("PASS: [REQ_INTERRUPT_GENERATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_WB_ACKNOWLEDGE =====
module tb_REQ_WB_ACKNOWLEDGE;
    reg __req_done = 1'b0;
  reg clk = 0, rst = 0, ce = 1;
  reg cyc = 0, stb = 0, we = 0;
  reg [31:0] data = 0;
  wire ack, stall, o_int;
  wire [31:0] odata;

  ziptimer dut(.i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(data),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(odata), .o_int(o_int));

  always #5 clk = ~clk;

  // Apply inputs at negedge, check ack after next posedge
  task step(input c, input s, input w, input [31:0] d, input r);
    reg exp;
    begin
      @(negedge clk);
      cyc = c; stb = s; we = w; data = d; rst = r;
      exp = c && s;
      @(posedge clk);
      #1;
      if (ack !== exp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack=%b expected %b (cyc=%b stb=%b we=%b rst=%b)",
               ack, exp, c, s, w, r); end
      if (stall !== 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] stall not 0"); end
    end
  endtask

  integer i;
  reg [3:0] rv;
  initial begin
    // initial idle cycles
    step(0,0,0,0,0);
    step(0,0,0,0,0);
    // ack_cycle_strobe: write
    step(1,1,1,32'h100,0);
    // ack drops when idle after strobe
    step(0,0,0,0,0);
    // read
    step(1,1,0,0,0);
    step(0,0,0,0,0);
    // no_ack_no_strobe
    step(1,0,0,0,0);
    step(1,0,1,32'h50,0);
    step(0,1,1,32'h50,0);
    step(0,1,0,0,0);
    step(0,0,1,0,0);
    // back-to-back strobes
    step(1,1,1,32'h200,0);
    step(1,1,0,0,0);
    step(1,1,1,32'h10,0);
    step(1,0,0,0,0);
    // with ce low
    ce = 0;
    step(1,1,0,0,0);
    step(1,0,0,0,0);
    step(1,1,1,32'h20,0);
    ce = 1;
    // with reset asserted
    step(1,1,0,0,1);
    step(1,0,0,0,1);
    step(0,0,0,0,0);
    // random sweep
    for (i = 0; i < 300; i = i + 1) begin
      rv = $random;
      step(rv[0], rv[1], rv[2], {1'b0, 15'd0, $random} & 32'h0000FFFF, (rv[3] && ($random & 3) == 0));
    end
    $display("PASS: [REQ_WB_ACKNOWLEDGE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_WB_STALL =====
module tb_REQ_WB_STALL;
    reg __req_done = 1'b0;
  localparam BW = 32;
  reg i_clk = 0, i_rst = 0, i_ce = 0;
  reg i_wb_cyc = 0, i_wb_stb = 0, i_wb_we = 0;
  reg [BW-1:0] i_wb_data = 0;
  wire o_wb_ack, o_wb_stall, o_int;
  wire [BW-1:0] o_wb_data;

  ziptimer #(.BW(BW), .RELOADABLE(1)) dut(
    .i_clk(i_clk), .i_rst(i_rst), .i_ce(i_ce),
    .i_wb_cyc(i_wb_cyc), .i_wb_stb(i_wb_stb), .i_wb_we(i_wb_we),
    .i_wb_data(i_wb_data),
    .o_wb_ack(o_wb_ack), .o_wb_stall(o_wb_stall),
    .o_wb_data(o_wb_data), .o_int(o_int));

  always #5 i_clk = ~i_clk;

  integer checks = 0;
  task chk(input [255:0] what);
    begin
      checks = checks + 1;
      if (o_wb_stall !== 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] stall not 0 during %0s (val=%b)", what, o_wb_stall); end
    end
  endtask

  // continuous monitor
  always @(negedge i_clk) chk("monitor");

  task bus(input cyc, input stb, input we, input [BW-1:0] d);
    begin
      @(negedge i_clk);
      i_wb_cyc = cyc; i_wb_stb = stb; i_wb_we = we; i_wb_data = d;
      chk("bus drive");
      @(posedge i_clk); #1;
      chk("after posedge");
    end
  endtask

  task idle;
    begin
      bus(0,0,0,0);
    end
  endtask

  integer i;
  initial begin
    // during reset
    @(negedge i_clk); i_rst = 1; chk("reset assert");
    repeat (3) begin @(posedge i_clk); #1; chk("in reset"); end
    // bus activity during reset
    bus(1,1,1,32'h10);
    bus(1,1,0,0);
    @(negedge i_clk); i_rst = 0;
    idle;
    i_ce = 1;
    // write non-reload
    bus(1,1,1,32'h00000005);
    idle;
    repeat (10) begin @(posedge i_clk); #1; chk("counting"); end
    // read
    bus(1,1,0,0);
    idle;
    // write reload
    bus(1,1,1,32'h80000003);
    idle;
    repeat (20) begin @(posedge i_clk); #1; chk("reload running"); end
    // ce off
    i_ce = 0;
    bus(1,1,0,0);
    repeat (3) begin @(posedge i_clk); #1; chk("ce off"); end
    i_ce = 1;
    // stb without cyc, cyc without stb
    bus(0,1,1,32'h7);
    bus(1,0,1,32'h7);
    bus(0,1,0,0);
    // random traffic
    for (i = 0; i < 300; i = i + 1) begin
      @(negedge i_clk);
      i_ce = $random; i_rst = ($random % 40) == 0;
      i_wb_cyc = $random; i_wb_stb = $random; i_wb_we = $random;
      i_wb_data = $random;
      chk("random");
      @(posedge i_clk); #1;
      chk("random post");
    end
    idle;
    if (checks < 100) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] too few checks"); end
    $display("PASS: [REQ_WB_STALL]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_WB_READ_DATA =====
module tb_REQ_WB_READ_DATA;
    reg __req_done = 1'b0;
  reg clk = 0, rst = 1, ce = 0;
  reg cyc = 0, stb = 0, we = 0;
  reg [31:0] din = 0;
  wire ack, stall, intr;
  wire [31:0] dout;

  ziptimer dut(.i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(din),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(dout), .o_int(intr));

  always #5 clk = ~clk;

  task wr(input [31:0] d);
    begin
      @(negedge clk);
      cyc = 1; stb = 1; we = 1; din = d;
      @(negedge clk);
      cyc = 0; stb = 0; we = 0; din = 0;
      @(negedge clk);
    end
  endtask

  task rd_chk(input [31:0] exp, input [127:0] name);
    begin
      @(negedge clk);
      cyc = 1; stb = 1; we = 0;
      @(negedge clk);
      cyc = 0; stb = 0;
      if (dout !== exp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] read mismatch got %h exp %h", dout, exp); end
      @(negedge clk);
      if (dout !== exp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] read unstable got %h exp %h", dout, exp); end
    end
  endtask

  initial begin
    repeat (3) @(negedge clk);
    rst = 0;
    @(negedge clk);
    // zero timer, reload disabled
    wr(32'h0);
    rd_chk(32'h0, "zero");
    // nonzero timer, reload disabled
    wr(32'h12345678);
    rd_chk(32'h12345678, "nz");
    // nonzero, reload enabled
    wr(32'h80001234);
    rd_chk(32'h80001234, "rl");
    // another value, reload disabled
    wr(32'h7FFFFFF0);
    rd_chk(32'h7FFFFFF0, "max");
    // reload enabled
    wr(32'hC0000055);
    rd_chk(32'hC0000055, "rl2");
    if (stall !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] stall nonzero"); end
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
