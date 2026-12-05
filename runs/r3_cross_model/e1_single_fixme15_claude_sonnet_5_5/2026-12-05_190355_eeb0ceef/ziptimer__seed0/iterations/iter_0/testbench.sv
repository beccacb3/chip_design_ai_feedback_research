`timescale 1ns/1ps
module tb;
  localparam BW = 32;
  reg i_clk = 0, i_rst = 0, i_ce = 0;
  reg i_wb_cyc = 0, i_wb_stb = 0, i_wb_we = 0;
  reg [BW-1:0] i_wb_data = 0;
  wire o_wb_ack, o_wb_stall, o_int;
  wire [BW-1:0] o_wb_data;

  ziptimer dut(.i_clk(i_clk), .i_rst(i_rst), .i_ce(i_ce),
    .i_wb_cyc(i_wb_cyc), .i_wb_stb(i_wb_stb), .i_wb_we(i_wb_we),
    .i_wb_data(i_wb_data), .o_wb_ack(o_wb_ack), .o_wb_stall(o_wb_stall),
    .o_wb_data(o_wb_data), .o_int(o_int));

  always #5 i_clk = ~i_clk;

  integer pulses;
  reg prev_int = 0;
  always @(posedge i_clk) begin
    if (o_int && !prev_int) pulses = pulses + 1;
    prev_int <= o_int;
  end

  task fail(input [255:0] msg);
    $fatal(1, "FAIL: %0s", msg);
  endtask

  task wr(input [BW-1:0] d);
    begin
      @(negedge i_clk);
      i_wb_cyc = 1; i_wb_stb = 1; i_wb_we = 1; i_wb_data = d;
      @(posedge i_clk); #1;
      if (o_wb_ack !== 1'b1) fail("no ack on write");
      if (o_wb_stall !== 1'b0) fail("stall asserted");
      @(negedge i_clk);
      i_wb_cyc = 0; i_wb_stb = 0; i_wb_we = 0;
      #1;
      if (o_int !== 1'b0) fail("int not cleared by write");
    end
  endtask

  task rd(output [BW-1:0] d);
    begin
      @(negedge i_clk);
      i_wb_cyc = 1; i_wb_stb = 1; i_wb_we = 0;
      @(posedge i_clk); #1;
      if (o_wb_ack !== 1'b1) fail("no ack on read");
      d = o_wb_data;
      @(negedge i_clk);
      i_wb_cyc = 0; i_wb_stb = 0;
      #1;
      if (o_wb_ack !== 1'b0) fail("ack stuck after read");
    end
  endtask

  task clk(input integer n);
    integer k;
    begin for (k = 0; k < n; k = k + 1) @(negedge i_clk); end
  endtask

  reg [BW-1:0] r;
  initial begin
    pulses = 0;
    i_rst = 1; clk(3); i_rst = 0; clk(2);
    if (o_int !== 1'b0) fail("int after reset");
    rd(r);
    if (r !== 0) fail("value nonzero after reset");

    // write/readback, no ce: holds
    wr(32'd10);
    rd(r); if (r !== 10) fail("readback 10");
    clk(5);
    rd(r); if (r !== 10) fail("value changed without ce");
    if (o_int !== 0) fail("int without ce");

    // counting with ce
    i_ce = 1; clk(3); i_ce = 0; #1;
    rd(r);
    if (r >= 10 || r < 5) fail("value did not decrement with ce");

    // one-shot: exactly one interrupt
    pulses = 0;
    wr(32'd5);
    i_ce = 1; clk(40); i_ce = 0;
    if (pulses !== 1) fail("one-shot pulse count");
    rd(r);
    if (r[BW-1] !== 1'b0) fail("auto_reload bit set unexpectedly");
    if (r !== 0) fail("one-shot final value not zero");
    if (o_int !== 0) fail("int still high after one-shot");

    // reload mode
    pulses = 0;
    wr(32'h80000004);
    rd(r);
    if (r[BW-1] !== 1'b1) fail("auto_reload bit not read back");
    i_ce = 1; clk(60);
    if (pulses < 5) fail("reload pulses too few");
    // write clears int and stops with zero
    wr(32'h80000000);
    clk(1);
    pulses = 0; clk(20);
    if (pulses !== 0) fail("pulses after zero write");
    i_ce = 0;

    // int cleared when ce deasserted
    wr(32'd2);
    i_ce = 1;
    while (o_int !== 1'b1 && pulses < 1) clk(1);
    i_ce = 0; clk(2);
    if (o_int !== 0) fail("int not dropped with ce low");

    // reset mid-count
    wr(32'h80000009);
    i_ce = 1; clk(3);
    i_rst = 1; clk(2); i_rst = 0;
    rd(r);
    if (r !== 0) fail("reset did not clear value/reload");
    pulses = 0; clk(20);
    if (pulses !== 0) fail("int after reset");

    $display("ALL TESTS PASSED");
    $finish;
  end

  initial begin #200000; $fatal(1, "FAIL: timeout"); end
endmodule
