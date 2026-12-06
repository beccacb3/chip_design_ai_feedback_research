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

  // Stall must always be 0
  always @(posedge i_clk) begin
    #2;
    if (o_wb_stall !== 1'b0) $fatal(1, "FAIL: stall asserted");
  end

  // Interrupt rising-edge counter
  integer pulses = 0;
  reg prev_int = 0;
  always @(posedge i_clk) begin
    if (o_int === 1'b1 && !prev_int) pulses = pulses + 1;
    prev_int <= (o_int === 1'b1);
  end

  task tick(input integer n);
    integer k;
    begin
      for (k = 0; k < n; k = k + 1) begin
        @(posedge i_clk); #1;
      end
    end
  endtask

  task set_ce(input v);
    begin
      @(negedge i_clk);
      i_ce = v;
    end
  endtask

  task bus_op(input we, input [BW-1:0] d, output [BW-1:0] rdata);
    begin
      @(negedge i_clk);
      i_wb_cyc = 1; i_wb_stb = 1; i_wb_we = we; i_wb_data = d;
      @(posedge i_clk); #1;
      if (o_wb_ack !== 1'b1) $fatal(1, "FAIL: no ack on bus op");
      if (o_wb_stall !== 1'b0) $fatal(1, "FAIL: stall asserted");
      rdata = o_wb_data;
      @(negedge i_clk);
      i_wb_cyc = 0; i_wb_stb = 0; i_wb_we = 0;
      @(posedge i_clk); #1;
      if (o_wb_ack !== 1'b0) $fatal(1, "FAIL: ack stuck after bus op");
    end
  endtask

  reg [BW-1:0] r, dummy;

  task wr(input [BW-1:0] d);
    begin
      bus_op(1'b1, d, dummy);
    end
  endtask

  task rd(output [BW-1:0] d);
    begin
      bus_op(1'b0, 32'h0, d);
    end
  endtask

  task chk_int(input exp, input [255:0] msg);
    begin
      if (o_int !== exp) $fatal(1, "FAIL: %0s", msg);
    end
  endtask

  task chk_rd(input [BW-1:0] exp, input [255:0] msg);
    reg [BW-1:0] v;
    begin
      rd(v);
      if (v !== exp) $fatal(1, "FAIL: %0s (got %h exp %h)", msg, v, exp);
    end
  endtask

  integer i;
  reg [BW-1:0] pats [0:3];
  reg found;

  initial begin
    pats[0] = 32'h00000001; pats[1] = 32'h7FFFFFFF;
    pats[2] = 32'h80000001; pats[3] = 32'hFFFFFFFF;

    // Reset (value register not checked: spec only defines running/int reset)
    @(negedge i_clk);
    i_rst = 1; i_ce = 0;
    tick(3);
    @(negedge i_clk); i_rst = 0;
    tick(2);
    chk_int(1'b0, "int after reset");

    // Readback of patterns (ce low)
    for (i = 0; i < 4; i = i + 1) begin
      wr(pats[i]);
      chk_int(1'b0, "int after write");
      chk_rd(pats[i], "readback pattern");
    end

    // Hold without ce
    wr(32'd10);
    tick(5);
    chk_rd(32'd10, "value changed without ce");
    chk_int(1'b0, "int without ce");

    // Countdown with ce
    set_ce(1);
    tick(3);
    set_ce(0);
    tick(1);
    chk_rd(32'd7, "value after 3 ce ticks");

    // One-shot
    wr(32'd5);
    pulses = 0;
    set_ce(1);
    tick(4);
    chk_int(1'b0, "int early in one-shot");
    tick(1);
    chk_int(1'b1, "int not asserted at zero");
    tick(1);
    chk_int(1'b0, "int pulse longer than one cycle");
    tick(15);
    chk_int(1'b0, "int after one-shot");
    set_ce(0);
    tick(1);
    if (pulses !== 1) $fatal(1, "FAIL: one-shot pulse count");
    chk_rd(32'h0, "one-shot final value");

    // int dropped when ce deasserted
    wr(32'd2);
    set_ce(1);
    tick(2);
    chk_int(1'b1, "int expected for count 2");
    set_ce(0);
    tick(1);
    chk_int(1'b0, "int not dropped with ce low");

    // Reload mode
    wr(32'h80000003);
    chk_rd(32'h80000003, "auto_reload readback");
    pulses = 0;
    set_ce(1);
    for (i = 1; i <= 12; i = i + 1) begin
      tick(1);
      if ((i % 4) == 3) chk_int(1'b1, "reload int missing");
      else chk_int(1'b0, "reload int unexpected");
    end
    if (pulses !== 3) $fatal(1, "FAIL: reload pulse count");

    // Poll for next int, then write while int is high with ce on
    found = 0;
    for (i = 0; i < 8 && !found; i = i + 1) begin
      tick(1);
      if (o_int === 1'b1) found = 1;
    end
    if (!found) $fatal(1, "FAIL: periodic int not seen again");
    wr(32'h00000002);
    chk_int(1'b0, "write did not clear int");
    set_ce(0);
    tick(1);
    chk_int(1'b0, "int after write ce low");

    // Reload with zero value: no interrupts
    wr(32'h80000000);
    chk_int(1'b0, "int after zero write");
    pulses = 0;
    set_ce(1);
    tick(10);
    chk_int(1'b0, "int with zero reload");
    set_ce(0);
    tick(1);
    if (pulses !== 0) $fatal(1, "FAIL: pulses after zero write");
    chk_rd(32'h80000000, "zero reload readback");

    // Reset mid-count: timer must stop, no interrupts
    wr(32'h80000009);
    set_ce(1);
    tick(3);
    @(negedge i_clk); i_rst = 1;
    tick(2);
    chk_int(1'b0, "int during reset");
    @(negedge i_clk); i_rst = 0;
    pulses = 0;
    tick(15);
    chk_int(1'b0, "int after reset");
    set_ce(0);
    tick(1);
    if (pulses !== 0) $fatal(1, "FAIL: int after reset");

    // Normal operation resumes after reset with a fresh write
    wr(32'd5);
    chk_rd(32'd5, "readback after reset");
    pulses = 0;
    set_ce(1);
    tick(4);
    chk_int(1'b0, "int early after reset");
    tick(1);
    chk_int(1'b1, "int missing after reset restart");
    tick(1);
    chk_int(1'b0, "int pulse too long after reset");
    tick(5);
    set_ce(0);
    tick(1);
    if (pulses !== 1) $fatal(1, "FAIL: pulse count after reset restart");

    $display("ALL TESTS PASSED");
    $finish;
  end

  initial begin
    #500000;
    $fatal(1, "FAIL: timeout");
  end
endmodule
