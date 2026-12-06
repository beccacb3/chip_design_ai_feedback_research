`timescale 1ns/1ps
module tb;
  localparam BW = 32;
  reg i_clk = 0, i_rst = 0, i_ce = 0;
  reg i_wb_cyc = 0, i_wb_stb = 0, i_wb_we = 0;
  reg [BW-1:0] i_wb_data = 0;
  wire o_wb_ack, o_wb_stall, o_int;
  wire [BW-1:0] o_wb_data;

  ziptimer #(.BW(BW), .RELOADABLE(1)) dut(
    .i_clk(i_clk), .i_rst(i_rst), .i_ce(i_ce),
    .i_wb_cyc(i_wb_cyc), .i_wb_stb(i_wb_stb), .i_wb_we(i_wb_we),
    .i_wb_data(i_wb_data), .o_wb_ack(o_wb_ack), .o_wb_stall(o_wb_stall),
    .o_wb_data(o_wb_data), .o_int(o_int));

  always #5 i_clk = ~i_clk;

  integer i, cnt, first;
  reg [BW-1:0] v1, v2;

  task automatic chk(input cond, input [8*64-1:0] msg);
    begin
      if (!cond) $fatal(1, "FAIL: %0s", msg);
    end
  endtask

  // all stimulus driven at negedge
  task automatic tick(input integer n);
    integer k;
    begin
      for (k = 0; k < n; k = k + 1) begin
        @(negedge i_clk);
        chk(o_wb_stall === 1'b0, "[REQ_WB_STALL] stall must be 0");
      end
    end
  endtask

  task automatic wb_write(input [BW-1:0] d);
    begin
      i_wb_cyc = 1; i_wb_stb = 1; i_wb_we = 1; i_wb_data = d;
      @(negedge i_clk);
      chk(o_wb_ack === 1'b1, "[REQ_WB_ACKNOWLEDGE] ack after write");
      i_wb_cyc = 0; i_wb_stb = 0; i_wb_we = 0;
      @(negedge i_clk);
      chk(o_wb_ack === 1'b0, "[REQ_WB_ACKNOWLEDGE] ack drops without strobe");
    end
  endtask

  task automatic wb_read;
    begin
      i_wb_cyc = 1; i_wb_stb = 1; i_wb_we = 0;
      @(negedge i_clk);
      chk(o_wb_ack === 1'b1, "[REQ_WB_ACKNOWLEDGE] ack after read");
      i_wb_cyc = 0; i_wb_stb = 0;
      @(negedge i_clk);
    end
  endtask

  initial begin
    i_ce = 1;
    i_rst = 1; @(negedge i_clk); @(negedge i_clk); i_rst = 0;
    chk(o_int === 1'b0, "[REQ_INTERRUPT_GENERATION] int cleared by reset");
    tick(3);
    chk(o_int === 1'b0, "[REQ_RUNNING_CONTROL] idle no int");

    // initialize state through a legal write (zero: not running)
    wb_write(32'd0);
    chk(o_wb_data === 32'd0, "[REQ_TIMER_VALUE_LOAD] zero loaded initially");

    // write detection negatives
    i_wb_cyc = 1; i_wb_stb = 0; i_wb_we = 1; i_wb_data = 32'd50;
    @(negedge i_clk);
    chk(o_wb_ack === 1'b0, "[REQ_WB_ACKNOWLEDGE] no ack without strobe");
    i_wb_cyc = 0; i_wb_stb = 1; @(negedge i_clk); @(negedge i_clk);
    chk(o_wb_ack === 1'b0, "[REQ_WB_ACKNOWLEDGE] no ack without cyc");
    i_wb_stb = 0; i_wb_we = 0;
    tick(1);
    chk(o_wb_data[30:0] === 31'd0, "[REQ_WB_WRITE_DETECTION] no load without full write");

    // load value with ce low: holds
    i_ce = 0;
    wb_write(32'd20);
    chk(o_wb_data[30:0] === 31'd20, "[REQ_TIMER_VALUE_LOAD] value loaded");
    chk(o_wb_data[31] === 1'b0, "[REQ_WB_READ_DATA] msb 0");
    tick(5);
    chk(o_wb_data[30:0] === 31'd20, "[REQ_TIMER_COUNTDOWN] paused when ce low");
    chk(o_int === 1'b0, "[REQ_INTERRUPT_GENERATION] no int without ce");
    wb_read;
    chk(o_wb_data[30:0] === 31'd20, "[REQ_WB_READ_DATA] read keeps value");

    // countdown
    i_ce = 1;
    tick(1);
    v1 = o_wb_data;
    tick(3);
    v2 = o_wb_data;
    chk(v1 - v2 === 32'd3, "[REQ_TIMER_COUNTDOWN] decrement per cycle");
    i_ce = 0; tick(1); v1 = o_wb_data; tick(4);
    chk(o_wb_data === v1, "[REQ_TIMER_COUNTDOWN] hold when ce low");
    i_ce = 1;

    // one-shot
    wb_write(32'd5);
    cnt = 0; first = -1;
    for (i = 0; i < 30; i = i + 1) begin
      @(negedge i_clk);
      if (o_int) begin cnt = cnt + 1; if (first < 0) first = i; end
    end
    chk(first >= 3 && first <= 8, "[REQ_INTERRUPT_GENERATION] int timing");
    chk(cnt == 1, "[REQ_RUNNING_CONTROL] one-shot single int");
    chk(o_wb_data[30:0] === 31'd0, "[REQ_WB_READ_DATA] zero timer read");
    chk(o_wb_data[31] === 1'b0, "[REQ_AUTO_RELOAD_CONFIG] reload disabled");

    // write zero: not running
    wb_write(32'd0);
    cnt = 0;
    for (i = 0; i < 10; i = i + 1) begin
      @(negedge i_clk); if (o_int) cnt = cnt + 1;
    end
    chk(cnt == 0, "[REQ_RUNNING_CONTROL] zero write no int");
    chk(o_wb_data[30:0] === 31'd0, "[REQ_TIMER_VALUE_LOAD] zero loaded");

    // auto reload
    wb_write(32'h80000004);
    chk(o_wb_data[31] === 1'b1, "[REQ_WB_READ_DATA] auto reload bit set");
    cnt = 0;
    for (i = 0; i < 60; i = i + 1) begin
      @(negedge i_clk);
      if (o_int) cnt = cnt + 1;
      chk(o_wb_data[30:0] <= 31'd4, "[REQ_TIMER_RELOAD] value bounded by reload");
      chk(o_wb_data[31] === 1'b1, "[REQ_AUTO_RELOAD_CONFIG] flag stays");
    end
    chk(cnt >= 8 && cnt <= 13, "[REQ_TIMER_RELOAD] periodic interrupts");

    // pause during reload mode, int cleared when ce low
    i_ce = 0; tick(3);
    chk(o_int === 1'b0, "[REQ_INTERRUPT_GENERATION] int cleared without ce");
    i_ce = 1;

    // reset mid-run: clears int and running (flag/value not specified to reset)
    i_rst = 1; @(negedge i_clk); i_rst = 0;
    chk(o_int === 1'b0, "[REQ_INTERRUPT_GENERATION] reset clears int");
    cnt = 0;
    for (i = 0; i < 20; i = i + 1) begin
      @(negedge i_clk); if (o_int) cnt = cnt + 1;
    end
    chk(cnt == 0, "[REQ_RUNNING_CONTROL] reset stops timer");

    // write without auto flag: one-shot again, flag rewritten by write
    wb_write(32'h00000003);
    chk(o_wb_data[31] === 1'b0, "[REQ_AUTO_RELOAD_CONFIG] flag cleared by write");
    cnt = 0;
    for (i = 0; i < 20; i = i + 1) begin
      @(negedge i_clk); if (o_int) cnt = cnt + 1;
    end
    chk(cnt == 1, "[REQ_TIMER_RELOAD] no reload without auto");

    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
