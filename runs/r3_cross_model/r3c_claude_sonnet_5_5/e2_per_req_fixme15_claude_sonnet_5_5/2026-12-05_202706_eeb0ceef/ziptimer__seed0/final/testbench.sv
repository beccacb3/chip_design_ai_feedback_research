`timescale 1ns/1ps

// ===== Requirement Group: REQ_WB_WRITE_DETECTION =====
module tb_REQ_WB_WRITE_DETECTION;
    reg __req_done = 1'b0;
  reg clk = 0, rst = 0, ce = 0, cyc = 0, stb = 0, we = 0;
  reg [31:0] din = 0;
  wire ack, stall, intr;
  wire [31:0] dout;

  ziptimer dut(.i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(din),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(dout), .o_int(intr));

  always #5 clk = ~clk;

  task bus(input c, input s, input w, input [31:0] d);
    begin
      @(negedge clk);
      cyc = c; stb = s; we = w; din = d;
      @(negedge clk);
      cyc = 0; stb = 0; we = 0; din = 0;
      @(negedge clk);
    end
  endtask

  task chk(input [30:0] exp, input [255:0] what);
    begin
      if (dout[30:0] !== exp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] value mismatch %0h exp %0h", dout[30:0], exp); end
    end
  endtask

  integer i;
  initial begin
    @(negedge clk);
    rst = 1;
    @(negedge clk);
    @(negedge clk);
    rst = 0;
    @(negedge clk);
    if (stall !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] stall nonzero"); end
    // asserted write
    bus(1, 1, 1, 32'h00001000);
    chk(31'h1000, "write1");
    // deasserted combinations
    for (i = 0; i < 7; i = i + 1) begin
      bus(i[2], i[1], i[0], 32'h00000555);
      chk(31'h1000, "nowrite");
    end
    // another asserted write
    bus(1, 1, 1, 32'h00000234);
    chk(31'h234, "write2");
    // deasserted again after
    bus(1, 1, 0, 32'h00000777);
    chk(31'h234, "read-like");
    bus(0, 1, 1, 32'h00000777);
    chk(31'h234, "nocyc");
    if (stall !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] stall nonzero"); end
    $display("PASS: [REQ_WB_WRITE_DETECTION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_RUNNING_CONTROL =====
module tb_REQ_RUNNING_CONTROL;
    reg __req_done = 1'b0;
  reg clk = 0, rst = 0, ce = 1, cyc = 0, stb = 0, we = 0;
  reg [31:0] din = 0;
  wire ack, stall, intr;
  wire [31:0] dout;
  ziptimer dut(.i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(din),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(dout), .o_int(intr));
  always #5 clk = ~clk;

  integer i, seen;
  reg [31:0] v1, v2;

  task wr(input [31:0] d);
    begin
      @(negedge clk);
      cyc = 1; stb = 1; we = 1; din = d;
      @(negedge clk);
      cyc = 0; stb = 0; we = 0;
    end
  endtask

  task do_reset;
    begin
      @(negedge clk); rst = 1;
      @(negedge clk); @(negedge clk);
      rst = 0;
    end
  endtask

  initial begin
    do_reset;
    repeat (3) @(negedge clk);

    // start_with_nonzero
    wr(32'd6);
    v1 = dout;
    if (v1 == 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] value zero after nonzero write"); end
    seen = 0;
    for (i = 0; i < 30; i = i + 1) begin
      @(negedge clk);
      if (intr) seen = seen + 1;
    end
    if (seen == 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] no interrupt after nonzero start"); end

    // stop_on_zero_no_reload
    seen = 0;
    for (i = 0; i < 100; i = i + 1) begin
      @(negedge clk);
      if (intr) seen = seen + 1;
    end
    if (seen != 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] timer kept running after zero without reload"); end
    if (dout != 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] value not zero after stop"); end

    // start_with_zero
    do_reset;
    wr(32'd0);
    seen = 0;
    for (i = 0; i < 40; i = i + 1) begin
      @(negedge clk);
      if (intr) seen = seen + 1;
    end
    if (seen != 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] interrupt after zero write"); end
    if (dout != 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] value nonzero after zero write"); end

    // reset_asserted
    wr(32'd1000);
    repeat (5) @(negedge clk);
    v1 = dout;
    @(negedge clk);
    v2 = dout;
    if (v2 >= v1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] timer not counting before reset"); end
    do_reset;
    if (intr) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] int set after reset"); end
    repeat (2) @(negedge clk);
    v1 = dout;
    repeat (5) @(negedge clk);
    v2 = dout;
    if (v1 != v2) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] timer still running after reset"); end
    if (intr) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] int after reset period"); end

    $display("PASS: [REQ_RUNNING_CONTROL]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_AUTO_RELOAD_CONFIG =====
module tb_REQ_AUTO_RELOAD_CONFIG;
    reg __req_done = 1'b0;
  reg clk=0, rst=1, ce=0, cyc=0, stb=0, we=0;
  reg [31:0] wd=0;
  wire ack1, st1, int1, ack0, st0, int0;
  wire [31:0] rd1, rd0;
  ziptimer #(.BW(32),.RELOADABLE(1)) d1(clk,rst,ce,cyc,stb,we,wd,ack1,st1,rd1,int1);
  ziptimer #(.BW(32),.RELOADABLE(0)) d0(clk,rst,ce,cyc,stb,we,wd,ack0,st0,rd0,int0);
  always #5 clk=~clk;

  integer c1, c0;

  task wr(input [31:0] d);
    begin
      @(negedge clk); cyc=1; stb=1; we=1; wd=d;
      @(negedge clk); cyc=0; stb=0; we=0;
    end
  endtask

  task run(input [31:0] d, input integer exp1, input integer exp0, input bit atleast);
    integer i;
    begin
      ce=0;
      @(negedge clk); rst=1;
      @(negedge clk); rst=0;
      wr(d);
      // read-back MSB check
      @(negedge clk); cyc=1; stb=1; we=0;
      @(negedge clk); cyc=0; stb=0;
      if (rd0[31] !== 1'b0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_AUTO_RELOAD_CONFIG] RELOADABLE=0 reload flag set"); end
      if (rd1[31] !== d[31]) begin if (!__req_done) $fatal(1,"FAIL: [REQ_AUTO_RELOAD_CONFIG] reload flag mismatch"); end
      c1=0; c0=0; ce=1;
      for (i=0;i<80;i=i+1) begin
        @(posedge clk); #1;
        if (int1===1'b1) c1=c1+1;
        if (int0===1'b1) c0=c0+1;
      end
      ce=0;
      if (atleast) begin
        if (c1 < exp1) begin if (!__req_done) $fatal(1,"FAIL: [REQ_AUTO_RELOAD_CONFIG] reload enabled: too few interrupts"); end
      end else begin
        if (c1 != exp1) begin if (!__req_done) $fatal(1,"FAIL: [REQ_AUTO_RELOAD_CONFIG] interrupt count mismatch with reload clear"); end
      end
      if (c0 != exp0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_AUTO_RELOAD_CONFIG] RELOADABLE=0 must not reload"); end
    end
  endtask

  initial begin
    // reload_enabled_write
    run(32'h80000004, 3, 1, 1);
    // reload_disabled_write (MSB clear)
    run(32'h00000004, 1, 1, 0);
    // flag updated on every write: set then clear
    run(32'h80000003, 3, 1, 1);
    run(32'h00000005, 1, 1, 0);
    $display("PASS: [REQ_AUTO_RELOAD_CONFIG]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_TIMER_VALUE_LOAD =====
module tb_REQ_TIMER_VALUE_LOAD;
    reg __req_done = 1'b0;
  reg clk=0, rst=0, ce=0, cyc=0, stb=0, we=0;
  reg [31:0] din=0;
  wire ack, stall, intr;
  wire [31:0] dout;
  ziptimer dut(.i_clk(clk),.i_rst(rst),.i_ce(ce),.i_wb_cyc(cyc),.i_wb_stb(stb),
    .i_wb_we(we),.i_wb_data(din),.o_wb_ack(ack),.o_wb_stall(stall),
    .o_wb_data(dout),.o_int(intr));
  always #5 clk=~clk;

  task wr(input [31:0] d);
    begin
      @(negedge clk);
      cyc=1; stb=1; we=1; din=d;
      @(negedge clk);
      cyc=0; stb=0; we=0;
      @(negedge clk);
    end
  endtask

  task chk(input [31:0] d);
    begin
      wr(d);
      if (dout[30:0] !== d[30:0])
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] value %h expected low bits of %h", dout, d); end
      if (dout[31] !== d[31])
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] reload flag wrong for write %h", d); end
      if (stall !== 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] stall asserted"); end
    end
  endtask

  integer i;
  reg [31:0] vals [0:7];
  initial begin
    vals[0]=32'h00000005; vals[1]=32'h12345678; vals[2]=32'h7FFFFFFF;
    vals[3]=32'h00000001; vals[4]=32'h80000010; vals[5]=32'hFFFFFFFF;
    vals[6]=32'h00000000; vals[7]=32'h80000000;
    rst=1; repeat(3) @(negedge clk); rst=0; @(negedge clk);
    // load_timer_value, with and without reload flag
    for (i=0;i<6;i=i+1) chk(vals[i]);
    // load_zero_value, with and without reload flag
    chk(vals[6]);
    chk(32'h0000ABCD);
    chk(vals[7]);
    chk(32'h0);
    // ack check
    @(negedge clk); cyc=1; stb=1; we=1; din=32'h42;
    @(posedge clk); #1;
    if (ack !== 1'b1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] no ack on write"); end
    @(negedge clk); cyc=0; stb=0; we=0;
    $display("PASS: [REQ_TIMER_VALUE_LOAD]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_TIMER_COUNTDOWN =====
module tb_REQ_TIMER_COUNTDOWN;
    reg __req_done = 1'b0;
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
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] %0s", m); end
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
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_TIMER_RELOAD =====
module tb_REQ_TIMER_RELOAD;
    reg __req_done = 1'b0;
  localparam BW = 32;
  reg clk = 0, rst = 1, ce = 0, cyc = 0, stb = 0, we = 0;
  reg [BW-1:0] din = 0;
  wire ack, stall, o_int;
  wire [BW-1:0] dout;

  ziptimer #(.BW(BW), .RELOADABLE(1)) dut(
    .i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(din),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(dout), .o_int(o_int));

  always #5 clk = ~clk;

  integer cnt, i, last, gap, firstgap;
  reg [BW-1:0] v1;

  task wr(input [BW-1:0] d);
    begin
      @(negedge clk);
      cyc = 1; stb = 1; we = 1; din = d;
      @(negedge clk);
      cyc = 0; stb = 0; we = 0; din = 0;
    end
  endtask

  initial begin
    repeat (3) @(negedge clk);
    rst = 0;
    ce = 1;
    @(negedge clk);

    // reload_on_zero
    wr((32'h1 << (BW-1)) | 32'd5);
    cnt = 0; last = -1; firstgap = -1;
    for (i = 0; i < 40; i = i + 1) begin
      @(negedge clk);
      if (o_int) begin
        cnt = cnt + 1;
        if (last >= 0) begin
          gap = i - last;
          if (firstgap < 0) firstgap = gap;
          else if (gap != firstgap)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] uneven reload period"); end
        end
        last = i;
      end
    end
    if (cnt < 4)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] timer did not reload periodically, ints=%0d", cnt); end
    if (firstgap < 2)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] reload period too short"); end

    // no_reload_without_auto
    wr(32'd5);
    cnt = 0;
    for (i = 0; i < 40; i = i + 1) begin
      @(negedge clk);
      if (o_int) cnt = cnt + 1;
    end
    if (cnt != 1)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] expected exactly 1 int without auto-reload, got %0d", cnt); end
    if (dout[BW-2:0] !== 0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] value not zero after one-shot"); end
    v1 = dout;
    repeat (10) begin
      @(negedge clk);
      if (o_int) begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] unexpected int after one-shot"); end
      if (dout !== v1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] value changed after one-shot"); end
    end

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
  ziptimer dut(.i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(din),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(dout), .o_int(o_int));
  always #5 clk = ~clk;

  task wr(input [31:0] d);
    begin
      @(negedge clk);
      cyc=1; stb=1; we=1; din=d;
      @(negedge clk);
      cyc=0; stb=0; we=0; din=0;
    end
  endtask

  task wait_int(input integer maxc, output reg got);
    integer i;
    begin
      got=0;
      for (i=0;i<maxc && !got;i=i+1) begin
        @(negedge clk);
        if (o_int) got=1;
      end
    end
  endtask

  reg got;
  integer k;
  initial begin
    ce=0;
    rst=1;
    repeat(3) @(negedge clk);
    rst=0;
    @(negedge clk);
    // no spurious interrupt
    ce=1;
    repeat(5) begin
      @(negedge clk);
      if (o_int) begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] spurious interrupt after reset"); end
    end
    // interrupt asserted
    wr(32'd4);
    wait_int(12, got);
    if (!got) begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] interrupt not asserted at terminal count"); end
    // cleared by no ce
    ce=0;
    repeat(2) @(negedge clk);
    if (o_int) begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] interrupt not cleared when ce low"); end
    // re-generate and clear by reset
    ce=1;
    wr(32'd3);
    wait_int(12, got);
    if (!got) begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] second interrupt not asserted"); end
    rst=1;
    @(negedge clk);
    @(negedge clk);
    if (o_int) begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] interrupt not cleared by reset"); end
    rst=0;
    for (k=0;k<5;k=k+1) begin
      @(negedge clk);
      if (o_int) begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] interrupt reappeared after reset"); end
    end
    $display("PASS: [REQ_INTERRUPT_GENERATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_WB_ACKNOWLEDGE =====
module tb_REQ_WB_ACKNOWLEDGE;
    reg __req_done = 1'b0;
  reg clk = 0, rst = 1, ce = 1;
  reg cyc = 0, stb = 0, we = 0;
  reg [31:0] data = 0;
  wire ack, stall, o_int;
  wire [31:0] odata;

  ziptimer dut(.i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(data),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(odata), .o_int(o_int));

  always #5 clk = ~clk;

  // Drive inputs at a negedge, check ack at the next negedge
  // (after the intervening posedge has registered it).
  task cycle(input c, input s, input w, input [31:0] d, input exp);
    begin
      @(negedge clk);
      cyc = c; stb = s; we = w; data = d;
      @(negedge clk);
      if (ack !== exp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack=%b expected %b (cyc=%b stb=%b we=%b)", ack, exp, c, s, w); end
      if (stall !== 1'b0)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] stall not 0"); end
    end
  endtask

  integer i;
  initial begin
    repeat (3) @(negedge clk);
    rst = 0;
    // write strobe -> ack next cycle
    cycle(1, 1, 1, 32'h0000_1000, 1);
    // idle -> ack drops
    cycle(0, 0, 0, 0, 0);
    // read strobe -> ack
    cycle(1, 1, 0, 0, 1);
    // cyc without strobe -> no ack
    cycle(1, 0, 0, 0, 0);
    cycle(1, 0, 1, 32'h55, 0);
    // back-to-back strobes
    for (i = 0; i < 4; i = i + 1)
      cycle(1, 1, i[0], 32'h0000_2000 + i, 1);
    // ack deasserts after burst
    cycle(1, 0, 0, 0, 0);
    // alternating strobe pattern
    for (i = 0; i < 8; i = i + 1)
      cycle(1, i[0], i[1], 32'h0000_3000, i[0]);
    cycle(0, 0, 0, 0, 0);
    // ack with ce low
    ce = 0;
    cycle(1, 1, 0, 0, 1);
    cycle(1, 0, 0, 0, 0);
    cycle(1, 1, 1, 32'h0000_4000, 1);
    cycle(0, 0, 0, 0, 0);
    ce = 1;
    // reset with no strobe: ack stays low
    @(negedge clk);
    cyc = 0; stb = 0; we = 0;
    rst = 1;
    @(negedge clk);
    if (ack !== 1'b0)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack high during reset without strobe"); end
    rst = 0;
    cycle(0, 0, 0, 0, 0);
    // normal ack after reset
    cycle(1, 1, 1, 32'h0000_5000, 1);
    cycle(1, 0, 0, 0, 0);
    $display("PASS: [REQ_WB_ACKNOWLEDGE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_WB_STALL =====
module tb_REQ_WB_STALL;
    reg __req_done = 1'b0;
  reg clk = 0, rst = 0, ce = 0;
  reg cyc = 0, stb = 0, we = 0;
  reg [31:0] wdata = 0;
  wire ack, stall, intr;
  wire [31:0] rdata;
  integer checks = 0;
  integer i;

  ziptimer dut(.i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(wdata),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(rdata), .o_int(intr));

  always #5 clk = ~clk;

  // Continuous monitor: sample just after each posedge and at each negedge
  always @(posedge clk) begin
    #1;
    checks = checks + 1;
    if (stall !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] stall not 0 after posedge (%b)", stall); end
  end
  always @(negedge clk) begin
    checks = checks + 1;
    if (stall !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] stall not 0 at negedge (%b)", stall); end
  end

  task bus(input c, input s, input w, input [31:0] d, input e);
    begin
      @(negedge clk);
      cyc = c; stb = s; we = w; wdata = d; ce = e;
      #1;
      if (stall !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] stall not 0 during bus op"); end
      @(negedge clk);
      if (stall !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] stall not 0 after bus op"); end
    end
  endtask

  initial begin
    #1;
    if (stall !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] stall not 0 at time 0"); end
    // reset
    @(negedge clk); rst = 1;
    #1;
    if (stall !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] stall not 0 in reset"); end
    bus(0,0,0,0,0);
    bus(1,1,1,32'h8000_0000,1);
    @(negedge clk); rst = 0;
    bus(0,0,0,0,0);
    // idle
    bus(0,0,0,0,1);
    // write without reload
    bus(1,1,1,32'h0000_0005,1);
    bus(0,0,0,0,1);
    // read
    bus(1,1,0,0,1);
    // write with reload
    bus(1,1,1,32'h8000_0003,1);
    for (i = 0; i < 12; i = i + 1) bus(0,0,0,0,1);
    // read while running, ce low
    bus(1,1,0,0,0);
    bus(1,1,1,32'h0000_0002,0);
    // back-to-back mixed ops
    for (i = 0; i < 20; i = i + 1)
      bus(i[0], i[1] | i[0], i[2], i*32'h01010101, i[3]);
    // reset mid-run
    @(negedge clk); rst = 1;
    #1;
    if (stall !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] stall not 0 in mid reset"); end
    bus(1,1,1,32'h1,1);
    @(negedge clk); rst = 0;
    bus(1,1,0,0,1);
    bus(0,0,0,0,0);
    if (checks < 50) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] too few checks"); end
    $display("PASS: [REQ_WB_STALL]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_WB_READ_DATA =====
module tb_REQ_WB_READ_DATA;
    reg __req_done = 1'b0;
  reg clk=0, rst=1, ce=0, cyc=0, stb=0, we=0;
  reg [31:0] din=0;
  wire ack, stall, irq;
  wire [31:0] dout;
  ziptimer dut(.i_clk(clk), .i_rst(rst), .i_ce(ce),
    .i_wb_cyc(cyc), .i_wb_stb(stb), .i_wb_we(we), .i_wb_data(din),
    .o_wb_ack(ack), .o_wb_stall(stall), .o_wb_data(dout), .o_int(irq));
  always #5 clk = ~clk;

  task wr(input [31:0] d);
    begin
      @(negedge clk);
      cyc=1; stb=1; we=1; din=d;
      @(negedge clk);
      cyc=0; stb=0; we=0;
      @(negedge clk);
    end
  endtask

  task rd_chk(input [31:0] exp, input [31:0] mask, input [255:0] name);
    begin
      @(negedge clk);
      cyc=1; stb=1; we=0;
      @(negedge clk);
      cyc=0; stb=0;
      if ((dout & mask) !== (exp & mask))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] %0s: got %h exp %h", name, dout, exp); end
    end
  endtask

  initial begin
    repeat(3) @(negedge clk);
    rst=0;
    @(negedge clk);
    rd_chk(32'h0, 32'hFFFFFFFF, "read_zero_timer");
    wr(32'h00001234);
    rd_chk(32'h00001234, 32'hFFFFFFFF, "read_nonzero_noreload");
    wr(32'h80005678);
    rd_chk(32'h80005678, 32'hFFFFFFFF, "read_reload_enabled");
    wr(32'h7FFFFFFF);
    rd_chk(32'h7FFFFFFF, 32'hFFFFFFFF, "read_full_range_noreload");
    wr(32'h80000001);
    rd_chk(32'h80000001, 32'hFFFFFFFF, "read_reload_small");
    wr(32'h00000000);
    rd_chk(32'h0, 32'hFFFFFFFF, "read_zero_after_write_noreload");
    if (^dout === 1'bx)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] unknown read data"); end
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
